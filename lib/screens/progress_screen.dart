import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/desktop.dart';
import '../catalog/exercise_catalog.dart' show kBodyZones;
import '../l10n/l10n.dart';
import '../models/exercise.dart' show exerciseName, kMuscles;
import '../models/recovery.dart' show clockOf;
import '../models/workout.dart';
import '../services/food_library.dart' show foldText;
import '../state/fit_state.dart';
import '../widgets/detailed_muscle_breakdown.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/snow.dart';
import '../widgets/body_map.dart';
import '../widgets/check_in.dart';
import '../widgets/charts.dart';
import '../widgets/day_off_sheet.dart';
import '../widgets/dialogs.dart';
import '../widgets/entrance.dart';
import '../widgets/exercise_history_sheet.dart';
import '../widgets/exercise_media.dart';
import '../widgets/feats_sheet.dart';
import '../widgets/glass.dart';
import '../widgets/line_tile.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/look_kit.dart';
import '../widgets/report_sheet.dart';
import '../widgets/nutrition_art.dart' show ValueLineChart;
import '../widgets/rolling_text.dart';
import '../widgets/ruler_picker.dart';
import '../widgets/set_kind.dart';
import '../widgets/tap_once.dart';
import '../widgets/tones.dart';
import '../widgets/ui_kit.dart';
import 'exercise_picker.dart';
import 'session_photos.dart';
import 'share_sheet.dart';
import 'start_sheet.dart';
import 'trend_screen.dart';
import '../widgets/muscle_goals_sheet.dart';

part 'progress/cards.dart';
part 'progress/sheets.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  static const _spanAt = 'progress-span';

  late TrainSpan _span =
      PageStorage.maybeOf(context)?.readState(context, identifier: _spanAt) as TrainSpan? ?? TrainSpan.week;

  @override
  void initState() {
    super.initState();
    fit.countFeatDays();
  }

  void _setSpan(TrainSpan span) {
    setState(() => _span = span);
    PageStorage.maybeOf(context)?.writeState(context, span, identifier: _spanAt);
  }

  @override
  Widget build(BuildContext context) {
    final records = fit.personalRecords.length;
    final weight = fit.latestBodyweight, fresh = fit.newFeats.length;
    final header = Row(children: [
      TopKey(PhosphorIconsRegular.caretLeft, size: 22, label: t.back, onTap: fit.popRoute),
      const SizedBox(width: 4),
      Expanded(child: BigTitle(t.progressTitle)),
      TopKey(PhosphorIconsBold.dotsThree, label: t.moreOptions, onTap: () => showProgressMore(context)),
    ]);
    final cards = <Widget>[
      if (fit.sessions.isEmpty) _SetupCard(),
      _TimeCard(span: _span, onSpan: _setSpan),
      _MuscleTimeCard(key: ValueKey(_span), span: _span),
      _GridCard(),
      if (records > 0)
        NavTile(
          icon: PhosphorIconsFill.trophy,
          color: Tone.gold.color,
          label: t.progressStrength,
          note: t.progressRecords(records),
          onTap: () => showStrength(context),
        ),
      NavTile(
        icon: PhosphorIconsFill.scales,
        color: Tone.blue.color,
        label: t.progressBody,
        note: weight == null ? null : fit.weightLabel(weight.kg),
        onTap: () => showBody(context),
      ),
      NavTile(
        icon: kFeatIcon,
        color: Tone.green.color,
        label: t.featsTitle,
        note: fresh > 0 ? t.featsNew(fresh) : (fit.featCount == 0 ? null : '${fit.featCount}'),
        onTap: () => showFeats(context),
      ),
    ];
    if (DesktopScope.of(context)) {
      return RiseScope(
        id: 'progress',
        child: SingleChildScrollView(
          key: const PageStorageKey('progress'),
          clipBehavior: Clip.none,
          padding: const EdgeInsets.fromLTRB(32, 30, 32, 48),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Rise(index: 0, child: header),
            const SizedBox(height: 24),
            CardFlow(minColumn: 360, gap: 18, children: riseAll(cards, from: 1)),
          ]),
        ),
      );
    }
    return RiseScope(
      id: 'progress',
      child: SafeArea(
        bottom: false,
        child: ListView(
          key: const PageStorageKey('progress'),
          clipBehavior: Clip.none,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 40),
          children: riseAll([
            header,
            const SizedBox(height: 12),
            for (final (i, card) in cards.indexed) ...[
              if (i > 0) const SizedBox(height: 12),
              card,
            ],
          ]),
        ),
      ),
    );
  }
}

class _SetupCard extends StatelessWidget {
  const _SetupCard();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final steps = <({String label, IconData icon, bool done, VoidCallback go})>[
      (label: t.setupWorkout, icon: PhosphorIconsRegular.barbell, done: false, go: fit.startWorkout),
      (
        label: t.setupWeight,
        icon: PhosphorIconsRegular.scales,
        done: fit.bodyweight.isNotEmpty,
        go: () => showLogBodyweightSheet(context)
      ),
      (label: t.setupPhoto, icon: PhosphorIconsRegular.camera, done: fit.shotCount > 0, go: fit.goTimeline),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
      decoration: BoxDecoration(
        color: gc.bgRaised,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: gc.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 6),
          child: Text(t.setupTitle, style: AppTheme.f(15.5, color: gc.text)),
        ),
        for (final step in steps)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: step.done ? null : step.go,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(children: [
                Icon(step.done ? PhosphorIconsFill.checkCircle : step.icon,
                    size: 19, color: step.done ? gc.sage : gc.textSecondary),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(step.label,
                      style: AppTheme.f(14, weight: FontWeight.w600, color: step.done ? gc.textTertiary : gc.text)),
                ),
                if (!step.done) Icon(PhosphorIconsBold.caretRight, size: 13, color: gc.textTertiary),
              ]),
            ),
          ),
      ]),
    );
  }
}

void showLogBodyweightSheet(BuildContext context) {
  final start = fit.latestBodyweight?.kg ?? fit.profile.weightKg;
  showAppSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _LogBodyweightSheet(start: start),
  );
}

void showBodyweightSheet(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _BodyweightSheet(),
    );

class _BodyweightSheet extends StatefulWidget {
  const _BodyweightSheet();

  @override
  State<_BodyweightSheet> createState() => _BodyweightSheetState();
}

class _BodyweightSheetState extends State<_BodyweightSheet> {
  int _days = 90;

  Future<void> _editGoal() async {
    final goal = fit.weightGoalKg;
    final v = await askNumber(
      context,
      title: t.weightGoalTitle(fit.units),
      initial: goal > 0 ? fit.weightValue(goal) : '',
      decimal: true,
    );
    if (v == null) return;
    fit.setWeightGoal(v <= 0 ? 0 : fit.fromDisplayWeight(v));
  }

  String _signed(double kg) => '${kg > 0 ? '+' : kg < 0 ? '−' : ''}${fit.weightLabel(kg.abs())}';

  String _pct(double v) => '${v > 0 ? '+' : v < 0 ? '−' : ''}${v.abs().toStringAsFixed(2)} %';

  Future<void> _pickAim() async {
    await showAppSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final gc = sheet.gc;
        return Container(
          decoration: sheetDecoration(gc),
          clipBehavior: Clip.antiAlias,
          child: SheetScroll(padding: sheetPad(sheet), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SheetHandle(),
            const SizedBox(height: 16),
            SheetTitle(t.paceAimTitle, subtitle: t.paceAimHint),
            const SizedBox(height: 14),
            OptionGroup([
              for (final (aim, label, detail) in [
                ('lose', t.paceLose, t.paceLoseRange),
                ('hold', t.paceHold, t.paceHoldRange),
                ('gain', t.paceGain, t.paceGainRange),
                ('', t.paceAuto, t.paceAutoHint),
              ])
                OptionItem(label,
                    detail: detail,
                    selected: fit.weightAim == aim,
                    onTap: () {
                      fit.setWeightAim(aim);
                      Navigator.pop(sheet);
                    }),
            ]),
          ])),
        );
      },
    );
  }

  Widget _paceCard(GymColors gc) {
    final pace = fit.weightPace!;
    final status = fit.weightPaceStatus;
    final aim = fit.effectiveWeightAim;
    final band = NutritionState.paceCorridors[aim];
    final (text, color) = switch (status) {
      'onPace' => (t.paceOn, gc.sage),
      'tooFast' => (t.paceTooFast, gc.warn),
      'tooSlow' => (t.paceTooSlow, gc.info),
      'wrongWay' => (t.paceWrongWay, gc.danger),
      'drifting' => (t.paceDrifting, gc.warn),
      _ => (t.paceSetAim, gc.textSecondary),
    };
    const span = 1.5;
    double at(double v) => ((v + span) / (span * 2)).clamp(0.0, 1.0);
    return Pressable(
      scale: 0.98,
      onTap: _pickAim,
      child: SoftCard(
        radius: 22,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.bottomStart,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${_signed(pace.kgPerWeek)}/${t.weekShort}',
                      style: AppTheme.f(22, weight: FontWeight.w800, color: gc.text)),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(_pct(pace.pctPerWeek),
                        style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.textSecondary)),
                  ),
                ]),
              ),
            ),
            Icon(PhosphorIconsRegular.slidersHorizontal, size: 16, color: gc.textTertiary),
          ]),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth;
            return SizedBox(
              height: 16,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 5,
                  height: 6,
                  child: DecoratedBox(
                      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(3))),
                ),
                if (band != null)
                  Positioned(
                    left: w * at(band.$1),
                    width: w * (at(band.$2) - at(band.$1)),
                    top: 5,
                    height: 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                          color: gc.sage.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(3)),
                    ),
                  ),
                Positioned(
                  left: w / 2 - 0.75,
                  top: 2,
                  width: 1.5,
                  height: 12,
                  child: ColoredBox(color: gc.textTertiary.withValues(alpha: 0.5)),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: at(pace.pctPerWeek)),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, _) => Positioned(
                    left: (w * v - 8).clamp(0.0, w - 16),
                    top: 0,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: gc.bgRaised, width: 3),
                      ),
                    ),
                  ),
                ),
              ]),
            );
          }),
          const SizedBox(height: 12),
          Row(children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text, style: AppTheme.f(13, weight: FontWeight.w700, color: gc.text)),
            ),
            Text(
                switch (aim) {
                  'lose' => t.paceLose,
                  'gain' => t.paceGain,
                  'hold' => t.paceHold,
                  _ => '',
                },
                style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textTertiary)),
          ]),
          const SizedBox(height: 4),
          Text(t.paceBasis, style: AppTheme.s(11.5, color: gc.textTertiary)),
        ]),
      ),
    );
  }

  String _groupBy(List<BodyweightEntry> shown) {
    if (_days == 30 || _days == 90) return 'week';
    if (_days == 365 || shown.isEmpty) return 'month';
    return shown.last.date.difference(shown.first.date).inDays > 730 ? 'year' : 'month';
  }

  List<(DateTime, double)> _groups(List<BodyweightEntry> entries, String by) {
    final sums = <DateTime, (double, int)>{};
    for (final e in entries) {
      final d = dayOf(e.date);
      final start = switch (by) {
        'year' => DateTime(d.year),
        'month' => DateTime(d.year, d.month),
        _ => shiftDays(d, -((d.weekday - fit.weekStartDay + 7) % 7)),
      };
      final (sum, n) = sums[start] ?? (0.0, 0);
      sums[start] = (sum + e.kg, n + 1);
    }
    final keys = sums.keys.toList()..sort();
    return [for (final k in keys) (k, sums[k]!.$1 / sums[k]!.$2)];
  }

  String _groupLabel(DateTime d, String by, {bool short = false}) => switch (by) {
        'year' => '${d.year}',
        'month' => short ? t.shortMonthYear(d) : t.monthYear(d),
        _ => short ? t.shortDate(d) : t.weekOfDate(t.shortDate(d)),
      };

  String _groupTitle(String by) => switch (by) {
        'year' => t.yearlyAvgTitle,
        'month' => t.monthlyAvgTitle,
        _ => t.weeklyAvgTitle,
      };

  Widget _kicker(GymColors gc, String text) => Padding(
        padding: const EdgeInsets.only(left: 4, top: 22, bottom: 10),
        child: Text(text.toUpperCase(),
            style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
      );

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return AnimatedBuilder(
      animation: fit,
      builder: (context, _) {
        final all = [...fit.bodyweight]..sort((a, b) => a.date.compareTo(b.date));
        final trend = fit.bodyweightTrend;
        final from = _days == 0 ? null : shiftDays(todayDate(), -_days);
        bool inRange(BodyweightEntry e) => from == null || !e.date.isBefore(from);
        final shown = all.where(inRange).toList();
        final trendShown = trend.where(inRange).toList();
        final latest = fit.latestBodyweight;
        final kg = latest?.kg ?? 0.0;
        final goal = fit.weightGoalKg;
        final diff = goal > 0 && kg > 0 ? goal - kg : 0.0;
        final by = _groupBy(shown);
        final groups = _groups(shown, by);
        final recentGroups = groups.length > 13 ? groups.sublist(groups.length - 13) : groups;
        final every = (recentGroups.length / 5).ceil();
        bool labeled(int i) => (recentGroups.length - 1 - i) % every == 0;
        final rows = recentGroups.length > 6 ? recentGroups.sublist(recentGroups.length - 6) : recentGroups;
        final fat = bodyfatByDay();
        return Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
          decoration: sheetDecoration(gc),
          child: SheetScroll(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.paddingOf(context).bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                const SizedBox(height: 16),
                SheetTitle(t.bodyweightLabel, subtitle: latest == null ? null : t.shortDateYear(latest.date)),
                const SizedBox(height: 14),
                Center(
                  child: Ltr(child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      RollingText(kg > 0 ? fit.weightValue(kg) : '—',
                          style: AppTheme.f(46, weight: FontWeight.w800, color: gc.text, height: 1.1)),
                      const SizedBox(width: 6),
                      Text(fit.units, style: AppTheme.f(17, weight: FontWeight.w700, color: gc.textSecondary)),
                    ],
                  )),
                ),
                if (trendShown.length >= 2) ...[
                  const SizedBox(height: 4),
                  Text(
                    t.weightChangeRange(_signed(trendShown.last.kg - trendShown.first.kg)),
                    textAlign: TextAlign.center,
                    style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.textSecondary),
                  ),
                ],
                const SizedBox(height: 16),
                Center(
                  child: SegToggle([
                    SegOption(t.days30, _days == 30, () => setState(() => _days = 30)),
                    SegOption(t.days90, _days == 90, () => setState(() => _days = 90)),
                    SegOption(t.days365, _days == 365, () => setState(() => _days = 365)),
                    SegOption(t.daysAll, _days == 0, () => setState(() => _days = 0)),
                  ]),
                ),
                const SizedBox(height: 16),
                if (shown.length >= 2)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => openBodyweightTrend(context),
                    child: TrendChart(
                      values: [for (final e in shown) fit.toDisplayWeight(e.kg)],
                      height: 130,
                      color: gc.info,
                      scale: fmt,
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Text(t.trackWeight,
                        textAlign: TextAlign.center, style: AppTheme.s(13, color: gc.textSecondary)),
                  ),
                const SizedBox(height: 16),
                GhostButton(
                  label: sentenceCase(t.logBodyweight),
                  icon: PhosphorIconsBold.plus,
                  highlight: true,
                  onTap: () => showLogBodyweightSheet(context),
                ),
                const SizedBox(height: 12),
                ToolGroup([
                  ToolRow(
                    label: t.weightGoalLabel,
                    control: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _editGoal,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(goal > 0 ? fit.weightLabel(goal) : '—',
                            style: AppTheme.f(14, weight: FontWeight.w800, color: gc.accent)),
                        const SizedBox(width: 6),
                        Icon(PhosphorIconsBold.pencilSimple, size: 13, color: gc.accent),
                      ]),
                    ),
                  ),
                ]),
                if (goal > 0 && kg > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    diff.abs() < 0.05
                        ? t.weightGoalReached
                        : diff < 0
                            ? t.weightToLose(fit.weightLabel(-diff))
                            : t.weightToGain(fit.weightLabel(diff)),
                    textAlign: TextAlign.center,
                    style: AppTheme.f(12.5, weight: FontWeight.w700, color: diff.abs() < 0.05 ? gc.sage : gc.textSecondary),
                  ),
                ],
                if (fit.weightPace != null) ...[
                  _kicker(gc, t.paceTitle),
                  _paceCard(gc),
                ],
                if (recentGroups.length >= 2) ...[
                  _kicker(gc, _groupTitle(by)),
                  SoftCard(
                    radius: 22,
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
                    child: ValueLineChart(
                      values: [for (final w in recentGroups) fit.toDisplayWeight(w.$2)],
                      labels: [
                        for (var i = 0; i < recentGroups.length; i++)
                          labeled(i) ? _groupLabel(recentGroups[i].$1, by, short: true) : '',
                      ],
                      tags: [for (var i = 0; i < recentGroups.length; i++) labeled(i) ? null : ''],
                      format: (v) => fmt((v * 10).round() / 10),
                      color: gc.info,
                      goal: goal > 0 ? fit.toDisplayWeight(goal) : null,
                      fromZero: false,
                      height: 150,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SoftCard(
                    radius: 22,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Column(children: [
                      for (var i = rows.length - 1; i >= 0; i--)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(children: [
                            Expanded(
                              child: Text(_groupLabel(rows[i].$1, by),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.s(12.5, color: gc.textSecondary)),
                            ),
                            Text(fit.weightLabel(rows[i].$2),
                                style: AppTheme.f(13.5, weight: FontWeight.w800, color: gc.text)),
                            SizedBox(
                              width: 74,
                              child: i == 0 && rows.length == recentGroups.length
                                  ? const SizedBox.shrink()
                                  : Text(
                                      _signed(rows[i].$2 -
                                          recentGroups[recentGroups.length - rows.length + i - 1].$2),
                                      textAlign: TextAlign.right,
                                      style: AppTheme.f(12, weight: FontWeight.w700, color: gc.textTertiary),
                                    ),
                            ),
                          ]),
                        ),
                    ]),
                  ),
                ],
                if (all.isNotEmpty) ...[
                  _kicker(gc, t.bodyweightHistory),
                  SoftCard(
                    radius: 22,
                    padding: const EdgeInsets.only(left: 16),
                    child: Column(children: [
                      for (final e in all.reversed.take(_recentWeights)) BodyweightRow(entry: e, fat: fat),
                    ]),
                  ),
                  if (all.length > _recentWeights) ...[
                    const SizedBox(height: 10),
                    GhostButton(
                      label: '${t.healthSeeAll} · ${all.length}',
                      icon: PhosphorIconsRegular.listBullets,
                      onTap: () => showAllBodyweights(context),
                    ),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

const _recentWeights = 10;

Map<DateTime, double> bodyfatByDay() => {
      for (final m in fit.measureHistory('bodyfat').reversed) dayOf(m.date): m.value,
    };

Future<void> _deleteBodyweight(BuildContext context, BodyweightEntry e) async {
  final ok = await askConfirm(context,
      title: t.weightDeleteTitle,
      body: '${fit.weightLabel(e.kg)} · ${t.shortDateYear(e.date)}',
      confirmLabel: t.delete,
      danger: true);
  if (ok) fit.deleteBodyweight(e);
}

class BodyweightRow extends StatelessWidget {
  const BodyweightRow({super.key, required this.entry, required this.fat});

  final BodyweightEntry entry;
  final Map<DateTime, double> fat;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final e = entry;
    final bf = fat[dayOf(e.date)];
    return Row(children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.shortDateYear(e.date), style: AppTheme.s(12.5, color: gc.textSecondary)),
              if (bf != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('${t.measureBodyfat} · ${fit.bodyfatLabel(bf)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textTertiary)),
                ),
              if (e.note.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 2, end: 8),
                  child: Text(e.note,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textTertiary, height: 1.3)),
                ),
            ],
          ),
        ),
      ),
      Text(fit.weightLabel(e.kg), style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.text)),
      Semantics(
        button: true,
        label: '${t.delete} ${fit.weightLabel(e.kg)}',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _deleteBodyweight(context, e),
          child: SizedBox(
            width: 46,
            height: 42,
            child: Icon(PhosphorIconsRegular.trash, size: 14, color: gc.textTertiary),
          ),
        ),
      ),
    ]);
  }
}

Future<void> showAllBodyweights(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) => AnimatedBuilder(
        animation: fit,
        builder: (sheet, _) {
          final gc = sheet.gc;
          final all = [...fit.bodyweight]..sort((a, b) => b.date.compareTo(a.date));
          final fat = bodyfatByDay();
          final months = <DateTime, List<BodyweightEntry>>{};
          for (final e in all) {
            months.putIfAbsent(DateTime(e.date.year, e.date.month), () => []).add(e);
          }
          return Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.9),
            decoration: sheetDecoration(gc),
            child: SheetScroll(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.paddingOf(sheet).bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SheetHandle(),
                  const SizedBox(height: 16),
                  SheetTitle(sentenceCase(t.bodyweightHistory), subtitle: t.bodyweightLabel),
                  for (final m in months.entries) ...[
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4, top: 18, bottom: 10),
                      child: Row(children: [
                        Expanded(
                          child: Text(t.monthYear(m.key).toUpperCase(),
                              style: AppTheme.f(10.5,
                                  weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
                        ),
                        Text(
                            fit.weightLabel(m.value.fold<double>(0, (a, e) => a + e.kg) / m.value.length),
                            style: AppTheme.f(11.5, weight: FontWeight.w700, color: gc.textTertiary)),
                      ]),
                    ),
                    SoftCard(
                      radius: 22,
                      padding: const EdgeInsets.only(left: 16),
                      child: Column(children: [
                        for (final e in m.value) BodyweightRow(entry: e, fat: fat),
                      ]),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );

void showDaySheet(BuildContext context, DateTime date) => showAppSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _DaySheet(date: date),
    );

class _DaySheet extends StatelessWidget {
  const _DaySheet({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(animation: fit, builder: (context, _) => _body(context));
  }

  Widget _body(BuildContext context) {
    final gc = context.gc;
    final s = fit.daySummary(date);
    return Container(
      decoration: sheetDecoration(gc),
      clipBehavior: Clip.antiAlias,
      child: SheetScroll(
        padding: sheetPad(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            const SizedBox(height: 18),
            Text(t.longDate(date),
                style: AppTheme.d(20, weight: FontWeight.w700, color: gc.text)),
            const SizedBox(height: 14),
            if (s == null)
              _quietDay(gc)
            else ...[
              Row(children: [
                Expanded(child: _stat(gc, t.exercisesCaps, '${s.exercises}')),
                const SizedBox(width: 10),
                Expanded(child: _stat(gc, t.setsCaps, '${s.sets}')),
                const SizedBox(width: 10),
                Expanded(child: _stat(gc, t.volume, fit.volumeLabel(s.volume))),
                if (s.durationSec > 0 || fit.sessionsOn(date).length == 1) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: _stat(
                      gc,
                      t.timeCaps,
                      s.durationSec > 0 ? '${(s.durationSec / 60).round()}m' : '–',
                      hint: t.editDuration,
                      onTap: fit.sessionsOn(date).length == 1 ? () => _editDuration(context, fit.sessionsOn(date).single) : null,
                    ),
                  ),
                ],
              ]),
              const SizedBox(height: 16),
              Text(t.dayTapHint, style: AppTheme.s(11.5, color: gc.textTertiary)),
              const SizedBox(height: 10),
              for (final logged in fit.sessionsOn(date)) ...[
                _sessionHeader(context, gc, logged),
                for (final ex in [...logged.exercises]) _loggedRow(context, gc, logged, ex),
                const SizedBox(height: 6),
              ],
            ],
            if (!fit.sessionOpen && !_isFuture) ...[
              const SizedBox(height: 14),
              GhostButton(
                label: t.logWorkoutAction,
                icon: PhosphorIconsRegular.plus,
                onTap: () {
                  Navigator.of(context).pop();
                  showStartSheet(context, day: date);
                },
              ),
            ],
            if (s == null) ...[
              const SizedBox(height: 10),
              GhostButton(
                label: t.dayOffMark,
                icon: PhosphorIconsRegular.bed,
                onTap: () => showDayOffSheet(context, date),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _quietDay(GymColors gc) {
    final off = fit.dayOffOn(date);
    final text = off != null ? dayOffLabel(off) : (fit.isCheckedIn(date) ? t.dayOffTrained : t.restDay);
    return Row(children: [
      if (off != null) ...[
        Icon(dayOffIcon(off), size: 17, color: gc.textSecondary),
        const SizedBox(width: 8),
      ],
      Expanded(child: Text(text, style: AppTheme.s(14, color: gc.textSecondary))),
    ]);
  }

  bool get _isFuture {
    return dayOf(date).isAfter(todayDate());
  }

  Widget _sessionHeader(BuildContext context, GymColors gc, LoggedSession s) {
    final title = fit.sessionTitle(s);
    Widget icon(String label, IconData glyph, VoidCallback onTap) => Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox(width: 40, height: 40, child: Icon(glyph, size: 18, color: gc.textSecondary)),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(
            child: Semantics(
              button: true,
              label: t.sessionName,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _renameSession(context, s),
                child: Row(children: [
                  Flexible(
                    child: Text(
                      title ?? t.nameWorkout,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: title == null
                          ? AppTheme.f(15, weight: FontWeight.w600, color: gc.textTertiary)
                          : AppTheme.f(16, weight: FontWeight.w700, color: gc.text),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(PhosphorIconsRegular.pencilSimple, size: 13, color: gc.textTertiary),
                ]),
              ),
            ),
          ),
          if ([s.sleep, s.energy, s.stars, s.strain].any((v) => v != null)) ...[
            const SizedBox(width: 8),
            _checkInPill(context, gc, s),
            const SizedBox(width: 4),
          ],
          icon(t.moreOptions, PhosphorIconsRegular.dotsThree, () => _sessionMenu(context, s)),
          icon(t.workoutFullView, PhosphorIconsRegular.arrowsOut, () {
            Navigator.of(context).pop();
            fit.openWorkout(s);
          }),
        ]),
        if (fit.sessionsOn(date).length > 1) _sessionMeta(gc, s) else const SizedBox(height: 8),
        if (fit.momentsOf(s).isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 12),
            child: SessionPhotos(s),
          ),
      ],
    );
  }

  Future<void> _routineFrom(BuildContext context, LoggedSession s) async {
    final accent = context.gc.sage;
    final name = await askText(context, title: t.routineName, initial: fit.sessionTitle(s) ?? t.newRoutineName);
    if (name == null || !context.mounted || fit.routineFromLogged(s, name).isEmpty) return;
    showNotchToast(context, t.savedAsRoutine, icon: PhosphorIconsFill.listChecks, accent: accent);
  }

  void _sessionMenu(BuildContext context, LoggedSession s) {
    void go(BuildContext sheet, VoidCallback f) {
      Navigator.pop(sheet);
      f();
    }

    showAppSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final gc = sheet.gc;
        return Container(
          decoration: sheetDecoration(gc),
          clipBehavior: Clip.antiAlias,
          child: SheetScroll(padding: sheetPad(sheet), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SheetHandle(),
            const SizedBox(height: 16),
            SheetTitle(fit.sessionTitle(s) ?? t.longDate(s.dayKey)),
            const SizedBox(height: 14),
            OptionGroup([
              if (!fit.sessionOpen)
                OptionItem(t.continueWorkout,
                    icon: PhosphorIconsRegular.play, onTap: () => go(sheet, () => _confirmResume(context, s))),
              OptionItem(t.editDuration,
                  icon: PhosphorIconsRegular.timer, onTap: () => go(sheet, () => _editDuration(context, s))),
              OptionItem(t.historyAsRoutine,
                  icon: PhosphorIconsRegular.listPlus, onTap: () => go(sheet, () => _routineFrom(context, s))),
              OptionItem(fit.allWarmup(s) ? t.historyUnmarkWarmup : t.historyAllWarmup,
                  icon: PhosphorIconsRegular.thermometerSimple,
                  onTap: () => go(sheet, () => fit.setAllWarmup(s, !fit.allWarmup(s)))),
              OptionItem(t.deleteWorkout,
                  icon: PhosphorIconsRegular.trash,
                  danger: true,
                  onTap: () => go(sheet, () => _confirmDeleteWorkout(context, s))),
            ]),
          ])),
        );
      },
    );
  }

  void _showCheckIn(BuildContext context, LoggedSession s) => showAppSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (sheetCtx) {
          final gc = sheetCtx.gc;
          return Container(
            decoration: sheetDecoration(gc),
            clipBehavior: Clip.antiAlias,
            child: SheetScroll(padding: sheetPad(sheetCtx), child: AnimatedBuilder(
              animation: fit,
              builder: (_, _) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SheetHandle(),
                const SizedBox(height: 18),
                if (fit.isCardioSession(s)) ...[
                  SessionFeelCard(s, flat: true),
                  const SizedBox(height: 22),
                ],
                if (!fit.isCardioSession(s) || s.sleep != null || s.energy != null)
                  CheckInCard(s, flat: true),
                const SizedBox(height: 8),
              ]),
            )),
          );
        },
      );

  Widget _checkInPill(BuildContext context, GymColors gc, LoggedSession s) {
    Widget part(IconData icon, num? v, Color color) => Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 12, color: v == null ? gc.textTertiary : color),
          const SizedBox(width: 4),
          Text(v == null ? '–' : starsText(v.toDouble()), style: AppTheme.s(11, weight: FontWeight.w700, color: gc.textSecondary)),
        ]);
    return Semantics(
      button: true,
      label: t.checkInTitle,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _showCheckIn(context, s),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(100)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (fit.isCardioSession(s)) ...[
              part(PhosphorIconsRegular.star, s.stars, Tone.yellow.color),
              const SizedBox(width: 8),
              part(PhosphorIconsRegular.heartbeat, s.strain, Place.heart.ink),
            ] else ...[
              part(PhosphorIconsRegular.moon, s.sleep, Place.sleep.ink),
              const SizedBox(width: 8),
              part(PhosphorIconsRegular.lightning, s.energy, Place.food.ink),
            ],
          ]),
        ),
      ),
    );
  }

  Future<void> _renameSession(BuildContext context, LoggedSession s) async {
    final current = fit.sessionTitle(s) ?? '';
    final name = await askText(context, title: t.sessionName, initial: current, hint: t.sessionNameHint);
    if (name != null && name != current) fit.renameSession(s, name);
  }

  Widget _sessionMeta(GymColors gc, LoggedSession s) {
    final parts = [
      t.setCount(s.shownSetCount),
      if (s.volume > 0) fit.volumeLabel(s.volume),
      if (s.durationSec > 0) '${(s.durationSec / 60).round()} min',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(parts.join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.s(12.5, weight: FontWeight.w600, color: gc.textSecondary)),
    );
  }

  Future<void> _editDuration(BuildContext context, LoggedSession s) async {
    final now = s.durationSec > 0 ? (s.durationSec / 60).roundToDouble() : 60.0;
    final v = await askRuler(
      context,
      title: t.editDuration,
      value: now,
      min: 1,
      max: 24 * 60,
      step: 1,
      unit: 'min',
    );
    if (v != null && (v != now || s.durationSec <= 0)) fit.setSessionDuration(s, v.round() * 60);
  }

  Future<void> _confirmDeleteWorkout(BuildContext context, LoggedSession s) async {
    final ok = await askConfirm(
      context,
      title: t.deleteWorkout,
      body: t.deleteWorkoutBody,
      confirmLabel: t.delete,
      danger: true,
    );
    if (!ok) return;
    fit.deleteSession(s);
    if (context.mounted && fit.sessionsOn(date).isEmpty) Navigator.of(context).pop();
  }

  Future<void> _confirmResume(BuildContext context, LoggedSession s) async {
    if (fit.guided && s.dayKey == todayDate()) {
      final host = Navigator.of(context, rootNavigator: true).context;
      Navigator.of(context).pop();
      await showAddToSessionSheet(host, before: () => fit.resumeLoggedSession(s));
      return;
    }
    final ok = await askConfirm(
      context,
      title: t.continueWorkout,
      body: t.continueWorkoutBody,
      confirmLabel: t.continueWorkout,
    );
    if (!ok || !context.mounted) return;
    Navigator.of(context).pop();
    fit.resumeLoggedSession(s);
  }

  Widget _loggedRow(BuildContext context, GymColors gc, LoggedSession s, LoggedExercise e) {
    final detail = fit.setsSummary(e.sets, id: e.id);
    final kcal = fit.cardioKcal(s, e);
    final records = fit.recordSets;
    final broke = [for (final st in e.workingSets) if (records.contains(st)) st];
    return Semantics(
      button: true,
      label: '${t.editEntry} ${e.name}',
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showEditLoggedSheet(context, s, e),
      child: Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: gc.accent, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.name, style: AppTheme.s(13, weight: FontWeight.w600, color: gc.text)),
                const SizedBox(height: 2),
                Text(detail, style: AppTheme.s(11, color: gc.textSecondary)),
                if (broke.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(children: [
                    RecordBadge(label: sentenceCase(t.personalRecord), size: 16),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(broke.map((st) => fit.loggedSetLabel(st, id: e.id)).join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.s(11, weight: FontWeight.w700, color: gc.brass)),
                    ),
                  ]),
                ],
                if (kcal != null) ...[
                  const SizedBox(height: 2),
                  Text('${kcal.own ? '' : '≈ '}${fit.energyOf(kcal.active)} ${fit.energyUnit} ${t.kcalActive}',
                      style: AppTheme.s(11, weight: FontWeight.w600, color: gc.warn)),
                ],
                for (var i = 0; i < e.sets.length; i++)
                  if (e.sets[i].note.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(PhosphorIconsFill.notePencil, size: 11, color: gc.textTertiary),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(t.setNoteLine(i + 1, e.sets[i].note),
                            style: AppTheme.s(11, color: gc.textSecondary, height: 1.3)),
                      ),
                    ]),
                  ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8, top: 2),
            child: Icon(PhosphorIconsRegular.caretRight, size: 14, color: gc.textTertiary),
          ),
        ],
      ),
      ),
      ),
    );
  }

  Widget _stat(GymColors gc, String label, String value, {VoidCallback? onTap, String? hint}) {
    Widget fit1(Widget child) =>
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: child);
    final card = SoftCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          fit1(Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label,
                maxLines: 1,
                softWrap: false,
                style: AppTheme.s(9, weight: FontWeight.w600, color: gc.textSecondary, letterSpacing: 1)),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              Icon(PhosphorIconsRegular.pencilSimple, size: 10, color: gc.textSecondary),
            ],
          ])),
          const SizedBox(height: 4),
          fit1(Text(value,
              maxLines: 1, softWrap: false, style: AppTheme.d(17, weight: FontWeight.w700, color: gc.text))),
        ],
      ),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      label: hint,
      child: Pressable(scale: 0.96, onTap: onTap, child: card),
    );
  }
}

class _LogBodyweightSheet extends StatefulWidget {
  const _LogBodyweightSheet({required this.start});
  final double start;
  @override
  State<_LogBodyweightSheet> createState() => _LogBodyweightSheetState();
}

class _LogBodyweightSheetState extends State<_LogBodyweightSheet> {
  late double _shown = ((fit.toDisplayWeight(widget.start)) * 10).round() / 10;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom + MediaQuery.paddingOf(context).bottom),
      decoration: sheetDecoration(gc),
      child: SheetScroll(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetHandle(),
          const SizedBox(height: 18),
          SheetTitle(titleCase(t.logBodyweight)),
          const SizedBox(height: 18),
          Ltr(child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              RollingText(_shown.toStringAsFixed(1),
                  style: AppTheme.f(52, weight: FontWeight.w800, color: gc.text, height: 1.1)),
              const SizedBox(width: 6),
              Text(fit.units, style: AppTheme.f(18, weight: FontWeight.w700, color: gc.textSecondary)),
            ],
          )),
          const SizedBox(height: 16),
          RulerPicker(
            value: _shown,
            min: fit.isLb ? 60 : 25,
            max: fit.isLb ? 660 : 300,
            step: 0.1,
            majorEvery: 10,
            label: (v) => '${v.round()}',
            onChanged: (v) => setState(() => _shown = v),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              Icon(PhosphorIconsRegular.notePencil, size: 16, color: gc.textTertiary),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _note,
                  maxLines: 3,
                  minLines: 1,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                  cursorColor: gc.accent,
                  style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.text),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    counterText: '',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    hintText: t.bodyweightNoteHint,
                    hintStyle: AppTheme.f(13.5, weight: FontWeight.w500, color: gc.textTertiary),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: t.save,
            onTap: () {
              fit.addBodyweight(fit.fromDisplayWeight(_shown), note: _note.text);
              Navigator.of(context).pop();
            },
          ),
        ],
      )),
    );
  }

}

void showEditLoggedSheet(BuildContext context, LoggedSession s, LoggedExercise e) {
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      final gc = sheetCtx.gc;
      return OnceArea(child: AnimatedBuilder(
        animation: fit,
        builder: (sheetCtx, _) {
          if (!s.exercises.contains(e)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
            });
          }
          final repsOnly = fit.isRepsOnly(e.id);
          return Container(
            padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
            decoration: sheetDecoration(gc),
            child: SafeArea(
              child: SheetScroll(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SheetHandle(),
                    const SizedBox(height: 18),
                    Text(e.name, style: AppTheme.d(20, weight: FontWeight.w700, color: gc.text)),
                    const SizedBox(height: 16),
                    for (int i = 0; i < e.sets.length; i++) ...[
                      _editSetRow(sheetCtx, gc, s, e, i, repsOnly),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 4),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => fit.addLoggedSet(e),
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border.all(color: gc.border),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(t.addSet,
                            style: AppTheme.s(13,
                                weight: FontWeight.w600, color: gc.textSecondary, letterSpacing: 1)),
                      ),
                    ),
                    if (fit.loggedDistance(e) && fit.walksOrRuns(e)) ...[
                      const SizedBox(height: 12),
                      _cardioKcalCard(sheetCtx, gc, s, e),
                    ],
                    const SizedBox(height: 16),
                    PrimaryButton(label: t.done, onTap: () => Navigator.pop(sheetCtx), height: 52),
                    if (s.exercises.length > 1) ...[
                      const SizedBox(height: 6),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _dropLogged(sheetCtx, s, e),
                        child: SizedBox(
                          height: 44,
                          child: Center(
                            child: Text(t.dropExerciseAction,
                                style: AppTheme.f(14, weight: FontWeight.w700, color: gc.danger)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ));
    },
  );
}

Future<void> _dropLogged(BuildContext context, LoggedSession s, LoggedExercise e) async {
  final last = s.exercises.length == 1;
  final ok = await askConfirm(
    context,
    title: last ? t.deleteWorkout : t.deleteEntry,
    body: last ? t.deleteWorkoutBody : t.deleteEntryBody(e.name),
    confirmLabel: t.delete,
    danger: true,
  );
  if (ok) fit.deleteLoggedExercise(s, e);
}

Widget _cardioKcalCard(BuildContext context, GymColors gc, LoggedSession s, LoggedExercise e) {
  final kcal = fit.cardioKcal(s, e);
  final incline = e.incline ?? 0;
  Widget link(String label, VoidCallback onTap) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(label, style: AppTheme.s(13, weight: FontWeight.w600, color: gc.accent)),
        ),
      );
  return Container(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
    decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(14)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(PhosphorIconsFill.fire, size: 18, color: gc.warn),
            const SizedBox(width: 8),
            if (kcal == null)
              Expanded(child: Text(t.kcalNeedsData, style: AppTheme.s(13, color: gc.textSecondary)))
            else ...[
              Text('${kcal.own ? '' : '≈ '}${fit.energyOf(kcal.active)} ${fit.energyUnit}',
                  style: AppTheme.d(20, weight: FontWeight.w700, color: gc.text)),
              const SizedBox(width: 6),
              Expanded(
                child: Text('${t.kcalActive} · ${kcal.own ? t.kcalYours : t.kcalEstimated}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.s(12, color: gc.textSecondary)),
              ),
            ],
          ],
        ),
        if (kcal != null) ...[
          const SizedBox(height: 4),
          Text(t.kcalTotalRest('${fit.energyOf(kcal.total)} ${fit.energyUnit}'),
              style: AppTheme.s(11.5, color: gc.textTertiary)),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: Text(t.inclineLabel, style: AppTheme.s(13, weight: FontWeight.w500, color: gc.text))),
            StepperControl(
              value: '${fmt(incline)} %',
              onDec: () => fit.setLoggedIncline(e, incline - 0.5),
              onInc: () => fit.setLoggedIncline(e, incline + 0.5),
              onEdit: () async {
                final v = await askNumber(context, title: t.inclineLabel, initial: fmt(incline), decimal: true);
                if (v != null) fit.setLoggedIncline(e, v);
              },
              minWidth: 52,
              btnSize: 26,
              gap: 8,
              fontSize: 14,
            ),
          ],
        ),
        if (kcal != null && !kcal.own) ...[
          const SizedBox(height: 6),
          Text(t.kcalHowEstimated, style: AppTheme.s(11, color: gc.textTertiary, height: 1.35)),
        ],
        Row(
          children: [
            link(t.kcalUseOwn, () async {
              final v = await askNumber(context,
                  title: t.kcalOwnTitle, initial: kcal == null ? '' : '${fit.energyOf(kcal.active)}', decimal: false);
              if (v != null) fit.setLoggedKcal(e, fit.kcalFromShown(v).round());
            }),
            if (e.kcal != null) ...[
              const SizedBox(width: 18),
              link(t.kcalBackToEstimate, () => fit.setLoggedKcal(e, null)),
            ],
          ],
        ),
      ],
    ),
  );
}

Widget _editSetRow(BuildContext context, GymColors gc, LoggedSession s, LoggedExercise e, int i, bool repsOnly) {
  final set = e.sets[i];
  final distance = fit.loggedDistance(e);
  final timed = !distance && fit.loggedTimed(e);
  Widget cell(String label, String value, VoidCallback onDec, VoidCallback onInc,
          {double minWidth = 30, Future<void> Function(BuildContext)? edit}) =>
      Expanded(
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  maxLines: 1,
                  style: AppTheme.s(9.5, weight: FontWeight.w600, color: gc.textTertiary, letterSpacing: 1)),
            ),
            const SizedBox(height: 2),
            Builder(
              builder: (ctx) => FittedBox(
                fit: BoxFit.scaleDown,
                child: StepperControl(
                  value: value,
                  onDec: onDec,
                  onInc: onInc,
                  onEdit: edit == null ? null : () => edit(ctx),
                  minWidth: minWidth,
                  btnSize: 26,
                  gap: 8,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      );
  final time = cell(t.timeCol, durationLabel(set.sec ?? 0), () => fit.bumpLoggedSec(e, i, -1),
      () => fit.bumpLoggedSec(e, i, 1),
      minWidth: 40);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(14)),
    child: Row(
      children: [
        Builder(
          builder: (ctx) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () async {
              final k = await askSetKind(ctx, set.kind);
              if (k != null) fit.setLoggedKind(e, i, k);
            },
            child: Padding(
              padding: const EdgeInsets.only(top: 15),
              child: SizedBox(
                width: 22,
                child: Text(set.kind == SetKind.normal ? '${i + 1}' : setKindTag(set.kind),
                    style: AppTheme.d(15, weight: FontWeight.w700, color: setKindColor(gc, set.kind))),
              ),
            ),
          ),
        ),
        if (distance) ...[
          cell(t.distanceCol(fit.distanceUnitFor(e.id)).replaceAll(RegExp(r'\s*\(.*\)'), ''), fit.distanceValueFor(e.id, set.km ?? 0),
              () => fit.bumpLoggedKm(e, i, -1), () => fit.bumpLoggedKm(e, i, 1),
              minWidth: 36, edit: (ctx) async {
            final v = await askNumber(ctx,
                title: t.distanceCol(fit.distanceUnitFor(e.id)).replaceAll(RegExp(r'\s*\(.*\)'), ''),
                initial: fit.distanceValueFor(e.id, set.km ?? 0),
                decimal: true);
            if (v != null) fit.setLoggedKmShown(e, i, v);
          }),
          time,
        ] else ...[
          if (timed)
            time
          else if (set.sided) ...[
            cell(t.repsLeftCol, '${set.left}', () => fit.bumpLoggedSide(e, i, true, -1),
                () => fit.bumpLoggedSide(e, i, true, 1),
                minWidth: 22, edit: (ctx) async {
              final v = await askNumber(ctx, title: t.repsLeftCol, initial: '${set.left}', decimal: false);
              if (v != null) fit.setLoggedSide(e, i, true, v.round());
            }),
            cell(t.repsRightCol, '${set.right}', () => fit.bumpLoggedSide(e, i, false, -1),
                () => fit.bumpLoggedSide(e, i, false, 1),
                minWidth: 22, edit: (ctx) async {
              final v = await askNumber(ctx, title: t.repsRightCol, initial: '${set.right}', decimal: false);
              if (v != null) fit.setLoggedSide(e, i, false, v.round());
            }),
          ] else
            cell(t.repsCol, '${set.reps}', () => fit.bumpLoggedReps(e, i, -1), () => fit.bumpLoggedReps(e, i, 1),
                edit: (ctx) async {
              final v = await askNumber(ctx, title: t.repsCol, initial: '${set.reps}', decimal: false);
              if (v != null) fit.setLoggedReps(e, i, v.round());
            }),
          if (!repsOnly && (!timed || set.weight > 0))
            cell(t.weightCol(fit.unitsFor(e.id).toUpperCase()), fmt((fit.toShownFor(e.id, set.weight) * 100).round() / 100),
                () => fit.bumpLoggedWeight(e, i, -1),
                () => fit.bumpLoggedWeight(e, i, 1),
                minWidth: 34, edit: (ctx) async {
              final shown = (fit.toShownFor(e.id, set.weight) * 100).round() / 100;
              final v = await askNumber(ctx,
                  title: t.weightCol(fit.unitsFor(e.id).toUpperCase()), initial: fmt(shown), decimal: true);
              if (v != null) fit.setLoggedWeightShown(e, i, v);
            }),
        ],
        Semantics(
          button: true,
          label: t.removeSet,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => OnceArea.tap(
                context, () => e.sets.length > 1 ? fit.removeLoggedSet(s, e, i) : _dropLogged(context, s, e)),
            child: SizedBox(
              width: 36,
              height: 40,
              child: Icon(PhosphorIconsRegular.x, size: 14, color: gc.textTertiary),
            ),
          ),
        ),
      ],
    ),
  );
}

void showHeatToneSheet(BuildContext context) {
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _HeatToneSheet(),
  );
}

class _HeatToneSheet extends StatefulWidget {
  const _HeatToneSheet();

  @override
  State<_HeatToneSheet> createState() => _HeatToneSheetState();
}

class _HeatToneSheetState extends State<_HeatToneSheet> {
  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return AppSheet(children: [
      SheetTitle(t.heatToneTitle),
      const SizedBox(height: 20),
      for (final (i, tone) in kHeatTones.indexed) ...[
        if (i > 0) const SizedBox(height: 10),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => fit.setHeatTone(tone)),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: gc.bgRaised2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: fit.heatTone == tone ? gc.text : Colors.transparent, width: 1.4),
            ),
            child: Row(children: [
              for (final c in heatRamp(gc, tone))
                Container(
                  width: 20,
                  height: 20,
                  margin: const EdgeInsetsDirectional.only(end: 6),
                  decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(6)),
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(t.heatToneName(tone), style: AppTheme.f(14, weight: FontWeight.w600, color: gc.text)),
              ),
              if (fit.heatTone == tone) Icon(PhosphorIconsBold.check, size: 16, color: gc.text),
            ]),
          ),
        ),
      ],
    ]);
  }
}

void openBodyweightTrend(BuildContext context) {
  final list = [...fit.bodyweight]..sort((a, b) => a.date.compareTo(b.date));
  openTrendScreen(context, title: titleCase(t.bodyweight), series: [
    TrendSeries(
      name: titleCase(t.bodyweight),
      unit: fit.units,
      points: [for (final e in list) (date: e.date, value: fit.toDisplayWeight(e.kg))],
      format: (v) => fmt((v * 10).round() / 10),
      judged: false,
      color: context.gc.info,
    ),
  ]);
}
