# Next updates

> The owner's wishes, written down by Claude. Put in a new order on 2026-12-31, together with the owner's board: **same numbers as there.** Older documents use older numbers, see the table at the end.

**Do not start on your own.** The owner wants to test 1.2.0 first and then says when. When something is done, take it out here and add it to `CHANGELOG.md` and `TIMELINE.md`. New wishes are added here.

**The rule for everything** (the owner on 2026-12-31): the app is a guide next to the person's own training. It shows, the person decides. It never limits, never says that someone trains too much, and does not do things nobody needs. Simple, modern, short words. Text that does not help goes away.

**Dark only** (the owner on 2027-01-01): the light look goes away, with its choice in Settings. Who uses light today gets dark. Comes with the demo (24).

**For one person only** (the owner on 2027-01-01): everything is for the one person who uses the app. No training with a friend, no taking turns, nothing with others. Refused: "Train with a friend".

Sorted from easy to hard. After each round the owner tests, then the easiest ones come next.

**1.2.1, the big update (the owner on 2027-01-02).** One update that holds all of this:
1. **the look of the demo**, as the owner approves it in the end (24, 2, 3, 14, 15, 25, 26, 27, 28 ...), with its animations
2. **all repairs** of the six rounds of test people and the four big repairs after them. They are finished in the code and do not get an APK of their own
3. **the features the owner said yes to** (32 and 33), first in the demo, then in the app, in the same look and with the same kind of movement

**How it is built:** [`plans/1.2.1-workflow.md`](plans/1.2.1-workflow.md): who does what, the order, the board, the rules.

**No old fault comes back:** every page that is built anew is checked against its part of [`QA_PEOPLE.md`](QA_PEOPLE.md), line by line, and the tests that came with the repairs stay. The new features are tested the same way as the old ones.

**The owner's order (new on 2027-01-01, the same as at the top of the board).** First the finished demo goes into the real app (no new redesign: the demo is the design), everything else comes with it or after it.

**The demo is the whole app now** (2027-01-01): Settings (15), Progress, Custom workouts, the workout itself, Exercises, Health, Food and the introduction are in it. The owner tries it, their wishes go into it first, then it goes into the app. The workout page keeps its look, the owner likes it.

| When | Items |
|---|---|
| Now | the demo, until the owner says it is right. Link: https://claude.ai/artifact/Ay8jMtdExXGSzfyD4DTqJC (the newest version is always there) |
| 1.2.1, in the demo already | 24, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 25, 26, 27, 32, 33 |
| 1.2.1, still open | 28 (days that already have a workout can't be picked, and no better day is suggested when muscles are tired), the vibrations of 3 (only a real phone shows them), the calories of the everyday dishes in 32 |
| Later, in this order | **30** (the owner said yes), 16, 18 and 19, 17, 20, 23 |
| Maybe | 29, 34, more pop-up sounds (the owner makes them) |
| Future, only after a clear yes (the owner's second report, 2027-01-02) | a widget for the stopwatch of one exercise (the one exception to "no widgets"); a look at whether the band can give heart rate and stress right after a recovery session |
| Together with the owner | 35 |
| At the very end | 22 |
| On hold | 21 |
| Only ideas | the section "Ideas from the long coach test" |

**The owner's board has the same numbers** (made new on 2027-01-02, 15 short cards). The details of every number stay here.

**Small questions for the owner:** pop-ups lie over the title of a page for a moment; the keys of the workout page change places between reps and seconds; names for the parts of the course or only levels (Claude's advice: only levels); the small muscle map of an exercise is red for the most now, too.

**Refused or taken out by the owner, never suggest again:** import from other apps, Strava, everything of Wear OS, workout voice, AirPods heart rate, the NFC sticker, the glow at the end of a break, the Resting view with its times, light mode, widgets, accounts, ads, anything with other people.

## Now

### 1. Version 1.2.0
In work, not released: no Christmas features, "Custom workouts" instead of "My workouts", several exercises at once by holding, quieter recovery pages, breaks that fit the exercise, more different exercises in the course, better ready-made plans. "Ready to train" loses its score and its advice, only facts about the muscles stay. Sleep, heart rate and stress never change the course, and the full workout can always be started.

## Once 1.2.0 is tested

### 24. The standard look (high priority)
The owner on 2027-01-01, with the demo: "I love this UI, make this the standard, high priority." The demo is in [`docs/demo/`](demo/README.md), the rules are in `docs/DESIGN_SYSTEM.md` section 1a.
- **Joined keys** everywhere where keys belong together: list, play and calendar on Home (`Dock`, `DockKey`), Your course and Custom workouts, two keys in a sheet, the big tiles (`WayTile`). Lists become stacks of the same kind (`OptionGroup`, `ToolGroup`, `LineTile`).
- **The icons of the demo** are the standard.
- **Change the day** keeps its three ways: Go easy, Not today, I'm sick.
- The bell, Settings and the streak key stay as they are, for some difference.
- Every new thing follows the same style. Item 15 (Settings) uses it too.

### 2. New pop-ups and a bell
Now: a black drop that grows out of the camera hole (`lib/widgets/liquid_notch.dart`, `showNotchToast`), and phone reminders without buttons. Wanted, approved as a demo:
- pop-ups like on an iPhone: a small pill falls in fast (full size after about a quarter of a second), bounces, grows wide and swings out softly for about a second; always round, also at the widest moment, with space to the edges of the screen; a throw upwards closes it, a pull downwards opens it with buttons; a new message drops in over the one that is there
- a pop-up that belongs behind the bell and was not touched **turns into the dot of the bell**: it folds into a circle, takes the colour of the message on the way (problem red, progress photo orange, new exercise green ...) and melts into the dot like a drop of water (without a dot it becomes the dot). Writing, icon, colour and shape go together, never one after the other: the colour grows out of the icon while the writing fades and the pill folds. An old dot keeps its colour until the drop touches it, then both colours flow into each other. The dot always has the colour of the newest unread message **that has arrived**, the dots in the list too: a message that is still on its way never colours the dot before it touches it, also when another one is just landing, and also when the same message comes again (`arrived`, `air` in `docs/demo/source.html`; a bug of the demo that the owner found on 2027-01-01, tried with every pair of messages). One value drives the whole movement, so nothing starts in the middle of it. It winds up a little before it leaves, squeezes while it folds, swings about 3 px further in the direction it came from, and the dot takes it in as a whole: it grows from 8 to 12 px, wobbles and settles. The bell is pushed a little the same way. A pop-up that was pushed away counts as seen: the dot does not move at all. One drawn shape, no swapped layers. Every other pop-up leaves upwards
- a bell at the top right of Home between the progress key and Settings, with a green dot, and a sheet with what the person may have missed (changes in the course, sleep, problems, progress photo); small confirmations never go there. A row can be swiped away, "Clear all" empties the list
- **History, the second side of the bell's sheet** (the owner on 2027-01-01): a small clock key joined to "Clear all" turns the sheet over. It lists what can be undone: changes of the course, a moved or easy day, food that was added, changed reps, cleared notifications. Each row has **Undo**, then **Redo**, and "Undo last" stands in the head. It keeps its entries, sorted by day. It is saved on the phone only, is in the backup, and undoing never touches anything that was changed later by hand. Item 16 (a history of everything, for reading) is something else and can use the same notes
- the reminder on the phone gets "Start" and "Not today"
- one switch for each kind. "Changes in your course" needs item 18, "Your day" item 13
- **words** (the owner on 2026-12-31): the title is simple and says what it is, the line below says what matters, with the real numbers of the person: "Poor sleep" / "4 h 50 min, 2 h less than usual", "Okay sleep", "Good sleep", "New exercise" / "Push-up instead of Incline push-up", "Backup failed" / "Choose the folder again", "Workout saved" / "14 min, 2 more reps than last time". Every kind is made from what really happened, never one sentence for all. The limits of sleep follow `sleepNeed` of the age. It only tells, it never changes the course. "Sleep" takes the place of "Your day"
- **sleep never comes as a pop-up** (the owner on 2027-01-01: it would get annoying each time the app opens). When the app opens and the night has come in from Xiaomi, a **poor or an okay night** shows only at the bell: the dot opens into a moon in the colour of the night (poor orange, okay yellow), the moon shakes a little (about 10 degrees, a second), the bell with it, and it closes into the dot again. About 3 seconds, without sound or vibration (`Moon`, `nightly` in `docs/demo/source.html`). It hangs on a rubber band too: the dot is pulled out and opens into the moon on the way, the moon quivers on the stretched band, then it snaps back and is the dot again. The open moon is 12.5 px wide, two thirds of the bell (18.5 px), at most 14 in the swing (the owner: as wide as the bell was too big). **The gap of the moon never just disappears** (the owner): the moon is a disc with a second disc as its shadow (`DISC`, `DARK`), and the shadow slides in and out like the phases of the real moon. A second night while the moon is open only changes its colour; a tap on the bell closes it quickly Behind the bell it is a row like every other. **Once for each night**, not at every start
- **a good night is never shown there,** no moon, no dot, no row. Where it can be seen (Health, next to the values) is decided later with the owner
- it waits until a pop-up that is there has gone into the bell. On another page or with a sheet open the dot just takes the colour
- **poor, okay and good have nothing to do with the sleep goal** of the person. They follow the age. Proposal, not decided: good = at least `sleepNeed` of the age (14 to 17: 8 h, from 18: 7 h), okay = up to 1 h less, poor = more than 1 h less
- **on every page the same** (the owner on 2027-01-01): the bell stands at the top right of every page, and every pop-up flows into it. A short answer like "Easy today" leaves no dot and no entry behind the bell, it is only in History
- **a button in a pop-up (Undo) goes along into the bell.** It never disappears first: it fades together with the writing and keeps its distance to the right edge while the pill folds
- **level up: no pop-up** (the owner on 2027-01-01, `Climb`, `CLIMB`, `climb` in `docs/demo/source.html`): it happens at the bell, like the sleep moon, so nothing of the page is covered. The dot, in whatever colour it has, opens into a ring of four parts (four workouts are a level) in the place of the bell, **34 px wide and exactly in the middle between the streak and the gear** (46 was too big for the owner), with the number in it; without a dot it grows out of nothing. The ring runs full without a sound, faster and faster, and **closes at 0.52 s: that moment the chord strikes**, the number rolls to the new level and **one glint runs once round the line of the ring**, like on the glass of an achievement (no glow around it and no dark edge: refused). At 1.24 s it opens into its four parts, the green runs out of them until they are grey (1.7 s): **this level is still to be done**. At 2 s a rubber band snaps it back, and it is the green dot. One value (`o`) draws place, size, hole and bell. It waits while a message is there, and a tap on the bell closes it at once. As it opens, the pop-up sound plays softly, 0.9 times as high, so that it fits the chord
- **every pop-up is only as wide as what stands in it, always exactly in the middle** (the owner on 2027-01-01: no empty space). Pulled open it gets wide enough for its two keys. Only the achievements keep their full width. In the demo: `fit` in `Pop`
- **because they differ in width:** a pop-up that is covered by a narrower one folds to that width underneath (writing and icon fade in 0.13 s, the width follows in about 0.25 s) and only then fades, so that nothing stands out at the sides. Its shadow has its real shape in every frame (`cast`): a stretched shadow showed a light edge under the corners
- **closed with a key or thrown upwards** it goes up in one piece and is out of sight in about 0.2 s, its button stays in its place. (0.08 s was too abrupt)
- **whatever is near the bell keeps the small dark gap** that the dot cuts into it, in every frame while it moves: pop-ups, moon, star, level ring (`gap`). Without it the colour looks stuck onto the line of the bell. **Always 2 px wide, the same in every frame until the dot rests** (the owner: drawn twice it was wider while it moved and faded away at the end)
- **the colour of the dot changes only when something new waits behind the bell, and then it stays** until it was seen, never for a second and back (the owner on 2027-01-01). Problems always wait there, red, with a line in the list. A small message (saved, copied, undone) takes the colour of the dot as it goes in; without a dot it goes in and shrinks to nothing
- **living icons** (the owner on 2027-01-01): an icon tells what happened by changing. The first one is in the demo (`SIGNS.wifi`, test key "No internet"): the line of the "!" splits into three pieces that fan out to the Wi-Fi waves, its dot stays the dot, the waves search twice from the inside to the outside, then a stroke crosses them out with a small shake. The other messages that did not work (sign-in, backup, full phone, no code, no permission) come next, each one drawn for its own message
- on the page of the course the big ring there rolls its number in the same moment
- when an achievement comes with a level, **only the achievement** shows and sounds, never both, also not behind the bell
- **pulled open and left alone,** it folds into the bell as one thing: the keys, the height, the corners and the icon go along with the writing. Nothing disappears first, nothing jumps, no big empty box. Closed with a key it goes up in one piece and fades
- **pulled down too far** it gives way softly and ends before its own edge (143 of 150 px in the demo). It is always round
- a pull that is so fast that the finger leaves the pop-up at once still counts
- each kind of message gets its own look and movement later. The owner designs them himself, do not invent them
- **short:** a pop-up leaves by itself after 2.4 seconds (3.4 with a button like Undo, 4.5 while it is pulled open, 1.5 after a touch)
- **never in the way, and not too strict** (the owner on 2027-01-01): every tap works at once, without waiting for the pop-up, and a tap does not send the pop-up away either (one can tap by mistake). It stays its normal time. Only starting a workout sends it away early, in about 0.4 s
- **a new message while one is there:** the new pill drops in as always and lands on the old one. The old one steps back a little (to 92 %) and stays solid until it is covered, then it fades softly underneath in about 0.2 s and is gone. Nothing of it may be left when the new one is pushed away. (Tried and refused by the owner: a stack of cards, and one pill whose message rolls over)
- **quiet in a workout:** no pop-up of the app while a workout, circuit or recovery timer is open. What belongs behind the bell waits there, the bell rings once after the workout; small messages are dropped, except answers to something the person just pressed (like Undo). The end of a break is shown by the workout page itself; outside the app the break timer on the phone stays, it is part of the workout. Reminders like "Time to train" do not come while a workout runs

### 3. The animation update (big)
Everything moves with real physics, together with item 2 (the owner on 2026-12-31, after the demo).
- **Taps are never blocked.** No key waits for an animation, there is no pause before the next tap, and a new tap turns a running animation around. Today taps are swallowed on purpose: `SecondTap` while a page or sheet moves (`lib/widgets/glass.dart`, `app_shell.dart`, `gymmane_app.dart`, `pick_bar.dart`, onboarding), the `AbsorbPointer` around the page in `app_shell.dart`, `TapOnce` with 400 ms (`lib/widgets/tap_once.dart`), `_again` with 600 ms in `nutrition_screen.dart`, and `FirstLook` in `guide_kit.dart`. They stand against double taps (two sheets, food logged twice), so each one needs another protection first: the action itself must not do harm when it comes twice.
- One small file with three named springs (Soft, Snappy, Bouncy) on top of Flutter's own `SpringSimulation`. No own physics engine, no new package.
- Everything that can be dragged follows the finger, keeps its speed when it is let go, and can be caught again in the middle of a movement.
- Six named vibrations (Tick, Tap, Landing, Set done, Finish, Problem) with Android's `VibrationEffect`; plain ones where the phone cannot do more. Today the app only uses Flutter's simple `HapticFeedback`. **In Settings only one switch, on or off** (the owner): nobody chooses or adjusts vibrations in the app.
- **High priority, checked in rounds of agents like the course** (the owner): auditor, strategist, reviewer, implementer, verifier, until no tap is lost and nothing jerks.
- **Fast in, soft out:** everything that lands swings out softly, nothing stops dead (the owner, with the demo).
- **New bottom bar** (demo approved by the owner on 2026-12-31): a dark panel with four joined blocks, like the keys "Keep it" and "Dislike" in `docs/plans/coach-pop-ups.webp`: rounder at the two outer ends, the icon above the word. The page that is open is a white block with dark letters. It slides to the next page or follows the finger, with a very small bounce (about 2 px) and is quiet after less than half a second. A block sinks in under the finger and springs back. **Words and icons never move or change size:** two fixed layers, white and dark, and the white block only cuts between them. More even corners and a version without sliding were tried and refused as bland. `_NavBar` in `lib/app/app_shell.dart`.
- **An animation checker** (the owner): a test runs every animation in steps of 1/120 s, reads place, size, colour and opacity at each step and compares pictures. No jump, no missing frame, and an overshoot always follows the direction of the movement.
- **Smooth until the very end** (the owner saw it in the demo): a moving thing never changes its layout while it moves, else words jump by whole pixels when it slows down. Only transforms, opacity and a clip. Measured with pictures of the last 6 pixels: every step moves, none jumps.
- **Fixes go into the demo first,** and the finished app is compared with the demo before it is handed over.
- **Opening the profile** (approved on 2027-01-01, `fly.js` part of `docs/demo/source.html`): the small round picture next to "Today" glides to its big place while a soft circle around it opens the page and the card of the profile grows with it. One value drives all of it, both ways, and can be turned in the middle. About 0.3 s, goes about 2 px too far and swings back, a stretch of 2 % along the way, no ring around the picture. Refused before: too fast, too much jelly, too stiff.
- **Level up** (approved, "particularly well executed"): the fourth part of the ring fills, the number rolls, the next level slides under the big card and becomes it, the finished one comes out above.
- **The fade at the edge of a sheet** follows the real length of its list, not the rows that are still sliding in. Otherwise a fade shows for a second and vanishes.
- No frames while nothing moves. No movement when the phone reduces motion. Measure on the test phone before and after.
*Vibrations did not work in the demo in the browser. They must be proven on the test phone (`dumpsys vibrator_manager`) and then felt by the owner. They must also come when the touch vibration of the phone is off, because `HapticFeedback` is silent then.*

## Easy

### 4. Food: one button less
"What did you eat?" and the plus next to it do exactly the same. The plus goes, the search gets the whole width. `_SearchBar` in `lib/screens/nutrition/meals.dart`.

### 5. Muscle map: how much you trained
Now: yellow is the most trained, brown the least. Wanted: reversed, red is the most, light the least. `heatRamp` in `lib/widgets/body_map.dart`.
*The page of an exercise (Most, Some, A little) has a map too: show the owner both versions as a picture, then he decides.*

### 6. Equipment list
In the first setup (`_items` in `lib/screens/setup_panes.dart`, `fit.itemsToShow`). Now: a few items as plain words, the rest only by searching, "a bit bland". Wanted (the owner on 2027-01-01): scroll down and see **every** item, and each one with its own picture, in the white line style of the app. The pictures come from the drawing tool and take the longest.

### 7. After a workout: a clear button to go on
"Done for today" has only a small dumbbell without words (it means "Train again"). Wanted: a button that says so in words.
*What happens when somebody trains again right away: item 29.*

### 8. Profile picture: more and cooler poses
Now: six drawings (`kFaces` in `lib/widgets/profile_avatar.dart`), picked in `lib/widgets/profile_facts.dart`. Wanted: nine poses in the white line style of the app, calm, mysterious and strong, on a dark round ground. All nine are in the demo: calm, from behind, boxer, barbell (these four liked: "the profile looks really good"), arms folded, deep focus, thinker, on the floor, wall lean. They come from the drawing tool (`tool/figure`).

### 9. Food: shake builder and water are there twice
Both leave the three-dots menu, only the cards on the page stay. **Careful:** the full pages behind the cards open only by holding the card, because a tap can log right away. Each card needs a visible button for its page first. `lib/screens/nutrition/day.dart`.

## Medium

### 10. Ask an AI in three more places
Shake builder, New batch (meal prep) and New plan (meal plans) get the same AI button as adding a meal. `lib/screens/nutrition/`: `kitchen.dart`, `prep.dart`, `plans.dart`, `showMealAiSheet` in `ai.dart`.

### 11. Shakes
Names without "shake" at the end ("Peanut butter banana"), and many more than today's 16. `assets/data/dishes.tsv`. Whole foods only, no protein powder. Never change an id.
The owner on 2027-01-01: as many as can be found online, the cheapest, healthiest and easiest first, without needing a strong blender; a few others may be there too. No word "shake" behind every name, it gets repetitive. Check names in other places too (search, history, shake builder).

### 12. AI: just copy and paste
The standard for **every** AI button: copy, the AI asks the questions, paste the answer back. The page with targets, tastes and options goes away.

**Stays:** "Ask an AI" for the free times in the introduction. The owner tried it and likes it (2027-01-01).

### 13. Overall: your day, instead of Ready to train
Now: "Ready to train" judges with a number and conditions. Wanted, approved as a demo:
- in the place of Ready to train one card with the day in one word (Great, Good, Okay, Poor, Terrible) and a ring, from sleep, stress, resting heart rate and HRV
- compared with the person's own normal; a day with too little data stays empty instead of getting a bad word
- a tap opens a sheet from the bottom: the day with its four values in words, below it all days as a list with day names and small rings; a tap on a day shows that day
- the list fades softly at the top and bottom while there is more to scroll, never a hard edge
- it describes, it never changes the course and never says not to train

`readyFace` in `lib/screens/health_screen.dart`, `lib/services/ready_score.dart`, `lib/widgets/ready_card.dart`.

### 14. A new course page
Now: a long line of steps. The first demo with five parts (Start, Base, Build, Grow, Advanced) was refused: "useless list". **Wanted, approved as a demo on 2027-01-01:**
- **levels without an end.** Four course workouts are one level (a step of the course is one workout), a ring of four parts fills, the number in it is the level
- one endless list, the person is in the middle: done levels above with their day, coming ones below. A white key leads back when one has scrolled away. Only rows near the screen may cost anything (level 812 must be as fast as level 29)
- each level shows the one thing it is about: a new exercise, or "8 reps, 1 more". A tap opens its four exercises. The big card shows it for the level of now, a tap on it shows before and now
- the same three keys as on Home. The workout is always the one of the level
- **Go easy, Not today, I'm sick** (calendar key): three words, no explanation, green when on
  - Go easy: one set less, a small green "Easy" at the title of that one workout and nowhere else, gone when it is done. It is no mode of the app
  - Not today: a week with the planned days. The workout rolls to the day that is tapped, planned days stay. **How it has to work in the app: item 28**
  - I'm sick: paused, the keys become "I'm well again". The first workout after it is easier
  - each can be undone in the pop-up and in History
- **after a workout:** "How was it?" with Too easy, Just right, Too hard. This answer, not "Go easy", shapes the next workouts
- almost no explaining sentences anywhere. The app must be understood by looking at it

`lib/screens/course_screen.dart`, `lib/widgets/course_sheets.dart`. Hold an exercise to pick several (built in 1.2.0) stays.

## Hard

### 15. Settings: a new look for every page
Now: plain long lists; Workout voice, kg or lb, and sets or time are there twice. Wanted: all pages (General, Training, Alerts, Home, Data, About), not only the first one, modern and as polished as the workout page, every setting only once. `lib/screens/settings_screen.dart`. A demo first, then building.

### 16. A history of everything (before 17, 18 and 20)
The app writes down everything that happens: workouts with time and length, every pause and how long it was, skips, retries, extra rest; food, sleep, band, pain, and what the coach changed. A plain page to look through it, for developers. It stays on the phone. Items 17, 18 and 20 need it. Background work still never writes the app's data.

### 17. Every AI button brings your data along
*The AI company can see the health data one pastes. Nothing leaves the phone before that. Name and birthday stay out, the age is enough.* In the demo the food buttons already send calories and protein of 30 days, last night's sleep, steps and the level. Still missing: single meals, the course, the rest of the band.
The copied text holds as much as fits, for the last 30 days: where you stand (course, milestones, timeline), food and calories, everything from the band. Marked for the AI as side information, to use only if needed. Nothing leaves the phone until the person pastes it. Suggested by Claude: leave out name and birthday, the age is enough.

### 18. The coach shows what it changed
![The pop-ups: what changed, undone, why did you pause](plans/coach-pop-ups.webp)

The owner has seen this look and shaped it. The changes in it are made up.

1. You rate a workout: too easy, just right or too hard.
2. A sheet slides up: what changed and why. Dots at the top when more than one exercise changed, swipe through them. "Out for now": an exercise is only paused and can come back.
3. **Keep it:** the coach does more of this. **Dislike:** it takes the change back, says "Undone", learns from it, and offers "Improve with AI". There is no separate undo button.
4. The course keeps a list of all changes. `course.log` already records them.

**What it learns from,** for each exercise: ratings, asking for more rest, pausing, skipping, trying again, and its own changes that were kept or disliked. It learns only from what the person says and does, **never from sleep, heart rate or stress** (the owner on 2026-12-31). One pause means nothing, a pattern does. After a long pause it asks why (something came up, too tired, bored, something hurt) and changes only what fits the answer.

**This replaces two older rules** on the owner's word, only for these sheets: "the course changes quietly and never says so", and "no pop-ups". Until it is built, the app and the other documents stay as they are.

### 19. The pop-up gets better
- Undo one change and keep the others.
- No pop-up when nothing changed.
- Tap the new exercise to pick another one for the same muscles.

### 20. Pain (big)
![The pop-ups: where does it hurt, a warning, how is it now](plans/pain-pop-ups.webp)

1. Tap the muscle that hurts and choose how long to rest it. The app suggests a time from the history, and the coach works around that muscle.
2. Pick such an exercise yourself and you get a short warning: swap it, do it anyway, or I'm fine now.
3. When the time is over it asks. Fine: it starts again gently. Better: easy moves only. Still hurts: choose a new time.

The owner does not want a line about seeing a doctor.

### 21. On hold: improve the course with AI
**On hold since 2027-01-01, do not start:** the owner doubts that it helps. The course adjusts by itself (how hard it was, what is skipped, which day is picked). If it is dropped for good, "Improve with AI" after a Dislike (items 18 and 19) goes too. Nothing of it is built. Not to be mixed up with "Ask an AI" on "When are you free?" in the first setup (`showAskFreeTimes`, `lib/screens/setup_panes.dart`), which only fills in the free times and exists today.

The old plan:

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

### 22. The big check of the whole app (when most of the list is done)
The owner on 2026-12-31. Two rounds of agents, mostly on the course and the coach, but every feature is tested:
1. **Find and fix,** like the coach loop: auditors test every feature (does it work, is it complete), strategists plan, reviewers challenge the plan, implementers build, a verifier tests again. Repeat until it is nearly perfect.
2. **About ten agents use the app like real people** and work together: what they do not like, what to add, what to remove. Two final agents check their whole report. The owner gets it in plain words and decides what is built.

### 23. 38 new exercises with little or no equipment
The owner had two other AIs research them (97 proposals, 2026-12-31). Compared with the real steps of all 606, these are new:

**Nothing or things of a home (28)**
Strength: Hamstring Slide (towel), Single-Leg Hamstring Slide (towel), Rainbow Leg Tap (glutes, not hamstrings), Half Get-Up (no weight), Wall Plank Reach, Rock-Back Push-up, Forward-to-Reverse Lunge, Towel Curl Hold (towel), Backpack Curl, Towel-Grip Backpack Curl, Bent-Arm Side Raise (bottles)
Quiet cardio: Step-Back Squat Thrust (the ones we have jump), Knee Lift and Reach, Side Step with Heel Tap 
Mobility: Active Hamstring Stretch, Side Walk, Grapevine, Standing Hip Flexor Stretch, Neck Turn, Arm Circles (we only have them with weights)
Chair: Seated March, Seated Twist, Seated Chest Stretch, Ankle Pumps 
Boxing: Slip and Roll, Step and Pivot, Boxing Step, High Punch-Outs (empty hands)

**Needs a band (10)**
Bent-Over Band Row, One-Arm Bent-Over Band Row, Band Straight-Arm Pulldown (door like our other 8), Band Good Morning, Band Shrug, Band Side Raise, Band Front Raise, Band Overhead Triceps Extension, Band Wrist Curl, Band Reverse Wrist Curl

Before one goes in: a real source, the safety rules of `docs/ARCHITECTURE.md` section 7, a hardness and a first amount, plain steps and its own drawing (key poses). No names of boxers in the app, and nothing is called proven that is not. Still missing: back without any equipment, more for the biceps.

### 25. Profile and achievements (high priority, with 24)
Approved as a demo on 2027-01-01. Now achievements are on the progress page, with counters for nights of 7 hours, steps and protein (`lib/services/feats.dart`, `lib/state/feats_state.dart`).
- the small round picture next to "Today" opens the profile, also the first row of Settings: big picture, name, level, workouts, months
- **achievements only here:** Done, Next, All. For levels (50, 100, 200 and on), workouts, skills (first push-up to first planche) and time (1 week to 5 years)
- **real, not by accident:** a skill counts when the course gets there, or when it was finished in workouts on two different days. Adding it to an own workout gives nothing. What somebody has already earned stays
- **sleep streak** (the owner on 2027-01-01, newer than the demo): one night below the goal and the counter starts at 0 again, quietly, without any message. **There are achievements for it:** 7, 30, 100 and 365 good nights, in the demo
- **counters in Health and Food.** Health: nights in a row on the own sleep goal (6 to 14 hours, the keys simply stop there, no message). Up to 15 minutes less still counts, because a band is not exact. Food: days in a row close to the own calories, up to 10 % more or less. One entry a day, a later one takes its place; a new goal counts from tonight, each night keeps the goal it had; a day that is still open does not break the row
- the nights come from the Xiaomi band (or Health Connect)

### 26. New sounds
The owner makes them himself (MP3 or WAV, the app gets WAV). Today there is only `assets/audio/rest_over.wav`.
- **Finished, in the demo** (`docs/demo/sounds/`):
  - set done (`set_done`), also for the last set. Only its first chord, which rings on in its own notes and fades out evenly (1.7 s, soft after 0.4 s; a first try that ended at 0.47 s was cut off too fast for the owner): the owner had the high note after it taken out on 2027-01-01. Its first hit is as loud as before. **A finished workout has no sound of its own** (the owner: it gets repetitive)
  - break starts (`break_start`): the bell twice, 0.2 s apart, 0.75 s after set done
  - 3, 2, 1 (`count`): one small wooden tick at each of the last three seconds, softer than the bell on purpose
  - break over (`break_over`): the same bell once
  - level up (`level_up`): the owner's new one of 2027-01-01, one bright chord that rings out (1.2 s). The hiss between its notes is taken out. It strikes at the moment the ring of its pop-up closes, 0.62 s after the pop-up starts
  - achievement (`achievement`): with its message. Since 2027-01-01 the owner's enhanced version: same length (3.97 s), same start, same loudness, no clipping, its ending rings out
  - pop-up arrives (`popup`): with every other message. The owner's enhanced version since 2027-01-01, same length and loudness
  - problem (`problem`): with a message about something that did not work, in place of the pop-up sound. The owner's second enhanced version since 2027-01-01, rebuilt from its five clean notes only, because the owner heard a hiss in it: no noise between the notes, a longer, even fade (1.5 s). Its low note is turned down by 27 dB (the owner: annoying bass), the ding is as loud as before, so this sound measures -19.1 LUFS on purpose
  - **Wanted, the owner makes them later: more different pop-up sounds** (the owner on 2027-01-01: the same one gets annoying after a while). Proposal, not decided: one for each group of messages and not for each message
  - **No sound into the bell:** it was tried in the demo and taken out again by the owner
- **The list is complete; the owner may enhance more of them, not all need it.** Each one gets the same treatment as below. No sound for a button tap (the owner). **Maybe later, not needed now:** undo, time to train
- **All equally loud** (only 3, 2, 1 and problem are softer): -14.7 LUFS, measured with 0.3 s of silence before the sound (short sounds read too low without it), no peak above -1.3 dBTP, no clipping. Silence at the start is cut, the ending is never cut: it rings out
- a sound that starts again fades its own older one out in 0.15 s
- one switch for sounds, and they follow the silent mode of the phone, except the end of a break as it is today. The end of a break comes from the alarm of the phone (`lib/services/rest_alarm.dart`), the others may play directly

### 27. Achievement pop-ups, more exciting
The owner on 2027-01-01: more refreshing, more valuable, more exciting, and the appearance exactly in time with its sound. **Designed with the owner over many rounds, approved ("awesome, perfect"), in the demo** (`Light`, `Dawn`, `Melt`, `OldDot` in `docs/demo/source.html`). The finished app has to look and move like it, frame by frame.

**In time with the sound** (`achievement.wav`, seconds)
- 0.00 to 0.45: the slim pill falls in like every other one, its icon still grey, its drawing only a shadow
- 0.50 (the bright sparkle): the icon gets its colour, the pill opens softly and its **whole outline lights up**
- 0.50 to 1.62: a slanted reflection (20 degrees, a sharp white core in the colour of the achievement, a second faint streak behind it) glides over the pill; the drawing lights up behind it, the ring round the icon fills, and the edge flashes exactly where the reflection meets it
- 1.70 to 1.85 (the fullest chord): all of the edge shines, a second, faster glint runs across, the pill grows by 3 %, a soft halo outside, a faint glow at the top of the page
- 2.0 to 3.2: calm, the pill becomes slim again. 3.2: it flies into the bell

**Glass, not a lamp:** the light comes from the edges, the middle stays darker. Refused: a round glow in the middle ("mediocre"), flat bright filling, hard cuts in the edge.

**What it shows:** always a white drawing at the right, made for exactly this achievement. Refused: growing bars, rows of dots, one pose used for several, and a first set of 38 own drawings ("really, really bad": thick simple lines, stiff bodies, poor hands). Colours: levels amber, workouts and skills green, sleep purple, time blue.

![All 38 pictures](demo/awards.webp)

- **All 38 are finished and approved by the owner**, ready for the app: `docs/demo/awards/`, named after the key of the achievement (`level50`, `work10`, `skillfull-planche`, `night7`, `time365`). White on transparent, up to 912 x 624
- **25 are the owner's own pictures** (made with ChatGPT after the figure of the app): all levels, workouts 10, 25, 50, 300, 750 and 1,000, all nights, the whole time with GymMane. Never redraw them. Fitted only: black taken away, outlines equally strong in the pop-up (about 1 point), the gaps between fingers kept open, and **every open line of a tree, rock or floor dissolves softly along its own length** (the owner: nothing may look cut off); the man himself never fades
- **13 are the app's own exercise pictures**, because an exercise that has a picture needs no second one: the 10 skills, and curl, deadlift and overhead press for 100, 200 and 500 workouts. In the app they come straight from the drawing engine (`@still`)
- each row tells a story. Levels: from the first steps on a mountain to the top of the world. Workouts: tying the shoe, then heavier and heavier, up to carrying the globe. Sleep: a sheep, a morning stretch, deep sleep, a bed on the moon. Time: a sprout that grows into a giant tree
- **the same picture everywhere:** in the pop-up (at most 152 x 104), on the tiles of the profile (at 42 % while it is not earned) and large when the tile is opened, there with the ring of the way so far

**Into the bell as its icon** (only achievements, the other messages keep their flight)
- the sign of the pop-up (star, dumbbell, calendar, moon) is the **same sign all the way**: the card closes round it, then the card becomes the sign
- **no flash:** the card stays dark while it is big; only the sign carries the colour. Measured: the amount of colour on the screen stays level (before, it rose to three times as much for 0.2 s)
- **one even speed:** the sign is let go at 70 % of the way with exactly the speed it has, on a spring (0.82 s, damping 0.58); no kick, no stop
- its outline wipes the old dot away like an eraser, no old colour on the sign
- **a rubber band, one single movement** (the owner on 2027-01-01, after he refused two versions: "it has to morph with the velocity", "not freeze", "not first a circle and then small"). The sign shoots 11 to 13 px past the dot, the band catches it and snaps it back. **Before that, one spring pulls the sign all the way from its place in the pop-up** (`Pull`, `PULL`), and the card folds round the sign, never the other way round: measured, the speed is one smooth curve up to about 1,070 px/s and down to about 225 at the dot (before, it jumped from 1,150 to 1,820 and braked to 340 in 0.08 s, which looked like a stutter). Place, shape and size hang on this way alone (`Pull`, `BAND`, `Melt` in `docs/demo/source.html`): nothing changes on the way out, the change starts just before the farthest point, most of it happens on the way back, faster as the pull gets faster, and the sign is the dot exactly when it arrives. Never again in steps one after the other
- back in about 0.13 s; then 3 px too far, pressed a little, and still after about 0.2 s. It turns on through the farthest point, so nothing stands still there
- **each sign has its own way:** the star turns most and its points melt, the dumbbell is heavier and its weights slide together on the bar, the calendar draws in its rings and its page closes the window, the moon fills like a real moon. Numbers for each in the table `BAND`
- three checkers (physics, looks, breaking it) and a verifier went through it frame by frame, all their faults are fixed; not yet tried on a real phone
- the signs are sized to look equally big next to the bell (calendar 78 %, moon 86 %), 24 px
- the shapes are fields of distances to the edge (192 x 192 for each icon), mixed and drawn with a sharp edge: in Flutter a fragment shader or the same mixing on a small image

**Sleep achievements** are new: 7, 30, 100 and 365 good nights in a row on the own goal.

### 28. Not today: the person picks the day, the course adjusts
The owner on 2027-01-01, for a future update, no demo needed. Now `showCourseNo` (`lib/widgets/course_sheets.dart`) asks for a reason and `courseWait` (`lib/state/course_state.dart`) sets `due = courseFree`, the next free and rested day. The person cannot choose, and a day without free time is never possible, because `_planned` sends every day through `_freeFrom`.

**Wanted**
- "Not today" opens the week: a dumbbell on days with a workout, free days can be told from days that are not free (from `freeWeek`)
- **any** day can be tapped, also one that is not free
- a free day: the app takes the best time of that day by itself (`freeWeek.best`, as `courseMinute` does today)
- a day that is not free: the workout is simply postponed to it, **without a time**. The person trains whenever it suits. The reminder of that day must not invent a time
- **as little change as possible:** only this workout moves, the rest of the schedule stays. Only if the next planned day comes too close, that one may move, and never the free times themselves
- training anyway on the old day is always possible and counts as normal

**Then the course thinks along**
- after a workout it looks at what was really done (`_tiredAt`, `_restedFrom` already do this for the muscles). Little done: the next planned day stays. Much done and the muscles still tired: it recommends a better day, or other muscles on that day
- it **recommends**, it never forbids and never says that someone trains too much
- the move can be undone in the pop-up and in History

**Example:** free on Tuesday and Thursday. It is Tuesday and the person taps Not today. Thursday: moved there, at the best free time. Wednesday, not free: moved there, no time. If the workout is done on Tuesday after all, what was done decides whether Thursday is still recommended.

**To think of while building:** a new saved field for the chosen day (old backups without it must load; never change what `due` means), a chosen day wins over `_freeFrom` and `_restedFrom`, a chosen day that has passed falls back to today's rule, the day after midnight, and the tests with many weeks of `test/` with moved days. The reasons of today (tired, no time, sick) go: "I'm sick" is a key of its own (item 14).

### 29. Maybe: another workout right after?
An idea of the owner on 2027-01-01 for later, not decided. Somebody who has finished a workout can start the next one at once, and the app says nothing about it. Wanted one day: after a workout it says what fits now, from what was really done (which muscles are still fresh, or that a break is better). It recommends, the person decides, and it never says that someone trains too much. Hard part: workouts differ a lot, so it needs the tiredness of each muscle (`_tiredBy` in `lib/state/course_state.dart`), not a number of workouts.
*Open: does a second workout on the same day count for the level?*

### 30. A much better course
The owner said yes on 2027-01-01, **later, once the demo is in the app on every page**. Everything they said about the course is kept in [`COURSE_FEEDBACK.md`](COURSE_FEEDBACK.md), add the later rounds there. In short: it starts too easy (gym, Hard, and still 7 wall push-ups in 3 minutes, "Too easy" answered 17 times in a row), the first month is the same five moves, dumbbells and the gym come in late, progress can stop at 15 reps, and the end of a workout shows nothing.

- one question in the setup: do you already train? The course starts at that level, and a person can start from a later step
- "Too easy" jumps several steps, not one
- different workouts take turns from week 2, with shoulders and arms in the first month
- it uses the weights a person has from the first day
- **pick your favourite muscles** (the owner likes it): the course gives a bit more of them
- it never gets stuck: more reps, another exercise or more weight always follows
- the end shows time, sets, and what got better
- good for every age. Finished only when test people of all ages would keep using it: beginners, teens, people over 60, people of the gym

### 31. How the demo gets into the real app, and how it is checked
The owner on 2027-01-01: with agents, the same way as 1.2.0, but for every part of the app.
1. The app is split into parts: every page, every animation, pop-ups and bell, sounds, vibrations. Each part has its own agent.
2. Each agent has its own judge and its own verifier.
3. Then all of them go through the whole app together. At most three rounds for each part, see [`plans/1.2.1-workflow.md`](plans/1.2.1-workflow.md).
4. Finished when it looks, moves and sounds exactly like the demo (`docs/demo/`) or better: compared page by page and frame by frame, without stutters, also on a slow phone. Every button really works, and the pages that are not in the demo match it too.
5. **No old fault comes back** (the owner on 2027-01-01). The new look is built on top of the finished 1.2.0, never on an older state. What the app calculates and saves is not rewritten, only the pages change. Every test that came with a fix stays and must pass after each part. At the end test people use the whole app again, and every fault of `docs/QA_PEOPLE.md` is tried once more on the new pages.
6. **The app decides, not the demo** (the owner on 2027-01-02): nothing of the real app gets lost because the demo does not show it. Before building, both are compared page by page, setting by setting. Only what the owner said to remove goes away.

### 32. The owner's picks from the ideas of the test people
The owner on 2027-01-02, after the slides with ten ideas. **Yes, but not yet:** first comes their long report about the demo. Each one goes into the demo first.

- **Start at your own level** (slide 1): in the introduction. New, Sometimes or Often, and the first workout fits.
- **Favourite muscles** (2): the course gives them a bit more. Belongs to 30.
- **How much time today** (4): 5, 10, 15 or 30 minutes. "You have to account for time to body workout: how much strength can we really get going within that much time?" So it does not just cut the list: it picks what gives the most strength in those minutes.
- **Go easy on** knees, back, shoulders ... (6): "actually really good". The course swaps the hard moves.
- **What got better** (7): one page that shows it.
- **Welcome back** (9): lighter after a long break. **How many levels one goes back depends on how many workouts were missed** (the owner on 2027-01-02), no fixed 20 steps any more. The rule in the demo: the first week costs nothing. After it, every level's worth of missed planned workouts is one level back. With 3 workouts a week and 4 for a level: 5 weeks away is 3 levels, 3 months is 9. Never below level 1, and "As before" brings everything back. This replaces the fixed steps of `missed()` in `lib/services/course.dart`.
- **Everyday food** (10): burrito, burger, pizza, and an own dish stays one line. Only as long as it stays simple.

**Taken out by the owner on 2027-01-02, do not suggest again:** "Beat last time" (3), "Pick a plan in one look" (8) and the smaller wishes of the test people, except the run without an end, which became Endless mode (33).

### 33. A timer for one exercise, and Endless mode
Both are the owner's own ideas of 2027-01-02, for after the report about the demo.

- **A timer for one exercise:** pick an exercise, for example Plank, and its own timer runs. It keeps the record of each exercise, so one can beat it. Belongs to "What got better" (32).
- **Endless mode:** as much as you can, at a proper pace, without an end. Stop whenever you are tired and pick why. It goes into the History, with the time, and the longest time is a record to beat.

### 34. Later
- **Your plan and your course together on Home** (slide 5): both stand on Home and the person picks. The owner finds it worth thinking about, but it changes the look a lot.
- **A shopping list with the code scanner** (the owner's idea on 2027-01-02).

### 35. Weights: look at all of it again, together with the owner
The owner on 2027-01-02: everything about weights gets reviewed again. While using the app they could not really pick their own options at one place (they do not remember where): change the weight, change the dumbbells and so on, depending on the exercise. **They will say more. Do not decide or build anything here before that.**

*Open, belongs to it:* a heavy day and a light day with the same exercise and the same reps (5 x 100 kg and 5 x 60 kg) share one weight now, so the light day is asked for 100 kg. Claude's advice: a light day keeps its own weight.

## Ideas from the long coach test (by Claude, not asked for)

They came up while testing the course and were left out, because they are new functions or need a decision.

- **Pull without any thing:** someone without band, bar, table or towel has only easy moves for the back. A heavy table is on the list now, a heavy sofa could follow.
- **Machines from the first day** in a gym, for people who feel unsafe with body-weight moves.
- **Three split days** (upper, lower, upper) between 2 and 4 days, for people whose free days lie next to each other.
- **Ask once for a known weight** when someone already lifts, so that the first weeks are not too light.
- **"I feel sick or dizzy"** as an answer inside a workout.
- **One answer for each move** instead of one for the whole workout. Belongs to item 18.
- **Own push-ups or squats** count for the same main move of the course.
- **Two exercises for different muscles in turns,** so that there is less waiting in the gym.
- **What a rep and a set is,** behind a small question mark.
- **Health Connect** after "Delete everything" or an older backup: what should happen there?
- **Less battery:** the ring and the drawing slower in long planks and breaks; the running workout in its own small file.

## Old numbers

The numbers changed on 2026-12-31. Entries in `TIMELINE.md` and other documents from before mean the old ones.

| Old | Now |
|---|---|
| 1, 2, 22 | done (1.1.2 and 1.1.3) |
| 10 | 4 |
| 6 | 5 |
| 3 | 6 |
| 12 | 7 |
| 11 | 9 |
| 7 | 10 |
| 8 | 11 |
| 9 | 12 |
| 5, 13 | 13 |
| 23 | 14 |
| 4 | 15 |
| 18 | 16 |
| 19 | 17 |
| 14 | 18 |
| 16 | 19 |
| 17 | 20 |
| 15, 20, 21 | 21 |
