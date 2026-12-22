import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/sleep_night.dart';
import '../services/vital_scale.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'band_sheet.dart' show nightSourceName;
import 'glass.dart';
import 'health_cards.dart' show healthWhen, openSleepTrend;
import 'sleep_graph.dart';
import 'ui_kit.dart';
import 'vital_sheet.dart' show BigFigure, FactTile;
import 'vital_zones.dart';

export 'sleep_graph.dart' show kSleepOrder, sleepStageColor, sleepStageName;

String _stageHint(SleepStage s) => switch (s) {
      SleepStage.awake => t.sleepHintAwake,
      SleepStage.rem => t.sleepHintRem,
      SleepStage.light => t.sleepHintLight,
      SleepStage.deep => t.sleepHintDeep,
      SleepStage.asleep => '',
    };

(int, int) sleepUsualShare(SleepStage s) => switch (s) {
      SleepStage.awake => (0, 5),
      SleepStage.rem => (20, 25),
      SleepStage.light => (47, 60),
      SleepStage.deep => (10, 20),
      SleepStage.asleep => (0, 100),
    };

String sleepTime(int minutes) => '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';

String _length(int minutes) =>
    minutes < 60 ? t.recipeMinutes(minutes) : '${sleepTime(minutes)} ${t.unitHours}';

class SleepStageBar extends StatelessWidget {
  const SleepStageBar({super.key, required this.night, this.height = 8});

  final SleepNight night;
  final double height;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final parts = [
      for (final s in [...kSleepOrder, SleepStage.asleep])
        if (night.minutesOf(s) case final m when m > 0) (s, m),
    ];
    if (parts.isEmpty) return SizedBox(height: height);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: SizedBox(
          height: height,
          child: Row(children: [
            for (final (i, (s, m)) in parts.indexed) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(flex: m, child: ColoredBox(color: sleepStageColor(gc, s), child: const SizedBox.expand())),
            ],
          ]),
        ),
      ),
    );
  }
}

void showSleepSheet(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ListenableBuilder(listenable: fit, builder: (context, _) => _SleepSheet()),
    );

class _SleepSheet extends StatefulWidget {
  const _SleepSheet();

  @override
  State<_SleepSheet> createState() => _SleepSheetState();
}

class _SleepSheetState extends State<_SleepSheet> {
  late DateTime _day = fit.lastNight?.day ?? todayDate();

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    if (fit.nightOn(_day) case final night?) fit.loadNight(night);
  }

  void _choose(DateTime day) {
    HapticFeedback.selectionClick();
    setState(() => _day = day);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final night = fit.nightOn(_day);
    return AppSheet(children: [
      SheetTitle(t.healthSleep, subtitle: [healthWhen(_day), ?nightSourceName(_day)].join(' · ')),
      const SizedBox(height: 14),
      if (night != null) ..._night(gc, night),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(child: SectionLabel(t.healthLast7)),
        FullViewChip(onTap: () => openSleepTrend(context)),
      ]),
      const SizedBox(height: 10),
      _week(gc),
      const SizedBox(height: 14),
      _goal(gc),
      const SizedBox(height: 14),
      Text(t.sleepEstimate,
          textAlign: TextAlign.center,
          style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary, height: 1.35)),
      const SizedBox(height: 14),
      PrimaryButton(label: t.done, onTap: () => Navigator.of(context).pop()),
    ]);
  }

  List<Widget> _night(GymColors gc, SleepNight night) {
    final usual = fit.sleepVsUsual(_day);
    final beds = fit.bedtimes(_day);
    final minor = AppTheme.f(13, weight: FontWeight.w600, color: gc.textSecondary, height: 1.4);
    return [
      BigFigure(sleepTime(night.totalMinutes), t.unitHours),
      const SizedBox(height: 4),
      ZoneWordLine(
        zone: VitalScale.sleep.zoneOf(night.totalMinutes.toDouble()),
        note: '${t.clockTime(night.start)} – ${t.clockTime(night.end)}',
        size: 13,
        centered: true,
      ),
      for (final nap in night.naps)
        Text(t.sleepNapAt(t.clockTime(nap.start), t.clockTime(nap.end)), textAlign: TextAlign.center, style: minor),
      if (night.naps.isEmpty && night.napMinutes > 0)
        Text(t.sleepNapFor(_length(night.napMinutes)), textAlign: TextAlign.center, style: minor),
      if (usual != null)
        Text(
          usual.abs() < 10 ? t.sleepSame : (usual > 0 ? t.sleepMore(_length(usual)) : t.sleepLess(_length(-usual))),
          textAlign: TextAlign.center,
          style: minor,
        ),
      const SizedBox(height: 18),
      if (night.staged) ...[
        Semantics(
          label: [
            for (final s in kSleepOrder) '${sleepStageName(s)} ${_length(night.minutesOf(s))}',
          ].join(', '),
          child: SleepGraph(night: night),
        ),
        const SizedBox(height: 18),
        for (final s in kSleepOrder) _stageRow(gc, night, s),
        Row(children: [
          _usualBox(gc, 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(t.sleepUsualShare,
                style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textTertiary)),
          ),
        ]),
        const SizedBox(height: 14),
      ] else ...[
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
          child: Text(t.sleepNoStages,
              textAlign: TextAlign.center,
              style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
        ),
        const SizedBox(height: 10),
      ],
      Row(children: [
        Expanded(child: FactTile(t.sleepInBed, sleepTime(night.inBed))),
        const SizedBox(width: 8),
        Expanded(child: FactTile(t.sleepStageAsleep, sleepTime(night.asleepMinutes))),
        const SizedBox(width: 8),
        Expanded(child: FactTile(t.sleepWoke, night.staged ? '${night.awakenings}' : '—')),
      ]),
      if (beds != null) ...[
        const SizedBox(height: 14),
        Row(children: [
          Icon(PhosphorIconsRegular.bed, size: 16, color: gc.textTertiary),
          const SizedBox(width: 9),
          Expanded(
            child: Text(t.sleepBedtimes(t.clockTime(beds.from), t.clockTime(beds.to)),
                style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.35)),
          ),
        ]),
      ],
    ];
  }

  Widget _usualBox(GymColors gc, double width) => Container(
        width: width,
        height: 12,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: gc.textSecondary.withValues(alpha: 0.8), width: 1.3),
        ),
      );

  Widget _stageRow(GymColors gc, SleepNight night, SleepStage s) {
    final minutes = night.minutesOf(s);
    final share = s == SleepStage.awake
        ? (night.inBed <= 0 ? 0 : (minutes / night.inBed * 100).round())
        : night.shareOf(s);
    final (low, high) = sleepUsualShare(s);
    final color = sleepStageColor(gc, s);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 96),
            child: FitText(sleepStageName(s), style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(_stageHint(s),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary)),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 88),
            child: FitText(_length(minutes), style: AppTheme.f(14.5, weight: FontWeight.w800, color: gc.text)),
          ),
          SizedBox(
            width: 40,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              heightFactor: 1,
              child: FitText('$share%', style: AppTheme.f(12, weight: FontWeight.w700, color: gc.textSecondary)),
            ),
          ),
        ]),
        const SizedBox(height: 7),
        Ltr(
          child: SizedBox(
            height: 12,
            child: LayoutBuilder(
              builder: (context, box) => Stack(alignment: Alignment.centerLeft, children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(color: gc.mutedFill, borderRadius: BorderRadius.circular(6)),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  width: share <= 0 ? 0 : (box.maxWidth * share / 100).clamp(6.0, box.maxWidth),
                  height: 6,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
                ),
                Positioned(
                  left: box.maxWidth * low / 100,
                  child: _usualBox(gc, box.maxWidth * (high - low) / 100),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _goal(GymColors gc) {
    final week = fit.sleepGoalWeek;
    void change(int by) {
      HapticFeedback.selectionClick();
      setState(() => fit.setSleepGoal(fit.sleepGoal + by));
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Icon(PhosphorIconsFill.moonStars, size: 18, color: gc.warn),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.sleepGoal, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
            const SizedBox(height: 1),
            Text(t.sleepGoalHit(week.hit, week.nights),
                style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.3)),
          ]),
        ),
        const SizedBox(width: 8),
        StepperControl(
          value: sleepTime(fit.sleepGoal),
          minWidth: 48,
          gap: 6,
          onDec: () => change(-15),
          onInc: () => change(15),
        ),
      ]),
    );
  }

  Widget _week(GymColors gc) {
    const tall = 84.0;
    final days = fit.healthLastDays(7);
    final nights = [for (final d in days) fit.nightOn(d)];
    final top = nights.fold(fit.sleepGoal, (n, x) => x != null && x.totalMinutes > n ? x.totalMinutes : n);
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (var i = 0; i < days.length; i++)
        Expanded(
          child: Semantics(
            button: nights[i] != null,
            selected: days[i] == _day,
            label: healthWhen(days[i]),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: nights[i] == null ? null : () => _choose(days[i]),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: double.infinity,
                  height: tall + 20,
                  child: Stack(alignment: Alignment.bottomCenter, children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: tall * fit.sleepGoal / top,
                      child: Row(children: [
                        for (var k = 0; k < 5; k++)
                          Expanded(
                            child: Container(
                              height: 1.5,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              color: gc.warn.withValues(alpha: 0.55),
                            ),
                          ),
                      ]),
                    ),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        height: 13,
                        color: gc.bgRaised,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: FitText(nights[i] == null ? '' : sleepTime(nights[i]!.totalMinutes),
                            style: AppTheme.f(10,
                                weight: FontWeight.w700,
                                height: 1.2,
                                color: days[i] == _day ? gc.text : gc.textTertiary)),
                      ),
                      const SizedBox(height: 5),
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: days[i] == _day ? 1 : 0.45,
                        child: _bar(gc, nights[i], tall, top),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(height: 7),
                Text(t.weekdayInitial(days[i].weekday),
                    style: AppTheme.f(10.5,
                        weight: FontWeight.w700, color: days[i] == _day ? gc.text : gc.textTertiary)),
              ]),
            ),
          ),
        ),
    ]);
  }

  Widget _bar(GymColors gc, SleepNight? night, double tall, int top) {
    if (night == null) {
      return Container(
        width: 18,
        height: 4,
        decoration: BoxDecoration(color: gc.mutedFill, borderRadius: BorderRadius.circular(4)),
      );
    }
    final parts = [
      for (final s in [SleepStage.rem, SleepStage.light, SleepStage.asleep, SleepStage.deep])
        if (night.minutesOf(s) case final m when m > 0) (s, m),
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 18,
        height: (tall * night.totalMinutes / top).clamp(8.0, tall),
        child: Column(children: [
          for (final (s, m) in parts)
            Expanded(flex: m, child: ColoredBox(color: sleepStageColor(gc, s), child: const SizedBox.expand())),
        ]),
      ),
    );
  }
}
