import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/sleep_night.dart';
import '../services/health_metrics.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'day_graph.dart';
import 'health_cards.dart' show healthIcon, healthName, healthNumber, healthUnit;
import 'ui_kit.dart';

const kSleepOrder = [SleepStage.deep, SleepStage.light, SleepStage.rem, SleepStage.awake];

String sleepStageName(SleepStage s) => switch (s) {
      SleepStage.awake => t.sleepStageAwake,
      SleepStage.rem => t.sleepStageRem,
      SleepStage.light => t.sleepStageLight,
      SleepStage.deep => t.sleepStageDeep,
      SleepStage.asleep => t.sleepStageAsleep,
    };

Color sleepStageColor(GymColors gc, SleepStage s) => switch (s) {
      SleepStage.deep => gc.info,
      SleepStage.light => gc.info.withValues(alpha: 0.5),
      SleepStage.rem => gc.accent,
      SleepStage.awake => gc.warn,
      SleepStage.asleep => gc.info.withValues(alpha: 0.5),
    };

Color nightLineColor(GymColors gc, HealthMetric m) => switch (m) {
      HealthMetric.heartRate => gc.danger,
      HealthMetric.spo2 => gc.sage,
      _ => gc.text,
    };

String nightLineName(HealthMetric m) => m == HealthMetric.spo2 ? t.healthOxygen : healthName(m);

Duration nightLineReach(HealthMetric m) => Duration(minutes: m == HealthMetric.heartRate ? 15 : 30);

(double, double) nightLineRange(HealthMetric m, List<VitalReading> all) {
  final least = all.map((r) => r.value).fold(double.infinity, math.min);
  final most = all.map((r) => r.value).fold(0.0, math.max);
  return switch (m) {
    HealthMetric.heartRate => (math.min(30, least - 5), math.max(130, most + 10)),
    HealthMetric.spo2 => (math.min(80, least - 2), 100),
    _ => (0, 100),
  };
}

class SleepGraph extends StatefulWidget {
  const SleepGraph({super.key, required this.night});

  final SleepNight night;

  static const lanes = [SleepStage.awake, SleepStage.rem, SleepStage.light, SleepStage.deep];

  @override
  State<SleepGraph> createState() => _SleepGraphState();
}

class _SleepGraphState extends State<SleepGraph> {
  static const _top = 26.0, _lane = 33.0, _axis = 20.0;

  DateTime? _at;

  SleepNight get _night => widget.night;

  @override
  void didUpdateWidget(SleepGraph old) {
    super.didUpdateWidget(old);
    if (old.night.start != _night.start || old.night.end != _night.end) _at = null;
  }

  List<(HealthMetric, List<VitalReading>)> get _lines => [
        for (final m in HealthState.nightLines)
          if (fit.healthShown.contains(m)) (m, fit.readingsDuring(m, _night.start, _night.end)),
      ];

  VitalReading? _near(HealthMetric m, List<VitalReading> all, DateTime? at) =>
      at == null ? null : nearestReading(all, at, within: nightLineReach(m));

  bool _again(double x, double width) {
    final at = _at;
    if (at == null) return false;
    final here = width * at.difference(_night.start).inSeconds / _night.end.difference(_night.start).inSeconds;
    if ((here - x).abs() > 12) return false;
    setState(() => _at = null);
    return true;
  }

  bool _touch(double x, double width) {
    final total = _night.end.difference(_night.start).inSeconds;
    final minutes = (total * x / width / 60).round();
    final near = _night.start.add(Duration(minutes: minutes));
    final at = near.isAfter(_night.end) ? _night.end : near;
    final before = _at;
    if (at == before) return false;
    setState(() => _at = at);
    if (before == null || _night.stageAt(before) != _night.stageAt(at)) return true;
    return _lines.any((l) =>
        !fit.nightLinesOff.contains(l.$1) && _near(l.$1, l.$2, before) != _near(l.$1, l.$2, at));
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final all = _lines;
    final waiting = [
      for (final (m, readings) in all)
        if (readings.isEmpty && fit.dayRead(m, _night.end) == DayRead.loading) m,
    ];
    final chips = [
      for (final (m, readings) in all)
        if (readings.isNotEmpty || waiting.contains(m)) (m, readings),
    ];
    return SoftCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      child: Column(children: [
        SizedBox(
          height: _top + _lane * SleepGraph.lanes.length + _axis,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.only(top: _top, bottom: _axis),
              child: SizedBox(
                width: 42,
                child: Column(children: [
                  for (final s in SleepGraph.lanes)
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FitText(sleepStageName(s),
                            style: AppTheme.f(10.5, weight: FontWeight.w600, color: gc.textTertiary)),
                      ),
                    ),
                ]),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Ltr(
                child: GraphTouch(
                  onTouch: _touch,
                  onAgain: _again,
                  child: CustomPaint(
                    painter: _NightPainter(
                      night: _night,
                      lines: [
                        for (final (m, readings) in chips)
                          if (!fit.nightLinesOff.contains(m) && readings.isNotEmpty) (m, readings),
                      ],
                      at: _at,
                      gc: gc,
                      top: _top,
                      lane: _lane,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ]),
        ),
        if (chips.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(children: [
            for (final (i, (m, readings)) in chips.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _chip(gc, m, readings)),
            ],
          ]),
        ],
      ]),
    );
  }

  String _value(HealthMetric m, List<VitalReading> readings) {
    if (readings.isEmpty) return '…';
    String shown(double v) => [
          healthNumber(m, v),
          if (healthUnit(m) case final unit when unit.isNotEmpty) unit == '%' ? unit : ' $unit',
        ].join();
    if (_at != null) {
      final near = _near(m, readings, _at);
      return near == null ? '–' : shown(near.value);
    }
    return t.sleepAvg(shown((readings.fold(0.0, (s, r) => s + r.value) / readings.length).roundToDouble()));
  }

  Widget _chip(GymColors gc, HealthMetric m, List<VitalReading> readings) {
    final on = !fit.nightLinesOff.contains(m);
    final color = nightLineColor(gc, m);
    return Semantics(
      button: true,
      toggled: on,
      label: nightLineName(m),
      child: Pressable(
        scale: 0.96,
        onTap: () => fit.toggleNightLine(m),
        child: ExcludeSemantics(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: on ? gc.bgRaised2 : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: on ? Colors.transparent : gc.border),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(healthIcon(m), size: 14, color: on ? color : gc.textTertiary),
                  const SizedBox(width: 5),
                  Expanded(
                    child: FitText(nightLineName(m),
                        style: AppTheme.f(11,
                            weight: FontWeight.w600, color: on ? gc.textSecondary : gc.textTertiary, height: 1.25)),
                  ),
                ]),
                const SizedBox(height: 2),
                FitText(_value(m, readings),
                    style: AppTheme.f(13,
                        weight: FontWeight.w800, color: on ? gc.text : gc.textTertiary, height: 1.25)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NightPainter extends CustomPainter {
  _NightPainter({
    required this.night,
    required this.lines,
    required this.at,
    required this.gc,
    required this.top,
    required this.lane,
  });

  final SleepNight night;
  final List<(HealthMetric, List<VitalReading>)> lines;
  final DateTime? at;
  final GymColors gc;
  final double top;
  final double lane;

  static const _gap = Duration(minutes: 75);

  @override
  void paint(Canvas canvas, Size size) {
    const lanes = SleepGraph.lanes;
    final total = night.end.difference(night.start).inMilliseconds;
    if (total <= 0) return;
    final floor = top + lane * lanes.length;
    double x(DateTime d) => size.width * (d.difference(night.start).inMilliseconds / total).clamp(0.0, 1.0);
    double y(int i) => top + lane * (i + 0.5);

    _hours(canvas, size, floor, x, total);
    for (var i = 0; i < lanes.length; i++) {
      canvas.drawLine(
          Offset(0, y(i)),
          Offset(size.width, y(i)),
          Paint()
            ..color = gc.border.withValues(alpha: 0.6)
            ..strokeWidth = 1);
    }
    int? before;
    for (final p in night.parts) {
      final i = lanes.indexOf(p.stage == SleepStage.asleep ? SleepStage.light : p.stage);
      final from = x(p.start), to = x(p.end);
      if (before != null && before != i) {
        canvas.drawLine(
            Offset(from, y(before)),
            Offset(from, y(i)),
            Paint()
              ..color = gc.textTertiary.withValues(alpha: 0.35)
              ..strokeWidth = 1);
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(from, y(i) - 8, math.max(2, to - from), 16), const Radius.circular(4)),
        Paint()..color = sleepStageColor(gc, lanes[i]),
      );
      before = i;
    }

    final dots = <(Offset, Color)>[];
    for (final (m, readings) in lines) {
      final (lo, hi) = nightLineRange(m, readings);
      final color = nightLineColor(gc, m);
      Offset spot(VitalReading r) =>
          Offset(x(r.at), floor - 3 - (r.value - lo) / (hi - lo) * (floor - top - 6));
      for (final run in readingRuns(readings, _gap)) {
        final pts = [for (final r in run) spot(r)];
        if (pts.length == 1) {
          canvas
            ..drawCircle(pts.single, 4, Paint()..color = gc.bgRaised)
            ..drawCircle(pts.single, 2.6, Paint()..color = color);
          continue;
        }
        final path = Path()..addPolygon(pts, false);
        for (final (wide, tint) in [(5.0, gc.bgRaised.withValues(alpha: 0.85)), (2.0, color)]) {
          canvas.drawPath(
            path,
            Paint()
              ..color = tint
              ..style = PaintingStyle.stroke
              ..strokeWidth = wide
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );
        }
      }
      final near = at == null ? null : nearestReading(readings, at!, within: nightLineReach(m));
      if (near != null) dots.add((spot(near), color));
    }

    if (at case final time?) {
      final here = x(time);
      final stage = night.stageAt(time);
      final tone = stage == null ? gc.textSecondary : sleepStageColor(gc, stage).withValues(alpha: 1);
      canvas.drawLine(
        Offset(here, 18),
        Offset(here, floor),
        Paint()
          ..color = gc.text.withValues(alpha: 0.5)
          ..strokeWidth = 1.5,
      );
      for (final (spot, color) in dots) {
        paintGraphDot(canvas, spot, color, gc.bgRaised, size: 4.5);
      }
      paintGraphBubble(canvas, size, gc,
          x: here,
          y: 0,
          value: stage == null ? '' : sleepStageName(stage),
          time: t.clockTime(time),
          color: tone);
    }
  }

  void _hours(Canvas canvas, Size size, double floor, double Function(DateTime) x, int total) {
    final perHour = size.width / (total / 3600000);
    final step = const [1, 2, 3, 4, 6].firstWhere((s) => s * perHour >= 52, orElse: () => 6);
    final first = DateTime(night.start.year, night.start.month, night.start.day, night.start.hour + 1);
    for (var at = first; !at.isAfter(night.end); at = DateTime(at.year, at.month, at.day, at.hour + 1)) {
      if (at.hour % step != 0) continue;
      final here = x(at);
      final tag = graphText(t.hourTime(at), AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary));
      if (here - tag.width / 2 < 0 || here + tag.width / 2 > size.width) continue;
      canvas.drawLine(
        Offset(here, top),
        Offset(here, floor),
        Paint()
          ..color = gc.border.withValues(alpha: 0.45)
          ..strokeWidth = 1,
      );
      tag.paint(canvas, Offset(here - tag.width / 2, size.height - tag.height - 1));
    }
  }

  @override
  bool shouldRepaint(_NightPainter old) => true;
}
