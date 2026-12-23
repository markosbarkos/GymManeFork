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
import 'glass.dart';
import 'health_cards.dart' show healthWhen, openSleepTrend;
import 'sleep_graph.dart';
import 'ui_kit.dart';
import 'vital_sheet.dart' show BigFigure;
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

  @override
  void initState() {
    super.initState();
    fit.nightStages.clear();
    _load();
  }

  void _load() {
    if (fit.nightOn(_day) case final night?) fit.loadNight(night);
  }

  void _choose(DateTime day) {
    HapticFeedback.selectionClick();
    if (fit.nightOn(day)?.staged == false) fit.nightStages.clear();
    setState(() => _day = day);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final night = fit.nightOn(_day);
    Widget inset(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);
    return AppSheet(side: 0, children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          const SizedBox(width: 44),
          Expanded(child: SheetTitle(t.healthSleep, subtitle: healthWhen(_day))),
          SizedBox(width: 44, height: 44, child: night != null && night.staged ? _fullButton(gc) : null),
        ]),
      ),
      if (night != null) ...[
        const SizedBox(height: 14),
        inset(BigFigure(sleepTime(nightMinutes(night) ?? night.totalMinutes), t.unitHours, large: true)),
        const SizedBox(height: 3),
        inset(_about(gc, night)),
        const SizedBox(height: 8),
        if (night.staged) ...[
          SleepGraph(night: night, back: gc.bgRaised),
          const SizedBox(height: 20),
          inset(NightPicks(night: night)),
        ] else ...[
          const SizedBox(height: 10),
          inset(Text(t.sleepNoStages,
              textAlign: TextAlign.center,
              style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textTertiary, height: 1.4))),
        ],
      ],
      const SizedBox(height: 18),
      ..._week(gc),
      const SizedBox(height: 22),
      inset(_goal(gc)),
      const SizedBox(height: 16),
      inset(PrimaryButton(label: t.done, onTap: () => Navigator.of(context).pop())),
    ]);
  }

  Widget _fullButton(GymColors gc) => Semantics(
        button: true,
        label: t.trendFullView,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => openNight(context, _day),
          child: Icon(PhosphorIconsRegular.arrowsOutSimple, size: 21, color: gc.textSecondary),
        ),
      );

  Widget _about(GymColors gc, SleepNight night) {
    final picked = night.staged ? fit.nightStages : const <SleepStage>{};
    final zone = VitalScale.sleep.zoneOf(night.totalMinutes.toDouble());
    final nap = night.napMinutes;
    final (color, word, note) = picked.isNotEmpty
        ? (sleepStageColor(gc, picked.first), nightStageNames(), '${night.shareIn(picked)}%')
        : (
            zoneColor(gc, zone.tone),
            zoneName(zone.word),
            [
              if (!night.staged) '${t.clockTime(night.start)} – ${t.clockTime(night.end)}',
              if (nap > 0) const {8, 11, 18}.contains(nap) ? t.sleepWithNapAn(_length(nap)) : t.sleepWithNap(_length(nap)),
            ].join(' · '),
          );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, spacing: 7, children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        Text(word, style: AppTheme.f(14.5, weight: FontWeight.w800, color: gc.text, height: 1.5)),
        if (note.isNotEmpty)
          Text(note, style: AppTheme.f(14.5, weight: FontWeight.w600, color: gc.textSecondary, height: 1.5)),
      ]),
    );
  }

  Widget _goal(GymColors gc) {
    void change(int by) {
      HapticFeedback.selectionClick();
      setState(() => fit.setSleepGoal(fit.sleepGoal + by));
    }

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Icon(PhosphorIconsFill.moonStars, size: 20, color: gc.warn),
        const SizedBox(width: 12),
        Expanded(child: FitText(t.sleepGoal, style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text))),
        const SizedBox(width: 8),
        StepperControl(
          value: sleepTime(fit.sleepGoal),
          minWidth: 48,
          btnSize: 44,
          gap: 0,
          fontSize: 17,
          onDec: () => change(-15),
          onInc: () => change(15),
        ),
      ]),
    );
  }

  List<Widget> _week(GymColors gc) {
    final days = fit.healthLastDays(7);
    final kept = [for (final d in days) ?nightMinutes(fit.nightOn(d))];
    final average = kept.length < 2
        ? t.trendFullView
        : t.sleepAverage(sleepTime((kept.fold(0, (a, b) => a + b) / kept.length).round()));
    final whole = fit.nightStages.isEmpty;
    final top = kept.fold(whole ? fit.sleepGoal : 1, math.max);
    return [
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(22, 0, 14, 0),
        child: Row(children: [
          Expanded(child: FitText(t.healthLast7, style: AppTheme.f(16, weight: FontWeight.w800, color: gc.text))),
          Pressable(
            scale: 0.95,
            onTap: () => openSleepTrend(context),
            child: Container(
              height: 44,
              padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 4, 0),
              child: Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: [
                Text(average, style: AppTheme.f(14, weight: FontWeight.w700, color: gc.textSecondary)),
                Icon(PhosphorIconsRegular.caretRight, size: 16, color: gc.textSecondary),
              ]),
            ),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Stack(children: [
          Positioned(
            left: 6,
            right: 6,
            top: _above + _tall * (1 - math.min(1, fit.sleepGoal / top)) - 0.75,
            height: 1.5,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: whole ? 1 : 0,
              child: RotatedBox(
                quarterTurns: 3,
                child: DashedRail(color: gc.warn.withValues(alpha: 0.6), dash: 5.5, gap: 7.5, thickness: 1.5),
              ),
            ),
          ),
          Row(children: [
            for (final d in days) Expanded(child: _weekNight(gc, d, top)),
          ]),
        ]),
      ),
    ];
  }

  static const _above = 26.0, _tall = 96.0;

  Widget _weekNight(GymColors gc, DateTime day, int top) {
    final on = day == _day;
    final night = fit.nightOn(day);
    final minutes = nightMinutes(night);
    final time = minutes == null ? '' : sleepTime(minutes);
    return Semantics(
      button: night != null,
      selected: on,
      label: '${healthWhen(day)} $time',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: night == null ? null : () => _choose(day),
        child: ExcludeSemantics(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              height: _above + _tall,
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                if (on)
                  Container(
                    height: 18,
                    margin: const EdgeInsets.only(bottom: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    color: gc.bgRaised,
                    child: FitText(time, style: AppTheme.f(13, weight: FontWeight.w800, color: gc.text)),
                  ),
                _bar(gc, night, minutes, on, top),
              ]),
            ),
            const SizedBox(height: 7),
            Text(t.weekdayInitial(day.weekday),
                style: AppTheme.f(13, weight: FontWeight.w800, color: on ? gc.text : gc.textSecondary)),
          ]),
        ),
      ),
    );
  }

  Widget _bar(GymColors gc, SleepNight? night, int? minutes, bool on, int top) {
    const motion = Duration(milliseconds: 280);
    if (night == null || minutes == null) {
      return Container(
        width: 28,
        height: 4,
        decoration: BoxDecoration(color: gc.mutedFill, borderRadius: BorderRadius.circular(4)),
      );
    }
    final picked = fit.nightStages;
    final parts = [
      (sleepNapColor, picked.isEmpty ? night.napMinutes : 0),
      for (final s in const [SleepStage.awake, SleepStage.rem, SleepStage.light, SleepStage.asleep, SleepStage.deep])
        (
          sleepStageColor(gc, s),
          (picked.isEmpty ? s != SleepStage.awake : picked.contains(s)) ? night.minutesOf(s) : 0,
        ),
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: motion,
        curve: Curves.easeOutCubic,
        width: 28,
        height: _tall * minutes / top,
        color: Color.lerp(gc.bgRaised2, sleepStageColor(gc, SleepStage.light), 0.24),
        child: AnimatedOpacity(
          duration: motion,
          opacity: on ? 1 : 0,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (color, part) in parts)
              if (part > 0) Expanded(flex: part, child: ColoredBox(color: color)),
          ]),
        ),
      ),
    );
  }
}
