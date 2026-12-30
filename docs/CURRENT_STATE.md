# Current state

> Snapshot by Codex. Update it when a version, branch or build changes.

| | |
|---|---|
| **Date** | 2026-12-30 |
| **Branch** | `next-update` |
| **Commit** | `059bf08` built the audit candidate with application code from `ff94e36`. |
| **Version** | 1.1.1, build number 29 (`1.1.1+29`) |
| **Builds** | [Audit build](https://github.com/markosbarkos/GymManeFork/actions/runs/52840566225) produced debug and release APKs. The [previous 1.1.1 APK](https://github.com/markosbarkos/GymManeFork/actions/runs/52750966002) was built from `9213809`. No new release was published. |
| **Checks** | 2,119 Flutter tests passed, six skipped for missing private fixtures, zero failed. 48 package tests passed. Zero analyzer errors or warnings, eight existing hints. See [QA_REPORT.md](QA_REPORT.md) section 10 and [QA_SUITES.csv](QA_SUITES.csv). |
| **Android** | The Android 16 emulator passed all 71 page checks on `059bf08`. Lint still reports 16 errors and 163 warnings, unchanged from T-17. The earlier 1.1.1 upgrade result does not cover this build. The physical Galaxy S26+ remains untested. |

## 1. In one paragraph

The December update added an adaptive course, a new introduction and look, workouts by sets, simpler food, recovery guidance, 606 exercises with line drawings and quiet achievements. The earlier audit covered 49 fixes for 1.1.1. The unreleased changes cover restore and sync failures, watch and Health Connect transfers, meal prep, the weekly row, contrast and the Home map. See QA-050 through QA-059 in [QA_REPORT.md](QA_REPORT.md).

## 2. What works

Everything in [FEATURE_REFERENCE.md](FEATURE_REFERENCE.md) with the status "Works" or "Original". Short list: introduction, course, Home, exercises, guided workouts by sets and by time, entering by hand, own workouts and plans, health data from the band (Xiaomi sign-in and Health Connect), sleep, muscles and recovery, Ready to train, food with vitamins and recipes, progress, history, achievements, reports, recap, photos, gym pass, backup, import, reminders.

## 3. What is open

| | Where to read |
|---|---|
| Not proven yet | [KNOWN_ISSUES.md](KNOWN_ISSUES.md) 2 |
| Wishes on hold: weekly recap, vitamin pills, more exercises, rest of the new look | 6 |

The maintenance changes build on `0c63586`, including the other agent's [NEXT_UPDATES.md](NEXT_UPDATES.md). Those plans are still pending. Check both branch tips and the latest [timeline entry](../TIMELINE.md) before editing.

## 4. Branches

| Branch | Holds |
|---|---|
| `next-update` | the current work |
| `main` | GitHub's default branch, what people see on the repository page. Moved up to the same commit as `next-update` on 2026-12-30, because the owner wanted the plain link to show everything. Before that it held version 1.0.0 (`6bc555f`) |
| `next-pictures` | an old branch from 16 December (`2a01eea`), already contained in later work. Not needed |

## 5. The numbers

| | |
|---|---|
| Exercises | 606 built in: 589 with one of 587 drawings, 17 sports with an icon |
| Foods, dishes | 561 with photos, 59 |
| Texts | 2,947, English |
| Code | 301 Dart files in `lib/`, about 135,000 lines without the generated texts, of which about 20,000 are lists of exercises and body shapes |
| Kotlin | 25 files, about 5,160 lines |
| Tests | 157 suites, the opt-in `test/audit_probe.dart` and a robot (`tool/robot/`) |
| Commits of this fork | about 110 after the original's 2.9.0 |

## 6. Around the code

- **Builds:** GitHub Actions, workflow "Build my APK" (`apk.yml`). It needs the secret `APK_KEY` for the signature.
- **The drawings** are made with the tool in `tool/figure/`. It was put into the repository with these documents and makes exactly the files that are in the app.
- **The owner's ideas board** is outside the repository. All its open points are in `NEXT_UPDATES.md` and `KNOWN_ISSUES.md`, section 6, so you do not need it. On the board the finished updates still stand as open.
- **Saved data:** version 1.1.1 opens data of every earlier version of the fork and backups of the original up to 2.9.0. Data and backups made since 1.1.0 hold new keys (`course`, `coach`, `feats`, …) which older versions ignore.

## 7. Known differences between documents and code

| Document | Says | Code |
|---|---|---|
| `README.md` | tap muscles, pick Easy, Medium or Hard, every set on a timer | the course comes first, by sets is the default |
| `CONTRIBUTING.md` | the original's way of working, an older folder list | `AGENTS.md` and `docs/DEVELOPMENT_GUIDE.md` count |
| `SELFHOST.md`, `WEAR.md`, `MCP.md` | the original's releases and links | not maintained here |
