import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../services/health_metrics.dart';
import '../services/health_steps.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'band_sheet.dart';
import 'dialogs.dart';
import 'glass.dart';
import 'health_cards.dart';
import 'nutrition_art.dart' show ValueLineChart;
import 'rolling_text.dart';
import 'ruler_picker.dart';
import 'ui_kit.dart';

String get bandAppName => fit.bandApp.isEmpty ? t.bandTitle : fit.bandApp;

String vitalWhen(HealthMetric m, Vital v) => switch (v.kind) {
      VitalKind.reading => capitalize(bandWhen(v.at)),
      VitalKind.typed => '${t.vitalTyped} · ${healthWhen(v.at)}',
      VitalKind.daily => m.pointwise ? '${t.vitalAverage} · ${healthWhen(v.at)}' : healthWhen(v.at),
    };

String vitalEmpty(HealthMetric m) {
  if (fit.healthFailed.contains(m)) return t.healthReadFailed;
  return switch (fit.sharingOf(m)) {
    BandShare.never => t.vitalCant(bandAppName),
    BandShare.off => t.vitalOff,
    _ => t.healthNoData,
  };
}

String vitalAverageName(HealthMetric m) => m.pointwise ? t.vitalDailyAverage(healthName(m)) : healthName(m);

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
  return out;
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

  Widget _info(GymColors gc, IconData icon, Color tone, String text) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: tone),
          const SizedBox(width: 11),
          Expanded(
            child: Text(text, style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tone = healthTone(gc, metric.group);
    final now = fit.vital(metric);
    final unit = healthUnit(metric);
    final app = now?.kind == VitalKind.reading ? (fit.bandSources[metric.name]?.app ?? '') : '';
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
              : [vitalWhen(metric, now), if (app.isNotEmpty) t.bandFrom(app)].join(' · ')),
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
          Expanded(child: SectionLabel(metric.daily && !metric.pointwise ? t.healthLast7 : t.vitalWeekAverage)),
          Pressable(
            scale: 0.95,
            onTap: () => openHealthTrend(context, metric),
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
        _info(gc, PhosphorIconsFill.info, tone, range),
        const SizedBox(height: 10),
      ],
      _info(gc, PhosphorIconsFill.firstAidKit, gc.textTertiary, t.vitalNotMedical),
      const SizedBox(height: 18),
      if (fit.canType(metric)) ...[
        Row(children: [
          if (now?.kind == VitalKind.typed) ...[
            RoundAction(
              label: t.delete,
              size: 52,
              onTap: () => fit.untypeVital(metric, now!.at),
              child: Icon(PhosphorIconsRegular.trash, size: 19, color: gc.textSecondary),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(child: PrimaryButton(label: t.healthAddReading, onTap: () => showTypeVital(context, metric))),
        ]),
      ] else if (now == null && fit.sharingOf(metric) == BandShare.off)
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
      final tag = _text(t.clockTime(at), AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary));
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

class MissingVitals extends StatelessWidget {
  const MissingVitals({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final missing = fit.healthMissing;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 0, 10),
        child: Text(t.vitalMissing(bandAppName).toUpperCase(),
            style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
        child: Column(children: [
          for (final (i, m) in missing.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: gc.border.withValues(alpha: 0.6)),
            Semantics(
              button: true,
              label: '${healthName(m)}, ${vitalEmpty(m)}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => showTypeVital(context, m),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(children: [
                    Icon(healthIcon(m), size: 18, color: healthTone(gc, m.group)),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(healthName(m), style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
                        const SizedBox(height: 1),
                        FitText(vitalEmpty(m),
                            style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textTertiary)),
                      ]),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(color: gc.bgRaised2, shape: BoxShape.circle),
                      child: Icon(PhosphorIconsBold.plus, size: 14, color: gc.text),
                    ),
                  ]),
                ),
              ),
            ),
          ],
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
        child: Text(t.vitalMissingHint(bandAppName),
            style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textTertiary, height: 1.4)),
      ),
    ]);
  }
}

void showTypeVital(BuildContext context, HealthMetric metric) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TypeVital(metric),
    );

class _TypeVital extends StatefulWidget {
  const _TypeVital(this.metric);

  final HealthMetric metric;

  @override
  State<_TypeVital> createState() => _TypeVitalState();
}

class _TypeVitalState extends State<_TypeVital> {
  HealthMetric get _m => widget.metric;

  (double, double, double) get _range => switch (_m) {
        HealthMetric.hrv => (5, 200, 45),
        HealthMetric.respiration => (6, 40, 15),
        _ => (30, 130, 60),
      };

  late double _value = (fit.vital(_m)?.values.first ?? _range.$3).roundToDouble().clamp(_range.$1, _range.$2);

  String get _where => switch (_m) {
        HealthMetric.hrv => t.vitalTypeHrv,
        HealthMetric.respiration => t.vitalTypeBreaths(bandAppName),
        _ => t.vitalTypeResting(bandAppName),
      };

  Future<void> _type() async {
    final typed = await askNumber(context, title: healthName(_m), initial: '${_value.round()}', decimal: false);
    if (typed == null || !mounted) return;
    setState(() => _value = typed.roundToDouble().clamp(_range.$1, _range.$2));
  }

  void _save() {
    HapticFeedback.mediumImpact();
    fit.typeVital(_m, _value);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tone = healthTone(gc, _m.group);
    return AppSheet(children: [
      SheetTitle(healthName(_m), subtitle: _where),
      const SizedBox(height: 16),
      Semantics(
        button: true,
        label: '${_value.round()} ${healthUnit(_m)}',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _type,
          child: Ltr(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Icon(healthIcon(_m), size: 22, color: tone),
                const SizedBox(width: 10),
                RollingText('${_value.round()}',
                    style: AppTheme.f(54, weight: FontWeight.w800, color: gc.text, height: 1.1)),
                const SizedBox(width: 6),
                Text(healthUnit(_m), style: AppTheme.f(18, weight: FontWeight.w700, color: gc.textSecondary)),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      RulerPicker(
        key: ValueKey(_m),
        value: _value,
        min: _range.$1,
        max: _range.$2,
        step: 1,
        majorEvery: 5,
        label: (v) => '${v.round()}',
        onChanged: (v) => setState(() => _value = v),
      ),
      const SizedBox(height: 18),
      PrimaryButton(label: t.save, onTap: _save, height: 52),
    ]);
  }
}
