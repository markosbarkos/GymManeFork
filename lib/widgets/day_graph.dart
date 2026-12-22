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
    TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();

void paintGraphBubble(Canvas canvas, Size size, GymColors gc,
    {required double x, required double y, required String value, required String time, required Color color}) {
  final tag = TextPainter(
    text: TextSpan(children: [
      TextSpan(text: value, style: AppTheme.f(11.5, weight: FontWeight.w800, color: gc.text)),
      TextSpan(
          text: value.isEmpty ? time : ' · $time',
          style: AppTheme.f(11.5, weight: FontWeight.w700, color: gc.text.withValues(alpha: 0.72))),
    ]),
    textDirection: TextDirection.ltr,
  )..layout();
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

class DayGraph extends StatelessWidget {
  const DayGraph({
    super.key,
    required this.day,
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

  static double _span(DateTime day, int hours) =>
      DateTime(day.year, day.month, day.day, hours).difference(day).inSeconds.toDouble();

  bool _touch(double x, double width) {
    final from = dayOf(day);
    final part = ((x - _side) / (width - _side * 2)).clamp(0.0, 1.0);
    final wide = _span(from, hoursShown(from, DateTime.now()));
    final near = nearestReading(readings, from.add(Duration(seconds: (wide * part).round())));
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
              day: dayOf(day),
              hours: hoursShown(day, DateTime.now()),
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
    required this.day,
    required this.hours,
    required this.readings,
    required this.color,
    required this.format,
    required this.picked,
    required this.scale,
    required this.band,
    required this.progress,
    required this.gc,
  });

  final DateTime day;
  final int hours;
  final List<VitalReading> readings;
  final Color color;
  final String Function(double) format;
  final VitalReading? picked;
  final VitalScale? scale;
  final (double, double)? band;
  final double progress;
  final GymColors gc;

  static const _top = 30.0, _bottom = 24.0, _side = DayGraph._side;
  static const _gap = Duration(hours: 2);

  Color _tone(double v) => scale == null ? color : zoneColor(gc, scale!.zoneOf(v).tone);

  @override
  void paint(Canvas canvas, Size size) {
    if (readings.isEmpty) return;
    final floor = size.height - _bottom;
    final wide = size.width - _side * 2;
    final span = DayGraph._span(day, hours);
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
    double xOf(DateTime at) => _side + wide * (at.difference(day).inSeconds / span).clamp(0.0, 1.0);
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
    for (var h = 0; h < hours; h += DayGraph.hourStep(hours)) {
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
      final tag = graphText(t.hourTime(at), AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary));
      tag.paint(canvas, Offset(h == 0 ? 0 : x - tag.width / 2, size.height - tag.height - 1));
    }

    final box = Rect.fromLTRB(0, _top, size.width, floor);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, progress >= 1 ? size.width : _side + wide * progress, size.height));
    paintReadings(
      canvas,
      [
        for (final run in readingRuns(readings, _gap)) [for (final r in run) Offset(xOf(r.at), yOf(r.value))],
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

  @override
  bool shouldRepaint(_DayPainter o) =>
      o.progress != progress ||
      o.readings != readings ||
      o.picked != picked ||
      o.color != color ||
      o.scale != scale ||
      o.gc != gc ||
      o.hours != hours ||
      o.day != day;
}
