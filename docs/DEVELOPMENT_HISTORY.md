# Development history

> Updated by Codex on 2026-12-30 for `next-update`, version 1.1.1+29. Changes since the APK are in `6c03e1e` and `ff94e36`.
> Built from the Git history, the reasons kept in commit messages, the owner's ideas board and the talks with the owner. Where something is not recorded, this file says so.

"The owner" is the person this fork belongs to. The earlier fork work was by Claude. Codex contributed the maintenance changes listed below.

## 1. Where the project comes from

- **Original:** [InlitX/GymMane](https://github.com/InlitX/GymMane), an ad-free, offline gym log for Android and iOS in Flutter, GPL-3.0 with one extra term: the text "Based on GymMane by InlitX" must stay visible (see `ADDITIONAL_TERMS.md`).
- **Fork point:** upstream version 2.9.0 (commit `782a996`, 2026-12-15). The clone that this work started from was shallow, so earlier upstream history is not in this repository. Look at upstream for it.
- **Own version numbers:** the fork started again at 1.0.0 on 2026-12-21.

**Direction.** The owner wanted the fork improved "while strictly keeping the same design and style", made for one person with a **Mi Band 11** and Android, in English, with real health data and as little typing and reading as possible. On 2026-12-27 the direction grew: the app should guide a complete beginner by itself (the course), and the whole app should become as calm and simple as the workout page.

## 2. Timeline

Times are Toronto time. The full list of commits is in `git log`; the short list per version is in `CHANGELOG.md`.

### 2026-12-16: first day, before version 1.0

- **Bug fixes in upstream code** (`aa78af7`): ratings, strain and routes that got lost when they were added after a workout; the original is put back when a reopened workout is discarded; hand-set rest in supersets; own units in progression.
- **Recipes with steps and minutes**, 49 preset meals and shakes, better food search (plurals, everyday names, typos).
- **Sleep stages**, sleep goal, health data taken from the band first and from the phone only until the band has synced.
- **Home page** made smaller, **Tools, Journal and Routes removed** at the owner's request. Saved journal entries stay in the data.
- **Every language except English removed** (22 before), which took the APK from 72 to 64 MB.
- **Protein powders, creatine and the supplement tracker removed.** The owner wants whole foods only.
- **Food photos checked**, wrong ones replaced, 10 new ones cut out from photos the owner sent.
- An **estimate of the resting heart rate** was added and removed the same day. See section 4.
- A sheet to **type in** what the band app can't share (stress, HRV, breathing) was added. It was removed five days later.
- A workflow that builds the APK on GitHub (`apk.yml`).

### 2026-12-21: version 1.0.0

- **Sign in with Xiaomi**, so that stress, HRV, breathing rate and resting heart rate arrive by themselves. All typing of vitals removed.
- **Meals that fit**, **Shake builder**, **What can I make?**
- **Vitamins and minerals**: 18 nutrients for every food from the Canadian Nutrient File, needs from Health Canada.
- Several rounds on the sign-in until it held: links signed twice, two pages after a double tap, sessions that ran out, keys saved too early.

### 2026-12-22: versions 1.0.1 and 1.0.2, a very full day

- **Ready to train** score. Home screen widgets for steps and sleep, **removed again the same day** together with all 11 upstream widgets.
- Wrong food values fixed (lamb, turkey breast, bacon, marinated artichokes, gnocchi). Eggs, fruit and bread by count, oils by spoons, never ounces. Meal steps rewritten with safe temperatures.
- **Xiaomi sync really fixed** (`3e072b7`): requests sealed and signed exactly like Mi Fitness, region found by asking each server, visible steps on screen. Then a sign-in window inside the app that closes itself and an hourly background sync.
- **Sleep page** built, rebuilt after the band app's look, and made calmer the same night (`f6cddce`, `1bfb007`).
- **Review of the whole app** (`6a41576`): wrong numbers, duplicated cards, about 185 texts shortened and 200 deleted, Settings cut to six pages.
- **1.0.1**: heart rate and calories from the band with every workout. **It crashed on a real phone** right after the sign-in, and again on every start. **1.0.2** fixed it (`00b2c4c`): the hourly job asked for a network condition, which needs a permission the manifest had removed. Since then a check on real Android systems exists (`test/on_android/`).

### 2026-12-23: versions 1.0.3 to 1.0.5

- **1.0.3, workouts that run by themselves** (`57f641a`): Easy, Medium or Hard, one timed page with the drawing, a ring and three buttons. The set ticking, rest strip, countdown and comparison sheets became needless and went.
- **1.0.4**: new Recovery, Nutrition and Progress pages from approved demos, with a **new recovery rule** that is based on research and never rushes.
- **1.0.5**: **every exercise drawn again** as a smooth moving line figure, and 91 more exercises without equipment (606 in total). The owner had asked for calisthenics and for better animations in the exact old art style.

### 2026-12-24 to 25: version 1.0.6

- Every drawing gone over again: hands, grips, stance, joint limits, contacts, one line thickness. 80 drawings seen from a better side.

### 2026-12-27 to 28: planning

- The owner wrote a large plan on the ideas board: a coach, a new introduction, a simpler app, simpler food, better recovery, and what has to go. Interactive demos were made to agree on the look. The order was set: animations first, then updates 10 to 1, the coach last.

### 2026-12-29: version 1.0.7 and the big update

- **1.0.7**: the 15 drawings the owner had flagged fixed, then all 587 checked again. 343 got a corrected movement or a clearer view.
- **Quick fixes** (update 10): back returns to the last page and scroll position; tape measurements, achievements, Ramadan mode and fasting plans removed; exact grams for dry foods; stress in words; question marks that explain.
- **Exercise pages** (8), **introduction** (7), **the new look** (6), **food** (5), **recovery and body numbers** (4), **the coach** (1).

### 2026-12-30: version 1.1.0

- Everything above in one version (`eebac34`), then the last two items of the board: **"A little"** on the muscle map from muscle studies (`20a7b18`) and **new, quiet achievements** (`016775d`). Texts cleaned up (`45a7356`).
- The APK of 1.1.0 was handed over at 02:29. The owner chose to skip the check on test phones, so 1.1.0 was first opened on a real Android system during the check that followed. It did not crash.

### 2026-12-30: version 1.1.1, the check of the whole app

- A new agent, **Claude (QA audit)**, read the whole app, tried it with a robot, on an Android 16 test phone and against the later fixes of the original project. 49 faults, all fixed: [QA_REPORT.md](QA_REPORT.md).
- The worst: a wrong file under "Import backup" erased everything; reopened workouts could be lost; later changes of a workout were not saved; past workouts got slower with every workout.
- The owner decided: only Android 16 is checked, every push gets a line in [TIMELINE.md](../TIMELINE.md), and `main` always equals `next-update`.

## 3. What differs from upstream

| Area | Upstream 2.9.0 | This fork |
|---|---|---|
| Internet | none | only Xiaomi, after the sign-in |
| Band data | Health Connect | Health Connect plus the Xiaomi account, hourly sync, every value with its source |
| Workouts | log sets by hand with a rest timer | run by themselves, by sets or by time |
| Plan | routines you make | an endless course made from the introduction, routines stay next to it |
| Drawings | 515 exercises with frames of pictures | 606 exercises with live line drawings from one posed body |
| Recovery | simple estimate | hours per muscle with reasons, readiness score |
| Food | log, plans, supplements | vitamins, whole foods by count, meals that fit, shakes, what can I make, why it is good for you; no powders or supplements |
| Achievements | medals, levels, pop-ups | quiet list with the app's own drawings |
| Look | many cards | one card per page, one colour per place |
| Languages | 22 | English |
| Removed | | home screen widgets, tools and calculators, journal, routes, tape measurements, stickers and video share, Ramadan mode, medals |

By size: 1,683 files changed since the fork point. Merging upstream is not a simple `git merge` any more (see `docs/DEVELOPMENT_GUIDE.md`).

## 4. Tried and dropped: do not repeat

| Idea | What happened | Rule that came out of it |
|---|---|---|
| Resting heart rate estimated from half-hour averages | The owner called it bad and had it removed the same day | No estimated health numbers. Show the real value or say it isn't there |
| Typing in stress, HRV and breathing | Built on Dec 16, removed on Dec 21: "nothing should be manual" | A health value is automatic or it isn't in the app |
| Home screen widgets | Built and removed on Dec 22 | Never again, not even as an idea |
| Gadgetbridge instead of Mi Fitness | Researched. It could not read the Band 11's sleep yet, no HRV from any Xiaomi band, and Mi Fitness would have to go | Not now. Look again only when its sleep bug is fixed |
| A helper app (Better Mi Fitness Sync) | Would give the Xiaomi login to another app and still lack stress and breathing | GymMane signs in itself |
| Signing in with the phone's browser | Needed a trip to the Mi Fitness dashboard and gave no feedback; Xiaomi refused it with error 70036 when nobody was waiting | Own window that closes itself, waiting starts before the page opens, every step is shown |
| Network condition on the hourly job | Crash on every start (1.0.1) | See `docs/ARCHITECTURE.md`, section 13 |
| Workouts only by time | Good for guiding, but the reps were a guess | By sets is the default since 1.1.0, time is an option. Holds stay timed, heavy lifts stay by sets |
| "I did fewer" on every exercise | Clutter | Only for weights; tapping the ring works for all |
| A 1 to 10 rating, mood, "something hurts", follow-up questions after a workout | Too vague and too much | One question, three answers, only after a course workout |
| Asking for a goal or a body part to focus on, health questions in the introduction | Left out by the owner | The course trains the whole body. One line about chest pain stays on the "I'm sick" page |
| Sleep stages with hard edges between colours | Fixed the mixing but lost the soft look, the owner disliked it | Colours fade, but only between the two stages a line joins |
| Sleep graph in a box with grid, numbers and check boxes | Too busy | The night runs edge to edge, one line at a time under it |
| Showing the 3D body, or shading it | "I don't like 3D models" | Outline only, in the exact style of the old art |
| Motion capture data for the drawings | Collected and looked at, not used in the final tool | Movements are described and solved within joint limits. Why exactly it was left is not recorded |
| Shorter pictures, trimmed photos | Not wanted | Never touch the pictures |
| Snow at Christmas (falling, on the cards, after a workout) | "Annoying" | Off since 1.1.3. The code is still there, `snowOn` stays false |
| Grocery list | "Not helpful" | Replaced by What can I make? |
| Fasting plans like 16:8 and Ramadan mode | Confusing | Pick the number of hours |
| Medals with animation and pop-up | Strongly disliked | Achievements are a quiet list. No pop-ups |
| Long Settings, essays, a beta page, collages | Overwhelming | Six short pages, the rest behind "More options" |
| Opening the app on test phones after every change | Takes too long | Only when a fault is reported or the owner asks |

## 5. Decisions and their reasons

- **`fit` stays one object.** It is what the original uses, and one change has effects everywhere. Splitting it would be a rewrite without a gain for the owner.
- **Xiaomi's own numbers per day** are shown, not sums made in the app, so GymMane shows the same as Mi Fitness.
- **The background job never writes app data.** Two writers would overwrite each other. It leaves its result in a file.
- **The lowest part decides readiness** instead of an average, because one bad signal is a reason to be careful.
- **Recovery adds hours for each reason** and never takes any away, because the owner wants recovery "never rushed".
- **The course uses rules, not a trained model:** it must work offline, every change must be traceable, and there is no data to train on. The owner's wish for a system that learns is met by many small numbers with 9 decimals that move after every workout.
- **Course steps are one change each**, so the person always knows the exercises, and a new move comes only every fourth step.
- **"A little" only with a study.** A guess would look like a fact. 165 of 606 exercises have it. For the rest no study was found.
- **Missing values stay missing** in vitamins too. A sum with unknown parts shows a plus.
- **Drawings are drawn live** instead of as frames: one thickness at every size, any refresh rate, 8 MB for 587 movements.
- **Single fixes of the original instead of a merge** (1.1.1): both sides rebuilt the same pages. A merge would have brought back what the owner removed.
- **A rest day waits for the muscles** (1.1.1): the planned day moves on until most main moves are fresh. A fixed plan said "Rest day" and "today" at once.
- **Everything stays in one saved text** (1.1.1): measured with five years of data, saving takes 17 ms. A database would be a rewrite and a risk for the data without a gain.
- **The darkest grey got brighter** (1.1.1): the only change of the look, because small labels could not be read well. Three values.
- **No comments in the code:** the original project's rule. The reason belongs in the commit message. Keep doing that, it made this file possible.

## 6. Problems that are already solved

Do not "fix" these again; check that they stay fixed.

- Crash after the Xiaomi sign-in (1.0.2).
- Xiaomi refusing requests, wrong region, sign-in lost after a day.
- Two pluses in "What can I make?".
- Text that split words, spilled over or was cut on small phones with large text (`b15bf9a`).
- Back always going to Home on Android (`dafd82f`).
- Sleep colours that mixed several stages in one bar (`92ce2f8`).
- Health and food days that did not roll over at midnight while the app was open (`6a41576`).
- Goals that froze after a small change, weights typed in twice, a made-up 75 kg for new people (`6a41576`).
- Counts such as "1 days" (`45a7356`).
- QA-001 to QA-049 (1.1.1). Each has a test, except where the report says so.
- Codex, 2026-12-30, `6c03e1e` (unreleased). QA-050 through QA-058 keep the existing preference format. Storage returns a per-write result because the warning flag can change during another save. A workout-only watch transfer has its own validation so a partial file cannot be used for a full restore. Meal prep keeps the actual debit alongside the logged amount only when necessary. Failed health exports stay on the originating device to avoid sending a restored backup's queue elsewhere. See [QA_REPORT.md](QA_REPORT.md) for tests and limits.
- Codex, 2026-12-30, `ff94e36` (unreleased). QA-059 gives the Home body map room for large text and exposes the existing shortcut as a named button. After this check the owner asked to prioritize the Galaxy S26+ and skip unnecessary small-screen runs.

## 7. What is not known

- Upstream decisions before 2.9.0 (shallow clone).
- The exact wording of early talks about the first design demos. The results are in the code.
- Why motion capture data was not used in the end.
- How 1.1.1 behaves on the owner's own phone. Ask first.
