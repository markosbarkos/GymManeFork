# Codebase map

> Updated by Claude (QA audit) on 2026-12-31 for `next-update`, version 1.1.2+30.

Where everything is. How it works together is in [ARCHITECTURE.md](ARCHITECTURE.md).

## 1. Top level

| Path | What it is | Developed in this fork |
|---|---|---|
| `lib/` | the app (about 163,000 lines, of which 28,000 are generated texts and 20,000 are exercise data) | yes |
| `android/` | native Android side, Kotlin | yes |
| `assets/` | drawings, food photos, food data, fonts, icons, sounds, one shader | yes |
| `test/` | 165 test suites, the opt-in `audit_probe.dart` and `test/on_android/` for Android | yes |
| `docs/` | documentation, README pictures | yes |
| `.github/workflows/` | `apk.yml` builds this fork's APK; the others come from upstream | `apk.yml` only |
| `packages/sync/` | merging two saved states, merged exercise ids | when saved data changes |
| `scripts/food_sticker.py` | cuts a food photo out and gives it the app's look | rarely |
| `tool/figure/` | the Python tool that makes the exercise drawings, with its own README. Not part of the app | when a drawing changes |
| `ios/`, `web/`, `wear/`, `server/`, `selfhost/`, `mcp/`, `Dockerfile`, `compose.yaml` | iPhone, browser, watch, server, AI access from upstream | no, but do not break them |
| `README.md`, `CREDITS.md`, `ADDITIONAL_TERMS.md`, `LICENSE`, `MCP.md`, `SELFHOST.md`, `WEAR.md`, `CONTRIBUTING.md` | project pages | `README.md`, `CREDITS.md`, `CONTRIBUTING.md` |

## 2. `lib/` at a glance

| Folder | Holds | Rule |
|---|---|---|
| `lib/main.dart` | both entry points | keep it short |
| `lib/app/` | app widget, frame, bars, desktop layout | no business logic |
| `lib/state/` | `FitState` and its mixins, all `part of 'fit_state.dart'` | the only place that changes data |
| `lib/models/` | plain data with `toJson` and `fromJson` | no Flutter widgets, no `fit` |
| `lib/services/` | logic, file formats, native channels | pure Dart where possible |
| `lib/catalog/` | built-in lists: exercises, items, course, body shapes | data and tiny lookups |
| `lib/figure/` | the drawing engine | no knowledge of the app |
| `lib/screens/` | one file per page, big pages split with `part` | read `fit`, call its methods |
| `lib/widgets/` | shared parts and sheets | |
| `lib/theme/` | colours and text styles | |
| `lib/l10n/` | texts | see section 9 |
| `lib/wear/` | watch app | upstream |

## 3. App frame

| File | Main content |
|---|---|
| `lib/main.dart` | `main()`, `bandSync()`, side effects of a running workout |
| `lib/app/gymmane_app.dart` | `GymManeApp`: themes, text size, calm motion, web frame |
| `lib/app/app_shell.dart` | `AppShell`: route to page (`_screen`), page transitions, `_NavBar`, bar of a paused workout, back, incoming files, band polling, day change |
| `lib/app/desktop.dart` | `DesktopScope` (web from 1000 wide), `CardFlow` columns |

## 4. State (`lib/state/`)

| File | Mixin | Responsible for |
|---|---|---|
| `fit_core.dart` | `FitCore` | routes, back stack, saving, memo, units, shared lists, empty hooks |
| `fit_state.dart` | `FitState` | puts all mixins together, load, `toJson`, backup, reset, plan import, `handleBack`; defines the global `fit` |
| `tools_state.dart` | `ToolsState` | plates, bars, best lifts |
| `library_state.dart` | `LibraryState` | exercise list, filters, favourites, own exercises, merging, what an exercise can do (time, weight, sides) |
| `detailed_muscle_state.dart` | (helper) | exact muscles per exercise, own labels |
| `settings_state.dart` | `SettingsState` | all settings, profile, performance, alarms, home blocks |
| `notes_state.dart` | `NotesState` | notes of an exercise |
| `places_state.dart` | `PlacesState` | places with equipment, dumbbells and plates |
| `gym_pass_state.dart` | `GymPassState` | gym cards |
| `measures_state.dart` | `MeasuresState` | blood pressure, body fat from imports, height label |
| `moments_state.dart` | `MomentsState` | photos of a workout |
| `timeline_state.dart` | `TimelineState` | progress photos and comparison |
| `stats_state.dart` | `StatsState` | history, records, streaks (`excusedOn` and `restRoom` are answered by the course in `course_state.dart`), volume, heat, goals, editing logged workouts |
| `xiaomi_state.dart` | `XiaomiState` | sign-in, sign-out, Xiaomi refresh, inbox of the background job |
| `steps_state.dart` | `StepsState` | steps from band or phone |
| `recovery_state.dart` | `RecoveryState` | sauna, cold, contrast, breathing sessions |
| `health_state.dart` | `HealthState` | all health values, nights, band workouts, Health Connect writing, refresh rhythm |
| `circuit_state.dart` | `CircuitState` | circuits |
| `nutrition_state.dart` | `NutritionState` | food log, goals, foods, recipes, plans, prep, water, shake, kitchen, fasting |
| `rest_state.dart` | `RestState` | rest time per muscle, BMI, stress facts |
| `report_state.dart` | `ReportState` | reports over a range |
| `routines_state.dart` | `RoutinesState` | routines, weekly plan, rotation, saved plans |
| `level_state.dart` | `LevelState` | Easy, Medium, Hard; by sets or by time; seconds, reps, tempo, breaks |
| `time_state.dart` | `TimeState` | minutes trained per week, month, year and muscle |
| `workout_state.dart` | `WorkoutState` | picking exercises, building and running a workout, editing sets, finishing |
| `guide_state.dart` | `GuideState` | the guided workout, phase by phase |
| `coach_state.dart` | `CoachState` | answers of the introduction: free times, places, items |
| `course_state.dart` | `CourseState` | the course |
| `feats_state.dart` | `FeatsState` | achievements |
| `today_state.dart` | `TodayState` | what the card on Home shows |

## 5. Models (`lib/models/`)

`exercise.dart` (muscles and exercises), `live_session.dart` (a workout in progress), `workout.dart` (logged workouts, routines, plans, records), `guide.dart` (clock and phases), `phase_clock.dart` and `circuit.dart` (circuits), `progression.dart`, `profile.dart`, `free_week.dart` (free times and their AI text), `place.dart`, `gym_pass.dart`, `measure.dart`, `note.dart`, `progress_shot.dart`, `recovery.dart`, `nutrition.dart` (foods, entries, goals, recipes, plans, trackers), `sleep_night.dart`, `band_workout.dart`, `route_track.dart`, `report_doc.dart`, `day_clock.dart` (start of the day).

## 6. Services (`lib/services/`)

| Group | Files |
|---|---|
| **Saving** | `local_store.dart`, `media_store.dart`, `alarm_store.dart`, `backup_zip.dart`, `auto_backup.dart`, `merged_ids.dart` |
| **Band and health** | `health_metrics.dart` (values, permissions, Health Connect), `health_steps.dart`, `vital_scale.dart` (healthy ranges), `heart_rate.dart`, `librepods_hrm.dart`, `band_job.dart` |
| **Xiaomi** | `xiaomi_entry.dart` (sign-in steps), `xiaomi_cloud.dart` (requests), `xiaomi_health.dart` (data and sync), `xiaomi_account.dart` (native side), `xiaomi_inbox.dart` (result of the background job) |
| **Training logic** | `course.dart`, `muscle_rest.dart`, `ready_score.dart`, `stress_help.dart`, `feats.dart`, `trend_math.dart` |
| **During a workout** | `live_workout.dart`, `live_recovery.dart`, `live_channel.dart` (notification), `beeper.dart`, `voice_coach.dart`, `rest_alarm.dart`, `screen_awake.dart`, `headphones.dart` |
| **Reminders** | `train_reminder.dart`, `progress_reminder.dart`, `notif_sound.dart` |
| **Food** | `food_library.dart`, `food_measure.dart`, `food_good.dart`, `vitamins.dart`, `kitchen.dart`, `shake_mix.dart`, `meal_ai.dart`, `community_apps.dart` (barcode scanner app) |
| **Exercises** | `exercise_match.dart` (search and matching names) |
| **Photos** | `photo_date.dart` (the day a picture was taken) |
| **Import** | `workout_import.dart`, `fitnotes_backup.dart`, `flex_backup.dart`, `gymkeeper_backup.dart`, `fit_file.dart`, `gpx_file.dart`, `sqlite_reader.dart`, `realm_reader.dart` |
| **Export and sharing** | `plan_share.dart`, `plan_pdf.dart` with part `report_pdf.dart`, `report_content.dart`, `fit_export.dart`, `file_share.dart`, `incoming_share.dart` |
| **Phone functions** | `device_kind.dart`, `graphics_mode.dart`, `app_icon.dart`, `nfc_tags.dart`, `quick_tiles.dart`, `open_requests.dart`, `pass_scan.dart`, `sticker_cutout.dart` (cutting out food photos), `host.dart` (which platform) |
| **Watch and server** | `watch_link.dart`, `watch_phone.dart`, `server/server_link.dart`, `server/transport.dart` with `transport_web.dart` and `transport_stub.dart` |

## 7. Catalogue (`lib/catalog/`)

| File | Content |
|---|---|
| `exercise_catalog.dart` | `kExercises`: 606 exercises with id, name, muscles, equipment, difficulty, drawing, steps |
| `short_steps.dart` | up to three short steps for each exercise |
| `exercise_aliases.dart` | other names, one line per exercise |
| `guide_moves.dart` | tempo, fast and slow moves, moves that can't be counted, one-sided moves, first weights |
| `items.dart` | equipment as items, which exercise needs which, common items per place |
| `hardness.dart`, `course_moves.dart` | numbers and moves of the course: ladder, weights, later moves, second and small moves, warm-up, balance, twins |
| `muscle_studies.dart` | "A little" muscles, only from studies (sources in `docs/muscle-studies.md`) |
| `detailed_muscles.dart` | anatomical muscle names |
| `body_art.dart`, `body_svg.dart`, `body_svg_female.dart` | body maps |
| `program_templates.dart` | ready routines (Push Pull Legs, StrongLifts, …) |
| `garmin_exercises.dart`, `opengym_ids.dart`, `merged_exercises.dart` | ids of other apps, merged ids |

## 8. Screens and what belongs to them

| Page (route) | File | Opens or uses |
|---|---|---|
| Introduction, `make-course`, `setup/<step>` | `lib/screens/onboarding_screen.dart`, `lib/screens/setup_panes.dart` | `wheels.dart`, `body_rulers.dart`, `profile_facts.dart`, `band_sheet.dart` |
| Home (`home`) | `lib/screens/home_screen.dart` with `today_card.dart` | `course_sheets.dart`, `muscle_rest_card.dart`, `ready_card.dart`, `start_sheet.dart` |
| Today's own workout (`my-workout`) | `MyWorkoutScreen` in `lib/screens/today_card.dart` | |
| Course (`course`) | `lib/screens/course_screen.dart` | `course_sheets.dart` |
| Ready to train (`ready`) | `lib/screens/ready_screen.dart` | |
| Exercises (`exercises`) | `lib/screens/exercises_screen.dart` | filters, create and edit own exercises, `pick_bar.dart` (several picked) |
| One exercise (`exercise-detail`) | `lib/screens/exercise_detail_screen.dart` with part `exercise_card.dart` (phone layout) | `guide_art.dart`, `body_map.dart`, `progression_sheet.dart`, `exercise_history_sheet.dart`, `detailed_targets.dart` |
| Pick muscles (`train`) | `lib/screens/train_screen.dart` | `exercise_picker.dart` |
| Workout (`session`) | `lib/screens/session_screen.dart` chooses: `guide_screen.dart` while it runs, `log_screen.dart` for entering by hand, the summary and "How was it?" at the end | `guide_kit.dart`, `guide_sheets.dart`, `workout_notes.dart` |
| Health (`health`) | `lib/screens/health_screen.dart` | `health_cards.dart`, `vital_sheet.dart`, `sleep_sheet.dart`, `band_sheet.dart`, `night_screen.dart` (night on its side), `pressure_screen.dart`, `trend_screen.dart` |
| Muscles and recovery (`recovery`) | `lib/screens/recovery_screen.dart`, `recovery_player.dart` (sauna, cold, breathing) | `muscle_rest_card.dart` |
| Food (`nutrition`) | `lib/screens/nutrition_screen.dart` with parts in `lib/screens/nutrition/`: `day`, `cards`, `food` (search, amount, editor), `meals` (recipes), `kitchen` (what can I make, shake), `vitamins`, `plans`, `prep`, `ai`, `fasting`, `settings` | `nutrition_art.dart`, `cutout_editor.dart` |
| Progress (`progress`) | `lib/screens/progress_screen.dart` with parts `progress/cards.dart`, `progress/sheets.dart` | `feats_sheet.dart`, `report_sheet.dart`, `muscle_goals_sheet.dart` |
| History (`history`), one logged workout (`workout`) | `history_screen.dart`, `workout_view_screen.dart` | |
| Recap | `recap_screen.dart` | `share_cards.dart` |
| Custom workouts (`routines`), Create custom (`make-workout`), Generate with AI (`ai-plan`), Your week (`week-plan`), editor (`routine-edit`), circuits | `routines_screen.dart`, `make_workout_screen.dart`, `week_plan_screen.dart`, `routine_edit_screen.dart`, `ladder_sheet.dart`, `plan_import_sheet.dart`, `ai_plan_screen.dart`, `circuit_screen.dart` | |
| Photos (`timeline`, `compare`, `moments`) | `timeline_screen.dart`, `compare_screen.dart`, `moments_screen.dart`, `session_photos.dart` | |
| Profile (`settings`) | `profile_screen.dart` | `profile_facts.dart` |
| Settings (`preferences`, `preferences/<section>`) | `settings_screen.dart` | one sheet file per bigger setting in `lib/widgets/` |
| Places (`places`), gym passes (`passes`), About (`about`) | `places_screen.dart`, `gym_pass_screen.dart`, `about_screen.dart` | |
| Sharing | `share_sheet.dart`, `strava_sheet.dart` | |
| Help answers | `help_topics.dart` | searched in Settings |

Attention: the route `settings` is the **profile**, and `preferences` is **Settings**. That is history, not a mistake to fix.

## 9. Texts (`lib/l10n/`)

- `app_en.arb`: 2,941 texts. This is the source.
- `app_localizations.dart`, `app_localizations_en.dart`: generated by `flutter gen-l10n` (settings in `l10n.yaml`). Never edit them alone.
- `l10n.dart`: the global `t` (`t.key`), helpers for dates, numbers, plurals of other things, `voiceLocale`.
- `test/i18n_test.dart` fails when a widget shows a literal text.

## 10. Shared widgets (`lib/widgets/`)

| Group | Files |
|---|---|
| **Kits** | `look_kit.dart`, `ui_kit.dart`, `tones.dart`, `glass.dart`, `line_tile.dart`, `sheet_page.dart`, `svg_icon.dart`, `pick_bar.dart` (bottom bar glass, bar for picked things) |
| **Motion** | `entrance.dart`, `rolling_text.dart`, `scroll_away.dart` (Home cards shrink while scrolling), `rest_glow.dart`, `celebration.dart`, `shimmer.dart`, `name_ticker.dart` |
| **Input** | `wheels.dart`, `ruler_picker.dart`, `body_rulers.dart`, `dialogs.dart`, `when_row.dart`, `keyboard_guard.dart`, `paste_back.dart` |
| **Messages** | `liquid_notch.dart` |
| **Drawings and maps** | `figure_view.dart`, `exercise_art.dart`, `guide_art.dart`, `exercise_media.dart`, `exercise_preview.dart`, `body_map.dart` |
| **Workout** | `guide_kit.dart`, `guide_sheets.dart`, `do_row.dart`, `set_kind.dart`, `timer_panel.dart`, `stopwatch_card.dart`, `workout_notes.dart`, `workout_heart.dart`, `progression_sheet.dart`, `weight_stack_sheet.dart`, `exercise_history_sheet.dart`, `check_in.dart` (how a workout felt) |
| **Course and achievements** | `course_sheets.dart`, `feats_sheet.dart` |
| **Health** | `band_sheet.dart`, `health_cards.dart`, `vital_sheet.dart`, `vital_zones.dart`, `day_graph.dart`, `sleep_graph.dart`, `sleep_sheet.dart`, `steps_card.dart`, `ready_card.dart`, `muscle_rest_card.dart`, `recovery_kit.dart` |
| **Food** | `nutrition_art.dart`, `cutout_editor.dart`, `home_folder.dart` (picture folder of a meal plan) |
| **Charts** | `charts.dart`, `year_card.dart` |
| **Profile and photos** | `profile_avatar.dart`, `profile_facts.dart`, `photo_crop.dart`, `photo_source_sheet.dart`, `file_thumb.dart`, `local_image.dart`, `note_kit.dart` |
| **Settings sheets** | `app_icon_sheet.dart`, `auto_backup_sheet.dart`, `home_cards_panel.dart`, `import_card.dart`, `hevy_paste_sheet.dart`, `nfc_sheet.dart`, `quick_tiles_sheet.dart`, `voice_sheet.dart`, `watch_sheet.dart`, `server_card.dart`, `activity_guide.dart`, `day_off_sheet.dart`, `muscle_goals_sheet.dart`, `detailed_targets.dart`, `detailed_muscle_breakdown.dart`, `report_sheet.dart` |
| **Sharing** | `share_cards.dart`, `gym_pass_card.dart`, `routine_folder.dart` |
| **Seasonal** | `snow.dart` |
| **Background** | `app_background.dart` |
| **Not used** | `tool_art.dart` (left over from the removed tools) |

## 11. Android (`android/app/src/main/`)

The list of Kotlin files with their channels is in [ARCHITECTURE.md](ARCHITECTURE.md), section 12. Also here: `AndroidManifest.xml` (permissions, icon aliases, services), `res/` (icons, notification layouts, shortcuts, tile pictures).

## 12. Assets

| Path | Content |
|---|---|
| `assets/figure/body.bin`, `gear.bin`, `moves.bin` | the exercise drawings, built by `tool/figure/` |
| `assets/data/foods.tsv` | 561 foods, tab separated, first line names the columns |
| `assets/data/dishes.tsv` | 59 ready meals and shakes |
| `assets/food/*.webp` | one cut-out photo per food |
| `assets/img/` | plates, vessels, shaker and others |
| `assets/fonts/` | Nunito |
| `assets/audio/` | default sounds |
| `assets/icon/` | app icons and variants |
| `assets/seasonal/`, `assets/shaders/edge_fade.frag` | snow pictures, edge blur |

## 13. Tests

- `test/*_test.dart` holds 171 suites. `test/audit_probe.dart` runs separately to capture screens and measure synthetic loads, saves and record lookup. See [TESTING.md](TESTING.md).
- `test/flutter_test_config.dart`: runs before every file.
- `test/on_android/`: opens a check build on real Android systems. `open_check.dart` is the app with made-up band data, a fake Xiaomi server and answers to questions. `open_check.sh` is the driver, `helpers.sh` the shared steps, and `workout_check.sh`, `pages_check.sh`, `coach_check.sh`, `drawings_check.sh`, `ways_check.sh` one walk each.
- `tool/robot/`: random taps and random actions with made-up data. `filled.dart` there fills the app for any test.
- `packages/sync/test/`, `server/test/`, `mcp/test/`: their own tests.
- More: [TESTING.md](TESTING.md).

## 14. If you change this, look at that

The following paths start at `lib/`. Test names are under `test/` with the suffix `_test.dart`.

| Change | Follow the call in this order | Also test |
|---|---|---|
| Restore and media | `screens/settings_screen.dart` → `services/backup_zip.dart` → `services/media_store.dart` and `services/alarm_store.dart` → `state/fit_state.dart` → `state/fit_core.dart` → `services/local_store.dart` | `backup_write`, `backup_zip`, `backup_complete`, `backup_roundtrip`, `alarm_sound`, `persistence` |
| Watch, transfer or retry | `wear/wear_sync.dart` → `services/watch_link.dart` and Kotlin `WatchLinkBridge` → `services/watch_phone.dart` or `services/auto_backup.dart` → `mergeBackupZip` → `packages/sync/lib/sync.dart` at the root. Verify the workout date in `models/workout.dart` | `wear`, `backup_zip`, `backup_write`, sync package |
| Health export | `state/workout_state.dart`, `state/circuit_state.dart` and `state/stats_state.dart` → `state/health_state.dart` → `services/health_metrics.dart` → Kotlin `HealthBridge.writeWorkout`. Check restart, app reset and consent in `state/fit_state.dart` and `widgets/health_cards.dart` | `health`, `continue_session`, `backup_complete` |
| Meal portions | `models/nutrition.dart` → `state/nutrition_state.dart` → meal editor, copy, restore, undo and Health Connect food records. Keep the intake distinct from the batch debit | `nutrition`, `batch_portions`, `nutrition_log` |
| Week row, phase labels | `screens/home_screen.dart` reads `isDayDone` in `state/stats_state.dart` and `isDayPartial` in `state/workout_state.dart`. `widgets/guide_kit.dart` reads the shared `Place` palette in `widgets/look_kit.dart` | `home`, `weekly_plan`, `theme`, `guide_screen`, screen probe |

### Other common changes

| You change | Also check |
|---|---|
| an exercise (id, name, muscles) | aliases, `short_steps`, `items`, `guide_moves`, `hardness`, `muscle_studies`, `course_moves`, drawing in `art:`, `packages/sync/lib/merged_exercises.dart` when an id disappears, tests `catalog`, `exercise_library`, `figure`, `muscle_studies` |
| a saved field | the eight steps in ARCHITECTURE section 5.2 |
| the workout clock or phases | `live_workout.dart`, `LiveNotifier.kt`, `guide_screen.dart`, `today_state.dart`, `course_state.dart`, tests `guide`, `by_sets`, `guide_screen`, `live_update`, and `test/on_android/workout_check.sh` |
| recovery | `muscle_rest.dart`, `course_state.dart` (tired muscles), Ready score, `muscle_rest_card.dart`, tests `muscle_rest`, `readiness`, `course` |
| a Xiaomi request | `xiaomi_test.dart` (test vectors), `open_check.dart` (fake server) |
| a food column | `food_library.dart`, `vitamins.dart`, `CREDITS.md`, tests `nutrition`, `vitamins`, `food_good` |
| something worked out from all workouts | ARCHITECTURE section 5.4, tests `records`, `stats_realdata` |
| reminders | `train_reminder.dart`, `progress_reminder.dart`, `_planReminders` in `app_shell.dart`, test `reminders` |
| a label of a button | the scripts in `test/on_android/`, they press buttons by their label |
| colours or shared components | every page that uses them, dark and light, `docs/DESIGN_SYSTEM.md` |
