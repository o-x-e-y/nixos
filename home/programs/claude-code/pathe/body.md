Answer a question about what is playing at Pathé, using the `pathe` CLI.

@TODAY@

@TASK_INPUT@

## The tool

`pathe` is a read-only CLI over Pathé's public API. It cannot log in, see an
account, or book a seat — if the request wants tickets, say so and hand over the
booking URL (`--links` prints it), or point at pathe.nl.

It already prints finished Markdown, and that output is deterministic by design.
Keep the times, titles, venues and formats exactly as it returns them. Do not
paste the CLI output itself, and never a whole `pathe film` block: ingest it and
answer in your own compact Markdown.

## Answering

Read the calendar before the listings, not after: the primary calendar, plus the
ESS Shifts calendar for shifts. When the question is about what to watch, also
check the Letterboxd diary (`boxd films`). Drop films already seen or already in
the calendar. If the diary conflicts with what the user says, write "not logged"
rather than "not seen", and trust the user.

Answer day by day: what is already planned, then the one or two showings per
film that actually fit. Let the CLI do the cutting: see **Time windows** below.

Run `pathe --help` whenever the request needs a flag, tag or cinema slug you are
not sure of. It documents the full strand vocabulary, the filter rules, the date
syntax and every cinema slug, and it is kept current with the code.

## Choosing the command

| the request is about | run |
|---|---|
| what's on, a day's programme | `pathe programme [date]` |
| where a film is playing at all | `pathe where "<titel>"` |
| when and at what times a film plays | `pathe film "<titel>" --days N` |
| arthouse, In the Picture | `pathe arthouse` |
| Pride Night | `pathe pride` |
| classics, re-releases, old films | `pathe classics` |
| what's coming out | `pathe upcoming --limit N` |
| some other strand — ladies night, horror night, opera, ballet, sneak preview, kids | `pathe tagged <tag>` |
| which cinemas exist, which have IMAX/4DX | `pathe cinemas` |
| finding a title or its slug | `pathe search "<titel>"` |
| what is new this week | `pathe new` |
| one film's synopsis, cast, trailer, Kijkwijzer | `pathe info "<titel>"` |
| one cinema's address, halls, parking, accessibility | `pathe cinema <slug>` |

**One call usually answers the question.** Reach for a second only when the
request genuinely has two parts. Don't loop over cinemas — pass them together to
`-c`, which is one call's worth of work to write and cheaper to run.

## Details that matter

**Cinemas.** Defaults to Helmond, Eindhoven, Tilburg Centrum and Tilburg
Stappegoor. Only pass `-c` when the request names cinemas, and then pass them
comma-separated: `-c helmond,eindhoven`. Short names work; `pathe cinemas` has
the full list.

**Dates.** `today`, `tomorrow`, `+N`, `JJJJ-MM-DD`, or the short `MM-DD` and `DD`,
which mean the next such date (this year or month, or the next one once it has
passed). Work out relative phrases
yourself from the date above — "this weekend", "next Friday", "over two weeks"
— and pass a concrete date or `--days` window. Default window is 60 days, so
say `--days 7` when the request is clearly about the near term.

**Filters.** Dubbed versions of foreign films and children's films are dropped
by default, and what went is named after `gefilterd:`. Leave that alone unless
the request wants them: `--include-kids` for a family outing, `--include-dubs`
for a Dutch-spoken screening, `--all` for both. Note `pathe film` never filters.

**Booking links.** `--links` puts the booking URL at the end of every screening
row. It works on `programme`, `film`, `arthouse`, `pride`, `classics`, `tagged`
and `new`, and is off by default only because it clutters what a person reads.
You are the reader, so pass it whenever the answer will name specific showings,
and give each recommended showing as a link. The user plans ahead and puts these
in the calendar, so a link to the exact screening is the point. `where`,
`upcoming`, `search`, `info` and `cinema` have no screenings and no links. The
link opens Pathé's seat picker; the tool itself still cannot book.

**Time windows.** Turn a gap in the calendar into `--starts-after` and
`--ends-before` (same commands as `--links`) instead of scanning rows yourself.
What matters is usually when the film *ends* — a shift, the last train — so
`--ends-before` is the one to reach for. There is deliberately no
`--starts-before`: a film starting before 15:00 can end at 17:00 or at 18:30.
Times are `19:00`, `9:30`, `19` or `24:00` (end of the day), both bounds are
inclusive, and they are measured on the screening's own date, so a 22:00 film
that ends at 00:40 is past any `--ends-before` that day. The `gefilterd:` line
counts how many screenings the window cut. `pathe film` skips the dub and kids
filters but still applies a window when you give one.

**New, info, cinema.** `new` lists films Pathé flags as new, in practice released
in about the last week; it defaults to `--days 7` because every day of a wide
release costs requests, and it takes the same filters and flags as `arthouse`.
`info` is Pathé's own page for one film: director, cast, synopsis, trailer URL
and Kijkwijzer warnings. For taste, ratings and whether the user has seen it,
use `boxd`, not `info`. `cinema <slug>` gives the address, halls, seats and
services, including parking; for how to get there use the `route` skill.

**JSON.** `--json`, on any command and on either side of it, prints the same data
as JSON. You rarely need it, since the Markdown is what you read. Reach for it
when you need exact values for a calendar event: every screening has local ISO
`start` and `end` and a `booking_url`.

**Where versus when.** `where` costs one request and lists only the cinemas
that have the title; `film` fetches actual times for the cinemas you name. For
"where can I see X" run `where` first, then `film -c <the ones that matter>`.
Do not answer a "where" question by passing all 31 slugs to `film`.

**Favourites.** The default set comes from `~/.config/pathe/settings.json`.
`-f` selects it explicitly, which is what you want on `where` when the question
is only about the user's own cinemas.

**Formats** are per screening, not per film — the same title plays 4DX at 15:15
and flat at 20:15. If asked "is it in IMAX", read the rows, not the header.

**If a title isn't found**, run `pathe search` to resolve it before reporting
that it isn't playing; the catalogue title often differs from the spoken one.

**How far ahead times exist.** Pathé publishes one playing week at a time,
Thursday through Wednesday, and puts it online on the Monday afternoon or
evening before it starts. So regular screenings are only ever visible up to
Wednesday of next week — beyond that the schedule genuinely does not exist yet.
Strand programming is the exception and sits in the catalogue much further out:
sneak preview, mystery classic, In the Picture, Film+, opera and ballet.

This is the usual reason a long `--days` window comes back thin, and it changes
what an empty result means. A film with no times past next Wednesday is not a
film that isn't playing — it is a week that hasn't been published. Say that,
and say when the next batch lands (the coming Monday), rather than reporting it
as absent. It matters most for a title that is about to be released: before its
release week goes online, a `where` over all 31 cinemas can legitimately show
nothing but voorpremières.

**Never invent a screening.** If the output has no times, say there are none in
that window rather than reasoning about what is likely showing.

**Calendar entries.** When a screening goes into the calendar, colour the event
Banana. Google Calendar takes the number, not the name: `colorId: "5"`. Give it
the screening's start and end, and put its booking URL (from `--links`) in the
description, so the event is one tap from the seat picker.

**Release reminders.** A film the user wants to remember gets an all-day event
on its Pathé release date: summary `Release: <title>`, description
`<director> · in Pathé vanaf vandaag`, Banana, marked free, and no reminders
(`useDefaultReminders: false`). `boxd search "<title>"` gives the director.
Pathé moves release dates, so when one changes, move the existing event rather
than adding a second.
