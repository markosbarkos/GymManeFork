# Current state

> Snapshot by Claude (QA audit). Update it when a version, branch or build changes.

| | |
|---|---|
| **Date** | 2026-12-31 |
| **Branch** | `next-update` |
| **Commit** | the newest on `next-update`, the same as `main` |
| **Version** | 1.1.3, build number 31 (`1.1.3+31`) |
| **Builds** | [1.1.3, with the APK](https://github.com/markosbarkos/GymManeFork/actions/runs/53013254141), built from `bf51f00` |
| **Checks** | 2,742 Flutter tests passed, six skipped for missing private files, zero failed. The 27 tests of `packages/sync` passed. Zero analyzer errors or warnings, eight old hints. [QA_REPORT.md](QA_REPORT.md) section 12 |
| **Android** | All eight walks on the Android 16 test phone passed, also the update over 1.1.2. The real Galaxy S26+ remains untested |

## 1. In one paragraph

The December update added an adaptive course, a new introduction and look, workouts by sets, simpler food, recovery guidance, 606 exercises with line drawings and quiet achievements. The earlier audit covered 49 fixes for 1.1.1. Version 1.1.2 holds the changes by Codex (QA-050 to QA-059) and about 250 more fixes (QA-060 to QA-230, [QA_FAULTS.md](QA_FAULTS.md)). It has no new functions. Version 1.1.3 is a long test and repair of the coach and the course (QA-231 to QA-467, [QA_COACH.md](QA_COACH.md)).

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
| Texts | 2,959, English |
| Code | 303 Dart files in `lib/`, about 139,600 lines without the generated texts, of which about 20,000 are lists of exercises and body shapes |
| Kotlin | 26 files, about 5,280 lines |
| Tests | 171 suites, the opt-in `test/audit_probe.dart` and a robot (`tool/robot/`) |
| Commits of this fork | about 205 after the original's 2.9.0 |

## 6. Around the code

- **Builds:** GitHub Actions, workflow "Build my APK" (`apk.yml`). It needs the secret `APK_KEY` for the signature.
- **The drawings** are made with the tool in `tool/figure/`. It was put into the repository with these documents and makes exactly the files that are in the app.
- **The owner's ideas board** is outside the repository. All its open points are in `NEXT_UPDATES.md` and `KNOWN_ISSUES.md`, section 6, so you do not need it. Board and `NEXT_UPDATES.md` use the same numbers since 2026-12-31.
- **Saved data:** version 1.1.3 opens data of every earlier version of the fork and backups of the original up to 2.9.0. Data and backups made since 1.1.0 hold new keys (`course`, `coach`, `feats`, …) which older versions ignore.

## 7. Known differences between documents and code

| Document | Says | Code |
|---|---|---|
| `README.md` | tap muscles, pick Easy, Medium or Hard, every set on a timer | the course comes first, by sets is the default |
| `CONTRIBUTING.md` | the original's way of working, an older folder list | `AGENTS.md` and `docs/DEVELOPMENT_GUIDE.md` count |
| `SELFHOST.md`, `WEAR.md`, `MCP.md` | the original's releases and links | not maintained here |
