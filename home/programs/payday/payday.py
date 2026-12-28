"""Estimates the next pay from ORTEC and keeps Actual and the calendar up to date.

Also compares each pay that came in with what the clocked hours should give.
"""

import argparse
import datetime as dt
import json
import os
import re
import subprocess
import sys
import tomllib
from pathlib import Path
from zoneinfo import ZoneInfo

from ortec.session import Session

TZ = ZoneInfo("Europe/Amsterdam")
MARKER = "[payday-estimate]"
SETTINGS = Path.home() / ".config/payday/settings.toml"
STATE = Path.home() / ".local/state/payday"
ACTUAL_URL = "http://127.0.0.1:5006"
PERIOD = dt.timedelta(days=28)
UNPAID = ("onbetaald", "Wachtdag", "Roostervrij")
ABSENT = re.compile(r"^(3[5-9]|4[0-4]|46|47) ")


def wage(pay, day):
    return [w["hourly"] for w in pay["wages"] if w["from"].isoformat() <= day][-1]


def details(session, account, first, last):
    # ORTEC leaves out the last day of the range, so ask for more and filter.
    margin = dt.timedelta(days=2)
    span = {
        "fromDate": dt.datetime.combine(first - margin, dt.time(), TZ).isoformat(),
        "untilDate": dt.datetime.combine(last + margin, dt.time(), TZ).isoformat(),
    }
    for category in session.get(f"/api/running-accounts/{account}", **span)["Categories"]:
        for item in category["Details"]:
            day = item["Date"][:10]
            if first.isoformat() <= day <= last.isoformat():
                yield category["Name"], day, item["Amount"], item["Description"] or ""


def estimate(session, pay, first, last):
    accounts = {a["Name"]: a["Id"] for a in session.get("/api/running-accounts")}
    hours = work = training = absence = franchise = service = 0.0
    for name, day, amount, _ in details(session, accounts["01 Uren"], first, last):
        if any(word in name for word in UNPAID):
            continue
        earned = amount * wage(pay, day) * (0.7 if "70%" in name else 1)
        hours += amount
        if ABSENT.match(name):
            absence += earned
        else:
            service += amount * pay["service"]
            if "raining" in name:
                training += earned
            else:
                work += earned
        if "raining" not in name:
            franchise += amount * pay["franchise"]
    double = premium = 0.0
    extras = list(details(session, accounts["03 Toeslagen"], first, last))
    # ORTEC lists both premiums after midnight on a holiday, but only one is paid.
    both = {}
    for name, day, amount, text in extras:
        if "Feestdagen" in name and text.startswith("00:00"):
            both[day] = both.get(day, 0) + amount
    for name, day, amount, _ in extras:
        if "Nacht" in name:
            overlap = min(amount, both.get(day, 0))
            both[day] = both.get(day, 0) - overlap
            amount -= overlap
        if match := re.search(r"(\d+)%", name):
            double += amount
            premium += amount * wage(pay, day) * int(match[1]) / 100
    base = work + training + absence
    leave = base * pay["leave_pay"]
    gross = base + leave + premium + (base + leave + premium) * pay["holiday_pay"] + service
    taxable = gross - max(0, gross - franchise) * pay["pension"]
    if str(last.year) not in pay["tax"]:
        sys.exit(f"{SETTINGS} has no tax rates for {last.year}")
    tax = pay["tax"][str(last.year)]
    start, credit, slope = [b for b in tax["labour_credit"] if b[0] <= taxable * 13][-1]
    labour = credit + slope * (taxable * 13 - start)
    withheld = max(0, taxable * tax["rate"] - (tax["general_credit"] + labour) / 13)
    net = max(0, taxable - withheld - taxable * pay["whk"] - pay["deductions"])
    return {"hours": hours, "double": double, "gross": gross, "net": net}


def period(payday):
    last = payday - dt.timedelta(days=7)
    return last - dt.timedelta(days=27), last


def fully_rostered(session, last, today):
    if last < today:
        return True
    shifts = session.get(
        "/api/shifts",
        fromDate=(last - dt.timedelta(days=6)).isoformat(),
        untilDate=(last + dt.timedelta(days=28)).isoformat(),
        resourceId=session.employee_id,
    )
    return bool(shifts)


def event(payday, e, complete):
    first, last = period(payday)
    return {
        "date": payday.isoformat(),
        "title": f"💶 Payday ~€{round(e['net'] / 5) * 5:,}" + ("" if complete else " so far"),
        "description": "\n".join([
            f"Period: {first:%-d %b} to {last:%-d %b %Y}"
            + ("" if complete else " (not fully rostered yet)"),
            f"Hours: {e['hours']:g}, of which paid double: {e['double']:g}",
            f"Gross: about €{e['gross']:,.0f}",
            f"Net: about €{e['net']:,.0f}",
            MARKER,
        ]),
    }


def actual(*args, budget=""):
    (STATE / "actual").mkdir(parents=True, exist_ok=True)
    result = subprocess.run(
        ["actual", *args],
        capture_output=True, text=True,
        # The CLI also takes settings from files in the working directory.
        cwd=STATE,
        env={
            **os.environ,
            "ACTUAL_SERVER_URL": ACTUAL_URL,
            "ACTUAL_SESSION_TOKEN_FILE": os.environ["ACTUAL_KEY_FILE"],
            "ACTUAL_SYNC_ID": budget,
            "ACTUAL_DATA_DIR": str(STATE / "actual"),
            "ACTUAL_CACHE_TTL": "0",
        },
    )
    if result.returncode:
        sys.exit(f"actual {args[0]} {args[1]}: {result.stderr.strip()[:500]}")
    return json.loads(result.stdout)


def notify(title, text):
    print(f"{title}: {text}")
    subprocess.run(["notify-send", "--app-name=payday", title, text], check=False)


def received(schedule, payday, budget):
    """What came in around a payday from the schedule's payee, in cents."""
    found = [
        t for t in actual(
            "transactions", "list", "--account", schedule["account"],
            "--start", (payday - dt.timedelta(days=3)).isoformat(),
            "--end", (payday + dt.timedelta(days=10)).isoformat(),
            budget=budget,
        )
        if t["payee"] == schedule["payee"] and t["amount"] > 0
    ]
    return sum(t["amount"] for t in found)


def update_actual(session, pay, state, today, coming, complete, net, dry_run):
    budgets = {b["groupId"] for b in actual("budgets", "list") if b.get("groupId")}
    if len(budgets) != 1:
        sys.exit(f"the API key should open one budget, but it opens {len(budgets)}")
    budget = budgets.pop()
    schedule = next(
        (s for s in actual("schedules", "list", budget=budget)
         if (s["name"] or "").lower() == pay["schedule"].lower()), None,
    )
    if not schedule:
        print(f"no schedule called {pay['schedule']} in Actual, so nothing to update there")
        return
    previous = coming - PERIOD
    came_in = received(schedule, previous, budget)
    if came_in and state.get("checked") != previous.isoformat():
        expected = estimate(session, pay, *period(previous))["net"]
        off = came_in / 100 - expected
        text = f"€{came_in / 100:,.2f} came in, €{expected:,.2f} expected"
        if dry_run or abs(off) <= pay["tolerance"]:
            print(f"pay of {previous}: {text}")
        else:
            notify(f"Your pay is €{abs(off):,.2f} {'lower' if off < 0 else 'higher'}", text)
        state["checked"] = previous.isoformat()
    if not came_in:
        # The old amount has to stay until the pay is there: Actual only links
        # a payment to the schedule when it is within 7.5% of it.
        if today <= previous + dt.timedelta(days=5):
            print(f"waiting for the pay of {previous}")
            return
        if state.get("missing") != previous.isoformat():
            notify("Your pay hasn't come in", f"It was due on {previous:%-d %B}")
            state["missing"] = previous.isoformat()
    amount = round(net) * 100
    if not complete:
        print(f"{coming} isn't fully rostered yet; Actual keeps its amount")
    elif schedule["amount"] == amount:
        print("Actual already has this estimate")
    else:
        if not dry_run:
            actual(
                "schedules", "update", schedule["id"], "--data", json.dumps({"amount": amount}),
                budget=budget,
            )
        print(f"Actual: €{schedule['amount'] / 100:,.0f} -> €{amount / 100:,.0f}")


def update_calendar(events, state, dry_run):
    if state.get("calendar") == events:
        print("the calendar already has these estimates")
        return
    if dry_run:
        print("the calendar would be updated")
        return
    prompt = f"""Put these payday estimates in my primary Google Calendar:

{json.dumps(events, ensure_ascii=False, indent=2)}

For each one, list the events on that date and look for an all-day event whose description contains "{MARKER}".
- None found: create an all-day event on that date (startTime is that date, endTime the day after) with the title and description copied exactly, availability free, colorId "2", useDefaultReminders false, notificationLevel NONE, no attendees and no location.
- Found, and the title and description both match: do nothing.
- Found, but either one differs: update that event's title and description, copied exactly, with notificationLevel NONE.
Never touch any other event and never delete anything.

Then list those dates again and check that each has exactly one such event with the right title and description. Fix a mismatch once.
Finish with one line per payday: date, title, and created, updated or unchanged. If everything is right, make the last line exactly: ALL CORRECT"""
    calendar = "mcp__claude_ai_Google_Calendar__"
    result = subprocess.run(
        [
            "claude", "-p", prompt, "--model", "haiku",
            "--allowedTools", ",".join(calendar + t for t in ("list_events", "create_event", "update_event")),
        ],
        capture_output=True, text=True, cwd=STATE, timeout=600,
    )
    print(result.stdout.strip())
    if result.returncode or not result.stdout.strip().endswith("ALL CORRECT"):
        sys.exit(f"the calendar may not be right: {result.stderr.strip()[:300]}")
    state["calendar"] = events


def main():
    os.umask(0o077)
    parser = argparse.ArgumentParser(prog="payday", description=__doc__)
    parser.add_argument("--dry-run", action="store_true", help="only show what would change")
    args = parser.parse_args()
    if not SETTINGS.exists():
        sys.exit(f"{SETTINGS} is missing")
    pay = tomllib.loads(SETTINGS.read_text())
    STATE.mkdir(parents=True, exist_ok=True)
    saved = STATE / "state.json"
    state = json.loads(saved.read_text()) if saved.exists() else {}

    today = dt.datetime.now(TZ).date()
    coming = pay["a_payday"] + PERIOD * -((pay["a_payday"] - today) // PERIOD)
    session = Session()
    events, first = [], None
    for payday in (coming, coming + PERIOD):
        complete = fully_rostered(session, period(payday)[1], today)
        if payday == coming or complete:
            e = estimate(session, pay, *period(payday))
            events.append(event(payday, e, complete))
            first = first or (complete, e["net"])
    for e in events:
        print(e["date"], e["title"])
    try:
        update_actual(session, pay, state, today, coming, *first, args.dry_run)
        update_calendar(events, state, args.dry_run)
    finally:
        if not args.dry_run:
            saved.write_text(json.dumps(state, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
