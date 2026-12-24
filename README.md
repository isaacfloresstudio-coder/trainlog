# TrainLog

A plain-text workout notebook in the same 8-bit style as InkWell and TapeDeck. Write a workout the way you would on paper, and the margins do the math. Pages are plain Markdown files in `Documents\Logbook`, readable in any editor. Runs on Windows, Linux, Mac and Android phones.

## Download and install
Get the latest version from [Releases](https://github.com/isaacfloresstudio-coder/trainlog/releases/latest). Each download has a `README.txt` with these steps.
- **Windows 10 and 11** (`TrainLog-<version>-Windows-x86_64.zip`): unzip it into a folder and double-click `TrainLog.exe`. There is no installer. If Windows says "Windows protected your PC", click **More info**, then **Run anyway** (TrainLog isn't code-signed). Once only.
- **Mac, Apple Silicon and Intel** (`TrainLog-<version>-macOS-universal-adhoc.zip`): unzip it and drag `TrainLog.app` into Applications. The first time, double-click it; macOS says it can't check it for malicious software. Then open **System Settings > Privacy & Security**, scroll down to **Security**, click **Open Anyway** next to *"TrainLog" was blocked...*, and confirm with your password. After that it opens normally. (TrainLog is free and open source and isn't signed with a paid Apple developer certificate.)
- **Linux x86-64** (`TrainLog-<version>-Linux-x86_64.tar.gz`): `tar -xzf TrainLog-<version>-Linux-x86_64.tar.gz`, then run `./TrainLog/TrainLog` (`chmod +x TrainLog/TrainLog` if it says permission denied).
- **Updating:** replace the app with the new one. Your library stays in `Documents/Logbook`. Settings > ABOUT > UPDATES can tell you when a new version is out (off until you turn it on).
- **Build it yourself:** `build_exe.bat` -> `build\windows\TrainLog.exe`, `build_apk.bat [install]` -> `build\android\TrainLog.apk`; `python tools/build_desktop.py` (with `GODOT` set) -> the Linux and Mac packages in `build/desktop/`.

## Writing a workout
```
[Pull]
Front lever adv tuck  5x10s
Ring row  3x12 @ +10kg  t3-1-1
Ring pull-up  8, 8, 6f
- left elbow a bit cranky

[Legs]
Pistol squat  3x6/side
Back squat  5x5 @ 185lb  rest 3:00
```
- **Sets:** `3x8`, or one by one: `8, 8, 7`. Mark a failed or not-clean set with `f` or `!` (`6f`).
- **Holds:** `5x10s`, `12s, 10s`, or `1:30`. Exercises that are holds in the built-in list (L-sit, plank, hollow hold...) count seconds even without the `s`.
- **Load:** `@ +10kg`, `@ 25lb`, `@ -15kg` (assisted), `@ band`. kg and lb both work on any line.
- **Pause on every rep:** `(16s hold)`, `(hold 16s)` or `16s pause`, e.g. `Pistol Squat 5x1 (16s hold) @ +28kg` (5 reps, each with a 16 s pause at the bottom). The margin shows `5 · +28kg · 16s hold`; a longer pause at the same reps and load shows `▲ +2s hold`, and the pause counts toward time held.
- **Other:** tempo `t3-1-1`; per side `/side` (only when you write it: `Pistol squat 5x1` is 5 in total); rest `rest 2:00`.
- **Blocks:** `[Pull]`, `[Legs]`, `[Core]`... The tag line shows the block's sets.
- **Compounds:** `[Compound]` (or `[Superset]`) ties the exercises written right under it, one after another, into one chain, done back to back. A blank line or a new tag ends it, and lines after a blank are ordinary again, so blank lines are free for spacing. A compound can hold any number of exercises. A bracket in the margin ties it, the rest chip shows its rest (`Back Lever Raises + Inverted Deadlifts`), and the countdown starts after its last exercise.
  - **Counting a compound:** write one pass of the chain under the tag, and how many times you did it on the tag:
    ```
    [Compound] 5x1
    Muscle-up 1
    L-sit RTO support 5s
    Bulgarian ring dip 1 (5s hold)
    ```
    is 5 sets of 1 chain: 5 muscle-ups, 25 s of L-sit and 5 paused dips. `[Compound] 3x3` is 3 sets of 3 unbroken chains; `[Compound] 3, 3, 2f` gives the chains set by set; `rest 3:00` and `· 3s transitions` can go on the tag too. You can also leave the tag bare and write the count (`5x1`) on its own line right after the chain. The tag's margin shows `5 sets · 5 chains` and about how long a set lasts; each exercise's margin, history and bests count every chain.
  - **Without a count**, each line keeps its own sets, as before.
- **Rep-equivalents:** holds and reps on one scale, **1 rep-equivalent per 2 s held** (a paused rep counts the rep and its pause). A hold under 2 s isn't a hold: it adds nothing and is marked `under 2 s`. It's a bookkeeping convention for comparing days, not a claim that a 2 s hold loads you like one rep.
- **Time under load (estimate):** on pages with a counted compound, the footer adds the estimated time under load: holds as written, about 3 s a rep (or your tempo), and 2 s per switch between exercises.
- **Notes in quotes:** a line in quotes (`"Good session, elbows fine"`) or a quote at the end of an exercise line (`Lever Rows 2x8 "last set shaky"`). Quoted text is plum and doesn't affect the numbers. On the calendar, the first click on a logged day previews its exercises and notes; a second click or OPEN opens it. The workout list shows each day's first note.
- **Notes:** lines starting with `-` (or anything without numbers).

The margins:
- **Left:** the line's total, e.g. `36 · +10kg`, `50 s` or `18/side`.
- **Right:** compared with the last time you did that exercise:
  - **▲** more (reps, seconds or load);
  - **=** the same;
  - **▼** less;
  - **★ BEST** a new best set;
  - `new` the first time.
- **Footer:** exercises, sets, reps, seconds held and rep-equivalents for the page; with compounds, also chains and the estimated time under load (hover for the longest set).

## The side panel
- **LAST TIME** (Ctrl+R shows or hides the panel): the last sessions of the exercise on the caret line, its best set and a volume chart.
- **REFERENCE** (Ctrl+E): which built-in exercise TrainLog matched (`L-sit RTO support` is the Turned-Out L-Sit), the muscles and tendons it loads (the same profile the Progress book uses, with its evidence note), related exercises or its progression ladder, how to write it, and your history. On a `[Compound]` tag it shows the chain: reps, holds and rep-equivalents per chain, and the time-under-load estimate.

## Tab
- **Part of a name:** `pis` + Tab gives `Pistol squat`. Your own exercise names come first, then the built-in list of 131: rings, legs, general strength and core.
- **After a whole name:** Tab fills in last time's numbers (`Ring row` → `Ring row  3x12 @ +10kg`), so you only change what changed.
- **Block tags:** `[co` + Tab gives `[Core]`.
- **On a greyed (planned) line:** Tab marks it done as written and moves to the next planned line.

## Starting today's workout
**TODAY** on the Training book (or Ctrl+N, or a day in its calendar) offers:
- **Same as last time:** your last session, with its numbers.
- **Routine: ...:** any page in the Routines book, with your last numbers for each exercise.
- **Blank page.**

Copied lines are **planned**: greyed and not counted until you change them or press Tab on them.

## Rest timer (top bar on training days)
- **REST 2:00** with **-** / **+**. Click the chip to start or stop it.
- **Each exercise remembers its own rest.** When you start a new exercise line (Tab finishes the name, or you move onto it), the chip lights up gold and shows that exercise's name and rest. Change it with - / + or **Alt+Up / Alt+Down**, and it's remembered.
- **Starting the countdown:** Settings > REST TIMER chooses *Start after each set* (Enter at the end of a line with sets starts it) or *Only when I click it*. Desktop defaults to clicking; phones will default to after each set.
- Writing `rest 1:30` on a line also sets that exercise's rest.

## LAST TIME (Ctrl+R)
The panel beside the page follows the exercise you're on. It shows:
- its last 5 sessions;
- your best set;
- a small volume chart.

## Stats
- **Exercises** (Ctrl+K → type an exercise, or "exercises"; also **EXERCISES + CHARTS** on the Training card and calendar):
  - every exercise you've logged, with its sessions, the last time you did it and its best set.
- **One exercise:**
  - every session, newest first, each compared with the one before it (load first, then reps or seconds);
  - your best set;
  - a 12-week bar chart of volume per week (this week in gold).
  - Click a session to open that day on that line. **ALL SESSIONS + CHART** in the LAST TIME panel goes straight there. Esc goes back where you came from.
- **This week vs last week:** sessions, sets, reps and time held, on the Training card and calendar. Weeks start on Monday, and one-sided exercises count both sides.
- **EXPORT CSV** (on the stats screens, or Ctrl+K → "Export every set as CSV"):
  - one row per set, oldest first: `date, book, routine, exercise, set, value, unit, failed, load_kg, load, tempo, per_side, rest_s`.
  - lb loads are converted in `load_kg`; `load` keeps what you wrote.

## Bodyweight, gym and powerlifting
- **Profile** (SETTINGS → PROFILE, also asked on first run): bodyweight, height, sex (optional, only for DOTS), what you train (Tab suggests those exercises first; ROUTINES gets an example).
- **Weigh-ins:** write `Bodyweight 76.4kg` (or `BW 168lb`, `Weight 76.4`) on a training day. The margin says *weigh-in*. Each workout's ratios use the last weigh-in on or before that day, else the profile weight, so old ratios don't change when your weight does.
- **Strength vs bodyweight** (LAST TIME, exercise stats, the exercises list, CSV):
  - **EXACT** (default): barbell / dumbbell / machine = load ÷ BW (bench 100 kg at 75 kg = 1.33×BW); bodyweight moves = (BW + added) ÷ BW (pistol @ +28kg = 1.37×BW).
  - **EFFECTIVE ≈**: also leaves out body parts that don't move: push-ups 0.64 BW (force-plate measurement), pull-ups / dips / HSPU 0.95, pistols 0.94, squats 0.88 (segment-mass estimates). Shown with ≈. Exercises without a figure use EXACT.
  - **Holds** (levers, planche, supports) show added weight as % BW (`+7% BW`): leverage, not mass, sets their difficulty.
- **e1RM** (Epley) from sets of 1-10 reps. For weighted bodyweight moves it's estimated on body + load and shown as the added weight (`e1RM +36kg`).
- **Gym lines:**
  - a weight per set: `Bench press  100x5, 110x3, 120x1` (a first number over 15, a decimal, or kg/lb means weight; `3x5` stays sets × reps); `225lb x 5 x 3` = 3 sets. Weights without a unit use your UNITS.
  - `RPE 8` / `RIR 2`; `@ 80%` of your estimated max (the margin shows `80% ≈ 140kg`).
  - dumbbells: `@ 2x30kg` or `@ 30kg DBs` (load = one dumbbell; ratios count both).
  - Your own exercises: `@ +10kg` (signed) is added to your body; `@ 100kg` is a weight lifted.
- **Exercises screen:** BODYWEIGHT (latest weigh-in, change, chart) and POWERLIFTING (heaviest squat / bench / deadlift, total, DOTS, and the same from e1RMs). These are gym bests, not meet results.
- **Ladders:** Front Lever Row goes Tuck → L-Sit → Advanced Tuck → Full (`Lever Rows (L-Sit)`, `tuck lever row` and a plain `Front lever row` (= Full) all match). Its stats page shows the ladder: your best on each rung you've logged, the one you're on, and **next**. Lever rows are rowed with your feet in the air, so your whole body is lifted. Ring rows have your feet on the floor (part of your weight), and `Ring row (feet elevated)` about 75%. Progress counts them that way.
- 202 built-in exercises: rings, legs, core, general strength, gym (dumbbell, cable, machine) and powerlifting variations.

## Progress (muscles and tendons)
The **Progress** book sits on the top shelf next to Training and Notes. It's always there and can't be deleted. Open it for a live view of what your logged training did. Every number is recomputed from your training pages.
- **Body map:** front and back figures, each region tinted by working sets. Hover a region for its muscles.
- **MUSCLES:** working sets (per week over LAST 4 WEEKS) vs the same window before, plus the load index.
  - Working sets come from your log. Every set counts except sets under a `[Warm-up]` tag; a compound set counts once per exercise, not once per chain.
  - A muscle the movement loads strongly (weight ≥ 0.75) counts the set as 1, moderately (0.5–0.74) as ½. This is the fractional counting used in training-volume research.
  - Only the exercise → muscle mapping is inferred.
- **Load index:** time under tension (reps × (tempo + your pause), or hold time) × effort × √(load relative to bodyweight), spread over the movement's muscle and tendon weights.
  - This is the shared `pocketlog_core` model, the same one Fit uses. It's a planning estimate.
  - **Timing:** your written tempo (`t3-1-1`, or four fields `t3-1-2-1`), else about 3 s a rep, plus a written pause (`(5s hold)`). Holds and pauses under 2 s don't count, as on the page.
  - **Effort:** RPE if written, else 10 − RIR for reps, else RPE 7 (counted as an estimate). No bodyweight logged: 70 kg, also counted as an estimate. The summary says how many sets were estimated.
  - **Assistance:** a known assistance (`@ -15kg`) lowers the load. Sets with unknown assistance (`@ band`, exercises named *Assisted…*) keep their time but get no load points; their rows show `+` (a minimum) or `--`.
- **TENDONS:** the load index for the last 7 days vs the weekly average of the 4 weeks before.
  - At 1.5× or more (or a tendon newly loaded) the row says *worth easing in*. Tendons adapt more slowly than muscle, but this is a heuristic, not an injury prediction.
  - **Partial data:** if working sets with unknown assistance load a tendon in the 4 weeks before, its comparison is withheld (the average would be too low). If they're only in this week, the week's total is a minimum: a caution it already reaches still shows (*at least +N%*); otherwise it's withheld. Warm-up sets don't count.
  - Comparisons start once you have 2+ earlier weeks; until then it says *building baseline*.
- **EXERCISE TIME** (tap MUSCLE TIME / TENDON TIME): for each muscle and tendon, the time spent in exercises that involve it, split into moving, estimated motion, paused and static time, with training days and how many working sets had an effort written. Rows overlap (one exercise counts toward every tissue it involves), so they don't add up, and they aren't measures of strain.
- **Exercise page:** the best-set card names the movement family (e.g. *Vertical pull*), compares your latest working set with your best earlier *matching* set (same exercise, reps, tempo, pause and load type: "90% of prior matched best", not a % of 1RM), and for planches and iron crosses shows a reference shoulder torque from the lever model (standard proportions, no assistance).
- **NOT COUNTED:** your own exercise names that have no movement profile.
  - Names written a bit differently (plurals, a variation in brackets) are matched automatically: *False Grip Pull-ups* → False Grip Pull-up, *RTO Support (Wide)* → RTO Support.
  - **ASSIGN** picks the movement an exercise is most like. It's saved per exercise and can be changed.
- **Weekly pages:** when a week ends, a page with that week's analysis is written into Progress, then left alone. Write your notes under `[Your notes]`; they're never overwritten.

Profiles come from `addons/pocketlog_core`: the rings and barbell sets, plus `general_anatomy_profiles.gd` for gym, leg and core work. The weights are anatomical inference and haven't been validated; each profile says so.

## Books and libraries
A library is **one person's** logbook, with one profile:
- **Training** (exactly one): one page per day, with a calendar. All your history, stats and weigh-ins come from here.
- **Notes** (exactly one): anything that isn't a workout. Ctrl+J opens its quick page.
- **Progress** (exactly one): the analysis above.
- **Programs**, as many as you like, on their own **PROGRAMS** shelf. Each program book is something you follow, e.g. *Upper/Lower Split*, and its routines are pages, e.g. *Upper Body*, *Lower Body*.
  - The dashed **+** (or + PROGRAM in the sidebar, or Ctrl+K → New program) makes one. **+ ROUTINE** adds a routine to it. DELETE moves it to `.trash`.
  - TODAY in Training lists every routine as *Program › Routine*. Routines never count as training: lines you start from are planned (grey) until you confirm them.

Training and Notes can be renamed and recoloured but not deleted. Libraries from older versions are tidied when they open:
- Scratch becomes Notes.
- An extra training or notes book merges into the one Training / Notes. Days merge by date; a day in both gets the other book's lines under `[From <book>]`.
- The emptied book goes to `.trash`. Program books are kept as they are.

**Someone else's training:** SWITCH LIBRARY on the shelf (bottom bar).
- Name this library (e.g. "Sam's Logbook", shown on the shelf), create a new one for another person (`Documents\Logbook - <name>`, with its own welcome questions and profile), reopen a recent one, or open a library folder.
- Libraries are plain folders: copy one to back it up or hand it over.

**IMPORT** (`.logbook`): a program comes in as its own program book (share programs with friends). Someone's Training or Notes merges into yours: Training by date, Notes as pages.

The card, sidebar, Ctrl+K find, history (Ctrl+H), focus (F11) and display size (Ctrl+= / Ctrl+- / Ctrl+0) work as in InkWell.

## Sync with your phone (Wi-Fi)
Keeps the library on the PC and the one on your phone the same, over your own Wi-Fi: no cloud, no account, no other app.
- **Pair once.** On the PC: **SETTINGS > SYNC WITH PHONE > PAIR A PHONE** shows a 6-digit code (and this PC's address). On the phone: tap **SYNC** on the shelf; it lists the PCs running TrainLog on the Wi-Fi (or type the PC's address), tap yours and type the code. The first time, Windows may ask to allow TrainLog on private networks: allow it.
- **First sync** asks once which library to keep: **USE THE PC'S LIBRARY ON THIS PHONE** (suggested for a new phone), **USE THIS PHONE'S LIBRARY ON THE PC**, or **COMBINE BOTH**. Whatever is replaced is copied to `.backups/before-first-sync <time>` first (COMBINE BOTH backs up both).
- **After that, one tap:** SYNC copies what changed, both ways, and says `SYNCED: 3 up, 5 down`. The PC only needs TrainLog open (with **Keep sync on while TrainLog is open**, on by default once a phone is paired); a page open on the PC reloads by itself, and its unsaved edits are saved first.
- **Changed on both:** the same training day is merged line by line. Anything else edited on both is kept twice: the copy is a page named `<page> (conflict PC <date>)`, labelled *PC's version* in the lists and the calendar, with **KEEP THIS ONE** / **DELETE THIS ONE** on it. A copy of a training day isn't counted in stats while the original is there.
- Deleted pages travel too (the other side keeps them in `.backups/sync-deleted <date>`). **FORGET** (in SETTINGS on either side) unpairs. The shelf footer shows `phone synced 2 min ago` (PC) / `last synced ...` (phone).

## Settings
- Writing font and text size.
- Display size.
- **UNITS** (kg / lb): how load changes are shown.
- **REST TIMER:** start after each set, or only on click.
- **DEFAULT REST** for new exercises.
- **SYNC WITH PHONE** (PC) / **SYNC WITH PC** (phone): pairing, paired devices with FORGET, keep sync on.

## Build / test
- Exe: `build_exe.bat` (double-click) → `build\windows\TrainLog.exe`.
- Tests: `bash tools/run_tests.sh <godot.exe>` (each test gets its own APPDATA; never touches `Documents\Logbook`).
- Third-party notices: `godot --headless --path . -s res://tools/make_notices.gd` rewrites `THIRD_PARTY_NOTICES.txt` from the running Godot (its engine libraries) plus the bundled fonts. Run it after updating Godot or adding a font or data file.
- Sync screens: `godot --path . -s res://tools/sync_shots.gd -- --which=pc|phone --out=<dir> [--phone] --ui-scale=1 --size=1280x800` (run with APPDATA pointed at a temp folder; sync stays on 127.0.0.1). Test: `tests/sync_ui_smoke_test.gd` (a PC and a phone TrainLog in one process, real taps).
- Screenshots: `godot --path . -- --log-root=<dir> --screen=shelf|book|page|journal|newworkout|settings|settings-sync --ui-scale=2 --size=1280x760 --shot=<png>` (add `--sync-local --sync-user=<temp dir>` so a screenshot never listens on the network or reads your pairs). Sample library: `godot --headless --path . -s res://tools/make_demo.gd -- <dir>`.

The rings exercises come from PocketLog's exercise catalog (copied, read-only). TrainLog stores workouts locally.

## Privacy
TrainLog has no accounts and no cloud: your workouts stay in plain text files in the library folder you choose. The only network use is the optional update check and, if you pair a phone, the sync between your own PC and phone on your local Wi-Fi (every request signed with a key made at pairing).

## Licence
TrainLog is free and open source under the [MIT licence](LICENSE.txt), copyright (c) 2026 Isaac Flores. It is built with the [Godot Engine](https://godotengine.org) (MIT) and bundles the Press Start 2P, Atkinson Hyperlegible, Lora and Courier Prime fonts (SIL Open Font License). Every third-party licence is listed in [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt), and in the app under **Settings > ABOUT > LICENSES**.
