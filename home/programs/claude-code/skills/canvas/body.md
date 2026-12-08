`canvas assignment` creates an assignment in a Canvas course the user teaches, by default their personal FHICT course, adds it to a module, optionally attaches a rubric, and optionally uploads files and submits them as the user. When an assignment with that exact name already exists, it continues that one instead: it adds whatever is missing (module, rubric, description) and submits the files as a new attempt, which keeps the earlier versions. `canvas hand-in` hands in to an existing assignment in any of the user's courses, by default OLBCDFG-CMK. The user decides what goes in; you run the command.

# Usage

```bash
canvas assignment --name "<name>" [--desc "<html>"] [--rubric "<rubric or outcomes>"] [--doc <path>]... [--publish] [--indent N] [--after "<header>"]
canvas hand-in [-c <course>] (--id <id> | --name "<assignment>") (--doc <path>... | --url <url> | --text "<html>")
canvas delete "<id or name>" --yes
canvas rubric (--id <id> | --name "<assignment>") [--add "<outcomes>" | --remove "<criteria>" | --set "<rubric or outcomes>" | --detach] [--yes]
```

- `-c`: the course, on any command: a nickname from the settings (`personal`, `general`), a course id, or the course's full name. Without it, `assignment`, `delete` and `rubric` use `personal` and `hand-in` uses `general`. `canvas courses` lists the user's courses and nicknames, `canvas modules` a course's modules and headers, with each assignment's id after its title. A warning that a course has ended means the settings point at last semester's course; tell the user.
- `--name`: the assignment title. Always pass it to `assignment`; without it the command opens `codium --wait` for an interactive form, which hangs when run from here.
- `--desc`: the description, as HTML. On an existing assignment it replaces the description. Optional.
- `--rubric`: the exact title of a rubric the course already has, which is attached as it is, or comma-separated HBO-i learning outcomes, one rubric criterion each, named as Canvas titles them: `<Activity>-<Domain><Level>` such as `Analysis-S2`, `Advise-U1` or `Manage&Control-I3` (activities Analysis, Advise, Design, Realise, Manage&Control; domains S Software, U User Interaction, I Infrastructure, O Organisational processes, H Hardware), plus `PS-<Level>` and `PL-<Level>` for Professional Standard and Personal Leadership. Points, ratings and text come from the outcome. An unknown name stops the command before anything is created; when a title matches several outcomes, the error lists their ids, which `--rubric` also takes. An existing assignment that already has a rubric keeps it; `canvas rubric` changes one. Optional.
- `--doc`: a file to upload and submit; repeat it for several files. With it the assignment is published and the files handed in; without it a new assignment is created unpublished and nothing is submitted.
- `--publish`: publish the assignment without handing anything in, for work that is not ready yet. Optional.
- `--indent` and `--after`: where a new assignment lands in its module. Assignments sit at indent 1 under headers at indent 0, which is the personal course's default. `--after "<header>"` puts it at the end of that header's group instead of the end of the module, such as `--after "Group Project: InnerGames Prototyping"`; use it whenever the assignment belongs to a group that isn't the last one in the module. Both only apply when the assignment is added to a module, not to one already in it.

`hand-in` needs an assignment that already exists, given by `--id` or by its exact `--name`; only the files, URL or text are handed in, and nothing else about the assignment can be changed. The assignment must take that kind of submission. Prefer `--id` when the id is known, since a title can change: it is the number in `/courses/<course>/assignments/<id>`, and `canvas modules` shows it. A course name that repeats across semesters means this semester's course. If a name is off, the error lists the course's assignments, so run it once with the user's wording and take the exact name from that list.

`canvas delete` deletes an assignment, by default from the personal course, with any submission on it. Use it only when the user asks to remove one, such as a duplicate or a mistake. Without `--yes` it asks on the terminal, which you can't answer, so show the command and wait for the user's confirmation like any other run, then pass `--yes`. Several assignments sharing a name can only be deleted by id; the ambiguous-name error lists them. A deleted assignment can be restored from the course's undelete page, which the command prints.

`canvas rubric` shows or changes the rubric on an assignment that already exists, by default in the personal course, given by `--id` or its exact `--name`. Without an action it only reads: the criteria with their outcomes, the other assignments that use the same rubric, and whether a submission is assessed with it. Run that first to see what a change would touch.

- `--add` adds one criterion per outcome, named as for `--rubric` (such as `PS-2`). The existing criteria and their ratings stay; an outcome that is already a criterion is skipped.
- `--remove` removes criteria by title or outcome id.
- `--set` replaces the rubric with one of the course's rubrics by title, or with outcomes; criteria for outcomes that stay are kept as they are.
- `--detach` takes the rubric off the assignment. The rubric stays in the course; nothing ever deletes one.

A rubric that other assignments share is never edited: the assignment gets its own copy, titled after the assignment, and the output says so. When a change would leave the rubric as it is, it says so and writes nothing. A change needs the user's confirmation like any other run: show the command and wait. Removing or replacing criteria, or detaching, on an assignment with an assessed submission also asks on the terminal, which you can't answer, so it stops and says what would be lost. Tell the user that, and pass `--yes` only once they agree. Adding criteria never asks.

Any other flag exits with `unrecognized arguments`. `canvas <command> --help` lists what each command takes.

# Running it

- Name, description, rubric and files come from the user. Ask for whatever is missing rather than making it up. Draft a description only when the user asks for one. You may suggest rubric outcomes from the competences in the fontys skill, but the user picks them.
- Show the exact command and wait for the user to confirm before running it. A run either creates an assignment or changes and submits to an existing one, and there is no dry run. Say which it will be: check the exact name with the user, since a near-miss creates a new assignment instead of continuing the old one. `canvas modules` shows the existing assignments with their ids, and the headers, which helps with the name, `--id` and `--after`.
- Pass the description through a quoted heredoc so quotes and newlines survive, and give `--doc` an absolute path:

```bash
DESC=$(cat <<'EOF'
<p>First paragraph.</p>
<p>Second paragraph.</p>
EOF
)
canvas assignment --name "Assignment name" --desc "$DESC" --rubric "Analysis-S2,PL-1" --after "Group Project: InnerGames Prototyping" --doc "/home/oxey/Documents/fontys/report.pdf"
```

# Standing targets

Where the Study Plan PDF goes, as of semester 2627nj (both courses end 2027-02-01): one hand-in per course, `canvas hand-in -c <course> --id <id> --doc <pdf>`. Course, module and assignment ids change every semester; recheck them then with `canvas modules -c <course>`, which shows module ids and each assignment's id.

- `-c personal` (14809), module "Personal course" (115531), assignment 257544, which may be listed as `Study Plan` or under its old title `Competence Document`. `hand-in` works here because the user is also a student in this course; each run is a new attempt that keeps the earlier ones.
- `-c general`, OLBCDFG-CMK (16040), module "General" (126245), assignment 279750, `Portfolio updates, Study Plan  & Formative Indication - Sprint 2`, with two spaces before the `&`.

# When it fails

The command stops at the first failed request and prints why. Rerun the same command once the cause is fixed: it finds the assignment again by its name or id and picks up where it stopped, and an error halfway through says which step it was on.

- `Canvas doesn't allow this: …` is Canvas refusing the action in that course, with its own message; the user's role there doesn't permit it. Don't retry or work around it; tell the user.
- `Canvas refused the change: …` is Canvas refusing to save the rubric, with its reason, such as a criterion whose outcome already has results. Nothing was changed; tell the user.
- `Canvas rejected the access token …` means the API key in `/run/secrets/canvas-api-key` expired or was revoked; the user has to make a new one.
- `<n> assignments are named "…"` means the name is ambiguous, and nothing was changed. Tell the user the ids so they can delete or rename the extras.
- `… needs -c COURSE` means the command has no default course; ask the user which course they mean.
