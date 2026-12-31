# Feature reference

> Updated by Claude (QA audit) on 2026-12-31 for the update after 1.1.3 (sections 3, 4, 8, 9 and 11).

What the app does today, how each part should behave, where it lives and what else to check when you change it. Labels in quotes are the words on the screen. File names without a folder are in `lib/screens/`.

**Status words used here**

| Word | Meaning |
|---|---|
| Works | in the app, covered by tests, used |
| Original | came with the original project, still in the app, not developed further here |
| Limited | works, with a known gap (see [KNOWN_ISSUES.md](KNOWN_ISSUES.md)) |
| Planned | does **not** exist. Only listed in section 19 |

No version has been tested by the developer on the owner's own phone. "Works" means tests, a build and, up to 1.0.7, checks on real Android systems.

## 1. The map of the app

```mermaid
flowchart TD
  INTRO[Introduction, 7 steps] --> HOME
  HOME[Home: today] --> COURSE[Your course]
  HOME --> ROUT[Custom workouts]
  HOME --> PROG[Progress]
  HOME --> SET[Settings]
  HOME -->|Start| WORK[Workout]
  EX[Exercises] --> ONE[One exercise] --> WORK
  HEALTH[Health] --> SLEEP[Sleep and other values]
  HEALTH --> USUAL[Your usual]
  HEALTH --> MUS[Muscles and recovery]
  HEALTH --> BAND[Mi Band: sign in and status]
  FOOD[Food] --> ADD[Add food, dishes, shakes]
  WORK --> DONE[Workout logged] --> HOME
  SET --> PROF[Profile]
```

The bar at the bottom holds Home, Exercises, Health and Food. Swiping on the bar changes the tab. It hides on every other page. Food can be switched off in Settings, then the bar has three tabs.

## 2. Introduction (Works)

- **What:** shown until `fit.onboarded` is true. An opening page, then 7 steps: "About you" (date of birth, height, weight, sex), "When are you free?", "Where do you want to exercise?", "What can you use?", "How hard should it be?", "By sets or by time?", "Your band". Then "Your course is ready".
- **Behaviour:** every step is one page with a counter ("1 of 7") and one main button. Free times can be typed per day, copied from another day, or filled in with "Ask AI": the app writes a text, any AI answers, the answer is pasted back. Nothing here asks for a goal, a focus or health problems. That was decided on purpose.
- **Inside:** `onboarding_screen.dart` is the frame, `setup_panes.dart` holds one pane per step (`Setup` enum). Answers go to `CoachState` (free times, places, items), the level and sets or time to `LevelState`, body data to the profile. At the end `CourseState` makes the course.
- **Used again:** the same panes open from Settings › "Your training" (route `setup/<step>`) and from `make-course` for people who had the app before the course existed.
- **Check when changing:** `free_week.dart` (reads the AI answer), `items.dart`, `course_state.dart`. Tests: `onboarding`, `free_week`, `course_screen`, `test/on_android/coach_check.sh`.

## 3. Home (Works)

The optional week row counts a past day with a workout even if a second routine was left. Today can still show unfinished plans.

Tap the Home body map to open the logged workout when one is shown, or Recovery otherwise. The screen reader label includes the destination.

- **What:** one big card for today, two doors under it ("Your course", "Custom workouts"), and in the top row Progress (with the streak) and Settings.
- **The card** has one of nine states (`TodayKind` in `lib/state/today_state.dart`):

| State | Shown when | Buttons |
|---|---|---|
| `parked` | a workout was paused and left | "Carry on" |
| `course` | today's course workout is ready | "What's in it", **"Start workout"**, "Not today" |
| `ask` | a workout is planned for today: "Train today?" with its exercises and minutes | "Not yet", **"Yes"** |
| `wait` | the person chose "A few more hours", or the free time of today is still ahead and the muscles need until then ("Later today") | "I'm ready now" starts the whole workout at once, three dots: how hard |
| `sick` | the course is paused because of sickness | **"I'm better"** |
| `plan` | the person's own routine is planned today | like `course` |
| `rest` | rest day | easy stretch, **"Train anyway"** starts the whole workout at once, three dots: how hard. With an own plan or rotation "Train anyway" starts the workout named under "Next", three dots: the sheet "Start workout". With neither: easy stretch, and that sheet |
| `done` | trained today | "Easy stretch, 3 min", "Train again" |
| `free` | nothing planned and no course | **"Start workout"** |

- "Yes" asks how hard: "Go easy", "Go normal", "A little harder". "Not yet" offers more hours, a rest day ("Still tired, rest until …"), another day, or "I'm sick, pause my course".
- "Light week" stands on the card when today really has fewer sets than usual. That only happens in the first week after more than a week away.
- The card's middle is the moving drawing of the first exercise, or the body map with resting muscles. The small body map lights what the workout trains. A tap opens the list.
- **More blocks** (week with day marks, today at a glance, this week, custom workouts, activity, suggested exercises) exist and are **off by default**. They are turned on and sorted in Settings › Home › "Home cards". Keep them: the owner wants options kept.
- **Inside:** `home_screen.dart`, `today_card.dart`, `today_state.dart`, `course_sheets.dart`. The order of priority is: parked, course, rest day, own plan, done, free.
- **Tests:** `home`, `new_look`, `course`, `rotation`, `weekly_plan`.

## 4. Your course (Works)

- **What:** a timeline of small steps without an end. Part names are Start, Base, Build, Grow, Advanced, Advanced 2 and so on. A tap on a step shows its muscles, moves, sets and break. The three dots hold "Your training", "Pause the course" and "Start over".
- **Behaviour:** the course changes by itself after every workout and never says so. The rules with all numbers are in [ARCHITECTURE.md](ARCHITECTURE.md), section 7.
- **Variety and growth:** main moves, second moves and small moves keep changing after step 80 too, and weights go up. Up to 1.1.2 nothing new came after step 80.
- **Two days of a kind are not the same:** from step 5 on each main move takes turns with another one for the same muscles that is about as hard. The page of a step shows the main move of the step; the list of today shows whose turn it is. A swap of the main move ends its turns, a favourite comes on every second turn of the second and small moves.
- **Nearly every strength exercise that fits the person and the things can come.** What stays out, by name and with its reason, stands in [ARCHITECTURE.md](ARCHITECTURE.md) section 7.
- **Warm-up:** from the second part on one to three easy moves come first. They are marked "Warm-up" and count nowhere.
- **Breaks** fit the move: 20 seconds after an easy one such as six wall push-ups, up to 75 after the hardest body-weight moves, 45 after small lifts, 60 to 90 after big ones. They are shorter before an exercise for other muscles, longer after "Too hard", "Not yet" and from 65 on, and get shorter for whoever keeps skipping them (big lifts keep at least 45 to 60). They come back when the breaks are taken in full again. After a set with much fewer reps than planned the break is longer, and the next set asks for what was done. The list of the day and the sheet of a step name the real range, for example "15 to 30 s break after each set".
- **Today's list:** each move can be swapped for another one that trains the same muscles ("Same muscles, so your course stays on track"). Only moves that suit the person and the step are offered, the known ones first.
- **The person decides, not the numbers** (the owner, 2026-12-31). Sleep, HRV, heart rate, stress and food never change a workout or a day. The course moves or gets shorter only through what the person says: "Not today", "I'm sick", a pause, "Go easy", "Too hard", free times. There is no light week in the middle of training; only after more than a week away the first week has one set less. The rest between two workouts is the plan, not a limit: a start on a rest day or with tired muscles gives the whole workout of the plan, weights and reps go on, and the next day is counted from there.
- **The day** on Home, the reminder and the summary always name the same day.
- **Start over** keeps the parts that were already finished for the achievements.
- **Own workouts count too:** if someone trained by themselves and did at least 60% of today's moves, the summary offers "Count for your course".
- **Inside:** `course.dart` (pure rules), `course_state.dart`, `course_moves.dart`, `hardness.dart`, `course_screen.dart`, `course_sheets.dart`.
- **Check when changing:** `muscle_rest.dart` (tired muscles), `guide_state.dart` (what counts as done), `today_state.dart`, reminders. Tests: `course`, `course_dose` (how much), `course_moves` (which move), `course_when` (which day), `course_pages`, `course_growth` (1,000 steps), `course_variety` (turns, pools, safety), `breaks`, `person_decides` (health values, "Train anyway"), `course_screen`, `coach_inside`, `muscle_rest`, `test/on_android/coach_check.sh`.

## 5. Exercises (Works)

- **The list:** 606 built-in exercises plus own ones. 17 of them are sports, they show an icon instead of a drawing and are used for cardio and workouts from the band. Search understands other names, typos and equipment. Filters: area (Push, Pull, Legs, Core), muscle, equipment, level, type, place, favourites, own, in Custom workouts, archived. Hold a filter to pin it to the bar.
- **Pick several:** hold an exercise and it is picked, from then on a tap picks or takes away. A green tile with a check mark is picked, the stars are hidden meanwhile. The picks stay while searching, filtering and changing the area; an exercise made with "+" is picked too. The bottom bar becomes a bar with how many are picked, **Save**, **Play** and X (on the web it floats at the bottom of the page). Play starts them at once in the order they were picked, with the usual amounts. With a workout open the key is a plus: the new ones go into that workout behind the exercise that is on, and it goes on with the first of them; the small bar of the paused workout is hidden while picking and comes back right after. Save asks only for a name, with one filled in from the muscles ("Chest and triceps", "Push", "Full body"; "Cardio" when it is cardio only, beside other work cardio does not count; with a number if the name is taken), and puts them into Custom workouts. Save, X, back, taking the last one away and leaving the page end it. A screen reader says "Pick several" for holding, and whether a tile is picked. Settings › Help explains it.
- **One exercise:** a page with the moving drawing, its muscle map and three buttons: "?" (three short steps, "More about it" for the full text), **play** (starts this exercise alone, or adds it to an open workout), and "+" (adds it to one of your workouts). The three dots hold sets or time, number of sets, reps or seconds, weight, rest, progress, notes, similar exercises, stopwatch and all settings of the exercise.
- **The muscle map** has Most, Some and "A little". "A little" only appears where a study measured it (165 exercises). Tap a muscle to read its name and share.
- **Own exercises:** name is enough. Muscle, equipment, level, how it is logged, steps, other names and an own picture, GIF or video are optional. Two exercises can be merged, one can be archived.
- **Settings of one exercise:** each side, body weight counted, assisted machine, pair of dumbbells, warm-up sets, unit kg or lb, weight stack, slow reps, time or distance, progression, goal, own rest, own bar weight.
- **Inside:** `exercises_screen.dart`, `lib/widgets/pick_bar.dart`, `choosing`, `startChoosing`, `playChosen` and `saveChosen` in `workout_state.dart` (the picks are the same `sessionPicks` as in "Pick exercises"), `exercise_detail_screen.dart` with `exercise_card.dart`, `library_state.dart`, the catalogue files, `exercise_match.dart`. `littleWork(ex)` gives the "A little" muscles.
- **Check when changing:** section 14 of [CODEBASE_MAP.md](CODEBASE_MAP.md). Tests: `pick_several`, `exercise_library`, `catalog`, `exercise_alias`, `muscle_studies`, `figure`, `exercise_art`, `custom_exercises`.

## 6. The workout (Works)

- **What:** one page that leads through everything: get ready, set, rest, other side, next exercise, finish. It is the reference for the look of the app.
- **By sets (default):** the ring shows the reps. The person does them and taps **Continue**. Breaks run on a timer.
- **By time:** the ring counts down and everything moves on by itself, also with the screen off. "I did fewer" is offered only for moves with weight; a tap on the ring works for all.
- **What the app decides:** holds, cardio and moves that can't be counted go by time; heavy barbell and weighted moves go by sets.
- **The three buttons** stay in the same places: back one set, the main one, and pause or skip. In the course a new move first shows its three steps for 20 seconds, during the break before it. Before each other new exercise the page asks "Ready?" with "Not yet" and "Yes" (it goes on by itself after 5 seconds when the break was under 30 seconds, else after 10). "Not yet" offers 30 seconds, 1 minute, make it easier, stop for today.
- **Weight and time** can be changed with plus and minus on the page. The next set starts with the last weight.
- **Three dots:** the list of exercises (tap one to jump there), swap, skip this set, end workout. Ending early asks why: "It's too hard", "No time", "I'm sick", "Just stopping".
- **Leaving** pauses it. A small bar over the bottom bar and the card on Home bring it back, also after Android closed the app.
- **Outside the app:** a notification with the exercise, the clock, Pause and Continue.
- **Afterwards:** a check mark, sets, minutes and moves, at most three small chips (new achievement, next workout, count for the course, records, a harder version), and "Done". After a course workout "How was it?" with "Too easy", "Just right", "Too hard". Details, name, share, save as my workout and keep training are behind the three dots. Heart rate and calories arrive from the band by themselves.
- **Inside:** `session_screen.dart` picks the page, `guide_screen.dart`, `guide_kit.dart`, `guide_sheets.dart`, `guide_state.dart`, `lib/models/guide.dart`, `workout_state.dart`, `live_workout.dart`, `LiveNotifier.kt`, `LiveService.kt`.
- **Amounts by level** (Easy, Medium, Hard):

| Kind | Beginner | Intermediate | Advanced |
|---|---|---|---|
| Reps, seconds per set | 30, 40, 50 | 25, 35, 45 | 15, 20, 30 |
| Hold | 20, 30, 45 | 15, 20, 30 | 5, 10, 15 |
| Moves without a count | 30, 40, 60 for all | | |
| Cardio, minutes | 10, 20, 30 for all | | |

  Sets are 2, 3 and 4.
- **Breaks in own workouts and ready-made plans** fit the set that was done, unless the person set their own (for a set, in a workout, for an exercise, or in Settings; that one always wins, after cardio too):

| After | Break |
|---|---|
| an easy move without weight, such as wall push-ups | 20 seconds (30 from 65 on) |
| other moves without weight | up to 45 after reps, up to 30 after holds |
| a small lift, such as curls | 45 (60 from 65 on) |
| a big lift, such as squats | 45 with a light weight, 60 from one and a half times the first weight on |
| a big lift from three times the first weight on, with 6 reps or fewer | 90 (squat 5 x 100 kg), the only break that is longer than before 1.2.0 |
| a warm-up set | 20, and 30 before the first real set, also when the person set a longer break for the exercise |
| cardio | 60 |
| a stretch | 10 |

  Before an exercise for other muscles the break is two thirds of that, at most 30 (45 from 65 on), and 45 to 60 after a big lift. "Rest between exercises" in Settings wins over that. In a superset the break comes after the round and is the longest one of its moves; a break set at the last move wins. Every exercise of the superset shows that number, and changing it at one changes it for the round. After drop sets the break is that of the heavy set they started from. The exercise page, its settings, the sheet of an exercise in a workout and the PDF of a plan show the break after the first real set (with only one set: the break before the next exercise), and Home and the PDF count the same minutes as the workout. Without the guide and on the watch the simple break of the exercise counts, whatever the weight. The course has its own breaks (section 4).
- **Very hard body-weight moves** (own hardness 7 or more, such as pull-ups and archer push-ups) by sets: the first time 4, 6 and 8 reps, the very hardest 3, 4 and 6. After that the best set of last time, one more when all sets were the same, never more than the table gives. The exercise page shows this number; a number picked there stays.
- **"Add weight"** (and the open last set) goes up when every written set was done with all its reps, also when one set had more. Without written reps the amount of the level counts. Otherwise the weight stays, the written reps are asked again, and "Next time" says the same.
- **"Add reps"** in a workout with written reps starts from them, not from 8: 5 x 5 becomes 5 x 6, up to 12 (or the top of a written range such as 4-6), then heavier from 5. A missed set asks for the written reps again. A range picked at the exercise itself wins.
- **Check when changing:** nearly everything reads the result. See section 14 of the code map. Tests: `guide`, `by_sets`, `guide_screen`, `workout_flow`, `continue_session`, `live_update`, `live_session`, `test/on_android/workout_check.sh`.

## 7. Entering a workout by hand (Works)

- **What:** for a workout that was not done with the app. Progress › "Log a workout", or a day in the history. A page with sets, reps, weights, time, distance, kinds of sets (warm-up, drop, failure, rest-pause, cluster), effort and notes.
- **Inside:** `log_screen.dart`, `session.manual`. Logged workouts can be edited, continued or deleted from their page (`workout_view_screen.dart`, the day sheet in `progress_screen.dart`).
- The watch still uses this older way of logging set by set.
- **Tests:** `logged_edit`, `set_kinds`, `rpe`, `sided_volume`, `reps_only`.

## 8. Custom workouts (Works)

- **What:** own workouts, a week with a day for each, or a rotation (A, B, C). Groups, archive, supersets, rep ranges, rest per exercise, steps up to harder versions, backups for a busy machine.
- **The page:** two big tiles, **"Create custom"** on the left and **"Generate with AI"** on the right (with AI switched off only the first, full width). Under them, only when there is something: the row "Your week" or "Rotation" while a plan runs ("Today: Push", "2 of 4 · Next: Pull"), the own workouts as one quiet list (folders first), circuits, "Archived".
- **A row:** play starts the workout with one tap. A tap on the row opens its page, holding it opens the same menu as the three dots there. A workout without exercises opens the editor, which then has three dots with share, order and archive. Archive and delete on such a page lead back to the list. The workout that is planned today says "Today".
- **"Create custom"** leads like the introduction: 1 "Which exercises?", 2 "What’s it called?" with a name filled in from the muscles (`workoutNameFor`). No workout is made before the last step. Unfinished picks and a typed name wait for the next time, also after the app was closed (`newPicks`, `newName`); Save clears them. An own exercise made here stands first in the list. It ends on the page of the new workout, where the pencil opens the editor for sets, days, groups and everything else.
- **"Generate with AI":** 1 "Ask any AI" copies the request, 2 "Paste its answer". Coming back with the answer copied fills it in by itself. The copied request is never taken for an answer. After an answer that did not work the main button says "Paste" again and the next one is read on return; the one that failed is not read twice. The three dots hold "Share as a file", "Choose file" and "See the format".
- **The three dots** hold the rest: Push, Pull, Legs, Core, "Pick exercises", "Pick muscles", "Your week", 13 ready-made plans (`program_templates.dart`), "New timed circuit", "Import workouts", "Share my week".
- **Ready-made plans:**
  - Each text says who the plan is for. "No Kit" is the one to start with. Full Body, StrongLifts and Starting Strength use a barbell, the splits are for people who already train.
  - StrongLifts and Starting Strength have written reps (5 x 5, 3 x 5, one deadlift set) on Monday A, Wednesday B, Friday A. The Recommended Routine runs in pairs. The three progression plans have written reps and only three breaks of their own (90 seconds after one-arm push-ups, pull-ups and pistol squats); everything else takes the usual break, or the person's own.
  - **Where you train counts.** What the place does not have is replaced by a fitting move (`kStandIns`), never by a stretch, and no exercise gets lost. At a place from the course the ticked things count too: with a pull-up bar at home pull-ups stay, without a bench the bench press becomes a push-up. Plans that name their own bar (Recommended Routine, No Kit, progressions) keep the bar moves. Outdoors they always stay.
  - A stand-in gets the reps of the level, not the written ones of the barbell lift. Where slow pull-ups stand in for the assisted ones (everywhere but a gym), the pull-up plan asks for 3 x 1 on Level 3, 5 x 1 on Level 4 and 3 x 3 on Level 5.
  - **They get heavier.** Adding a plan switches on "Add weight" for its big barbell lifts, but only when Auto progression is off and the lift was never done, set up or planned before. StrongLifts and Starting Strength promise it in their text, so there earlier sets and other workouts do not count; only a lift with a progress setting of its own stays as it is. With "Add reps" chosen, that setting wins: reps first, then weight.
  - When the week is already filled, the message says "Your week stays as it is." A plan that was added before never changes by itself.
- **Push, Pull, Legs, Core** pick nothing harder than 5.5 at Easy and 7.5 at Medium, except favourites and moves done before.
- **"Your week"** (`week-plan`) is its own page: fixed week or rotation, saved plans, share.
- **Inside:** `routines_screen.dart`, `make_workout_screen.dart`, `week_plan_screen.dart`, `ai_plan_screen.dart`, `routine_edit_screen.dart`, `ladder_sheet.dart`, `plan_import_sheet.dart`, `circuit_screen.dart`, `routines_state.dart`, `circuit_state.dart`, `plan_share.dart`, `plan_pdf.dart`. In the code the page is still called `routines`.
- With a course running, the course owns Home. An own workout planned for a course rest day still shows up.
- **Tests:** `custom_workouts`, `routines`, `rotation`, `weekly_plan`, `routine_groups`, `supersets`, `level_up`, `plan_share`, `plan_import_export`, `circuit`, `program_templates`.

## 9. Health (Works)

- **What:** the muscles at the top in one glance (`MuscleGlance`: "Most this week", "Resting", "Fresh" with names, and the map in the colours of the Muscles page, a tap opens it), two tiles for Sleep and "Your usual", then one row per value: heart rate, resting heart rate, stress, blood oxygen, HRV, breathing rate, steps, distance, active calories. Only values that exist or were turned on are shown. Blood pressure (`pressure_screen.dart`) has a row only when readings are saved, because the band can't measure it.
- **One value:** a tap opens a sheet with a graph of the day (tap or slide for the time), the last 7 days, lowest, average, highest, "What's normal" behind a question mark, and where the value came from. Stress also offers "Breathe for a minute" while it is high, and "What lowers your stress" once enough days are known.
- **One quiet line** in the Sleep tile ("3 h less than usual") only when last night was at least 2 hours shorter than the average of the last 30 days, from 14 nights on. A fact, never advice.
- **"Your usual"** (`usual`, `usual_screen.dart`): last night's sleep and its stages, resting heart rate, HRV and stress, each with the person's usual range of the last 30 days (from 7 days on).
- **Sleep:** total time, stages edge to edge, one line at a time under it (heart rate, oxygen or stress), naps, the week, a sleep goal, and "Full view" for the night on its side. Pieces with up to 90 minutes awake between them are one night, also over midnight, filed under the day of the last waking.
- **Rules:** a value that is missing is missing. Nothing is estimated, and nothing on this page can be typed in. The line "Your band is not a medical device." stays.
- **Inside:** `health_screen.dart`, `health_cards.dart`, `vital_sheet.dart`, `day_graph.dart`, `sleep_sheet.dart`, `sleep_graph.dart`, `night_screen.dart`, `pressure_screen.dart`, `trend_screen.dart`, `usual_screen.dart`, `health_state.dart`, `health_metrics.dart`, `vital_scale.dart` (healthy ranges with sources).
- **Tests:** `health`, `health_graph`, `sleep`, `sleep_graph`, `band_source`, `band_lines`, `band_pages`, `health_steps`, `person_decides`.

## 10. Mi Band and Xiaomi (Works, not official)

- **What:** "Sign in with Xiaomi" opens Xiaomi's own page inside the app and closes itself when it is done. After that everything arrives by itself: sleep with stages, resting heart rate, stress, heart rate, HRV, breathing rate, oxygen, steps, calories, workouts recorded on the band.
- **The band sheet** shows when data last came, live heart rate, what is missing and where to turn it on (on the band or in Mi Fitness), "Let Mi Fitness sync by itself", and "Sign out".
- **Behaviour:** new data about every 2 minutes while the app is open, every hour in the background, and when the page is pulled down. If Xiaomi wants a new sign-in, the app says so once and keeps showing what it has.
- **Without an account** Health Connect works alone, but Mi Fitness does not share stress, HRV, breathing or resting heart rate there.
- **Inside:** [ARCHITECTURE.md](ARCHITECTURE.md), section 8. Files: `band_sheet.dart`, `xiaomi_state.dart`, `xiaomi_entry.dart`, `xiaomi_cloud.dart`, `xiaomi_health.dart`, `XiaomiSignInActivity.kt`, `XiaomiBridge.kt`, `BandSync.kt`.
- **Tests:** `xiaomi` (with fixed examples of sealed requests), `band_job`, `band_workouts`. `test/on_android/open_check.dart` has a fake Xiaomi server.

## 11. Muscles and recovery (Works)

- **Muscles:** a body map. "Resting" shows red to yellow while a muscle rests and green when it is ready; "Trained" shows the week. A tap on a muscle tells when it is ready and lists every reason with its hours ("Basic rest 48 h, Hard workout +24 h"), and which data was missing.
- **Tools on the same page:** sauna, cold, contrast, breathing (box, relax, even, retention) and stretches, each with a timer, a goal per week for heat and cold, and past sessions. All five have the same quiet icon square.
- **Sauna, cold, contrast:** the sheet opens with the values, a ruler for the picked value, "Start timer" and "Log without the timer". Nothing to read or to close first. A note and "How did it feel?" are there when you log without the timer and when you tap a past session. The longest cold and the longest hold stand under "Past sessions".
- **Breathing:** two pills over the whole width, the pattern and the minutes. Retention has one sentence instead of the minutes. The words in the ring always stay inside its smallest circle.
- **Safety** (water, dizziness, never alone, breath holding, heart and blood pressure) is a topic of Help in Settings, found by "sauna", "cold" or "dizzy". Retention itself says "Sit or lie down".
- **Facts only:** the page says what was trained and what still rests. It never says that something was too much, and no workout is held back because of it.
- **The rules** with all numbers are in [ARCHITECTURE.md](ARCHITECTURE.md), section 9. The sources are in `CREDITS.md`.
- **Inside:** `recovery_screen.dart`, `recovery_player.dart`, `recovery_kit.dart`, `muscle_rest_card.dart`, `muscle_rest.dart`, `rest_state.dart`, `sleep_need.dart`, `stress_help.dart`.
- **Tests:** `muscle_rest`, `muscles`, `night_effect`, `recovery`, `recovery_look`, `live_recovery`, `stress_help`.

## 12. Food (Works)

- **The page:** the week on top, calories left, carbs, protein and fat, the meals of the day on plates, water with a moving bottle, shake, meal ideas, vitamins, "This week", daily goals. The three dots hold the page settings and the rest.
- **Adding:** pick a meal, then tap foods. One tap adds one, a badge counts and takes one back. Holding a food opens it. Search covers foods and dishes. "Quick add" takes just numbers.
- **Amounts:** things that can be counted are counted (eggs, fruit, slices), oils go by spoons. "Exact grams" switches one food to grams and is remembered. A dish has servings.
- **One food:** values, where the calories come from, vitamins, raw or cooked weight, "Is it good for you?" with one or two sentences.
- **Goals:** worked out from weight, height, age, sex, activity and goal weight, or set by hand. 500 kcal less for losing, 300 more for gaining, never under 1,200 (female) or 1,500 (male). Protein 1.8 g per kg, 2.0 when losing. Different goals for rest days and adding burned calories are options.
- **Dishes:** 59 ready meals and shakes with steps and minutes, and own ones. **Meals that fit** shows what fits the calories and protein that are left. **What can I make?** starts from the food at home. **Shake builder** mixes a shake and shows its values.
- **AI:** "Photo with AI", "Meals with AI", "Ask AI with my foods", "Fill in the food". The app only writes a text and reads the answer. Values from a guess show a `≈`. Settings › General › "Features with AI" turns all of it off.
- **Vitamins and minerals:** 18, with the need for the person's age and sex, what is low and which food of the day helped. A plus means that some foods have no value.
- **Fasting:** pick the hours, start, see the time left. Past fasts can be added and changed.
- **Meal plans and meal prep** support plans per weekday and batches eaten portion by portion. If an edit or copy exceeds the remaining batch, undo returns only what came out of that batch.
- **Barcode:** the app does not look up barcodes itself, because it stays offline. It can open the separate community app GymMane Scanner (`community_apps.dart`).
- **Inside:** `nutrition_screen.dart` and `lib/screens/nutrition/*`, `nutrition_state.dart`, `lib/models/nutrition.dart`, `food_library.dart`, `food_measure.dart`, `food_good.dart`, `vitamins.dart`, `kitchen.dart`, `shake_mix.dart`, `meal_ai.dart`, `nutrition_art.dart`.
- **Tests:** `nutrition`, `nutrition_log`, `food_measure`, `food_good`, `food_look`, `kitchen`, `vitamins`, `meal_ai`, `recipe_steps`, `batch_portions`, `usual_foods`.

## 13. Progress, history and achievements (Works)

- **Progress:** "Week", "Month", "Year" with time and workouts, the body map with minutes per muscle, "Not yet: …", bars you can tap, the lifts with their change, achievements and body.
- **Behind the three dots:** past workouts, report, share, colour of the body map.
- **History:** a calendar per month and a card per workout. One workout shows its sets, muscles, heart rate, calories and notes. A tap on a day without a workout logs one or marks it as a day off (sick, travel, injury, rest); days off have a quiet circle. Taking away the last set of a past exercise asks first, because the exercise, or the whole workout, goes with it.
- **Streak:** days in a row with a workout. Days off, days without a plan and the breaks the course plans don't break it. Being sick in the course doesn't either.
- **Achievements:** a quiet list. 14 first times (first workout, push-up, dip, pull-up, pistol squat, L-sit, handstand, muscle-up, front lever, human flag, planche, and squat, bench and deadlift with your own weight) and 7 lines that go on (workouts, hours, weeks in a row, course parts, nights of 7 hours, days of 8,000 steps, days with enough protein). A tap opens the exercise. Nothing pops up; after a workout a new one is one small chip.
- **Body:** weight with a trend, goal and rate, and photos.
- **Report:** summary, training, nutrition or everything over chosen dates, as PDF or CSV.
- **Recap:** the month or the year as pages to swipe and a card to share. It opens by pulling down on the profile page, and in the Christmas season (December to 6 January) from a button on Home. It is part of the original app. The season also has a hat on the profile picture and the names of the holidays on Home; its switch "Christmas" is in Settings. **The snow is off** since 1.1.3 (`snowOn` in `settings_state.dart`). The "weekly recap" on the owner's list is something else and does not exist yet.
- **Inside:** `progress_screen.dart` with `progress/`, `feats.dart`, `feats_state.dart`, `feats_sheet.dart`, `stats_state.dart`, `time_state.dart`, `report_state.dart`, `report_content.dart`, `history_screen.dart`, `recap_screen.dart`.
- **Tests:** `feats`, `stats_totals`, `stats_realdata`, `train_time`, `records`, `history`, `three_pages`, `report`, `report_csv`, `report_kinds`, `day_off`.

## 14. Profile, photos and gym pass (Original, tidied)

- **Profile** (route `settings`): picture, name, months, own photos, history, gym pass. Facts such as weight and height open their own small sheet.
- **Photos:** progress photos with the same pose over time and a comparison (`timeline_screen.dart`, `compare_screen.dart`), and photos of a workout (`moments_screen.dart`).
- **Gym pass:** barcodes and QR codes, read from the camera or a picture, or typed (`gym_pass_screen.dart`, `pass_scan.dart`).
- **Tests:** `profile`, `profile_photo`, `timeline`, `timeline_body`, `moments`, `gym_pass`.

## 15. Settings (Works)

First page: profile, "Your training" (course, free times, where, items, how hard), "Your band", sets or time, workout voice, kg or lb, dark or light, "Data & backup", "About GymMane". Under "All settings" there are four more pages. The search also answers common questions (`help_topics.dart`).

| Page | Holds |
|---|---|
| General | theme (auto, dark, AMOLED black, light), background, app icon, text size, units, height units, start of the week, start of the day, streak by weekly goal, activity calendar, performance, features with AI |
| Workouts | rest timer and its variants, sets or time, weight step, auto progression, deload week, heart rate monitor, AirPods heart rate, voice, keep the screen on, sets per muscle, effort, NFC sticker, Quick Settings tiles, my places, several workouts a day, suggest harder versions |
| Reminders & alarm | training reminder (smart, exact, fixed), notification sounds, rest alarm sound and style, screen glow, message sound |
| Home | today's focus, home cards and their order, steps, health data, nutrition, recovery, gym pass on or off |
| Data & backup | CSV, report, backup ZIP, import backup, auto backup, watch, import from another app, Strava file, delete history, delete everything |

- Rarely used rows are behind "More options" on each page. Do not add rows to the first page.
- **Inside:** `settings_screen.dart` (`_sectionBody` builds a page, `_categories` feeds the search: a new row must be in both), `settings_state.dart`, one sheet file per bigger setting.
- **Tests:** `settings`, `less_clutter`, `theme`, `units`, `weights`, `places`, `alarm_sound`.

## 16. Reminders and what works outside the app

| What | Behaviour | Where |
|---|---|---|
| Training reminder | on planned days or free times, at the usual time, once more if wanted, never on a day off or when already trained. Planned again whenever the app is opened and after a change of the time zone | `train_reminder.dart` |
| Rest alarm | at the end of a break, also with the screen locked | `rest_alarm.dart`, `beeper.dart` |
| Fasting | when the goal is reached | `progress_reminder.dart` |
| Photo reminder | every chosen number of days | `progress_reminder.dart` |
| Notification of a running workout | exercise, clock, Pause and Continue | `live_workout.dart`, `LiveNotifier.kt` |
| Quick Settings tiles | today's workout, gym pass | `quick_tiles.dart`, `QuickTiles.kt` |
| NFC sticker | opens today's workout | `nfc_tags.dart`, `NfcBridge.kt` |
| App shortcut | start today's workout | `android/app/src/main/res/xml/shortcuts.xml` |
| Voice | says the next set | `voice_coach.dart`, `VoiceBridge.kt` |

There are no home screen widgets, on purpose.

## 17. Data in and out (Original, extended)

- If saving fails (a full phone), the app says so.
- Settings reports a completed restore only after the main save succeeds. A failed write keeps the previous photos and alarm available. Folder sync can try an incomplete copy again.
- **Backup ZIP** with everything, **auto backup** to a folder after a workout, daily, weekly, on leaving, or kept in sync between devices.
- **Import** from Hevy, Strong, Lyfta, Fitbod, Liftosaur, StrongLifts, JEFIT, FitNotes, Flex, GymKeeper, openGym, Garmin, GPX and any CSV with date, exercise, reps and weight.
- **Health Connect** has separate switches for exporting workouts and meals. While workout sharing is enabled, this phone retries refused workouts on a later health refresh. Weigh-ins from other apps and workouts from the band can be read from it. After a restore the app asks once for the permissions of the switches in the backup and sends the workouts of the last 30 days that are missing there. It deletes nothing there.
- **A health value that is switched off** is used nowhere, but its history is kept and comes back when it is switched on.
- **The automatic backup** tries again the next time the app is opened or left when a copy failed.
- **Tests:** `backup_complete`, `backup_roundtrip`, `backup_zip`, `import`, `garmin_import`, `fitnotes_backup`, `gymkeeper_import`, `liftosaur_import`, `lyfta_import`, `fit_export`, `export`, `persistence`.

## 18. From the original project, not developed here

Wear OS (`lib/wear/`, `WEAR.md`) sends workouts to the phone over Bluetooth or a shared folder. The format and phone-side merge have automated checks. A paired watch still needs a device check. The web app and server (`web/`, `server/`, `SELFHOST.md`), MCP (`mcp/`, `MCP.md`) and iPhone (`ios/`) have separate build requirements. Their documents describe the original project. The iPhone version has no Xiaomi sign-in and no background sync.

## 19. Planned, not in the app

Nothing here exists in the code. Do not document it as a feature and do not start it without the owner's word.

| Idea | State |
|---|---|
| Weekly recap, a month next to a month, and an automatic journal | The owner liked the first design, but wants to think it through together first. On hold |
| Vitamin pills next to the vitamins from food | On hold |
| More exercises without equipment | Later. The owner said it is enough for now |
| "A little" on the muscle map for the other 441 exercises | Only if studies turn up |
| Pairing with the band directly, without Mi Fitness | An idea only. Research said not now |
| Guided cooking | A maybe. Must not be designed, planned or built |

## 20. Removed, must not come back

Home screen widgets, tools and calculators, journal, routes, tape measurements, medals and levels with pop-ups, stickers and video sharing, supplement tracker with powders and creatine, grocery list, Ramadan mode and named fasting plans, estimates of the resting heart rate, typing in vitals, all languages except English, the buttons upload, photo, copy and archive on the exercise and workout pages, the score "Ready to train" with its card and every sentence that warns about too much training or tells the person to rest. The reasons are in [DEVELOPMENT_HISTORY.md](DEVELOPMENT_HISTORY.md).
