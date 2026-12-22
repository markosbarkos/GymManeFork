import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../models/sleep_night.dart';
import '../services/health_metrics.dart';
import '../services/vital_scale.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'day_graph.dart';
import 'health_cards.dart' show healthIcon, healthName, healthNumber, healthUnit;
import 'ui_kit.dart';
import 'vital_zones.dart' show zoneColor;

const kSleepOrder = [SleepStage.deep, SleepStage.light, SleepStage.rem, SleepStage.awake];

String sleepTime(int minutes) => '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';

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

(int, int) sleepUsualShare(SleepStage s) => switch (s) {
      SleepStage.awake => (0, 5),
      SleepStage.rem => (20, 25),
      SleepStage.light => (47, 60),
      SleepStage.deep => (10, 20),
      SleepStage.asleep => (0, 100),
    };

int sleepShare(SleepNight night, SleepStage s) => s == SleepStage.awake
    ? (night.inBed <= 0 ? 0 : (night.awakeMinutes / night.inBed * 100).round())
    : night.shareOf(s);

String sleepShareText(SleepNight night, SleepStage s) {
  final (low, high) = sleepUsualShare(s);
  final share = sleepShare(night, s);
  return low == 0 ? t.sleepShareUpTo(share, high) : t.sleepShareUsual(share, low, high);
}

Color nightLineColor(GymColors gc, HealthMetric m) => switch (m) {
      HealthMetric.heartRate => gc.danger,
      HealthMetric.spo2 => gc.sage,
      _ => gc.info,
    };

String nightLineName(HealthMetric m) => m == HealthMetric.spo2 ? t.healthOxygen : healthName(m);

String nightLineValue(HealthMetric m, double v) => _withUnit(m, healthNumber(m, v));

String _withUnit(HealthMetric m, String number) {
  final unit = healthUnit(m);
  return unit.isEmpty ? number : '$number${unit == '%' ? '' : ' '}$unit';
}

Duration nightLineReach(HealthMetric m) => Duration(minutes: m == HealthMetric.heartRate ? 15 : 30);

(double, double) nightLineBounds(HealthMetric m, List<VitalReading> all) {
  final least = all.map((r) => r.value).reduce(math.min);
  final most = all.map((r) => r.value).reduce(math.max);
  switch (m) {
    case HealthMetric.heartRate:
      final lo = ((least - 2) / 10).floor() * 10.0;
      return (lo, math.max(lo + 20, ((most + 2) / 10).ceil() * 10));
    case HealthMetric.spo2:
      return (math.min(90, ((least - 1) / 5).floor() * 5), 100);
    default:
      return (0, most <= 50 ? 50 : 100);
  }
}

double _mean(Iterable<VitalReading> all) => all.fold(0.0, (s, r) => s + r.value) / all.length;

typedef _Look = ({List<double> lines, List<double> lit, List<double> alone});

class SleepGraph extends StatefulWidget {
  const SleepGraph({super.key, required this.night, required this.only, required this.onOnly});

  final SleepNight night;
  final SleepStage? only;
  final ValueChanged<SleepStage?> onOnly;

  static const lanes = [SleepStage.awake, SleepStage.rem, SleepStage.light, SleepStage.deep];

  @override
  State<SleepGraph> createState() => _SleepGraphState();
}

class _SleepGraphState extends State<SleepGraph> with SingleTickerProviderStateMixin {
  static const _top = 26.0, _axis = 20.0, _gutter = 44.0;

  late final _move = AnimationController(vsync: this, duration: const Duration(milliseconds: 460), value: 1);
  late _Look _to = _goal;
  late _Look _from = _to;
  DateTime? _at;

  SleepNight get _night => widget.night;

  @override
  void didUpdateWidget(SleepGraph old) {
    super.didUpdateWidget(old);
    if (old.night.start != _night.start || old.night.end != _night.end) _at = null;
    final goal = _goal;
    if (_same(goal, _to)) return;
    _from = _look;
    _to = goal;
    if (MediaQuery.disableAnimationsOf(context)) {
      _move.value = 1;
    } else {
      _move.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  List<(HealthMetric, List<VitalReading>)> get _lines => [
        for (final m in HealthState.nightLines)
          if (fit.healthShown.contains(m)) (m, fit.readingsDuring(m, _night.start, _night.end)),
      ];

  List<(HealthMetric, List<VitalReading>)> get _drawn => [
        for (final l in _lines)
          if (fit.nightLinesOn.contains(l.$1) && l.$2.isNotEmpty) l,
      ];

  _Look get _goal {
    final on = {for (final l in _drawn) l.$1};
    return (
      lines: [for (final m in HealthState.nightLines) on.contains(m) ? 1 : 0],
      lit: [for (final s in SleepGraph.lanes) widget.only == null || widget.only == s ? 1 : 0],
      alone: [for (final s in SleepGraph.lanes) widget.only == s ? 1 : 0],
    );
  }

  _Look get _look {
    final p = Curves.easeInOutCubic.transform(_move.value);
    List<double> mix(List<double> a, List<double> b) =>
        [for (var i = 0; i < a.length; i++) lerpDouble(a[i], b[i], p)!];
    return (
      lines: mix(_from.lines, _to.lines),
      lit: mix(_from.lit, _to.lit),
      alone: mix(_from.alone, _to.alone),
    );
  }

  static bool _same(_Look a, _Look b) {
    bool eq(List<double> x, List<double> y) => [for (var i = 0; i < x.length; i++) x[i] == y[i]].every((e) => e);
    return eq(a.lines, b.lines) && eq(a.lit, b.lit) && eq(a.alone, b.alone);
  }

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
    return _drawn.any((l) => _near(l.$1, l.$2, before) != _near(l.$1, l.$2, at));
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tiles = [
      for (final (m, readings) in _lines)
        if (readings.isNotEmpty || fit.dayRead(m, _night.end) == DayRead.loading) (m, readings),
    ];
    final drawn = _drawn;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SoftCard(
        radius: 22,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: SizedBox(
          height: _top + _NightPainter.body + _axis,
          child: Ltr(
            child: Stack(children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _move,
                  builder: (context, _) => CustomPaint(
                    painter: _NightPainter(
                      night: _night,
                      lines: tiles,
                      look: _look,
                      at: _at,
                      gc: gc,
                      top: _top,
                      gutter: _gutter,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: _gutter,
                top: 0,
                right: 0,
                bottom: 0,
                child: GraphTouch(onTouch: _touch, onAgain: _again, child: const SizedBox.expand()),
              ),
              Positioned(top: 0, left: 0, right: 0, height: 20, child: IgnorePointer(child: _caption(gc, drawn))),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 10),
      _StagePick(night: _night, only: widget.only, onOnly: widget.onOnly),
      if (tiles.isNotEmpty) ...[
        const SizedBox(height: 8),
        Row(children: [
          for (final (i, (m, readings)) in tiles.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: _linePick(gc, m, readings)),
          ],
        ]),
      ],
    ]);
  }

  (String, Color)? _note(GymColors gc, List<(HealthMetric, List<VitalReading>)> drawn) {
    if (_at != null) return null;
    final only = widget.only;
    if (only != null) {
      if (drawn.length == 1) {
        final (m, readings) = drawn.single;
        final during = readings.where((r) => _night.stageAt(r.at) == only);
        if (during.isNotEmpty) {
          return ('${sleepStageName(only)} · ${nightLineValue(m, _mean(during).roundToDouble())}', nightLineColor(gc, m));
        }
      }
      return (sleepShareText(_night, only), sleepStageColor(gc, only));
    }
    if (drawn.isEmpty) return (t.sleepWakeUps(_night.awakenings), sleepStageColor(gc, SleepStage.awake));
    if (drawn.length > 1) return null;
    final (m, readings) = drawn.single;
    final values = readings.map((r) => r.value);
    final low = healthNumber(m, values.reduce(math.min));
    return ('$low – ${nightLineValue(m, values.reduce(math.max))}', nightLineColor(gc, m));
  }

  Widget _caption(GymColors gc, List<(HealthMetric, List<VitalReading>)> drawn) {
    final note = _note(gc, drawn);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: const Interval(0.5, 1),
      switchOutCurve: const Interval(0.5, 1),
      child: note == null
          ? const SizedBox.shrink()
          : Center(
              key: ValueKey(note.$1),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  _Dot(note.$2),
                  const SizedBox(width: 6),
                  Text(note.$1, style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary)),
                ]),
              ),
            ),
    );
  }

  String _value(HealthMetric m, List<VitalReading> readings) {
    if (readings.isEmpty) return '…';
    if (_at == null) return nightLineValue(m, _mean(readings).roundToDouble());
    final near = _near(m, readings, _at);
    return near == null ? '–' : nightLineValue(m, near.value);
  }

  Widget _linePick(GymColors gc, HealthMetric m, List<VitalReading> readings) {
    final on = fit.nightLinesOn.contains(m);
    final value = _value(m, readings);
    return Semantics(
      button: true,
      toggled: on,
      label: '${nightLineName(m)} $value',
      child: Pressable(
        scale: 0.96,
        onTap: () {
          HapticFeedback.selectionClick();
          fit.toggleNightLine(m);
        },
        child: ExcludeSemantics(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              color: on ? gc.ember : gc.ember.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: on ? gc.ember : gc.border),
            ),
            child: _PickText(
              mark: Icon(healthIcon(m), size: 14, color: nightLineColor(gc, m)),
              name: nightLineName(m),
              value: value,
              on: on,
            ),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) =>
      Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

class _PickText extends StatelessWidget {
  const _PickText({required this.name, required this.value, required this.on, this.mark});

  final Widget? mark;
  final String name;
  final String value;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    const motion = Duration(milliseconds: 240);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (mark != null) ...[mark!, const SizedBox(width: 5)],
          AnimatedDefaultTextStyle(
            duration: motion,
            style: AppTheme.f(11.5,
                weight: FontWeight.w600,
                color: on ? gc.onEmber.withValues(alpha: 0.7) : gc.textSecondary,
                height: 1.2),
            child: Text(name, maxLines: 1),
          ),
        ]),
      ),
      const SizedBox(height: 3),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: AnimatedDefaultTextStyle(
          duration: motion,
          style: AppTheme.f(14, weight: FontWeight.w800, color: on ? gc.onEmber : gc.text, height: 1.2),
          child: Text(value, maxLines: 1),
        ),
      ),
    ]);
  }
}

class _StagePick extends StatelessWidget {
  const _StagePick({required this.night, required this.only, required this.onOnly});

  final SleepNight night;
  final SleepStage? only;
  final ValueChanged<SleepStage?> onOnly;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    const options = <SleepStage?>[null, ...kSleepOrder];
    final picked = options.indexOf(only);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
      child: Stack(children: [
        Positioned.fill(
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            alignment: Alignment(-1 + 2 * picked / (options.length - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / options.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(color: gc.ember, borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ),
        Row(children: [for (final s in options) Expanded(child: _option(gc, s))]),
      ]),
    );
  }

  Widget _option(GymColors gc, SleepStage? s) {
    final on = s == only;
    final name = s == null ? t.daysAll : sleepStageName(s);
    final value = sleepTime(s == null ? night.asleepMinutes : night.minutesOf(s));
    return Semantics(
      button: true,
      selected: on,
      label: '$name $value',
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on && s == null) return;
            HapticFeedback.selectionClick();
            onOnly(on ? null : s);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: _PickText(
              mark: s == null ? null : _Dot(sleepStageColor(gc, s)),
              name: name,
              value: value,
              on: on,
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
    required this.look,
    required this.at,
    required this.gc,
    required this.top,
    required this.gutter,
  });

  final SleepNight night;
  final List<(HealthMetric, List<VitalReading>)> lines;
  final _Look look;
  final DateTime? at;
  final GymColors gc;
  final double top;
  final double gutter;

  static const lane = 37.0;
  static final body = lane * SleepGraph.lanes.length;
  static const _gap = Duration(minutes: 75);
  static const _strip = 9.0, _between = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    final total = night.end.difference(night.start).inMilliseconds;
    if (total <= 0) return;
    final wide = size.width - gutter;
    final floor = top + body;
    final mix = look.lines.reduce(math.max);
    double x(DateTime d) => gutter + wide * (d.difference(night.start).inMilliseconds / total).clamp(0.0, 1.0);

    _hours(canvas, size, floor, x, wide / (total / 3600000));
    if (mix < 1) _lanes(canvas, size, x, 1 - mix);
    if (mix > 0) _columns(canvas, floor, x, mix);
    _stages(canvas, floor, x, mix);
    final dots = mix > 0 ? _bands(canvas, size, floor, x) : const <(Offset, Color)>[];

    if (at case final time?) {
      final here = x(time);
      final stage = night.stageAt(time);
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
      canvas
        ..save()
        ..translate(gutter, 0);
      paintGraphBubble(canvas, Size(wide, size.height), gc,
          x: here - gutter,
          y: 0,
          value: stage == null ? '' : sleepStageName(stage),
          time: t.clockTime(time),
          color: stage == null ? gc.textSecondary : sleepStageColor(gc, stage).withValues(alpha: 1));
      canvas.restore();
    }
  }

  double _laneY(int i) => top + lane * (i + 0.5);

  int _laneOf(SleepPart p) =>
      SleepGraph.lanes.indexOf(p.stage == SleepStage.asleep ? SleepStage.light : p.stage);

  void _lanes(Canvas canvas, Size size, double Function(DateTime) x, double alpha) {
    for (final (i, s) in SleepGraph.lanes.indexed) {
      canvas.drawLine(
        Offset(gutter, _laneY(i)),
        Offset(size.width, _laneY(i)),
        Paint()
          ..color = gc.border.withValues(alpha: 0.6 * alpha)
          ..strokeWidth = 1,
      );
      final tone = Color.lerp(gc.textTertiary, gc.text, look.alone[i])!;
      final tag = graphText(
        sleepStageName(s),
        AppTheme.f(10.5,
            weight: FontWeight.w600, color: tone.withValues(alpha: alpha * lerpDouble(0.4, 1, look.lit[i])!)),
      );
      tag.paint(canvas, Offset(0, _laneY(i) - tag.height / 2));
    }
    int? before;
    for (final p in night.parts) {
      final i = _laneOf(p);
      if (before != null && before != i) {
        canvas.drawLine(
          Offset(x(p.start), _laneY(before)),
          Offset(x(p.start), _laneY(i)),
          Paint()
            ..color = gc.textTertiary.withValues(alpha: 0.35 * alpha * math.min(look.lit[before], look.lit[i]))
            ..strokeWidth = 1,
        );
      }
      before = i;
    }
  }

  void _columns(Canvas canvas, double floor, double Function(DateTime) x, double mix) {
    for (final p in night.parts) {
      final i = _laneOf(p);
      if (look.alone[i] <= 0) continue;
      final from = x(p.start);
      canvas.drawRRect(
        RRect.fromLTRBR(from, top - 2, math.max(from + 2, x(p.end)), floor - _strip - 4, const Radius.circular(5)),
        Paint()..color = sleepStageColor(gc, SleepGraph.lanes[i]).withValues(alpha: 0.2 * mix * look.alone[i]),
      );
    }
  }

  void _stages(Canvas canvas, double floor, double Function(DateTime) x, double mix) {
    final tall = lerpDouble(16, _strip, mix)!;
    for (final p in night.parts) {
      final i = _laneOf(p);
      final from = x(p.start);
      final color = sleepStageColor(gc, SleepGraph.lanes[i]);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(from, lerpDouble(_laneY(i), floor - _strip / 2, mix)! - tall / 2,
              math.max(2, x(p.end) - from - mix), tall),
          Radius.circular(lerpDouble(5, 2.5, mix)!),
        ),
        Paint()..color = color.withValues(alpha: color.a * lerpDouble(0.16, 1, look.lit[i])!),
      );
    }
  }

  List<(Offset, Color)> _bands(Canvas canvas, Size size, double floor, double Function(DateTime) x) {
    final shown = [
      for (final (i, m) in HealthState.nightLines.indexed)
        if (look.lines[i] > 0)
          for (final (metric, readings) in lines)
            if (metric == m && readings.isNotEmpty) (m, readings, look.lines[i]),
    ];
    if (shown.isEmpty) return const [];
    double after(int i) => i + 1 < shown.length ? _between * math.min(shown[i].$3, shown[i + 1].$3) : 0;
    final gaps = [for (var i = 0; i < shown.length; i++) after(i)];
    final sum = shown.fold(0.0, (s, l) => s + l.$3);
    final room = floor - _strip - 9 - top - 5 - gaps.reduce((a, b) => a + b);
    final dots = <(Offset, Color)>[];
    var y = top + 5;
    for (final (i, (m, readings, share)) in shown.indexed) {
      final box = Rect.fromLTRB(gutter, y, size.width, y + room * share / sum);
      y = box.bottom + gaps[i];
      if (_band(canvas, box, m, readings, x, share, sum) case final dot?) dots.add(dot);
    }
    return dots;
  }

  (Offset, Color)? _band(Canvas canvas, Rect box, HealthMetric m, List<VitalReading> readings,
      double Function(DateTime) x, double share, double sum) {
    final (lo, hi) = nightLineBounds(m, readings);
    final color = nightLineColor(gc, m);
    final scale = m == HealthMetric.heartRate ? null : VitalScale.of(m);
    Offset spot(VitalReading r) => Offset(x(r.at), box.bottom - (r.value - lo) / (hi - lo) * box.height);
    if (share < 1) {
      canvas.saveLayer(null, Paint()..color = Colors.black.withValues(alpha: share.clamp(0.0, 1.0)));
    } else {
      canvas.save();
    }
    final packed = (sum - 1).clamp(0.0, 1.0);
    for (final v in [hi, if (box.height > 84) m == HealthMetric.spo2 ? 95.0 : (lo + hi) / 2, lo]) {
      final part = (v - lo) / (hi - lo);
      final here = box.bottom - part * box.height;
      canvas.drawLine(
        Offset(box.left, here),
        Offset(box.right, here),
        Paint()
          ..color = gc.border.withValues(alpha: 0.5)
          ..strokeWidth = 1,
      );
      final tag = graphText(
        healthNumber(m, v),
        AppTheme.f(10.5, weight: FontWeight.w700, color: Color.lerp(gc.textTertiary, color, packed)!),
      );
      tag.paint(canvas, Offset(0, here - tag.height * lerpDouble(0.5, 1 - part, packed)!));
    }
    paintReadings(
      canvas,
      [for (final run in readingRuns(readings, _gap)) [for (final r in run) spot(r)]],
      box.inflate(1.5),
      levelShader(box, gc, color, scale, lo, hi),
      fill: lerpDouble(0.3, 0.2, packed)!,
      stroke: readings.length > 150 ? 1.7 : 2.2,
    );
    canvas.restore();
    final near = at == null ? null : nearestReading(readings, at!, within: nightLineReach(m));
    if (near == null) return null;
    return (spot(near), scale == null ? color : zoneColor(gc, scale.zoneOf(near.value).tone));
  }

  void _hours(Canvas canvas, Size size, double floor, double Function(DateTime) x, double perHour) {
    final step = const [1, 2, 3, 4, 6].firstWhere((s) => s * perHour >= 52, orElse: () => 6);
    final first = DateTime(night.start.year, night.start.month, night.start.day, night.start.hour + 1);
    for (var at = first; !at.isAfter(night.end); at = DateTime(at.year, at.month, at.day, at.hour + 1)) {
      if (at.hour % step != 0) continue;
      final here = x(at);
      final tag = graphText(t.hourTime(at), AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary));
      if (here - tag.width / 2 < gutter || here + tag.width / 2 > size.width) continue;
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
