# The robot

It fills the app with made-up data and taps, holds, types, swipes and goes back at random, always choosing what it has tapped least. It uses the real fonts, so text that does not fit is found too. It found most of the cut-off sheets in `docs/QA_REPORT.md` (QA-034, QA-035).

```bash
flutter test tool/robot                                        # seven robots, one minute each
flutter test tool/robot --dart-define=SEED=7                   # other taps
flutter test tool/robot/small_test.dart --dart-define=SECONDS=150
```

| File | Screen |
|---|---|
| `phone_test.dart` | 390 x 844, dark |
| `small_test.dart` | 320 x 568, light, large text |
| `sideways_test.dart` | 740 x 360 |
| `large_text_test.dart` | 360 x 740, black, system text at 200 % |
| `listening_test.dart` | like the first, and it lists what a screen reader could not name (`SILENT`) and what is smaller than 24 x 24 (`TINY`, things cut by the edge of the screen are listed too) |
| `left_behind_test.dart` | 412 x 892. Run it with `--enable-vmservice`. After the taps it clears the memory and lists what is still held although its page is gone (`LEFT`). Some 40 of 22,000 page parts are normal, they wait for files that never come in a test |
| `memory_test.dart` | none. It calls 135 kinds of actions directly (workouts, routines, food, course, weights …), and after every fourth one it saves, opens again and compares everything. Nothing may be lost, and nothing may disappear unless the action was a deletion |

`FOUND` names the place in the code and the last six taps. The same seed on the same day does the same again.

It is not part of the normal tests: it depends on the time of day, and a find of the robot should not stop a build. Run it before you hand over a version.
