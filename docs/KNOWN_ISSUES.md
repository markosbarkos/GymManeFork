# Known issues and open work

> Documented on 2026-12-30 from branch `next-update`, commit `45a7356` (version 1.1.0+28).

What is broken, unproven, unfinished or outdated, and what to do about it. Remove an entry when it is fixed and add the fix to `CHANGELOG.md`.

**Proven** means that it was seen in a test or follows directly from the code. **Not proven** means that nobody has checked it yet.

## 1. Faults in the app

### 1.1 The streak does not know the course's rest days (proven)

- **What happens:** someone who follows the course exactly, for example every second day, never gets a streak over 1. After a rest day it is 0 or 1 again.
- **Why:** `_streak()` in `lib/state/stats_state.dart` lets a day pass only when it is marked as a day off, or when the person has an own weekly plan or rotation. The course is newer and was not added there. The weekly goal does follow the course (`course_state.dart`), so the option "Streak by weekly goal" gives the right number.
- **Tested on 2026-12-30:** workouts today and 2, 4 and 6 days ago with a course running give a streak of 1.
- **Suggested fix:** while a course is on, let the days between two course workouts pass, up to the day the next one was due, or count by the weekly goal while a course is on. Add a case to `test/course_test.dart`.

### 1.2 No way to mark a sick, travel or rest day unless a hidden Home card is on (proven)

- **What happens:** the only way in is a long press on a day in the week card on Home (`showDayOffSheet` in `home_screen.dart`). That card is off by default since 1.1.0. Two help answers ("How do I mark a rest, sick or travel day?", "Why did my streak break?") still tell people to press a day on Home.
- **Suggested fix:** open the same sheet from a place that is always there, for example a day in Progress or History, and correct the two answers. In the course "I'm sick" already covers sickness.

### 1.3 The blood pressure page cannot be opened (proven)

- **What happens:** `lib/screens/pressure_screen.dart` works, but no button leads to it since the tape measurements were removed (`163c634`). They were its last way in. Saved readings stay in the data and in reports.
- **Same reason:** body temperature, floors and elevation are still in the code but cannot be switched on, because the list only offers what a Mi Band can fill (`HealthMetric.offered`).
- **Suggested fix:** ask the owner whether blood pressure is wanted. If yes, a row in "Health data"; if no, remove the page and keep the saved readings.

## 2. Not proven yet

| What | Detail | What to do |
|---|---|---|
| **1.1.0 on a real phone** | The build is green: 1,988 tests passed, 6 skipped. It was never opened on a real Android system by the developer, because the owner chose to skip that. The last version checked on Android 16, 15 and 14 was 1.0.7 with the fixes in `9cef1b8` | If the owner reports a crash or something odd, run `apk.yml` with `phones=true` first |
| **The check scripts for 1.1.0** | `coach_check.sh` is new, `workout_check.sh` and `pages_check.sh` were rewritten. They ran against a stand-in, not on GitHub's test phones | Expect small corrections in the scripts at the first real run |
| **The numbers of the course** | `hardness.dart`, the step factors and the days per week are careful choices, not measured values. Long simulations stay inside the limits | Listen to how the course feels after some weeks. `course.log` in the saved data shows every decision |
| **Reps when going by time** | They come from the tempo, nobody counts them. That is why by sets is the default | Nothing. Known and accepted |
| **Web, iPhone, watch, own server** | Not built or opened since the fork began. The shared code changed a lot | Do not promise them. Build them before anyone uses them |
| **Other phones and bands** | Made for one Mi Band 11 and one Android phone. Other bands of the family should work the same way | Check with the person who reports |

## 3. Limits that cannot simply be fixed

- **The Xiaomi connection is not official.** Xiaomi can change it any day. The app must then say that signing in did not work and go on with Health Connect. `test/xiaomi_test.dart` holds fixed examples to compare with.
- **Mi Fitness decides when data arrives.** GymMane can wake it, but the band must have synced with it first.
- **"A little" on the muscle map** exists for 165 of 606 exercises. For the others no fitting study was found. Do not fill the gap with guesses.
- **Vitamins** are unknown for some foods. The sum then shows a plus.

## 4. Outdated or untidy in the repository

| What | Where | What to do |
|---|---|---|
| README text and pictures show the app before 1.1.0 (the pictures are from 1.0.5) | `README.md`, `docs/screenshots/` | New pictures of 1.1.0 and a new description when the owner wants it |
| Contribution guide of the original project | `CONTRIBUTING.md` (says to run `dart format`, "350+ tests", an old folder list) | Follow `AGENTS.md` and `docs/DEVELOPMENT_GUIDE.md`. Rewrite it if the fork ever takes contributions |
| `main` still holds 1.0.0 | GitHub | Move it only if the owner asks. The page of the repository therefore shows the old README |
| No releases | GitHub | APKs are only build artifacts and disappear after 90 days |
| Guides for the watch, server and AI access describe the original | `WEAR.md`, `SELFHOST.md`, `MCP.md` | Leave them |
| Unused code | `lib/widgets/tool_art.dart`; `kHeatKinds` and `kColdKinds` in `lib/models/recovery.dart`; `reportHasNutrition` in `lib/services/report_content.dart`; `askLink` and `openNoteLink` in `lib/widgets/dialogs.dart` | Delete with the next change in that area |
| 8 style hints of the analyzer | `figure_engine.dart` (4), `course_state.dart` (2), `nutrition_state.dart` (1), `profile_facts.dart` (1) | Harmless. Must not become more |
| Two generations of design | listed in section 17 of `docs/DESIGN_SYSTEM.md` | Page by page, when one is rebuilt anyway |

## 5. Tests that fail only in some places

In a sandbox without Android, plugins or real files these fail or are skipped, on GitHub they pass: `wear_test` (heart rate, compressed data), parts of `body_hit`, `garmin_import`, `gym_pass`, `kitchen` when compiled for the web instead of the Dart VM. Check with a build on GitHub before you believe a failure there.

## 6. Open wishes of the owner

None of this is in the app. The order is the owner's to give.

### 6.1 Weekly recap, month next to month, automatic journal (on hold)

The owner likes the design, but wants to **think the recap through together before anything is built**. Order: recap, then months, then journal, because the journal is made from the recaps.

- A card on Home once a week: workouts, sleep, steps, protein, "See my week".
- **Your week:** days with a workout; the best workout, sortable by overall, sleep, heart, oxygen, stamina; sleep, steps and protein against the week before; deep and REM sleep in their healthy range; vitamins; one thing for next week.
- **Why it was your best:** sleep the night before against the usual, heart rate, blood oxygen, stamina, a pattern if there is one.
- **Month next to month:** sleep, steps and stress against the last month.
- **Journal:** saves each recap by itself and shows patterns over months and years.

The picture `docs/plans/weekly-recap.webp` shows the approved structure. Its numbers are made up and its look is from before 1.1.0: use today's design system, and no medals, because they were removed.

### 6.2 Vitamin pills (on hold)

Pills next to the vitamins from food. No details were agreed. Powders and other supplements stay out.

### 6.3 More exercises without equipment (later)

91 were added in 1.0.5. The owner said that this is enough for now and that it can grow later. Each needs a drawing.

### 6.4 The rest of "My workouts" in the new look (on hold)

The first page has it. The editor, plan sharing and AI pages still have the older look. The feature itself stays.

### 6.5 Pairing the band with GymMane itself (only an idea)

It would replace Mi Fitness, including its band updates. Research in December 2026: Gadgetbridge could not read the Band 11's sleep yet and has no HRV for Xiaomi bands. Needs the owner's clear yes.

### 6.6 Guided cooking (only a maybe)

Do not design, plan or build it until the owner asks.

### 6.7 Open question

Should a workout that someone picks by themselves move the course forward? The owner called it "very debatable". Built for now: the summary offers "Count for your course" when at least 60% of today's moves were done. Nothing counts without that tap.

## 7. The original project has moved on

Version 2.10.0 came out on 2026-12-27, with 65 commits after our starting point. Nothing of it is in this fork. By their titles, these could be worth a look. They were **not** read or tested, and the same part may have changed here:

| Commit | Title |
|---|---|
| `2c9ad5b` | Better imports from other apps |
| `afcfbf3` | Safer backups and shared plans |
| `edffa90` | Pasted meals are read better |
| `524168e` | Nutrition: supplements, batches and meal times counted right |
| `1efe02b` | Records and days counted the same everywhere |
| `fd7287f` | Picking a workout back up keeps everything, and days with two routines stay done |
| `24b2e11` | Routines: supersets stay linked and a cleaner editor |
| `c6a219c` | Skipping the last exercise left a second time ends the workout |
| `0117d6f` | Voice says the right exercise in a chain and after skipping one |
| `12bf406`, `d803e8e` | Photos from the gallery keep their own date |
| `9aa400a`, `9f7d03f` | Editing a recovery session keeps its exact time; a timer under 10 seconds is not saved |
| `b0dcf5e` | Gyms: plates that are not standard show up too |
| `badf819` | The comma in big numbers is no longer cut off |

Not of interest here: widgets, medals, translations, measurements, snow, the web server.

## 8. Recommended next steps

1. Fix 1.1 (streak), 1.2 (day off) and decide 1.3 (blood pressure).
2. Hear how 1.1.0 runs on the owner's phone, then fix what shows up.
3. Look through the upstream fixes in section 7, one by one.
4. When the owner is ready: talk about the weekly recap.
