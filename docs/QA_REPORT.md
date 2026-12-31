# Quality report

> **Claude · 2026-12-31 · 1.1.3+31.** The newest results are in section 12. QA-060 to QA-230 are in [QA_FAULTS.md](QA_FAULTS.md), QA-231 to QA-474 in [QA_COACH.md](QA_COACH.md).

> **Codex · 2026-12-30 · 1.1.1+29 · source `ff94e36`.** See QA-050 through QA-059 in section 2 and the current evidence in section 10. The Android results and verdict in sections 3 through 9 apply to earlier revisions.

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

### QA-050 through QA-059 · Codex · 2026-12-30

The first nine changes are in `6c03e1e`, replayed on the documentation update `0c63586` after testing against `d9b1ae3`. QA-059 is in `ff94e36`. Line numbers below refer to the new source. Each case uses synthetic data on a Linux Flutter test host. Reproduce with the named test in [TESTING.md](TESTING.md). Where the original case ran, the old result below comes from the unmodified app with the regression scenario added. QA-055 uses an injected writer and has source evidence for the old behaviour. No real health records, devices or accounts were used.

### QA-050 · Critical · P0 · Restore reported success after a failed save

1. Save a profile with a photo. Prepare another ZIP with a different photo and profile. Make the preference channel return false or throw on the main key. Restore.
2. Expected failure with the original intact. Both runs returned true. The old code then removed the original files even though storage still referred to them. This could permanently lose photos. The JSON picker could also report success before the save.
3. `lib/services/local_store.dart:67` (`Store.save`) and `lib/state/fit_core.dart:304` (`persistNow`) now return the outcome of that write. `lib/state/fit_state.dart:1121,1232` stages the parsed state and rolls back memory and the preference cache on rejection. `lib/services/backup_zip.dart:145–254` excludes overlapping imports and defers file cleanup. `lib/screens/settings_screen.dart:966` waits before clearing sync history or announcing success.
4. **Passed with simulated storage.** `test/backup_write_test.dart:50–123` checks ZIP failure both ways, original bytes, cache, saved value, successful retry, JSON overlap and merge retry. Physical disk exhaustion and hard power loss remain untested.

### QA-051 · High · P1 · Phone discarded watch workouts

1. Pack one dated workout via `watchExport`, send it through the phone reply and request handlers. Repeat it and inspect the response. Expect one workout and the original phone profile. The baseline had zero workouts.
2. The full backup validator demanded a profile that the watch never sends. `lib/services/watch_phone.dart:38` and `lib/services/auto_backup.dart:355` now select a watch-specific branch in `lib/services/backup_zip.dart:264–292`. It accepts only a list of dated sessions with exercise lists and keeps local settings. A failed merge cannot advance folder history. Manual imports still require full backups.
3. **Passed for Dart messages and folder payloads.** `test/wear_test.dart:341` and `test/backup_zip_test.dart:51` cover duplication, malformed content and manual rejection. Native transport and reconnection still require a watch.

### QA-052 · Medium · P2 · Two outgoing watch transfers started together

1. With an enabled adapter, call `exchange` twice before the channel answers. Expect one native exchange. The baseline issued two, allowing responses to arrive out of order.
2. `lib/services/watch_link.dart:155` checked the busy flag before refresh but set it afterward. The flag now covers refresh through reply handling and is released in `finally`. Channel errors log only the exception type.
3. **Passed with a mock channel.** `test/wear_test.dart:363` also verifies early refusal and the next successful call. Simultaneous incoming and outgoing Bluetooth traffic on hardware remains unverified.

### QA-053 · Medium · P2 · Undo added food that was never taken

1. Start with 1,000 g. Log 700 g and 200 g, change the second entry to 500 g, then delete it. Expected 300 g left. The baseline showed 500 g because the debit was capped but the refund used the entire entry.
2. `lib/models/nutrition.dart:479–560` stores a smaller debit in optional key `taken`. `lib/state/nutrition_state.dart:657–744,994–999,1290–1300,1586–1602` uses it for edit, copy, remove, clear and undo. The recorded meal amount and its nutrients remain unchanged.
3. **Passed.** `test/nutrition_test.dart:650` includes export and restore, no balance left, copying, undo and moving meals. Old overdraw amounts cannot be inferred from entries without this key.

### QA-054 · Medium · P2 · Small green labels lacked contrast

1. In light mode measure relative luminance of the training ink and card. The ratio was 4.323849 to 1, below 4.5 for normal text. This affected Home and the active phase of the guide.
2. `lib/widgets/look_kit.dart:17` uses `#137C48` on the existing `#E2F3E9` card, about 4.55 to 1. `lib/widgets/guide_kit.dart:27` reads the same palette instead of maintaining a second copy.
3. **Passed for tested solid pairs.** `test/theme_test.dart:55` exercises every place and phase across light, dark and AMOLED. This measurement excludes overlays and arbitrary imagery.

### QA-055 · Medium · P2 · A refused Health Connect workout had no retry

1. Enable workout export, have the native writer return false, leave the workout unchanged and refresh. The baseline `healthSave` discarded the result and `syncHealthExtras` had no retry path. The saved session could remain absent from Health Connect.
2. `lib/state/health_state.dart:213–267,599–613` remembers the failed record ID locally and retries the current session on a subsequent refresh. `lib/state/fit_state.dart:284–286,966–967` loads and clears pending IDs. The bridge keeps the existing native client record ID. Forgetting, opting out and superseding an attempt invalidate stale responses.
3. **Source diagnosis, simulated writer passed.** `test/health_test.dart:41,60` covers restart, simultaneous refresh, success, deletion and a late rejection after opt-out. A device must still confirm permission revocation and native deduplication.

### QA-056 · Low · P3 · A past training day lacked its check mark

1. Plan two routines yesterday and complete one. The weekly count increased while the optional Home row hid the check mark. The baseline incorrectly reported that yesterday was still partial.
2. `lib/state/workout_state.dart:1147` now reserves partial status for today. `lib/screens/home_screen.dart:548` continues to use the existing completed-day rule.
3. **Passed for the state used by the row.** `test/home_test.dart:165` keeps the second routine pending but counts the day. The existing tests retain today's partial and complete cases.

### QA-057 · High · P1 · A folder merge acknowledged an unwritable photo

1. Put a picture in a backup. Make the destination directory a path below a regular file. Merge the archive. Expected an incomplete result and a retry. The baseline returned true, so the device could be marked current without its media.
2. `lib/services/backup_zip.dart:268–374` now discards newly staged files and returns null when a required copy fails. `lib/services/auto_backup.dart:354–359` then retains the previous device time.
3. **Passed.** `test/backup_zip_test.dart:73` restores a writable directory, repeats the same merge and checks the saved bytes. This is a filesystem simulation outside Android's document provider.

### QA-058 · Medium · P2 · Restored alarms disappeared after an immediate restart

1. Export sound A, install B, restore A and read preferences immediately. Expected the new copy of A. The baseline still referred to B, which was already deleted. Restart could revert to the built-in alarm.
2. `lib/services/alarm_store.dart:37–64` now permits a staged sound. `lib/services/backup_zip.dart:190–259` and `lib/state/fit_state.dart:1232` commit its name with the main state, discard it on failure and remove the old copy after success.
3. **Passed.** `test/alarm_sound_test.dart:42` reloads immediately. `test/backup_write_test.dart:78` checks the original bytes and directory contents after a rejected save. Audio output still needs hardware.

### QA-059 · Medium · P2 · Home map shrank and lacked a screen reader action

1. Show a completed workout with a long next routine at 320 × 568, large in-app text and a requested system scale of 2. The map was 22 logical pixels high. On a rest day the gesture opening Recovery was excluded from semantics. A screen reader could see an image but could not activate that shortcut.
2. `lib/screens/home_screen.dart:51–61` now lets the minimum card height grow with large text inside the existing list. `lib/screens/today_card.dart:130–147` gives the map one named button and uses the same handler for assistive actions and taps. No drawing, font or navigation change.
3. **Passed on the Flutter host.** `test/new_look_test.dart:168,183` reproduced 22 pixels and zero named recovery actions before the change. Commit `ff94e36` keeps at least 48 pixels in the long-name case, exposes a button with a tap action and exercises both destinations. The test uses the app's actual fonts. Physical TalkBack is still unverified.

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

## 10. Independent maintenance audit · Codex · 2026-12-30

### 10.1 Scope, baseline and method

The baseline was `d9b1ae3cb149a25abd7535c834e56ae220f94a66` on both branches. The last packaged app was `9213809`. The intervening commit `0c63586` added planning documents only. The fixes were replayed onto that commit as `6c03e1e` with identical app and test content. The final source under test is `ff94e36`. Version remains 1.1.1+29. The last published Android checks in T-17 to T-19 predate these changes.

**Host H** used Linux x86-64, a two-CPU quota, an 8 GiB memory limit, Flutter 3.41.9 (`00b0c91f06`), Dart 3.11.5, DevTools 2.54.2 and Java 17. Flutter tests ran in debug mode with the Dart VM and synthetic fixtures. Explicit storage failures used a mock preferences channel and temporary files. The UI probe uses the bundled fonts. The long routine titles and health data in probe images are fictional and come from `tool/robot/filled.dart`. The benchmark and some suites shared CPU time. The native target is API 36, minimum 24, Gradle 8.14, Android Gradle Plugin 8.9.1, Kotlin 2.1.0, NDK 28.2.13676358. No new package or lockfile change.

**Device D** is the GitHub Actions Android 16 emulator in [run 52840566225](https://github.com/markosbarkos/GymManeFork/actions/runs/52840566225) on `059bf08` (app source `ff94e36`). This became available after GitHub confirmed write access. The workflow uses a Google APIs x86-64 API 36 image with the Pixel 7 profile, 480 × 1040 pixels at 186 dpi, 4 GiB RAM, three cores and host graphics. The emulator APK uses `test/on_android/open_check.dart`, synthetic records and simulated Xiaomi responses. The release artifact uses the normal app entry point. No physical Galaxy S26+, watch, band, Health Connect provider, private backup, credentials or personal records were used for testing.

The baseline inventory covered 1,548 tracked paths including 301 Dart files under `lib/`, 25 Kotlin files, 156 Flutter test suites and six workflows. Inventory and dependency traversal cover a broader set of files than line-by-line review. Review focused on entry points, storage, merge, native boundaries and changed callers. Host tests cannot establish that every page, dialog, notification, hardware configuration or interruption works.

### 10.2 Test register

Commands below are run from the repository root unless a directory is given. [TESTING.md](TESTING.md) has the complete command lines. Section 2 contains the exact inputs, assertions, before and after observations and source locations for each new regression. [QA_SUITES.csv](QA_SUITES.csv) records the final result by file. In the feature table, each test name expands to `test/<name>_test.dart`.

| ID | Environment, setup and procedure | Expected result | Observed evidence | Status |
|---|---|---|---|---|
| T-20 | H, baseline. Read tracked paths, resolve literal Dart import, export and part directives relative to `lib/`. Parse XML, YAML, JSON and ARB. Run `bash -n` on tracked shell scripts. Resolve declared asset paths and join dish ingredients to food IDs. | All paths and IDs resolve. Parsers succeed. | 1,663 local edges, zero missing paths. Parsed 36 XML, 18 YAML including workflows, 18 JSON and one ARB. 11 scripts passed syntax checks. All 16 declared asset paths exist. 561 distinct food IDs and 59 distinct dishes. All 90 referenced ingredient IDs resolve. | Passed for these structural checks |
| T-21 | H, isolated baseline checkout. Run `flutter analyze --no-pub --no-fatal-infos` and `flutter test --no-pub -r expanded -j 2`. | Record existing diagnostics and outcomes. | 2,102 passed, six private fixtures skipped, zero failed. Analyzer exited nonzero with six warnings confined to temporary probes under `tool/`. Tracked code had eight informational diagnostics, zero warnings or errors. | Partially verified |
| T-22 | H, all four package roots. Enforce lockfiles, then run `dart analyze` and `dart test -r expanded` in `packages/sync`, `server` and `mcp`. | Locked versions resolve. All package tests pass. | All four resolutions succeeded. The three package analyzers reported no issues. 19 sync, 23 server and six MCP tests passed. | Passed |
| T-23 | H. Add the targeted tests to the baseline and rerun against fixes. Use the QA-050 through QA-059 cases in section 2. | Fail on original scenarios and preserve normal, repeated and retry paths on corrected code. | Both simulated write failures, both direct watch faults, meal over-refund, contrast, week row, unwritable merge, alarm reload and both Home map checks failed as described. QA-055 was identified from source. A run compiled an intermediate edit and was discarded. The first complete corrected run passed 2,117 with six skips. Both added map tests then passed. | Passed for host regressions, native checks open |
| T-24 | H, final source. Run all `test/` files with two workers and a JSON event reporter. Count non-hidden `testDone` events, separating skips. | No failed tests or extra skips. | 2,119 passed across 157 suites. Six tests skipped for unavailable private fixtures in `fitnotes_backup`, `gymkeeper_import`, `import_real_files` and `stats_realdata`. Zero failures. The 17 new cases passed. JSON counts match the runner total after 17 min 25 s. | Passed for available tests |
| T-25 | H, final source. Run `flutter analyze --no-pub --no-fatal-infos`, then `git diff --check`. | No new diagnostics or whitespace errors. | Zero errors, zero warnings and the same eight style notes as the tracked baseline. No whitespace errors. | Passed |
| T-26 | H. Run `flutter pub outdated --show-all --json`. Filter entries with a current version. Inspect advisory, retraction and discontinuation flags. | No current pub.dev flags. | 132 current entries. Zero flags. 79 report a different latest version. This excludes native transitive artifacts and is not a security guarantee. | Passed for reported flags |
| T-27 | H, seeded data. Run `test/audit_probe.dart` and inspect the images and exception stream. | Render the 24 listed routes in all three configurations without Flutter exceptions. | 79 passed in the focused run including Home, new look, theme, watch and the four probe cases. Captured 72 PNGs with no reported Flutter render exception. Selected images were inspected. Native screen and heart channels were unavailable. The notification mock also logged uninitialized plugin messages. These runs do not verify reminders or hardware. | Passed for rendering, partially verified for usability |
| T-28 | H. `flutter test --no-pub -r expanded tool/robot --dart-define=SEED=7 --timeout 5m -j 1`. | No crashes or state mismatches. Inspect each robot's own findings as well as the exit code. | All six tests passed. 3,003 actions across 135 kinds and 19 synthetic profiles with zero reported state findings. Five navigation runs tapped 39, 45, 30, 25 and 44 distinct controls respectively. The listening run logged four TINY bounds and no SILENT entries. | Passed for stress and persistence, partially verified for accessibility |
| T-29 | H. Seed the load, save and record probe with 1,000 generated workouts plus today's workout. Nine repetitions. | Report timings under equivalent conditions if possible. | See section 10.4. Host load was variable. | Partially verified |
| T-30 | H. Run `flutter build apk --no-pub --debug`, `flutter build apk --no-pub --release --split-per-abi`, `flutter build bundle --no-pub --debug`. | Compile both APKs and an Android bundle. | All required an Android SDK. Only command-line tools were available and platform installation required license acceptance. With Clang 19, `flutter build bundle --target-platform=linux-x64 --debug --no-pub --asset-dir=build/qa-linux-assets` succeeded. CI supplied Android builds in T-33. | Blocked locally for Android |
| T-31 | D. Run `gh workflow run apk.yml --ref next-update -f phones=true -f only=pages -f lint=true` at `059bf08`. | Open the Android test app, navigate the main pages, recover from a process stop and check for crashes. | [Android 16 page job](https://github.com/markosbarkos/GymManeFork/actions/runs/52840566225/job/163575901196) completed in 10 min 2 s. 71 OK, zero WRONG, no reported crash. Checked first launch, muscle selection, progress, exercise detail, nutrition, settings, saved food and rest after process termination, rotation, large text and 900 injected events. | Passed for the emulator test entry point |
| T-32 | D. Pair a test watch and band, revoke and restore permissions, interrupt a transfer and retry. Lock the screen during a rest. Kill and relaunch with a synthetic workout and low storage. | No lost records, duplicates, abandoned playback or unauthorized exports. Alarms and UI recover. | No paired hardware, Android services or controlled account. | Not tested |
| T-33 | GitHub Actions, `059bf08`. Run the fork's `apk.yml` with `phones=true`, `only=pages`, `lint=true`. Verify each build step, analysis and tests. | Debug and release APKs compile, release artifact uploads and test job passes. | [Debug APK](https://github.com/markosbarkos/GymManeFork/actions/runs/52840566225/job/163572891019) built. [Release job](https://github.com/markosbarkos/GymManeFork/actions/runs/52840566225/job/163572891675) built armeabi-v7a, arm64-v8a and x86_64 splits, uploaded the ARM64 APK, and passed analysis and tests. The artifact was built for verification. No release was published. | Passed |
| T-34 | Same workflow. Inspect `./gradlew :app:lintDebug` and the findings printed from `build/app/reports/lint-results-debug.xml`. Compare the sorted LINT lines to [T-17](https://github.com/markosbarkos/GymManeFork/actions/runs/52744288156/job/163245024098). | No new findings. Assess Gradle success independently. | The Gradle Lint task failed with 16 errors and 163 warnings. The containing job passed because the script continues when a report exists. All 179 printed findings match T-17, including severity, location and reported text. | Failed Lint, zero new findings |

**T-34 triage.** Thirteen NewApi errors at `StrapBridge.kt:135–163` refer to companion pairing. The caller checks `canPair` first, which requires API 26 or later at line 111. `QuickTiles.kt:102–112` uses the deprecated Intent overload only below API 34. The other two errors concern the optional watch declaration in `android/app/src/main/AndroidManifest.xml:39` and the Wear ProtoLayout opt-in at `GymTileService.kt:58`. There was no change to the Android tree relative to `9213809`. Distribution rules and watch compatibility remain open. Four static field warnings in `LiveNotifier` and `StrapBridge` need lifecycle evidence before classifying a leak. Both store application contexts. No checks were disabled.

### 10.3 Feature coverage and limits

Re-run a named suite with `flutter test --no-pub test/<name>_test.dart`. The file-level counts in T-24 are the host results for these scenarios. The last column records the remaining work. No hardware passes are inferred from host results.

| Area | Synthetic scenarios and expected behaviour | Evidence under T-24 | Remaining verification |
|---|---|---|---|
| Workout lifecycle | Start, edit, park, resume, save, cancel and rebuild saved sessions. Avoid duplicate sets or losing a reopened log. | `workout_session`, `workout_flow`, `continue_session`, `live_session`, `logged_edit` | Force-stop, low memory, long background intervals and real notification actions |
| Exercise library and body | Search aliases, filter, edit custom exercises, retain merged IDs, draw poses and resolve muscle hits. | `exercise_library`, `custom_exercises`, `merged_ids`, `muscle_map`, `body_hit`, `figure` | Touch precision and frame cadence on hardware |
| Plans and routines | Create, edit, schedule, archive and delete. Recover a partial day and respect rest days. | `routines`, `weekly_plan`, `rotation`, `home`, `course`, QA-056 | Notification rescheduling across Android upgrades |
| Rest and recovery | Pause, adjust and recover elapsed or queued actions. Match a restored custom sound to its file. | `rest_timer`, `phase_clock`, `rest_alarm`, `live_recovery`, QA-058 | Doze, reboot, exact alarm denial, audio focus and notification visibility |
| Media | Replace, reload and restore photos and preserve media on failed writes. | `profile_photo`, `moments`, `timeline`, `backup_zip`, QA-050 and QA-057 | Android picker cancellation, camera, codecs, corrupted playback and low disk |
| Navigation and settings | Follow Back through nested pages, preserve scroll and keyboard access, test stored themes, English strings and units. | `route_stack`, `shell_transition`, `sheet_keyboard`, `scroll_keep`, `settings`, `theme`, `i18n`, `units` | Predictive Back and interrupted rotation on device. English is the only shipped language. |
| Xiaomi | Parse test responses and hand off fresh background data once. Keep an older or different account's result out. | `xiaomi`, `band_job`, `band_source`, `band_workouts` | Actual login, expired sessions, offline recovery and vendor power settings |
| Health and watch | Preserve client IDs, retry refusals, suppress duplicate outgoing transfers and preserve the phone profile. | `health`, `health_steps`, `wear`, QA-051, QA-052 and QA-055 | Permission revocation, transport interruption, native record versions and paired reconnection |
| Persistence and exchange | Round-trip state, reject invalid imports, preserve old data, handle missing keys and avoid adopting a failed merge. | `persistence`, `backup_complete`, `backup_roundtrip`, `backup_write`, `import_backups`, `export`, sync package | Physical upgrades, huge archives and abrupt interruption during actual storage writes |
| Food and recovery data | Edit, copy, move and undo portions without changing logged nutrition or creating extra stock. | `nutrition`, `nutrition_log`, `batch_portions`, `recovery`, `readiness`, QA-053 | Device integration, time changes and the two phone-only reports in KNOWN_ISSUES |

The phone reports in [KNOWN_ISSUES.md](KNOWN_ISSUES.md) are kept separate from reproduced defects. The profile page's pull and recap overlay are in `lib/screens/profile_screen.dart` (`_move`, `_release`). The Copy request action lives in `lib/screens/nutrition/ai.dart` (`_askPage`, `_copy`). A static screenshot does not reproduce either reported gesture or transient visual state. No changes were made to the requested future updates.

### 10.4 Measurements and interface evidence

Debug host only. Each sample reloads the in-memory preference mock, calls `persistNow` and obtains `recordsBySession`. Times below are median milliseconds with the observed range. Both early runs had 1,001 workouts and 52 food entries. RSS is the test process after the loop, not peak memory.

| Source | Load | Save | Record lookup | RSS bytes |
|---|---|---|---|---|
| `d9b1ae3` | 485 (295–1,073) | 562 (162–861) | 841 (89–1,421) | 294,842,368 |
| `6c03e1e` app content | 393 (194–4,992) | 305 (231–688) | 196 (107–703) | 298,147,840 |
| `ff94e36` | 347 (262–777) | 279 (145–881) | 148 (85–392) | 287,543,296 |

The spread and the competing processes make speedup or regression claims unreliable. These are neither cold starts nor disk measurements. No optimization is claimed. Android cold startup, CPU, memory pressure, image decode, refresh rates, missed frames, long-term leaks and background battery use need profile-mode traces on the same physical device. Capture Flutter DevTools performance and memory traces, Activity Manager startup times, `dumpsys gfxinfo`, `dumpsys meminfo` and filtered Logcat before drawing conclusions.

The screen matrix uses logical sizes 320 × 568 light at 2× density, 390 × 844 dark at 3× and 740 × 360 AMOLED at 1×. Requested system scales are 2, 1 and 1.3 respectively. `GymManeApp` limits the system factor to 1.15 before applying the in-app large factor of 1.12. These are not effective 200% text tests. Calm motion was on and blur off. The first baseline probe opened a course without creating one, yielding an empty body. The checked-in probe creates it first. No baseline visual comparison is claimed for that page.

The listening robot measures visible rectangles. It reported 216 × 16 for search, 14 × 34 for the Shoulders filter, 332 × 12 for the Curtsy Lunge row and 52 × 4 for its preview. See `lib/widgets/ui_kit.dart:363–391` and `lib/screens/exercise_picker.dart:141–146,169–187,216–237`. Scrolling can clip those rectangles. The results do not establish actual tap areas. Confirm with TalkBack and touch on a Galaxy S26+ before changing them. The screen matrix was already complete when the owner asked to skip further small-screen runs.

### 10.5 Review criteria and security boundaries

These are individual observations using the listed references. No framework certification or complete conformity assessment was performed.

| Reference or quality characteristic | Evidence reviewed | Limit or decision |
|---|---|---|
| [Flutter architecture](https://docs.flutter.dev/app-architecture/guide) and ISO/IEC 25010 maintainability | `main.dart` initializes stores and selects phone or watch. `FitState` owns mixins and the route stack. The source graph has six mutually dependent groups of 2, 2, 2, 2, 3 and 18 files. One pair is generated localization code. | The largest group crosses state and UI via `fit_state.dart`. A cycle alone does not demonstrate a runtime fault. Kept the architecture and reused the phase palette. Static traversal misses conditional imports such as the web transport. |
| ISO/IEC 25010 functional suitability, reliability and compatibility | T-22 to T-24 and QA-050 to QA-059. Old food entries retain their default interpretation. Storage is one preference document plus separate files, without an SQL schema. | Restore rollback and retry have bounded evidence. File writes and preferences are not a single atomic transaction. No blanket guarantee of power-loss safety or native upgrade compatibility. |
| ISO/IEC 25010 performance efficiency | T-29, sample sizes and timing ranges above. | Device equivalence and thermal conditions unknown. |
| [Android core quality](https://developer.android.com/docs/quality-guidelines/core-app-quality) and [Flutter accessibility](https://docs.flutter.dev/ui/accessibility-and-internationalization/accessibility) | T-27, T-28, gesture, session and keyboard suites. Source review of lifecycle, timers and channel paths. | Host tests do not establish ANR freedom, correct native lifecycle disposal or focus order across all dialogs. |
| [Material accessibility](https://m3.material.io/foundations/accessible-design/overview) and [WCAG 2.2](https://www.w3.org/TR/WCAG22/) 1.4.3, 1.4.4, 1.4.10, 2.5.8, 4.1.2 | Solid color ratios, three screen configurations and the Home action are covered by QA-054 and QA-059. The regression uses a 48 logical pixel minimum for the map scenario. | The 48 dp Android recommendation and 24 CSS pixel WCAG minimum are separate measures. The scale cap, focus, contrast on layered backgrounds, full reflow and TalkBack remain open. |
| [OWASP MASVS](https://mas.owasp.org/MASVS/) storage and privacy, [MASTG](https://mas.owasp.org/MASTG/) inspection | Main manifest disables OS backup. `XiaomiBridge.kt` uses Android Keystore for session material. `XiaomiSignInActivity.kt` disables file and content access. Watch errors now record type only. | Health history, time-based retry identifiers, unencrypted user exports and sync folders require private handling. Inspect Android logs, cached files and actual device transfer behaviour separately. |
| MASVS authentication and network | `XiaomiCloud._exchange` checks trusted redirects, scopes account cookies and bounds the hops. `xiaomi_test.dart` uses stand-ins. | No live credentials, interception, intrusive requests or independent validation of the remote service. |
| MASVS platform and code | Main manifest declares 33 permissions. Four exported tile or complication services have binding permissions. Review also counted MainActivity and 13 exported aliases. T-20 and T-26 cover tracked configuration and reported pub flags. | Inspect the merged manifest and native dependencies on a real build. The fork workflow prints Lint findings even when the Gradle Lint task fails. A green workflow alone is insufficient. |

### 10.6 Decision

The ten changes passed their host checks. Both APKs built and the Android 16 test app passed its launch and page checks. Lint still fails with the same findings as the earlier audit. No production release decision follows from this run. The owner requested essential checks only, so the rest of the emulator matrix and the upgrade run were deferred. The release APK was compiled, while the emulator ran a separate test entry point. Physical storage failures, watch and Health Connect transfers, Xiaomi sign-in, TalkBack and on-device performance remain unverified. Prioritize the Galaxy S26+ for device checks. Preserve a separate backup before any update to a phone with real data. See [KNOWN_ISSUES.md](KNOWN_ISSUES.md) for the two phone observations and remaining risks.

## 11. The second hunt, 1.1.2+30 (Claude, 2026-12-31)

The owner asked for the most thorough pass possible. Three rounds, 24 agents, each with its own part of the app and its own copy of the code. **About 250 entries (QA-060 to QA-230), each with steps, cause, fix and test, are in [QA_FAULTS.md](QA_FAULTS.md).** That file also lists what every agent tried and found right, and what still needs a real phone, band or watch.

### 11.1 Who did what

| Round | Agents | What they did |
|---|---|---|
| 1 | five areas, two agents each: workouts and coaching, food and recovery, storage and sync, everyday use, memory and lifecycle | The first agent hunted and fixed. The second took each fix out again to see its test fail, and hunted from another side |
| 2 | three that only tried to break the joined result, then four that fixed: training, food, data, pages | The three found 19 things, some made by round 1 |
| 3 | four that only tried to break it, one of them with 60 simulated days per person and its own bookkeeping, then three that fixed | 22 findings, among them two serious ones made by the earlier rounds (QA-200, QA-201) |
| Lead | joined the branches, the faults between two areas, the test phone, all final checks | found QA-230, made by round 3, with the random robot |

| Severity | Entries |
|---|---|
| Critical | 1: photos and alarm sounds were deleted before the change was saved (QA-100) |
| High | about 35 |
| Medium | about 85 |
| Low | about 130 |

### 11.2 Final checks

| Check | Result |
|---|---|
| Analyzer | 0 errors, 0 warnings, the same 8 hints |
| All tests of the app | 2,465 passed, 0 failed, 6 skipped (private files that are not in the repository) |
| `packages/sync`, `server`, `mcp` | 20, 23 and 6 passed |
| All tests with the clock at 1 January 00:03 in New York | only tests failed that wrote a workout of 10 minutes and expected it on the new day. Corrected |
| All tests on the night of the clock change, 01:50 in New York | one test of file ages can't pass with a moved clock, one test corrected |
| Six robots, 75 seconds each | about 47,000 taps and 18,000 random actions with saving and opening. One find, QA-230, fixed. Four more memory robots with other seeds, 65,000 actions: nothing |
| GitHub: debug build, release build, Android Lint | all passed, tests there too. Lint: the same 16 old errors about guarded or watch code, 168 warnings (5 new ones that only concern a watch) |
| Android 16 test phone | [run 52939407399](https://github.com/markosbarkos/GymManeFork/actions/runs/52939407399): no crash. Workout 75, pages 71, coach 46, drawings 16, update over 1.1.1 19 and slow graphics 3 checks passed. New walk `ways`: 97 checks, every way into the app finds the open one, and shared texts and files arrive once |

### 11.3 What the owner reported

| Report | Cause | Checked |
|---|---|---|
| The profile picture breaks loose | While pulling, the real picture was hidden and a second one drawn along a curve. 1.1.0 had it too (QA-120) | frame by frame while pulling, before and after |
| "Copy request" half grey | The fade at the lower edge of the sheet was painted over the button (QA-121) | as a picture at 384 and 412 wide |
| Shakes lag when they open | The liquid was coloured strip by strip, 48 extra passes for one drawing (QA-080) | one drawing of the big shaker: 1,050 to 1,390 ms before, about 44 ms after, both with the phone's drawing engine on the computer. How smooth it feels needs the phone |

### 11.4 Not proven

- **A test phone is no Galaxy S26+.** No real band, Xiaomi account, camera, sticker, Health Connect with data of other apps, or Samsung keyboard was used.
- **QA-089e** has no test that failed before the fix. **QA-123b** and **QA-128b** have none of their own.
- Sideways typing with a real keyboard, the feel of the short pauses against double taps, battery use and smoothness need a hand on the phone.

### 11.5 Suspicions that were left alone

- A saved week that both phones changed between two syncs can stay different on them. Seen in 1 of 110 random runs, nothing was lost.
- Protein, feats and steps: rare differences after restarts in hostile test runs were not followed further.
- If both phones do different course workouts before a sync while "How was it?" is open on one of them, that one may close without counting.
- A deleted workout history stays in Health Connect. See the open questions in [KNOWN_ISSUES.md](KNOWN_ISSUES.md), 6.7.

## 12. The long test of the coach and the course, 1.1.3+31 (Claude, 2026-12-31)

The owner asked for a day of work on the coach: use it like a person, check processor, memory, data and battery, make sure that everything it gives is safe and doable, fix what is found, and test again. **All findings, changes and tests: [QA_COACH.md](QA_COACH.md).**

### 12.1 Who did what

| Round | Agents | What they did | Result |
|---|---|---|---|
| 1, find | 7 | three lived the course as made-up people (a beginner for a year, a messy life, nine different people), one each for safety, for processor and battery, for saved data, for where the course leads in 1,000 steps | 151 findings |
| 1, repair | 5 | how much, which moves, which day, pages and words, work of the phone | QA-231 to QA-354, joined by the lead (QA-361) |
| 2, find | 8 | three lives again, safety, a review of the whole change, the phone's work, and two who tried every old finding again | 118 of 151 fixed, 24 partly, 1 not, 6 left on purpose, 2 could not be checked; 87 new findings, many of them the same seen by several |
| 2, repair | 5 | four areas, then one who joined them and lived 41 more years with made-up people | QA-362 to QA-430, QA-436 to QA-439 |
| 3, find | 6 | review of the second repair, safety, a steady and a messy life, updates and two phones, speed and data | 31 findings, several of them the same |
| 3, repair | the lead and 5 | patches of the finders joined, one missing fix, tests, then two who lived everything again and read every line. Several first fixes were only half right and were completed | QA-440 to QA-467 |
| Recheck | 3 | the finished build: lives and safety, a person on the real pages, a reader with old data and two phones | nothing that stops a release; the small things became QA-468 to QA-473 |

"Lived" means: the real pages, tapped through by a test with a clock that can be moved, workouts finished set by set, answers from a simple model of a body or a fixed habit.

### 12.2 The worst of it

| Found | Since | Now |
|---|---|---|
| Weights sank to 2.5 kg over time, or rose after "Too hard" | before 1.1.3 | QA-231, QA-237, QA-362 |
| From step 80 on nothing new and nothing harder | before 1.1.3 | `course_growth_test.dart`, 1,000 steps |
| "Swap" offered handstands and heavy barbells to a beginner | before 1.1.3 | QA-256, QA-257 |
| The reminder rang on another day than Home named | before 1.1.3 | QA-295 |
| A walk every day kept an overdue course away for ever | made by the first repair | QA-401 |
| "Too easy" raised every weight at once, also for the young and the old | made by the second repair | QA-446 |
| After a long break the repeated steps were lost | made by the first repair | QA-440 |
| Always leaving out the same main move stopped the course | made by the first repair | QA-397 |
| About 70% more sets a week at step 61 for some people | partly older | `_splitsSoftly`, QA-437 |

### 12.3 Final checks

| Check | Result |
|---|---|
| Analyzer | 0 errors, 0 warnings, the same 8 hints |
| All tests of the app | 2,742 passed, 0 failed, 6 skipped (private files) |
| `packages/sync` | 27 passed |
| Course tests just before and just after midnight, on the nights of a clock change and on 28 February | only tests failed that depend on the hour, the app was right. Most got a guard |
| Six robots, 75 seconds each | about 47,000 taps and 16,400 random actions with saving and opening: nothing |
| Lives on the last rounds | more than 700 made-up people, among them 627 who were walked for 70 days each: no crash, no lost workout, the streak never fell without a missed day |
| GitHub: debug build, release build, Android Lint | passed. Lint: the same 16 old errors, 166 warnings |
| Android 16 test phone | [run 53013254141](https://github.com/markosbarkos/GymManeFork/actions/runs/53013254141): workout 75, pages 71, coach 46, drawings 16, ways into the app 97, update over 1.1.2 19, slow graphics 3 and measuring 29 checks passed, 0 failed, no crash |

### 12.4 Measured on the Android 16 test phone

[Run 53013266529](https://github.com/markosbarkos/GymManeFork/actions/runs/53013266529), 1.1.2 (`7894654`) and this version one after the other on the same phone, with 400 workouts of history. It was measured three times on this day with nearly the same results; written data varied most (17 to 21 MB before, 13 to 15 MB now).

| | 1.1.2 | 1.1.3 |
|---|---|---|
| Start until the first picture | 1,598 ms | 1,290 ms |
| A change until Home shows it | 52 ms | 16 ms |
| Notifications in 10 s of a set or break, app in front | 12 to 15 | 0 |
| Android's own bar during a set or break | 3 to 5% of a core | 0 to 0.4% |
| Written for one workout | 21.1 MB | 13.2 MB |
| Memory after five workouts | 134 MB | 131 MB |
| CPU of the app in a set, a break, a plank | 68 to 77% | 68 to 83%, not better |
| Home, course page and a paused workout, nothing moving | 0 pictures a second | 0 |
| Screen off, workout running | 1% | 0.7% |

The test phone draws without a graphics chip, so its CPU numbers in a workout are far above those of a real phone and only compare the two versions. The new version drew more pictures a second in the same time (50 to 58 instead of 47 to 51 in a set).

### 12.5 Not proven

- **Safe means checked against published advice** (sources in QA_COACH.md), by rules and made-up people. No doctor, trainer or real body was part of it.
- **The test phone is no Galaxy S26+.** Battery in percent, graphics and how smooth it feels need the real phone.
- The watch app was not tried with the new course.
- **After the recheck** seven small fixes and "no snow" were added. They have tests and ran on the test phone, but were not lived through again for months.
