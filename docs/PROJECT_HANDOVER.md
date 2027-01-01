# Project handover

> Start here. Written on 2026-12-30 for an agent that knows nothing about this project.
> It describes branch `next-update`.
> Claude (QA audit), 2026-12-31. Version 1.1.3+31. Check [CURRENT_STATE.md](CURRENT_STATE.md) and [QA_REPORT.md](QA_REPORT.md) section 12 for the newest results.

## 1. The project in two minutes

**GymManeFork** is an Android gym app. It is a fork of the open source app [GymMane by InlitX](https://github.com/InlitX/GymMane) (GPL-3.0), taken at version 2.9.0 on 16 December 2026 and changed a lot since: 98 commits, 1,683 files. One person owns and uses it. This person is called "the owner" in all documents. The code is written by AI agents.

**What it does for the person:**

- asks a few things once (body, free times, places, equipment, level) and makes a **training course** that starts with the easiest moves and adapts after every workout;
- **leads through a workout** on one calm page: a moving line drawing, a ring with the reps or seconds, three big buttons;
- reads **sleep, heart rate, HRV, stress, oxygen, steps and workouts from a Mi Band** by itself, through the person's Xiaomi account and Health Connect;
- says **which muscles are still resting** and whether today is a day to train hard, easy or not;
- tracks **food** with photos, vitamins, recipes and ideas that fit the day;
- works **without internet**, except for Xiaomi. No account of its own, no ads, no tracking.

**How it is made:** Flutter 3.41.9 and Kotlin. One global state object `fit`, everything saved as one JSON text on the phone, a string as the current page, plain Dart files for the logic.

**Where it stands:** version 1.1.0 with the owner's big plan was handed over on 2026-12-30, 1.1.1 on the same day after a check of the whole app that fixed 49 faults, 1.1.2 on 2026-12-31 after a second hunt (about 250 entries, nothing new in it). See [CURRENT_STATE.md](CURRENT_STATE.md).

## 2. What to read, in this order

| | Document | Why | When |
|---|---|---|---|
| 0 | [`TIMELINE.md`](../TIMELINE.md) | who changed what last, in which version. Add your own entry with every push | must |
| 1 | [`AGENTS.md`](../AGENTS.md) | the rules, the owner's wishes, what is forbidden | must |
| 2 | this file | the picture | must |
| 3 | [CURRENT_STATE.md](CURRENT_STATE.md) | what is true today | must |
| 4 | [KNOWN_ISSUES.md](KNOWN_ISSUES.md) | faults, open wishes, next steps | must |
| 4 | [NEXT_UPDATES.md](NEXT_UPDATES.md) | what the owner wants next, nothing of it built | must |
| 4 | [QA_REPORT.md](QA_REPORT.md), [QA_FAULTS.md](QA_FAULTS.md), [QA_COACH.md](QA_COACH.md) | every fault that was found, how it was fixed and checked | before you look for a fault |
| 5 | [FEATURE_REFERENCE.md](FEATURE_REFERENCE.md) | what each part does and where it is | the parts you touch, once all of it |
| 6 | [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) | exact look, components, design rules | **before any visual change** |
| 6 | [demo/](demo/README.md) | the owner's approved demo, **the standard for look, icons and movement**. Open `demo/index.html` in a browser | **before any visual change** |
| 7 | [ARCHITECTURE.md](ARCHITECTURE.md) | how it works inside | **before changes to state, saving, navigation, sync, native code** |
| 8 | [CODEBASE_MAP.md](CODEBASE_MAP.md) | where everything is, what depends on what | when you look for something |
| 9 | [DEVELOPMENT_GUIDE.md](DEVELOPMENT_GUIDE.md) | how to change, test, build, use upstream | **before any functional change** |
| 10 | [DEVELOPMENT_HISTORY.md](DEVELOPMENT_HISTORY.md) | why things are as they are, what failed | **before you propose something new** |
| 11 | [`CHANGELOG.md`](../CHANGELOG.md) | what changed in which version | to look something up |

Also useful: [`tool/figure/README.md`](../tool/figure/README.md) (how the exercise drawings are made, **before you change a drawing**), [`CREDITS.md`](../CREDITS.md) (sources of food values, studies, pictures), [muscle-studies.md](muscle-studies.md) (studies behind "A little"), [`ADDITIONAL_TERMS.md`](../ADDITIONAL_TERMS.md) (what must stay visible). `README.md`, `CONTRIBUTING.md`, `WEAR.md`, `SELFHOST.md` and `MCP.md` are partly outdated or describe the original project.

## 3. How the owner wants to work

The full list is in `AGENTS.md`. The heart of it:

- Work through the whole task by yourself, without asking for routine approval.
- Answer in very few, simple words. Say plainly what is not tested.
- Match the existing style exactly. Take nothing away. As little text and typing in the app as possible.
- Show a picture before a new look goes in.
- Build an APK only when asked, then wait for it and check that it did not fail.
- Real health values from the band, or none.

## 4. What has been done, in one page

| When (December 2026) | Version | What |
|---|---|---|
| 16 | before 1.0 | fork; fixes in the original; recipes, sleep stages, steps from the band; tools, journal, routes, powders and 21 languages taken out |
| 21 | 1.0.0 | Xiaomi sign-in, meals that fit, shake builder, what can I make, vitamins |
| 22 | 1.0.1, 1.0.2 | Ready to train, sync in the background, sleep page, heart rate with every workout; widgets removed for good; a crash after the sign-in and its fix |
| 23 | 1.0.3 to 1.0.5 | workouts that run by themselves; new recovery, food and progress pages; every exercise drawn again, 91 new ones |
| 24 to 29 | 1.0.6, 1.0.7 | drawings checked and corrected twice, one by one |
| 27 to 30 | 1.1.0 | the owner's big plan: course, introduction, new look, sets as the default, simpler food, better recovery, "A little", quiet achievements |
| 30 | 1.1.1 | a check of the whole app by a new agent, Claude (QA audit): 49 faults fixed, nothing new except marking a day off |
| 31 | 1.1.2 | a second, deeper hunt by 24 agents in three rounds, nothing new |
| 30 | unreleased | Codex, QA-050 through QA-059. Safer restore, watch transfers, health retries, meal portions and Home fixes. Android verification remains open. |

With reasons: [DEVELOPMENT_HISTORY.md](DEVELOPMENT_HISTORY.md).

## 5. Decisions you must not undo

| Decision | Reason in short |
|---|---|
| The look of the workout page is the standard for everything | chosen by the owner after many tries |
| One colour per place, one card per page | same |
| By sets is the default, by time an option | the reps are real, not guessed |
| One question after a course workout, three answers | everything longer felt like too much |
| The course changes quietly and never says so | asked for |
| No estimated and no typed-in health values | an estimate was wrong and had to go |
| Xiaomi's own numbers per day | so the app agrees with Mi Fitness |
| The background sync writes only its own small file | two writers would destroy data |
| No network condition on the background job | it crashed the app in 1.0.1 |
| Drawings are lines from a hidden body, never 3D | asked for |
| "A little" only with a study | a guess would look like a fact |
| No widgets, no medals, no pop-ups, no supplements, English only | asked for |
| Old Home blocks stay available but off | nothing may get lost |

## 6. What is open

1. **The check of the whole app** is done. What was found and fixed, and what could not be checked: [QA_REPORT.md](QA_REPORT.md).
2. **The owner's own phone.** Prioritize the Galaxy S26+. GitHub emulators cannot verify the physical Mi Band or Samsung's background restrictions. Keep host and device observations separate.
3. **Wishes on hold**, not to be started without a word: weekly recap with months and journal, vitamin pills, more exercises without equipment, the workout editor in the new look.
4. **New fixes of the original project** after 2.10.0, if there are any: [UPSTREAM_SYNC.md](UPSTREAM_SYNC.md) says how.

## 7. Your first hour

1. Read documents 1 to 4 above.
2. Check out `next-update` and look at `git log -5`. If there are commits after the ones named in `CURRENT_STATE.md`, read them first.
3. Run `flutter pub get`, `flutter analyze --no-fatal-infos`, `flutter test`. If you have no Flutter, read section 1 of the guide.
4. Open the app or the pictures of the page you will work on. Compare them with `DESIGN_SYSTEM.md`.
5. Read the section of the feature reference and the files it names.
6. Then start. Tell the owner in one sentence what you are doing.

## 8. Words used in the project

| Word | Meaning |
|---|---|
| **the course** | the training plan that adapts (in old notes also "the coach") |
| **step, part** | one small change of the course; 20 steps are a part |
| **the guide** | the page and the clock that lead through a workout |
| **by sets, by time** | the person taps Continue after a set, or a timer runs |
| **place** | in the design: one of five areas with an own colour. In the training: home, outdoors, gym |
| **parked** | a workout that was paused and left |
| **the band** | the Mi Band 11 |
| **A little** | third level on the muscle map, only from studies |
| **drawing, figure** | the moving line picture of an exercise |
| **profile** | route `settings`; **Settings** is route `preferences` |

## 9. What could not be recovered

- Why the original project decided things before its version 2.9.0. Its history is on GitHub: 762 commits since 5 August 2026.
- The exact wording of every talk about the early designs. The results and the reasons that matter are written down.
- How 1.1.2 behaves on the owner's phone.

If you learn one of these, write it down here or in the history.

## 10. Keeping this true

Update this file when the project's goal, the owner's way of working, a big decision or the reading order changes. For everything else update the document it belongs to (`DEVELOPMENT_GUIDE.md`, section 12). The next agent will also start with nothing but these files.
