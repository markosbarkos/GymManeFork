import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/sleep_night.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'health_cards.dart' show healthWhen, openSleepTrend;
import 'ui_kit.dart';

const kSleepOrder = [SleepStage.deep, SleepStage.light, SleepStage.rem, SleepStage.awake];

String sleepStageName(SleepStage s) => switch (s) {
      SleepStage.awake => t.sleepStageAwake,
      SleepStage.rem => t.sleepStageRem,
      SleepStage.light => t.sleepStageLight,
      SleepStage.deep => t.sleepStageDeep,
      SleepStage.asleep => t.sleepStageAsleep,
    };

String _stageHint(SleepStage s) => switch (s) {
      SleepStage.awake => t.sleepHintAwake,
      SleepStage.rem => t.sleepHintRem,
      SleepStage.light => t.sleepHintLight,
      SleepStage.deep => t.sleepHintDeep,
      SleepStage.asleep => '',
    };

Color sleepStageColor(GymColors gc, SleepStage s) => switch (s) {
      SleepStage.deep => gc.info,
      SleepStage.light => gc.info.withValues(alpha: 0.5),
      SleepStage.rem => gc.accent,
      SleepStage.awake => gc.warn,
      SleepStage.asleep => gc.info.withValues(alpha: 0.5),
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
      builder: (_) => const _SleepSheet(),
    );

class _SleepSheet extends StatefulWidget {
  const _SleepSheet();

  @override
  State<_SleepSheet> createState() => _SleepSheetState();
}

class _SleepSheetState extends State<_SleepSheet> {
  late DateTime _day = fit.lastNight?.day ?? todayDate();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final night = fit.nightOn(_day);
    return AppSheet(children: [
      SheetTitle(t.healthSleep, subtitle: healthWhen(_day)),
      const SizedBox(height: 14),
      if (night != null) ..._night(gc, night),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(child: SectionLabel(t.healthLast7)),
        Pressable(
          scale: 0.95,
          onTap: () => openSleepTrend(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(100)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(PhosphorIconsBold.arrowsOutSimple, size: 12, color: gc.text),
              const SizedBox(width: 5),
              Text(t.trendFullView, style: AppTheme.f(11.5, weight: FontWeight.w700, color: gc.text)),
            ]),
          ),
        ),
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
    final spread = fit.bedtimeSpread(_day);
    return [
      Ltr(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(sleepTime(night.totalMinutes),
                style: AppTheme.f(44, weight: FontWeight.w800, color: gc.text, height: 1.05, letterSpacing: -1)),
            const SizedBox(width: 6),
            Text(t.unitHours, style: AppTheme.f(15, weight: FontWeight.w600, color: gc.textSecondary)),
          ],
        ),
      ),
      const SizedBox(height: 4),
      Text('${_clock(night.start)} – ${_clock(night.end)}',
          textAlign: TextAlign.center, style: AppTheme.f(13, weight: FontWeight.w600, color: gc.textSecondary)),
      if (usual != null) ...[
        const SizedBox(height: 4),
        Text(
          usual.abs() < 10 ? t.sleepSame : (usual > 0 ? t.sleepMore(_length(usual)) : t.sleepLess(_length(-usual))),
          textAlign: TextAlign.center,
          style: AppTheme.f(12.5, weight: FontWeight.w600, color: usual > -30 ? gc.sage : gc.warn),
        ),
      ],
      const SizedBox(height: 18),
      if (night.staged) ...[
        Semantics(
          label: [
            for (final s in kSleepOrder) '${sleepStageName(s)} ${_length(night.minutesOf(s))}',
          ].join(', '),
          child: ExcludeSemantics(child: _Hypnogram(night: night)),
        ),
        const SizedBox(height: 16),
        for (final s in kSleepOrder) _stageRow(gc, night, s),
      ] else
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
          child: Text(t.sleepNoStages,
              textAlign: TextAlign.center,
              style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
        ),
      const SizedBox(height: 10),
      Row(children: [
        _fact(gc, t.sleepInBed, sleepTime(night.inBed)),
        const SizedBox(width: 8),
        _fact(gc, t.sleepEfficiency, '${night.efficiency}%'),
        const SizedBox(width: 8),
        _fact(gc, night.napMinutes > 0 ? t.sleepNap : t.sleepWoke,
            night.napMinutes > 0 ? sleepTime(night.napMinutes) : (night.staged ? '${night.awakenings}' : '—')),
      ]),
      if (spread != null) ...[
        const SizedBox(height: 12),
        Row(children: [
          Icon(PhosphorIconsRegular.moonStars, size: 15, color: gc.textTertiary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(t.sleepBedtimeSpread(_length(spread.minutes), spread.nights),
                style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.35)),
          ),
        ]),
      ],
    ];
  }

  String _clock(DateTime d) =>
      MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(d), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));

  Widget _stageRow(GymColors gc, SleepNight night, SleepStage s) {
    final minutes = night.minutesOf(s);
    final share = s == SleepStage.awake
        ? (night.inBed <= 0 ? 0 : (minutes / night.inBed * 100).round())
        : night.shareOf(s);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: sleepStageColor(gc, s), shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(sleepStageName(s), style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
            const SizedBox(height: 1),
            Text(_stageHint(s), style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary, height: 1.3)),
          ]),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(_length(minutes), style: AppTheme.f(14.5, weight: FontWeight.w800, color: gc.text)),
          const SizedBox(height: 1),
          Text('$share%', style: AppTheme.f(11.5, weight: FontWeight.w700, color: gc.textSecondary)),
        ]),
      ]),
    );
  }

  Widget _fact(GymColors gc, String label, String value) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FitText(label.toUpperCase(),
                style: AppTheme.f(9, weight: FontWeight.w600, color: gc.textTertiary, letterSpacing: 0.8)),
            const SizedBox(height: 6),
            Text(value, style: AppTheme.f(17, weight: FontWeight.w800, color: gc.text)),
          ]),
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
              onTap: nights[i] == null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      setState(() => _day = days[i]);
                    },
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
                        color: gc.bgRaised,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(nights[i] == null ? '' : sleepTime(nights[i]!.totalMinutes),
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

class _Hypnogram extends StatelessWidget {
  const _Hypnogram({required this.night});

  final SleepNight night;

  static const _lanes = [SleepStage.awake, SleepStage.rem, SleepStage.light, SleepStage.deep];

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return SoftCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: SizedBox(
        height: 116,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 46,
            child: Column(children: [
              for (final s in _lanes)
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FitText(sleepStageName(s),
                        style: AppTheme.f(10.5, weight: FontWeight.w600, color: gc.textTertiary)),
                  ),
                ),
            ]),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Ltr(
              child: CustomPaint(
                painter: _HypnogramPainter(
                  night,
                  [for (final s in _lanes) sleepStageColor(gc, s)],
                  gc.border.withValues(alpha: 0.6),
                  gc.textTertiary.withValues(alpha: 0.35),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _HypnogramPainter extends CustomPainter {
  _HypnogramPainter(this.night, this.colors, this.grid, this.link);

  final SleepNight night;
  final List<Color> colors;
  final Color grid;
  final Color link;

  @override
  void paint(Canvas canvas, Size size) {
    final lanes = _Hypnogram._lanes.length;
    final lane = size.height / lanes;
    final total = night.end.difference(night.start).inMilliseconds;
    if (total <= 0) return;
    double x(DateTime d) => size.width * d.difference(night.start).inMilliseconds / total;
    double y(int i) => lane * (i + 0.5);
    for (var i = 0; i < lanes; i++) {
      canvas.drawLine(Offset(0, y(i)), Offset(size.width, y(i)), Paint()..color = grid..strokeWidth = 1);
    }
    int? before;
    for (final p in night.parts) {
      final i = _Hypnogram._lanes.indexOf(p.stage == SleepStage.asleep ? SleepStage.light : p.stage);
      final from = x(p.start);
      final to = x(p.end);
      if (before != null && before != i) {
        canvas.drawLine(Offset(from, y(before)), Offset(from, y(i)), Paint()..color = link..strokeWidth = 1);
      }
      final width = to - from < 2 ? 2.0 : to - from;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(from, y(i) - 7, width, 14), const Radius.circular(4)),
        Paint()..color = colors[i],
      );
      before = i;
    }
  }

  @override
  bool shouldRepaint(_HypnogramPainter old) => old.night != night || old.grid != grid;
}
