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
      VitalKind.daily => m.averaged ? '${t.vitalAverage} · ${healthWhen(v.at)}' : healthWhen(v.at),
    };

String vitalEmpty(HealthMetric m) {
  if (fit.healthFailed.contains(m)) return t.healthReadFailed;
  return switch (fit.sharingOf(m)) {
    BandShare.never => t.vitalCant(bandAppName),
    BandShare.off => t.vitalOff,
    _ => t.healthNoData,
  };
}

bool _byDay(HealthMetric m) => m.averaged && !fit.canType(m);

String vitalAverageName(HealthMetric m) => _byDay(m) ? t.vitalDailyAverage(healthName(m)) : healthName(m);

String? vitalRange(HealthMetric m) => switch (m) {
      HealthMetric.spo2 => t.vitalRangeSpo2,
      HealthMetric.heartRate || HealthMetric.restingHr => t.vitalRangeHeart,
      HealthMetric.respiration => t.vitalRangeBreaths,
      HealthMetric.hrv => t.vitalRangeHrv,
      HealthMetric.stress => t.vitalRangeStress,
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
    final unit = now == null ? '' : vitalUnit(metric, now.values);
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
      builder: (_) => _TypeVitals(metric),
    );

class _TypeVitals extends StatefulWidget {
  const _TypeVitals(this.first);

  final HealthMetric first;

  @override
  State<_TypeVitals> createState() => _TypeVitalsState();
}

class _TypeVitalsState extends State<_TypeVitals> {
  late HealthMetric _m = widget.first;
  late final _metrics = [for (final m in HealthMetric.typable) if (m == widget.first || fit.canType(m)) m];
  late final Map<HealthMetric, double> _values = {
    for (final m in _metrics)
      if (fit.healthTyped[m]?[HealthMetrics.dayKey(DateTime.now())] case final r?) m: r.value,
  };

  (double, double, double) _range(HealthMetric m) => switch (m) {
        HealthMetric.hrv => (5, 200, 45),
        HealthMetric.respiration => (5, 40, 15),
        HealthMetric.stress => (0, 100, 30),
        _ => (30, 130, 60),
      };

  double _start(HealthMetric m) {
    final (lo, hi, usual) = _range(m);
    return (_values[m] ?? fit.vital(m)?.values.first ?? usual).roundToDouble().clamp(lo, hi);
  }

  String get _where => switch (_m) {
        HealthMetric.hrv => t.vitalTypeHrv,
        HealthMetric.respiration => t.vitalTypeBreaths(bandAppName),
        HealthMetric.stress => t.vitalTypeStress(bandAppName),
        _ => t.vitalTypeResting(bandAppName),
      };

  String _short(HealthMetric m) => switch (m) {
        HealthMetric.hrv => t.vitalShortHrv,
        HealthMetric.respiration => t.vitalShortBreaths,
        HealthMetric.stress => t.healthStress,
        _ => t.vitalShortResting,
      };

  void _change(double v) => setState(() => _values[_m] = math.max(1, v));

  Future<void> _type() async {
    final m = _m;
    final typed = await askNumber(context,
        title: healthName(m), initial: _values[m] == null ? '' : '${_values[m]!.round()}', decimal: false);
    if (typed == null || typed <= 0 || !mounted) return;
    _change(typed.roundToDouble().clamp(_range(m).$1, _range(m).$2));
  }

  void _save() {
    HapticFeedback.mediumImpact();
    fit.typeVitals(_values);
    Navigator.of(context).pop();
  }

  Widget _tile(GymColors gc, HealthMetric m) {
    final on = m == _m;
    final value = _values[m];
    return Semantics(
      button: true,
      selected: on,
      label: healthName(m),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _m = m);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 5),
          decoration: BoxDecoration(
            color: on ? gc.bgRaised2 : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? gc.accent.withValues(alpha: 0.5) : gc.border.withValues(alpha: 0.6)),
          ),
          child: Column(children: [
            Icon(healthIcon(m), size: 16, color: healthTone(gc, m.group)),
            const SizedBox(height: 6),
            FitText(_short(m), style: AppTheme.f(11, weight: FontWeight.w700, color: on ? gc.text : gc.textTertiary)),
            const SizedBox(height: 2),
            SizedBox(
              height: 24,
              child: Center(
                child: value != null
                    ? FitText('${value.round()}',
                        style: AppTheme.f(18, weight: FontWeight.w800, color: on ? gc.text : gc.textSecondary))
                    : FitText(t.recoveryAdd, style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.accent)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final (lo, hi, _) = _range(_m);
    final value = _values[_m];
    final unit = vitalUnit(_m, [_start(_m)]);
    return AppSheet(children: [
      SheetTitle(healthName(_m), subtitle: _where),
      const SizedBox(height: 16),
      if (_metrics.length > 1) ...[
        Row(children: [
          for (final (i, m) in _metrics.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(child: _tile(gc, m)),
          ],
        ]),
        const SizedBox(height: 16),
      ],
      Semantics(
        button: true,
        label: value == null ? healthName(_m) : '${value.round()} $unit',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _type,
          child: Ltr(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  RollingText(value == null ? '—' : '${value.round()}',
                      style: AppTheme.f(54,
                          weight: FontWeight.w800, color: value == null ? gc.textTertiary : gc.text, height: 1.1)),
                  if (value != null) ...[
                    const SizedBox(width: 6),
                    Text(unit, style: AppTheme.f(18, weight: FontWeight.w700, color: gc.textSecondary)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      RulerPicker(
        key: ValueKey(_m),
        value: _start(_m),
        min: lo,
        max: hi,
        step: 1,
        majorEvery: 5,
        label: (v) => '${v.round()}',
        onChanged: _change,
      ),
      const SizedBox(height: 18),
      PrimaryButton(
        label: t.save,
        onTap: _values.isEmpty ? null : _save,
        bg: _values.isEmpty ? gc.bgRaised2 : gc.ember,
        fg: _values.isEmpty ? gc.textTertiary : gc.onEmber,
        height: 52,
      ),
    ]);
  }
}
