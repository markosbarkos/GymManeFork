# Known issues and open work

> Updated by Claude (QA audit), 2026-12-31, version 1.1.3+31.

What is broken, unproven, unfinished or outdated, and what to do about it. Remove an entry when it is fixed and add the fix to `CHANGELOG.md`.

**Proven** means that it was seen in a test or follows directly from the code. **Not proven** means that nobody has checked it yet.

## 1. Faults in the app

No known fault of weight. The three from the owner's phone (profile picture, grey "Copy request", lag of the shakes) are fixed in 1.1.2, which still has to be seen on that phone. All faults found so far: [QA_REPORT.md](QA_REPORT.md) and [QA_FAULTS.md](QA_FAULTS.md).

Small ones that were found and left on purpose, because a fix would be risky:

- **Continue, hours later:** pressing Continue on a workout of today hours later and adding a set moves the whole workout to the later time. Its heart rate and calories are read again for that time.
- **One pot, two phones:** when both phones eat from the same cooked pot, "left" is the number of the phone that changed it last and can be too high. The food itself is right.
- **After a flight:** the id of a workout in Health Connect depends on the time zone. Correcting an older workout in another zone makes a second copy there, deleting it leaves one behind.
- **Breathing closed in the middle** saves nothing, only "Finish" does.
- **Lamb in the food list** has 3.2 g of fat, but its own kinds of fat add up to 4.2 g. The right number has to come from the Canadian Nutrient File.
- **A forgotten own workout** stands on Home before the course until it is finished or thrown away. Closing it by itself would need its start day, which is not saved.
- **The course:** what was left on purpose stands in section 8 of [QA_COACH.md](QA_COACH.md).
- Rare cases that were only suspected are listed in section 11 of the quality report.

Still true: body temperature, floors and elevation are in the code but cannot be switched on, because the list only offers what a Mi Band can fill (`HealthMetric.offered`).

## 2. Not proven yet

| What | Detail | What to do |
|---|---|---|
| **1.1.3 on the owner's phone** | It runs on the Android 16 test phone without a crash, also as an update over 1.1.2. The list of things to try is at the end of [QA_FAULTS.md](QA_FAULTS.md) and in section 9 of [QA_COACH.md](QA_COACH.md). That is an emulator: no real band, no real Mi Fitness, no real camera | Listen to the owner first. If something is odd, run `apk.yml` with `phones=true` |
| **A really full phone** | Saving and restoring were read and tested with stand-ins | Watch for "Couldn't save" |
| **TalkBack** | Every button has a name, checked by a test. Nobody has listened to it on a phone | Try it when someone needs it |
| **The numbers of the course** | `hardness.dart`, the step factors and the days per week are careful choices, not measured values. They were compared with published advice, and hundreds of made-up years stay inside the limits ([QA_COACH.md](QA_COACH.md)). Nobody has trained with them yet | Listen to how the course feels after some weeks. `course.log` in the saved data shows every decision |
| **Reps when going by time** | They come from the tempo, nobody counts them. That is why by sets is the default | Nothing. Known and accepted |
| **Web, iPhone, watch, own server** | Not built or opened since the fork began. The shared code changed a lot | Do not promise them. Build them before anyone uses them |
| **Other phones and bands** | Made for one Mi Band 11 and one Android phone. Other bands of the family should work the same way | Check with the person who reports |

## 3. Limits that cannot simply be fixed

- **The Xiaomi connection is not official.** Xiaomi can change it any day. The app must then say that signing in did not work and go on with Health Connect. `test/xiaomi_test.dart` holds fixed examples to compare with.
- **Mi Fitness decides when data arrives.** GymMane can wake it, but the band must have synced with it first.
- **"A little" on the muscle map** exists for 165 of 606 exercises. For the others no fitting study was found. Do not fill the gap with guesses.
- **Vitamins** are unknown for some foods. The sum then shows a plus.

## 4. Outdated or untidy in the repository

| What | Where | What to do |
|---|---|---|
| README text and pictures show the app before 1.1.0 (the pictures are from 1.0.5) | `README.md`, `docs/screenshots/` | New pictures of 1.1.0 and a new description when the owner wants it |
| Contribution guide of the original project | `CONTRIBUTING.md` (old folder list, rules for claiming issues) | Follow `AGENTS.md` and `docs/DEVELOPMENT_GUIDE.md`. Rewrite it if the fork ever takes contributions |
| GitHub warns about old building steps (`checkout@v4`, `setup-java@v4` and others use Node 20) | `.github/workflows/apk.yml` | Raise the numbers when a build fails because of it, and make a test build |
| No releases | GitHub | APKs are only build artifacts and disappear after 90 days |
| Guides for the watch, server and AI access describe the original | `WEAR.md`, `SELFHOST.md`, `MCP.md` | Leave them |
| Unused code | `lib/widgets/tool_art.dart`; `kHeatKinds` and `kColdKinds` in `lib/models/recovery.dart`; `reportHasNutrition` in `lib/services/report_content.dart`; `askLink` and `openNoteLink` in `lib/widgets/dialogs.dart` | Delete with the next change in that area |
| 8 style hints of the analyzer | `figure_engine.dart` (4), `course_state.dart` (2), `nutrition_state.dart` (1), `profile_facts.dart` (1) | Harmless. Must not become more |
| Two generations of design | listed in section 17 of `docs/DESIGN_SYSTEM.md` | Page by page, when one is rebuilt anyway |

## 5. Tests that fail only in some places

In a sandbox without Android, plugins or real files these fail or are skipped, on GitHub they pass: `wear_test` (heart rate, compressed data), parts of `body_hit`, `garmin_import`, `gym_pass`, `kitchen` when compiled for the web instead of the Dart VM. Check with a build on GitHub before you believe a failure there.

## 6. Open wishes of the owner

None of this is in the app. The order is the owner's to give.

**The plan for the next updates is in [NEXT_UPDATES.md](NEXT_UPDATES.md)** (items 1 to 21, without the faults that are fixed). Below are the older wishes.

### 6.1 Weekly recap, month next to month, automatic journal (on hold)

The owner likes the design, but wants to **think the recap through together before anything is built**. Order: recap, then months, then journal, because the journal is made from the recaps.

- A card on Home once a week: workouts, sleep, steps, protein, "See my week".
- **Your week:** days with a workout; the best workout, sortable by overall, sleep, heart, oxygen, stamina; sleep, steps and protein against the week before; deep and REM sleep in their healthy range; vitamins; one thing for next week.
- **Why it was your best:** sleep the night before against the usual, heart rate, blood oxygen, stamina, a pattern if there is one.
- **Month next to month:** sleep, steps and stress against the last month.
- **Journal:** saves each recap by itself and shows patterns over months and years.

The picture `docs/plans/weekly-recap.webp` shows the approved structure. Its numbers are made up and its look is from before 1.1.0: use today's design system, and no medals, because they were removed.

### 6.2 Vitamin pills (on hold)

Pills next to the vitamins from food. No details were agreed. Powders and other supplements stay out.

### 6.3 More exercises without equipment (later)

91 were added in 1.0.5. The owner said that this is enough for now and that it can grow later. Each needs a drawing.

### 6.4 The workout editor in the new look (on hold)

Custom workouts, its two ways to a new workout and the AI page have it. The editor, the week with its rotation and the import sheet still use older parts. The feature itself stays.

### 6.5 Pairing the band with GymMane itself (only an idea)

It would replace Mi Fitness, including its band updates. Research in December 2026: Gadgetbridge could not read the Band 11's sleep yet and has no HRV for Xiaomi bands. Needs the owner's clear yes.

### 6.6 Guided cooking (only a maybe)

Do not design, plan or build it until the owner asks.

### 6.7 Open questions

- **Health Connect after a restore or "Delete everything":** workouts that the app no longer has stay in Health Connect. Deleting a single workout removes it there. Should a restore or "Delete everything" do the same? Until the owner says so, nothing is deleted there.
- Should "Delete workout history" also delete there?

- Should a workout that someone picks by themselves move the course forward? The owner called it "very debatable". Built for now: the summary offers "Count for your course" when at least 60% of today's moves were done. Nothing counts without that tap.

## 7. The original project has moved on

Its fixes up to version 2.10.0 were gone through on 2026-12-30: [UPSTREAM_SYNC.md](UPSTREAM_SYNC.md) lists what was taken over, what was left out and why, and how to do it again.

New functions there that might be wishes of the owner, ask first: fill in past days on Home, an own ingredient while building a dish, a note after a recovery session.

## 8. Known and left as it is

- An older meal entry without the optional batch debit cannot tell us how much food was left at the time of logging. New edits and copies keep that amount when needed.
- A failed workout export can be retried only once the phone records the failure. A process kill during the original call is still a gap. Test deletion during a native write, revoked permission and user opt-out on Android.
- Storage failures are simulated. A crash between staging a file and cleanup may leave an unused file. A success response from preferences is weaker than a transaction spanning data and media. Also verify real provider failures, very large archives and edits during a slow save.
- The watch sender and receiver were checked with synthetic messages. Simultaneous traffic, interrupted Bluetooth and a phone/watch software mismatch still need a paired test.
- The saved data and backup files are not encrypted. Only Android keeps other apps away from them. A backup in a shared folder can be read by anyone who can open that folder.
- QA-054 covers text against solid place and phase cards. Transparency, photos, spoken focus order and the app-wide system text cap at 1.15 still need accessibility review.
- The screen reader robot flagged four small visible bounds in the exercise picker (T-28). The search field, a filter, a row and its preview may be partly outside the visible area. Check actual tap areas and focus on the Galaxy S26+ before changing the layout.
- Android Lint failed on `059bf08` with the same 16 errors and 163 warnings as the earlier audit. The workflow still shows a successful job. See T-34 in [QA_REPORT.md](QA_REPORT.md) for API guards, watch-specific concerns and remaining checks.

## 9. Recommended next steps

1. When the owner says so: update 1 of [NEXT_UPDATES.md](NEXT_UPDATES.md).
2. When the owner is ready: talk about the weekly recap.
3. In some weeks: look at `course.log` with the owner and check whether the course feels right. 1.1.3 changed its pace and its weights.
