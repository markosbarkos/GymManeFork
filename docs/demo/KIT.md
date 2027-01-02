# How to build a page of the demo

The demo is one HTML page put together by `python3 build.py`. Nothing to install, no framework.

| Folder | What |
|---|---|
| `src/base` | the demo as the owner approved it: bell, pop-ups, sheets, Home, course, profile, bottom bar. Do not change it |
| `src/kit` | the parts every page is made of (this guide). Do not change it, write a wish instead |
| `src/areas/<unit>/` | one folder for each part of the app: `10-….js`, `20-….js`, and `….css` if really needed. Each folder is a scope of its own: names never clash with another folder, and everything of base and kit can be used |
| `src/data` | icons, `moves.json` (135 real exercises with steps), `foods.json` (129), `dishes.json` (59 recipes), `body.json` |
| `img/`, `sounds/` | pictures, the owner's sounds |

`python3 build.py out-<unit> only=<unit>` builds your folder alone into `out-<unit>/index.html`. `python3 build.py` builds all. It names icons that are missing and doors without a room.
Look at it: `node /opt/sdk/run5/tools/shot.js OUT.png "go:settings;click:General;wait:600;shot;scroll:400" 412 892 /opt/sdk/run5/demo/out-<unit>/index.html` (steps in the head of the file; prints script errors). `python3 /opt/sdk/run5/tools/sheetpic.py all.png:4 a.png b.png …` puts pictures side by side.
Icons: `python3 /opt/sdk/run5/tools/icon.py -l bell` lists, `icon.py bell-ringing-fill:ringing` adds one as `ic('ringing')`. Phosphor only: fill in a round spot, regular on keys.

## Pages and doors
```js
page('general', {
  t: 'General',                                   // title, or (args) => text
  keys: (p) => [topKey('find', 'Search', () => …)], // at most two, left of the bell
  make: (p, args) => [ …elements… ],               // what stands in it, 10 apart
  foot: (p) => keys([{ t: 'Save', main: 1, tap }]),// stays at the bottom
  ready(p, args) {}, seen(p) {}, left(p) {},       // opened, seen again after going back, closed
  stay: (p) => false,                              // true keeps it open when one goes back (then ask first)
});
go('general', args); back(); swapTo('other', args); // swapTo: in place of this page
p.again();                                          // builds the page anew and keeps the place (after a change)
door('sleep', (args) => drawer({ … }));             // a sheet or menu that other areas open: go('sleep') works for it too
```
Use the ids of `/opt/sdk/run5/map/INDEX.md`. `go('food')`, `go('course')`, `go('profile')` work too. A door into a page that another unit builds: just write `go('its-id')`. The bell is on every page by itself. No bottom bar on these pages. Back also works by pulling from the left edge.

## Parts (all give back elements)
| Call | What |
|---|---|
| `row({i, c, img, t, l, v, tap, go, args, hold, end, cls})` | a row. `i` icon and `c` its colour, or `img` a picture (`cls:'fd'` for food), `t` title, `l` small line, `v` value at the right |
| `group('Title', [rows], right)` · `pile([rows])` · `lab('Title')` | rows joined to one block, 4 apart |
| `flick({i, c, t, at, f})` | switch |
| `pickRow({i, c, t, list:[{k, t, l}], at, f})` | a value with a sheet to change it |
| `oneOf(list, at, f)` · `tick2({…row, at, f})` | one of several rows · rows one can tick |
| `choice(['Week','Month'], at, f)` | 2 to 4 short words in one line, white field glides |
| `chips([...], at, f, several)` | filters to scroll sideways. `several` true: more than one, false: can be switched off |
| `keys([{t, i, main, tap, grow, off, label}], high)` | joined keys. `main` is the white one: one on a page |
| `tiles([{i, t, c, tap}])` | big joined tiles |
| `stepper({at, min, max, step, show, f})` · `ruler({at, min, max, step, big, unit, show, f})` · `wheels([{list, at, unit}], (i, col) => …)` | numbers, weights, times |
| `field({t, v, ph, unit, kind, lines, f, done})` · `search(ph, f)` | typing |
| `fold(row, [elements], open)` | opens in place |
| `box({c, s, t, l, end, tap}, [elements])` | big quiet card, tinted by `c`. At most one or two on a page |
| `facts([['12','sets', {tap}], …])` | numbers side by side |
| `chart({kind, xs, labels, show, goal, c, high, from, to, f})` | 'bars', 'line', 'area', 'dots', 'range'. The finger reads it |
| `ringy({q, c, s, w, mid})` · `meter(q, c)` | ring and bar that fill |
| `bodyMap({heat, paint, tap, side, high, ramp, picked})` | the real body, every muscle. `.put(heat)` changes it, `.pick([…])` marks |
| `swipe(row, f, 'Remove')` · `sortable(pile, f)` with `end: grip` | push a row away · carry rows |
| `empty1(icon, title, line, {t, tap})` | nothing here yet |
| `pic(name, h)` · `liveOf(id)` | a picture · the moving drawing of an exercise (only the ids in `LIVE`) |
| `drawer({t, right, make: (s) => […], foot, left})` | sheet. Opened from a sheet it turns into the next one |
| `menu([{i, c, t, tap, bad}])` · `ask({t, l, yes, bad, f})` | three dots · a question before something that can't be undone |
| `tell(i, c, 'Title', 'line', undo, redo)` · `say({...})` | pop-up. With `undo` it gets an Undo key and a line in History. This is how every change answers |
| `note(i, c, t, l, undo, redo)` | only a line in History |
| `buzz('Tick'/'Tap'/'Landing'/'Set done'/'Finish'/'Problem')` · `sound('set_done'…)` | the parts above do this by themselves |
| `Spring`, `body`, `wake`, `after`, `finger`, `arrive`, `bump`, `roller`, `glider` | the physics of the base, for something of your own. Look at how base and kit use them |
| `MOVES`, `moveOf(name)`, `FOODS`, `foodOf(id)`, `DISHES`, `MUSCLE` | real data |
| `me`, `lbs(135)`, `hear1('unit', f)`, `news1('unit')` | the person: read and change `me`, weights always through `lbs()` |
| `G1 B1 O1 Y1 A1 V1 R1 W1` | colours: green training · blue moved, breaks, time · orange food, poor sleep · yellow okay · amber photo, achievement · purple sleep · red problem, sick, heart · white neutral |

Text typed into `t`/`l` is HTML: escape what a person types.

## The look (the owner's standard, never break it)
1. **The structure of the real app stays:** every page, menu, setting, button and feature of the map is there and works, at the same place in the order of importance. What belongs together is joined. Nothing is left out to look tidy: put it one tap away.
2. **Almost no explaining text.** A page must be understood by looking. No sentences under titles, no tips, no subtitles that say what the title says. Words: short, modern, everyday. A number says more than a sentence.
3. **Dark, quiet, big and round.** Background and cards as in the base. One white key for the main thing. One colour for one meaning. Nothing glows, no gradients for show, no borders around cards, no dividers, no badges, no emoji.
4. **Joined keys:** 4 apart, round outer corners, 12 inside. Done by the kit.
5. **Movement is physics.** Springs, one value from start to end, can be caught and turned at any time, no easing curves, nothing jumps or is swapped in view, nothing freezes, nothing starts twice. What changes flows: a number rolls, a bar grows, a colour flows. Never CSS `animation` or `transition` for things that move. "This is an app, not a video game": no confetti, no flashing.
6. **A tap always works at once** and always does something. Every change answers by moving, and by a pop-up with Undo where one could regret it. Ask (`ask`) only before something that can't come back.
7. **Look at the whole phone at real size first** (412 wide), then close up. Nothing may be cut off, overlap, or stand in two lines where one fits. Also check 360 x 740.
8. Refused before, never again: pages full of text, a list of ten switches without groups, glowing things, big bright fields, pop-ups nobody asked for, flat lifeless pages without movement, things twice on one page, tiny grey text, "medal" looks, anything that tells the person they train too much, anything with other people.
9. Comments in the code: short, only where something is not obvious. Names of things simple. Keep the code compact and readable: others will change it.

## One person, one set of numbers
Alex (`me`): 28, 5′10″, 176 lb, goal 170 lb. Trains since 8 months, course level 29 with 3 of 4 workouts done, 115 workouts, 6 in a row, free Mon, Wed, Fri evening at 6 PM. Home with a mat, a pull-up bar, a bench and two dumbbells (20 lb); also goes to a gym. lb, inches, 12 h clock. Xiaomi band connected, last data 12 min ago. Last night 7 h 48 min, resting heart rate 58, stress low (words: Low, Medium, High), 6,240 steps. Food: 820 of 2,400 kcal. Today is the real day of the computer (`dateOf(0)`), dates are counted from it.

## Decided by the lead
- The tab and the page are called **Food**. Sleep goal 6 to 14 h. Health: Overall, then Sleep and Muscles, then the rest.
- **Achievements stand only in the profile** (`go('profile')`). The old sheet is not built again.
- Change the day has three ways: Go easy, Not today, I'm sick. "A few more hours" stands as a key in the sheet of Not today. "A little harder" stands as Easy, Normal, Harder on top of the list of today's exercises.
- No pop-up during a workout: what the app says there stands on the page for a moment.
- Dialogs of the app become small sheets. Windows that belong to the phone (camera, files, share, date, Bluetooth, Xiaomi's page) get one simple stand-in sheet that says which window opens and gives the result.
- **Pop-ups are only as wide as what stands in them, always exactly in the middle** (the owner, 2027-01-01). `say` and `tell` do it by themselves: never set a width, never fill a line to make it longer. Short words, no empty space.
- **Whatever comes near the bell keeps the small dark gap** (the owner, twice): always 2 px, the same width in every frame, from the first touch until the dot rests. Never wider while something moves, never fading away at the end. It is drawn in one place only (`gap` in `30-messages.js`): never draw a dark edge of your own as well. Measured with `/tmp/claude-0/s/111928740628/scratchpad/gapw.js KEY from to step`.
- **The colour of the dot only changes when something new waits behind the bell, and then it stays** until it was seen. It never changes for a second and back. A problem (`f: 'Problem'`) always waits there, red, with a line in the list; `bell: 0` for one that is over at once, like a picture without a code. A small message (Saved, Copied, Undo) takes the colour of the dot as it goes in, and without a dot it goes in and shrinks to nothing.
- **Living icons** (`36-living-icons.js`, `sign: 'wifi'` in `say`): the "!" of No internet turns into Wi-Fi waves that search and are crossed out. The other messages get theirs from the unit `messages`. Do not make your own, only tell in your wishes file which message needs one.
- No sounds of your own. More sounds come later, from the owner.
- **Parts that are finished** stand in `src/areas/`: settings-a, workout-a, custom-a, progress-a, exercises, food-a. What they give and ask for stands in `/opt/sdk/run5/wishes/<unit>.md`: read all six before you build, use their doors and data (`me.own`, `me.log`, `me.food`, `me.fav`, `me.notes`, `me.place`), never build the same thing twice. Look at their pages: yours must feel like the same app.
- Since then repaired in the kit: `go` ignores the second tap of a double tap · `swapTo` changes the way back at once · `sortable` follows the finger and rolls the page · `roller` and `stepper` never pile up numbers · `keys` and `ask` know `bad` (red key) · `field` handles Enter · `ruler` has straight marks for every `min` · sheets keep their keys on low phones · long names in pop-ups end with … before the Undo key. Do not build these again.
- **Picked things:** tiles and rows of which one or several are picked are green (`pick1`), a `choice` and `chips` are white.
- **Every class name in your CSS starts with two letters of your unit** (`hb-`, `wb-` …): all folders share one page. Never style `.bx`, `.mtr`, `.row` and other classes of the kit from your folder without your own class in front.
- `window.__stage(host).play().show(id, 0)` moves the drawing of every exercise (workout-a). Use it on big drawings, `pic` and still pictures in lists.
- **Dark only** (the owner, newest word, counts more than the map): there is no light look any more. No choice Dark or Light, no light theme, nothing about it in search or help.
- Nothing of docs about widgets, accounts, ads. Nothing with other people.

## The owner's review of 2027-01-02 (newest word: where it differs from anything above, the review wins)
The whole text: `/opt/sdk/run5/report/REPORT.txt`. What holds for every page:
1. **Everybody must see what a control does before they tap it.** Its name says the thing, what is on now is always visible, and what a tap will do is never the only thing written there.
2. **One short line of explanation is wanted now** where a setting would otherwise be guessed: directly under the setting, one line, two at most, everyday words. Still no paragraphs, no tips, nothing that only repeats the title.
3. **Questioned is not removed.** "Explain", "clarify", "review": make it understandable. Take something out only where the review says remove.
4. Few colons in the words of the app. Write "Rest between sets, 30 seconds" and not "Rest: 30 s".
5. Buttons rather square with round corners (as the kit draws them); rounder only where it fits. The check mark on schedule, place and equipment pages stands beside the word "Apply".
6. Every tap answers in view. When the change happens outside of what one sees, bring it into view.
7. Edges: nothing looks cut, also at rest and not only while it is pressed. Everything that scrolls sideways can be scrolled to its very end.
8. What the real app does is the truth. Look it up (`docs/FEATURE_REFERENCE.md` and `lib/` in `/home/user/wt5/base`, read only) before you explain a rule, and never invent one.
9. Smooth like iOS: springs, calm for what happens often, and only a once in a lifetime moment may be big.
10. A tap on Undo always answers (`tickOff` in `34-popup.js`): the key closes to a green round one, a check draws itself, the words become "Undone", then the message flows into the bell. It comes by itself for every message with `act: 'Undo'`.

## The owner's second report (2027-01-02, newest word)
The whole text: `/opt/sdk/run5/report/REPORT2.txt`. It was written on a demo that is a few hours older, so check every point in the newest version first. What holds for every page:
1. "Remove" in it means: take it off this screen, never delete stored data or the thing behind it.
2. Every pop-up that says something worked shows the icon of ITS thing (fork and knife, dumbbell, stopwatch, calendar ...), and a small check draws itself in its lower right corner, completely, and stays until the message leaves. Warnings, problems and plain news look different and have no check.
3. A pop-up can have a second key beside Undo: `say({ act: 'Undo', do: f, also: { t: 'Open', do: g } })`.
4. A number never stands alone: it has its unit, and the time it covers.
5. Seconds are written out where they could be taken for repetitions: "3 sets of 30 seconds".
6. After a workout one is back on the page one came from.
7. No new features. What would be one goes to the owner as a question.

## New shared parts (2027-01-02)
`78-flow.js` in workout-b: the picture that travels from a tile into its page, keys that glide, big times whose digits never move sideways (used by timer, Endless, workout). `bandArt(h)` the drawn fitness band. `say({ ok: false })` takes the corner check away. `TRY.back.push(f)` for a layer the Back key beside the phone must close. `dayFrom` when the day begins (Auto). `me.suits(id)` how an exercise is counted and which settings make sense. `endLow()` ends a paused workout from the bar. Gone: me.weekGoalStreak, me.mode, the page performance.
