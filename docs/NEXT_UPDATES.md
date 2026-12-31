# Next updates

> The owner's wishes, written down by Claude. Put in a new order on 2026-12-31, together with the owner's board: **same numbers as there.** Older documents use older numbers, see the table at the end.

**Do not start on your own.** The owner wants to test 1.2.0 first and then says when. When something is done, take it out here and add it to `CHANGELOG.md` and `TIMELINE.md`. New wishes are added here.

**The rule for everything** (the owner on 2026-12-31): the app is a guide next to the person's own training. It shows, the person decides. It never limits, never says that someone trains too much, and does not do things nobody needs. Simple, modern, short words. Text that does not help goes away.

| When | Items |
|---|---|
| Now | 1 |
| Next, right after 1.2.0 | 20 |
| Approved, after that | 2, 3 |
| Then the small things | 4 to 11, 19 |
| Then the big ones, in this order | 12 to 18 |
| Very last, when the app is done | 21 |
| Only ideas | the last section |

## Now

### 1. Version 1.2.0
In work, not released: no Christmas features, "Custom workouts" instead of "My workouts", several exercises at once by holding, quieter recovery pages, breaks that fit the exercise, more different exercises in the course, better ready-made plans. "Ready to train" loses its score and its advice, only facts about the muscles stay. Sleep, heart rate and stress never change the course, and the full workout can always be started.

## Approved, right after 1.2.0

### 2. A new course page
Now: a long line of steps, boring and not structured well. Wanted, after a demo the owner has shaped:
- on top today's workout with "Exercises" and "Start workout"
- below it only the five levels: Start, Base, Build, Grow, Advanced, with "Done", "Now" and "Later"
- a tap on an exercise shows its way from easy to hard: Done, Now, Next, Later
- short modern words, nothing twice, no description that only fills space

`lib/screens/course_screen.dart`, `lib/widgets/course_sheets.dart`.

### 3. Overall: your day, instead of Ready to train
Now: "Ready to train" judges with a number and conditions. Wanted, approved as a demo:
- in the place of Ready to train one card with the day in one word (Great, Good, Okay, Poor, Terrible) and a ring, from sleep, stress, resting heart rate and HRV
- compared with the person's own normal; a day with too little data stays empty instead of getting a bad word
- a tap opens a sheet from the bottom: the day with its four values in words, below it all days as a list with day names and small rings; a tap on a day shows that day
- the list fades softly at the top and bottom while there is more to scroll, never a hard edge
- it describes, it never changes the course and never says not to train

`readyFace` in `lib/screens/health_screen.dart`, `lib/services/ready_score.dart`, `lib/widgets/ready_card.dart`.

## Then the small things

### 4. Equipment list
Now: a few items, the rest only by searching. Wanted: scroll down and see them all. `lib/screens/setup_panes.dart`.
*Open: probably the list with Mat, Chair, Backpack.*

### 5. Settings: a new look for every page
Now: plain long lists; Workout voice, kg or lb, and sets or time are there twice. Wanted: all pages (General, Training, Alerts, Home, Data, About), not only the first one, modern and as polished as the workout page, every setting only once. `lib/screens/settings_screen.dart`. A demo first, then building.

### 6. After a workout: a clear button to go on
"Done for today" has only a small dumbbell without words (it means "Train again"). Wanted: a button that says so in words.
*Open: go on with the same workout, or start a new one?*

### 7. Muscle map: how much you trained
Now: yellow is the most trained, brown the least. Wanted: reversed, red is the most, light the least. `heatRamp` in `lib/widgets/body_map.dart`.
*Open: also on the page of an exercise (Most, Some, A little)?*

### 8. Ask an AI in three more places
Shake builder, New batch (meal prep) and New plan (meal plans) get the same AI button as adding a meal. `lib/screens/nutrition/`: `kitchen.dart`, `prep.dart`, `plans.dart`, `showMealAiSheet` in `ai.dart`.

### 9. Shakes
Names without "shake" at the end ("Peanut butter banana"), and many more than today's 16. `assets/data/dishes.tsv`. Whole foods only, no protein powder. Never change an id.
*Open: which flavours?*

### 10. Food: one button less
"What did you eat?" and the plus next to it do exactly the same. The plus goes, the search gets the whole width. `_SearchBar` in `lib/screens/nutrition/meals.dart`.

### 11. Food: shake builder and water are there twice
Both leave the three-dots menu, only the cards on the page stay. **Careful:** the full pages behind the cards open only by holding the card, because a tap can log right away. Each card needs a visible button for its page first. `lib/screens/nutrition/day.dart`.

### 19. Profile picture: more and cooler poses
Now: six drawings (`kFaces` in `lib/widgets/profile_avatar.dart`), picked in `lib/widgets/profile_facts.dart`. Wanted: many more, with cool and strong poses. Only in the white line style of the app. A demo first.

## Then the big ones, in this order

### 12. AI: just copy and paste
The standard for **every** AI button: copy, the AI asks the questions, paste the answer back. The page with targets, tastes and options goes away.

### 13. A history of everything (before 14, 15 and 17)
The app writes down everything that happens: workouts with time and length, every pause and how long it was, skips, retries, extra rest; food, sleep, band, pain, and what the coach changed. A plain page to look through it, for developers. It stays on the phone. Items 14, 15 and 17 need it. Background work still never writes the app's data.

### 14. Every AI button brings your data along
The copied text holds as much as fits, for the last 30 days: where you stand (course, milestones, timeline), food and calories, everything from the band. Marked for the AI as side information, to use only if needed. Nothing leaves the phone until the person pastes it. Suggested by Claude: leave out name and birthday, the age is enough.

### 15. The coach shows what it changed
![The pop-ups: what changed, undone, why did you pause](plans/coach-pop-ups.webp)

The owner has seen this look and shaped it. The changes in it are made up.

1. You rate a workout: too easy, just right or too hard.
2. A sheet slides up: what changed and why. Dots at the top when more than one exercise changed, swipe through them. "Out for now": an exercise is only paused and can come back.
3. **Keep it:** the coach does more of this. **Dislike:** it takes the change back, says "Undone", learns from it, and offers "Improve with AI". There is no separate undo button.
4. The course keeps a list of all changes. `course.log` already records them.

**What it learns from,** for each exercise: ratings, asking for more rest, pausing, skipping, trying again, and its own changes that were kept or disliked. It learns only from what the person says and does, **never from sleep, heart rate or stress** (the owner on 2026-12-31). One pause means nothing, a pattern does. After a long pause it asks why (something came up, too tired, bored, something hurt) and changes only what fits the answer.

**This replaces two older rules** on the owner's word, only for these sheets: "the course changes quietly and never says so", and "no pop-ups". Until it is built, the app and the other documents stay as they are.

### 16. The pop-up gets better
- Undo one change and keep the others.
- No pop-up when nothing changed.
- Tap the new exercise to pick another one for the same muscles.

### 17. Pain (big)
![The pop-ups: where does it hurt, a warning, how is it now](plans/pain-pop-ups.webp)

1. Tap the muscle that hurts and choose how long to rest it. The app suggests a time from the history, and the coach works around that muscle.
2. Pick such an exercise yourself and you get a short warning: swap it, do it anyway, or I'm fine now.
3. When the time is over it asks. Fine: it starts again gently. Better: easy moves only. Still hurts: choose a new time.

The owner does not want a line about seeing a doctor.

### 18. Improve the course with AI
An option further down in Settings, "Improve course with AI", and the button after a Dislike. Copy, the AI asks for the rest (schedule, free times, goal, likes, what hurts), paste once: the course and the timetable are updated. **Only an option:** starting a course stays as it is, nobody needs AI. It works with a course plan in JSON:

The rules of a course in a short JSON, from which the app builds every workout. **One engine for all:** the coach's own course runs on the same rules, and an AI can write them.

- **The JSON sets:** goal, days a week, minutes; for each kind of move which exercises, from easy to hard; how soon an exercise may come back; how sets, time and rest grow, and when a lighter week comes; exercises to leave out and until when.
- **The app always makes sure:** nothing repeats too often, every part gets harder than the one before, only exercises it has and the person has the equipment for, the breaks fit the exercise, hurting muscles are left out, everything works without AI, and nothing stops the person from training.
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

### 20. Notifications: new pop-ups and a bell (next, right after 1.2.0)
Now: a black drop that grows out of the camera hole (`lib/widgets/liquid_notch.dart`, `showNotchToast`), and phone reminders without buttons. Wanted, approved as a demo:
- pop-ups like on an iPhone: a small pill falls in, bounces and grows wide; a throw upwards closes it, a pull downwards opens it with buttons; a new message changes the open one instead of waiting
- a pop-up that belongs behind the bell and was not touched shrinks and flies into the bell, which rings; every other one leaves upwards
- a bell at the top right of Home between the progress key and Settings, with a green dot, and a sheet with what the person may have missed (changes in the course, the day, problems, progress photo); small confirmations never go there. A row can be swiped away, "Clear all" empties the list
- the reminder on the phone gets "Start" and "Not today"
- one switch for each kind. "Changes in your course" needs item 15, "Your day" item 3

### 21. The animation update (big, very last)
Everything moves with real physics. **The owner wants it at the very end, when the app is done,** so that nothing has to be animated twice. Item 20 already brings the springs for its own pop-ups and sheet; reuse them here.
- One small file with three named springs (Soft, Snappy, Bouncy) on top of Flutter's own `SpringSimulation`. No own physics engine, no new package.
- Everything that can be dragged follows the finger, keeps its speed when it is let go, and can be caught again in the middle of a movement.
- Six named vibrations (Tick, Tap, Landing, Set done, Finish, Problem) with Android's `VibrationEffect`; plain ones where the phone cannot do more. Today the app only uses Flutter's simple `HapticFeedback`. **In Settings only one switch, on or off** (the owner): nobody chooses or adjusts vibrations in the app.
- No frames while nothing moves. No movement when the phone reduces motion. Measure on the test phone before and after.
*A vibration has to be felt on a real phone, a demo cannot show it for sure.*

## Ideas from the long coach test (by Claude, not asked for)

They came up while testing the course and were left out, because they are new functions or need a decision.

- **Pull without any thing:** someone without band, bar, table or towel has only easy moves for the back. A heavy table is on the list now, a heavy sofa could follow.
- **Machines from the first day** in a gym, for people who feel unsafe with body-weight moves.
- **Three split days** (upper, lower, upper) between 2 and 4 days, for people whose free days lie next to each other.
- **Ask once for a known weight** when someone already lifts, so that the first weeks are not too light.
- **"I feel sick or dizzy"** as an answer inside a workout.
- **One answer for each move** instead of one for the whole workout. Belongs to item 15.
- **Own push-ups or squats** count for the same main move of the course.
- **Two exercises for different muscles in turns,** so that there is less waiting in the gym.
- **What a rep and a set is,** behind a small question mark.
- **Health Connect** after "Delete everything" or an older backup: what should happen there?
- **Less battery:** the ring and the drawing slower in long planks and breaks; the running workout in its own small file.

## Old numbers

The numbers changed on 2026-12-31. Older entries in `TIMELINE.md` and other documents mean the old ones.

| Old | Now |
|---|---|
| 1, 2, 22 | done (1.1.2 and 1.1.3) |
| 3, 4, 6 | 4, 5, 7 |
| 5, 13 | gone, replaced by 3 |
| 7, 8, 9 | 8, 9, 12 |
| 10, 11 | the same |
| 12 | 6 |
| 14, 16, 17 | 15, 16, 17 |
| 15, 20, 21 | 18 |
| 18, 19 | 13, 14 |
| 23 | 2 |
