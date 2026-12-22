import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../services/health_metrics.dart';
import '../services/health_steps.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'band_sheet.dart';
import 'glass.dart';
import 'health_cards.dart';
import 'nutrition_art.dart' show ValueLineChart;
import 'ui_kit.dart';

String vitalWhen(HealthMetric m, Vital v) => switch (v.kind) {
      VitalKind.reading => capitalize(bandWhen(v.at)),
      VitalKind.daily => _byDay(m) ? '${t.vitalAverage} · ${healthWhen(v.at)}' : healthWhen(v.at),
    };

String vitalEmpty(HealthMetric m) {
  if (fit.healthFailed.contains(m)) return t.healthReadFailed;
  return fit.bandSharing[m.name] == BandShare.off && !fit.xiaomiOn ? t.vitalOff : t.healthNoData;
}

bool _byDay(HealthMetric m) =>
    m.averaged && !(fit.xiaomiOn && (m == HealthMetric.hrv || m == HealthMetric.respiration));

String vitalAverageName(HealthMetric m) => _byDay(m) ? t.vitalDailyAverage(healthName(m)) : healthName(m);

String? vitalRange(HealthMetric m) => switch (m) {
      HealthMetric.spo2 => t.vitalRangeSpo2,
      HealthMetric.heartRate || HealthMetric.restingHr => t.vitalRangeHeart,
      HealthMetric.respiration => t.vitalRangeBreaths,
      HealthMetric.hrv => t.vitalRangeHrv,
      _ => null,
    };

List<double> thinReadings(List<VitalReading> all, int most) {
  if (all.length <= most) return [for (final r in all) r.value];
  final out = <double>[];
  for (var i = 0; i < most; i++) {
    final from = i * all.length ~/ most;
    final to = math.max(from + 1, (i + 1) * all.length ~/ most);
    out.add(all.sublist(from, to).fold(0.0, (s, r) => s + r.value) / (to - from));
  }
  return out..last = all.last.value;
}

enum StressLevel { relaxed, mild, moderate, severe }

StressLevel stressLevel(double v) => v <= 25
    ? StressLevel.relaxed
    : v <= 50
        ? StressLevel.mild
        : v <= 80
            ? StressLevel.moderate
            : StressLevel.severe;

String stressName(StressLevel l) => switch (l) {
      StressLevel.relaxed => t.stressRelaxed,
      StressLevel.mild => t.stressMild,
      StressLevel.moderate => t.stressModerate,
      StressLevel.severe => t.stressSevere,
    };

Color stressColor(GymColors gc, StressLevel l) => switch (l) {
      StressLevel.relaxed => gc.sage,
      StressLevel.mild => gc.info,
      StressLevel.moderate => gc.warn,
      StressLevel.severe => gc.danger,
    };

class StressScale extends StatelessWidget {
  const StressScale(this.value, {super.key});

  final double value;

  static const _parts = [
    (StressLevel.relaxed, 25),
    (StressLevel.mild, 25),
    (StressLevel.moderate, 30),
    (StressLevel.severe, 20),
  ];

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final now = stressLevel(value);
    return Semantics(
      label: '${value.round()}, ${stressName(now)}',
      child: ExcludeSemantics(
        child: Ltr(
          child: Column(children: [
            SizedBox(
              height: 18,
              child: LayoutBuilder(
                builder: (context, box) => Stack(alignment: Alignment.center, children: [
                  Row(children: [
                    for (final (i, (level, wide)) in _parts.indexed) ...[
                      if (i > 0) const SizedBox(width: 3),
                      Expanded(
                        flex: wide,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: 10,
                          decoration: BoxDecoration(
                            color: stressColor(gc, level).withValues(alpha: level == now ? 0.95 : 0.3),
                            borderRadius: BorderRadius.horizontal(
                              left: Radius.circular(i == 0 ? 10 : 3),
                              right: Radius.circular(i == _parts.length - 1 ? 10 : 3),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ]),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    left: ((box.maxWidth - 18) * value / 100).clamp(0.0, box.maxWidth - 18),
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: gc.bgRaised,
                        shape: BoxShape.circle,
                        border: Border.all(color: stressColor(gc, now), width: 4),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 7),
            Row(children: [
              for (final (level, wide) in _parts)
                Expanded(
                  flex: wide,
                  child: Center(
                    child: FitText(stressName(level),
                        style: AppTheme.f(11,
                            weight: level == now ? FontWeight.w800 : FontWeight.w600,
                            color: level == now ? gc.text : gc.textTertiary)),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
  }
}

void showVitalSheet(BuildContext context, HealthMetric metric) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ListenableBuilder(listenable: fit, builder: (context, _) => _VitalSheet(metric)),
    );

class _VitalSheet extends StatelessWidget {
  const _VitalSheet(this.metric);

  final HealthMetric metric;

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

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tone = healthTone(gc, metric.group);
    final now = fit.vital(metric);
    final unit = now == null ? '' : vitalUnit(metric, now.values);
    final day = now == null ? todayDate() : dayOf(now.at);
    final readings = fit.readingsOn(metric, day);
    final whole = fit.healthOnDay(metric, day);
    final week = fit.healthLastDays(7);
    final weekly = [
      for (final d in week)
        if (fit.healthOnDay(metric, d)?.first case final v?) healthShown(metric, v) else null,
    ];
    final days = weekly.whereType<double>().length;
    final range = vitalRange(metric);
    return AppSheet(children: [
      SheetTitle(healthName(metric),
          subtitle: now == null
              ? vitalEmpty(metric)
              : [vitalWhen(metric, now), ?dataSourceName(metric.name)].join(' · ')),
      const SizedBox(height: 14),
      Ltr(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(now == null ? '—' : healthValue(metric, now.values),
                style: AppTheme.f(48, weight: FontWeight.w800, color: gc.text, height: 1.05, letterSpacing: -1)),
            if (now != null && unit.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(unit, style: AppTheme.f(16, weight: FontWeight.w600, color: gc.textSecondary)),
            ],
          ],
        ),
      ),
      if (metric == HealthMetric.stress && now != null) ...[
        const SizedBox(height: 16),
        StressScale(now.values.first),
      ],
      if (readings.length > 1) ...[
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: SectionLabel(healthWhen(day))),
          Text(t.bpReadings(readings.length),
              style: AppTheme.f(11.5, weight: FontWeight.w700, color: gc.textSecondary)),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(20)),
          child: DayReadingsChart(
            day: day,
            readings: readings,
            color: tone,
            format: (v) => healthNumber(metric, v),
            normal: metric == HealthMetric.spo2 ? (95, 100) : null,
          ),
        ),
        if (whole != null && whole.length > 2) ...[
          const SizedBox(height: 10),
          Row(children: [
            _fact(gc, t.healthLow, healthNumber(metric, whole[1])),
            const SizedBox(width: 8),
            _fact(gc, t.vitalAverage, healthNumber(metric, whole[0])),
            const SizedBox(width: 8),
            _fact(gc, t.healthHigh, healthNumber(metric, whole[2])),
          ]),
        ],
      ],
      if (days > 1) ...[
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: SectionLabel(_byDay(metric) ? t.vitalWeekAverage : t.healthLast7)),
          FullViewChip(onTap: () => openHealthTrend(context, metric)),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(20)),
          child: ValueLineChart(
            values: weekly,
            labels: [for (final d in week) t.weekdayInitial(d.weekday)],
            format: (v) => fmt((v * 10).round() / 10),
            color: tone,
            highlight: 6,
            fromZero: false,
            height: 140,
          ),
        ),
      ],
      const SizedBox(height: 18),
      if (range != null) ...[
        Row(children: [
          Icon(PhosphorIconsFill.info, size: 17, color: tone),
          const SizedBox(width: 11),
          Expanded(
            child: Text(range, style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
          ),
        ]),
        const SizedBox(height: 18),
      ],
      if (now == null && !fit.xiaomiOn && fit.bandSharing[metric.name] == BandShare.off)
        PrimaryButton(label: t.healthOpenSettings, onTap: HealthSteps.openSharing)
      else
        PrimaryButton(label: t.done, onTap: () => Navigator.of(context).pop()),
    ]);
  }
}

class DayReadingsChart extends StatelessWidget {
  const DayReadingsChart({
    super.key,
    required this.day,
    required this.readings,
    required this.color,
    required this.format,
    this.normal,
    this.height = 160,
  });

  final DateTime day;
  final List<VitalReading> readings;
  final Color color;
  final String Function(double) format;
  final (double, double)? normal;
  final double height;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: TweenAnimationBuilder<double>(
        key: ValueKey((day, readings.length)),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, p, _) => CustomPaint(
          painter: _DayPainter(
            day: dayOf(day),
            readings: readings,
            color: color,
            format: format,
            normal: normal,
            progress: p,
            gc: gc,
          ),
        ),
      ),
    );
  }
}

class _DayPainter extends CustomPainter {
  _DayPainter({
    required this.day,
    required this.readings,
    required this.color,
    required this.format,
    required this.normal,
    required this.progress,
    required this.gc,
  });

  final DateTime day;
  final List<VitalReading> readings;
  final Color color;
  final String Function(double) format;
  final (double, double)? normal;
  final double progress;
  final GymColors gc;

  static const _top = 28.0, _bottom = 24.0, _side = 8.0;
  static const _gap = Duration(hours: 2);

  TextPainter _text(String s, TextStyle style) =>
      TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();

  @override
  void paint(Canvas canvas, Size size) {
    if (readings.isEmpty) return;
    final floor = size.height - _bottom;
    final wide = size.width - _side * 2;
    var lo = readings.map((r) => r.value).reduce(math.min);
    var hi = readings.map((r) => r.value).reduce(math.max);
    final band = normal;
    if (band != null) {
      lo = math.min(lo, band.$1);
      hi = math.max(hi, band.$2);
    }
    final pad = math.max((hi - lo) * 0.18, 0.6);
    lo -= pad;
    if (band == null) hi += pad * 0.5;
    double xOf(DateTime at) => _side + wide * (at.difference(day).inSeconds / 86400).clamp(0.0, 1.0);
    double yOf(double v) => floor - (v - lo) / (hi - lo) * (floor - _top);

    if (band != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(0, yOf(band.$2), size.width, yOf(band.$1)), const Radius.circular(8)),
        Paint()..color = gc.sage.withValues(alpha: 0.12),
      );
    }
    canvas.drawLine(
      Offset(0, floor + 0.5),
      Offset(size.width, floor + 0.5),
      Paint()
        ..color = gc.border.withValues(alpha: 0.6)
        ..strokeWidth = 1,
    );
    for (final h in const [0, 6, 12, 18]) {
      final at = DateTime(day.year, day.month, day.day, h);
      final x = xOf(at);
      if (h > 0) {
        canvas.drawLine(
          Offset(x, _top),
          Offset(x, floor),
          Paint()
            ..color = gc.border.withValues(alpha: 0.45)
            ..strokeWidth = 1,
        );
      }
      final tag = _text(t.hourTime(at), AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary));
      tag.paint(canvas, Offset(h == 0 ? 0 : x - tag.width / 2, size.height - tag.height - 1));
    }

    final runs = <List<VitalReading>>[];
    for (final r in readings) {
      if (runs.isEmpty || r.at.difference(runs.last.last.at) > _gap) {
        runs.add([r]);
      } else {
        runs.last.add(r);
      }
    }
    final edge = _side + wide * progress;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, progress >= 1 ? size.width : edge, size.height));
    for (final run in runs) {
      final pts = [for (final r in run) Offset(xOf(r.at), yOf(r.value))];
      if (pts.length == 1) {
        canvas.drawCircle(pts.single, 2.6, Paint()..color = color);
        continue;
      }
      final line = Path()..addPolygon(pts, false);
      canvas.drawPath(
        Path.from(line)
          ..lineTo(pts.last.dx, floor)
          ..lineTo(pts.first.dx, floor)
          ..close(),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.26), color.withValues(alpha: 0)],
          ).createShader(Rect.fromLTRB(0, _top, size.width, floor)),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.restore();

    final last = readings.last;
    final o = Offset(xOf(last.at), yOf(last.value));
    canvas.drawCircle(o, 10, Paint()..color = color.withValues(alpha: 0.22));
    canvas.drawCircle(o, 5.5, Paint()..color = gc.bgRaised);
    canvas.drawCircle(
      o,
      5.5,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final tag = _text(format(last.value), AppTheme.f(11.5, weight: FontWeight.w800, color: gc.text));
    final half = tag.width / 2 + 7;
    final at = Offset(o.dx.clamp(half, size.width - half), math.max(o.dy - 22, tag.height / 2 + 3));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(center: at, width: tag.width + 13, height: tag.height + 6), const Radius.circular(20)),
      Paint()..color = Color.lerp(gc.bgRaised2, color, 0.32)!,
    );
    tag.paint(canvas, at - Offset(tag.width / 2, tag.height / 2));
  }

  @override
  bool shouldRepaint(_DayPainter o) =>
      o.progress != progress || o.readings != readings || o.color != color || o.gc != gc || o.day != day;
}
