# Architecture

> Updated by Claude (QA audit) on 2026-12-31 for `next-update`, version 1.1.2+30.

How GymMane works inside. For "which file holds X" use [CODEBASE_MAP.md](CODEBASE_MAP.md), for what each screen does use [FEATURE_REFERENCE.md](FEATURE_REFERENCE.md).

## 1. The short version

- One **Flutter** app (Flutter 3.41.9, Dart 3.11) in `lib/`, with native **Kotlin** bridges in `android/`. Android is the product. iOS, web, Wear OS and a small server come from the original project and still sit in the repository.
- **Everything works offline.** The app has no account and no server of its own. The only thing it ever calls on the internet is Xiaomi, and only after the person signs in with Xiaomi.
- One global object, `fit` (`FitState`), holds all state. Screens listen to it and call its methods.
- All data is one JSON text in `SharedPreferences`, plus media files in the app's folder.
- Navigation is a string (`fit.route`) with a small stack. There is no `Navigator` for pages, only for sheets and dialogs.

```mermaid
flowchart LR
  subgraph Phone
    UI[screens and widgets] -->|calls| FIT[fit: FitState and its mixins]
    FIT -->|notifyListeners| UI
    FIT --> STORE[(SharedPreferences: gymmane_v1)]
    FIT --> MEDIA[(media files)]
    FIT --> SERV[services: plain Dart logic]
    FIT <-->|MethodChannel| KOT[Kotlin bridges]
    KOT <--> HC[Health Connect]
    KOT <--> NOTIF[Notification and foreground service]
    KOT <--> BLE[Bluetooth heart rate]
    KOT <--> KEYS[Android Keystore]
  end
  BAND[Mi Band] --> MIF[Mi Fitness app]
  MIF --> HC
  MIF --> XIA[Xiaomi servers]
  XIA -->|after the Xiaomi sign-in| SERV
```

## 2. Start

`lib/main.dart`:

1. Edge to edge, transparent system bars.
2. In parallel: `Store.instance.init()`, `MediaStore.init()`, `AlarmStore.init()`, `RestAlarm.instance.init()`.
3. `GraphicsMode.load()` and `AppIcon.load()`, and `DeviceKind.isWatch()`.
4. `fit.openStore()` reads the saved data. `fit.guided` is false on a watch (the watch keeps the older manual workout page).
5. `fit.addListener(_sessionSideEffects)`: on every change the live notification, the recovery notification, the screen-on flag and the heart rate sensors are brought in line with the state.
6. On a watch: `WearApp`. On a phone: `BandJob.listen()`, `AutoBackup`, `WatchPhone`, `QuickTiles`, `HeartStrap`, `LibrePodsHrm`, then `GymManeApp`.
7. `GraphicsMode.watchFirstFrame()` tells the native side that a frame was drawn (section 13).

`bandSync()` in the same file is a second entry point (`@pragma('vm:entry-point')`). Android starts it without any screen for the hourly sync (section 8.4).

`lib/app/gymmane_app.dart` builds the `MaterialApp` (themes, text size, calm motion, keyboard guard). `lib/app/app_shell.dart` is the frame around all pages: it shows `OnboardingScreen` until `fit.onboarded`, otherwise background, page, bars, the small bar of a paused workout, and handles back, incoming files, opened links and the regular checks for band data.

## 3. State

### 3.1 One object, many mixins

`lib/state/fit_state.dart` defines

```dart
class FitState extends FitCore
    with ToolsState, LibraryState, SettingsState, NotesState, PlacesState, GymPassState, MeasuresState,
         MomentsState, TimelineState, StatsState, XiaomiState, StepsState, RecoveryState, HealthState,
         CircuitState, NutritionState, RestState, ReportState, RoutinesState, LevelState, TimeState,
         WorkoutState, GuideState, CoachState, CourseState, FeatsState, TodayState { … }

final fit = FitState();
```

Every mixin is a `part of 'fit_state.dart'` in `lib/state/`. **The order matters:** a later mixin can use and override earlier ones (each file names what it needs in its `on` clause). `FitCore` (`fit_core.dart`) is the base: `ChangeNotifier`, routes, saving, units, memoised results, and empty hooks (`healthSave`, `courseTidy`, `afterSave`, …) that later mixins override.

Why one object: it came with the original app and it keeps everything consistent (a finished workout changes recovery, the course, the reminder and the health export in one step). Keep it that way. Do not add Provider, Riverpod, Bloc or a second store.

### 3.2 Rules inside the state

- Change fields, then `_persist()`, then `notifyListeners()`.
- `_persist()` waits 400 ms and saves once. `persistNow()` saves at once (used when the app goes to the background and after important steps). Both raise `_dataRev`.
- Costly results use `_remember(key, build, extra)`: cached until the data, the number of sessions or `extra` changes. Pass every other input in `extra`, or the result can be stale.
- Weights are stored in **kg**, distances in **km**, heights in **cm**, times in **seconds**. Units are only for showing: `weightLabel`, `distanceLabel`, `heightLabel` and the `…For(id)` variants for exercises with their own unit.
- Days: use `todayDate()`, `dayOf()`, `shiftDays()`, `daysBetween()`. They respect the person's own start of the day (`dayCutoffHour`, 0 to 6) and clock changes. Never subtract `DateTime`s and divide by 24 hours.
- The workout clock is `fit.clock` (a `ValueNotifier`), so that a running second does not rebuild the whole app.

### 3.3 Logic without the app

Rules that can be tested alone live in `lib/services/` and `lib/models/` as plain Dart, and the mixins only feed them: `course.dart`, `muscle_rest.dart`, `sleep_need.dart`, `feats.dart`, `stress_help.dart`, `kitchen.dart`, `shake_mix.dart`, `vitamins.dart`, `trend_math.dart`, `exercise_match.dart`. Put new rules there too.

## 4. Navigation

- `fit.route` names the page, `AppShell._screen()` maps it to a widget. Tabs: `home`, `exercises`, `health`, `nutrition` (`FitCore.tabs`).
- Other routes: `progress`, `train`, `session`, `exercise-detail`, `settings` (this is the **profile** page), `preferences` (this is **Settings**), `preferences/<general|training|alerts|home|data>`, `about`, `moments`, `passes`, `routines` (**Custom workouts**), `make-workout`, `ai-plan`, `week-plan`, `routine-edit`, `my-workout`, `places`, `timeline`, `compare`, `history`, `workout`, `recovery`, `ready`, `course`, `make-course`, `setup/<step>`.
- `pushRoute(r)` opens a page and remembers the last one with its `PageStorageBucket`, so back returns to the same page **at the same scroll position**. `popRoute()` goes back. `_openTab` switches tabs without piling up duplicates. At most 24 entries are kept.
- A page that shows an object (an exercise, a routine, a logged workout, a month) also stores that object: `pageOf(route)` and `pageBack(route, of)` in `fit_state.dart`. If the object is gone, that entry is skipped.
- Android back: `PopScope` in `app_shell.dart`. A running workout is paused and parked. A finished one is saved. Then the own back of a page with steps (`setupBack`: introduction, `make-workout`, `ai-plan`), then `fit.handleBack()`. On Home with an empty stack the app closes.
- Sheets and dialogs are real routes on the root `Navigator` (`showAppSheet`, `showAppDialog` in `lib/widgets/glass.dart`).

**To add a page:** add the route in `_screen()`, a `go…()` in the right mixin that calls `pushRoute`, a title in `_compactTitle()` if the page scrolls, and `pageOf`/`pageBack` if it depends on an object.

## 5. Saved data

### 5.1 Where

| What | Where |
|---|---|
| Everything the app knows | `SharedPreferences`, key `gymmane_v1` (one JSON object) |
| Copy of data that could not be read | key `gymmane_v1_aside` |
| Device settings and sync metadata | `gm_<name>` preferences. Treat them as private. `gm_pendingWorkouts` (refused, to send again), `gm_goneWorkouts` (deleted, to take out again) and `gm_foodLeft` hold Health Connect record ids on this device only |
| Photos, videos, GIFs | `<app documents>/exercise_media/` (`MediaStore`) |
| Own alarm sounds | `AlarmStore` |
| Auto backup settings and sync ledger | keys `autoBackup`, `syncLedger` |
| Xiaomi keys | encrypted by a key in the Android Keystore (`XiaomiBridge.kt`), never in the JSON, never in a backup |
| Result of a background sync | `<app support>/xiaomi_inbox.json` |
| Graphics fallback | native preferences `gymmane_graphics` |

`FitState.toJson()` is the full list of saved keys. The most important ones: `profile`, `sessions` (logged workouts), `routines`, `weeklyPlan`, `custom` (own exercises), `bodyweight`, `measures` (blood pressure, body fat), `nutrition`, `steps`, `health` (with the Xiaomi data inside), `recovery`, `coach` (places, items, free times), `course`, `feats`, `level`, `bySets`, `live*` (a workout in progress).

### 5.2 Adding a saved field

1. The field in the right mixin, with a default that means "not set".
2. Read it in `loadFromStore` or `_loadToggles`. Accept missing and wrong values, never throw.
3. Write it in `toJson`, only when it is not the default.
4. Read it in `applyBackup` too, unless `_loadToggles` already does.
5. Clear it in `resetAllData`.
6. If two devices can change it, check that `packages/sync/lib/sync.dart` merges it well, or list it in `_localOnly` if it belongs to one device.
7. A new field of `LoggedSession` or of a logged exercise must also go into `_sessionParts`, because each workout's JSON text is cached and only rebuilt when these parts change.
8. Add it to a round-trip test (`test/persistence_test.dart`, `test/backup_complete_test.dart`).

### 5.3 Never lose data

- `openStore()` loads the whole text. If a part throws, it loads key by key, keeps what works, sets the original text aside and shows "Some data couldn't be opened. A copy is kept."
- When a save fails (a full phone), `Store.troubled` becomes true and the app says "Couldn't save. Is your phone's storage full?". The next change tries again.
- A manual backup needs a profile object and a workout list. A watch message uses a separate sessions-only format. Never make the manual import accept a partial sync message.
- The settings picker calls `restoreBackupJson` or `restoreBackupZip`. They share one import lock with `mergeBackupZip`. ZIP stages media and the alarm under new names. The caller snapshots state before staging and checks for intervening changes. The check excludes keys in `syncLocalOnly`.
- Passing `previous` to `tryApplyBackup` stages the parsed values in memory. The caller must then await `saveStagedBackup(previous)`. On Android, `persistNow` returns that particular preference write's result. On failure the caller keeps the old files, restores the snapshot and rewrites the preference cache. A second failure leaves the save warning active. Success publishes changes, updates reminders and permits file cleanup. Synchronous `importJson` alone cannot confirm a disk write.
- The Android preference acknowledgement does not guarantee recovery across power loss. App termination between staging and cleanup can leave unused files. The web server path merely queues a push.
- A workout opened again from the history carries the original inside the running workout (`WorkoutSession.reopened`, saved as `ro`; `fromHistory`, saved as `fh`). It comes back when nothing was ticked or the workout is thrown away, also after Android closed the app.
- Removed features leave their old data alone. Tape measurements are gone from the app, but `_tapeOnce` still carries saved ones through every save and backup.
- Exercises that were merged keep working through `packages/sync/lib/merged_exercises.dart` and `withMergedExercises`.

- **Files go last.** A photo, video or sound is deleted only after the text that no longer names it was saved (QA-100). A new file gets its final name only when it is complete (QA-109c).
- **`health.aside`** holds the days and nights of health values that are switched off. Nothing in the app reads them. They come back when the value is switched on, and go with "Delete everything" (QA-180).
- **`course.open`** holds the finished course workout until "How was it?" is answered. It is settled once: on a second device the course's own count decides (QA-061, QA-201). Only a finished session may be treated as that summary (QA-200).
- **A workout opened again** is in every backup, although it stands outside of `sessions` while it is open (QA-186b).

### 5.4 Fast with years of data

- Anything worked out from the whole history goes through `_remember(key, build)`. It is kept until something changes (`_dataRev`).
- Never search `sessions` or `allExercises` inside a loop over sets. `exerciseById` and `isRepsOnly` look things up directly since QA-041, because they are asked thousands of times per page.
- To measure: 1,000 workouts and two years of food and health. Numbers of 2026-12-30 are in [QA_REPORT.md](QA_REPORT.md), section 7.

## 6. Workouts

```mermaid
flowchart LR
  PICK[course, routine, muscles or one exercise] --> S[WorkoutSession: exercises and sets]
  S --> G[GuideState runs GuideClock]
  G -->|work, rest, turn, learn, again| G
  G --> F[finishSession: LoggedSession]
  F --> R[recovery, course, achievements, records, Health Connect]
```

- **Live workout:** `WorkoutSession` with `SessionExercise` and `SessionSet` (`lib/models/live_session.dart`), kept by `WorkoutState`. It is saved all the time under `live*`, so it survives the app being closed.
- **The guide** (`lib/state/guide_state.dart`, clock in `lib/models/guide.dart`) runs it. Phases: `ready` 5 s, `work`, `rest`, `turn` (other side), `learn` 20 s (three short steps before a new move, only in the course), `again` 10 s ("Ready?" before the next exercise, only in the course).
- **By sets or by time:** `goesBySets(id)` in `lib/state/level_state.dart`. By sets is the default: the person sees the reps and presses Continue, nothing counts down. By time the set runs on a timer and everything moves on by itself. Exceptions that the app decides: holds, cardio and moves that can't be counted always go by time; heavy barbell and weighted moves always go by sets.
- **Amounts:** Easy, Medium and Hard set 2, 3 and 4 sets and the seconds in `levelSeconds`. Seconds and reps are turned into each other with `paceOf(id)` (3 s per rep, 4 s with weight, own values in `kRepPace`), the same tempo the drawing uses.
- **What a set asks for:** with written sets `_fromPlan`, else `_toLevel`. The progression sets the reps only when there are earlier sets, or a wave with its weight; on the first day the written reps count. `_writtenNext` works out weight and reps from last time and the written reps, for "Add weight", the open last set and the general "Add reps"; `_fromPlan` and `nextTarget` both use it, so the workout and "Next time" agree. Without written reps `_missed` compares with the level. `askedReps(id)` is the number for moves by sets, with its own start for very hard ones (`isHardMove`, `kHardOwn` in `hardness.dart`).
- **Ready-made plans:** `applyTemplate` finds each move, `_standIn` replaces what the place does not have (`kStandIns` first, then `alikes`), `_letGrow` switches the progression on for new barbell lifts, in plans with `grows: true` also for lifts done or planned before. `slow` on a line is the number of reps when the slow pull-up stands in. `sides: true` on a line counts both sides in that workout only. Existing workouts are never touched.
- **Breaks outside the course:** `_restBetween` in `guide_state.dart` asks in this order: inside a superset 0, the break of the set, drop sets, rest-pause and clusters, "Rest between exercises", then `_roundBreak`. That one takes the person's break (`_ownBreak`: workout, exercise, general setting, also after cardio) and only without one the automatic break: `_autoBreak` for warm-up sets (`kBreakWarm`, `kBreakWarmLast`), else `autoRest(id, set)` in `level_state.dart`, which looks at the weight and reps of the set (`ownLiftBreak`: `kLightTimes`, `kHeavyTimes`, `kHeavyReps`) or at the hardness of the move. After a drop set the longest automatic break of the sets it belongs to counts. After a round of a superset the longest break of the moves since the last jump set counts. If the last move of the round has a break of the person, that one counts. Before an exercise outside the superset `changeBreak` shortens the automatic ones, the same function as in the course. `restFor(id)` is the break without a set, for the older page and the watch.
- **Where a break is shown:** `usualBreak(id)` for an exercise, `breakIn(routine, slot)` for a workout and the plan PDF. `usualBreak` uses the first real set of the next workout. `breakIn` walks through the planned workout to the break that really follows the round of that set, so each exercise of a superset shows the same number, and an exercise with one set shows the break before the next exercise. `roundOf` gives the exercises of a round: the sheet writes the break to the last one, because that one counts. Do not show `restFor` where the guide runs.
- **Minutes before the start:** `minutesOf` gives the workout's id to `secondsFor`, so that its own breaks and sides count on Home too. Where a workout by sets goes straight on (inside a superset, before a drop set, between the sides without "Rest between sides"), `_ahead` counts nothing. Only the course still counts 5 s there, because the size of its workouts hangs on these minutes. The plan PDF uses `minutesOf` as well.
- **When the phone slept:** the clock compares real times, not ticks. If a timed set ended more than 10 seconds ago (10 minutes for sets), the workout pauses instead of racing ahead.
- **Outside the app:** `LiveWorkout.sync()` sends the state to `LiveNotifier.kt` and `LiveService.kt` (a foreground service), which show the notification with Pause and Continue. Taps that arrive while Flutter is not running are kept and replayed.
- **Finished:** `finishSession()` builds a `LoggedSession`, `saveAndExit()` stores it and opens Home. A course workout first shows "How was it?".
- **The older set-by-set page** still exists for workouts that are entered by hand and on the watch (`fit.guided == false` or `session.manual`): `lib/screens/log_screen.dart`, `lib/wear/`.

## 7. The course (the coach)

A training plan that is made after the introduction, never ends and changes itself quietly. It works offline with plain rules, so every change can be explained and tested. There is no machine learning model in it.

| File | Holds |
|---|---|
| `lib/services/course.dart` | the pure logic: steps, answers, pauses, JSON |
| `lib/catalog/course_moves.dart` | the ladder of moves for push, pull, legs, hips and core, spare moves, small extras, and the exercises that stay out |
| `lib/services/breaks.dart` | how long the break after a set is |
| `lib/catalog/hardness.dart` | how hard each exercise is, and how much each muscle works (Most 1.0, Some 0.5, A little 0.2) |
| `lib/state/course_state.dart` | picks today's moves, knows the days, listens to the workout |
| `lib/screens/course_screen.dart`, `lib/widgets/course_sheets.dart` | the timeline and its sheets |

- **Steps.** A part has 20 steps (`kPartSteps`): Start, Base, Build, Grow, Advanced, Advanced 2 and so on without an end. Every step is one small change: longer sets, shorter breaks, one more set, or one new move (every fourth step). Everyone starts at step 1 with the easiest moves. The kind of a step is fixed when it begins (`names`), and a step only gets a name that is true for this person: without a really new move, or without room for another set, it is "Longer sets".
- **Moving on.** A step needs 4 good workouts on Easy, 3 on Medium, 2 on Hard in part Start, later 6, 4 and 3. Good means: not ended early, not answered "Too hard", and at least 3 of 5 main moves done to 60%. "Too easy" saves one workout, and so does doing every main move at its longest set. A step with a new move waits once after two times "Too hard" in the last three workouts.
- **The answer** ("Too easy", "Just right", "Too hard") shifts seconds by a small factor (`kEaseStep` 1.046) and breaks by about 13% (`kEaseRest`). One answer fades out over 4 steps. The same answer twice stays, a lasting "Too hard" gets a tenth smaller with every step. The opposite answer only changes the next workout by half. The same answer three times takes one step out or repeats one; at most one repeat waits. If only some moves were too much, those get easier and the others only half as much.
- **Breaks** fit the set that was done (`breakAfter`, always whole 5 seconds):

  | After | Break |
  |---|---|
  | the easiest moves (own hardness up to 3), up to 30 s | 20 s |
  | middle body-weight moves | about 25 to 55 s, by hardness (9 s for each point) and length of the set |
  | the hardest body-weight moves | 60 to 75 s |
  | small lifts for one joint | 45 s |
  | big lifts (`isBigLift`) | 60 s, 75 s at twice the first weight, 90 s from three times on |
  | from 65 years on | 10 to 15 s more |

  When the next exercise works other muscles, the break is two thirds of that, at most 30 s (45 s from 65 on) and 45 to 60 s after a big lift (`changeBreak`). It is worked out when the set ends, so a swap, a skip or a jump gets the right one. "Ready?" adds 5 s after a break under 30 s and 10 s after a longer one. When the next move is new, its page with the three steps is the break: 20 s, or as long as the break when that is longer, without "Ready?".
- **Breaks for this person.** `restOf` is a scale around 75 (`kCourseRest`): 75 means the breaks of the table, 60 four fifths of them. The step "Shorter breaks" has 60, "Too hard" adds, "Too easy" takes away. "Not yet" twice in one workout adds 10 for all moves (`restBy`). Who skips at least half of the breaks of one kind of move (at least 2 of that kind and 3 in the workout) with more than a quarter left gets 10 less for that kind (`cutBy`: easy, hard, lift for small lifts, bigLift), down to 30, so 20 s become 10 s after a few workouts. A big lift stays at 60 s or more unless the person skips the breaks after big lifts; then the floor is 45 s, and 60 s from twice the first weight on. A workout without a skipped break of that kind, or with a pause of 10 s or more in one, gives 10 back; "Too hard" and "Not yet" twice give 20 back at once (`easeBreaks`). "Shorter breaks" is only the name of a step when a main move really loses 5 s.
- **A set that was not finished** (under 70% of its reps or seconds, `kShortShare`): the break after it is at least 45 s after easy moves, 60 s after other moves and small lifts, 75 s after big lifts (`breakWhenShort`; two thirds before other muscles, as always). The next sets of that move ask for what was done; `SessionSet.full` keeps the planned number, so the result is still measured against it. Such a break teaches the course nothing.
- **Breaks and hardness.** `hardnessToday` gets the scale (75 or 60), not the seconds of the break. 75 is the usual break of every move, so the shorter breaks changed no reps, sets or tired muscles.
- **Results win over words.** Each exercise has a hidden skill factor (0.7 to 1.4, 9 decimals) that follows what was really done. After a set that was not finished the next one is never longer than what was done, and after "Too hard" it is at least 5% less. Otherwise it grows by at most 15%, 2 reps or 5 seconds.
- **A move that goes badly twice** (under 60%, or "Too hard" with fewer than 4 reps) or is left out twice makes room for the rung below for 8 workouts (`down`). Then it comes back like a new move.
- **New moves start small:** 8 reps or 20 seconds, 2 sets, its three steps are shown first. Nothing else gets harder in that workout. No plan is under 4 reps or 10 seconds (3 for slow lowering moves).
- **Weights.** First weight: `firstWeight` (half of it under 16 and from 65 on), or a safe part of what the person lifts in similar moves, if that is more (below). Done as asked: 2 reps more next time. The next weight comes when 6 reps of it fit (8 under 18 and from 65 on), or at the longest set. In the first three uses it goes up one step at a time, so a weight that is too light is left behind quickly. "Too easy" takes one step at once, but not under 18 and from 65 on, where it counts like "Just right". Never heavier after "Too hard", in a light week or the workout after it, or together with a new move. After more than 28 days without the lift it is only heavier when similar lifts have shown more in the last 84 days, the lift never fell back from a heavier weight, the person kept training and the last time was neither short nor "Too hard", and then with 8 reps. Someone who does all reps with less than planned (one kettlebell, one pair) gets more reps at that weight first (`owned`, kept 12 weeks, only for that place). A lift that always rests longer than 28 days still grows, but slowly (`_comesRarely`). The top is the first weight times 4 (2.5 under 18, from 40 on, or with an unusual BMI), and in part 1 to 3 only 1.5, 2.5 and 3.5 times (`courseMostKg`). Barbell and overhead lifts come from the third part on, never under 16 or from 65 on for the bar.
- **A safe part of similar lifts** (`_startKg`). Similar: the same muscle and the same kind of movement (`kSameKind`: lunges and leg presses count as squats, also when the catalogue files them under the hips like the curtsy lunge, then with the smaller part; deadlifts as hinges), last used within 84 days (`kStartDays`). Its last weight, brought to 8 reps (at most 12 reps count), divided by its own usual first weight, times the usual first weight of the new lift, times 0.7 (same family, no freer tool), 0.55 (another family or a freer tool) or 0.4 (from two sides to one side or in turns). After "Too hard" 0.95 of that, after a break 0.8 or 0.6. The highest result counts, never over `courseMostKg`, never under the plain first weight, rounded down to a weight the person has. Not for or from assisted machines, the type Weighted and lifts without a usual first weight. All these numbers are the app's own judgement, not from a guideline.
- **Today's list** (`courseMoves`): the main moves of the step, a second move for the muscle that had the fewest sets in seven days, small extras, a balance move from 65 on, core last. Tired muscles do not change the list: every start gives the whole workout of the plan. `courseMoves(tired: …)` still leaves out what is not fresh (`_fresh`, limit 1.04, `_spare`); only `_heldBack` asks it that way. A second or small move whose muscle already has 20 sets in seven days (`_weekMost`) gives its place to a small move for another muscle. If there is none, it stays, so the number of moves is always that of the plan (`waiting`). For a rack pull a hip move stands in. The same move is never twice in one list.
- **After the last rung** each part brings other main moves: weights and harder body-weight moves in turns (`kCourseWeights`, `kCourseLater`), small and second moves follow their own turns (below). No part is clearly easier than the one before; `course_growth_test.dart` checks 1,000 steps.
- **Two main moves take turns** from step 5 on, so that two days of a kind are never the same (`_leadOf`, `_twin`). A is the move of the step (`_mainOf`, the page of a step shows it), B is another one for the same slot. B comes when the day (all workouts for whole body and core, half of them for upper and lower) plus the slot is odd. With upper and lower days core counts all workouts and half of them together, so that it changes on upper and on lower days. Never B: on a step that brings a new move for the slot, while the slot is a step down, before A was done once, or when the person swapped A. In part Start a B never done before only begins in "Longer sets" or "Shorter breaks".
- **Who may be B** (`_findTwins`). In part Start: 0.55 to 1.1 times as hard as A, same first muscle, no hold, and for push, legs and hips a big move (`kCompound`) or the fixed pair (`kCourseTwins`). Later without weight: at most 1.1 times A (1.0 for a gentler plan), at least 80% of the hardest one that fits (core 70%) and 65% of A (not for pull and core). Later with weight: in part 1 to 5 only `kCourseWeights`, then the big lifts of the catalogue too. Three weights, then one move without; core one to one, or one to three when fewer than three weights fit. A B stays 10 days in part Start, 20 for core, else 30.
- **The end of a workout reads which main move was trained from the workout itself** (`_mainsOf`, from `CourseRun.bases`), not from the plan: the workout is already in the history then, and the plan may name another B. Only a bad A takes its slot a step down (`Course.finish(mains:)`); a B or a second lift never does.
- **Second lifts and small moves** (`_pick`). With upper and lower days two second lifts take turns for 30 days, then two others come; with whole-body days one stays 60 days. The even turn is a known lift of `kCourseWeights`, the odd turn first opens what is new in this part. Small places change after 30 days with weights and 10 without (twice that with whole-body days). A lift that was begun, used under 8 times and last 6 to 21 days ago is finished first (`_unfinished`). A favourite always has the even turn. Two alike moves (same family, same first muscle or group) do not meet while another one fits, and there is never a third move of one kind (deadlifts and hinges are one kind) while another fits. Small moves in turns (`kInTurns`, hardness up to 5.0 and not above the main level) have at least 6 reps, the app's own judgement. Outdoors without a mat a floor move comes at most on every third turn, unless nothing else fits.
- **Pools** (`_makePools`, once per start, the same for everybody). First the lists in `course_moves.dart`, then every strength exercise of the catalogue by first muscle and family. They open bit by bit up to part 30; weights from the catalogue wait by difficulty: Beginner at once, Intermediate from part 2, Advanced from part 4. Barbell squats, deadlifts, hinges and lunges only come as B after part 5 (step 101). Exception: Barbell Romanian Deadlift, in the hand list, from the third part on. Rack Pull is filed under quads in the catalogue but counts as a hip lift in the course (`_worksOn`). Age, BMI, things and barbell rules are still decided by `_suits` and `_canHere` alone. A new exercise without a place makes `course_variety_test.dart` fail.
- **Left out by name** (`course_moves.dart`):

  | Set | What | Why |
  |---|---|---|
  | `kNeedsHelper` (16) | a free bar over the face, on the back or on the front of the shoulders: bench, squat, overhead press, barbell lunges and step-up | needs a spotter; the NSCA rule as secondary sources report it, the original was not read |
  | `kSameMove` (9) | the same movement under a second name | would come twice |
  | `kOddMoves` (25) | upright rows; good mornings with a bar, bent-arm pullovers, one-leg squat with a bar, hack squat behind the legs, weighted bench dip and plank; and moves that train too little or are no set-and-rep move (arm circles, toe touch, flutter kick, squat pulse, handgrip, swim bench, carries) | upright rows: Schoenfeld and others 2011, Strength and Conditioning Journal, advise to stop just below shoulder height. The others are the app's own judgement. The two balance moves in it have their own place from 65 on |
  | `kOnlyWithoutWeights` (3) | self-resisted and towel curls, towel twist | only when no weight of that pool fits here |
  | `kBendsBack` (14) | loaded or repeated bending and twisting of the back | not from 65 on or with the gentlest plan (`_gentle` 2). Guidance for weak bones warns about it (UK consensus statement 2022, PubMed 35577538); 65 as a general limit is the app's own judgement |
  | `kNeverMain` (5) | high plank, bear plank, inchworm, side bends | fine as a small move, never a main move. Assisted machines are never a B either |

- **Short days.** The list is cut to the free time of that day: extras first, then sets, then breaks (at most 45 s under 10 minutes), then moves in turns, so that two workouts together train the whole body. Since the breaks are shorter, more fits into a short day. A course saved before that grows by at most 2 sets from one workout to the next until it has caught up (`fits`, `_growSlowly`). Caught up means that the whole normal list, not an easy, light or tired one, is at most 2 sets longer than the last workouts (`_caughtUp`, looked at when a workout starts).
- **Warm-up** from the second part on: one to three easy moves, about 100 seconds. It counts nowhere, not as a set, an exercise, a skip or in the history.
- **Days.** `courseDay` is one of ask, ready, later, tired, moved, sick, rest, done. `courseNext` is the first free day on which the muscles will have rested, and the only day that Home, the reminder and the summary name. Below 65 a muscle rests 48 hours, from 65 on the hours of section 9 count (up to 96), without the rows for heart rate, nights, blood oxygen, protein and stress (`_restsOf(plain: true)`). When it is today, only later, the day is `later` and `courseAsks` names the time. After three days of waiting, a walk or another own workout no longer moves the course (`_heldBack`).
- **Days a week.** 2 in the first part, 3 in the second (from 40 on or with an unusual BMI only from its middle), 4 from the middle of the third, never closer than the muscles rest. With 4 days the workouts split into upper and lower body. A running course goes up only with a new part. For the first ten steps with a new day one small move stays out.
- **Missed time.** Up to 7 days: nothing. 8 to 28: one set less for a week. 29 to 90: 20 steps back, then one workout for each step up to the old place. More: from the start, the same way. Own strength workouts in between count as training. After being sick: half, building up over 4 workouts. Weights are lowered after 28 days (0.8, after 90 days 0.6).
- **Own workouts:** a hard one takes back a "Yes" or "A few more hours" of that day, so that Home and the phone say the same (`_forgetYes`). A stretch or a walk changes nothing.
- **Health values never reach the course** (the owner, 2026-12-31): nothing in `course_state.dart` or `course.dart` reads sleep, HRV, heart rate, stress or food. `test/person_decides_test.dart` lives the same weeks with good and with terrible values and compares every plan and day.
- **"Train anyway"** (`trainAnyway`) says "Go normal" for today and starts. What was already said for today stays. It does nothing while the person is sick. `courseStarts` tells whether there is a workout to start; the sheet "Start workout" and the sticker use the same.
- **Light week** (`lightUntil`): one set less for 7 days, only after more than a week away. It never comes by itself in the middle of training (the owner, 2026-12-31); the date `easy` that older versions saved is ignored. The first full workout after it brings the sets back, not more reps.
- **Quiet.** The app never announces a change. `course.log` keeps the last 400 changes for finding faults.
- **Saved keys since 1.1.3:** `parts`, `names`, `row`, `down`, `short`, `felt`, `soft`, `exact`, `brisk`, `owned`, and `kg` in the running workout (`CourseRun`); `likedAt` can be negative for a swap made before 1.1.3. All of them are optional, older versions ignore them, and folder sync takes the course as a whole.
- **Saved keys for the breaks:** `cutBy` and `fits` in the course, `bk` (breaks and skipped breaks by kind) and `bl` (kinds with a pause in the break) in the running workout, `fu` in its sets (planned number of a set that was made smaller). The old `r` and `c` are not read any more. `rest` keeps its meaning. All are optional.
- **What is remembered:** lists and doses are worked out once per change (`_remember` with `_planStamp`). A new input of the plan must go into that stamp, else an old list stays. While a slot is a step down its pools are remembered under other keys (`_levels`). `stepAt` asks the app for the name of a step (`_comesTrue`), so nothing below `courseMoveOf` may call `stepAt` or `now`; use `part` or `levelOf`.
- The numbers marked as guesses in the plan (`hardness.dart` except the push-ups) are the app's own order of difficulty. They are never shown as health values.

## 8. Health data from the band

Two roads lead into the app, and they are joined in `HealthState`:

### 8.1 Health Connect

`HealthBridge.kt` reads what other apps (Mi Fitness, Gadgetbridge and others) share: steps, heart rate, sleep, blood oxygen, distance, calories, weight, workouts. It can also write workouts and food. Dart side: `lib/services/health_steps.dart`, `lib/services/health_metrics.dart`.

Mi Fitness does **not** share stress, HRV, breathing rate or resting heart rate there. That is why the second road exists.

### 8.2 Xiaomi

1. `XiaomiSignInActivity.kt` opens Xiaomi's own sign-in page inside the app (only `https` pages of Xiaomi). The password never reaches GymMane's code, and cookies are wiped before and after.
2. `XiaomiEntry` (`xiaomi_entry.dart`) starts waiting for Xiaomi's answer **before** the page opens (otherwise Xiaomi refuses with error 70036) and reports each step to the screen.
3. `XiaomiCloud` (`xiaomi_cloud.dart`) turns the answer into keys, signs and seals every request (one RC4 stream, SHA-1 signature, the same as Mi Fitness), renews the session once a day and finds the region of the account (`cn`, `sg`, `us`, `de`, `ru`, `i2`).
4. The keys are sealed with a key from the Android Keystore (`XiaomiBridge.kt`).
5. `XiaomiSync.pull` (`xiaomi_health.dart`) fetches eight groups: sleep, resting heart rate, stress, steps, heart rate, blood oxygen, calories, workouts. Daily totals go back 14 days, detailed readings 7 days for the heavy ones, 90 days are kept. A group is asked again after 10 minutes.

This way is not official. If Xiaomi changes something, the app must say so and keep working with Health Connect.

### 8.3 Joining both

- A value from the band wins over one from the phone. `BandSource` remembers which app a value came from and when, and the screens show it.
- Data of one Xiaomi account never mixes with another (`XiaomiCloud.ownerOf`).
- Missing stays missing. Nothing is estimated and nothing can be typed in.

### 8.4 When it refreshes

- On opening the app and on returning to it (`freshen`), then a check every 10 seconds while it is open (`_watchBand` in `app_shell.dart`): changes in Health Connect are read at once, Xiaomi every 2 minutes or when new data is likely.
- `BandApp.wake` nudges Mi Fitness in the background so that it uploads, without opening it.
- **Hourly in the background:** `BandSync.kt` (WorkManager, unique work `gymmane.band_sync`, only while signed in). If the app is running, it is asked to refresh. If not, a Flutter engine without a screen runs `bandSync()` with `fit.readOnly = true`. It never writes the app's data. The result goes to an inbox file that the app reads the next time it opens. This is on purpose: two writers would overwrite each other.
- After a workout the app fetches the heart rate and calories of that time and files them with the workout (`fileBand…` in `health_state.dart`).

### 8.5 Heart rate during a workout

`HeartRate` and `HeartStrap` (`lib/services/heart_rate.dart`, `StrapBridge.kt`) read any Bluetooth heart rate sensor, also a Mi Band that shares its heart rate. AirPods work through the LibrePods app (`librepods_hrm.dart`).

## 9. Recovery and stress

**When a muscle is ready** (`lib/services/muscle_rest.dart`, fed by `lib/state/rest_state.dart`). Every logged workout gives each muscle a rest time in hours:

| Reason | Hours |
|---|---|
| Basic rest after strength work | 48 |
| Basic rest after cardio (from 10 minutes at 64% of 220 minus age, or any non-walking cardio without heart data) | 24 |
| Medium or hard workout | +12 or +24 |
| 8 sets or more for that muscle, or 60 minutes of cardio | +12 |
| Leg muscles | +12 |
| Average heart rate at 77% or more of 220 minus age | +12, cardio +24 |
| Age 40 to 64, 65 and over | +12, +24 |
| BMI 25 or more | +12 |
| Each night that was too short or broken | +12 |
| Each night with blood oxygen under 95% | +12 |
| Each day with less than 1.2 g protein per kg | +12 |
| Each day with stress over 50 | +12 |
| Most it can be | 96 |

Helper muscles only get the basic rest. Data that is missing adds nothing, and the sheet names what is missing.

**Used by the pages only.** The course takes the rows for workouts, legs, age and BMI, never the measured ones, and below 65 only the first 48 hours. So the map can still show a muscle as resting on a planned day; the question on Home names the workout and says nothing about the muscles. There is no score and no advice any more. The Health page shows the result as "Resting" and "Fresh" next to "Most this week" (the same minutes as "Trained" on the Muscles page).

**The usual range** (`nightLines`, `sleptLess` in `health_state.dart`): the mean of the last 30 days plus or minus one standard deviation, from 7 values on. `sleptLess` speaks from 14 nights on and only at 120 minutes or more under the mean.

**One night** (`SleepNight.fromRows`): pieces with at most 90 minutes between them are joined before they are filed, so a waking around midnight does not cut a night. The day is that of the last waking. A piece that was saved in the evening is dropped when the whole night arrives (`withoutPieces`); nights saved before are not touched.

**What lowers your stress** (`lib/services/stress_help.dart`) compares the stress of days with and without a workout, enough sleep, breathing, sauna or cold over 90 days, and only speaks when at least 5 days are on each side and the difference is clear.

Sources are in `CREDITS.md`.

## 10. Food

- **The food list** is `assets/data/foods.tsv` (561 foods with calories, macros, 18 vitamins and minerals, amino acids, amounts and one or two sentences on why they are good) and `assets/data/dishes.tsv` (59 ready meals and shakes with ingredients, steps and minutes), read by `lib/services/food_library.dart`. Search folds accents, understands plurals and small typos.
- **State:** `lib/state/nutrition_state.dart` (goals, log, water, own foods, recipes, plans, meal prep, fasting). Models in `lib/models/nutrition.dart`. A `FoodEntry` keeps a copy of the values at the time it was logged.
- **Amounts:** `lib/services/food_measure.dart` shows countable foods as pieces or slices, oils as spoons, and switches to exact grams per food if the person wants that.
- **Vitamins:** needs from Health Canada by age and sex, values from the Canadian Nutrient File with USDA filling gaps (`lib/services/vitamins.dart`). Unknown values stay unknown and the sum shows a plus.
- **AI without a connection:** the app writes a text, the person pastes it into any AI and pastes the answer back. `lib/services/meal_ai.dart` reads JSON tagged `gymmane-meal`, `gymmane-meal-plans` and others very tolerantly and explains what is wrong. The same idea fills routines (`plan_share.dart`) and free times (`free_week.dart`).
- **What can I make?** (`kitchen.dart`), **Shake builder** (`shake_mix.dart`), **Meals that fit** (`mealsThatFit`) are pure functions over the list.

## 11. Exercises and drawings

- `lib/catalog/exercise_catalog.dart` holds the 606 built-in exercises (`kExercises`). 589 of them name their drawing in `art:` (587 drawings, two are shared). The other 17 are sports such as tennis or climbing, they show an icon (`kSportIcons`). Own exercises are `Exercise` objects in `customExercises`.
- Around it: aliases for search and imports, items needed (`items.dart`), short steps (`short_steps.dart`), tempo and special kinds (`guide_moves.dart`), hardness, muscle studies, detailed muscles, ids of other apps.
- **Drawings:** `Figures.load()` reads `assets/figure/body.bin` (one body with skeleton and muscle lines), `gear.bin` (equipment) and `moves.bin` (587 movements as key poses). `FigureEngine` poses the body, hides what lies behind something else with a small depth picture, and returns thin triangles for the lines. `FigureView` paints them with `drawVertices`. It keeps 48 decoded movements and skips frames only when a phone is too slow.
- The bin files are **built**, not written by hand. See section "Drawings" in [DEVELOPMENT_GUIDE.md](DEVELOPMENT_GUIDE.md).

## 12. Native Android

`MainActivity.kt` attaches the bridges. Channel names start with `gymmane/`.

| Kotlin file | Channel | Job |
|---|---|---|
| `HealthBridge` | `health` | Health Connect: permissions, reading, writing, changes, opening Mi Fitness |
| `XiaomiBridge`, `XiaomiSignInActivity` | `xiaomi` | sign-in page and sealed keys; in the background only `load` and `save` are allowed |
| `BandSync` | `band_job` | hourly job |
| `BandApp` | (used by others) | finds and wakes Mi Fitness |
| `LiveNotifier`, `LiveService`, `LiveActionReceiver` | `live`, `live_recovery` | notification of a workout or recovery session, with a foreground service |
| `StrapBridge` | `strap` | Bluetooth heart rate |
| `HeartBridge` | `heart` | heart sensor of a watch |
| `LibrePodsBridge` | `librepods` | heart rate of AirPods |
| `BackupBridge` | `backup` | writing backups to a chosen folder |
| `SoundBridge` | `sounds` | phone sounds for notifications |
| `VoiceBridge` | `voice` | speaking during a workout |
| `NfcBridge` | `nfc` | sticker that opens today's workout |
| `QuickTiles` | `qs` | tiles in the quick settings |
| `ShakeBridge` | `shake` | motion for the water and shaker pictures |
| `GraphicsMode` | `graphics` | safe graphics after a failed start |
| `AppIconBridge` | `app_icon` | choice of app icons (activity aliases) |
| `WatchLinkBridge`, `WearSurfaces`, `GymTileService`, `GymComplicationService`, `WearOngoing` | `watchlink`, `wear` | watch app |
| `IncomingActivity` | none | the door for shared text, files, the sticker, the Health Connect link and planned notifications, see section 14 |
| `MainActivity` | `device`, `haptics`, `incoming`, `open`, `screen`, `rotary` | device facts, shared files, links, screen on |

- `minSdk` 24, `targetSdk` 36. WorkManager is started by `GymManeApplication`, its automatic start is removed in the manifest.
- There are **no home screen widgets**. `GymManeApplication.dropOldFiles` clears what older versions left behind.
- Permissions are in `AndroidManifest.xml`. `INTERNET` is only for Xiaomi.

**Notifications** (`flutter_local_notifications` for scheduled ones, own service for live ones): rest alarm id 1001, photo reminder 1002, fasting 1004 and 1005, training reminder from 1010 and 1100, recovery from 1200. The training reminders are planned 14 at a time, at most 28 days ahead, and again whenever the app comes to the front, the day changes or the time zone changes (`_planReminders` in `app_shell.dart`). Nothing is written when the plan is the same.

## 13. Starting safely

`GraphicsMode.kt` (from the original project, extended here) notes every start and whether a first frame followed. Two early deaths in a row that are not a normal crash switch the app to simpler graphics (Impeller off). A few weak graphics chips get that from the start.

**The crash of version 1.0.1.** The hourly check asked Android to run "only with internet". That needs the permission `ACCESS_NETWORK_STATE`, which the manifest had removed. Android closed the app from a background thread, right after the Xiaomi sign-in and again on every start. Fixed in 1.0.2: the permission is back, the job no longer asks for a network, and `GymManeApplication` gives WorkManager its own threads and handlers, so a problem in background work is logged and can no longer close the app. Lessons that still count:

- Do not remove a permission that a library needs, and do not add constraints to the hourly job without testing it on a real Android system.
- Nothing slow or risky runs before the first frame. Heavy work after a sync is split up.
- A crash fix is proven on a real Android system, not only in tests.

## 14. Backup, import and other devices

### Device boundaries after QA-050 to QA-058

| Path | State and failure behaviour |
|---|---|
| Phone and watch | `WearSync` exports workouts recorded on the watch. `WatchPhone` handles a direct message. `AutoBackup.pull` recognizes the watch device prefix in a folder. Both send a map containing only `sessions` through the merge path. The phone keeps its own settings. A filename identifies a format, never a trusted identity. `WatchLink.exchange` claims its busy flag before checking adapter state and releases it even on early exit. |
| Folder | The merge result is `true` for applied, `false` for already current and `null` for incomplete. Only the first two advance the device time. Do not adopt the remote ledger on a failed write. |
| Health Connect | A refused workout leaves its stable ID on the phone. `loadFromStore` recovers the IDs. `syncHealthExtras` finds the current session and uses the same client ID. Attempts for a deleted session or a superseded request cannot repopulate the queue. Disabling export or resetting data clears it. This is foreground work, with no new background writer. A process killed before the rejection is recorded can still miss a retry. |
| Meal prep | A log entry can be larger than the food left. `FoodEntry.totalGrams` remains the logged amount. The optional `taken` field records a smaller debit, including zero. A legacy entry defaults to its full weight. `NutritionState._takePortion` debits each copy in order. Remove and undo refund the recorded debit. |
| Course on two devices | `mergeTracked` takes the whole course from the device with more workouts when the other one only counted missed days (`_courseAhead`, QA-216). |
| Restore and Health Connect | `healthRestored` asks once for the permissions of the switches in the backup and sends the workouts of the last 30 days that are missing there. It deletes nothing (QA-213, QA-214). |

### The ways into the app

Android keeps the first intent of a task and compares it with the one of the icon. If they differ and a page of Android (camera, picker) is on top, the icon starts a second copy of the app, and both would save. So **every way in starts `MainActivity` with the same MAIN and LAUNCHER intent**: shared text, file, NFC sticker, Health Connect link and planned notifications go through `IncomingActivity`, which carries the content along as extras and clip data. `MainActivity.onCreate` drops old extras when the app comes back from the recent apps. Check with `test/on_android/ways_check.sh` after every change here (QA-184, QA-210, QA-211).

### Other data paths

- **Backup ZIP** (`lib/services/backup_zip.dart`): the JSON plus all media. **Auto backup** writes it to a folder and can keep several devices in sync through a synced folder; `packages/sync` merges two states record by record with a ledger of changes and deletions.
- **Import** (`workout_import.dart` and friends): Hevy, Strong, Lyfta, Liftosaur, JEFIT, StrongLifts, FitNotes, openGym, Flex, GymKeeper, Garmin and FIT/GPX files.
- **Export:** CSV, PDF reports and plans, a `.fit` file for Strava, share cards.
- **Web, server, watch, MCP** (`web/`, `server/`, `selfhost/`, `mcp/`, `lib/wear/`, `wear/`) come from the original project. They compile against the same `lib/`. This fork does not develop them, but changes must not break them: the web build has no `dart:io` features (guards: `kIsWeb`, `onAndroid`, `onMobile`), and the watch uses `fit` too.

## 15. Main dependencies

| Package | For |
|---|---|
| `shared_preferences`, `path_provider` | saved data and files |
| `flutter_local_notifications`, `timezone` | scheduled notifications |
| `phosphoricons_flutter` | icons |
| `path_drawing` | body map paths |
| `audioplayers`, `video_player` | sounds, own videos |
| `image_picker`, `file_picker`, `share_plus`, `url_launcher`, `app_settings` | phone functions |
| `archive`, `crypto` | ZIP, signing |
| `barcode`, `zxing2` | gym passes |
| `intl`, `flutter_localizations` | texts |
| `sync` (in `packages/`) | merging two states |
| AndroidX Work, Wear, Tiles, desugaring | native side |

Avoid new packages. The app is offline and small on purpose. A new one needs a clear reason, an open licence that fits GPL-3.0, and no network use.

## 16. Privacy and security

- No analytics, no ads, no account of its own. The app may only contact Xiaomi, and only after the sign-in.
- Xiaomi keys: only in the Keystore-sealed store. Never print, log, export or commit them. The background channel can load and save them, never delete them.
- Never commit signing keys. The signing key of the builds is the repository secret `APK_KEY`.
- Files from outside (backups, imports, pasted AI answers) are untrusted: parse with limits, never throw into the UI, never overwrite good data.
- `allowBackup` is false, so Android does not copy the data to a cloud.
- Log lines name only the kind of an error (`e.runtimeType`), because an error text can hold a piece of the data.
- What was checked in December 2026: [QA_REPORT.md](QA_REPORT.md), section 5.
