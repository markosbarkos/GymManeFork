# The drawing tool

Makes the moving line drawings of the exercises. It is not part of the app and not needed to build it. You need it only to change a drawing or to add one.

One body with a skeleton is posed for every moment of a movement. The poses are solved here, in Python, and packed into three files that the app draws live:

| File in `assets/figure/` | Holds |
|---|---|
| `body.bin` | the body: surface, bones, the lines on it |
| `gear.bin` | bars, benches, machines, bands |
| `moves.bin` | 587 movements as key poses, their view, size and tempo |

The app's painter is `lib/figure/figure_engine.dart`. The pictures of this tool come from the same painter, so what you see here is what the phone shows.

**Rules for every drawing** are in `docs/DESIGN_SYSTEM.md`, section 9: white lines only, never a visible 3D body, joints inside human limits, hands that grip, nothing passing through anything, head and working hands visible.

## Get it ready

```bash
cd tool/figure
./setup.sh        # Python packages, C helpers, viewer (needs Python 3.11+, a C compiler, Dart)
```

## Look at a drawing

```bash
python3 dview.py out.png 400 4 push-up@0,.33,.67,1          # four moments of one movement, add "light" for the light theme
python3 see.py out.png 400 4 push-up@.5:hdL:20              # enlarged around the left hand
```

A moment runs from 0 to 1. For a repeated movement 0 is the start and 1 the far end; a flowing one starts again at 1. The names are the `art:` values in `lib/catalog/exercise_catalog.dart`.

## Change or add one

1. Find what is there: `grep -n "'push-up'" moves_*.py`.
2. Write the change into **`moves_own.py`**, the last layer. Leave the older layers alone, they build on each other.
3. `python3 make.py push-up`. It solves the movement, puts it into `assets/figure`, leaves every other movement byte for byte as it was, and draws a picture. The first four minutes are the loading of all layers, after that a movement takes a few seconds. You can name several at once.
4. Look at the picture, then run the checks below for this movement.
5. In the app: `flutter test test/figure_test.dart`, and look at it in motion on the exercise page.

A new movement also needs its tempo in `tempo.py` (`LOOP` for flowing ones, `REP` for the seconds of one repetition if not 3), its name in `data/use.txt`, and the exercise in the app (`docs/DEVELOPMENT_GUIDE.md`, section 5).

**Only the view is wrong?** Write turn and tilt into `data/cams.json`, or `cam('push-up',-62,9)` in `moves_own.py`, and run `make.py`.

**Remove one:** `python3 patch.py -remove some-movement`, and take it out of `data/use.txt`.

## How a movement is described

```python
# a repetition from pose A to pose B
ex('my-squat', rep(A, B), cam=(-36, 8))

# a flowing movement: key poses at moments between 0 and 1
ex('my-march', flow((0, P1), (.25, P2), (.5, P3), (.75, P4)), mode='loop', cam=(-40, 8))

# a hold
ex('my-plank', lambda s: P, mode='hold', cam=(-58, 9))

# with a barbell in both hands and a bench that stands still
ex('my-press', f, ('bar', BB), (fixed((0, 0, -.3)), G.bench_flat().done()), cam=(-38, 26))

# change something in a movement that exists: p is the pose, s the moment
post('push-up', lambda p, s: up(p, hd=(-12, 0, 0)))
```

Units are metres and degrees. x points to the person's left, y up, z forward. The person is 1.85 m tall and stands at x = 0, z = 0 on the floor y = 0.

| Part of a pose | Meaning |
|---|---|
| `pel=(x, y, z)` | where the pelvis is |
| `rp=(lean, side, turn)` | how the pelvis is turned |
| `sp=(bend, side, twist)` | the spine, spread over five joints |
| `hd=(nod, side, turn)` | the head |
| `leg=dict(x, z, yaw, heel, toe, k)` | a foot that stands: where, turned out, heel or toes up, where the knee points |
| `leg=dict(fk=(up, out, turn), kn, an)` | a leg given by its angles |
| `arm=dict(g, lat, e, curl, we)` | a hand that holds something: the point it holds, the direction from the index to the little finger, where the elbow points, how closed the hand is, how bent the wrist |
| `arm=dict(fk=(up, plane, turn), el)` | an arm given by its angles |
| `armL`, `armR`, `legL`, `legR` | one side only; `arm` and `leg` describe the left side and are mirrored |
| `bar=(x, y, z)`, `hold=dict(w, e)` | a bar in both hands: its middle, half the width of the grip, where the elbows point |

Helpers worth knowing: `up(pose, …)` copies with changes, `gnd(pose)` puts the body on the floor, `palm(x, z)` lays a hand flat, `mix(a, b, s)` blends. Gear is in `gear.py`, hands and grips of each exercise in `handbook.py`, simple solids in `props.py`.

## Checks

Each takes names of movements that were solved (`baked/`), without names all of them.

| Script | Finds |
|---|---|
| `limits.py` | joints bent further than a healthy body can |
| `collide.py`, `clip.py`, `selfclip.py`, `sunk.py` | parts of the body or the gear inside each other |
| `holds.py`, `air.py`, `slides.py` | hands that let go, hold nothing or slide |
| `floor.py`, `level.py`, `liftpalm.py`, `feet.py`, `planes.py`, `rest.py` | floor and benches: sunk in, hovering, heels and palms that lift |
| `balance.py` | a body that would fall over |
| `barpress.py` | a bar that sinks into the body |
| `jerk.py`, `hitch.py` | sudden or stuttering motion |
| `seen.py` | head or hands hidden from the chosen view |
| `cams.py`, `album.py`, `sheets.py`, `handsheet.py` | pictures: other views, many movements at once, hands enlarged |
| `gripcheck.py`, `linkcheck.py`, `palms.py`, `jumps.py`, `mid.py`, `unreached.py`, `flip.py`, `lowp.py`, `path.py`, `stale.py`, `even.py` | need all layers, so four minutes to start |
| `sided.py`, `sides.py`, `pace.py` | compare with the lists in the app; need every movement in `baked/` |

The limits are not laws. Look at the picture when a check complains.

## The parts

| Files | Job |
|---|---|
| `shape.py`, `headmesh.py`, `body.py`, `prep1.py` | build the body from the MakeHuman base mesh (CC0). The result is in `data/p2.npz`, so you do not need MakeHuman |
| `model.py`, `solve_base.py`, `solve.py`, `hands.py`, `grasps.py` | skeleton, arms and legs that reach a point, fingers that close |
| `stage.py`, `scene.py`, `gear.py`, `props.py` | the language for movements, and the gear |
| `moves_*.py` | the movements, in layers. Order: legs, legs2, legs3, hinge, calf, push, press, over, mach, pull, row, arm, cable, core, skill, cardio, last, fix, new, hand, smooth, true, body, fine, hold, form, touch, lines, text, grip, real, own, end. Later ones correct earlier ones |
| `handbook.py`, `touch.py`, `bodyhand.py`, `react.py` | how each hand grips, and fingers that answer to the load |
| `bake.py` | solves movements into `baked/` |
| `patch.py`, `pack.py` | puts them into the app's files; `pack.py` rebuilds all three files and needs all 587 solved |
| `clear.py`, `hinge.py`, `ease.py`, `swing.py`, `lay.py`, `fitarms.py`, `resting.py` | worked out the tables in `data/`: small detours around the body, elbow directions, wrists at ease, how bodies lie |

The code is dense: it was written for one purpose and grew with every correction.

**What was checked on 2026-12-30**, after the tool was moved here: 26 movements were solved again and came out identical to the last digit, and `patch.py` rebuilt exactly the files that are in the app. The scripts in the first eight rows of the table and the picture scripts ran on two movements. The two rows after them, the scripts that build the body, and the ones that worked out the tables in `data/` were moved over but not tried here.
