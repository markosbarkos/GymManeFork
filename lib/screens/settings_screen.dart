import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/desktop.dart';
import '../l10n/l10n.dart';
import '../models/profile.dart';
import '../widgets/band_sheet.dart';
import '../widgets/activity_guide.dart';
import '../widgets/hevy_paste_sheet.dart';
import '../services/graphics_mode.dart';
import '../services/alarm_store.dart';
import '../services/auto_backup.dart';
import '../services/backup_zip.dart';
import '../services/fit_file.dart';
import '../services/gpx_file.dart';
import '../services/fitnotes_backup.dart';
import '../services/flex_backup.dart';
import '../services/gymkeeper_backup.dart';
import '../services/heart_rate.dart';
import '../services/notif_sound.dart';
import '../services/rest_alarm.dart';
import '../services/realm_reader.dart';
import '../services/sqlite_reader.dart';
import '../services/workout_import.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../services/app_icon.dart';
import '../services/nfc_tags.dart';
import '../services/quick_tiles.dart';
import '../services/watch_link.dart';
import 'help_topics.dart';
import '../widgets/app_icon_sheet.dart';
import '../widgets/nfc_sheet.dart';
import '../widgets/quick_tiles_sheet.dart';
import '../widgets/watch_sheet.dart';
import '../widgets/auto_backup_sheet.dart';
import '../widgets/body_rulers.dart';
import '../widgets/dialogs.dart';
import '../widgets/entrance.dart';
import '../widgets/file_thumb.dart';
import '../widgets/glass.dart';
import '../widgets/guide_kit.dart' show levelName;
import '../widgets/health_cards.dart';
import '../widgets/home_cards_panel.dart';
import '../widgets/import_card.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/photo_source_sheet.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/report_sheet.dart';
import '../widgets/look_kit.dart';
import '../widgets/profile_facts.dart' show showPictureSheet;
import '../widgets/ruler_picker.dart';
import '../widgets/sheet_page.dart';
import '../widgets/timer_panel.dart';
import '../widgets/ui_kit.dart';
import '../widgets/voice_sheet.dart';
import 'profile_screen.dart';
import 'setup_panes.dart' show Setup;
import 'strava_sheet.dart';

import '../services/host.dart';
import '../services/librepods_hrm.dart';
import '../services/file_share.dart';
import '../services/server/server_link.dart';
import '../widgets/server_card.dart';
import 'about_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.section});

  final String? section;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final id = section;
    if (id == null && DesktopScope.of(context)) {
      _deskOn = true;
      return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(width: 400, child: _SettingsHome(screen: this)),
        const SizedBox(width: 30),
        Expanded(
          child: ValueListenableBuilder<String>(
            valueListenable: _desk,
            builder: (context, sec, _) => RiseScope(
              id: 'settings-$sec',
              once: false,
              child: SingleChildScrollView(
                key: ValueKey(sec),
                clipBehavior: Clip.none,
                padding: const EdgeInsets.fromLTRB(0, 112, 32, 48),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4, bottom: 18),
                    child: Text(titleCase(_sectionTitle(sec)), style: AppTheme.f(24, weight: FontWeight.w800, color: gc.text)),
                  ),
                  if (sec == 'about')
                    Align(
                      alignment: AlignmentDirectional.topStart,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: const AboutScreen(embedded: true),
                      ),
                    )
                  else
                    ...riseAll(_sectionBody(context, gc, sec)),
                ]),
              ),
            ),
          ),
        ),
      ]);
    }
    if (id == null) {
      _deskOn = false;
      return _SettingsHome(screen: this);
    }
    return RiseScope(
      id: 'settings-$id',
      once: false,
      child: SheetPage(
        title: titleCase(_sectionTitle(id)),
        eyebrow: t.settings,
        onBack: fit.popRoute,
        children: riseAll(_sectionBody(context, gc, id)),
      ),
    );
  }

  List<Widget> _sectionBody(BuildContext context, GymColors gc, String id) {
    switch (id) {
      case 'general':
        return [
          _card(gc, [
            _choiceRow(
              context,
              gc,
              PhosphorIconsRegular.moon,
              t.theme,
              [
                ('system', t.themeAuto, PhosphorIconsRegular.circleHalf),
                ('dark', t.darkTheme, PhosphorIconsRegular.moon),
                ('amoled', t.amoledTheme, PhosphorIconsRegular.moonStars),
                ('light', t.lightTheme, PhosphorIconsRegular.sun),
              ],
              () => fit.themePref,
              fit.setThemePref,
              hint: t.themeAutoHint,
            ),
            _openRow(gc, PhosphorIconsRegular.image, t.background, () => _editBackground(context),
                value: _bgName(fit.bgPattern)),
            if (AppIcon.available)
              _openRow(
                gc,
                PhosphorIconsRegular.appWindow,
                t.appIcon,
                () => showAppIconSheet(context),
                lead: ValueListenableBuilder<String>(
                  valueListenable: AppIcon.current,
                  builder: (_, _, _) => AppIconThumb(AppIcon.style, size: 26),
                ),
              ),
            _choiceRow(
              context,
              gc,
              PhosphorIconsRegular.textAa,
              t.textSizeSetting,
              [
                ('small', t.textSizeSmall, PhosphorIconsRegular.textAa),
                ('normal', t.textSizeNormal, PhosphorIconsRegular.textAa),
                ('large', t.textSizeLarge, PhosphorIconsRegular.textAa),
              ],
              () => fit.textSize,
              fit.setTextSize,
              hint: t.textSizeHint,
            ),
            _prefRow(gc, PhosphorIconsRegular.scales, t.unitsLabel, SegToggle([
              SegOption('kg', fit.units == 'kg', () => fit.setUnits('kg')),
              SegOption('lb', fit.units == 'lb', () => fit.setUnits('lb')),
            ])),
            _prefRow(gc, PhosphorIconsRegular.ruler, t.lengthUnitsLabel, SegToggle([
              SegOption('cm', !fit.isInches, () => fit.setLengthUnits('cm')),
              SegOption('in', fit.isInches, () => fit.setLengthUnits('in')),
            ])),
            _choiceRow(
              context,
              gc,
              PhosphorIconsRegular.calendarBlank,
              t.weekStartSetting,
              [for (final d in SettingsState.weekStarts) ('$d', t.weekday(d), PhosphorIconsRegular.calendarBlank)],
              () => '${fit.weekStartDay}',
              (v) => fit.setWeekStart(int.parse(v)),
            ),
            if (fit.festiveSeason)
              _switchRow(gc, PhosphorIconsRegular.snowflake, t.festiveSetting, fit.festiveOn, fit.toggleFestive,
                  hint: t.festiveSettingHint),
          ], more: {
            t.dayStartSetting: _choiceRow(
              context,
              gc,
              PhosphorIconsRegular.moonStars,
              t.dayStartSetting,
              [
                for (var h = 0; h <= kMaxDayCutoff; h++)
                  (
                    '$h',
                    h == 0 ? t.dayStartMidnight : t.clockTime(DateTime(2000, 1, 1, h)),
                    h == 0 ? PhosphorIconsRegular.moon : PhosphorIconsRegular.moonStars,
                  ),
              ],
              () => '$dayCutoffHour',
              (v) => fit.setDayCutoff(int.parse(v)),
              hint: t.dayStartHint,
            ),
            t.streakByGoalSetting: _switchRow(
                gc, PhosphorIconsRegular.flame, t.streakByGoalSetting, fit.streakByGoal, fit.toggleStreakByGoal),
            t.heatRangeSetting: _choiceRow(
              context,
              gc,
              PhosphorIconsRegular.calendarDots,
              t.heatRangeSetting,
              [
                ('weeks', t.heatRangeWeeks, PhosphorIconsRegular.squaresFour),
                ('year', t.heatRangeYear, PhosphorIconsRegular.calendarDots),
              ],
              () => fit.heatmapRange,
              fit.setHeatmapRange,
              hint: t.heatRangeHint,
            ),
            t.heatmapLabelsSetting: _switchRow(
                gc, PhosphorIconsRegular.gridNine, t.heatmapLabelsSetting, fit.heatmapLabels, fit.toggleHeatmapLabels),
            t.perfSetting: _openRow(
                gc, PhosphorIconsRegular.lightning, t.perfSetting, () => _performanceSheet(context),
                value: _perfName(fit.perfLevel)),
            t.aiSetting: _switchRow(gc, PhosphorIconsRegular.sparkle, t.aiSetting, fit.aiOn, fit.toggleAi),
          }),
        ];
      case 'training':
        return [
          _subhead(gc, t.settingsRests, top: 6),
          _card(gc, [
            _restRow(context, gc, PhosphorIconsRegular.timer, t.restTimer, () => fit.restSeconds, fit.setRestSeconds,
                from: 60, zero: t.autoValue),
          ], more: {
            t.miniRest: _restRow(
                context, gc, PhosphorIconsRegular.timer, t.miniRest, () => fit.miniRestSeconds, fit.setMiniRest,
                step: 5, max: 180),
            t.changeRest: _restRow(
                context, gc, PhosphorIconsRegular.timer, t.changeRest, () => fit.changeRestSeconds, fit.setChangeRest,
                max: 900, from: 60),
            t.sideRest: _restRow(context, gc, PhosphorIconsRegular.arrowsLeftRight, t.sideRest,
                () => fit.sideRestSeconds, fit.setSideRest,
                step: 5, max: 300, from: 15),
          }),
          _subhead(gc, t.settingsDuring),
          _card(gc, [
            _prefRow(gc, PhosphorIconsRegular.repeat, t.workoutsGoBy, SegToggle([
              SegOption(t.bySetsShort, fit.bySets, () => fit.setBySets(true)),
              SegOption(t.byTimeShort, !fit.bySets, () => fit.setBySets(false)),
            ])),
            _choiceRow(
              context,
              gc,
              PhosphorIconsRegular.barbell,
              t.weightStepSetting,
              [for (final s in fit.weightSteps) ('$s', '${fmt(s)} ${fit.units}', PhosphorIconsRegular.barbell)],
              () => '${fit.weightStep}',
              (v) => fit.setWeightStep(double.parse(v)),
              rowHint: t.weightStepHint,
            ),
            _choiceRow(
              context,
              gc,
              PhosphorIconsRegular.trendUp,
              t.autoProgressSetting,
              [
                ('off', t.autoProgressOff, PhosphorIconsRegular.prohibit),
                ('weight', t.autoProgressWeight, PhosphorIconsRegular.barbell),
                ('reps', t.autoProgressReps, PhosphorIconsRegular.repeat),
              ],
              () => fit.autoProgress,
              fit.setAutoProgress,
              hint: t.autoProgressHint,
              rowHint: t.autoProgressRowHint,
            ),
            _choiceRow(
              context,
              gc,
              PhosphorIconsRegular.feather,
              t.deloadSetting,
              [
                ('0', t.deloadOff, PhosphorIconsRegular.prohibit),
                for (final w in [4, 5, 6, 8]) ('$w', t.deloadEvery(w), PhosphorIconsRegular.calendarBlank),
              ],
              () => '${fit.deloadEvery}',
              (v) => fit.setDeloadEvery(int.parse(v)),
              hint: t.deloadHint,
              rowHint: fit.deloadEvery == 0
                  ? t.deloadRowHint
                  : (fit.deloadWeek ? t.deloadNow : t.deloadIn(fit.weeksToDeload)),
            ),
            if (HeartStrap.available)
              _openRow(gc, PhosphorIconsRegular.heartbeat, t.hrStrapSetting, () => pairHeart(context),
                  value: fit.strapId.isEmpty
                      ? t.hrStrapConnect
                      : (fit.strapName.isEmpty ? t.hrStrapSetting : fit.strapName),
                  hint: t.hrStrapHint),
            if (LibrePodsHrm.found || fit.librePodsHrm)
              _switchRow(gc, PhosphorIconsRegular.headphones, t.librePodsHrmSetting, fit.librePodsHrm,
                  () => fit.setLibrePodsHrm(!fit.librePodsHrm),
                  hint: t.librePodsHrmHint),
            _switchRow(gc, PhosphorIconsRegular.waveform, t.voiceSetting, fit.voiceCoach, () {
              fit.toggleVoiceCoach();
              if (fit.voiceCoach) showVoiceSheet(context);
            }, hint: t.voiceSettingHint),
            _switchRow(gc, PhosphorIconsRegular.sun, t.keepScreenOn, fit.keepScreenOn, fit.toggleKeepScreenOn),
          ], more: {
            t.tuneSetting: _switchRow(
                gc, PhosphorIconsRegular.equalizer, t.tuneSetting, fit.muscleTune, fit.toggleMuscleTune,
                hint: t.tuneSettingHint),
            t.effortSetting: _choiceRow(
              context,
              gc,
              PhosphorIconsRegular.gauge,
              t.effortSetting,
              [
                ('', t.restOff, PhosphorIconsRegular.prohibit),
                ('rpe', 'RPE', PhosphorIconsRegular.gauge),
                ('rir', 'RIR', PhosphorIconsRegular.arrowCounterClockwise),
              ],
              () => fit.effortMode,
              fit.setEffortMode,
              hint: t.effortHint,
              rowHint: t.effortRowHint,
            ),
            if (NfcTags.available)
              t.nfcRow: _openRow(
                  gc, PhosphorIconsRegular.contactlessPayment, t.nfcRow, () => showNfcSheet(context),
                  value: fit.nfcTag ? t.nfcOn : t.nfcOff, hint: t.nfcRowHint),
            if (QuickTiles.available)
              t.qsRow: _openRow(gc, PhosphorIconsRegular.squaresFour, t.qsRow, () => showQuickTilesSheet(context),
                  hint: t.qsRowHint),
          }),
          _subhead(gc, t.routines),
          _card(gc, [
            _switchRow(gc, PhosphorIconsRegular.person, t.miniBodySetting, fit.showMiniBody, fit.toggleMiniBody),
            _switchRow(gc, PhosphorIconsRegular.stack, t.multiPlanSetting, fit.multiPlan, fit.toggleMultiPlan),
            _switchRow(gc, PhosphorIconsRegular.stairs, t.levelHintsSetting, fit.levelHints, fit.toggleLevelHints),
          ]),
          const SizedBox(height: 18),
          _linkGroup(gc, [
            (PhosphorIconsRegular.mapPin, t.placesLabel, fit.goPlaces),
          ]),
        ];
      case 'alerts':
        return [
          _card(gc, [
            if (!kIsWeb)
              _openRow(gc, PhosphorIconsRegular.bellSimple, t.trainReminder, () => _editTrainReminder(context),
                  value: _reminderValue(context), wide: true),
            if (onAndroid)
              _openRow(
                gc,
                PhosphorIconsRegular.musicNotes,
                t.notifSoundSetting,
                () => showAppSheet<void>(
                  context: context,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const _NotifSoundSheet(),
                ),
                value: NotifSound.uris.isEmpty ? t.notifSoundNormal : t.perfCustom,
              ),
            if (!kIsWeb)
              _openRow(gc, PhosphorIconsRegular.speakerHigh, t.alarmSound, () => _editAlarmSound(context),
                  value: fit.alarmSoundName ?? t.alarmDefaultName),
            _choiceRow(
              context,
              gc,
              PhosphorIconsRegular.vibrate,
              t.alarmStyleTitle,
              [
                ('loud', t.alarmStyleLoud, PhosphorIconsRegular.bellRinging),
                ('quiet', t.alarmStyleQuiet, PhosphorIconsRegular.bellSimpleSlash),
                ('vibrate', t.alarmStyleVibrate, PhosphorIconsRegular.vibrate),
              ],
              () => fit.alarmStyle,
              fit.setAlarmStyle,
              hint: t.alarmStyleHint,
            ),
            _switchRow(gc, PhosphorIconsRegular.sunDim, t.restGlowSetting, fit.restGlow, fit.toggleRestGlow),
            _switchRow(gc, PhosphorIconsRegular.bellSimple, t.toastSoundSetting, fit.toastSound, fit.toggleToastSound),
            if (!kIsWeb && !fit.alarmAllowed) ...[
              const SizedBox(height: 14),
              _alarmWarning(context, gc),
              const SizedBox(height: 14),
            ],
          ]),
        ];
      case 'home':
        return [
          HomeCardsPanel(found: (label, row) => _Flash(label: label, child: row)),
          const SizedBox(height: 14),
          _card(gc, [
            if (fit.stepsAvailable)
              _openRow(gc, PhosphorIconsRegular.heartbeat, t.healthSetting, () => showHealthPicker(context),
                  value: fit.healthShown.isEmpty && !fit.stepsOn
                      ? null
                      : '${fit.healthMetrics.length + (fit.stepsOn ? 1 : 0)}'),
            _switchRow(gc, PhosphorIconsRegular.forkKnife, t.nutritionBeta, fit.nutritionBeta,
                () => fit.setNutritionBeta(!fit.nutritionBeta)),
            _switchRow(gc, PhosphorIconsRegular.thermometerSimple, t.recoveryTitle, fit.recoveryOn,
                () => fit.setRecoveryOn(!fit.recoveryOn),
                hint: t.recoverySettingHint),
            _switchRow(gc, PhosphorIconsRegular.qrCode, t.gymPass, fit.passOn, fit.togglePass),
          ]),
        ];
      case 'data':
        return [
          if (kIsWeb && ServerLink.instance.available) ...[
            const ServerCard(),
            const SizedBox(height: 12),
          ],
          _Flash(label: t.importFromApp, child: ImportCard(onTap: () => _openImportApps(context))),
          const SizedBox(height: 12),
          _linkGroup(gc, [
              (PhosphorIconsRegular.fileCsv, t.exportCsv, () => _exportCsv(context)),
              (PhosphorIconsRegular.fileText, t.reportTitle, () => showReportSheet(context)),
              (PhosphorIconsRegular.fileZip, t.exportBackup, () => _exportBackup(context)),
              (PhosphorIconsRegular.downloadSimple, t.importBackup, () => _importBackup(context)),
              if (AutoBackup.instance.supported)
                (PhosphorIconsRegular.clockCounterClockwise, t.autoBackup, () => showAutoBackupSheet(context)),
              if (WatchLink.instance.available) (PhosphorIconsRegular.watch, t.watchRow, () => showWatchSheet(context)),
              (PhosphorIconsRegular.export, t.stravaRow, () => showStravaSheet(context)),
              (PhosphorIconsRegular.barbell, t.clearWorkouts, () => _clearWorkouts(context)),
              (PhosphorIconsRegular.trash, t.resetData, () => _resetAll(context)),
          ], danger: (AutoBackup.instance.supported ? 6 : 5) + (WatchLink.instance.available ? 1 : 0)),
        ];
      default:
        return const [];
    }
  }

  Widget _subhead(GymColors gc, String label, {double top = 18}) => Padding(
        padding: EdgeInsets.fromLTRB(6, top, 0, 10),
        child: Text(label.toUpperCase(),
            style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
      );

  Widget _card(GymColors gc, List<Widget> rows, {Map<String, Widget> more = const {}}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(26)),
        child: Column(children: [...rows, if (more.isNotEmpty) _More(more)]),
      );

  Widget _switchRow(GymColors gc, IconData icon, String label, bool on, VoidCallback onTap, {String? hint}) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _prefRow(gc, icon, label, TinySwitch(on: on), hint: hint),
      );

  Widget _openRow(GymColors gc, IconData icon, String label, VoidCallback onTap,
      {String? value, Widget? lead, String? hint, bool wide = false}) {
    final text = value == null
        ? null
        : Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: AppTheme.f(13, weight: FontWeight.w600, color: gc.textSecondary));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: _prefRow(
        gc,
        icon,
        label,
        Row(mainAxisSize: MainAxisSize.min, children: [
          ?lead,
          if (text != null)
            if (wide)
              Flexible(child: text)
            else
              Builder(
                builder: (context) => ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: math.min(128, MediaQuery.sizeOf(context).width * 0.32)),
                  child: text,
                ),
              ),
          const SizedBox(width: 6),
          Icon(PhosphorIconsRegular.caretRight, size: 15, color: gc.textTertiary),
        ]),
        hint: hint,
      ),
    );
  }

  Widget _restRow(BuildContext context, GymColors gc, IconData icon, String label, int Function() now,
      void Function(int) set, {int step = 15, int max = 600, int? from, String? zero}) {
    final sec = now();
    return _prefRow(
      gc,
      icon,
      label,
      StepperControl(
        value: sec == 0 ? zero ?? t.restOff : clockLabel(sec),
        minWidth: 48,
        btnSize: 28,
        gap: 10,
        fontSize: 14,
        onDec: () => set(now() - step),
        onInc: () => set(now() == 0 && from != null ? from : now() + step),
        onEdit: () async {
          final v = await askRuler(context,
              title: label,
              value: now().toDouble(),
              min: 0,
              max: max.toDouble(),
              step: 5,
              majorEvery: 6,
              format: (v) => clockLabel(v.round()),
              tickLabel: (v) => clockLabel(v.round()));
          if (v != null) set(v.round());
        },
      ),
    );
  }

  static String _sectionTitle(String id) => switch (id) {
        'general' => t.sectionGeneral,
        'training' => t.sectionTraining,
        'alerts' => t.sectionAlerts,
        'home' => t.sectionHome,
        'data' => t.sectionData,
        _ => t.aboutGymmane,
      };

  static String sectionTitleOf(String id) => _sectionTitle(id);

  List<(String, String)> get searchRows => [
        for (final c in _categories())
          for (final r in c.rows) (c.id, r.$1),
      ];

  List<_Category> _categories() {
    return [
      _Category('general', PhosphorIconsRegular.slidersHorizontal, _sectionTitle('general'), [
        (t.theme, PhosphorIconsRegular.moon),
        (t.background, PhosphorIconsRegular.image),
        if (AppIcon.available) (t.appIcon, PhosphorIconsRegular.appWindow),
        (t.textSizeSetting, PhosphorIconsRegular.textAa),
        (t.unitsLabel, PhosphorIconsRegular.scales),
        (t.lengthUnitsLabel, PhosphorIconsRegular.ruler),
        (t.weekStartSetting, PhosphorIconsRegular.calendarBlank),
        (t.dayStartSetting, PhosphorIconsRegular.moonStars),
        (t.streakByGoalSetting, PhosphorIconsRegular.flame),
        (t.heatRangeSetting, PhosphorIconsRegular.calendarDots),
        if (fit.festiveSeason) (t.festiveSetting, PhosphorIconsRegular.snowflake),
        (t.heatmapLabelsSetting, PhosphorIconsRegular.gridNine),
        (t.perfSetting, PhosphorIconsRegular.lightning),
        (t.aiSetting, PhosphorIconsRegular.sparkle),
      ]),
      _Category('training', PhosphorIconsRegular.barbell, _sectionTitle('training'), [
        (t.workoutsGoBy, PhosphorIconsRegular.repeat),
        (t.restTimer, PhosphorIconsRegular.timer),
        (t.miniRest, PhosphorIconsRegular.timer),
        (t.changeRest, PhosphorIconsRegular.timer),
        (t.sideRest, PhosphorIconsRegular.arrowsLeftRight),
        (t.effortSetting, PhosphorIconsRegular.gauge),
        (t.weightStepSetting, PhosphorIconsRegular.barbell),
        (t.autoProgressSetting, PhosphorIconsRegular.trendUp),
        (t.deloadSetting, PhosphorIconsRegular.feather),
        (t.voiceSetting, PhosphorIconsRegular.waveform),
        if (NfcTags.available) (t.nfcRow, PhosphorIconsRegular.contactlessPayment),
        if (QuickTiles.available) (t.qsRow, PhosphorIconsRegular.squaresFour),
        (t.keepScreenOn, PhosphorIconsRegular.sun),
        if (HeartStrap.available) (t.hrStrapSetting, PhosphorIconsRegular.heartbeat),
        if (LibrePodsHrm.found || fit.librePodsHrm) (t.librePodsHrmSetting, PhosphorIconsRegular.headphones),
        (t.tuneSetting, PhosphorIconsRegular.equalizer),
        (t.miniBodySetting, PhosphorIconsRegular.person),
        (t.multiPlanSetting, PhosphorIconsRegular.stack),
        (t.levelHintsSetting, PhosphorIconsRegular.stairs),
        (t.placesLabel, PhosphorIconsRegular.mapPin),
      ]),
      _Category('alerts', PhosphorIconsRegular.bellSimple, _sectionTitle('alerts'), [
        (t.trainReminder, PhosphorIconsRegular.bellSimple),
        (t.notifSoundSetting, PhosphorIconsRegular.musicNotes),
        (t.alarmSound, PhosphorIconsRegular.speakerHigh),
        (t.alarmStyleTitle, PhosphorIconsRegular.vibrate),
        (t.restGlowSetting, PhosphorIconsRegular.sunDim),
        (t.toastSoundSetting, PhosphorIconsRegular.bellSimple),
      ]),
      _Category('home', PhosphorIconsRegular.house, _sectionTitle('home'), [
        for (final (label, _, _) in homeCardRows()) (label, PhosphorIconsRegular.house),
        if (fit.homeCards.length > 1) (t.homeOrderRow, PhosphorIconsRegular.arrowsDownUp),
        (health(t.stepsSetting), PhosphorIconsRegular.footprints),
        (t.healthSetting, PhosphorIconsRegular.heartbeat),
        (t.nutritionBeta, PhosphorIconsRegular.forkKnife),
        (t.recoveryTitle, PhosphorIconsRegular.thermometerSimple),
        (t.gymPass, PhosphorIconsRegular.qrCode),
      ]),
      _Category('data', PhosphorIconsRegular.database, _sectionTitle('data'), [
        (t.exportCsv, PhosphorIconsRegular.fileCsv),
        (t.reportTitle, PhosphorIconsRegular.fileText),
        (t.exportBackup, PhosphorIconsRegular.fileZip),
        (t.importBackup, PhosphorIconsRegular.downloadSimple),
        (t.autoBackup, PhosphorIconsRegular.clockCounterClockwise),
        if (WatchLink.instance.available) (t.watchRow, PhosphorIconsRegular.watch),
        (t.importFromApp, PhosphorIconsRegular.arrowSquareIn),
        (t.stravaRow, PhosphorIconsRegular.export),
        (t.clearWorkouts, PhosphorIconsRegular.barbell),
        (t.resetData, PhosphorIconsRegular.trash),
      ]),
      _Category('about', PhosphorIconsRegular.info, t.aboutGymmane, [(t.aboutGymmane, PhosphorIconsRegular.info)]),
    ];
  }

  static final ValueNotifier<String> _desk = ValueNotifier('general');
  static bool _deskOn = false;
  static bool _exporting = false;

  static void _openCategory(String id) {
    if (_deskOn) {
      _desk.value = id;
    } else if (id == 'about') {
      fit.goAbout();
    } else {
      fit.pushRoute('preferences/$id');
    }
  }

  Widget _prefRow(GymColors gc, IconData icon, String label, Widget control, {String? hint}) {
    if (hint == null) {
      return _Flash(label: label, child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              _rowIcon(gc, icon),
              Expanded(child: WholeWords(label, style: AppTheme.f(14.5, weight: FontWeight.w500, color: gc.text))),
              const SizedBox(width: 12),
              control,
            ],
          ),
        ),
      ));
    }
    return _Flash(label: label, child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            _rowIcon(gc, icon),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WholeWords(label, style: AppTheme.f(14.5, weight: FontWeight.w500, color: gc.text)),
                  const SizedBox(height: 3),
                  Text(hint,
                      style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.3)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            control,
          ],
        ),
      ),
    ));
  }

  Widget _choiceRow(
    BuildContext context,
    GymColors gc,
    IconData icon,
    String label,
    List<(String, String, IconData)> options,
    String Function() current,
    void Function(String) onPick, {
    String? hint,
    String? rowHint,
  }) {
    final now = current();
    final shown = options.firstWhere((o) => o.$1 == now, orElse: () => options.first);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _choiceSheet(context, label, options, current, onPick, hint: hint),
      child: _prefRow(
        gc,
        icon,
        label,
        hint: rowHint,
        Row(mainAxisSize: MainAxisSize.min, children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 128),
            child: Text(
              shown.$2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: AppTheme.f(13, weight: FontWeight.w600, color: gc.textSecondary),
            ),
          ),
          const SizedBox(width: 6),
          Icon(PhosphorIconsRegular.caretRight, size: 15, color: gc.textTertiary),
        ]),
      ),
    );
  }

  void _choiceSheet(
    BuildContext context,
    String title,
    List<(String, String, IconData)> options,
    String Function() current,
    void Function(String) onPick, {
    String? hint,
  }) {
    showAppSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheet) => AnimatedBuilder(
        animation: fit,
        builder: (sheet, _) {
          final gc = sheet.gc;
          final now = current();
          return Container(
            padding: sheetPad(sheet),
            decoration: sheetDecoration(gc),
            child: SheetScroll(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SheetHandle(),
                  const SizedBox(height: 16),
                  SheetTitle(title),
                  const SizedBox(height: 14),
                  OptionGroup([
                    for (final o in options)
                      OptionItem(
                        o.$2,
                        icon: o.$3,
                        selected: now == o.$1,
                        onTap: () {
                          onPick(o.$1);
                          Navigator.of(sheet).pop();
                        },
                      ),
                  ]),
                  if (hint != null) ...[
                    const SizedBox(height: 12),
                    Text(hint,
                        textAlign: TextAlign.center,
                        style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary, height: 1.4)),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static String _perfName(String level) => switch (level) {
        'lite' => t.perfLite,
        'balanced' => t.perfBalanced,
        'max' => t.perfMax,
        _ => t.perfCustom,
      };

  Future<void> _switchGraphics(BuildContext context) async {
    final ok = await askConfirm(context,
        title: t.gfxRestartTitle, body: t.gfxRestartBody, confirmLabel: t.gfxRestart);
    if (!ok) return;
    fit.persistNow();
    await GraphicsMode.restartWith(!GraphicsMode.compat);
  }

  void _performanceSheet(BuildContext context) {
    fit.readDisplay();
    showAppSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheet) => AnimatedBuilder(
        animation: fit,
        builder: (sheet, _) {
          final gc = sheet.gc;
          final level = fit.perfLevel;
          final hz = fit.maxRefresh.round();
          Widget toggle(IconData icon, String label, String hint, bool on, VoidCallback flip) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  flip();
                },
                child: _prefRow(gc, icon, label, TinySwitch(on: on), hint: hint),
              );
          return AppSheet(children: [
            SheetTitle(t.perfSetting, subtitle: t.perfSheetHint),
            const SizedBox(height: 16),
            OptionGroup([
              for (final l in SettingsState.perfLevels)
                OptionItem(
                  _perfName(l),
                  icon: switch (l) {
                    'lite' => PhosphorIconsRegular.leaf,
                    'balanced' => PhosphorIconsRegular.scales,
                    _ => PhosphorIconsRegular.lightning,
                  },
                  detail: switch (l) {
                    'lite' => t.perfLiteHint,
                    'balanced' => t.perfBalancedHint,
                    _ => t.perfMaxHintNoHz,
                  },
                  selected: level == l,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    fit.setPerfLevel(l);
                  },
                ),
            ]),
            _subhead(gc, t.perfTweak, top: 22),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(22)),
              child: Column(children: [
                toggle(PhosphorIconsRegular.drop, t.blurSetting, t.blurSettingHint, fit.blurOn,
                    () => fit.setBlur(!fit.blurOn)),
                if (fit.blurOn)
                  toggle(PhosphorIconsRegular.dropHalf, t.perfFine, t.perfFineHint, fit.fineOn,
                      () => fit.setFine(!fit.fineOn)),
                if (fit.canHighRefresh)
                  toggle(PhosphorIconsRegular.deviceMobile, t.perfHz(hz), t.perfHzHint, fit.highRefresh,
                      () => fit.setHighRefresh(!fit.highRefresh)),
                toggle(PhosphorIconsRegular.waveSine, t.calmMotionSetting, t.calmMotionHint, fit.calmMotion,
                    () => fit.setCalmMotion(!fit.calmMotion)),
                if (GraphicsMode.available)
                  toggle(PhosphorIconsRegular.textAa, t.gfxCompat, t.gfxCompatHint, GraphicsMode.compat,
                      () => _switchGraphics(sheet)),
              ]),
            ),
          ]);
        },
      ),
    );
  }

  Widget _rowIcon(GymColors gc, IconData icon, {Color? color}) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 14),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: (color ?? gc.text).withValues(alpha: 0.09),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 17, color: color ?? gc.text),
        ),
      );

  Widget _linkGroup(GymColors gc, List<(IconData, String, VoidCallback)> items, {int? danger}) {
    return Container(
      decoration: BoxDecoration(
        color: gc.bgRaised,
        borderRadius: BorderRadius.circular(26),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++)
            _Flash(label: items[i].$2, child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: items[i].$3,
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  border: i < items.length - 1
                      ? Border(bottom: BorderSide(color: gc.border.withValues(alpha: 0.6)))
                      : null,
                ),
                child: Row(
                  children: [
                    _rowIcon(gc, items[i].$1, color: danger != null && i >= danger ? gc.danger : null),
                    Expanded(
                      child: Text(items[i].$2,
                          style: AppTheme.f(14.5,
                              weight: FontWeight.w500, color: danger != null && i >= danger ? gc.danger : gc.text)),
                    ),
                    Icon(PhosphorIconsRegular.caretRight, size: 15, color: gc.textTertiary),
                  ],
                ),
              ),
            )),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context, String name, String mime, String subject,
      Future<Uint8List> Function() make) async {
    if (_exporting) return;
    _exporting = true;
    final dot = name.lastIndexOf('.'), stamp = DateTime.now().toIso8601String().split('T').first;
    try {
      final bytes = await make();
      if (!context.mounted) return;
      await shareFile('${name.substring(0, dot)}-$stamp${name.substring(dot)}', bytes, mime: mime, subject: subject);
    } catch (_) {
      if (context.mounted) _snack(context, t.saveTrouble, ok: false);
    } finally {
      _exporting = false;
    }
  }

  Future<void> _exportCsv(BuildContext context) async {
    if (!fit.hasData) {
      _snack(context, t.nothingToExport, ok: false);
      return;
    }
    await _export(context, 'gymmane-workouts.csv', 'text/csv', 'GymMane workouts',
        () async => utf8Bytes(fit.exportCsv()));
  }

  Future<void> _clearWorkouts(BuildContext context) async {
    if (fit.sessions.isEmpty) {
      _snack(context, t.clearWorkoutsNone, ok: false);
      return;
    }
    final ok = await askConfirm(
      context,
      title: t.clearWorkoutsTitle(fit.sessions.length),
      body: t.clearWorkoutsBody,
      confirmLabel: t.clearWorkoutsConfirm,
      danger: true,
    );
    if (!ok) return;
    fit.clearWorkouts();
    if (context.mounted) _snack(context, t.clearWorkoutsDone);
  }

  Future<void> _resetAll(BuildContext context) async {
    final ok = await askConfirm(
      context,
      title: t.resetTitle,
      body: t.resetBody,
      confirmLabel: t.resetConfirm,
      danger: true,
    );
    if (!ok) return;
    fit.resetAllData();
    final sync = AutoBackup.instance;
    if (sync.mode == AutoBackupMode.sync) sync.setMode(AutoBackupMode.off);
    sync.forgetHistory();
    if (context.mounted) _snack(context, t.resetDone);
  }

  Future<void> _exportBackup(BuildContext context) =>
      _export(context, 'gymmane-backup.zip', 'application/zip', 'GymMane backup', buildBackupZip);

  Future<void> _importBackup(BuildContext context) async {
    final ok = await askConfirm(
      context,
      title: t.importBackup,
      body: t.importHint,
      confirmLabel: t.chooseFile,
    );
    if (!ok) return;

    Uint8List? bytes;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip', 'json'],
        withData: true,
      );
      if (result == null) return;
      final picked = result.files.single;
      bytes = picked.bytes ?? (picked.path == null ? null : await File(picked.path!).readAsBytes());
    } catch (_) {
      bytes = null;
    }

    if (!context.mounted) return;
    if (bytes == null) {
      _snack(context, t.backupFailed, ok: false);
      return;
    }
    final success = looksLikeZip(bytes)
        ? await restoreBackupZip(bytes)
        : await restoreBackupJson(utf8.decode(bytes, allowMalformed: true));
    if (success) AutoBackup.instance.forgetHistory();
    if (context.mounted) {
      _snack(context, success ? t.backupImported : t.backupFailed, ok: success);
    }
  }

  Widget _alarmWarning(BuildContext context, GymColors gc) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: fit.openNotificationSettings,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: gc.accentSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: gc.accent.withValues(alpha: .3)),
        ),
        child: Row(children: [
          Icon(PhosphorIconsRegular.bellSlash, size: 18, color: gc.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.alarmBlockedTitle,
                    style: AppTheme.f(13, weight: FontWeight.w600, color: gc.text)),
                const SizedBox(height: 2),
                Text(t.alarmBlockedBody, style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(t.alarmBlockedAction,
              style: AppTheme.f(12, weight: FontWeight.w700, color: gc.accent, letterSpacing: 1)),
        ]),
      ),
    );
  }

  void _openImportApps(BuildContext context) {
    showAppSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheet) {
        final gc = sheet.gc;
        return Container(
          padding: sheetPad(sheet),
          decoration: sheetDecoration(gc),
          child: SheetScroll(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                const SizedBox(height: 16),
                SheetTitle(t.importFromApp),
                const SizedBox(height: 16),
                Text(t.importApps,
                    style: AppTheme.f(10, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.5)),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: ColoredBox(
                    color: gc.bgRaised2,
                    child: Column(children: [
                      for (final (i, (name, what)) in [
                        ('Hevy', 'workout_data.csv'),
                        ('Strong', 'strong.csv'),
                        ('Lyfta', 'LyftaExport.csv'),
                        ('Fitbod', '.csv'),
                        ('Liftosaur', '.csv'),
                        ('JEFIT', '.csv'),
                        ('StrongLifts', '.csv'),
                        ('FitNotes', '.fitnotes'),
                        ('Flex · Flexify', '.csv · .db · .zip'),
                        ('GymKeeper', '.dbi · .zip'),
                        ('openGym', '.json · .zip'),
                        ('Garmin', '.fit · .zip'),
                        ('openScale', '.csv'),
                        ('CSV', ''),
                      ].indexed) ...[
                        if (i > 0) Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: gc.border.withValues(alpha: 0.6)),
                        _appRow(gc, name, what.isEmpty ? t.importOtherCsv : what),
                      ],
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                Text(t.importAppsHint, style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary, height: 1.4)),
                const SizedBox(height: 18),
                PrimaryButton(
                  label: t.chooseFile,
                  onTap: () {
                    Navigator.pop(sheet);
                    _importFromApp(context);
                  },
                ),
                const SizedBox(height: 10),
                GhostButton(
                  label: t.hevyPasteRow,
                  icon: PhosphorIconsRegular.clipboardText,
                  onTap: () {
                    Navigator.pop(sheet);
                    showHevyPasteSheet(context, onImport: (r) => _applyImport(context, r));
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _appRow(GymColors gc, String name, String what) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.6),
              child: Text(name, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(what,
                  textAlign: TextAlign.right,
                  style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.35)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _importFromApp(BuildContext context) async {
    final others = <Uint8List>[];
    final fits = <Uint8List>[];
    final gpxs = <String>[];
    try {
      final result = await FilePicker.platform.pickFiles(withData: true, allowMultiple: true);
      if (result == null || result.files.isEmpty) return;
      for (final picked in result.files) {
        final read = picked.bytes ?? (picked.path == null ? null : await File(picked.path!).readAsBytes());
        if (read == null) continue;
        if (looksLikeFit(read)) {
          fits.add(read);
        } else if (looksLikeGpx(read)) {
          gpxs.add(utf8.decode(read, allowMalformed: true));
        } else {
          others.add(read);
        }
      }
    } catch (_) {
      others.clear();
    }
    final found = <ImportResult>[];
    for (final (i, bytes) in [if (others.isEmpty || fits.isNotEmpty || gpxs.isNotEmpty) null, ...others].indexed) {
      if (!context.mounted) return;
      try {
        await _readImport(context, bytes, i == 0 ? fits : [], i == 0 ? gpxs : [], found.add);
      } catch (_) {
        if (context.mounted) _snack(context, t.importReadFailed, ok: false);
      }
    }
    if (found.isEmpty || !context.mounted) return;
    try {
      _applyImport(
          context,
          ImportResult(found.first.format, [for (final f in found) ...f.sessions],
              weights: [for (final f in found) ...f.weights]));
    } catch (_) {
      _snack(context, t.importReadFailed, ok: false);
    }
  }

  Future<void> _readImport(BuildContext context, Uint8List? bytes, List<Uint8List> fits, List<String> gpxs,
      void Function(ImportResult) found) async {
    if (bytes != null && fits.isEmpty && gpxs.isEmpty && bytes.length > 2 && bytes[0] == 0x50 && bytes[1] == 0x4B) {
      fits.addAll(fitFilesFromZip(bytes));
      gpxs.addAll(gpxFilesFromZip(bytes));
    }
    if (fits.isNotEmpty || gpxs.isNotEmpty) {
      final parsed = [
        ...parseFitFiles(fits, unknownName: t.recapCardLift).sessions,
        ...parseGpxFiles(gpxs).sessions,
      ];
      found(ImportResult(ImportFormat.gpx, parsed));
      return;
    }
    if (bytes == null) {
      _snack(context, t.importReadFailed, ok: false);
      return;
    }

    if (RealmDb.looksLikeRealm(bytes)) {
      final parsed = parseGymKeeper(bytes);
      if (parsed == null) {
        _snack(context, t.importUnknownFormat, ok: false);
        return;
      }
      found(parsed);
      return;
    }

    if (SqliteDb.looksLikeSqlite(bytes)) {
      final parsed = parseFitNotes(bytes) ?? parseFlex(bytes);
      if (parsed == null) {
        _snack(context, t.importUnknownFormat, ok: false);
        return;
      }
      found(parsed);
      return;
    }

    String? raw;
    try {
      if (bytes.length > 2 && bytes[0] == 0x50 && bytes[1] == 0x4B) {
        final flex = parseFlexZip(bytes) ?? parseGymKeeperZip(bytes);
        if (flex != null) {
          found(flex);
          return;
        }
        raw = openGymBackupFromZip(bytes) ?? weightCsvFromZip(bytes);
        if (raw == null) {
          _snack(context, t.importZipNoWeights, ok: false);
          return;
        }
      } else {
        raw = decodeImportText(bytes);
      }
    } catch (_) {
      raw = null;
    }
    if (!context.mounted) return;
    if (raw == null) {
      _snack(context, t.importReadFailed, ok: false);
      return;
    }
    final format = detectFormat(raw);
    if (format == ImportFormat.unknown) {
      _snack(context, t.importUnknownFormat, ok: false);
      return;
    }
    var isLb = fit.isLb;
    if (needsUnitChoice(raw)) {
      final choice = await _askImportUnit(context);
      if (choice == null) return;
      isLb = choice;
    }
    if (!context.mounted) return;
    found(parseImport(raw, isLb: isLb));
  }

  void _applyImport(BuildContext context, ImportResult parsed) {
    final sessions = fit.importParsedSessions(parsed.sessions);
    final weights = fit.importParsedWeights(parsed.weights);
    if (!context.mounted) return;
    _snack(context, _importSummary(sessions, weights));
  }

  String _importSummary(int sessions, int weights) {
    if (sessions > 0 && weights > 0) return '${t.importDone(sessions)} · ${t.importWeights(weights)}';
    if (sessions > 0) return t.importDone(sessions);
    if (weights > 0) return t.importWeights(weights);
    return t.importNothing;
  }

  Future<bool?> _askImportUnit(BuildContext context) {
    final gc = context.gc;
    return showAppDialog<bool>(
      context: context,
      builder: (dctx) => appDialog(
        gc,
        title: Text(t.importUnitTitle, style: AppTheme.f(18, weight: FontWeight.w700, color: gc.text)),
        content: Text(t.importUnitBody, style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary)),
        actions: [
          dialogAction('kg', gc.accent, () => Navigator.of(dctx).pop(false)),
          dialogAction('lb', gc.accent, () => Navigator.of(dctx).pop(true)),
        ],
      ),
    );
  }

  String _clockLabel(BuildContext context, int minuteOfDay) =>
      TimeOfDay(hour: minuteOfDay ~/ 60, minute: minuteOfDay % 60).format(context);

  bool get _courseReminds => fit.remindsAtFree && fit.weeklyPlan.isEmpty && !fit.rotating;

  String _reminderValue(BuildContext context) {
    if (fit.trainReminderMin == null) return t.photoEveryOff;
    if (_courseReminds) return t.freeTimes;
    if (!fit.smartReminder) return _clockLabel(context, fit.trainReminderMin!);
    return _habitLabel(context) ?? t.reminderSmart;
  }

  String? _habitLabel(BuildContext context) {
    final days = fit.usualWeekdays;
    final at = fit.usualStartMinute;
    if (days.isEmpty || at == null) return null;
    final initials = days.map(t.weekdayInitial).join(' ');
    return '$initials · ${_clockLabel(context, at)}';
  }

  void _editTrainReminder(BuildContext context) {
    var minutes = fit.trainReminderMin ?? 19 * 60;
    var smart = fit.smartReminder;
    var again = fit.trainAgainMin;
    showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final gc = sheet.gc;
        return StatefulBuilder(
          builder: (sheet, setSheet) => Container(
            decoration: sheetDecoration(gc),
            clipBehavior: Clip.antiAlias,
            child: SheetScroll(padding: sheetPad(sheet), child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: SheetTitle(t.trainReminder)),
                  if (smart || _courseReminds)
                    const SizedBox(height: 36)
                  else
                    RoundAction(
                      label: t.reminderExactTime,
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: sheet,
                          initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
                          initialEntryMode: TimePickerEntryMode.inputOnly,
                          helpText: t.reminderExactTime,
                        );
                        if (picked != null && sheet.mounted) {
                          setSheet(() => minutes = picked.hour * 60 + picked.minute);
                        }
                      },
                      child: Icon(PhosphorIconsRegular.pencilSimple, size: 16, color: gc.text),
                    ),
                ]),
                const SizedBox(height: 16),
                if (_courseReminds)
                  Text(t.reminderFree, style: AppTheme.f(16, weight: FontWeight.w700, color: gc.text, height: 1.4))
                else ...[
                Center(
                  child: SegToggle([
                    SegOption(t.reminderFixed, !smart, () => setSheet(() => smart = false)),
                    SegOption(t.reminderSmart, smart, () => setSheet(() => smart = true)),
                  ]),
                ),
                const SizedBox(height: 18),
                if (smart) ...[
                  Text(_habitLabel(sheet) ?? t.reminderSmartEmpty,
                      textAlign: TextAlign.center,
                      style: _habitLabel(sheet) == null
                          ? AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary)
                          : AppTheme.f(22, weight: FontWeight.w700, color: gc.ember)),
                  const SizedBox(height: 12),
                  Text(t.reminderSmartHint,
                      textAlign: TextAlign.center,
                      style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
                ] else ...[
                Directionality(textDirection: TextDirection.ltr, child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    StepperControl(
                      value: (minutes ~/ 60).toString().padLeft(2, '0'),
                      minWidth: 34,
                      btnSize: 30,
                      gap: 10,
                      fontSize: 22,
                      onDec: () => setSheet(() => minutes = (minutes - 60 + 1440) % 1440),
                      onInc: () => setSheet(() => minutes = (minutes + 60) % 1440),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(':',
                          style: AppTheme.f(22, weight: FontWeight.w700, color: gc.textTertiary)),
                    ),
                    StepperControl(
                      value: (minutes % 60).toString().padLeft(2, '0'),
                      minWidth: 34,
                      btnSize: 30,
                      gap: 10,
                      fontSize: 22,
                      onDec: () => setSheet(() => minutes = (minutes - 15 + 1440) % 1440),
                      onInc: () => setSheet(() => minutes = (minutes + 15) % 1440),
                    ),
                  ],
                )),
                const SizedBox(height: 8),
                Text(_clockLabel(sheet, minutes),
                    textAlign: TextAlign.center,
                    style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.ember)),
                const SizedBox(height: 14),
                Text(fit.remindsAtFree ? t.reminderOwn : t.trainReminderHint,
                    textAlign: TextAlign.center,
                    style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
                ],
                ],
                const SizedBox(height: 20),
                Container(height: 1, color: gc.border),
                const SizedBox(height: 16),
                Text(t.trainAgainLabel,
                    textAlign: TextAlign.center,
                    style: AppTheme.f(13, weight: FontWeight.w700, color: gc.text)),
                const SizedBox(height: 10),
                Center(
                  child: SegToggle([
                    for (final m in SettingsState.trainAgainOptions)
                      SegOption(m == 0 ? t.trainAgainOff : t.trainAgainAfter(m ~/ 60), again == m,
                          () => setSheet(() => again = m)),
                  ]),
                ),
                const SizedBox(height: 8),
                Text(t.trainAgainHint,
                    textAlign: TextAlign.center,
                    style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary, height: 1.4)),
                const SizedBox(height: 18),
                PrimaryButton(
                  label: t.save,
                  onTap: () {
                    fit.setSmartReminder(smart);
                    fit.setTrainAgain(again);
                    fit.setTrainReminder(minutes);
                    fit.askAlarmPermission(force: true);
                    Navigator.of(sheet).pop();
                  },
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    fit.setTrainReminder(null);
                    Navigator.of(sheet).pop();
                  },
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    child: Text(t.photoEveryOff,
                        style: AppTheme.f(13,
                            weight: FontWeight.w600, color: gc.textSecondary, letterSpacing: 1)),
                  ),
                ),
              ],
            )),
          ),
        );
      },
    );
  }

  String _bgName(String pattern) => switch (pattern) {
        'none' => t.bgNone,
        'grid' => t.bgGrid,
        'photo' => t.bgPhoto,
        _ => t.bgDots,
      };

  void _editBackground(BuildContext context) {
    showAppSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheet) {
        final gc = sheet.gc;
        return StatefulBuilder(
          builder: (sheet, setSheet) {
            final photo = fit.bgPhotoPath;
            return Container(
              padding: sheetPad(sheet),
              decoration: sheetDecoration(gc),
              child: SheetScroll(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SheetHandle(),
                    const SizedBox(height: 16),
                    SheetTitle(t.background),
                    const SizedBox(height: 14),
                    OptionGroup([
                      for (final (pattern, icon) in const [
                        ('none', PhosphorIconsRegular.square),
                        ('dots', PhosphorIconsRegular.dotsNine),
                        ('grid', PhosphorIconsRegular.gridFour),
                      ])
                        OptionItem(
                          _bgName(pattern),
                          icon: icon,
                          selected: fit.bgPattern == pattern,
                          onTap: () => setSheet(() => fit.setBgPattern(pattern)),
                        ),
                      if (photo != null)
                        OptionItem(
                          t.bgPhoto,
                          selected: fit.bgPattern == 'photo',
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: FileThumb(photo,
                                width: 26,
                                height: 20,
                                errorBuilder: (_, _, _) => const SizedBox(width: 26, height: 20)),
                          ),
                          onTap: () => setSheet(() => fit.setBgPattern('photo')),
                        ),
                    ]),
                    const SizedBox(height: 16),
                    if (photo != null) ...[
                      Text(t.bgDim,
                          style: AppTheme.f(10, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.5)),
                      const SizedBox(height: 8),
                      Center(
                        child: SegToggle([
                          SegOption(t.dimSoft, fit.bgDim < 0.5, () => setSheet(() => fit.setBgDim(0.4))),
                          SegOption(t.dimMedium, fit.bgDim >= 0.5 && fit.bgDim < 0.65,
                              () => setSheet(() => fit.setBgDim(0.55))),
                          SegOption(t.dimStrong, fit.bgDim >= 0.65, () => setSheet(() => fit.setBgDim(0.72))),
                        ]),
                      ),
                      const SizedBox(height: 14),
                    ],
                    GhostButton(
                      label: photo == null ? t.bgPhotoPick : t.bgPhotoChange,
                      icon: PhosphorIconsRegular.image,
                      onTap: () async {
                        await _pickBackground(context);
                        if (sheet.mounted) setSheet(() {});
                      },
                    ),
                    if (photo != null) ...[
                      const SizedBox(height: 6),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setSheet(fit.clearBgPhoto),
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          child: Text(t.bgPhotoRemove,
                              style: AppTheme.f(13, weight: FontWeight.w600, color: gc.accent)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(t.bgPhotoHint,
                        textAlign: TextAlign.center,
                        style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary, height: 1.4)),
                    const SizedBox(height: 16),
                    PrimaryButton(label: t.done, onTap: () => Navigator.of(sheet).pop()),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _pickBackground(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.image);
      final path = result?.files.single.path;
      if (path == null) return;
      final before = fit.bgPhoto;
      await fit.setBgPhoto(path);
      if (fit.bgPhoto == before && context.mounted) showSaveTrouble(context);
    } catch (_) {}
  }

  void _editAlarmSound(BuildContext context) {
    showAppSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _AlarmSoundSheet(
        onPreview: () => RestAlarm.instance.preview(),
        onChoose: () async {
          Navigator.of(context).pop();
          await _pickAlarmSound(context);
        },
        onReset: fit.alarmSound == null
            ? null
            : () async {
                Navigator.of(context).pop();
                await fit.clearAlarmSound();
                if (context.mounted) _snack(context, t.alarmChangedDefault);
              },
      ),
    ).whenComplete(RestAlarm.instance.stopSound);
  }

  Future<void> _pickAlarmSound(BuildContext context) async {
    String? path;
    String? name;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: AlarmStore.audioExtensions,
      );
      if (result == null) return;
      final picked = result.files.single;
      path = picked.path;
      name = picked.name;
    } catch (_) {
      path = null;
    }
    if (!context.mounted) return;
    if (path == null) {
      _snack(context, t.alarmInvalid, ok: false);
      return;
    }

    final dur = await RestAlarm.instance.probeDuration(path);
    if (!context.mounted) return;
    if (dur == null) {
      _snack(context, t.alarmInvalid, ok: false);
      return;
    }
    if (dur > AlarmStore.maxDuration) {
      _snack(context, t.alarmTooLong, ok: false);
      return;
    }
    final basename = await AlarmStore.importSound(path);
    if (!context.mounted) return;
    if (basename == null) {
      _snack(context, t.alarmInvalid, ok: false);
      return;
    }
    final display = _prettyName(name ?? basename);
    fit.setAlarmSound(basename, display);
    _snack(context, t.alarmChanged(display));
  }

  String _prettyName(String fileName) {
    final slash = fileName.replaceAll('\\', '/');
    final base = slash.contains('/') ? slash.substring(slash.lastIndexOf('/') + 1) : slash;
    final dot = base.lastIndexOf('.');
    final noExt = dot > 0 ? base.substring(0, dot) : base;
    return noExt.length > 28 ? '${noExt.substring(0, 27)}…' : noExt;
  }


  void _snack(BuildContext context, String msg, {bool ok = true}) {
    final gc = context.gc;
    showNotchToast(context, msg,
        icon: ok ? PhosphorIconsFill.checkCircle : PhosphorIconsFill.warningCircle, accent: ok ? gc.sage : gc.warn);
  }
}

class _NotifSoundSheet extends StatelessWidget {
  const _NotifSoundSheet();

  Future<void> _phone(BuildContext context, SoundGroup g) async {
    final sounds = await NotifSound.phoneSounds();
    if (!context.mounted) return;
    if (sounds.isEmpty) return _system(g);
    await showAppSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _PhoneSoundSheet(group: g, sounds: sounds, onMore: () => _system(g)),
    );
    await NotifSound.stopPreview();
  }

  Future<void> _system(SoundGroup g) async {
    final picked = await NotifSound.pick(NotifSound.uriOf(g));
    if (picked == null) return;
    await fit.setNotifSound(g, picked.uri, name: picked.name);
  }

  Widget _group(BuildContext context, GymColors gc, SoundGroup g, IconData icon, String title) {
    final uri = NotifSound.uriOf(g);
    final phone = uri.isNotEmpty && uri != NotifSound.silent;
    final name = fit.notifSoundNames[g] ?? '';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(icon, size: 19, color: gc.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(15, weight: FontWeight.w800, color: gc.text)),
          ),
        ]),
        const SizedBox(height: 12),
        SegToggle([
          SegOption(t.notifSoundNormal, uri.isEmpty, () => fit.setNotifSound(g, '')),
          SegOption(t.notifSoundPhone, phone, () => _phone(context, g)),
          SegOption(t.notifSoundSilent, uri == NotifSound.silent, () => fit.setNotifSound(g, NotifSound.silent)),
        ]),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !phone
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Pressable(
                    onTap: () => _phone(context, g),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(16)),
                      child: Row(children: [
                        Icon(PhosphorIconsRegular.musicNote, size: 16, color: gc.accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(name.isEmpty ? t.notifSoundPhone : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.text)),
                        ),
                        Text(t.notifSoundChange, style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.accent)),
                      ]),
                    ),
                  ),
                ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return AnimatedBuilder(
      animation: fit,
      builder: (context, _) => Container(
        padding: sheetPad(context),
        decoration: sheetDecoration(gc),
        child: SheetScroll(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SheetHandle(),
            const SizedBox(height: 16),
            SheetTitle(t.notifSoundSetting, subtitle: t.notifSoundHint),
            const SizedBox(height: 16),
            _group(context, gc, SoundGroup.train, PhosphorIconsRegular.barbell, t.notifSoundTrain),
            if (fit.nutritionBeta) ...[
              const SizedBox(height: 10),
              _group(context, gc, SoundGroup.food, PhosphorIconsRegular.forkKnife, t.notifSoundFood),
            ],
            const SizedBox(height: 10),
            _group(context, gc, SoundGroup.other, PhosphorIconsRegular.camera, t.notifSoundOther),
          ]),
        ),
      ),
    );
  }
}

class _PhoneSoundSheet extends StatefulWidget {
  const _PhoneSoundSheet({required this.group, required this.sounds, required this.onMore});

  final SoundGroup group;
  final List<({String uri, String name})> sounds;
  final Future<void> Function() onMore;

  @override
  State<_PhoneSoundSheet> createState() => _PhoneSoundSheetState();
}

class _PhoneSoundSheetState extends State<_PhoneSoundSheet> {
  late String _uri = NotifSound.uriOf(widget.group);

  void _choose(({String uri, String name}) s) {
    setState(() => _uri = s.uri);
    NotifSound.preview(s.uri);
    fit.setNotifSound(widget.group, s.uri, name: s.name);
  }

  Future<void> _more() async {
    await NotifSound.stopPreview();
    await widget.onMore();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.72),
      padding: sheetPad(context),
      decoration: sheetDecoration(gc),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          SheetTitle(t.notifSoundPhone, subtitle: t.notifSoundPhoneHint),
          const SizedBox(height: 14),
          Flexible(
            child: OptionGroup(
              scroll: true,
              [
                for (final s in widget.sounds)
                  OptionItem(
                    s.name,
                    icon: s.uri == _uri ? PhosphorIconsRegular.speakerHigh : PhosphorIconsRegular.musicNote,
                    selected: s.uri == _uri,
                    onTap: () => _choose(s),
                  ),
                OptionItem(t.notifSoundMore, icon: PhosphorIconsRegular.folderOpen, onTap: _more),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlarmSoundSheet extends StatelessWidget {
  const _AlarmSoundSheet({required this.onPreview, required this.onChoose, this.onReset});

  final VoidCallback onPreview;
  final VoidCallback onChoose;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final current = fit.alarmSoundName ?? t.alarmDefaultName;
    return Container(
      decoration: sheetDecoration(context.gc),
      clipBehavior: Clip.antiAlias,
      child: SheetScroll(padding: sheetPad(context), child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          SheetTitle(t.alarmSound, subtitle: '$current · ${t.alarmSoundHint}'),
          const SizedBox(height: 14),
          OptionGroup([
            OptionItem(t.alarmPreview, icon: PhosphorIconsRegular.play, onTap: onPreview),
            OptionItem(t.alarmChoose, icon: PhosphorIconsRegular.uploadSimple, onTap: onChoose),
            if (onReset != null)
              OptionItem(t.alarmReset, icon: PhosphorIconsRegular.arrowCounterClockwise, onTap: onReset!),
          ]),
        ],
      )),
    );
  }
}

void showProfileSheet(BuildContext context) {
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _ProfileSheet(),
  );
}

class _ProfileSheet extends StatefulWidget {
  const _ProfileSheet();
  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  late final TextEditingController _name = TextEditingController(text: fit.profile.name);
  late final TextEditingController _handle = TextEditingController(text: fit.profile.handle);

  @override
  void dispose() {
    _name.dispose();
    _handle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final p = fit.profile;
    final sheet = gc.bgRaised;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom + MediaQuery.paddingOf(context).bottom),
      decoration: sheetDecoration(gc),
      child: SheetScroll(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SizedBox(height: 20),
            Text(sentenceCase(t.yourProfile), style: AppTheme.f(24, weight: FontWeight.w800, color: gc.text, letterSpacing: -0.4)),
            const SizedBox(height: 3),
            Text(t.autofills, style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary)),
            const SizedBox(height: 18),
            _top(gc, sheet),
            const SizedBox(height: 16),
            _group(gc, [
              _field(gc, t.nameLabel, TextField(
                controller: _name,
                style: AppTheme.f(15.5, weight: FontWeight.w600, color: gc.text),
                cursorColor: gc.accent,
                textCapitalization: TextCapitalization.words,
                onChanged: (v) => fit.updateProfile(name: v),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: kDefaultName,
                  hintStyle: AppTheme.f(15.5, weight: FontWeight.w600, color: gc.textTertiary),
                ),
              )),
              _field(gc, t.handleLabel, Row(children: [
                Text('@', style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.textTertiary)),
                const SizedBox(width: 3),
                Expanded(
                  child: TextField(
                    controller: _handle,
                    style: AppTheme.f(15.5, weight: FontWeight.w600, color: gc.text),
                    cursorColor: gc.accent,
                    onChanged: fit.setProfileHandle,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: fit.profileHandle,
                      hintStyle: AppTheme.f(15.5, weight: FontWeight.w600, color: gc.textTertiary),
                    ),
                  ),
                ),
              ])),
              _row(gc, t.pickBadge, _badgeDots(gc)),
            ]),
            const SizedBox(height: 12),
            _group(gc, [
              _row(gc, t.sexLabel, SegToggle([
                SegOption(t.male, p.sex == 'male', () => _up(() => fit.updateProfile(sex: 'male'))),
                SegOption(t.female, p.sex == 'female', () => _up(() => fit.updateProfile(sex: 'female'))),
              ])),
              _stepRow(gc, t.ageLabel, '${p.age}', () => _up(() => fit.updateProfile(ageDelta: -1)), () => _up(() => fit.updateProfile(ageDelta: 1)), edit: editAge),
              _stepRow(gc, t.heightLabel, fit.heightLabel(p.heightCm), () => _up(() => fit.updateProfile(heightDelta: -fit.heightStep)), () => _up(() => fit.updateProfile(heightDelta: fit.heightStep)), edit: editHeight),
              _stepRow(gc, t.weightLabel, fit.weightLabel(p.weightKg),
                  () => _up(() => fit.updateProfile(weightDelta: -fit.fromDisplayWeight(fit.isLb ? 1 : 0.5))),
                  () => _up(() => fit.updateProfile(weightDelta: fit.fromDisplayWeight(fit.isLb ? 1 : 0.5))),
                  edit: editBodyWeight),
              _stepRow(gc, t.weeklyGoal, '${p.weeklyGoal}×', () => _up(() => fit.updateProfile(weeklyGoalDelta: -1)), () => _up(() => fit.updateProfile(weeklyGoalDelta: 1))),
            ]),
            const SizedBox(height: 18),
            Padding(padding: const EdgeInsetsDirectional.only(start: 4), child: _label(gc, t.activityLabel)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _act(gc, t.activityName('Sedentary'), 1.2),
              _act(gc, t.activityName('Light'), 1.375),
              _act(gc, t.activityName('Moderate'), 1.55),
              _act(gc, t.activityName('Active'), 1.725),
            ]),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 4),
              child: ActivityGuide(
                  value: fit.profile.activity, onPick: (v) => _up(() => fit.updateProfile(activity: v))),
            ),
            const SizedBox(height: 24),
            PrimaryButton(label: t.done, onTap: () => Navigator.of(context).pop()),
          ],
        ),
      ),
    );
  }

  void _up(VoidCallback action) {
    action();
    setState(() {});
  }

  Widget _top(GymColors gc, Color sheet) {
    final banner = fit.profileBanner;
    final photo = fit.profilePhoto != null;
    Widget chip(IconData icon) => Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.5),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Icon(icon, size: 14, color: Colors.white),
        );
    Widget remove(String label, VoidCallback onTap) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(label, style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary)),
          ),
        );
    return SizedBox(
      height: 168,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 120,
            child: Semantics(
                     button: true,
                     label: t.changeCover,
                     child: GestureDetector(
                onTap: _pickBanner,
                child: Container(
                  decoration: BoxDecoration(
                    color: gc.bgRaised2,
                    borderRadius: BorderRadius.circular(24),
                    image: DecorationImage(
                      image: banner == null ? kDefaultBanner : MemoryImage(banner),
                      fit: BoxFit.cover,
                    ),
                  ),
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.all(10),
                  child: chip(PhosphorIconsRegular.image),
                ),
              ),
                   ),
          ),
          Positioned(
            left: 14,
            top: 74,
            child: Semantics(
                     button: true,
                     label: t.yourPicture,
                     child: GestureDetector(
                onTap: _pickPhoto,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: sheet, shape: BoxShape.circle),
                      child: ProfileAvatar(size: 82),
                    ),
                    Positioned(right: 0, bottom: 2, child: chip(PhosphorIconsRegular.camera)),
                  ],
                ),
              ),
                   ),
          ),
          Positioned(
            left: 118,
            right: 0,
            top: 128,
            child: Row(children: [
              if (photo) remove(t.removePhoto, () => _up(fit.clearProfilePhoto)),
              if (photo && banner != null) Text('  ·  ', style: AppTheme.f(12, color: gc.textTertiary)),
              if (banner != null) remove(t.removeCover, () => _up(fit.clearProfileBanner)),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _group(GymColors gc, List<Widget> rows) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
      child: Column(children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) Container(height: 1, color: gc.text.withValues(alpha: 0.06)),
          rows[i],
        ],
      ]),
    );
  }

  Widget _field(GymColors gc, String label, Widget input) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label(gc, label),
        const SizedBox(height: 6),
        input,
      ]),
    );
  }

  Future<void> _pickBanner() async {
    final source = await pickPhotoSource(context);
    if (source == null) return;

    final shot = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 900,
      imageQuality: 82,
    );
    if (shot == null) return;
    final bytes = await shot.readAsBytes();
    if (!mounted) return;
    _up(() => fit.setProfileBanner(bytes));
  }

  Future<void> _pickPhoto() async {
    await showPictureSheet(context);
    if (mounted) setState(() {});
  }

  Widget _badgeDots(GymColors gc) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final id in kProfileBadges) ...[
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _up(() => fit.setProfileBadge(id)),
            child: Semantics(
              button: true,
              selected: fit.profile.badge == id,
              label: t.badgeName(id),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Icon(
                  PhosphorIconsFill.sealCheck,
                  textDirection: TextDirection.ltr,
                  size: fit.profile.badge == id ? 26 : 22,
                  color: fit.profile.badge == id
                      ? badgeColor(id)
                      : badgeColor(id).withValues(alpha: 0.32),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _label(GymColors gc, String t) =>
      Text(t.toUpperCase(),
          style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4));

  Widget _row(GymColors gc, String label, Widget control) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Expanded(child: Text(sentenceCase(label), style: AppTheme.f(14.5, weight: FontWeight.w600, color: gc.text))),
          control,
        ],
      ),
    );
  }

  Widget _stepRow(GymColors gc, String label, String value, VoidCallback dec, VoidCallback inc,
      {Future<void> Function(BuildContext)? edit}) {
    return _row(
        gc,
        label,
        StepperControl(
          value: value,
          minWidth: 64,
          btnSize: 30,
          gap: 12,
          fontSize: 15,
          onDec: dec,
          onInc: inc,
          onEdit: edit == null
              ? null
              : () => edit(context).then((_) {
                    if (mounted) setState(() {});
                  }),
        ));
  }

  Widget _act(GymColors gc, String label, double v) {
    final active = fit.profile.activity == v;
    return Pill(
      label: label,
      bg: active ? gc.text : gc.bgRaised,
      fg: active ? gc.bg : gc.textSecondary,
      onTap: () => _up(() => fit.updateProfile(activity: v)),
      hPad: 12,
      vPad: 8,
      fontSize: 12,
    );
  }
}

class _Category {
  const _Category(this.id, this.icon, this.title, this.rows);

  final String id;
  final IconData icon;
  final String title;
  final List<(String, IconData)> rows;
}

String? _flashPending;

class _Flash extends StatefulWidget {
  const _Flash({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  State<_Flash> createState() => _FlashState();
}

class _FlashState extends State<_Flash> with SingleTickerProviderStateMixin {
  late final _glow = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 220), reverseDuration: const Duration(milliseconds: 900));
  Timer? _off;

  @override
  void initState() {
    super.initState();
    if (_flashPending != widget.label) return;
    _flashPending = null;
    _off = Timer(const Duration(milliseconds: 320), () async {
      if (!mounted) return;
      await Scrollable.ensureVisible(context,
          alignment: 0.4, duration: const Duration(milliseconds: 480), curve: Curves.easeOutCubic);
      if (!mounted) return;
      await _glow.forward();
      if (mounted) _glow.reverse();
    });
  }

  @override
  void dispose() {
    _off?.cancel();
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return AnimatedBuilder(
      animation: _glow,
      child: widget.child,
      builder: (context, child) {
        final v = _glow.value;
        if (v <= 0) return child!;
        return Stack(
          children: [
            Positioned(
              left: -8,
              right: -8,
              top: 4,
              bottom: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: gc.text.withValues(alpha: 0.05 * v),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: gc.text.withValues(alpha: 0.7 * v), width: 1.5),
                ),
              ),
            ),
            child!,
          ],
        );
      },
    );
  }
}

class _More extends StatefulWidget {
  const _More(this.rows);

  final Map<String, Widget> rows;

  @override
  State<_More> createState() => _MoreState();
}

class _MoreState extends State<_More> {
  late bool _open = widget.rows.containsKey(_flashPending);

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Column(children: [
      AnimatedSize(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: _open ? Column(children: [...widget.rows.values]) : const SizedBox(width: double.infinity),
      ),
      Semantics(
        button: true,
        expanded: _open,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _open = !_open);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(_open ? t.fewerOptions : t.moreOptions,
                  style: AppTheme.f(13, weight: FontWeight.w600, color: gc.textSecondary)),
              const SizedBox(width: 6),
              AnimatedRotation(
                turns: _open ? 0.5 : 0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Icon(PhosphorIconsBold.caretDown, size: 12, color: gc.textTertiary),
              ),
            ]),
          ),
        ),
      ),
    ]);
  }
}

class _SettingsHome extends StatefulWidget {
  const _SettingsHome({required this.screen});

  final SettingsScreen screen;

  @override
  State<_SettingsHome> createState() => _SettingsHomeState();
}

class _SettingsHomeState extends State<_SettingsHome> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  String? _openHelp;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    LibrePodsHrm.installed();
  }

  void _search(bool on) {
    HapticFeedback.selectionClick();
    setState(() => _searching = on);
    if (on) {
      _focus.requestFocus();
    } else {
      _query.clear();
      _focus.unfocus();
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  static String _plain(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[áàä]'), 'a')
      .replaceAll(RegExp('[éèë]'), 'e')
      .replaceAll(RegExp('[íìï]'), 'i')
      .replaceAll(RegExp('[óòö]'), 'o')
      .replaceAll(RegExp('[úùü]'), 'u');

  void _go(_Category c, String? row) {
    _focus.unfocus();
    _flashPending = row;
    SettingsScreen._openCategory(c.id);
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final cats = widget.screen._categories();
    final q = _plain(_query.text.trim());
    final searching = _searching;
    final hits = <(_Category, String, IconData)>[
      if (q.isNotEmpty)
        for (final c in cats)
          for (final r in c.rows)
            if (_plain(r.$1).contains(q) || _plain(c.title).contains(q)) (c, r.$1, r.$2),
    ];
    final topics = searching ? helpTopics() : const <HelpTopic>[];
    final asked = q.isEmpty
        ? [for (final id in kHelpCommon) ...topics.where((h) => h.id == id)]
        : topics.where((h) => h.matches(_query.text)).toList();

    final wide = DesktopScope.of(context);
    return RiseScope(
      id: 'settings',
      once: false,
      child: SafeArea(
        bottom: false,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          onTap: _focus.unfocus,
          child: Column(children: [
            Padding(
              padding: EdgeInsets.fromLTRB(wide ? 32 : 12, wide ? 30 : 8, 12, 6),
              child: _top(gc),
            ),
            Expanded(
              child: ScrollFade(
                child: ListView(
                  key: const PageStorageKey('settings-home'),
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(wide ? 32 : 12, 4, 12, 40),
                  children: [
                    if (searching)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: _results(gc, cats, hits, asked, q.isEmpty),
                      )
                    else
                      ...riseAll([
                        _profile(gc),
                        const SizedBox(height: 10),
                        _box([
                          _line(gc, t.yourTraining, value: _trainingValue(), onTap: () => showYourTraining(context)),
                          if (onAndroid || fit.bandSources.isNotEmpty)
                            _line(gc, t.bandYours, value: _bandValue(gc), onTap: () => showBandSheet(context)),
                          _line(gc, t.workoutsGoBy,
                              trailing: _pick([(true, t.bySetsShort), (false, t.byTimeShort)], fit.bySets, fit.setBySets)),
                          _line(gc, t.voiceSetting, onTap: () {
                            fit.toggleVoiceCoach();
                            if (fit.voiceCoach) showVoiceSheet(context);
                          }, trailing: TinySwitch(on: fit.voiceCoach)),
                          _line(gc, titleCase(t.weightLabel),
                              trailing: _pick([('kg', 'kg'), ('lb', 'lb')], fit.units, fit.setUnits)),
                          _line(gc, t.lookSetting,
                              trailing: _pick([(true, t.darkTheme), (false, t.lightTheme)], fit.dark,
                                  (v) => v && fit.themePref == 'amoled' ? null : fit.setThemePref(v ? 'dark' : 'light'))),
                          for (final c in cats)
                            if (const {'data', 'about'}.contains(c.id)) _section(gc, c),
                        ]),
                        const SizedBox(height: 22),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                          child: Text(t.allSettings,
                              style: AppTheme.f(21, weight: FontWeight.w800, color: gc.text, height: 1.2)),
                        ),
                        _box([
                          for (final c in cats)
                            if (!const {'data', 'about'}.contains(c.id)) _section(gc, c),
                        ]),
                      ]),
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  String? _trainingValue() {
    final days = fit.trainTimes(fit.trainDays);
    return days.isEmpty ? null : [for (final d in days) t.weekdayShort(d.day + 1)].join(', ');
  }

  String _bandValue(GymColors gc) => bandCalls ? bandStatus(gc).$1 : t.bandConnected;

  Widget _top(GymColors gc) => SizedBox(
        height: 50,
        child: _searching
            ? Row(children: [
                Expanded(
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(25)),
                    child: Row(children: [
                      Icon(PhosphorIconsRegular.magnifyingGlass, size: 20, color: gc.textSecondary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _query,
                          focusNode: _focus,
                          onChanged: (_) => setState(() {}),
                          textInputAction: TextInputAction.search,
                          style: AppTheme.f(16.5, weight: FontWeight.w600, color: gc.text),
                          cursorColor: gc.text,
                          decoration: InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            hintText: t.settingsSearch,
                            hintStyle: AppTheme.f(16.5, weight: FontWeight.w600, color: gc.textTertiary),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(width: 4),
                TopKey(PhosphorIconsRegular.x, label: t.closeSearch, size: 22, onTap: () => _search(false)),
              ])
            : Row(children: [
                TopKey(PhosphorIconsRegular.caretLeft, size: 22, label: t.back, onTap: fit.backFromPreferences),
                const SizedBox(width: 4),
                Expanded(child: BigTitle(titleCase(t.settings))),
                TopKey(PhosphorIconsRegular.magnifyingGlass, size: 23, label: t.settingsSearch, onTap: () => _search(true)),
              ]),
      );

  Widget _profile(GymColors gc) => Semantics(
        button: true,
        child: Pressable(
          scale: 0.98,
          onTap: fit.goSettings,
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 20, 14),
            decoration: BoxDecoration(color: Place.train.card, borderRadius: BorderRadius.circular(42)),
            child: Row(children: [
              const ProfileAvatar(size: 70, hat: true),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(fit.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(22, weight: FontWeight.w800, color: gc.text, height: 1.25)),
                  Text(sentenceCase(t.yourProfile),
                      style: AppTheme.f(15, weight: FontWeight.w700, color: gc.textSecondary)),
                ]),
              ),
              const SizedBox(width: 10),
              Icon(PhosphorIconsBold.caretRight, size: 16, color: gc.textTertiary),
            ]),
          ),
        ),
      );

  Widget _box(List<Widget> rows) => Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(color: context.gc.bgRaised, borderRadius: BorderRadius.circular(36)),
        child: Column(children: rows),
      );

  Widget _pick<T>(List<(T, String)> options, T now, ValueChanged<T> set) =>
      SizedBox(width: 144, child: LookSeg(options, value: now, onPick: set, height: 42, size: 14.5));

  Widget _line(GymColors gc, String label, {String? value, Widget? trailing, VoidCallback? onTap}) => Semantics(
        button: onTap != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 6, 16, 6),
              child: Row(children: [
                Expanded(child: Text(label, style: AppTheme.f(17, weight: FontWeight.w700, color: gc.text))),
                const SizedBox(width: 12),
                if (value != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 170),
                    child: Text(value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(16, weight: FontWeight.w600, color: gc.textSecondary)),
                  ),
                if (trailing != null)
                  trailing
                else ...[
                  const SizedBox(width: 8),
                  Icon(PhosphorIconsBold.caretRight, size: 15, color: gc.textTertiary),
                ],
              ]),
            ),
          ),
        ),
      );

  Widget _section(GymColors gc, _Category c) => ValueListenableBuilder<String>(
        valueListenable: SettingsScreen._desk,
        builder: (context, now, _) => DecoratedBox(
          decoration: BoxDecoration(
            color: SettingsScreen._deskOn && now == c.id ? softFill(gc) : Colors.transparent,
          ),
          child: _line(gc, c.title, onTap: () => _go(c, null)),
        ),
      );

  Widget _circle(GymColors gc, IconData icon, {double size = 40}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: gc.text.withValues(alpha: 0.09), shape: BoxShape.circle),
        child: Icon(icon, size: size * 0.48, color: gc.text),
      );

  void _goHelp(List<_Category> cats, HelpTopic h) {
    final section = h.section;
    if (section != null) {
      final c = cats.where((c) => c.id == section).firstOrNull;
      if (c != null) _go(c, h.row);
      return;
    }
    _focus.unfocus();
    h.go?.call();
  }

  Widget _helpLabel(GymColors gc, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 0, 10),
        child: Text(text.toUpperCase(),
            style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
      );

  Widget _helpGroup(GymColors gc, List<_Category> cats, List<HelpTopic> list) => Container(
        decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < list.length; i++) _helpRow(gc, cats, list[i], last: i == list.length - 1),
          ],
        ),
      );

  Widget _helpRow(GymColors gc, List<_Category> cats, HelpTopic h, {required bool last}) {
    final open = _openHelp == h.id;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: gc.border.withValues(alpha: 0.6))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _openHelp = open ? null : h.id);
              },
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 15, 14, 15),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(h.question,
                          style: AppTheme.f(14.5, weight: FontWeight.w600, color: gc.text, height: 1.3)),
                    ),
                    const SizedBox(width: 12),
                    AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Icon(PhosphorIconsRegular.caretDown, size: 15, color: gc.textTertiary),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(h.answer, style: AppTheme.s(13, color: gc.textSecondary, height: 1.45)),
                        if (h.leads)
                          Semantics(
                            button: true,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _goHelp(cats, h);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(t.helpGo, style: AppTheme.f(13, weight: FontWeight.w700, color: gc.accent)),
                                    const SizedBox(width: 4),
                                    Icon(PhosphorIconsBold.arrowUpRight, size: 13, color: gc.accent),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox(height: 10),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _results(GymColors gc, List<_Category> cats, List<(_Category, String, IconData)> hits,
      List<HelpTopic> asked, bool empty) {
    if (empty) {
      return Column(
        key: const ValueKey('common'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _helpLabel(gc, t.helpCommon),
          _helpGroup(gc, cats, asked),
        ],
      );
    }
    if (hits.isEmpty && asked.isEmpty) {
      return Padding(
        key: const ValueKey('none'),
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
        child: Text(t.helpNoResults, style: AppTheme.f(15, weight: FontWeight.w500, color: gc.textSecondary)),
      );
    }
    return Column(
      key: ValueKey('hits${hits.length}-${asked.length}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < hits.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Pressable(
            onTap: () => _go(hits[i].$1, hits[i].$2),
            scale: 0.975,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(20)),
              child: Row(
                children: [
                  _circle(gc, hits[i].$3, size: 38),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(hits[i].$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.f(16, weight: FontWeight.w600, color: gc.text)),
                        Text(hits[i].$1.title,
                            style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textTertiary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (asked.isNotEmpty) ...[
          if (hits.isNotEmpty) const SizedBox(height: 22),
          _helpLabel(gc, t.helpQuestions),
          _helpGroup(gc, cats, asked),
        ],
      ],
    );
  }
}

Future<void> showYourTraining(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        return ListenableBuilder(
          listenable: fit,
          builder: (sheet, _) => AppSheet(children: [
            SheetTitle(t.yourTraining),
            const SizedBox(height: 10),
            if (fit.course case final course? when fit.route != 'course')
              _trainingRow(sheet, t.yourCourse, course.off ? t.coursePaused : t.stepNo(course.step), fit.openCourse),
            for (final (step, label, value) in [
              (Setup.free, t.freeTimes, [for (final d in fit.freeWeek.days) t.weekdayShort(d + 1)].join(', ')),
              (Setup.where, t.whereShort, fit.spots.map(t.placePresetName).join(', ')),
              (Setup.items, t.itemsShort, t.itemsPicked({for (final g in fit.gear.values) ...g}.length)),
              (Setup.hard, t.howHard, levelName(fit.level)),
            ])
              if (step != Setup.items || fit.spots.isNotEmpty)
                _trainingRow(sheet, label, value, () => fit.pushRoute('setup/${step.name}')),
          ]),
        );
      },
    );

Widget _trainingRow(BuildContext sheet, String label, String value, VoidCallback open) => Semantics(
      button: true,
      child: Pressable(
        scale: 0.98,
        onTap: () {
          Navigator.of(sheet).pop();
          open();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 66),
          child: Row(children: [
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTheme.f(17.5, weight: FontWeight.w800, color: sheet.gc.text, height: 1.3)),
                  Text(value.isEmpty ? t.notSet : value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(14.5, weight: FontWeight.w700, color: sheet.gc.textSecondary)),
                ],
              ),
            ),
            Icon(PhosphorIconsBold.caretRight, size: 15, color: sheet.gc.textTertiary),
            const SizedBox(width: 4),
          ]),
        ),
      ),
    );
