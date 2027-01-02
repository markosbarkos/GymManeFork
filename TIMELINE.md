# Timeline

Who changed what, in which version of the app, newest first. Plain words only.

**Every agent adds an entry on top with every push:** date, app version, your name, the basic changes. That is all.
More detail: [`CHANGELOG.md`](CHANGELOG.md). Faults and how they were checked: [`docs/QA_REPORT.md`](docs/QA_REPORT.md).

---

## 2027-01-02 · version 1.2.1 in work, no APK yet · Claude (QA audit)

**Not released:** the number in the app is still 1.1.3+31.

- **1.2.1 is the next big update:** the look of the demo, all repairs, and the features the owner said yes to. 1.2.0 gets no APK of its own.
- **Every fault the test people found is in one list now,** with its repair: [`docs/QA_PEOPLE.md`](docs/QA_PEOPLE.md), 213 faults of six rounds and the four big repairs. It is the checklist for 1.2.1.
- **The demo in [`docs/demo/`](docs/demo/README.md) is the newest one** (the strict test of it is still running): both reports of the owner worked in, timer for one exercise with records, Endless, What got better, start at your level, time today, welcome back.
- **The owner's long review of the demo** is being worked in, part by part. First result: a tap with a hand that moves a little was lost, now it counts.

## 2027-01-01 · version 1.2.0 in work, no APK yet · Claude (QA audit)

**Not released:** the number in the app is still 1.1.3+31.

- **The demo is the whole app now:** every page, sheet and question of the app in the new look, 306 in all, also Settings, Progress, Custom workouts, the workout, Health, Food and the first introduction. Dark only. Each part had its own builder, judge, fixer and checker. Opened one by one and tapped at random without a script error, not tried on a real phone yet. Known: Photo with AI shows loose foods instead of finished plates. Parts and rules: `docs/demo/build`, `docs/demo/KIT.md`.
- **Ten ideas of the test people shown to the owner:** seven get built after their report about the demo, plus two ideas of their own, a timer for one exercise and an endless mode (plans 32 to 34).
- **New order of the owner:** how the app looks, moves and sounds comes first after 1.2.0, checked by agents part by part (plan 31). New plan 30: a much better course, later.
- **The look of the owner's demo is the new standard**, high priority: joined keys, icons, movement. The demo itself is in [`docs/demo/`](docs/demo/README.md), the rules in `docs/DESIGN_SYSTEM.md` section 1a. Nothing of it is built, it comes after the owner has tested 1.2.0.
- **New plans:** messages that flow into the bell and take its dot's colour, a History with Undo and Redo behind the bell, messages that never stand in the way of a tap, 38 new exercises with little or no equipment.
- **The demo is now the whole app**, after many rounds with the owner: a course with levels that never end, a profile with achievements and new poses, Go easy, Not today and I'm sick, picking exercises by holding, sleep and food days in a row, and a soft way into the profile. Plans 14, 25 and 26 (new sounds) are written down.
- **New in the demo:** the owner's own sounds (set done, break starts, break over, level up, achievement, pop-up, problem) and three ticks for 3, 2, 1, all matched in loudness. The list of sounds is complete (problem, achievement and pop-up: the owner's enhanced versions, set done without its last high note, level up: a new one). A new level has no pop-up any more: the dot of the bell opens into a ring with the number, closes with its sound and snaps back. Every message of the app can be played in the demo, pop-ups are only as wide as their text, and No internet has an icon that turns into Wi-Fi. The flight into the bell is one smooth pull without a jump in its speed; nine profile poses; an opened pop-up folds into the bell with its buttons; the test buttons are sorted.
- **On hold:** improving the course with AI (21), the owner doubts that it helps.
- **Stays:** "Ask an AI" for the free times in the introduction, the owner tried it and likes it.
- **Achievements in the demo:** the pop-up is glass, its edge and a reflection light up in time with its sound, a white drawing lights up, and it flies into the bell as its own icon, which melts into the dot. New ones for sleep: 7, 30, 100 and 365 good nights.
- **Every achievement has its own picture:** the owner made 25 of them, fitted to the pop-ups and the profile of the demo; skills use the app's own exercise pictures ([all of them](docs/demo/awards.webp)). A first set of drawings by Claude was refused and is gone.
- **Achievements polished in the demo:** lines of trees, rocks and floors end softly in all pictures, and the sign is caught by a rubber band behind the bell and becomes its dot while it is pulled back, each sign in its own way (checked frame by frame by four agents).
- **Sleep is quiet now in the demo:** no pop-up any more. A poor or an okay night turns the dot of the bell into a small moon (two thirds of the bell) for a moment, a good night is not shown there.
- **Bug of the demo fixed:** the dot of the bell took the colour of a new message before the message had reached it.
- **The plans have an order now** (quick and easy, most important, later), the same on the owner's board. Decided: one bad night sets the sleep streak to 0 quietly, with achievements for 1 week and 1 month; equipment with pictures; many more shakes. New idea 29: another workout right after.
- **New plans:** 27 (more exciting achievement pop-ups, in time with their sound) and 28 (Not today: you pick the day yourself, and the course adjusts with as little change as possible).
- **In the app's code:** the course uses many more different exercises (the gym about 306 instead of 116 over a long time), weights in one workout fit together, and no workout has three heavy hip lifts. All 2,880 tests pass. Now agents use the app like real people, and what they find gets fixed.

## 2026-12-31 · version 1.2.0 in work, no APK yet · Claude (QA audit)

The finished parts of 1.2.0, saved here before the version is complete. **Not released:** the number in the app is still 1.1.3+31, the new exercises of the course and the last checks are missing.

- **Breaks** fit the exercise: 20 seconds after easy push-ups instead of 85, in the course, in own workouts and in ready-made plans.
- **"Ready to train" is gone.** Only facts about the muscles stay. Sleep, heart rate and stress never change the course, and the whole workout can always be started.
- **Ready-made plans** are repaired: right moves for the place, real five by five, they get heavier.
- **Custom workouts** (before "My workouts") with two big tiles, several exercises at once by holding, quieter recovery pages, no Christmas features.

## 2026-12-31 · version 1.1.3+31, plans only · Claude (QA audit)

Only documents, the app is unchanged. The list of the next updates in [`docs/NEXT_UPDATES.md`](docs/NEXT_UPDATES.md) has a new order and new numbers, the same as on the owner's board. The old numbers are in a table at its end.

- **New rule from the owner:** the app is a guide next to the training. It shows, the person decides, nothing limits.
- **New plans:** a new course page, and "Overall", which describes the day in one word and replaces "Ready to train".
- **Also new:** a new look for all pages of Settings, and more and cooler poses for the profile picture.
- **Also new:** better pop-ups with a bell, and animations with real physics and own vibrations, both right after 1.2.0. All other plans are sorted from easy to hard.
- **Taken out:** what is done, and what does not fit the new rule. The three plans for a course with AI are one now.

## 2026-12-31 · version 1.1.3+31 · Claude (QA audit)

A long test of the coach and the course. Agents followed it like real people, for months and years of made-up time, others checked safety, battery, data and code. Three rounds of finding and fixing, then a check of the finished build. It runs on the Android 16 test phone without a crash, also as an update over 1.1.2. **Save a backup before you install it.**

- **Goes on:** new moves and more weight also after step 80. In the first part two moves take turns.
- **Weights:** they no longer sink by themselves, never go up after "Too hard", and rise only as far as the part of the course and the age allow.
- **Safer:** "Swap" offers only moves that suit the person. New moves start small. From the second part on there is a short warm-up.
- **Days:** Home, the reminder and the end of a workout name the same day. A walk or a move that is always left out no longer stops the course.
- **Less work for the phone:** Home shows a change three times as fast, a workout writes less, no notification every second while the app is open.
- **No more snow** at Christmas, the owner did not like it.

All findings and changes: [`docs/QA_COACH.md`](docs/QA_COACH.md). Results: section 12 of [`docs/QA_REPORT.md`](docs/QA_REPORT.md). The planned updates in [`docs/NEXT_UPDATES.md`](docs/NEXT_UPDATES.md) are not started, only the rules behind item 1 are done.

## 2026-12-31 · version 1.1.2+30 · Claude (QA audit)

A second, deeper bug hunt: 24 agents in three rounds, each with its own part of the app, then all checks again. About 250 faults and small flaws found and fixed. It runs on the Android 16 test phone without a crash, also as an update over 1.1.1. **Save a backup before you install it.**

- **Reported by the owner:** the profile picture stays in its place, "Copy request" is no longer half grey, the shakes open without the long wait.
- **Workouts and course:** a double tap no longer saves two workouts or skips something. A course workout counts exactly once, also after a restart. Nothing gets lost when you go on with a workout.
- **Food:** numbers from an AI answer are read right, one tap logs one thing, a meal removed by mistake comes back with Undo.
- **Your data:** photos are only deleted after everything is saved. Restoring a backup keeps all health days. "Delete everything" stays deleted. Switching a health value off keeps its history.
- **Everyday use:** the app never opens twice, whether you share something, scan the sticker or tap a notification. Back closes one thing at a time.
- **Less battery:** still pages and paused workouts no longer keep the screen at its fastest.

Every fault with its steps: [`docs/QA_FAULTS.md`](docs/QA_FAULTS.md). Results and what still needs a real phone: section 11 of [`docs/QA_REPORT.md`](docs/QA_REPORT.md). Next: a long test of the coach and the course.

## 2026-12-31 · version 1.1.1+29 · Claude (QA audit)

Only documents. New on the list for the next update: the shake builder and the shake recipes lag when they open (item 22 in [`docs/NEXT_UPDATES.md`](docs/NEXT_UPDATES.md)).

## 2026-12-30 · version 1.1.1+29 · Codex (Android results)

Both APKs built. The Android 16 test app passed all 71 page checks without a reported crash. The Lint findings are unchanged. Only the test notes changed in this commit.

## 2026-12-30 · version 1.1.1+29 · Codex (unreleased)

- A failed restore keeps the old photos and alarm. Folder sync can try again if a file cannot be saved.
- The phone accepts workouts from the watch and avoids starting the same transfer twice. Health Connect can retry a refused workout.
- Fixed meal prep amounts after undo, past training days on the week row and green text on light cards.
- Gave the Home body map more space with large text and named its action for screen readers.
- Added regression tests, screen checks and audit notes for QA-050 through QA-059.

## 2026-12-30 · version 1.1.1 · Claude (QA audit)

Only documents, the app is unchanged. The owner's 21 wishes for the next updates are in [`docs/NEXT_UPDATES.md`](docs/NEXT_UPDATES.md), with pictures. Nothing of it is built yet, the owner says when to start.

## 2026-12-30 · version 1.1.1 · Claude (QA audit)

The whole app was checked: 49 faults found and fixed. It runs on an Android 16 test phone, also as an update over 1.1.0. Every number like QA-021 is explained in the quality report.

**Fixed, nothing gets lost any more**
- Picking a wrong file under "Import backup" erased everything and said it worked. Now it is refused.
- A backup that can't be restored completely puts everything back as it was.
- A workout opened again from the history was lost when Android closed the app, or when it ended without a ticked set.
- The answer to "How was it?" and the band numbers of an exercise were gone after a restart.
- The app now says when it can't save, for example because the phone is full.
- The little x at the last set of a past workout asks before everything is deleted.

**Fixed, wrong numbers**
- Meals by AI: 0.125 g was read as 125 g, kJ as calories, grams as milligrams.
- An exercise with its own unit (lb or kg) shows it everywhere now.
- Workouts taken over from other apps: dates, AM and PM, units and names in other alphabets.
- A light week made machines that help you harder instead of easier.
- The list and the page of a workout show the same number of records.

**Fixed, small things**
- Your streak knows the rest days of your course, and being sick doesn't break it.
- Saved blood pressure can be opened again.
- Smaller faults around meal plans, reminders, workouts after midnight and the rotation of routines.
- Photos from the gallery keep their own day. Joining two backups keeps every photo.
- "Rest day" now names the next day on which your muscles have really rested.
- Reminders keep coming when the app stays open in the background for weeks, and after a flight.

**Fixed, screens**
- 24 pop-up sheets were cut off on small phones, sideways or with large text. They scroll now.
- Every button has a name for people who use a screen reader.
- A very large or damaged file can't freeze or close the app any more.

**Faster, easier to read**
- Past workouts open at once, even after years. With 1,000 workouts it took seconds.
- The darkest grey is a little brighter.

**New**
- Mark a day off: Progress, three dots, Past workouts, tap the day.
- For agents: a robot that taps at random through the whole app (`tool/robot/`).

## 2026-12-30 · version 1.1.0 · Claude (earlier chats)

- Documents for other agents, and the tool that makes the drawings.
- Your course, the introduction in 7 steps, the new look, workouts by sets, more recovery and food.

## 2026-12-29 · version 1.0.7 · Claude (earlier chats)

- Every exercise drawing gone over again.

## 2026-12-25 · version 1.0.6 · Claude (earlier chats)

- Better hands, bodies and views in the drawings.

## 2026-12-23 · versions 1.0.3 to 1.0.5 · Claude (earlier chats)

- Every exercise drawn anew, 91 more exercises without equipment.
- New Recovery, Nutrition, Progress and Sleep pages. Workouts run by themselves.

## 2026-12-22 · versions 1.0.1 and 1.0.2 · Claude (earlier chats)

- Fixed: the app closed after the Xiaomi sign-in.
- Band numbers in every workout, sync every hour, Ready to train, vitamins and minerals.

## 2026-12-21 · version 1.0.0 · Claude (earlier chats)

- First own version: sign in with Xiaomi, meals that fit, shake builder.

## Before · GymMane 2.9.0 · InlitX and helpers

- The original app: [InlitX/GymMane](https://github.com/InlitX/GymMane).
