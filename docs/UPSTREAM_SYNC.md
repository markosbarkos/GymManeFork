# The original project and this fork

> Written by Claude (QA audit), 2026-12-30. Compared with the original's version 2.10.0 (`14b8557`).
> Codex added the following fork notes on 2026-12-30 for 1.1.1+29, commits `6c03e1e` and `ff94e36`.

### Local changes to check on the next sync

1. Keep the Android preference write result through `Store.save` and `FitCore.persistNow`. Compare the restore, alarm and folder paths together. Confirm a failed write cannot remove old media or mark a device up to date.
2. Compare `watchExport`, `WatchPhone`, `WatchLink` and `AutoBackup` with the upstream sender and receiver. Retain the strict manual restore check. Run the phone, watch and sync package tests in both directions.
3. Preserve the optional JSON key `taken` for `FoodEntry.batchTaken`. Older readers can lose this extra precision if they rewrite an overdrawn portion. Keep `gm_pendingWorkouts` local and preserve the native Health Connect client record ID.
4. Recheck the week row, Home map semantics and the palette shared by `Place` and `phaseLook`. Run QA-050 through QA-059 and the [screen probe](TESTING.md). These changes require no version migration, plugin, new permission or fork of the sync library.

This app is a fork of [InlitX/GymMane](https://github.com/InlitX/GymMane), taken at version 2.9.0 (`782a996`). The original has made 65 commits since then. This file says what was taken over, what was left out and why, and how to do it next time.

## 1. Rules

- **Never merge a whole version of the original.** Both sides rebuilt the same pages. Take single fixes.
- Read the fix first, check whether the fault exists here, write a test that shows it, then take it over.
- Keep alike what is still alike: file names, class names, the saved format, the order of the mixins, `packages/sync`. That makes the next fix fit.
- New keys in the saved data are fine. Never change what an old key means: backups of the original must still open here.
- Never open a pull request at the original project.
- What the owner removed stays removed (`FEATURE_REFERENCE.md`, section 20).

## 2. How to do it

```bash
git clone https://github.com/InlitX/GymMane /tmp/gymmane-original      # outside this repository
cd /tmp/gymmane-original
git log --oneline 14b8557..                                            # everything after the last comparison
git show <commit> -- lib test > /tmp/fix.patch
cd <this repository>
patch -p1 --dry-run < /tmp/fix.patch                                   # does it fit?
```

If it does not fit, make the change by hand. Take the test over too, even when its name is Spanish. Then add a line to section 3 and set the commit at the top of this file.

## 3. Taken over (up to 2.10.0)

| Commit | What it fixes | Here |
|---|---|---|
| `2c9ad5b` | reading workouts of other apps | whole, plus the way it is called in Settings (QA-007) |
| `edffa90` | pasted meals of an AI | whole (QA-008) |
| `afcfbf3` | wrong backup files, shared plans | same faults, own solution (QA-001, QA-005, QA-009) |
| `fd7287f` | reopened workouts, light weeks, last time's set, rest while paused | same faults, partly own solution (QA-002, QA-003, QA-013 to QA-016, QA-030) |
| `1efe02b` | records, units and days counted the same | same faults, own solution (QA-010, QA-012, QA-023) |
| `524168e` | batches, meal plans, meal times | same faults, own solution (QA-018, QA-019) |
| `24b2e11` | supersets stay linked, exercises merged once | the logic, not the new look (QA-029) |
| `3ae9dc0`, `ed29e77` | recap: seven days a week, all kinds of records | whole (QA-031) |
| `9aa400a`, `9f7d03f` | recovery sessions keep their time, too short ones say so | whole (QA-026) |
| `d803e8e`, `12bf406` | photos keep the day they were taken | whole (QA-027) |
| `b0dcf5e` | plates of odd sizes, the pass sideways | the logic (QA-032) |
| `3bd2386` | two things with the same date survive a merge; stricter own server | whole (QA-033) |
| `badf819` | the comma in big numbers | was already fixed here |

## 4. Left out

| Commits | Why |
|---|---|
| widgets: `0a0700f`, `0155f70`, `59a744d`, `2bca651`, `24ddd03`, `80a6321` | no home screen widgets here |
| medals and snow: `7c35c0d`, `c6443fe` | medals were removed here |
| translations: `818597f`, `b507ef1`, `009772f`, the Indonesian steps, `99810d0`, `33d5d50`, `33ea89c` | English only |
| look: `c47d8f0`, `420565f`, `4ec97f5`, `6506cb0`, `16a9cc1`, `8f92fc8` | this fork has its own look |
| notes editor: `073083e` | the Journal was removed here. Notes at an exercise have a Save button |
| measurements: `e61305a`, `5c52f5f`; strength tools: `ad727c4` | removed here |
| `c6a219c`, `0117d6f` | only for the old way through a workout. Here the guide leads, and it already does this right |
| `55c3d95` | serving weight always in grams. Here ounces are shown to people who use pounds, everywhere |
| watch: `784d343`; own server pages: `b34d229`, `4f67906` | not used here |
| new functions: `8661c13` (fill in past days on Home), `9db6b76` (own ingredient while building a dish), `c842138` (tap the ruler), `703af02` (move sets by holding the number), `b680eeb` (note after a recovery session) | ideas, not faults. Ask the owner first |
| `58275a1` | drawings of the original. Every drawing here is made new |

## 5. Where both sides differ most

A fix of the original will not simply fit in these places:

- the way through a workout: `guide_state.dart`, `guide_screen.dart`, `guide.dart` exist only here
- Home, Progress, Recovery, Nutrition, Sleep, Settings, exercise page: rebuilt here
- the course: `course_state.dart`, `coach_state.dart`, `hardness.dart`, `course_moves.dart` exist only here
- Xiaomi: `xiaomi_*.dart`, `XiaomiBridge.kt`, `XiaomiSignInActivity.kt`, `BandSync.kt` exist only here
- the drawings: `lib/figure/`, `tool/figure/` exist only here
- `lib/l10n/`: one language here, many there
