# TrainLog: design

TrainLog is a plain-text workout notebook in the same 8-bit style as InkWell and TapeDeck. You write a workout the way you would on paper. TrainLog reads the lines and fills the margins with totals, comparisons with last time and personal records.

Mockup: `docs/mockup/Logbook Mockup.html` (frames A to D). Screenshot: `docs/mockup/shots/board.png`.

## 0. Status
- **Phases 1 and 2 are done** (Dec 11):
  - Forked from InkWell.
  - The workout page: parser, margins, Tab, planned lines, LAST TIME, routines, the start dialog and the rest timer.
  - Tests: `tests/parse_smoke_test.gd` (40 lines) and `tests/workout_flow_smoke_test.gd` (real input), plus InkWell's adapted tests.
- **Phase 3 (stats) is done** (Dec 11):
  - `scripts/screens/exercise_screen.gd`: the exercise list, one exercise's sessions plus a 12-week chart, and `week_card`.
  - `LogIndex.exercises / week_totals / weekly / csv`.
  - Entry points: Ctrl+K EXERCISES group and actions, LAST TIME's `LastMore`, the Training card's `CardStats`, the calendar's `JournalStats`.
  - Test: `tests/stats_smoke_test.gd`.
- **Bodyweight + gym** is done (Dec 11): profile + first-run question, weigh-in lines, EXACT/EFFECTIVE ×BW (catalog `kind` + sourced `bw` fractions, `bw_sources` in exercises.json), e1RM, gym grammar (weight×reps, RPE/RIR, % of e1RM, dumbbell pairs), POWERLIFTING card with DOTS, CSV columns. Test: `tests/bodyweight_smoke_test.gd`.
- **One person per library** is done (Dec 11):
  - Exactly Training / Routines / Notes (`LogStore.book_of_kind`). Extra books merge on load (`merge_book`, days by date under `[From <book>]`, emptied folder to `.trash`). Scratch becomes Notes (id `scraps`, quick page `Scratch.md`).
  - No book create/delete UI. Import merges by kind. SWITCH LIBRARY: name, new, recent, open folder; the recent list is `user://libraries.json`.
  - Week summary and stats button only on the calendar. Weigh-ins on planned lines are ignored.
- **Program books** (Dec 11): Training and Notes are one each; ROUTINES are program books (kind `routines`), as many as you like, on a labelled PROGRAMS shelf (`shelf_label` meta in `bookcase.gd`). The + slot makes a program; only programs can be deleted. An imported program becomes its own book. Style examples are their own program books.
- **Progress book** (Dec 11):
  - A static top-shelf book (id `progress`). It has a live view (`screens/progress_screen.gd`, `ui/body_map.gd`) and one frozen page per finished week (`LogBody.write_week_pages`).
  - The analysis is `scripts/log_body.gd` on the shared `addons/pocketlog_core`, a git subtree. It uses `PocketTrainingLoadService` plus the rings, barbell and new general anatomy profiles.
  - Each exercise's `profile` is set in exercises.json. Your own exercise names are fuzzy-matched; ASSIGN choices go in state.json under `profiles`.
  - Hard sets use 1 / ½ counting by weight, excluding [Warm-up]. Tendon caution fires at ≥1.5× the prior 4-week average, once there are 2+ earlier weeks.
  - Test: `tests/progress_smoke_test.gd`.
- **Phase 4 (phone) done Dec 13, checked on the S25** (`org.trainlog.app`):
  - **Storage:** first launch asks where the library lives. **USE DOCUMENTS/Logbook** asks for Android's "All files access" and keeps the same folder layout as the PC (`Documents/Logbook`, visible in the Files app; copy it or use the export pack to move pages). **KEEP IT IN THE APP** needs no permission but is removed on uninstall. The choice is in `user://phone.json`; `scripts/app_phone.gd` (`AppPhone`) holds all phone-only code.
  - **Layout:** the UI is scaled so the screen is ~400 logical px wide (S25: 2.7x; the desktop display-size setting is hidden, TEXT SIZE still works), portrait only. Top-bar buttons fold into MORE, two-column screens stack, dialogs wrap their choices, buttons are taller, and nothing runs off the right edge (`tests/phone_smoke_test.gd` checks every screen at 400 x 860 with `AppPhone.simulate`; `--phone` does the same for screenshots).
  - **Keyboard:** everything sits above the on-screen keyboard; a key bar under the page has the keys the phone keyboard hides.
  - **Back gesture** steps back (page -> book -> shelf); on the shelf it saves and leaves. The app saves when it goes to the background.
  - **Build:** `build_apk.bat` (or `tools\build.bat apk|all [install]`) -> `build/android/TrainLog.apk`, debug-signed, arm64.
  - **Key bar:** TAB (finish a name / fill last time), `x` `,` `s` `@` `kg` `%` `f` `"`, LAST TIME (a sheet under the page, closed by default) and the rest timer (- / REST / +; starts after each set by default on the phone).
  - Exercise stats scroll as one column (list, then charts); Progress puts the body map above the tables, which drop their note column (a tendon caution tints the name).
- **Wi-Fi sync with the phone** (Dec 22, branch feature/sync-ui; spec and engine notes in `docs/SYNC.md`):
  - **PC:** SETTINGS > SYNC WITH PHONE: this PC's name, PAIR A PHONE (6-digit code + this PC's LAN address while pairing; pairing ends when Settings closes), paired phones with FORGET, *Keep sync on while TrainLog is open* (a device choice in `user://sync_prefs.json`, on unless turned off, so on after the first pairing), and the Windows private-network note. The `SyncHost` listens while a phone is paired and that is on, or while pairing. The shelf footer says `phone synced 2 min ago` (nothing if never paired).
  - **Phone:** SYNC on the shelf top bar (44 px, never folded into MORE) and `last synced ...` in the footer. Not paired: a pairing screen (UDP discovery list + typed address), the code, then the first-sync choice (three modes, suggested one marked). Paired: one tap, a progress line, then `SYNCED: 3 up, 5 down` as a toast, or a notice with OPEN buttons for conflict copies, or the error in plain words with TRY AGAIN. SETTINGS > SYNC WITH PC: the PC with FORGET, SYNC NOW.
  - **Reload after a sync** (`LogApp.reload_from_disk`): a fresh `LogStore` + `LogIndex`; the open page reopens if it changed, other screens rebuild (after an open dialog closes). The PC reloads on `synced`, or 2 s after the last file if a sync was cut off; an incoming `state.json` is taken at once so a later save can't write old settings back.
  - **Unsaved edits (3.5), the safe choice:** the PC saves the open page before answering any signed request (`SyncHost.request_started`), so the phone always sees the edits and its upload is refused with 409 (`X-If-Sha256`) if the page changed meanwhile - the next round merges it or makes a conflict copy. If a new version still lands on a page with unsaved edits, the edits stay on the page and the incoming text becomes a conflict copy (`LogSync._keep_edits`). Nothing is overwritten either way.
  - **Conflict copies** are pages: labelled *<peer>'s version* in the shelf card, book list, sidebar, the Training list and the calendar's day preview (each version's OPEN opens itself); a banner on the copy offers KEEP THIS ONE (its text goes into the original, whose old text stays in history) / DELETE THIS ONE (to `.trash`). `LogIndex` keeps a training-day copy out of stats while its original exists (`_copies`), so sets aren't counted twice.
  - **Device-only state:** the engine's list is kept as is (`last_book`, `last_page`, `recent`, `carets`, `window`, `settings.ui_scale/font/size/sidebar/check_updates/rest_auto`). Everything else in `state.json` is the person's (units, bodyweight, style, rest per exercise, profiles, library name) and syncs. The only new device choice, *keep sync on*, lives in `user://`, not in the library.
  - **Android:** `permissions/internet=true` (the phone sends a broadcast and gets a unicast answer: no multicast lock or Wi-Fi permissions).
  - **Tests:** `tests/sync_ui_smoke_test.gd` (PC + phone apps in two SubViewports on 127.0.0.1, real taps); screenshots via `tools/sync_shots.gd`.
- **Next:** phase 5 (optional PocketLog pack), not started.
- **Implementation notes:**
  - The training-log kind keeps InkWell's id `journal` (calendar and date pages); `LogStore.KIND_LABELS` shows TRAINING / ROUTINES / NOTES.
  - `LogParse` (`scripts/log_parse.gd`) reads lines. `LogIndex` (`scripts/log_index.gd`) reads every training page (cached by mtime, rescanned at most every 1.5 s).
  - `LogWorkoutEdit` (`scripts/ui/workout_edit.gd`) draws the margins and handles Tab.
  - Planned lines are stored as front matter `planned: [json list of line texts]`; editing a line or pressing Tab on it removes it from the list.
  - Rest per exercise lives in `.logbook/state.json` `rest{key: seconds}`.
  - Exercise identity = `LogParse.key_of(name)`: lowercase, aliases expanded (`adv` → advanced, `FL`, `RDL`...), punctuation dropped, words sorted.

## 1. Decisions so far
| Question | Answer |
|---|---|
| Name | **TrainLog** (not PocketLog-branded) |
| Base | A **new app built from InkWell's code**; PocketLog Fit is left as it is |
| Platforms | **Desktop first**, then an Android build for the S25 |
| PocketLog / XP | Fit stays as it is. TrainLog can export a PocketLog pack later (phase 5); until then it's fully standalone |
| Units | **Both kg and lb.** Write either on any line (`@ +10kg`, `@ 25lb`). Comparisons and bests convert to kg internally. Settings > UNITS sets the unit TrainLog uses when it fills numbers in and in stats |
| Rest timer | Off by default on desktop, on by default on the phone. **Starting a new exercise shows its rest time so you can change it** (see 3c) |
| History | **Start fresh**; no import from PocketLog Fit |
| Exercises | Rings (81 from `pocketlog_core`) **plus legs**, general strength and core (see 3e) |

## 2. What carries over from InkWell (already built and tested)
- **The library:**
  - The bookcase shelf with its **+** slot, the card for the selected book (OPEN / + PAGE / EDIT / DELETE) and the SAVED IN footer.
  - The same layout as TapeDeck's library.
- **Navigation:** the sidebar, the Ctrl+K find box, Ctrl+N and the `...` page menu.
- **Writing:** one Markdown file per page (front matter + body), atomic saves, history snapshots, the journal calendar and focus mode.
- **Display:** DPI-aware scaling, narrow-window layout and themed popups.
- **Tests:** the real-input tests and the build script.

## 3. What's new: the workout page

A page is one workout. In the **Training** book (a journal-type book) its title is the date. Example (sample data):

```
[Pull]
Front lever adv tuck   5x10s
Ring row   3x12 @ +10kg   t3-1-1
Ring pull-up   8, 8, 6f
- left elbow a bit cranky, keep row tempo slow

[Core]
L-sit   12s, 10s, 10s
```

### 3a. Line grammar
The parser is forgiving: anything it can't read is just a note.

| You write | Means |
|---|---|
| `[Pull]` | A block tag, like InkWell's section tags (Tab autofills them) |
| `Ring dip  3x8` | 3 sets of 8 reps |
| `Ring dip  8, 8, 7` | Sets listed one by one |
| `Front lever adv tuck  5x10s` / `L-sit 12s, 10s` | Holds in seconds (`s`, `sec`, or `1:30`) |
| `@ +10kg` / `@ 25lb` / `@ band` / `@ -15kg` | Load: added, assisted (band or negative) |
| `t3-1-1` | Tempo, written down-pause-up as in Fit |
| `6f` / `6!` | A failed or not-clean set (the number still counts) |
| `- text` or any line without numbers | A note; no margin numbers |
| `rest 2:00` | Rest between sets (shown, not totalled) |
| `[Compound] 5x1` + one pass per line | A chain done back to back, 5 sets of 1 chain (`3x3`, `3, 3, 2f`, `rest 3:00`, `· 3s transitions`; or a bare `5x1` line after the chain). Each line's numbers are one pass; history counts every chain (`LogParse.parse_page`) |

- **Rep-equivalents:** 1 per 2 s held (`HOLD_S_PER_REP`), holds under 2 s count nothing (`HOLD_MIN_S`). A convention for comparing days, not a load model.
- **Time under load:** an estimate (holds as written + 3 s a rep or the written tempo + 2 s per switch), shown only for pages with a counted compound. The Progress book's load index still comes from pocketlog_core per bout; transitions aren't in it.

- **Exercise names:** the text before the first number. Names match the 81-exercise rings list from `pocketlog_core` (copied in, read-only), plus every name you've already written. Matching ignores case and punctuation, and has aliases such as "adv tuck FL" → Front Lever (Advanced Tuck).
- **Unknown names** are fine. They become your own exercises, and you get "use the name you wrote before?" suggestions.

### 3b. The margins (InkWell's syllable/rhyme gutters, adapted)
- **Left gutter, total for the line:** `36 reps` or `50 s`, plus `· +10kg` when there's load.
- **Right gutter, compared with the last time you did this exercise:**
  - `▲` green: more reps, more seconds, or more load at the same reps.
  - `=` grey: the same.
  - `▼` muted: less. It's shown, never coloured as a warning.
  - `★` gold: a new best set.
- **Block tag lines** show the block's total time under load and total reps.
- **Footer:** "6 exercises · 21 sets · 128 reps · 2:40 under load · SAVED".

### 3c. Writing help
- **Tab finishes exercise names**, with a greyed suggestion like section tags (`fr` → `Front lever adv tuck`). It ranks names you've used recently first, then the catalog.
- **Tab right after a name fills in last time's numbers** as a starting point (`Ring row` Tab → `3x12 @ +10kg`), so typing only means changing what changed.
- **New workout from a routine:** pages in the **Routines** book (e.g. "Pull day") are templates. `+ PAGE` in Training, or Ctrl+N, offers "Blank / Same as last Pull day / From routine...". The new page copies the exercises with last time's numbers, greyed until you confirm each line by editing it or pressing Tab.
- **Rest timer (desktop and phone):** a small timer in the top bar. It starts when you finish a set line (Enter after a number). It's off by default on desktop and on by default on the phone (Settings).
  - **Rest is per exercise.** Each exercise remembers the last rest you used for it. A new exercise starts from the default in Settings (2:00).
  - **When you start a new exercise line** (Tab finishes the name, or you type a name and a space), the rest chip shows that exercise's rest, highlighted, with **- / +** (15 s steps). On desktop, **Alt+Up / Alt+Down** change it without leaving the keyboard. The highlight fades after the first set.
  - Writing `rest 1:30` on the line also sets it, and it's remembered for next time.

### 3e. Built-in exercises (`data/exercises.json`, read-only; your own names are added as you write)
- **Rings:** the 81 from `pocketlog_core` (supports, levers, planche, cross, dips, rows, muscle-ups, L-sits...).
- **Legs:** squat, front squat, goblet squat, pistol squat (+ assisted / box), shrimp squat, Cossack squat, Bulgarian split squat, lunge, reverse lunge, walking lunge, step-up, sissy squat, Nordic curl (+ eccentric), Romanian deadlift, single-leg RDL, deadlift, hip thrust, glute bridge, single-leg glute bridge, hamstring curl (slider/ball), leg extension, leg curl, leg press, calf raise, single-leg calf raise, tibialis raise, wall sit (hold), box jump, broad jump, jump squat, Copenhagen plank (hold).
- **General strength and core:** push-up, pike push-up, handstand push-up, bar dip, pull-up, chin-up, row, bench press, overhead press, hanging leg raise, toes-to-bar, dragon flag, plank, hollow hold, arch hold, ab wheel.
- Each entry has a `measure` (reps / seconds), an optional `per_side` flag (pistols, split squats; the margin shows "8/side"), and aliases (`RDL`, `BSS`, `SL RDL`, `FL`, `MU`).

### 3d. Side panel: LAST TIME (replaces InkWell's rhyme panel)
- Follows the exercise on the caret line. It shows:
  - the last 5 sessions of that exercise (date, sets);
  - your best set;
  - a tiny sparkline of volume per session.
- It's hidden in focus mode and on narrow windows. Ctrl+R toggles it, as rhymes did.

## 4. Books
- **Training:** a journal, one page per day, with a calendar. The shelf card shows each day's totals.
- **Routines:** your templates.
- **Scratch:** notes, as in InkWell.
- You can add your own books with **+**, e.g. "Rings cycle Jan–Mar" or "Running". The kinds are training log, routines and notes.
- **Shelf card for Training:** recent sessions listed as "Tue, Dec 8 · Pull · 21 sets". OPEN goes to today, creating today's page if needed.

## 5. Stats (kept small, phase 3)
- **Exercise page** (Ctrl+K → an exercise name): every session that has the exercise, best set, and volume per week over 12 weeks as a pixel bar chart.
- **Week summary** on the Training card: sessions, sets, reps and time under load for this week vs last week.
- Export to CSV: one row per set.

## 6. Phone (phase 4, S25)
- Same app and same files, exported to Android.
- **Layout:** single column; the sidebar is a drawer; the LAST TIME panel is a bottom sheet you tap open from the line.
- **Quick-key bar above the keyboard:** `x`, `,`, `s`, `@`, `kg`, `f`, `Tab`, `Same as last`, plus the rest timer.
- **Files:** the library lives in `Documents/Logbook`, which is visible in the Files app. PC and phone stay the same with **SYNC** over Wi-Fi (see Status and `docs/SYNC.md`); `.logbook` packs (SEND / IMPORT) are for backups and sharing; there's no cloud.

## 7. Storage
- `Documents/Logbook/<Book>/<page>.md`, with front matter `date`, `routine` and `updated`. The body is the text exactly as written. Parsing is always recomputed and never stored, so editing the text is the only truth.
- `.logbook/` holds settings, history snapshots and your exercise aliases.
- Tests point `root_override` at a temp folder and never write to the real Documents.

## 8. Phases (each done when its tests pass and it's checked in screenshots)
1. **Fork.**
   - Copy InkWell into `projects/logbook`, rename (window, wordmark placeholder, folders), and add the default books Training, Routines and Scratch.
   - Remove the lyric-only parts: rhymes, syllables, the TapeDeck link and the PocketLog inbox.
   - The shelf, sidebar and find box all work. *Done when the InkWell-derived tests pass under the new name.*
2. **Workout page.**
   - Parser (with unit tests on 40+ sample lines), both gutters, footer totals, Tab for exercise names and last numbers, the LAST TIME panel, and routines as templates.
   - *Done when a real-input test writes a session and the margins match hand-computed values.*
3. **Stats.** The exercise page, the week summary and CSV export.
4. **Phone.** The Android export, the phone layout, the quick-key bar and the rest timer. *Done when checked on the S25.*
5. **(Optional) PocketLog pack.** Parsed sets are written as `pocketlog.activity` set records, so PocketLog can award XP. Not decided yet.

## 9. Open questions
- **Wordmark and icon art:** an art-agent brief once the name is final (a placeholder text wordmark until then).
