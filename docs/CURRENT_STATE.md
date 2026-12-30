# Current state

> A snapshot. If you change the version, a branch or a build, write a new one here.

| | |
|---|---|
| **Date** | 2026-12-30 |
| **Branch** | `next-update` |
| **Commit** | `45a7356` (the app), plus the documentation commits after it, which do not change the app |
| **Version** | 1.1.0, build number 28 (`1.1.0+28`) |
| **Last APK** | [run 52702436686](https://github.com/markosbarkos/GymManeFork/actions/runs/52702436686), artifact `GymMane-apk`, kept until the end of March 2027 |
| **That run** | everything green: analyzer without errors or warnings, 1,988 tests passed, 6 skipped |
| **Handed over** | yes, on 2026-12-30 |
| **Seen on a real Android system** | no. The owner skipped the phone checks for this version. Version 1.0.7 passed them on Android 16, 15 and 14 |

## 1. In one paragraph

GymMane is a working Android app. The big update that the owner planned on 27 December is finished: a course that adapts, a new introduction, a new look, workouts by sets, simpler food, better recovery, 606 exercises with line drawings, quiet achievements. Nothing is half built in the code. What is open are three small faults that were found while writing these documents, the proof on a real phone, and wishes that are on hold.

## 2. What works

Everything in [FEATURE_REFERENCE.md](FEATURE_REFERENCE.md) with the status "Works" or "Original". Short list: introduction, course, Home, exercises, guided workouts by sets and by time, entering by hand, own workouts and plans, health data from the band (Xiaomi sign-in and Health Connect), sleep, muscles and recovery, Ready to train, food with vitamins and recipes, progress, history, achievements, reports, recap, photos, gym pass, backup, import, reminders.

## 3. What is open

| | Where to read |
|---|---|
| Streak ignores the course's rest days | [KNOWN_ISSUES.md](KNOWN_ISSUES.md) 1.1 |
| No visible way to mark a day off | 1.2 |
| Blood pressure page has no way in | 1.3 |
| 1.1.0 unproven on a real phone | 2 |
| Wishes on hold: weekly recap, vitamin pills, more exercises, rest of the new look | 6 |
| Fixes of the original project 2.10.0 | 7 |

No other work was started and left unfinished. Everything that exists is pushed.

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
| Texts | 2,941, English |
| Code | 300 Dart files in `lib/`, about 135,000 lines without the generated texts, of which about 20,000 are lists of exercises and body shapes |
| Kotlin | 25 files, about 5,150 lines |
| Tests | 149 files, about 1,990 cases |
| Commits of this fork | 98 after the original's 2.9.0 |

## 6. Around the code

- **Builds:** GitHub Actions, workflow "Build my APK" (`apk.yml`). It needs the secret `APK_KEY` for the signature.
- **The drawings** are made with the tool in `tool/figure/`. It was put into the repository with these documents and makes exactly the files that are in the app.
- **The owner's ideas board** is outside the repository. All its open points are in `KNOWN_ISSUES.md`, section 6, so you do not need it. On the board the finished updates still stand as open.
- **Saved data:** version 1.1.0 opens data of every earlier version of the fork and backups of the original up to 2.9.0. Data and backups made with 1.1.0 hold new keys (`course`, `coach`, `feats`, …) which older versions ignore.

## 7. Known differences between documents and code

| Document | Says | Code |
|---|---|---|
| `README.md` | tap muscles, pick Easy, Medium or Hard, every set on a timer | the course comes first, by sets is the default |
| `CONTRIBUTING.md` | the original's way of working, an older folder list | `AGENTS.md` and `docs/DEVELOPMENT_GUIDE.md` count |
| Help in the app: day off, streak | long press a day on Home | only if the week card is switched on |
| `SELFHOST.md`, `WEAR.md`, `MCP.md` | the original's releases and links | not maintained here |
