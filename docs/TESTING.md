# Testing

> Written by Claude (QA audit), 2026-12-30. What was tested and what came out: [QA_REPORT.md](QA_REPORT.md).

## 1. The short way

```bash
export PATH=<flutter>/bin:$PATH
flutter analyze --no-fatal-infos          # must stay at 0 errors, 0 warnings, 8 hints
flutter test                              # all tests of the app, about 5 minutes on 4 cores
(cd packages/sync && dart test)           # joining two copies of the data
(cd server && dart test); (cd mcp && dart test)
flutter test tool/robot                   # random taps and actions, 6 minutes, before you hand over a version
```

One file: `flutter test test/course_test.dart`. One test: add `--name "part of its name"`.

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
8. A lot of data at once: `fillEverything()` from the same file.

## 4. On a real Android system

Only Android 16. The owner decided that on 2026-12-30.

```bash
gh workflow run apk.yml --ref next-update -f phones=true -f only=everything -f before=45a7356 -f show=true -f lint=true
```

| Walk (`only=`) | What it does | Takes |
|---|---|---|
| `workout` | by sets and by time, pause, notification, screen off, swiped away, closed by Android, random taps | 17 min |
| `pages` | every main page, sheets, food, settings, sideways, random taps | 9 min |
| `coach` | introduction, course, first workout, the questions, sick, too hard | 7 min |
| `drawings` | all drawings, twice, with speed and memory | 15 min |
| `everything` | all of them, slow graphics, and an update over `before=` | about 30 min plus building |

- `OK` and `WRONG` stand in the log of each job. `show=true` writes the pictures into the log (`PICTURE name data`, base64, WebP).
- The update walk prints how long the older and the new version need until the first picture, five starts each.
- `before=` is the version people have on their phones: `45a7356` is 1.1.0, `9cef1b8` is 1.0.7.
- `lint=true` makes a debug build and lists what Android Lint says (`LINT …`). On 2026-12-30: 16 errors, all looked at, none real (section 4 of the quality report).
- The app in this check answers questions about its state (`test/on_android/open_check.dart`). It has a false Xiaomi server and made-up data. No real account is ever used.

## 5. What is not covered

- a real Xiaomi phone with a real band and the real Mi Fitness: only the owner can do that
- the real Health Connect with data of other apps
- a really full phone
- the watch, iPhone, web and own server: not built since the fork began (the server's own tests run)
- how it feels: speed of animations, sounds, vibration
