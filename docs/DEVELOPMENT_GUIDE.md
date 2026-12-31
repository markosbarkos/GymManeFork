# Development guide

> Updated by Codex on 2026-12-30 for `next-update`, version 1.1.1+29. Changes since the APK are in `6c03e1e` and `ff94e36`.

How to change the app safely. The rules that always apply are in [`AGENTS.md`](../AGENTS.md). The look is in [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md).

## 1. Set up

| Needs | Version |
|---|---|
| Flutter | 3.41.9 (Dart 3.11). The same version is set in `.github/workflows/apk.yml` |
| Java | 17 |
| Android SDK | compile and target 36, minimum 24 |

```bash
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos   # 8 known style hints, no warnings, no errors
flutter test                       # over 2,100 cases, including private fixture skips
flutter run
```

**Without a Flutter SDK** (a locked-down sandbox): you can still work. A plain Dart SDK can analyze files, and GitHub runs `flutter analyze` and `flutter test` in every build (section 9). Say clearly in your report what ran only on GitHub and what did not run at all.

## 2. The workflow for every change

Record `git rev-parse HEAD`, `git status --short`, `flutter --version`, `java -version` and `flutter doctor -v` before testing. For 1.1.1 use Dart 3.11.5 with Flutter 3.41.9. The project pins Gradle 8.14, Android Gradle Plugin 8.9.1 and Kotlin 2.1.0. Flutter supplies NDK 28.2.13676358. Use an SDK with platform 36, build tools and accepted Android licences. Keep machine paths in ignored `android/local.properties`.

Use a separate checkout to reproduce a fault before a fix. Copy only the regression test and its synthetic fixtures. A test that needs a new method cannot demonstrate the old failure by failing to compile. For storage tests, simulate both a rejected write and an exception. Reload the saved state and inspect the files before retrying. See [TESTING.md](TESTING.md).

For a local build run `flutter build apk --debug`, then `flutter build apk --release --split-per-abi`. Run `./gradlew :app:lintDebug` from `android/` after Flutter prepares the wrapper. Inspect the XML even if the workflow job is green. A Flutter bundle alone does not test Gradle, Kotlin or installation. Never substitute a debug key for an upgrade test of a signed build.

1. **Read.** `AGENTS.md`, the part of [FEATURE_REFERENCE.md](FEATURE_REFERENCE.md) you touch, and for anything visible [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md).
2. **Look at what is there.** Open the page's file, find the state behind it, and find a page that already does something close. Read its tests: they say what the owner reported before.
3. **Find what else it touches.** Section 14 of [CODEBASE_MAP.md](CODEBASE_MAP.md), then search for every use of the function or field.
4. **Decide the smallest change that fits the pattern.** Reuse parts. Do not clean up unrelated code on the way.
5. **Build it** by the rules in sections 3 to 6.
6. **Check it.** Run the analyzer, affected tests and new regressions. Use the full suite for changes with broad effects. For visible changes, prioritize the Galaxy S26+ on Android 16. Compare pictures before and after in the relevant modes, including large text, dark, light, sideways and calm motion. Skip separate small-screen runs unless they reproduce a fault.
7. **Think about old data.** Does a phone with last version's data open? Does an old backup restore?
8. **Update the documents** (section 12).
9. **Commit** with the reason, **push** to the work branch.
10. **Report** in a few plain words: what changed, what was checked, what was not.

A build is made only when the owner asks for one.

## 3. Code rules

- **No comments in the app's code.** Names and structure carry the meaning. The reason goes into the commit message. (The scripts in `test/on_android/` and the workflows may have short ones.)
- Single quotes. Lines up to about 110. **Do not run `dart format` on existing files:** none of them follows it (checked on 2026-12-30; the original project's files do not either), and it would bury your change in noise.
- Names: classes `UpperCamel`, everything else `lowerCamel`, constants with a leading `k` when they are public and at the top level (`kExercises`), private things with `_`. Names say what a thing is, in plain English (`restTints`, `courseMoves`).
- Small widgets, pure functions. A build method reads `fit` and calls its methods, it does not compute statistics.
- Prefer `switch` expressions, records and collection `if`/`for` over long helper classes, as the code around you does.
- **Every text a person can read** comes from `t.<key>`. A test finds literals.
- No `print`. Unexpected errors in background work go to `debugPrint` with a short sentence and `${e.runtimeType}`, never the error itself: its text can hold keys or health data.
- Do not leave dead code, unused texts or unused files behind.

### Layout rules that caused faults before

- Nothing with a `LayoutBuilder` inside `IntrinsicHeight` or `SliverFillRemaining(hasScrollBody: false)`. That includes `WholeWords`, `NameFit`, `LookTitle` and `ExerciseArt`. `FitText` is safe.
- No fixed heights around text. Use minimum heights.
- Wrap what changes often (the workout clock, a drawing) in its own listener, not the whole page.
- `PageStorageKey` on every scrolling page, so back returns to the same place.
- **Inside the builder of a sheet use the sheet's own `context`** (`sheet.gc`), never the one of the page. The page can be gone by then.
- **A sheet must scroll.** Its content goes into `SheetScroll`. On a small or turned phone, or with large text, it will not fit. A full page that can't scroll uses `TallEnough`, `BottomColumn` or `ShrinkToFit` (`ui_kit.dart`).
- Text that is only measured: `measured(...)`. Text drawn by a painter: `drawnOnce(TextPainter(...))`. Both clean up by themselves. For a curve on a given animation use `animation.drive(CurveTween(...))`, not a new `CurvedAnimation` in a build method.
- Every icon button needs a name for the screen reader. `test/names_test.dart` finds missing ones.

### Dates, numbers, units

- `todayDate()`, `shiftDays()`, `daysBetween()`. Never add 24 hours to get tomorrow: two days a year have 23 or 25 hours.
- Store kg, km, cm, seconds, kcal. Convert only when showing.
- Counts in texts use ICU plurals, `{n, plural, one{1 day} other{{n} days}}`.

### Errors

- Anything that comes from outside (files, pasted text, Xiaomi, Health Connect, other apps) may be missing, broken or hostile. Parse it with limits, return null or an empty result, tell the person in one short sentence, never lose existing data.
- Before anything is overwritten or deleted, keep the old state so it can be put back ("Undo").
- One broken part must not stop the app from opening.

## 4. Borders between the layers

| Layer | May use | Must not |
|---|---|---|
| `models/` | other models | `fit`, Flutter widgets, texts |
| `services/` (logic) | models, catalog | `fit`, widgets |
| `services/` (phone functions) | channels, plugins | widgets |
| `state/` | models, services, catalog, texts | widgets |
| `screens/`, `widgets/` | everything above through `fit` | change fields of `fit` directly, call `Store` |
| `figure/` | only itself | anything of the app |

Existing exceptions are few. Do not add new ones.

## 5. How to add or change things

### A new page

1. Ask whether it must be a page. A sheet or a part of an existing page is usually better.
2. Widget in `lib/screens/`, built from `look_kit.dart` parts, one `Place`.
3. Route: `_screen()` and `_compactTitle()` in `lib/app/app_shell.dart`, a `go…()` in the right state mixin that calls `pushRoute`, `pageOf`/`pageBack` in `lib/state/fit_state.dart` if it shows an object.
4. A way in **and** a way back. Check that every page can be reached (see the blood pressure page in [KNOWN_ISSUES.md](KNOWN_ISSUES.md) for what happens otherwise).
5. Texts, tests, a line in `FEATURE_REFERENCE.md` and `CODEBASE_MAP.md`.

### A sheet

`showAppSheet` with `AppSheet(children: [SheetTitle(…), …])`. It takes the tint of the page by itself. Choices are `BigChoice` or `OptionGroup`.

### A text

1. Add the key to `lib/l10n/app_en.arb`, with `@key` placeholders if it has values.
2. `flutter gen-l10n`, and commit the two generated files with it.
3. Curly apostrophes, singular and plural, as few words as possible.
4. When a text is no longer used, delete the key.

### A setting

1. First ask whether the app can decide it by itself. The owner wants fewer settings, not more.
2. Field and setter in `settings_state.dart` (or the mixin it belongs to), saved as in section 5.2 of [ARCHITECTURE.md](ARCHITECTURE.md).
3. The row in `_sectionBody` **and** in `_categories` (search) in `settings_screen.dart`, behind "More options" unless it is needed often.

### A saved field

Follow the eight steps in [ARCHITECTURE.md](ARCHITECTURE.md), section 5.2. This is where data gets lost if a step is missed.

### An exercise

1. `lib/catalog/exercise_catalog.dart`: a new unique `id`, name, main muscle, helper muscles, equipment, difficulty, `art`, steps.
2. Three short steps in `short_steps.dart`, other names in `exercise_aliases.dart`, needed items in `items.dart`, tempo or special kind in `guide_moves.dart`, hardness in `hardness.dart`.
3. A drawing (section 6). Without one, use the `art` of an exercise that really looks the same. Never leave `art` out, only the 17 sports have none.
4. "A little" muscles only with a study: `muscle_studies.dart` and `docs/muscle-studies.md`.
5. Never change or reuse an existing `id`: logged workouts point to it. If two become one, add the pair to `packages/sync/lib/merged_exercises.dart`.
6. Tests `catalog`, `exercise_library`, `figure`, `muscle_studies` enforce most of this.

### A food or a dish

1. A line in `assets/data/foods.tsv` with values from the Canadian Nutrient File, else USDA. Empty means unknown, `0` means none. One or two short sentences in `why`.
2. A photo `assets/food/<name>.webp`, cut out in the same style (`scripts/food_sticker.py`), which really shows this food and whose licence allows it. Source and licence go into `CREDITS.md`.
3. Dishes: a line in `assets/data/dishes.tsv`, ingredients by food id with grams, clear steps with safe temperatures, minutes.
4. No protein powders, creatine or other supplements. The owner's rule.

### A health value

Only real values from the band or Health Connect. `HealthMetric` in `health_metrics.dart`, reading in `HealthBridge.kt` or `xiaomi_health.dart`, joining in `health_state.dart`, healthy range with a source in `vital_scale.dart`, colour through `placeOf`. American or Canadian standards.

### A shared part or a colour

Do not change it to fix one page. If the change is right for all pages, look at every use first, compare pictures of them before and after in dark and light, and write it into `DESIGN_SYSTEM.md`.

### Native Android

- A new channel is called `gymmane/<name>`, its Kotlin class sits next to the others and is attached in `MainActivity.kt`. The Dart side checks `onAndroid` and survives a missing answer.
- New permissions need a reason a person would accept. Never remove one without checking who needs it (see the crash of 1.0.1).
- Background work goes through the existing job (`BandSync.kt`) and never writes the app's data.

## 6. Drawings

The three files in `assets/figure/` are made by the Python tool in `tool/figure/`, not by hand and not by the app. Its [README](../tool/figure/README.md) explains everything. In short:

```bash
cd tool/figure
./setup.sh                                          # once: Python packages, C helpers, viewer
python3 dview.py out.png 400 4 push-up@0,.33,.67,1  # look at a drawing
# write the change into moves_own.py, then
python3 make.py push-up                             # solve it, put it into the app's files, draw a picture
```

`make.py` replaces only the movements you name. All others stay byte for byte the same. Loading takes about four minutes each time, so change several at once.

**What a drawing must be:** see section 9 of [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md). The short form: white lines only, one thickness, a real body inside human limits, hands that grip, nothing passing through anything, head and working hands visible, the same tempo as the counter, no visible restart.

**The engine** is `lib/figure/figure_engine.dart`. Change it only for a fault that affects many drawings. Every change needs a look at many movements in motion, because a line that is right in one picture can flicker over time. It has to stay fast enough for 120 Hz.

`test/figure_test.dart` checks every movement: it is complete, joins up, stays in its frame, has the right kind and the right tempo.

## 7. Tests

```bash
flutter test test/course_test.dart     # one file
flutter test                           # full regression for broad changes
```

- One file per topic. Add to the one that fits. Many older tests have Spanish names, they come from the original project.
- `test/flutter_test_config.dart` sets the season to June, so that snow does not change the pictures.
- Widget tests check that the right words and buttons are there, that they do the right thing, and that the layout has room for large text.
- Anything saved gets a round trip: save, load, backup, restore, and old data without the field.
- Time: use the clocks that can be replaced (`guideNow`, `seasonNow`), never wait for real seconds.

**Checks on real Android systems** (`test/on_android/`). `open_check.dart` is the app with a fake Xiaomi server, made-up band data and answers to questions such as `state` and `words`. The shell scripts press buttons by their label, close the app, turn the phone, use large text and read the log for errors.

They need 20 to 30 minutes on GitHub, so the rule of the owner is: **only when a fault on a phone is being looked for, or when the owner asks.** Because they press by label, a changed button text must be changed there too.

## 8. Versions

The version stands in three places that must agree:

| File | Example |
|---|---|
| `pubspec.yaml` | `version: 1.1.2+30` |
| `lib/screens/about_screen.dart` | `kAppVersion` |
| `server/lib/src/server.dart` | `serverVersion` |

Raise it when a new APK with changes is handed over: the last number for fixes, the middle one for new features. The part after `+` goes up every time. Write the version into `CHANGELOG.md`.

## 9. Building the APK

Builds run on GitHub, not on a computer:

```bash
gh workflow run apk.yml --ref next-update -f phones=false
gh run watch <run id>
```

- About 9 minutes. The APK is the artifact **GymMane-apk** of the run and is kept for 90 days. Downloading an artifact needs a GitHub login.
- The job builds and uploads the APK first and then analyzes and tests, so a red run can still have an APK. **Do not hand over an APK from a red run** without saying what failed.
- `-f lint=true` also makes a debug build and writes everything Android Lint finds into the log.
- `-f phones=true -f only=everything|workout|pages|coach|drawings|ways` also opens the app on Android 16, the only version the owner wants checked. `-f show=true` writes the pictures into the log for an agent that can't download them. `-f before=<commit>` first installs an older version. `-f built=<run id>` repeats a check without building.
- **Signing:** the repository secret `APK_KEY` holds the key as base64. It must stay the same, or phones refuse to update over the installed app. Never print it, never replace it, never commit a key.
- The version code is made from the run number, so every new build installs over the last one.
- `build-apk.yml`, `build-ios.yml`, `selfhost.yml` and the issue workflows belong to the original project's releases. Do not use them.

## 10. Git

- Work on `next-update`. `main` is what people and new agents see first on GitHub. The owner wants both to hold the same, without being asked: after every push also `git push origin next-update:main` (it only ever goes forward). Do not merge, rename or force-push branches without being asked.
- One topic per commit. First line: what the person notices, in plain words. Body: the reason and anything odd. That is where the "why" of this project lives.
- Never commit keys, tokens, backups, personal data or real health data. The repository is public.
- Push after every finished step, so that nothing exists only in a sandbox.

## 11. The original project (upstream)

- Upstream is [InlitX/GymMane](https://github.com/InlitX/GymMane). This fork starts at its version 2.9.0 (`782a996`).
- Upstream has moved on. Its fixes up to 2.10.0 were gone through on 2026-12-30. What was taken over, what was left out and how to do it the next time: [UPSTREAM_SYNC.md](UPSTREAM_SYNC.md).
- **Do not merge a whole upstream version.** Both sides changed the same pages completely. Take single fixes instead:

```bash
git remote add upstream https://github.com/InlitX/GymMane
git fetch upstream --tags
git log --oneline v2.9.0..v2.10.0
git show <commit>          # read it, then apply the idea by hand or cherry-pick
```

- To make that easy, keep the parts that are still the same alike: file names, class names, the saved format, the order of the mixins, `packages/sync`.
- Keep the saved data readable by the original where possible. New keys are fine, changed meanings of old keys are not.
- What must stay because of the licence: GPL-3.0, the text "Based on GymMane by InlitX" on the About page, the credits in `CREDITS.md`, and the terms for the drawings in `ADDITIONAL_TERMS.md`.
- The original does not accept pull requests with an AI as an author or co-author. Do not send any.

## 12. Keeping the documents true

These files are part of the product. A change is finished when they are right again.

| You changed | Update |
|---|---|
| anything at all that you push | an entry on top of `TIMELINE.md`: date, version, your name, the basic changes |
| anything a person can notice | `CHANGELOG.md` under Unreleased, `FEATURE_REFERENCE.md` |
| a fault, found or fixed | `QA_REPORT.md` |
| a colour, size, part, motion | `DESIGN_SYSTEM.md` |
| files added, moved, removed | `CODEBASE_MAP.md` |
| state, saving, navigation, a bridge, a sync, a rule with numbers | `ARCHITECTURE.md` |
| a decision, or something tried and dropped | `DEVELOPMENT_HISTORY.md`, with the reason |
| a new version, a build, a branch | `CURRENT_STATE.md` |
| a fault found or fixed | `KNOWN_ISSUES.md` |
| a wish or a rule of the owner | `AGENTS.md` |

Write the date and the commit at the top of the file you changed. If the code and a document disagree, the code is what runs: correct the document, or, if the code is wrong, write it into `KNOWN_ISSUES.md`.

## 13. Take extra care here

| File or part | Why |
|---|---|
| `lib/state/fit_state.dart` (`toJson`, `loadFromStore`, `applyBackup`, `resetAllData`) | a missed field loses data |
| `lib/state/stats_state.dart` | records, streaks and muscle numbers are used everywhere |
| `lib/state/guide_state.dart`, `lib/models/guide.dart` | the clock must be right with the screen off, after sleep and after a restart |
| `lib/services/course.dart`, `lib/state/course_state.dart` | small number changes add up over months; run the long simulations in `test/course_test.dart` |
| `lib/services/xiaomi_*.dart`, `XiaomiSignInActivity.kt`, `BandSync.kt` | not official, hard to test, caused a crash before |
| `packages/sync/` | a wrong merge can delete workouts on every device |
| `lib/widgets/ui_kit.dart`, `look_kit.dart`, `glass.dart` | every page uses them |
| `lib/figure/figure_engine.dart` | affects 587 drawings |
| `android/app/build.gradle.kts`, `AndroidManifest.xml`, `GymManeApplication.kt` | a small slip and the app does not start |
| `.github/workflows/apk.yml` | the only way to get an APK |

## 14. Dependencies

Listed in `pubspec.yaml` and `android/app/build.gradle.kts`. A new package needs a reason that a few lines of own code can't cover, a licence that fits GPL-3.0, no network use and no tracking. Raise versions on their own, in a separate commit, and check that the app still opens on a real Android system.
