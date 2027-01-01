# Testing

> Written by Claude (QA audit), 2026-12-30. What was tested and what came out: [QA_REPORT.md](QA_REPORT.md).
> Codex added the 1.1.1+29 regression procedure on 2026-12-30 for `6c03e1e` and `ff94e36`.

## 1. The short way

Choose checks that cover the change. Prioritize the owner's Galaxy S26+ and use Android 16 for device tests. Extra small-screen runs are optional. Keep the existing regression cases. The complete commands below reproduce the broader audit.

```bash
export PATH=<flutter>/bin:$PATH
flutter analyze --no-fatal-infos          # must stay at 0 errors, 0 warnings, 8 hints
flutter test                              # all tests of the app, about 5 minutes on 4 cores
(cd packages/sync && dart test)           # joining two copies of the data
(cd server && dart test); (cd mcp && dart test)
flutter test tool/robot                   # random taps and actions, 6 minutes, before you hand over a version
```

One file: `flutter test test/course_test.dart`. One test: add `--name "part of its name"`.

### Repeat the maintenance checks

Use the pinned toolchain in [DEVELOPMENT_GUIDE.md](DEVELOPMENT_GUIDE.md). Run from the project root. Use a new output directory for each revision. All UI fixtures are generated locally.

```bash
flutter pub get --enforce-lockfile
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub -r expanded -j 1 --timeout 5m --name 'QA-05[0-9]' \
  test/backup_write_test.dart test/backup_zip_test.dart test/alarm_sound_test.dart \
  test/wear_test.dart test/nutrition_test.dart test/theme_test.dart test/health_test.dart test/home_test.dart \
  test/new_look_test.dart
flutter test --no-pub -r expanded test -j 2 --timeout 10m --file-reporter json:build/suite.jsonl
flutter test --no-pub -r expanded test/audit_probe.dart --timeout 10m -j 1 --dart-define=STAGE=after
flutter test --no-pub -r expanded tool/robot --dart-define=SEED=7 --timeout 5m -j 1
flutter pub outdated --show-all --json
```

In each of `packages/sync`, `server` and `mcp`, run `dart pub get --enforce-lockfile`, `dart analyze` and `dart test -r expanded`. Check skipped files and hidden setup errors in the JSON event stream. Expanded output can show another active test's name when jobs overlap.

The opt-in probe writes PNGs to `build/qa-screens/` or the directory passed with `--dart-define=QA_DIR=…`. It uses real fonts, mock preferences, seed 7, calm motion, large in-app text and blur off. Inspect Home, exercise detail, the guide, settings and landscape clipping by eye. A rendered image alone does not verify navigation, focus, spoken labels, playback or persistence. The timing line gives nine wall-clock samples in microseconds and process RSS in bytes. Compare repeated runs at the same load. For the original code, copy the probe to the old checkout and drop only the checks on the returned boolean because `persistNow` returned void.

For a real Android check use a disposable API 36 image, signed synthetic upgrade fixtures and the existing scripts in section 4. Try loss of permission, rotation, offline to online, force-stop and reopening, low storage, rapid Back and screen reader focus. Verify the saved records and media after each interruption. Keep raw logs private. Never use an owner's backup, account, paired device or health history as test input.

## 2. What there is

| Kind | Where | What it is good for |
|---|---|---|
| Logic | most files in `test/` | one file per topic. They use the global `fit` and `fit.resetAllData()` in `setUp` |
| Pages | `*_screen_test.dart`, `three_pages_test.dart`, `new_look_test.dart`, `smoke_test.dart` | build a page, tap, look for texts. Several sizes, text sizes and looks |
| Small, sideways, large text | `recap_fit_test.dart`, `three_pages_test.dart` | nothing may be cut off |
| Names for screen readers | `names_test.dart` | every button on 24 pages has a name |
| Contrast | `theme_test.dart` | small text can be read in every look |
| Nothing left in memory | `leftovers_test.dart` | pages, sheets and windows clean up |
| Speed | `records_test.dart` (QA-041) | 2,000 workouts are counted at once |
| Saved data | `persistence_test.dart`, `backup_*_test.dart`, `continue_session_test.dart`, `save_guard_test.dart` | restart, backup, damaged data |
| Import | `import_test.dart`, `import_backups_test.dart`, `garmin_import_test.dart` and others | files of other apps, damaged ones too |
| Drawings | `figure_test.dart`, `exercise_art_test.dart` | every exercise has one that moves |
| The course | `course_dose_test` (how much), `course_moves_test` (which move), `course_when_test` (which day), `course_pages_test` (words), `course_growth_test` (1,000 steps, 90 s), `course_variety_test` (turns of the main moves, pools, safety, about 110 s), `coach_inside_test` (work of the phone) | each found fault of the long coach test, QA-231 and up |
| Robot | [`tool/robot/`](../tool/robot/README.md) | random taps with made-up data and the real fonts; random actions with saving and opening in between |
| Real Android | `test/on_android/`, started on GitHub | see section 4 |

A test of a fixed fault carries its number: `QA-021 a day off can be marked …`.

## 3. How to write one

1. Put it into the file of its topic. A new file only for a new topic.
2. For a fault: write the test first and see it fail, then fix.
3. Saving: `await fit.persistNow()`, then `fit.loadFromStore()`. The store keeps the first `SharedPreferences` of a test file, so read it back through `Store.instance.load()`.
4. Time: `todayDate()` and `shiftDays`, never a fixed date for "today". `guideNow` moves the clock of a workout. `dayCutoffHour` is global, set it back.
5. Phone functions answer through channels. Give them a stand-in with `setMockMethodCallHandler` (examples: `rest_alarm_test.dart`, `health_test.dart`).
6. Pages: set `tester.view.physicalSize` and `devicePixelRatio`, pump with a length. Never `pumpAndSettle` on pages with moving drawings, it does not end. At the end pump an empty box and 3 to 5 seconds, so that no clock is left.
7. The letters in tests are wider than the real ones. If a line only overflows there, load the real ones: `loadFonts()` from `tool/robot/filled.dart`.
8. Use `fillEverything()` from the same file for large data sets. It creates fictional profiles and intentionally long workout names. Label any shared screenshots as synthetic. Never use a real backup for these tests.

## 4. On a real Android system

Only Android 16. The owner decided that on 2026-12-30.

For launch and navigation only, use the targeted command below. It also builds the debug and release APKs. The [audit run](https://github.com/markosbarkos/GymManeFork/actions/runs/52840566225) used this command on `059bf08`.

```bash
gh workflow run apk.yml --ref next-update -f phones=true -f only=pages -f lint=true
```

For a broader check including the older upgrade fixture, use the full matrix.

```bash
gh workflow run apk.yml --ref next-update -f phones=true -f only=everything -f before=45a7356 -f show=true -f lint=true
```

| Walk (`only=`) | What it does | Takes |
|---|---|---|
| `workout` | by sets and by time, pause, notification, screen off, swiped away, closed by Android, random taps | 17 min |
| `pages` | every main page, sheets, food, settings, sideways, random taps | 9 min |
| `coach` | introduction, course, first workout, the questions, sick, too hard | 7 min |
| `drawings` | all drawings, twice, with speed and memory | 15 min |
| `ways` | every way into the app: icon, share, file, sticker, reminder, tile, shortcut, Health Connect link, recent apps; also with a page of Android on top. The app must be open once and not start again | 12 min |
| `measure` | CPU, notifications, written data, memory and start time of this version and of `before=`, side by side: still pages, sets, breaks, planks, 5 workouts, 400 workouts of history. Not part of `everything` | about 20 min plus building |
| `everything` | all except `measure`, slow graphics, and an update over `before=` | about 30 min plus building |

- `OK` and `WRONG` stand in the log of each job. `show=true` writes the pictures into the log (`PICTURE name data`, base64, WebP).
- The update walk prints how long the older and the new version need until the first picture, five starts each.
- Choose `before=` for the source of the upgrade. The example above starts at 1.1.0 (`45a7356`). For the last packaged 1.1.1 use `9213809`. Confirm the revision and signature match the intended test.
- `lint=true` builds a debug APK and prints findings. The 16 errors in the earlier report are historical. Review the actual Gradle task status and current XML even when the workflow is green.
- The app in this check answers questions about its state (`test/on_android/open_check.dart`). It has a false Xiaomi server and made-up data. No real account is ever used.

### Device evidence to collect for the maintenance fixes

Use an isolated Android 16 device or emulator with generated data. Record model, API, display and font scale, refresh rate, battery settings, commit and build mode. Keep any logs private and remove identifiers before reporting.

1. Install the signed baseline. Create a routine, a workout, a custom alarm, a photo, a partially used batch and a non-default unit setting. Export a backup. Install the same-signed candidate over the baseline without clearing data. Compare records, media, food balance and settings after relaunch.
2. Restore a second synthetic archive. Interrupt the file provider and deny writes in a disposable test profile. Verify the first archive's data and media after failure. Restore again with access and verify the second archive, including its sound, immediately after restart.
3. With a test watch, interrupt one transfer, reconnect and sync twice. Check one workout on the phone and unchanged phone settings. Revoke Health Connect workout write access, save, restore access and refresh twice. Verify one client record. Repeat with sharing disabled and verify no retry.
4. Lock the phone during a rest and resume. Compare elapsed time, alarm and notification controls. Enable TalkBack and activate the Home map both after training and on a rest day. Check that the destination is announced correctly.
5. Establish a baseline and candidate under the same conditions. Use Flutter profile mode and DevTools for frame and memory traces. Compare repeated starts, Home to workout, drawing playback and a return from the background. Record ADB startup timings and `dumpsys gfxinfo`, process memory, skipped frames and relevant Logcat errors with each result. Separate debug instrumentation from release performance.

## 5. What is not covered

- Galaxy S26+ with a paired Mi Band and authorized Mi Fitness test account
- the real Health Connect with data of other apps
- a really full phone
- the watch, iPhone, web and own server: not built since the fork began (the server's own tests run)
- how it feels: speed of animations, sounds, vibration
