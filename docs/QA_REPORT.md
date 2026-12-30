# Quality report

> Written by **Claude (QA audit)** on 2026-12-30. Started with version 1.1.0+28 (commit `304d765`), finished with 1.1.1+29. The verdict is in section 9.

What was checked, what was broken, what was done about it and how that was proven. The short version for people is [`TIMELINE.md`](../TIMELINE.md).

**How to add to it:** give the next free number, keep the order of the lines, write your name if you are another agent, and say honestly how it was checked.

- **Fixed, tested** means that a test showed the fault before the change and passes after it.
- **Fixed, not tested** means that the code was changed, but the fault was never seen happening in a test.
- **Severity:** Critical = data is lost for good, or the app can't be used. High = a feature does the wrong thing every time, or data goes missing. Medium = wrong, but there is a way around. Low = small.

## 1. Where it started

| What | Value |
|---|---|
| Version, commit | 1.1.0+28, `304d765` |
| Tools | Flutter 3.41.9, Dart 3.11.5, Kotlin as in `android/settings.gradle.kts` |
| Analyzer | 0 errors, 0 warnings, 8 style hints |
| Tests of the app | 1,988 passed, 0 failed, 6 skipped (they need private files that are not in the repository) |
| Tests of `packages/sync`, `server`, `mcp` | 16, 14 and 6 passed |
| Android 16 test phone | [run 52715901803](https://github.com/markosbarkos/GymManeFork/actions/runs/52715901803): no crash. What it marked as wrong is in section 4 |

Checks on phones use Android 16 only. The owner decided that on 2026-12-30.

## 2. Faults found and fixed

| Commit | Faults |
|---|---|
| `dcbed24` | QA-001 to QA-024 |
| `4236c0f` | QA-033 |
| `be5a145` | QA-025 to QA-032, QA-034 to QA-037, first part of QA-038 |
| `d9ff9ae` | second part of QA-038, QA-039 to QA-048 |
| `9213809` | QA-049 |

### QA-001 · Critical · Importing a wrong file erased everything · fixed, tested
- **To see it in 1.1.0:** Settings › Data & backup › Import backup, pick any `.json` or `.zip` that is no backup, for example a shared plan. Everything is gone and the app says that it worked.
- **Cause:** `importJson` in `lib/state/fit_state.dart` took any JSON object, and everything missing in it became empty.
- **Fix:** `looksLikeBackup` asks for a profile and a list of workouts, which every backup since 1.0.0 has. `restoreBackupZip` and `mergeBackupZip` (`lib/services/backup_zip.dart`) ask the same.
- **Test:** `test/backup_zip_test.dart`, group QA-001.

### QA-002 · High · A workout opened again was lost when Android closed the app · fixed, tested
- **To see it in 1.1.0:** open a workout from the history again, let Android close the app, open it, throw the workout away. The old workout is gone. When it is finished instead, its heart rate and route are gone.
- **Cause:** the original stood only in memory (`lib/state/workout_state.dart`).
- **Fix:** `WorkoutSession.reopened` and `fromHistory` are saved with the running workout (`ro` and `fh` in `lib/models/live_session.dart`).
- **Test:** `test/continue_session_test.dart`.

### QA-003 · High · Finishing a reopened workout without a ticked set deleted it · fixed, tested
- **Cause:** `finishSession` had nothing to save and forgot the original.
- **Fix:** the original is put back, also when a finished workout is opened again and thrown away.
- **Test:** `test/continue_session_test.dart`.

### QA-004 · High · Later changes of a saved workout were not saved · fixed, tested
- **To see it in 1.1.0:** finish a workout of the course and answer "How was it?". Close the app and open it again. The answer is gone. The same happened to "Count for your course", blood oxygen and the band numbers of each exercise.
- **Cause:** `_sessionParts` in `lib/state/fit_state.dart` decides whether a workout has changed since it was last written. Newer fields were missing there.
- **Fix:** all fields are in it. The test changes every field once, so a forgotten new one fails.
- **Test:** `test/persistence_test.dart`.

### QA-005 · High · Restoring a backup could stop halfway · fixed, tested
- **What happened:** with a full phone the pictures of the backup were dropped without a word. The old pictures were deleted before the restored data was on the disk, so a crash in between lost them. A field of the wrong kind stopped the restore with an error.
- **Fix:** `restoreBackupZip` undoes everything when one file can't be written, and waits for the save before old pictures go (`persistNow` returns when it is done).
- **Test:** `test/backup_zip_test.dart`, group QA-005. A really full phone was not tried.

### QA-006 · Low · Names inside a backup could point outside the picture folder · fixed, tested
- **Fix:** `MediaStore` and `AlarmStore` clean names and refuse paths.
- **Test:** `test/backup_zip_test.dart`.

### QA-007 · Medium · Workouts from other apps: wrong dates, doubles, missing names · fixed, tested
- **What happened:** day and month mixed up, AM and PM ignored, times in UTC, files with tabs not read, all names in other alphabets became one exercise, body fat alone not counted, own CSV imported twice.
- **Fix:** taken over from the original project (`2c9ad5b`): `lib/services/workout_import.dart`, `fit_file.dart`, `importParsedSessions` in `fit_state.dart`.
- **Test:** `test/import_test.dart`, group "ficheros raros".

### QA-008 · High · Meals by AI: numbers up to a thousand times too high · fixed, tested
- **To see it in 1.1.0:** paste an answer with `"fat": "0.125"`. It becomes 125 g. kJ counted as kcal, grams as milligrams, and a decimal comma lost the food.
- **Fix:** taken over from the original project (`edffa90`): `_energyOf`, `_mgOf` and the reading of decimals in `lib/services/meal_ai.dart`.
- **Test:** `test/meal_ai_test.dart`.

### QA-009 · Medium · A pasted plan with an endless number crashed, a CSV lost "8-12" · fixed, tested
- **Where:** `parsePlan` in `lib/services/plan_share.dart`. **Test:** `test/plan_share_test.dart`.

### QA-010 · Low · An exercise with its own unit was shown in the app's unit in many places · fixed, tested
- **What happened:** records, goals, the edit field of a saved set, history, recap, report and shared plan used kg while the exercise is set to lb. Typing a number there saved a wrong weight.
- **Fix:** the labels in `lib/state/stats_state.dart` take the exercise. All pages that show a weight use them.
- **Test:** `test/units_test.dart`.

### QA-011 · Low · "Delete everything" left settings behind · fixed, tested
- **Where:** `resetAllData` in `fit_state.dart` (photo reminder, light weeks, pins, voice, AI, tag). **Test:** `test/settings_test.dart` compares every saved field with a fresh start.

### QA-012 · Low · The list and the page of a workout showed different record counts · fixed, tested
- **Where:** `recordsBySession` in `stats_state.dart`. **Test:** `test/records_test.dart`.

### QA-013 · Medium · A light week made machines that help you harder · fixed, tested
- **What happened:** on an assisted pull-up machine less weight means more work. The light week took weight off. It also ignored the plates the machine has.
- **Where:** `_lighten` in `workout_state.dart`. **Test:** `test/workout_session_test.dart`.

### QA-014 · Low · Opening an old workout again moved the rotation of routines · fixed, tested
- **Where:** `finishSession` in `workout_state.dart`. **Test:** `test/continue_session_test.dart`.

### QA-015 · Low · A workout added by hand that starts after midnight landed on the wrong day · fixed, tested
- **When:** the own start of the day is, for example, 4 AM. **Where:** `setManualStart`. **Test:** `test/workout_session_test.dart`.

### QA-016 · Low · Taking an exercise out of a workout jumped to another one · fixed, tested
- **Where:** `removeSessionExercise`. A pair that loses its partner is no pair any more. **Test:** `test/workout_session_test.dart`.

### QA-017 · Low · A workout of 75 minutes showed 75:00 · fixed, tested
- **Where:** `summaryDurationLabel`. **Test:** `test/workout_session_test.dart`.

### QA-018 · Low · Small faults around food · fixed, tested
- A planned training day in the future had the goals of a rest day (`goalsFor`).
- A meal prep could be edited down to 0 g (`saveBatch`).
- Moving a meal plan past an archived one did nothing (`moveMealPlan`).
- A shared meal plan with wrong parts crashed, or landed in a meal that is not shown (`importMealPlans`).
- A snack at 1 AM was filed as breakfast with an own start of the day (`_mealAt`).
- **Where:** `lib/state/nutrition_state.dart`. **Test:** `test/nutrition_test.dart`.

### QA-019 · Low · Health Connect missed food for a later day, and kept a workout twice · fixed, tested
- **What happened:** food logged for tomorrow was never sent when the app was closed in between. "Keep training" left the first part of the workout there.
- **Where:** `hcFoodChanges` (`nutrition_state.dart`), `continueSession` (`workout_state.dart`). **Test:** `test/nutrition_test.dart`, `test/continue_session_test.dart`. Not tried with the real Health Connect.

### QA-020 · Medium · The streak broke on the rest days of the course · fixed, tested
- **To see it in 1.1.0:** follow the course every second day. The streak never gets over 1.
- **Fix:** `restRoom` and `excusedOn` in `course_state.dart`: the longest break the course plans at that step does not break the streak. Being sick marks its days as days off.
- **Test:** `test/day_off_test.dart`.

### QA-021 · Medium · No visible way to mark a day off · fixed, tested
- **What happened:** the only way was a long press on a card of Home that is hidden since 1.1.0. Two help answers still named it.
- **Fix:** a button in the sheet of a day (`_DaySheet` in `progress_screen.dart`), days off are marked in the calendar of the past workouts, the help leads there.
- **Test:** `test/day_off_test.dart`, on 320 × 568 and 390 × 844.

### QA-022 · Low · Saved blood pressure could not be opened · fixed, tested
- **Fix:** the row in Health data is there when readings are saved, and only then (`health_screen.dart`). **Test:** `test/day_off_test.dart`.

### QA-023 · Low · The photo reminder stayed after the last photo was deleted · fixed, tested
- **Where:** `removeShot`, `deleteEntry`, `daysUntilPhoto` in `lib/state/timeline_state.dart`, `setDayCutoff`. **Test:** `test/timeline_test.dart`.

### QA-024 · Medium · The date of a goal could not be changed once it had passed · fixed, not tested
- **Cause:** the date picker was given a start date before its first day and closed with an error (`exercise_detail_screen.dart`).

### QA-025 · Medium · A damaged file could freeze the import, or do nothing without a word · fixed, tested
- **To see it in 1.1.0:** import a damaged FitNotes or Flex backup. Pages of the file that point at each other kept the app busy for ever; other damage ended the import silently.
- **Fix:** `SqliteDb` reads each page once, `RealmDb.open` checks the names first, and `_importFromApp` in `settings_screen.dart` says "Couldn't read that file" for every failure. Old text files with other letters are decoded (`decodeImportText`).
- **Test:** `test/import_backups_test.dart` reads two small real databases and 1,600 damaged ones.

### QA-026 · Low · Editing a sauna or cold session rounded its time, a timer under 10 seconds asked for a rating · fixed, tested
- **Fix:** taken over from the original (`9aa400a`, `9f7d03f`), `recovery_screen.dart`. **Test:** `test/recovery_test.dart`.

### QA-027 · Low · Photos from the gallery were filed under today · fixed, tested
- **Fix:** taken over (`d803e8e`, `12bf406`): `lib/services/photo_date.dart` reads the day out of the picture. **Test:** `test/photo_date_test.dart`.

### QA-028 · Low · The food picked for shakes was forgotten after a restart · fixed, tested
- **When:** it was one of the app's own foods. **Where:** `loadNutrition`. **Test:** `test/nutrition_test.dart`.

### QA-029 · Low · Taking an exercise out of a workout plan linked its neighbours · fixed, tested
- **Fix:** taken over (`24b2e11`): `Routine.dropSlot`, `reorderRoutineExercise`, undo, joining two own exercises. **Test:** `test/supersets_test.dart`, `rotation_test.dart`, `custom_exercises_test.dart`.

### QA-030 · Low · "Last time" showed the warm-up for a working set, +15 s started a paused rest · fixed, tested
- **Where:** `previousFor`, `nudgeRest`, `startWithExercise` in `workout_state.dart`. **Test:** `test/set_kinds_test.dart`, `test/rest_timer_test.dart`.

### QA-031 · Low · Recap: six days a week on some phones, no records without weights · fixed, tested
- **Fix:** taken over (`3ae9dc0`, `ed29e77`). **Test:** `test/profile_test.dart`, `test/records_test.dart`.

### QA-032 · Low · Plates of odd sizes were hidden, the gym pass did not fit sideways, the screen could go dark in a sauna session · fixed, tested
- **Fix:** `plateSizesAt`, `_PassView`, and every page that keeps the screen on now asks `fit.screenStaysOn` when it closes. **Test:** `test/places_test.dart`, `test/recap_fit_test.dart`. The screen part is not tested.

### QA-033 · High · Joining two backups lost one of two things with the same date · fixed, tested
- **To see it:** two photos of one workout have the same second. After the automatic backup joins the copies of two devices, one photo is gone.
- **Fix:** taken over (`3bd2386`): `packages/sync/lib/sync.dart` keeps twins apart. The own server also refuses paths outside its folder. `liveSpent` is no longer carried from one device to another.
- **Test:** `packages/sync/test/merge_test.dart`, `server/test/server_test.dart`.

### QA-034 · Medium · 24 sheets and 9 other places were cut off on small phones, sideways or with large text · fixed, tested
- **To see it in 1.1.0:** turn the phone and open "Workout voice", the menu of a past workout, the ruler, or the recap. The lower part can't be reached.
- **Cause:** the sheets did not scroll.
- **Fix:** they use `SheetScroll` now. New parts in `ui_kit.dart`: `TallEnough` (scrolls when the room is too low), `BottomColumn` and `ShrinkToFit` (shrink a full page).
- **Test:** `test/recap_fit_test.dart`; the robot in `tool/robot/`.

### QA-035 · Low · Faulty clean-up of pages · fixed, tested by the robot
- "Clear filters" after the page behind the sheet was gone; breathing started twice by a double tap; the menu of a workout after its page was gone; clocks made while a page was closing; the soft edge of lists changed during layout.
- **Where:** `exercises_screen.dart`, `recovery_player.dart`, `routines_screen.dart`, `guide_screen.dart`, `exercise_card.dart`, `name_ticker.dart`, `recap_screen.dart`, `ScrollFade` in `ui_kit.dart`.

### QA-036 · Medium · 46 buttons had no name for a screen reader, some were very small · fixed, tested
- Back buttons, the handle of sheets, photos, colours, plus and minus, the switches in food goals and others. The body map offers each muscle as an action.
- Text links of 12 to 16 points height have more room around them now.
- **Test:** `test/names_test.dart` checks all 24 pages; the robot `listening_test.dart` checks the sheets.

### QA-037 · Medium · Opening a very large file with the app closed it, a slow one froze it · fixed, not tested on a phone
- **Cause:** `MainActivity.kt` read a shared file whole and on the main thread. A file from a cloud drive is loaded while it is read.
- **Fix:** it is read in the background and only up to 2 MB.

### QA-038 · Medium · "Rest day, next: Friday" on that same Friday · fixed, tested
- **Found by:** the course walk on the Android 16 phone.
- **To see it in 1.1.0:** train with the course and sleep badly. On the planned day the muscles still rest, so Home says "Rest day", but it still names today as the next day. The reminder rang too.
- **Fix:** `courseNext` in `course_state.dart` is the first free day on which the muscles will have rested. When they will have rested later on the same day, the card says "Later today" and names the time (`courseAsks`), instead of "Rest day".
- **Test:** `test/course_test.dart`, two tests. The second part was found by the third run on the phone.

### QA-039 · Medium · Workout reminders were only planned when the app started anew · fixed, tested
- **To see it in 1.1.0:** leave the app in the background for two weeks, or fly to another time zone. The reminders run out, or ring at the old time.
- **Fix:** `_planReminders` in `lib/app/app_shell.dart` plans them again whenever the app comes to the front and when the day changes. `TrainReminder` writes nothing when the plan is the same.
- **Test:** `test/reminders_test.dart`.

### QA-040 · High · A failed save was not said · fixed, tested
- **What happened:** with a full phone the workout stayed in memory only. Nothing said so, and it was gone after the next start.
- **Fix:** `Store.troubled` in `lib/services/local_store.dart`; the app shows "Couldn't save. Is your phone's storage full?". The next save tries again.
- **Test:** `test/reminders_test.dart`. A really full phone was not tried.

### QA-041 · Medium · Slower with every workout: the past workouts took seconds to open · fixed, tested
- **To see it in 1.1.0:** 1,000 workouts with exercises without weights. Opening the past workouts takes 3.5 s in the sandbox.
- **Cause:** `isRepsOnly` searched the whole history again for every set, and `exerciseById` built the list of all exercises for every question (`lib/state/library_state.dart`).
- **Fix:** both look it up directly now. Numbers are in section 7.
- **Test:** `test/records_test.dart` (11.9 s before, under 0.1 s now; it fails above 1.5 s).

### QA-042 · Low · Pictures and small helpers were left behind in memory · fixed, tested
- **Cause:** drawn text, the blurred picture behind a sheet and the helpers of animations were never released. Android has to clean them up later.
- **Fix:** `measured` and `drawnOnce` in `ui_kit.dart` release text after use, animations use `drive`, sheets keep one helper each. Left over after the same two minutes of random taps: 11,702 before, 496 now, and those are wanted stores.
- **Test:** `test/leftovers_test.dart`.

### QA-043 · Low · A new alarm sound that can't be copied took the old one with it · fixed, tested
- **Fix:** `AlarmStore` copies first and deletes the old sound afterwards. **Test:** `test/alarm_sound_test.dart`.

### QA-044 · Low · A video that can't be opened was never released · fixed, not tested
- **Fix:** `exercise_media.dart` and `note_kit.dart` close the player after an error.

### QA-045 · Medium · The little x at the last set deleted a whole past workout without asking · fixed, tested
- **To see it in 1.1.0:** Progress › Past workouts › a day › an exercise. Tap the x at each set. With the last one the exercise is gone, and the workout too when it was the only exercise.
- **Fix:** the last set asks like the button "Delete" does (`_dropLogged` in `progress_screen.dart`). **Test:** `test/logged_edit_test.dart`.

### QA-046 · Low · Food logged right before Android closed the app never reached Health Connect · fixed, tested
- **Fix:** after a start the food of the last two days is sent once more. Health Connect replaces it by its id, so nothing is there twice. **Test:** `test/nutrition_test.dart`.

### QA-047 · Low · The darkest grey was too dark for small labels · fixed, tested
- **Measured:** 1,419 texts on 24 pages in three looks. The third grey had 2.5 to 3.8 : 1, the rule for small text (WCAG 1.4.3) is 4.5 : 1. Everything else is right.
- **Fix:** three values in `lib/theme/app_colors.dart`: `#666666` became `#848484`, in the light look `#8A8179` became `#746C64`. Nothing else in the look changed. To take it back, change these three values.
- **Test:** `test/theme_test.dart`.

### QA-048 · Low · An error could write a piece of a damaged backup into Android's log · fixed, tested
- **Fix:** the log names only the kind of error. **Test:** `test/backup_zip_test.dart`.

### QA-049 · Low · Two quick taps in the workout editor broke the question "Delete workout" · fixed, tested
- **To see it in 1.1.0:** open one of your workouts for editing, tap "Save" and right after it the bin, while the page is still leaving. The sheet stays empty or grey.
- **Cause:** the sheet asked the page behind it for a colour, and that page was gone. Found by the robot.
- **Fix:** it asks itself (`_confirmDelete` in `routine_edit_screen.dart`, the same in `timeline_screen.dart`). All other sheets were looked through for the same mistake. **Test:** `test/routine_edit_jump_set_test.dart`.

## 3. Register of tests

| Nr | What | Where and how | Result |
|---|---|---|---|
| T-01 | Analyzer before the changes | `flutter analyze`, 2026-12-30 | 0 errors, 0 warnings, 8 hints |
| T-02 | All tests before the changes | `flutter test`, sandbox without Android | 1,988 passed, 0 failed, 6 skipped |
| T-03 | 58 short checks written to show the faults above | same | 50 failed before the fixes, all passed after them. They live on as the tests named above |
| T-04 | Analyzer and all tests after QA-001 to QA-024 | same, 2026-12-30 | 0 errors, 0 warnings, 8 hints; 2,047 passed, 0 failed, 6 skipped |
| T-05 | 1.1.0 on Android 16, five walks through the app and one over an older version | GitHub, Pixel 7 emulator | no crash, see section 4 |
| T-06 | Commit `fb655a9` on Android 16, same walks, over 1.0.7 | [run 52723888065](https://github.com/markosbarkos/GymManeFork/actions/runs/52723888065) | pages 71 of 71, workout 75 of 75, drawings 16 of 16, slow graphics 3 of 3, update 19 of 19 right; course: introduction and first workout right, then QA-038 |
| T-07 | Random taps, five screens (`tool/robot`) | sandbox, real fonts | more than 40 runs of 1 to 2.5 minutes, each tapping 190 to 940 different things; everything found is fixed (QA-034 to QA-036) |
| T-08 | 1,600 damaged import files | `test/import_backups_test.dart` | no hang, no crash |
| T-09 | Commit `c8c5e5d` on Android 16, all six walks, over 1.0.7 | [run 52737303065](https://github.com/markosbarkos/GymManeFork/actions/runs/52737303065) | 231 steps right, 1 wrong: the second part of QA-038. No crash |
| T-10 | All tests after QA-047 | sandbox, 2026-12-30 | 2,100 passed, 0 failed, 6 skipped |
| T-11 | 131,000 random nonsense answers of Xiaomi's server | sandbox, script not kept | no crash, nothing unreadable saved. Absurd sizes (a billion steps) would be shown |
| T-12 | Search for things left in memory, two minutes of random taps | sandbox, `leak_tracker` | see QA-042 |
| T-13 | Contrast of 1,419 texts | sandbox, script not kept | see QA-047 |
| T-14 | Speed with 1,000 workouts and two years of food and health | sandbox, 1.1.0 and now on the same machine | see section 7 |
| T-15 | Known security problems of 126 packages | `flutter pub outdated`, list of pub.dev | none, none withdrawn |
| T-16 | Random actions on the app's memory, saved and opened again in between (`tool/robot/memory_test.dart`) | sandbox | more than 170,000 actions of 135 kinds, nothing lost, nothing disappeared without a deletion |
| T-17 | Debug build and Android Lint | [run 52744288156](https://github.com/markosbarkos/GymManeFork/actions/runs/52744288156) | the build works. Lint: 16 errors, 163 warnings. All 16 looked at, none is real: 14 are calls for newer Androids that the code only makes there, 2 belong to the watch |
| T-18 | Commit `d9ff9ae` on Android 16, all six walks, over 1.1.0 | same run | **232 steps right, 0 wrong, no crash.** Version 1.1.1 differs from it by the number and QA-049 |
| T-19 | Final check of 1.1.1 (`9213809`), release build | sandbox and [run 52750966002](https://github.com/markosbarkos/GymManeFork/actions/runs/52750966002) | analyzer 0 errors, 0 warnings, 8 hints; 2,102 tests passed, 0 failed, 6 skipped; `packages/sync` 19, `server` 23, `mcp` 6 passed |

## 4. What the Android 16 phone said

In the first run (T-05) three walks marked steps as wrong although the app was right. The checks were corrected, and the second run (T-06) proved it:

- drawings: the check looked for the old kind of drawing
- pages: the keyboard covered the list
- workout: the answer of the app was longer than one line of the Android log and was cut

The course walk needed more than an hour when something was wrong, because it waited at every step. It was stopped twice. It found both parts of QA-038. In the third run (T-09) it went through to the end in seven minutes.

In the last run (T-18) everything was right:

| Walk | Right | What it covers |
|---|---|---|
| Pages | 71 | every main page, sheets, food, settings, sideways, large text, random taps |
| Workout | 75 | by sets and by time, pause, notification, screen off, swiped away, closed by Android |
| Course | 48 | introduction, first workout, rest days, the questions, sick, too hard |
| Update | 19 | 1.1.0 first, then this version over it: data still there, hourly sync, random taps, new install |
| Drawings | 16 | all 587, twice |
| Slow graphics | 3 | the safe mode for weak phones |

The pictures of the walks were looked at one by one (147): nothing cut off, nothing missing.

## 5. Security and privacy

Read against the groups of OWASP MASVS 2. This is what was looked at, not a certificate.

| Group | What was looked at | Result |
|---|---|---|
| Storage | saved data, backups, keys, log | Xiaomi keys are encrypted (AES-256-GCM, key in the Android Keystore) and never part of the saved data or a backup. `allowBackup` is off. The log names only kinds of errors (QA-048). **Not encrypted:** the saved data and backup files. Only Android keeps other apps away from them |
| Crypto | `XiaomiBridge.kt`, `xiaomi_cloud.dart` | Android's own. RC4 and SHA-1 in `XiaomiSeal` are what Xiaomi's server asks for, inside an encrypted connection |
| Sign-in | `XiaomiSignInActivity.kt` | The password is typed into Xiaomi's own page. The app gets only the key. Cookies are wiped before and after. Only https pages of xiaomi.com and mi.com open. Signing out deletes everything |
| Network | every connection | Only Xiaomi, only after the sign-in, only encrypted, with Android's normal checks. Nothing else goes out |
| Platform | everything other apps can reach | The main page, icons and NFC take a shared plan or open a page. Tiles and watch parts can only be used by Android. Files are read up to 2 MB, in the background (QA-037). Another app can open a page of the app or start a workout, not more |
| Code | building blocks, input | T-15; damaged files (T-08), damaged answers (T-11), QA-001, QA-005, QA-006, QA-025. The Android libraries could not be checked against a list from here |
| Hardening | - | No protection against a changed phone. Not needed for an app without accounts |
| Privacy | permissions, tracking | No tracking, no ads. Every permission belongs to a feature, health data is asked for by kind |

Accepted, with the reason:
- The sign-in page can be photographed (no `FLAG_SECURE`), so the owner can still send pictures of problems.
- A CSV export may hold a formula in a name. It is the owner's own text.

## 6. Reading and operating

Looked at one by one, no claim about the rest of WCAG 2.2.

| Rule | How | Result |
|---|---|---|
| 1.4.3 contrast | T-13 | right, except: green lines on light green cards in the light look have 4.3 instead of 4.5 : 1 |
| 1.4.4, 1.4.10 large text, small screens | robot at 360 × 740 with 200 % text, and at 320 × 568 with 130 % and the app's own large text | nothing cut off after QA-034 |
| 1.3.4 sideways | robot sideways | works everywhere |
| 2.5.8 size of buttons | robot, `names_test` | at least 24 × 24. Round buttons are 36 × 36. Android recommends 48 |
| 4.1.2 names for a screen reader | `names_test`, robot | every button has one (QA-036). Not tried with TalkBack on a phone |
| 2.3.3 less movement | code | follows the setting of Android and "Reduce motion" in the app |

## 7. Speed

Measured in the sandbox with the same made-up data (1,000 workouts, 5,110 meals, two years of health), 1.1.0 and now, one after the other on the same machine. A phone has other numbers, the relation counts.

| What | 1.1.0 | Now |
|---|---|---|
| Open the past workouts | 3,498 ms | 239 ms |
| Count all records | 1,614 ms | 14 ms |
| Open Settings | 433 ms | 180 ms |
| Open Progress | 265 ms | 170 ms |
| Open Home, Health, Food, Recovery | 88 to 170 ms | 80 to 167 ms |
| Read all saved data at the start | 121 ms | 111 ms |
| Save everything (3 MB) | 16 ms | 17 ms |
| Finish a workout (middle of 12) | 26 ms | 23 ms |

On the Android 16 phone of GitHub (emulator, release build):
- All 587 drawings one after the other: 54 to 57 pictures a second in T-06, T-09 and T-18, memory about 270 MB.
- A start until the first picture: about 1.1 s with 1.1.1. Version 1.1.0 needed 2.1 s, but it was measured right after the phone itself had started. That is no proof that starting got faster.

## 8. Seen and left as it is

- Logging more from a meal prep than is left and deleting it again makes the rest too big. It can be corrected by hand.
- Small windows that ask for a name do not release their text field at once. Android does it later, no harm.
- When Health Connect refuses a workout, it is not sent again until the workout is changed.
- Everything is saved as one text. That is fast enough for years (section 7) and keeps backups simple.

## 9. Verdict

**Good enough to use every day.** Of 49 faults 1 was critical, 7 high, 14 medium and 27 low. All are fixed. 45 have a test of their own, QA-035 was tested by the robot. QA-024, QA-037 and QA-044 were only fixed in the code, a part of QA-032 too.

This rests on: every test, a robot, one Android 16 test phone, and reading the code. It does **not** rest on a real phone with a real band.

**Part by part**

| Part | Checked with | How far |
|---|---|---|
| Workouts: start, sets, stop, come back | tests, robots, phone | proven |
| Clock, rest alarm, running notification | tests, phone (background, screen off, closed by Android) | proven, sound and vibration not heard |
| Exercises, search, own exercises, drawings, muscle map | tests, robots, phone | proven |
| Own workouts, plans, rotation | tests, robots | proven |
| The course | tests, phone | proven, how it feels after weeks is open |
| Food, recipes, meal prep, vitamins | tests, robots, phone | proven |
| Progress, records, achievements, recap | tests, robots, phone | proven |
| Sleep, health and recovery pages | tests, robots, phone, made-up values | proven for made-up values |
| Saving, backup, import, update | tests, robots, phone | proven, a full phone was not tried |
| Settings, units, looks, large text, screen reader names | tests, robots, measured | proven, TalkBack was not tried |
| Reminders | tests | planning is proven, none was waited for on the phone |
| Xiaomi: sign-in, sync, hourly check | tests and phone with a false server | partly, no real account |
| Health Connect | code, tests with a stand-in | partly, no real data |
| Photos and videos | tests, code | partly, no camera, no playing |
| Android side, security | code, Lint, phone | proven where the phone could show it |
| Watch, iPhone, web, own server | their tests only | not checked |

**Not checked**
- a real Xiaomi phone with the real Mi Fitness and a Mi Band
- Health Connect with real data of other apps
- a really full phone, TalkBack, the camera
- Android versions other than 16 (the owner's decision)
- the watch, iPhone, web and own server as apps

**Risks that stay**
- Xiaomi can change its server any day. Health Connect goes on then.
- The numbers of the course are careful guesses until somebody has trained with it for weeks.
- The saved data is one text on one phone. Backups are the safety net: Settings › Data & backup.
