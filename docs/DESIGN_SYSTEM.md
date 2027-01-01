# Design system

> Updated by Claude (QA audit) on 2026-12-31 for the update after 1.1.3 (Custom workouts, sections 4, 5 and 10).
> Every value below was read from the source file named next to it. If the code and this file ever disagree, the code shows what is live and this file must be corrected in the same change.

Read this before you change anything that a person can see. **Section 1a is the standard for everything new.**

## 1. The rules that come first

Home keeps the existing scrollable layout. `HomeScreen` takes the larger of 330 logical pixels and the scaled value of 300 as the minimum card height. At 200% requested system text the app caps the system factor at 1.15. Large in-app text multiplies it by 1.12. Test both settings together with a long next routine. `TodayCard` exposes the whole body map as a single button named for its destination. See QA-059 and `test/new_look_test.dart`.

These come from the owner of the fork. They are **mandatory**. The section "How to tell a rule from a habit" at the end explains what is optional.

1. **Match the style that is already there, exactly.** New screens must look as if they were always part of the app. Never bring in a second design language.
2. **The workout page is the reference look.** It is `lib/screens/guide_screen.dart`: minimal, Material You in spirit, one big rounded card in one quiet tint, one clear thing to do, large rounded buttons at the bottom, very few words. The owner calls it the standard for all future updates.
3. **Very few words.** Short labels. One or two short sentences at most where something really needs explaining. No essays, no tips, no long settings pages. Put an explanation behind a small question mark.
4. **Never trim, crop, shrink, restyle or replace the app's pictures** (food photos, plates, shaker, body maps) or their interactive views. New pictures copy the same cut-out style.
5. **Exercise drawings are white line art only.** The 3D body behind them must never be visible. No shading, no fill, no 3D look. See section 9.
6. **Do not remove features or options to make a page simpler.** Move them one tap away instead (three dots, "More options", a sheet).
7. **No home screen widgets.** They were removed for good. Do not add, plan or suggest them.
8. **Medical words are used properly** ("REM sleep", never "dreams"), and health numbers are real or the app says that they are not there. A guess that is not a health reading gets a `≈` in front (for example burned calories from an estimate).
9. **English only**, all texts through `lib/l10n/app_en.arb`.
10. **Demos are only a guide.** If the owner shows a demo or a picture, copy its structure and feel, not its animations or its missing features. **One exception: [`docs/demo/`](demo/README.md).** That one is the measure, its movement too.

## 1a. The standard (the owner, 2027-01-01)

The demo in [`docs/demo/`](demo/README.md) is the standard for the look, the icons and the movement of the whole app. High priority. It is not built yet: sections 3 to 13 describe the app as it is today. What is built from now on follows this section, and the old parts are changed to it step by step (NEXT_UPDATES items 2, 3, 15 and 24).

**Joined keys.** Keys that belong together stand 4 apart and look like one piece that was cut: the two outer ends are round, every inner corner is 12.

| Where | Outer corner | Height |
|---|---|---|
| list, **play**, calendar on the card of Home | 35 | 70 |
| Your course, Custom workouts | 30 | 66 |
| bottom bar, four blocks in a dark panel (`#202826`, corner 36) | 28 | 64 |
| two keys at the end of a sheet (Undo, Keep it) | 30 | 60 |
| two big tiles (Create custom, Generate with AI) | 34 | 128 |
| Clear all, History in the head of the bell's sheet | 23 | 46 |

Block `#38413C`, the main or picked one white with dark ink. Lists are the same thing standing up: rows 4 apart, 30 at the top and bottom of the group, 12 in between.

**Left alone on purpose:** the bell, Settings and the streak key at the top right stay without a block, so that there is some difference (the owner).

**Icons.** The ones of the demo are the standard: Phosphor, `Regular` in bars and on keys, `Fill` in a round spot of the same colour at 18 % in rows and messages, `Bold` for small marks. One colour for one meaning: green course and training, orange poor sleep and food, yellow okay sleep, purple good sleep, red problem and sick, blue moved and breaks, amber photo.

**Change the day** has exactly three ways: Go easy, Not today, I'm sick. Keep them.

**Movement.** What drops in ends softly with a small bounce. What slides glides and never squashes. Words and icons never shift when something passes over them. One value drives a movement from start to end: nothing starts in the middle of it, nothing is swapped, nothing is created at the start. An overshoot always follows the direction of the movement. Every animation has to pass the checker.

**Nothing waits.** A tap always works at once, also while something moves or a message is there. A message and a tap never get in each other's way. Nothing vanishes in view: what goes away flows into something, moves out of the page, or slides behind something else.

## 2. Where the design lives

| What | File |
|---|---|
| Colours of the three themes (`GymColors`, read with `context.gc`) | `lib/theme/app_colors.dart` |
| Theme data and the three text styles `AppTheme.d`, `.f`, `.s` | `lib/theme/app_theme.dart` |
| Bright tones (`Tone`), recovery colours (`restColor`, `readyMuscle`) | `lib/widgets/tones.dart` |
| The new look: `Place` colours and big rounded parts | `lib/widgets/look_kit.dart` |
| Shared parts used everywhere: sheets, rows, switches, buttons, titles | `lib/widgets/ui_kit.dart` |
| Sheets, dialogs, glass, edge blur, the page that steps back behind a sheet | `lib/widgets/glass.dart` |
| Rounded list rows with a coloured icon (`LineTile`, `NavTile`) | `lib/widgets/line_tile.dart` |
| Workout rings, phase colours, level colours | `lib/widgets/guide_kit.dart` |
| Page entrance (`RiseScope`, `Rise`) and rolling numbers (`RollIn`, `RollingText`) | `lib/widgets/entrance.dart`, `lib/widgets/rolling_text.dart` |
| Toast from the top edge (`showNotchToast`) | `lib/widgets/liquid_notch.dart` |
| Body maps and their heat colours | `lib/widgets/body_map.dart`, `lib/catalog/body_svg.dart`, `lib/catalog/body_svg_female.dart` |
| Exercise drawings | `lib/figure/`, `lib/widgets/figure_view.dart`, `lib/widgets/exercise_art.dart`, `lib/widgets/guide_art.dart` |
| Food photos, plates, vessels, rings of the food pages | `lib/widgets/nutrition_art.dart` |
| Sleep graph and day graphs | `lib/widgets/sleep_graph.dart`, `lib/widgets/day_graph.dart` |
| Bottom bar, page transitions, bar over the page when scrolled | `lib/app/app_shell.dart` |
| Desktop (web only) widths and card columns | `lib/app/desktop.dart` |

## 3. Colour

### 3.1 Base colours (`GymColors`)

Read them with `context.gc.<name>`. Never write the hex value in a screen.

| Name | Dark | Amoled | Light | Used for |
|---|---|---|---|---|
| `bg` | `#0A0A0A` | `#000000` | `#F7F4F0` | page |
| `pageBg` | `#0A0908` | `#000000` | `#FFFEFD` | behind everything |
| `bgRaised` | `#1C1C1C` | `#111111` | `#FFFFFF` | cards, sheets |
| `bgRaised2` | `#2B2B2B` | `#1E1E1E` | `#ECE8E3` | a surface on a card, tracks, circles |
| `border` | `#3E3E3E` | `#2E2E2E` | `#E0DBD5` | thin borders and dividers |
| `navBg` | `#0A0A0A` at 85% | `#000000` at 90% | `#FFFEFD` at 95% | bars |
| `text` | `#FFFFFF` | `#FFFFFF` | `#1A1713` | main text |
| `textSecondary` | `#9A9A9A` | `#9A9A9A` | `#5F574F` | second line |
| `textTertiary` | `#848484` | `#848484` | `#746C64` | hints, idle icons. The darkest grey that can still be read on a card (4.5 : 1), do not go darker |
| `ember` | `#FFFFFF` | `#FFFFFF` | `#1A1713` | the main button and the picked state |
| `onEmber` | `#0A0A0A` | `#000000` | `#FFFFFF` | text on `ember` |
| `emberDeep` | `#D0D0D0` | `#D0D0D0` | `#000000` | pressed `ember` |
| `emberSoft` | white at 10% | white at 10% | `#1A1713` at 7% | soft wash |
| `emberShadow` | black at 50% | black at 50% | `#1A1713` at 12% | shadows |
| `accent` | `#3DDC84` | `#3DDC84` | `#14804A` | links, active marks |
| `accentSoft` | accent at 16% | accent at 16% | accent at 12% | highlight fill |
| `brass` | `#8FCBA6` | `#8FCBA6` | `#4F7D63` | quiet green |
| `sage` / `sageSoft` | `#8FA377` / 16% | same | `#3D7A52` / 12% | good zone |
| `mutedFill` | `#2A2A2A` | `#1A1A1A` | `#E9E4DE` | muted fill |
| `heatEmpty` | `#242424` | `#161616` | `#E7E2DC` | empty heat cell |
| `info` | `#7FA8C9` | `#7FA8C9` | `#3268A0` | calm zone |
| `warn` | `#E0B15A` | `#E0B15A` | `#9A6A12` | watch zone |
| `danger` | `#E5674C` | `#E5674C` | `#C0392B` | alert zone, delete |

Careful with the names: `ember` is **not** orange any more. It is the strongest neutral (white in the dark, near black in the light). The orange heat colours are in section 3.5.

### 3.2 One colour for each place (`Place`, `lib/widgets/look_kit.dart`)

The new look gives each part of the app one tint. A page or a sheet uses exactly one.

| Place | For | Tone dark / light | Ink dark / light | Card dark / light | Sheet, soft, pill (dark) |
|---|---|---|---|---|---|
| `train` | Home, exercises, workouts, course, progress, settings | `#3DDC84` / `#22B866` | `#3DDC84` / `#137C48` | `#1A211D` / `#E2F3E9` | `#262D29`, `#2F3532`, `#3B443F` |
| `sleep` | sleep | `#FFD24A` / `#F0B400` | `#FFD24A` / `#8A6100` | `#23211A` / `#FAF0D4` | `#2E2A22`, `#36322A`, `#474136` |
| `heart` | heart rate, resting heart rate, blood pressure | `#E8A98B` / `#D0693C` | `#E8A98B` / `#9E4E27` | `#241F1C` / `#F8E6DD` | `#2F2925`, `#37302C`, `#483F3A` |
| `calm` | stress, blood oxygen, HRV, breathing rate, temperature | `#61C7FF` / `#35A8E8` | `#61C7FF` / `#15699A` | `#192129` / `#E0EEF7` | `#242D33`, `#2C353C`, `#3A464F` |
| `food` | food, burned calories | `#FF9E6B` / `#E8752F` | `#FF9E6B` / `#A84A12` | `#251F1A` / `#FBE8DA` | `#302821`, `#392F27`, `#4A3E34` |

- `tone` fills shapes and picked tiles, `ink` is for coloured text, `card` is the big card behind a page.
- QA-054 changed only the light training ink. On `#E2F3E9` the old green measured 4.32 to 1 and the new green measures 4.55 to 1. The general accent and `goodInk` stay as before. For phase cards `phaseLook` now uses `Place.train` during work, `Place.calm` at rest and `Place.sleep` otherwise. Recheck each actual background when changing a tint.
- `placeOf(HealthMetric)` picks the place for a health value. `null` means `train`.
- Wrap a page in `PlaceTheme(Place.x, child: …)`. Every sheet opened from inside takes the same tint by itself (`showAppSheet` reads it), or pass `place:`.
- In a light theme the sheet colours are mixed from white, the card and the tone. In Amoled the dark sheet colours are mixed 40% with black.
- Text on a filled tone uses `kOnTone` (`#07140C`).
- `softFill(gc)` is the quiet fill for buttons and tiles on a tinted card: the text colour at 9% (dark) or 7% (light).

### 3.3 Bright tones (`Tone`, `lib/widgets/tones.dart`)

For icons and small marks in lists. Dark / light: green `#3DDC84` / `#1FA35C`, orange `#FF763B` / `#E2571E`, yellow `#FFD24A` / `#DB9400`, gold `#FFB938` / `#C97F00`, blue `#61C7FF` / `#1F86C4`, pink `#FF5A6E` / `#D93A50`, rose `#FF8FA8` / `#D8517A`, peach `#FF9E6B` / `#D25F26`.

`goodInk` is `#3DDC84` / `#14804A`.

### 3.4 Workout phases and levels (`lib/widgets/guide_kit.dart`)

| Phase | Ring dark / light | Card behind dark / light |
|---|---|---|
| Work | `#3DDC84` / `#22B866` | `#1A211D` / `#E2F3E9` |
| Rest | `#61C7FF` / `#35A8E8` | `#192129` / `#E0EEF7` |
| Ready, switch sides, new move, "Ready?" | `#FFD24A` / `#F0B400` | `#23211A` / `#FAF0D4` |

Levels: Easy leaf green, Medium fire orange, Hard lightning yellow (`levelIcons`, `levelColor`). The weight chip icon is orange `#FF763B` / `#E2571E`.

### 3.5 Body maps, recovery and sleep

- **Heat on a body map** (`heatRamp`, `lib/widgets/body_map.dart`), four steps from little to most. Default tone `ember`: dark `#7A4028`, `#B4632C`, `#E38B3A`, `#FFC168`; light `#D9B48A`, `#C07A3C`, `#9E4A24`, `#6E2A16`. The person can also pick `green`, `blue` or `mono`. A muscle that is not used is `idleMuscle` (`bgRaised2` mixed 32% with `textSecondary`).
- **Muscle map of one exercise:** Most, Some and A little use the same ramp. "A little" only exists where a study measured it (`docs/muscle-studies.md`).
- **Recovery** (`restColor`): from red through orange to yellow while a muscle rests (dark `#FF4B4B`, `#FF7A3D`, `#FFB938`, `#FFE04A`), and green when it is ready (`readyMuscle`, `#2FA866` / `#43B377`).
- **Sleep stages** (`sleepStageColor`): deep `#4A50F0` / `#2228B6`, light `#3986F6`, REM `#61C7FF`, awake `#FF763B`, naps `#7D6FDB`. In the graph, stages fade into each other only where two neighbours touch. A stage block itself keeps its own colour.
- **Lines over the sleep graph** (`nightLineColor`): heart rate `#FF5959` / `#E5383B`, blood oxygen `#09D2DF` / `#00A3B4`, stress `#FFD24A` / `#DB9400`.
- **Zones** of a health value (`zoneColor`): good `sage`, calm `info`, watch `warn`, alert `danger`.

### 3.6 Themes

`fit.themePref` is `system`, `dark` (default), `amoled` or `light`. Every screen must work in all of them. Check dark **and** light before you call a visual change done.

## 4. Typography

The only font is **Nunito** (bundled in `assets/fonts/`: 400, 500, 600, 700, 800, 900 and two italics). Use the helpers, never `TextStyle(fontFamily: …)`:

| Helper | Line height | Default weight | Use |
|---|---|---|---|
| `AppTheme.f(size)` | 1.15 | 700 | nearly everything |
| `AppTheme.d(size)` | 1.0 | 700 | big numbers and older headings |
| `AppTheme.s(size)` | 1.35 | 400 | longer running text in older pages |

Text levels of the new look:

| Level | Size, weight, height | Part |
|---|---|---|
| Page title of a tab | 30, 800, 38/30 | `BigTitle` in `TabHead` |
| Title on the big card | 27, then 23, 19, 17, 15 until it fits, 800, 32/27 | `LookTitle` |
| Coloured line under it | 16.5, 800, 23/16.5, `place.ink` | `CardHead`, guide header |
| Sheet title | 22, 800, 1.2 | `SheetTitle` |
| Line under a sheet title | 14.5, 700, 1.35, `textSecondary` | `SheetTitle` |
| Label of a way tile | 23, 800, 1.15, in two lines when narrow | `WayTile` |
| Tile or choice label | 17 to 18.5, 800 | `PickTile`, `BigChoice` |
| Row label | 17, 700 | `LookRow`, `TickRow` |
| Row in a list of options | 14.5, 600 (800 when picked), detail 12, 500 | `OptionGroup` |
| Row in a settings card | 14.5, 500, hint 11.5, 500 | `ToolRow` |
| Dock button | 19 main, 17 side, 800 | `DockKey` |
| Wide button | 15.5, 700, letter spacing 0.2 | `PrimaryButton` |
| Bottom bar label | 12.5, 700 (800 when picked) | `_NavBar` |
| Small heading in capitals | 10.5, 700, letter spacing 1.4, `textTertiary` | `SectionLabel`, `kickerStyle` |
| Number in the ring | 50 below 100 seconds, else 34; reps 46 or 34; 900 | `GuideRing`, `RepRing` |

- Numbers that change use tabular figures (`FontFeature.tabularFigures()`).
- Some older texts in the ARB are in capitals. Show them with `titleCase()` or `sentenceCase()` (`ui_kit.dart`), do not add new ones in capitals.
- Apostrophes in UI texts are curly (`’`).

**Fitting text.** A word must never break in the middle, spill over or be cut by "…" when it can be avoided:

- `FitText` shrinks one line. Safe everywhere, also inside `IntrinsicHeight`.
- `WholeWords` keeps up to three lines and shrinks only if one word is too wide. `NameFit` and `LookTitle` try a list of sizes. Both use `LayoutBuilder`, so they must not be inside `IntrinsicHeight` or `SliverFillRemaining(hasScrollBody: false)`.

## 5. Shape and size

| Shape | Radius |
|---|---|
| Big card of a page (`LookCard`, workout page, exercise page) | 42 |
| Sheet (`kSheetRadius`) | 38 |
| Bottom bar | 39 (height 78 / 2) |
| Way tile (`WayTile`) | 42 |
| Big choice tile (`PickTile`), a list of own workouts | 32 |
| Dock buttons, `NavTile`, desktop sheets and dialogs | 28 |
| Grouped rows (`OptionGroup`, `ToolGroup`, settings cards, `LineTile`) | 26 |
| `BigChoice` | 24 |
| `SoftCard`, `ToolRow`, small chips on the workout page | 22 |
| Icon squares inside rows | 18 (`LineTile`), 15 (`NavTile`) |
| Pills, switches, wide buttons, search | 100 |
| Progress bars | 3 (height 5 or 6) |

| Control | Size |
|---|---|
| Dock button | height 70, side button flex 10, main button flex 19, gap 8 |
| Top icon button (`TopKey`) | 46 × 46, icon 24 |
| Bottom bar | height 78, 12 from the sides and the bottom, picked pill 62 × 33 at 10 from the top, icon 24 |
| Bar for picked things (`PickBar`) | the same bar; Save and main key 54 high, main key 76 wide (62 below 350), X 48 |
| Wide button | height 52 |
| `GhostButton` | height 46 |
| Search field | height 48 |
| Switch (`TinySwitch`) | 44 × 26, knob 18 |
| Segmented control, new look (`LookSeg`) | height 60, inner edge 5 |
| Stepper, new look (`BigStepper`) | circles 46, or 58 when big |
| Row, new look | at least 60 high (`TickRow` 56, `OptionGroup` 50, `ToolRow` 56) |
| `PickTile` | at least 84 high, icon 38 |
| `WayTile` | 176 high, up to 420 on an empty page, icon 44 |
| `WorkoutRow` | at least 72 high, drawing 58, play key 46 |
| Workout ring | 122, 104 on screens narrower than 350, stroke 10/122 |
| Sheet handle | 40 × 4 |

Touch targets are at least 44 × 44.

## 6. Spacing

| Place | Padding |
|---|---|
| Tab pages on a phone (Home, Health, Food) | left and right 12, top 12, bottom 100 to 112 so the bar never covers content |
| Pages you open from a tab (Progress, Recovery, Your usual, Course) | 12, 8, 12, 40 |
| Pages that fill the screen (workout, exercise, today's workout, summary) | 12, 8, 12, 14 |
| Inside the big card | 10, 18 or 24, 10, 16; text starts another 14 further in |
| Sheet | sides 20, top 12, bottom 28 plus the safe area; 18 between handle and title |
| Desktop pages (web) | 32, 30, 32, 48 |

Usual gaps: 8 between tiles, 10 to 12 between cards, 14 between icon and label, 16 between a sheet title and its content, 22 before a new group.

Density: one main thing per screen. If a page needs scrolling before the main button is visible, it holds too much.

## 7. Depth

- Surfaces are flat. Depth comes from one step lighter (`bg` → `bgRaised` → `bgRaised2`), not from shadows.
- The only regular shadows are under the bottom bar (black at 40%, blur 28, offset (0, 10)) and under the small bar of a paused workout (black at 25%, blur 24, same offset). Rows lifted for sorting use `liftedRow`.
- Glass (`GlassSurface`): blur 22 (30 on the bottom bar), fill `bgRaised` at 66% dark / 74% light, a white gradient on top (7% / 30%) and a 0.8 white border (8% / 50%). In the dark bottom bar the fill is `#131313` at 72%.
- `EdgeBlur` softens content under the status bar and the bottom bar.
- When a sheet opens, the page behind shrinks to 92%, gets a 32 radius and a soft blur (`sheetRecede`). The barrier is black at 38% (dialogs 40%).
- Borders: only `SoftCard`, sheets (`border` at 60%) and "not reached yet" tiles have one. Do not add outlines as decoration.
- Dividers: 1 thick, inset 16, `border` at 60%, only inside grouped rows.

## 8. Icons

- **Phosphor icons** (`phosphoricons_flutter`). `Regular` for navigation and actions, `Fill` for picked states, coloured icons in rows and the play, pause and skip keys, `Bold` for small marks (carets, plus, minus, dots, question mark).
- Sizes: 24 to 25 in top bars and docks, 19 to 23 in rows, 14 to 17 for carets and small marks, 38 in big tiles.
- A few drawn icons live in `lib/widgets/svg_icon.dart` (`Ic`). Do not add more if Phosphor has one.
- Recovery: `thermometerHot` sauna, `snowflake` cold, `circleHalf` contrast, `wind` breathing. `Bold` in the tint of the place, never coloured pictures (the owner, 2026-12-31).
- One icon, one meaning. The caret points the way a tap goes. A question mark explains. Three dots hold everything that is not needed at first.

## 9. Pictures and drawings

**Exercise drawings.** One body with a real skeleton is posed for every moment and only its outlines and muscle lines are drawn, live, at the refresh rate of the screen. The data is in `assets/figure/` (`body.bin`, `gear.bin`, `moves.bin`), the painter in `lib/figure/figure_engine.dart`.

- White lines on the card in the dark, dark lines in the light theme. One line thickness for the whole picture: 0.41% of the shorter side, never thinner than 0.6 physical pixels.
- Repeated moves go there and back with a soft turn (`FigureMode.rep`), flowing ones loop (`loop`), holds stand still (`hold`).
- Speed follows the tempo of the exercise (`paceOf` in `lib/state/level_state.dart`), so the rep counter and the drawing agree.
- During a break the drawing is at 45% opacity.
- Rules for any new or changed drawing: joints stay inside human limits, contacts touch, hands grip what they hold, lines never tangle, the head and the working hands are visible, no 3D look.

**Body maps.** Front and back, male and female (`bodyArtFor`). They are interactive: tap a muscle to read about it, a small question mark explains the colours.

**Food pictures.** 561 cut-out photos in `assets/food/` (WebP, transparent), shown on plates or as stickers with a soft shadow (`FoodPlate`, `FoodSticker`, `PhotoVessel`). A new food needs a photo in the same clean cut-out style that really shows that food. `scripts/food_sticker.py` cuts one out.

**Colours of an achievement** come from the app's own drawings on a plain tile. No medals, no confetti, no pop-ups.

## 10. Components

Use these before you write a new one. New screens use the first table. The second table is the older kit: it is still right inside Settings and in long lists.

| New look (`look_kit.dart`) | What it is |
|---|---|
| `LookCard` | the one big tinted card of a page |
| `CardHead` | its title and coloured line |
| `TabHead`, `BigTitle`, `TopKey` | header of a tab page: title on the left, icon keys on the right |
| `Dock`, `DockKey` | the big buttons at the bottom of a card: side, **main**, side |
| `PickTile`, `TickRow` | one choice of a few, or several |
| `WayTile` | the one or two big ways a page offers, side by side. The first one is filled with the tone, the second has the colour of the card |
| `BigChoice` | an answer in a sheet ("Too easy", "Not yet") |
| `BigStepper` | minus, value, plus; hold to run |
| `LookSeg` | two or three options in one pill |
| `LookRow` | a label with a control on the right |
| `StepBars` | step counter of a setup |
| `SetupSteps` (`onboarding_screen.dart`) | a page with steps: back, "1 of 2", one question on one card, one main button. Introduction, "Create custom", "Generate with AI" |
| `ExercisePickList` (`exercise_picker.dart`) | search, muscles and list to pick exercises, in a sheet or on a page |
| `WorkoutRow` (`routine_folder.dart`) | an own workout: drawing, name, one play key |
| `StepLine` | a numbered step |
| `DoneCheck` | the check mark that draws itself |
| `PlaceTheme` | tints a page and its sheets |

| Shared (`ui_kit.dart`, `line_tile.dart`, `sheet_page.dart`) | What it is |
|---|---|
| `PickBar` in `BarSwitch`, on `BarGlass` (`pick_bar.dart`) | what the bottom bar turns into while several things are picked: how many, Save, the main key, X at the end. `BarSwitch` changes what is in the bar and ignores taps until the change is over; what goes keeps its last words and is not read aloud any more. A screen reader reads it from left to right. The small bar of a paused workout is hidden meanwhile |
| `AppSheet` with `SheetTitle` | the body of every sheet, opened with `showAppSheet` |
| `OptionGroup` with `OptionItem` | a list of actions or options |
| `LineTile`, `NavTile` | a row with a coloured icon, value and optional caret |
| `IconSquare` | the 46 square with a 25 icon of `NavTile`, also alone. `RecoveryIcon` and `RecoveryHead` (`recovery_kit.dart`) put it on the recovery page and at the top of its sheets |
| `evenSize` (`recovery_kit.dart`) | one letter size for labels side by side, so that a long one never shrinks alone |
| `ToolRow`, `ToolGroup`, `StepperControl`, `SegToggle`, `TinySwitch` | settings |
| `PrimaryButton`, `GhostButton`, `LinkButton`, `Pill` | buttons |
| `SearchField` | search |
| `SheetPage` | a full page with a title that shrinks into the bar (Settings pages, history) |
| `AskMark` | the small question mark that opens an explanation in place |
| `Pressable` | wrap anything that can be tapped, for the same press feeling |
| `SheetScroll` with `sheetPad` | the inside of a sheet. It scrolls when the sheet does not fit |
| `TallEnough`, `BottomColumn`, `ShrinkToFit` | full pages on low screens: scroll below a height, keep the lower part in place, or shrink |

Sheets, dialogs and messages:

- **Sheet:** `showAppSheet(context: …, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => AppSheet(children: […]))`. Every sheet has the small bar on top. It closes by swiping down, by tapping the bar, by tapping outside and with back.
- **Dialog:** `askConfirm`, `askText`, `askNumber` in `lib/widgets/dialogs.dart`. Only for things that can't be undone.
- **Message:** `showNotchToast(context, text, icon: …, accent: …)`. It stays for at least 2.2 seconds, longer for more words.
- **Not a pop-up:** anything the person did not ask for. No celebration pop-ups.

## 11. Motion

| Motion | Duration and curve |
|---|---|
| Press (`Pressable`) | to 96.5% in 90 ms (`easeOut`), back in 260 ms (`easeOutBack`); dock keys 94%, icon keys 90% |
| Page change | 380 ms, new page after 30% with `easeOutCubic`; tabs slide 26 sideways, opened pages rise 22 and settle from 103% |
| Cards of a page (`Rise`) | 560 ms `easeOutCubic`, start 40 ms plus 70 ms per card (at most 8), 22 up, from 97%; Home, Health and similar pages play it once a day |
| Segmented control | 280 to 320 ms `easeOutCubic` |
| Bottom bar to `PickBar` and back | 300 ms, the glass stays, only its content fades and moves a little |
| Switch | 420 ms, `Cubic(0.34, 1.36, 0.64, 1)` |
| Opening and closing parts | 180 to 260 ms `easeOutCubic` with `AnimatedSize` |
| Colour of the workout card between phases | 500 ms |
| Dialog | `easeOutBack` in, `easeInCubic` out |
| Check mark | 900 ms |
| Toast | 650 ms in, 450 ms out |

- Default curve: `Curves.easeOutCubic`. Out: `Curves.easeInCubic`.
- **Respect calm motion.** If `fit.calmMotion` or `MediaQuery.disableAnimationsOf(context)` is true, show the end state at once.
- The drawings run at the refresh rate of the phone (up to 120 Hz). `FigureView.turn` skips frames only when a phone is too slow.
- Loading: a quiet pulsing dot (`PulseDot`) next to the title. No full-screen spinners. `Shimmer` only where a picture is coming.

## 12. Different screens and accessibility

- Text follows the phone's text size up to 115% (`GymManeApp.maxTextScale`), times the app's own setting (0.9, 1, 1.12). Numbers inside rings do not scale.
- Prioritize the **Galaxy S26+**. Keep words readable and the main button reachable with large text. Extra small-screen checks are optional.
- Turned sideways, the workout and exercise pages put the drawing on the left and the text on the right (height below 520).
- Phone content is at most 560 wide (900 sideways). On the web, screens from 1000 on get a 252 wide sidebar and up to three card columns (`CardFlow`).
- The app is edge to edge. Pages add the safe area themselves. Buttons are never under the system bar.
- The keyboard lifts sheets by itself (`_KeyboardLift`), the bottom bar hides while typing.
- **Small text needs 4.5 : 1 against its background.** `textSecondary` and `textTertiary` have that on pages and cards in every look (`test/theme_test.dart`). Do not put `textTertiary` on `bgRaised2` for anything that must be read.
- Everything tappable is at least 24 × 24 with its room around it. Round icon keys are 36 × 36.
- Everything tappable has a label for screen readers (`Semantics` with `button`, `label`, `selected` or `checked`). Icon-only buttons always need one. The phone checks also find buttons by these labels. With `excludeSemantics: true` the `Semantics` must get the same `onTap` as the detector below it, otherwise a screen reader or a switch has nothing to press.
- Layouts use directional padding (`EdgeInsetsDirectional`, `AlignmentDirectional`).
- Settings › General › More options › Performance offers Saver (no blur, calm motion, normal refresh rate), Balanced and Maximum. New effects must follow `blurEffects`, `fineEffects` and `calmMotion`.

## 13. Touch and feedback

- `HapticFeedback.selectionClick` for picks and steps, `mediumImpact` for the big dock keys, `lightImpact` when something lands, `heavyImpact` when something can't be done (an empty name, nothing to save).
- Holding a stepper key runs it: after 420 ms, every 90 ms.
- Back always returns to the last page, at the same scroll position. From a workout, back pauses it and leaves a small bar that brings it back.
- Long press opens the same menu as the three dots. In lists of things to pick it picks the first one (Exercises): a picked tile is the card colour with 15% `Place.train.tone` and a filled check mark, the others show an empty circle. Never hide a feature behind a long press only: "Pick exercises" does the same, and Help names it.
- Swipe on the bottom bar moves between tabs.
- In the workout the three buttons never change places, also not during the break: Back, Continue (or Pause), Pause (or Skip ahead).

## 14. Words

- Say what it is: "Rest day", "Done for today", "Train today?". No slogans, no advice to rest, no warnings about training, no exclamation marks, no emojis.
- Buttons are verbs or answers: "Start", "Continue", "Not yet", "Swap".
- Numbers carry their unit, and one of something is written in the singular (use ICU plurals in the ARB).
- Do not announce what the app does by itself. The course changes quietly.
- If a value is missing, say so in a few words ("Nothing has arrived yet"). Never show a made-up number.

## 15. Adding something new: a check list

1. Which place is it (section 3.2)? Use that tint only.
2. Is there a page that already does something close? Copy its structure.
3. One card, one main button. What can go behind three dots or a question mark?
4. Only parts from section 10. Only values from sections 3 to 6.
5. All texts in the ARB, singular and plural handled, as few words as possible.
6. Dark, light, large text and sideways on the target phone.
7. Calm motion on. Screen reader labels there.
8. Put a picture of the old and the new page side by side before you ship.

## 16. How to tell a rule from a habit

**Mandatory:** section 1, one tint per place, Nunito, the colours of the theme files, the radii of cards, sheets and docks, the fixed places of the workout buttons, `showAppSheet` for sheets, the drawing rules, both themes, no split words, screen reader labels.

**Depends on the page:** the number of columns, whether a card has a dock, `LookRow` or `OptionGroup` for a list, the entrance animation.

**Recommended, not required:** the exact gap sizes in section 6, `NameFit` sizes for unusual long names.

If you have to break a mandatory rule, say why in the commit message and note it in `docs/KNOWN_ISSUES.md`. Never change a value in `GymColors`, `AppTheme`, `Place` or a shared component to fix one page.

## 17. Where the app does not follow its own rules yet

These are leftovers, not examples to copy.

| What | Where | What to do instead |
|---|---|---|
| Two generations of parts. Older pages still use `SoftCard`, `ScreenHeader`, `Pill` and smaller text | workout log editor, routine editor, places, gym passes, timeline, compare, recap, trend and blood pressure pages, reports | Use the new look when you rebuild one of them. Move page by page, keep every option |
| `ember` is a neutral, although the name says orange | `lib/theme/app_colors.dart` | Keep the name (too many uses), think "main button colour" |
| A few colours are written straight into screens | for example the live heart icon `#FF4D6D` in `guide_screen.dart`, shake and vessel colours | Use `Tone` or `Place` for new work |
| Radii between 10 and 24 vary in older cards | older pages | Use the table in section 5 |
| Exercise steps and food facts use straight apostrophes, UI texts curly ones | `lib/catalog/short_steps.dart`, `lib/catalog/exercise_catalog.dart`, `assets/data/foods.tsv` | Harmless. Do not mix inside the ARB |
| Pictures in the README show the look before 1.1.0 | `docs/screenshots/` | See `docs/KNOWN_ISSUES.md` |
