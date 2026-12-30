import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../services/health_metrics.dart';
import '../services/vital_scale.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'charts.dart' show smoothPath;
import 'ui_kit.dart' show drawnOnce;
import 'vital_zones.dart';

class GraphTouch extends StatefulWidget {
  const GraphTouch({super.key, required this.onTouch, required this.child, this.onAgain});

  final bool Function(double x, double width) onTouch;
  final bool Function(double x, double width)? onAgain;
  final Widget child;

  @override
  State<GraphTouch> createState() => _GraphTouchState();
}

class _GraphTouchState extends State<GraphTouch> {
  final _sinceTick = Stopwatch();

  void _tap(double x) {
    if (widget.onAgain?.call(x, context.size?.width ?? 0) ?? false) {
      HapticFeedback.selectionClick();
    } else {
      _touch(x);
    }
  }

  void _touch(double x) {
    final width = context.size?.width ?? 0;
    if (width <= 0 || !widget.onTouch(x.clamp(0.0, width), width)) return;
    if (_sinceTick.isRunning && _sinceTick.elapsedMilliseconds < 45) return;
    _sinceTick
      ..reset()
      ..start();
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapUp: (d) => _tap(d.localPosition.dx),
        onHorizontalDragStart: (d) => _touch(d.localPosition.dx),
        onHorizontalDragUpdate: (d) => _touch(d.localPosition.dx),
        child: widget.child,
      );
}

TextPainter graphText(String s, TextStyle style) =>
    drawnOnce(TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr));

void paintGraphBubble(Canvas canvas, Size size, GymColors gc,
    {required double x, required double y, required String value, required String time, required Color color}) {
  final tag = drawnOnce(TextPainter(
    text: TextSpan(children: [
      TextSpan(text: value, style: AppTheme.f(11.5, weight: FontWeight.w800, color: gc.text)),
      TextSpan(
          text: value.isEmpty ? time : ' · $time',
          style: AppTheme.f(11.5, weight: FontWeight.w700, color: gc.text.withValues(alpha: 0.72))),
    ]),
    textDirection: TextDirection.ltr,
  ));
  final half = tag.width / 2 + 9;
  final at = Offset(
    half * 2 > size.width ? size.width / 2 : x.clamp(half, size.width - half),
    math.max(y, tag.height / 2 + 3),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
        Rect.fromCenter(center: at, width: tag.width + 18, height: tag.height + 6), const Radius.circular(20)),
    Paint()..color = Color.lerp(gc.bgRaised2, color, 0.32)!,
  );
  tag.paint(canvas, at - Offset(tag.width / 2, tag.height / 2));
}

void paintGraphDot(Canvas canvas, Offset at, Color color, Color back, {double size = 5.5}) {
  canvas
    ..drawCircle(at, size + 4.5, Paint()..color = color.withValues(alpha: 0.22))
    ..drawCircle(at, size, Paint()..color = back)
    ..drawCircle(
      at,
      size,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.55,
    );
}

Shader levelShader(Rect box, GymColors gc, Color color, VitalScale? scale, double lo, double hi) {
  if (scale == null) return LinearGradient(colors: [color, color]).createShader(box);
  final soft = (box.height * 0.02).clamp(0.6, 2.0) / box.height;
  double edge(VitalZone z) {
    final at = (hi - z.to) / (hi - lo), off = soft + 1 / box.height;
    return (z.through ? at - off : at + off).clamp(0.0, 1.0);
  }

  final colors = <Color>[], stops = <double>[];
  for (var i = scale.zones.length - 1; i >= 0; i--) {
    final from = i == scale.zones.length - 1 ? 0.0 : edge(scale.zones[i]);
    final to = i == 0 ? 1.0 : edge(scale.zones[i - 1]);
    if (to <= from) continue;
    final blend = math.min(soft, (to - from) / 3);
    final c = zoneColor(gc, scale.zones[i].tone);
    colors.addAll([c, c]);
    stops.addAll([from <= 0 ? 0 : from + blend, to >= 1 ? 1 : to - blend]);
  }
  return LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors, stops: stops)
      .createShader(box);
}

void paintReadings(Canvas canvas, List<List<Offset>> runs, Rect box, Shader shader,
    {double fill = 0.26, double stroke = 2.2}) {
  final lines = [
    for (final pts in runs)
      if (pts.length > 1) (pts, pts.length > 240 ? (Path()..addPolygon(pts, false)) : smoothPath(pts)),
  ];
  canvas.saveLayer(box, Paint());
  for (final (pts, line) in lines) {
    canvas.drawPath(
      Path.from(line)
        ..lineTo(pts.last.dx, box.bottom)
        ..lineTo(pts.first.dx, box.bottom)
        ..close(),
      Paint()..shader = shader,
    );
  }
  canvas.drawRect(
    box.inflate(2),
    Paint()
      ..blendMode = BlendMode.dstIn
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.black.withValues(alpha: fill), Colors.black.withValues(alpha: 0)],
      ).createShader(box),
  );
  canvas.restore();
  for (final pts in runs) {
    if (pts.length == 1) canvas.drawCircle(pts.single, stroke * 1.2, Paint()..shader = shader);
  }
  for (final (_, line) in lines) {
    canvas.drawPath(
      line,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }
}

class GraphSpan {
  GraphSpan(this.from, this.until, this.marks, {required this.gap, this.hours});

  factory GraphSpan.day(DateTime day, DateTime now) {
    final from = dayOf(day);
    final hours = DayGraph.hoursShown(from, now);
    DateTime at(int hour) => DateTime(from.year, from.month, from.day, hour);
    return GraphSpan(
      from,
      at(hours),
      [for (var h = 0; h < hours; h += DayGraph.hourStep(hours)) at(h)],
      gap: const Duration(hours: 2),
      hours: hours,
    );
  }

  factory GraphSpan.between(DateTime from, DateTime until) {
    final minutes = until.difference(from).inMinutes;
    final step = const [5, 10, 15, 20, 30, 60, 120, 180].firstWhere((m) => minutes <= m * 4, orElse: () => 360);
    final hour = DateTime(from.year, from.month, from.day, from.hour);
    return GraphSpan(
      from,
      until,
      [
        for (var at = hour; at.isBefore(until); at = at.add(Duration(minutes: step)))
          if (at.isAfter(from)) at,
      ],
      gap: const Duration(minutes: 25),
    );
  }

  final DateTime from;
  final DateTime until;
  final List<DateTime> marks;
  final Duration gap;
  final int? hours;

  double get _seconds => math.max(1, until.difference(from).inSeconds).toDouble();

  double partOf(DateTime at) => (at.difference(from).inSeconds / _seconds).clamp(0.0, 1.0);

  DateTime timeAt(double part) => from.add(Duration(seconds: (_seconds * part.clamp(0.0, 1.0)).round()));

  @override
  bool operator ==(Object other) =>
      other is GraphSpan && other.from == from && other.until == until && other.hours == hours;

  @override
  int get hashCode => Object.hash(from, until, hours);
}

class DayGraph extends StatelessWidget {
  const DayGraph({
    super.key,
    required this.day,
    this.until,
    required this.readings,
    required this.color,
    required this.format,
    required this.onPick,
    this.picked,
    this.scale,
    this.band,
    this.height = 160,
  });

  final DateTime day;
  final DateTime? until;
  final List<VitalReading> readings;
  final Color color;
  final String Function(double) format;
  final ValueChanged<VitalReading> onPick;
  final VitalReading? picked;
  final VitalScale? scale;
  final (double, double)? band;
  final double height;

  static const _side = 8.0;

  static int hoursShown(DateTime day, DateTime now) =>
      dayOf(day) == dayOf(now) ? (now.hour ~/ 6 + 1) * 6 : 24;

  static int hourStep(int hours) => switch (hours) { 6 => 2, 12 => 3, _ => 6 };

  GraphSpan get _span => switch (until) {
        final until? => GraphSpan.between(day, until),
        _ => GraphSpan.day(day, DateTime.now()),
      };

  bool _touch(double x, double width) {
    final near = nearestReading(readings, _span.timeAt((x - _side) / (width - _side * 2)));
    if (near == null || near == picked) return false;
    onPick(near);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return GraphTouch(
      onTouch: _touch,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(dayOf(day)),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, p, _) => CustomPaint(
            painter: _DayPainter(
              span: _span,
              readings: readings,
              color: color,
              format: format,
              picked: picked,
              scale: scale,
              band: band,
              progress: p,
              gc: gc,
            ),
          ),
        ),
      ),
    );
  }
}

class _DayPainter extends CustomPainter {
  _DayPainter({
    required this.span,
    required this.readings,
    required this.color,
    required this.format,
    required this.picked,
    required this.scale,
    required this.band,
    required this.progress,
    required this.gc,
  });

  final GraphSpan span;
  final List<VitalReading> readings;
  final Color color;
  final String Function(double) format;
  final VitalReading? picked;
  final VitalScale? scale;
  final (double, double)? band;
  final double progress;
  final GymColors gc;

  static const _top = 30.0, _bottom = 24.0, _side = DayGraph._side;

  Color _tone(double v) => scale == null ? color : zoneColor(gc, scale!.zoneOf(v).tone);

  @override
  void paint(Canvas canvas, Size size) {
    if (readings.isEmpty) return;
    final floor = size.height - _bottom;
    final wide = size.width - _side * 2;
    var lo = readings.map((r) => r.value).reduce(math.min);
    var hi = readings.map((r) => r.value).reduce(math.max);
    final normal = band;
    if (normal != null) {
      lo = math.min(lo, normal.$1);
      hi = math.max(hi, normal.$2);
    }
    final pad = math.max((hi - lo) * 0.18, 0.6);
    lo -= pad;
    if (normal == null) hi += pad * 0.5;
    double xOf(DateTime at) => _side + wide * span.partOf(at);
    double yOf(double v) => floor - (v - lo) / (hi - lo) * (floor - _top);

    if (normal != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTRB(0, yOf(normal.$2), size.width, yOf(normal.$1)), const Radius.circular(8)),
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
    _times(canvas, size, floor, xOf);

    final box = Rect.fromLTRB(0, _top, size.width, floor);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, progress >= 1 ? size.width : _side + wide * progress, size.height));
    paintReadings(
      canvas,
      [
        for (final run in readingRuns(readings, span.gap)) [for (final r in run) Offset(xOf(r.at), yOf(r.value))],
      ],
      box,
      levelShader(box, gc, color, scale, lo, hi),
    );
    canvas.restore();

    final shown = picked ?? readings.last;
    final o = Offset(xOf(shown.at), yOf(shown.value));
    final tone = _tone(shown.value);
    canvas.drawLine(
      Offset(o.dx, 16),
      Offset(o.dx, picked == null ? o.dy : floor),
      Paint()
        ..color = tone.withValues(alpha: 0.55)
        ..strokeWidth = 1.5,
    );
    paintGraphDot(canvas, o, tone, gc.bgRaised);
    paintGraphBubble(
      canvas,
      size,
      gc,
      x: o.dx,
      y: 0,
      value: format(shown.value),
      time: t.clockTime(shown.at),
      color: tone,
    );
  }

  void _times(Canvas canvas, Size size, double floor, double Function(DateTime) xOf) {
    final style = AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary);
    final whole = span.hours != null;
    void put(TextPainter tag, double left) => tag.paint(canvas, Offset(left, size.height - tag.height - 1));
    var left = 0.0, right = size.width;
    if (!whole) {
      final first = graphText(t.clockTime(span.from), style), last = graphText(t.clockTime(span.until), style);
      put(first, 0);
      put(last, size.width - last.width);
      left = first.width + 10;
      right = size.width - last.width - 10;
    }
    for (final at in span.marks) {
      final x = xOf(at);
      final tag = graphText(whole ? t.hourTime(at) : t.clockTime(at), style);
      if (at == span.from) {
        put(tag, 0);
        continue;
      }
      canvas.drawLine(
        Offset(x, _top),
        Offset(x, floor),
        Paint()
          ..color = gc.border.withValues(alpha: 0.45)
          ..strokeWidth = 1,
      );
      final at0 = x - tag.width / 2;
      if (whole || at0 >= left && at0 + tag.width <= right) {
        put(tag, at0);
        left = at0 + tag.width + 10;
      }
    }
  }

  @override
  bool shouldRepaint(_DayPainter o) =>
      o.progress != progress ||
      o.readings != readings ||
      o.picked != picked ||
      o.color != color ||
      o.scale != scale ||
      o.gc != gc ||
      o.span != span;
}
