# Next updates

> The owner's wishes from 2026-12-30, written down by Claude (QA audit). **Nothing here is built yet,** except the rules behind item 1. Checked against version 1.1.1+29. The three faults that stood here (items 2 and 22, and the grey "Copy request" of item 9) are fixed in 1.1.2: QA-120, QA-080 and QA-121 in [QA_FAULTS.md](QA_FAULTS.md).

**Do not start on your own.** The owner says when, for example "start update 1". When something is done, take it out here and add it to `CHANGELOG.md` and `TIMELINE.md`. New wishes are added here.

**The standard for everything:** simple, minimal, modern. Do not overcomplicate. Text that does not help the user goes away.

The order is a suggestion by Claude, the owner has not decided it.

| Update | What | Items |
|---|---|---|
| 1. Fixes | lists, settings, colours, food, simpler AI buttons | 3 to 13 |
| 2. New coach | history first, then the course rules in JSON, then the pop-ups | 18, 20, 14, 16 |
| 3. Extras | your data in every AI button, course with AI, pain | 19, 15, 21, 17 |

## Update 1: fixes

### 3. Equipment list
Now: a few items, the rest only by searching. Wanted: scroll down and see them all. `lib/screens/setup_panes.dart`.
*Open: probably the list with Mat, Chair, Backpack.*

### 4. Settings
Now: bland and unfinished. Workout voice, kg or lb, and sets or time are there twice. Wanted: as polished as the workout page, every setting only once. `lib/screens/settings_screen.dart`. A new look needs a picture first.
*Open: which page looks worst?*

### 5. Ready to train: colours
Now: a red ring with green words under it. Wanted: one colour for the whole card, sliding from red (not ready) over orange to green (ready), the same scale as resting muscles. `readyFace` in `lib/screens/health_screen.dart`; `restColor` in `lib/widgets/tones.dart` already has that scale.

### 6. Muscle map: how much you trained
Now: yellow is the most trained, brown the least. Wanted: reversed, red is the most, light the least. `heatRamp` in `lib/widgets/body_map.dart`.
*Open: also on the page of an exercise (Most, Some, A little)?*

### 7. Ask an AI in three more places
Shake builder, New batch (meal prep) and New plan (meal plans) get the same AI button as adding a meal. `lib/screens/nutrition/`: `kitchen.dart`, `prep.dart`, `plans.dart`, `showMealAiSheet` in `ai.dart`.

### 8. Shakes
Names without "shake" at the end ("Peanut butter banana"), and many more than today's 16. `assets/data/dishes.tsv`. Whole foods only, no protein powder. Never change an id.
*Open: which flavours?*

### 9. AI: just copy and paste
The standard for **every** AI button: copy, the AI asks the questions, paste the answer back. The page with targets, tastes and options goes away.

### 10. Food: one button less
"What did you eat?" and the plus next to it do exactly the same. The plus goes, the search gets the whole width. `_SearchBar` in `lib/screens/nutrition/meals.dart`.

### 11. Food: shake builder and water are there twice
Both leave the three-dots menu, only the cards on the page stay. **Careful:** the full pages behind the cards open only by holding the card, because a tap can log right away. Each card needs a visible button for its page first. `lib/screens/nutrition/day.dart`.

### 12. After a workout: a clear button to go on
"Done for today" has only a small dumbbell without words (it means "Train again"). Wanted: a button that says so in words.
*Open: go on with the same workout, or start a new one?*

### 13. Ready to train and the muscle map don't match
After a workout the muscles turn red, but the score stays the same. No fault in the calculation: only the lowest of five parts counts (often sleep), and muscles count as the average of the whole body, so a few very tired ones are hidden. Wanted: the card says what decides the score and fits the muscle map. `lib/services/ready_score.dart`, `overallRecovery` in `lib/state/rest_state.dart`.

## Update 2: the new coach

### 18. A history of everything (build this first)
The app writes down everything that happens: workouts with time and length, every pause and how long it was, skips, retries, extra rest; food, sleep, band, pain, and what the coach changed. A plain page to look through it, for developers. It stays on the phone. Items 14, 17 and 19 need it. Background work still never writes the app's data.

### 20. A course plan in JSON
The rules of a course in a short JSON, from which the app builds every workout. **One engine for all:** the coach's own course runs on the same rules, and later an AI can write them.

- **The JSON sets:** goal, days a week, minutes; for each kind of move which exercises, from easy to hard; how soon an exercise may come back; how sets, time and rest grow, and when a lighter week comes; exercises to leave out and until when.
- **The app always makes sure:** nothing repeats too often, every part gets harder than the one before, only exercises it has and the person has the equipment for, tired or hurting muscles rest, everything works without AI.
- **Checking:** wrong or unsafe parts are not used, and the old course stays saved.

Only an example, the format is not decided:

```json
{
  "days": 3,
  "minutes": 30,
  "squat": ["Split Squat", "Pistol Squat"],
  "comeBackAfter": 4,
  "leaveOut": { "Push-up": "2 weeks" }
}
```

### 1. The coach repeats itself and stops getting harder (most important to the owner)
**Done in 1.1.3, as rules only:** no new pages, no pop-ups. Over 1,000 steps there are now at least 90 different exercises at home without anything, 85 with dumbbells, 110 in a gym and 60 outdoors, new ones keep coming, and no part is clearly easier than the one before (`test/course_growth_test.dart`). How it works: [ARCHITECTURE.md](ARCHITECTURE.md) section 7. The rest of this item is the old state, kept for the plan of update 2.

Measured with 1.1.1 over steps 1 to 1,000: 23 different exercises at home, 25 in a gym, 19 outdoors. The last new one comes at step 80. Steps 200 and 1,000 have the same moves, step 500 even goes back to easier ones. Wanted: pick from everything the person can do, change it often, and make every part harder than the one before. Test it over 1,000 steps. `lib/catalog/course_moves.dart`, `lib/state/course_state.dart`, `lib/services/course.dart`.
*Open: how often should exercises change?*

### 14. The coach shows what it changed
![The pop-ups: what changed, undone, why did you pause](plans/coach-pop-ups.webp)

The owner has seen this look and shaped it. The changes in it are made up.

1. You rate a workout: too easy, just right or too hard.
2. A sheet slides up: what changed and why. Dots at the top when more than one exercise changed, swipe through them. "Out for now": an exercise is only paused and can come back.
3. **Keep it:** the coach does more of this. **Dislike:** it takes the change back, says "Undone", learns from it, and offers "Improve with AI". There is no separate undo button.
4. The course keeps a list of all changes. `course.log` already records them.

**What it learns from,** for each exercise: ratings, asking for more rest, pausing, skipping, trying again, and its own changes that were kept or disliked. It also looks at age, BMI, sleep, heart rate, stress, food and tired muscles. One pause means nothing, a pattern does. After a long pause it asks why (something came up, too tired, bored, something hurt) and changes only what fits the answer.

**This replaces two older rules** on the owner's word, only for these sheets: "the course changes quietly and never says so", and "no pop-ups". Until it is built, the app and the other documents stay as they are.

### 16. The pop-up gets better
- Undo one change and keep the others.
- No pop-up when nothing changed.
- Tap the new exercise to pick another one for the same muscles.

## Update 3: extras

### 19. Every AI button brings your data along
The copied text holds as much as fits, for the last 30 days: where you stand (course, milestones, timeline), food and calories, everything from the band. Marked for the AI as side information, to use only if needed. Nothing leaves the phone until the person pastes it. Suggested by Claude: leave out name and birthday, the age is enough.

### 15 and 21. Course with AI
An option further down in Settings, "Improve course with AI", and the button after a Dislike. Copy, the AI asks for the rest (schedule, free times, goal, likes, what hurts), paste once: coach, course outline and timetable are updated with the JSON of item 20. **Only an option:** starting a course stays as it is, nobody needs AI.

### 17. Pain (big)
![The pop-ups: where does it hurt, a warning, how is it now](plans/pain-pop-ups.webp)

1. Tap the muscle that hurts and choose how long to rest it. The app suggests a time from the history, and the coach works around that muscle.
2. Pick such an exercise yourself and you get a short warning: swap it, do it anyway, or I'm fine now.
3. When the time is over it asks. Fine: it starts again gently. Better: easy moves only. Still hurts: choose a new time.

The owner does not want a line about seeing a doctor.

## After 1.2.0

### 23. A new design for the course page
The owner on 2026-12-31: a long line of steps is boring and not structured well. Wanted: a new design once 1.2.0 is done. A picture first, then building. `lib/screens/course_screen.dart`, `lib/widgets/course_sheets.dart`.

## Ideas from the long coach test (by Claude, not asked for)

They came up while testing the course and were left out, because they are new functions or need a decision.

- **Pull without any thing:** someone without band, bar, table or towel has only easy moves for the back. A heavy table is on the list now, a heavy sofa could follow.
- **Machines from the first day** in a gym, for people who feel unsafe with body-weight moves.
- **Three split days** (upper, lower, upper) between 2 and 4 days, for people whose free days lie next to each other.
- **Ask once for a known weight** when someone already lifts, so that the first weeks are not too light.
- **"I feel sick or dizzy"** as an answer inside a workout.
- **One answer for each move** instead of one for the whole workout. Belongs to item 14.
- **Own push-ups or squats** count for the same main move of the course.
- **Less battery:** the ring and the drawing slower in long planks and breaks; the running workout in its own small file.
