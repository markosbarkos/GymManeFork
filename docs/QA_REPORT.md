# Quality report

> Written by **Claude (QA audit)**, started on 2026-12-30 with version 1.1.0+28 (commit `304d765`). **Work in progress:** section 5 says what is still open.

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

## 3. Register of tests

| Nr | What | Where and how | Result |
|---|---|---|---|
| T-01 | Analyzer before the changes | `flutter analyze`, 2026-12-30 | 0 errors, 0 warnings, 8 hints |
| T-02 | All tests before the changes | `flutter test`, sandbox without Android | 1,988 passed, 0 failed, 6 skipped |
| T-03 | 58 short checks written to show the faults above | same | 50 failed before the fixes, all passed after them. They live on as the tests named above |
| T-04 | Analyzer and all tests after QA-001 to QA-024 | same, 2026-12-30 | 0 errors, 0 warnings, 8 hints; 2,047 passed, 0 failed, 6 skipped |
| T-05 | 1.1.0 on Android 16, five walks through the app and one over an older version | GitHub, Pixel 7 emulator | no crash, see section 4 |

## 4. What the Android 16 phone said

| Walk | Result | Why |
|---|---|---|
| drawings | all 587 drawings there and moving, 41 to 46 pictures a second on an emulator without graphics hardware; one step marked wrong | the check looked for the old kind of drawing. Check corrected |
| pages | one group marked wrong | the keyboard covered the list during the check. Check corrected |
| workout | the whole walk is right, the last two steps marked wrong | the answer of the app was longer than one line of the Android log and was cut. Check corrected |
| slow, update | right | |

These corrections are in the check scripts (`test/on_android/`), not in the app. They are not proven until the next run.

## 5. Still open

This list gets shorter with each push.

- [ ] Workouts, clock, rest timer, notifications and reminders in detail
- [ ] Xiaomi, Health Connect and the hourly sync
- [ ] The Android side and security
- [ ] Every page: dark, light, small with large text, sideways, screen reader
- [ ] Speed, measured
- [ ] The other fixes the original project made after the fork (up to 2.10.0)
- [ ] The corrected check on the Android 16 phone, and the update over an older version
- [ ] Final verdict
