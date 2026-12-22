import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/sleep_night.dart';
import '../screens/night_screen.dart';
import '../services/vital_scale.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'band_sheet.dart' show nightSourceName;
import 'glass.dart';
import 'health_cards.dart' show healthWhen, openSleepTrend;
import 'sleep_graph.dart';
import 'ui_kit.dart';
import 'vital_sheet.dart' show BigFigure, WeekHead;
import 'vital_zones.dart';

export 'sleep_graph.dart' show kSleepOrder, sleepStageColor, sleepStageName, sleepTime;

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

  SleepStage? get _only => fit.nightStage;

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

  int _minutes(SleepNight night) => _only == null ? night.totalMinutes : night.minutesOf(_only!);

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final night = fit.nightOn(_day);
    final days = fit.healthLastDays(7);
    final nights = [for (final d in days) fit.nightOn(d)];
    final kept = [for (final n in nights) if (n != null) _minutes(n)];
    return AppSheet(children: [
      Stack(children: [
        SizedBox(
          width: double.infinity,
          child: SheetTitle(t.healthSleep, subtitle: [healthWhen(_day), ?nightSourceName(_day)].join(' · ')),
        ),
        if (night != null && night.staged) PositionedDirectional(top: -9, end: -8, child: _fullButton(gc)),
      ]),
      const SizedBox(height: 14),
      if (night != null) ...[
        BigFigure(sleepTime(night.totalMinutes), t.unitHours),
        const SizedBox(height: 4),
        ZoneWordLine(
          zone: VitalScale.sleep.zoneOf(night.totalMinutes.toDouble()),
          note: [
            if (!night.staged) '${t.clockTime(night.start)} – ${t.clockTime(night.end)}',
            if (night.napMinutes > 0) t.sleepNapFor(_length(night.napMinutes)),
          ].join(' · '),
          size: 13,
          centered: true,
        ),
        const SizedBox(height: 18),
        if (night.staged)
          SleepGraph(night: night, back: gc.bgRaised)
        else
          Text(t.sleepNoStages,
              textAlign: TextAlign.center,
              style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textTertiary, height: 1.4)),
      ],
      const SizedBox(height: 22),
      WeekHead(
        average: kept.length < 2 ? null : sleepTime((kept.fold(0, (a, b) => a + b) / kept.length).round()),
        onFull: () => openSleepTrend(context),
      ),
      const SizedBox(height: 10),
      _week(gc, days, nights),
      const SizedBox(height: 16),
      _goal(gc),
      const SizedBox(height: 18),
      PrimaryButton(label: t.done, onTap: () => Navigator.of(context).pop()),
    ]);
  }

  Widget _fullButton(GymColors gc) => Semantics(
        button: true,
        label: t.trendFullView,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => openNight(context, _day),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(PhosphorIconsRegular.arrowsOutSimple, size: 20, color: gc.textSecondary),
          ),
        ),
      );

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

  Widget _week(GymColors gc, List<DateTime> days, List<SleepNight?> nights) {
    const tall = 84.0;
    final top = nights.fold(_only == null ? fit.sleepGoal : 1, (n, x) => x == null ? n : math.max(n, _minutes(x)));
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
                      bottom: tall * math.min(1, fit.sleepGoal / top),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: _only == null ? 1 : 0,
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
                    ),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        height: 13,
                        color: gc.bgRaised,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: FitText(nights[i] == null ? '' : sleepTime(_minutes(nights[i]!)),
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
    bool shown(SleepStage s) => _only == null ? s != SleepStage.awake : s == _only;
    final parts = [
      (sleepNapColor, _only == null ? night.napMinutes : 0),
      for (final s in const [SleepStage.awake, SleepStage.rem, SleepStage.light, SleepStage.asleep, SleepStage.deep])
        (sleepStageColor(gc, s), shown(s) ? night.minutesOf(s) : 0),
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final (color, minutes) in parts)
          AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            width: 18,
            height: tall * minutes / top,
            color: color,
          ),
      ]),
    );
  }
}
