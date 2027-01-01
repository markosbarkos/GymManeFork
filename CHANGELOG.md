# Changelog

Changes of this fork, newest first. The original project's own changes up to 2.9.0 are in [its releases](https://github.com/InlitX/GymMane/releases).

Keep it going: add a line under **Unreleased** with every change a person can notice, and move the lines under a version when one is built. Commit ids are on branch `next-update`. A short version with names is in [TIMELINE.md](TIMELINE.md).

## Unreleased

Nothing of this is in an app yet. What is finished for 1.2.0 is in [TIMELINE.md](TIMELINE.md).

**Coming after 1.2.0, the new standard look:** joined keys, one set of icons, messages that flow into the bell, a History with Undo and Redo. See the demo in [`docs/demo/`](docs/demo/README.md), the rules in [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md) section 1a and the plan in [`docs/NEXT_UPDATES.md`](docs/NEXT_UPDATES.md) items 2, 3 and 24.

## 1.1.3 (build 31), 2026-12-31

[APK](https://github.com/markosbarkos/GymManeFork/actions/runs/53013254141), built from `bf51f00`. By **Claude (QA audit)**. A long test of the coach and the course: people who follow it for months, checks of safety, of the work the phone has to do, and of the saved data, then repairs, three rounds of it, and a last check of the finished build. Everything that was found and changed: [docs/QA_COACH.md](docs/QA_COACH.md). No new pages and no pop-ups.

### The course gets harder and does not repeat itself
- After step 80 new moves keep coming, and no part is clearly easier than the one before. Up to 1.1.2 steps 200 and 1,000 had the same moves.
- Weights go up when you do what is asked, and no longer sink to 2.5 kg by themselves. Old courses get their weight back step by step. (QA-231, QA-237, QA-362)
- The first part goes faster: 4, 3 or 2 good workouts a step instead of 6, 4 or 3.
- Rows with your own dumbbells, kettlebell or band replace the towel row. (QA-380)
- In the first part two moves take turns, so it is not the same list for months. (QA-382)

### Safer
- A new move starts small, and nothing else gets harder that day. (QA-238, QA-240)
- Never heavier after "Too hard", in a light week, after sickness or after a long break. (QA-231, QA-232, QA-366)
- How heavy a lift may get grows with the parts, and is lower under 18, from 40 on and with an unusual weight. (QA-436)
- "Swap" only offers moves that suit you, easy ones first. (QA-256, QA-385)
- From the second part on a short warm-up. It counts nowhere. (QA-268, QA-416)
- From 65 on a balance move in the workout, calmer weights, and leg moves say to hold on. (QA-266, QA-392, QA-439)
- A move that goes badly twice makes room for an easier one for a while. (QA-388)
- A new day in the week comes with shorter workouts at first. (QA-437)
- A lift that rested for more than four weeks starts with its last weight. (QA-447)
- Who owns one kettlebell or one pair of dumbbells gets more repetitions first, not a heavier weight for ever. (QA-448)

### The right day
- Home, the reminder and the end of a workout name the same day. The reminder is silent while a workout runs. (QA-295, QA-406)
- A walk every day, or a main move you always leave out, no longer stops the course. (QA-397, QA-401)
- A long break makes the course easier, however it came about. A wrong phone clock no longer spoils it. (QA-286, QA-290)
- The days a week on the course page are the days that really happen. (QA-296, QA-307)

### Clearer
- Step names say what really changes, and minutes, sets and breaks are the real ones everywhere. (QA-240, QA-247, QA-369, QA-419, QA-420)
- "Go easy", "Go normal" and "A little harder" say what they do. A choice that changes nothing is left out. (QA-326)
- In a plank the big button is Pause. "Continue" stays for reps. (QA-322)
- "Light week" stands on Home when it is one. (QA-418)
- Free times in steps of 5 minutes. (QA-329)

### Other
- No more snow at Christmas, as the owner asked: none falls, none lies on the cards, and a workout ends with the usual confetti. The rest of the season stays, its switch is in Settings. (QA-474)
- Progress shows 5 lb, not 5.070625999999999 lb. (QA-455)
- The streak no longer drops when a new part begins, or after "Start over" while sick. (QA-458, QA-468)
- Two phones that both trained go on with one whole course and count every workout. (QA-345)

### Less work for the phone
- On the Android 16 test phone Home shows a change after 16 ms instead of 52, and one workout writes 13 to 15 MB instead of 17 to 21. (QA-347, QA-350)
- With the app open the workout notification is no longer sent again every second. (QA-353)
- Of the workout page only what moves is drawn again. (QA-348, QA-349)

## 1.1.2 (build 30), 2026-12-31

[APK](https://github.com/markosbarkos/GymManeFork/actions/runs/52939407399), built from `5e45797`. By **Claude (QA audit)**. A second, deeper hunt for faults in three rounds. About 250 entries, each with its steps, cause, fix and test in [docs/QA_FAULTS.md](docs/QA_FAULTS.md). This build also holds the changes by Codex below.

### Reported by the owner
- The profile picture stays in its place when the page is pulled down. (QA-120)
- "Copy request" on "Meals with AI" is no longer half grey. (QA-121)
- The shake builder and the shake recipes no longer do all their work at once when they open. (QA-080)

### Fixed, workouts and course
- Two taps on "Finish session" save one workout. (QA-060)
- The course counts a workout once, also when the app is closed at "How was it?", when the workout is opened again, or when two phones share a folder. (QA-061, QA-062, QA-201)
- A course workout can no longer get lost after "Keep training", pause and a folder sync. (QA-200)
- A circuit no longer spoils records, goals and the next weight. (QA-069b, QA-161)
- Quick taps no longer count on the next page, log sets nobody did, or delete two things at once. (QA-069e, QA-078, QA-164, QA-207, QA-208)
- Workouts past midnight, forgotten workouts and workouts opened again keep their day, length and end. (QA-063, QA-066, QA-071, QA-160)
- After your own workout on a rest day Home no longer says "Rest day". (QA-069q)

### Fixed, food and recovery
- Meals by AI: 3.125 g, 2.400, 1/2 x 400 g and 1,200 are read right. (QA-089k, QA-096, QA-170, QA-179c)
- Two quick taps log a shake, a meal or a dish once. (QA-083, QA-098)
- A saved shake is not overwritten by another mix with the same name. (QA-173)
- Removing a meal of the day can be undone. (QA-179e)
- "Next" in a sauna session no longer counts the skipped minutes. (QA-089g)

### Fixed, data
- Photos and alarm sounds are only deleted after the change was saved. (QA-100)
- A restore during a band sync, on a new phone or with other data keeps all health days. (QA-103, QA-105, QA-113)
- "Delete everything" stays deleted, and leaves no copies behind. (QA-104, QA-107, QA-110)
- Switching a health value off keeps its history for the day it is switched on again. (QA-180)
- The automatic backup tries again when a copy failed. (QA-215)
- The alert at the end of a fast rings after a long time with the app closed. (QA-109g)
- Health Connect: fewer copies, nothing left out, and a restore sends what is missing there. (QA-106, QA-109k, QA-181, QA-213)

### Fixed, everyday use
- Sharing something to the app, the NFC sticker, a notification or a tile always finds the app that is already open. (QA-109d, QA-184, QA-210)
- Back closes one thing at a time and never leaves a black page. (QA-122, QA-143)
- "Set" in the window for weight or height no longer changes a number nobody touched. (QA-198)
- The heart rate sensor starts once per workout and stops with it. (QA-140)
- Less work while nothing moves: slower screen rate on still pages, fewer rebuilds, pictures given back. (QA-144, QA-149b, QA-149e, QA-177)

### 2026-12-30 · Codex · 1.1.1+29 source · `6c03e1e` and `ff94e36`

Verified at `059bf08` in [run 52840566225](https://github.com/markosbarkos/GymManeFork/actions/runs/52840566225). Debug and release builds passed. The Android 16 test app passed 71 page checks. Android Lint still reports 16 errors and 163 warnings, unchanged from T-17. See [QA_REPORT.md](docs/QA_REPORT.md) section 10.

- A failed backup write keeps the original data, pictures and alarm. Restored sounds survive an immediate reload. Folder sync retries when it cannot write a picture (QA-050, QA-057, QA-058).
- The phone can receive workouts from the watch again. Two simultaneous sync requests no longer start two outgoing transfers (QA-051, QA-052).
- Deleting a copied or enlarged meal prep portion puts back only the amount taken from the batch (QA-053).
- Light green training cards have darker text (QA-054).
- Health Connect can retry a rejected workout after a restart, while sharing is enabled (QA-055).
- The optional week row shows a completed past day even if a second routine was left (QA-056).
- The Home body map has room at large text sizes and announces whether it opens Recovery or a workout (QA-059).

The [quality report](docs/QA_REPORT.md) records the evidence and remaining device checks. They are part of 1.1.2.

## 1.1.1 (build 29), 2026-12-30

The whole app was checked. 49 faults fixed. `dcbed24` to `9213809`. [APK](https://github.com/markosbarkos/GymManeFork/actions/runs/52750966002).

By **Claude (QA audit)**. Each number leads to [docs/QA_REPORT.md](docs/QA_REPORT.md), with the places in the code and the tests.

### New
- Mark a day off in the past workouts: tap the day, "Mark as day off". Days off have a quiet circle in the calendar. (QA-021)

### Fixed, small screens and screen readers
- 24 sheets scroll now when they do not fit: small phones, sideways, large text. The recap shrinks to the room it has. (QA-034)
- Every button has a name for a screen reader, tiny links are easier to hit, the body map can be used by voice. (QA-036)

### Fixed, data
- A wrong file under "Import backup" is refused. It used to erase everything. (QA-001)
- Restoring a backup is all or nothing. (QA-005, QA-006)
- A workout that was opened again survives when Android closes the app, and comes back when nothing was ticked. (QA-002, QA-003)
- Answers and band numbers added to a finished workout are saved. (QA-004)
- "Delete everything" also resets the settings around training, photos and voice. (QA-011)
- Joining two backups keeps two photos of the same second. (QA-033)
- Damaged files of other apps say so instead of freezing the import. (QA-025)
- Opening a very large or slow file no longer closes or freezes the app. (QA-037)
- The app says when it can't save, for example because the phone is full. (QA-040)
- The little x at the last set of a past workout asks before the exercise or the workout is deleted. (QA-045)
- A new alarm sound that can't be copied leaves the old one. (QA-043)
- Food logged right before the app closes still reaches Health Connect. (QA-046)

### Fixed, numbers
- Meals by AI: decimals, kJ, grams and milligrams are read right. (QA-008)
- Workouts from other apps: dates, AM and PM, units, other alphabets, no doubles. (QA-007)
- An exercise with its own unit shows it everywhere. (QA-010)
- Records are counted the same everywhere. (QA-012)
- A light week makes assisted machines easier, not harder. (QA-013)
- The streak knows the rest days of the course and sick days. (QA-020)

### Fixed, course
- "Rest day" names a day on which the muscles have really rested, and the reminder waits for it. When they have rested by this evening, it says "Later today". (QA-038)
- Reminders are planned again whenever the app is opened and when the time zone changes. (QA-039)

### Faster
- Past workouts, Progress and Settings open quickly with years of data too. Past workouts took 3.5 seconds with 1,000 workouts. (QA-041)
- Less left behind in memory after sheets, charts and long names. (QA-042, QA-044)

### Look
- The darkest grey is a little brighter, so small labels can be read. Three values in `app_colors.dart`. (QA-047)

### Fixed, small
- Photos from the gallery keep the day they were taken. (QA-027)
- Editing a sauna or cold session keeps its exact time, a timer under 10 seconds says that it wasn't saved. (QA-026)
- The recap always shows seven days a week and counts records without weights. (QA-031)
- Taking an exercise out of a plan no longer links its neighbours. (QA-029)
- "Last time" compares the right sets, and the food picked for shakes is remembered. (QA-028, QA-030)
- Plates of odd sizes are listed, the gym pass fits sideways. (QA-032)
- Saved blood pressure can be opened again. (QA-022)
- Pasted plans and shared meal plans with odd values no longer crash. (QA-009, QA-018)
- Rotation, workouts after midnight, taking out an exercise, times over an hour. (QA-014 to QA-017)
- Food goals of days ahead, meal prep, order of meal plans, snacks after midnight. (QA-018)
- Food for a later day reaches Health Connect, and "Keep training" leaves no double there. (QA-019)
- Photo reminder, date of a goal. (QA-023, QA-024)
- Two quick taps on "Save" and the bin no longer leave an empty sheet. (QA-049)

### For developers
- The GitHub job "Build my APK" can also make a debug build and run Android Lint. The phone check prints how long a start takes.
- The log names only kinds of errors, never content. (QA-048)
- `tool/robot/`: random taps through the whole app with made-up data and the real fonts, and random actions with saving and opening in between. (QA-035)
- `docs/TESTING.md` and `docs/UPSTREAM_SYNC.md` are new.
- Phone checks run on Android 16 only and keep pictures. Long answers of the app are no longer cut.
- Documentation for the next developer: `AGENTS.md`, `docs/`, this file.
- The tool that makes the exercise drawings is now in the repository: `tool/figure/`.

## 1.1.0 (build 28), 2026-12-30

The big update. `92ce2f8` to `45a7356`.

### New
- **Your course:** a training plan made right after the introduction, without an end. It starts with the easiest moves, changes in small steps, learns from every workout, leaves tired muscles out and fits your free times. (`c4e5db6`)
- **Introduction in 7 steps:** you, free times (with Ask AI), places, items, level, sets or time, band. (`06b7ab3`)
- **The new look:** Home with one card for today, bottom bar with Home, Exercises, Health and Food, one colour for each place, your profile, a one-page Settings with everything else under All settings. (`06be423`)
- **Workouts by sets** as the default, by time as an option. New exercise page with a play button, a muscle map and three short steps for all 606 exercises. (`e7dd0ce`)
- **Food:** new look, a photo of a meal to numbers through any AI, 10 more shake recipes, one or two sentences on why a food is good for you. (`d0ff3b5`)
- **Recovery** counts sleep, blood oxygen, stress, food, age and BMI. Band numbers for each workout and exercise. Stress in Ready to train. What lowers your stress. (`5017adc`)
- **"A little"** on the muscle map for 165 exercises, only where a muscle study measured it. Helper muscles added to 11 exercises. (`20a7b18`)
- **Achievements,** quiet: first times, lifting your own weight, and long lines for workouts, weeks, sleep, steps and protein. (`016775d`)

### Changed
- Back opens the page before, right where you left it. (`dafd82f`)
- Fasting: pick the hours. Exact grams for dry foods. Stress in words. Small question marks that explain the body map. (`9327b5c`, `8e3bf46`, `d0587d1`)
- Sleep graph colours fade only between two stages that touch. (`92ce2f8`)

### Removed
- Tape measurements (saved ones stay in the data), medals and levels with their pop-ups, Ramadan mode and fasting plans, upload, photo, Copy and Archive buttons on the exercise and workout pages. (`163c634`, `6d5e963`, `3d0df6a`)

### Fixed
- Split words, spills and cut titles on small phones with large text. (`b15bf9a`)
- Texts such as "1 days", two kinds of apostrophes, a bench dip counted as a first dip. (`45a7356`)

## 1.0.7 (build 27), 2026-12-29

- Every exercise drawing gone over again: corrected poses and pace, fingers that open before they land and react to the load, clean gaps, clearer views. (`376883c`)
- Share cards count the same days as the picture next to them. Today's unfinished numbers stay out of averages. (`9cef1b8`)

## 1.0.6 (build 26), 2026-12-25

- Drawings: better hands and body, own grip and stance per exercise, joints within human limits, contacts that touch, 80 seen from a better side. (`fe25fab`, `b5e5088`, `b104f40`)

## 1.0.5 (build 25), 2026-12-23

- Every exercise drawn anew as a smooth moving figure. 91 more exercises without equipment, 606 in total. (`5ba4505`, `6d35cfe`)
- Workouts at home only pick what you can do there.

## 1.0.4 (build 24), 2026-12-23

- New Recovery, Nutrition and Progress pages, with the new recovery rule. (`4ec1410`, `f51f65a`)

## 1.0.3 (build 23), 2026-12-23

- Workouts run by themselves: Easy, Medium or Hard, one page with a ring, a large drawing and three buttons, also with the screen off. (`57f641a`)
- New Sleep page. (`1bfb007`)
- README that matches the app. (`efc7960`)

## 1.0.2 (build 23), 2026-12-22

- **Fixed:** the app closed after the Xiaomi sign-in and on every start after that. (`00b2c4c`)
- Every build could now be opened on real Android systems. (`70a3b80` to `7781a5d`)

## 1.0.1 (build 22), 2026-12-22

- Heart rate and calories from the band with every workout, workouts recorded on the band in the history, three months of daily numbers. (`6b8f532`)
- Tap any health graph for the time. Lines and picks on the sleep graph. (`bd19003`, `025657c`, `f6cddce`)
- Review of the app: many wrong numbers fixed, far fewer words, Settings with six pages. (`6a41576`)
- Xiaomi sign-in inside the app that closes itself, sync every hour in the background. (`a0608c6`)
- Xiaomi sync fixed: sealed like Mi Fitness, region found, each step visible. (`930ceb3`, `bed653b`, `3e072b7`)
- Ready to train score. (`61bd235`)
- Vitamins and minerals for every food, needs from Health Canada. (`c5c5537`)
- Foods by count and spoons, rewritten meal steps, corrected food values. (`17cea02`, `6f10c62`)
- **Removed:** every home screen widget. (`c4147e8`)

## 1.0.0 (build 21), 2026-12-21

- Sign in with Xiaomi for stress, HRV, breathing rate and resting heart rate. Nothing is typed in by hand any more. (`69b006d`, `6d79dc9`, `f8d0ead`)
- Meals that fit, Shake builder, What can I make?

## Before 1.0.0, 2026-12-16

- Fixes in the original app: lost ratings and routes, reopened workouts, superset rest, units per exercise. (`aa78af7`)
- Recipes with steps, sleep stages, simpler Home, steps and health from the band, preset meals, sleep goal, better food search. (`51a8df0`, `cc36424`, `0682a4f`)
- Stress on Xiaomi's scale, a year of health history, charts for steps, times in the phone's format. (`9e4e57e`, `2f2fbd8`, `8ccca6c`)
- **Removed:** all languages except English, Tools, Journal, Routes, protein powders and supplements. (`cc36424`, `8c48f85`, `97e6ab8`)
