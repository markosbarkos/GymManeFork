import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/sleep_night.dart';
import '../services/health_metrics.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'day_graph.dart';
import 'health_cards.dart' show healthName, healthNumber, healthUnit;
import 'ui_kit.dart';

const kSleepOrder = [SleepStage.deep, SleepStage.light, SleepStage.rem, SleepStage.awake];

const _lanes = [NightLayer.awake, NightLayer.rem, NightLayer.light, NightLayer.deep];

String sleepTime(int minutes) => '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';

String sleepStageName(SleepStage s) => switch (s) {
      SleepStage.awake => t.sleepStageAwake,
      SleepStage.rem => t.sleepStageRem,
      SleepStage.light => t.sleepStageLight,
      SleepStage.deep => t.sleepStageDeep,
      SleepStage.asleep => t.sleepStageAsleep,
    };

bool _dark(GymColors gc) => gc.bg.computeLuminance() < 0.5;

const sleepNapColor = Color(0xFF7D6FDB);

Color sleepStageColor(GymColors gc, SleepStage s) => switch (s) {
      SleepStage.deep => Color(_dark(gc) ? 0xFF2F36D6 : 0xFF2228B6),
      SleepStage.light || SleepStage.asleep => const Color(0xFF3986F6),
      SleepStage.rem => const Color(0xFF61C7FF),
      SleepStage.awake => const Color(0xFFFF763B),
    };

Color nightLineColor(GymColors gc, HealthMetric m) => switch (m) {
      HealthMetric.heartRate => Color(_dark(gc) ? 0xFFFF5959 : 0xFFE5383B),
      HealthMetric.spo2 => Color(_dark(gc) ? 0xFF09D2DF : 0xFF00A3B4),
      _ => Color(_dark(gc) ? 0xFFFFD24A : 0xFFDB9400),
    };

Color nightLayerColor(GymColors gc, NightLayer l) =>
    l.stage == null ? nightLineColor(gc, l.metric!) : sleepStageColor(gc, l.stage!);

String nightLayerName(NightLayer l) => switch (l) {
      NightLayer.spo2 => t.healthOxygen,
      _ => l.stage == null ? healthName(l.metric!) : sleepStageName(l.stage!),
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

String nightLineValue(HealthMetric m, double v) {
  final unit = healthUnit(m);
  return unit.isEmpty ? healthNumber(m, v) : '${healthNumber(m, v)}${unit == '%' ? '' : ' '}$unit';
}

(double, double) nightScale(HealthMetric m, List<VitalReading> all) {
  final values = all.map((r) => r.value);
  return switch (m) {
    HealthMetric.heartRate => (0, math.max(160, (values.reduce(math.max) / 40).ceil() * 40)),
    HealthMetric.spo2 => (switch (values.reduce(math.min)) { >= 80 => 80, >= 60 => 60, _ => 0 }, 100),
    _ => (0, 100),
  };
}

double _mean(Iterable<VitalReading> all) => all.fold(0.0, (s, r) => s + r.value) / all.length;

VitalReading? _near(HealthMetric m, List<VitalReading> all, DateTime at) =>
    nearestReading(all, at, within: Duration(minutes: m == HealthMetric.heartRate ? 15 : 30));

typedef NightStretch = ({DateTime start, DateTime end, double from, double to, bool nap});

class NightAxis {
  NightAxis(SleepNight night, double width) {
    final spans = [
      for (final n in night.naps) (n.start, n.end, true),
      (night.start, night.end, false),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final gaps = spans.length - 1;
    final gap = gaps == 0 ? 0.0 : math.min((width * 0.07).clamp(12.0, 48.0), width * 0.3 / gaps);
    final total = spans.fold(0, (sum, s) => sum + s.$2.difference(s.$1).inMilliseconds);
    var at = 0.0;
    for (final (start, end, nap) in spans) {
      final wide = total <= 0 ? 0.0 : (width - gap * gaps) * end.difference(start).inMilliseconds / total;
      stretches.add((start: start, end: end, from: at, to: at + wide, nap: nap));
      at += wide + gap;
    }
  }

  final stretches = <NightStretch>[];

  late final NightStretch main = stretches.firstWhere((s) => !s.nap);

  double x(DateTime time) {
    final long = main.end.difference(main.start).inMilliseconds;
    if (long <= 0) return main.from;
    return main.from + (main.to - main.from) * (time.difference(main.start).inMilliseconds / long).clamp(0.0, 1.0);
  }

  (NightStretch, DateTime) at(double x) {
    double off(NightStretch s) => x < s.from ? s.from - x : math.max(0, x - s.to);
    final part = stretches.reduce((a, b) => off(b) < off(a) ? b : a);
    final share = part.to <= part.from ? 0.0 : ((x - part.from) / (part.to - part.from)).clamp(0.0, 1.0);
    final time = part.start.add(Duration(minutes: (part.end.difference(part.start).inSeconds * share / 60).round()));
    return (part, time.isAfter(part.end) ? part.end : time);
  }
}

typedef _Line = (NightLayer, List<VitalReading>);
typedef _Spot = ({DateTime at, SleepSpan? nap});

class SleepGraph extends StatefulWidget {
  const SleepGraph({super.key, required this.night, required this.back, this.lead});

  final SleepNight night;
  final Color back;
  final Widget? lead;

  @override
  State<SleepGraph> createState() => _SleepGraphState();
}

class _SleepGraphState extends State<SleepGraph> with SingleTickerProviderStateMixin {
  static const _left = 28.0, _right = 36.0, _top = 28.0;

  late final _move = AnimationController(vsync: this, duration: const Duration(milliseconds: 320), value: 1);
  late List<double> _to = _goal;
  late List<double> _from = _to;
  final _shapes = _Shapes();
  _Spot? _spot;

  SleepNight get _night => widget.night;

  @override
  void didUpdateWidget(SleepGraph old) {
    super.didUpdateWidget(old);
    if (old.night.start != _night.start || old.night.end != _night.end) _spot = null;
    final goal = _goal;
    if (listEquals(goal, _to)) return;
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

  List<_Line> get _lines => [
        for (final l in NightLayer.lines)
          if (fit.healthShown.contains(l.metric))
            if (fit.readingsDuring(l.metric!, _night.start, _night.end) case final all
                when all.isNotEmpty || fit.dayRead(l.metric!, _night.end) == DayRead.loading)
              (l, all),
      ];

  List<double> get _goal {
    final drawn = {for (final (l, all) in _lines) if (all.isNotEmpty) l};
    return [
      for (final l in NightLayer.values) fit.nightShown.contains(l) && (l.stage != null || drawn.contains(l)) ? 1 : 0,
    ];
  }

  List<double> get _look {
    final p = Curves.easeInOut.transform(_move.value);
    return [for (var i = 0; i < _to.length; i++) ui.lerpDouble(_from[i], _to[i], p)!];
  }

  bool _again(double x, double width) {
    final spot = _spot;
    if (spot == null) return false;
    final axis = NightAxis(_night, width);
    final here = spot.nap == null ? (axis.x(spot.at) - x).abs() <= 12 : axis.at(x).$1.start == spot.nap!.start;
    if (here) setState(() => _spot = null);
    return here;
  }

  bool _touch(double x, double width) {
    final (part, at) = NightAxis(_night, width).at(x);
    final before = _spot;
    final spot = part.nap ? (at: part.start, nap: (start: part.start, end: part.end)) : (at: at, nap: null);
    if (spot == before) return false;
    setState(() => _spot = spot);
    if (before == null || before.nap != spot.nap || _night.stageAt(before.at) != _night.stageAt(spot.at)) return true;
    return _lines.any((l) =>
        fit.nightShown.contains(l.$1) && _near(l.$1.metric!, l.$2, before.at) != _near(l.$1.metric!, l.$2, spot.at));
  }

  @override
  Widget build(BuildContext context) {
    final lines = _lines;
    final lead = widget.lead;
    if (lead == null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _grid(lines),
        const SizedBox(height: 14),
        SizedBox(height: 236, child: _plot(lines, false)),
      ]);
    }
    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 560;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (wide)
          Row(children: [
            lead,
            const SizedBox(width: 24),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Row(children: [
                  for (final (i, l) in [...NightLayer.stages, for (final l in lines) l.$1].indexed) ...[
                    if (i > 0) const SizedBox(width: 20),
                    _pick(l, lines),
                  ],
                ]),
              ),
            ),
          ])
        else ...[
          Align(alignment: AlignmentDirectional.centerStart, child: lead),
          const SizedBox(height: 18),
          _grid(lines),
        ],
        const SizedBox(height: 12),
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: wide ? double.infinity : box.maxWidth * 1.15),
            child: _plot(lines, wide),
          ),
        ),
      ]);
    });
  }

  Widget _grid(List<_Line> lines) {
    Widget row(List<NightLayer> layers) => Row(children: [
          for (var i = 0; i < NightLayer.stages.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(flex: i == 0 ? 5 : 4, child: i < layers.length ? _pick(layers[i], lines) : const SizedBox()),
          ],
        ]);
    return Column(children: [
      row(NightLayer.stages),
      if (lines.isNotEmpty) ...[const SizedBox(height: 4), row([for (final l in lines) l.$1])],
    ]);
  }

  Widget _pick(NightLayer layer, List<_Line> lines) => _Pick(layer: layer, value: _value(layer, lines));

  String _value(NightLayer layer, List<_Line> lines) {
    if (layer.stage case final s?) return sleepTime(_night.minutesOf(s));
    final m = layer.metric!;
    final all = lines.firstWhere((l) => l.$1 == layer).$2;
    if (all.isEmpty) return '…';
    final spot = _spot;
    if (spot == null || spot.nap != null) return nightLineValue(m, _mean(all).roundToDouble());
    final near = _near(m, all, spot.at);
    return near == null ? '–' : nightLineValue(m, near.value);
  }

  Widget _plot(List<_Line> lines, bool wide) {
    final gc = context.gc;
    return Ltr(
      child: Stack(children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _move,
              builder: (context, _) => CustomPaint(
                painter: _NightPainter(
                  night: _night,
                  lines: lines,
                  look: _look,
                  spot: _spot,
                  shapes: _shapes,
                  gc: gc,
                  back: widget.back,
                  wide: wide,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: _left,
          right: _right,
          top: 0,
          bottom: 0,
          child: GraphTouch(onTouch: _touch, onAgain: _again, child: const SizedBox.expand()),
        ),
        Positioned(left: _left, right: _right, top: 0, height: 18, child: IgnorePointer(child: _caption(gc, lines))),
      ]),
    );
  }

  (String, Color)? _note(GymColors gc, List<_Line> lines) {
    if (_spot != null) return null;
    final only = fit.nightStage;
    final drawn = [for (final l in lines) if (fit.nightShown.contains(l.$1) && l.$2.isNotEmpty) l];
    final (layer, all) = drawn.length == 1 ? drawn.single : (null, const <VitalReading>[]);
    if (only != null) {
      final during = all.where((r) => _night.stageAt(r.at) == only);
      if (layer != null && during.isNotEmpty) {
        final value = nightLineValue(layer.metric!, _mean(during).roundToDouble());
        return ('${sleepStageName(only)} · $value', nightLayerColor(gc, layer));
      }
      final share = sleepShareText(_night, only);
      return (
        only == SleepStage.awake ? '${t.sleepWakeUps(_night.awakenings)} · $share' : share,
        sleepStageColor(gc, only),
      );
    }
    if (layer == null) return null;
    final values = all.map((r) => r.value);
    final low = healthNumber(layer.metric!, values.reduce(math.min));
    return ('$low – ${nightLineValue(layer.metric!, values.reduce(math.max))}', nightLayerColor(gc, layer));
  }

  Widget _caption(GymColors gc, List<_Line> lines) {
    final note = _note(gc, lines);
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
                child: Text(note.$1, style: AppTheme.f(12, weight: FontWeight.w700, color: gc.textSecondary)),
              ),
            ),
    );
  }
}

class _Pick extends StatelessWidget {
  const _Pick({required this.layer, required this.value});

  final NightLayer layer;
  final String value;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final on = fit.nightShown.contains(layer);
    final color = nightLayerColor(gc, layer);
    const motion = Duration(milliseconds: 220);
    Widget line(String text, double size, FontWeight weight, Color color) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: AnimatedDefaultTextStyle(
            duration: motion,
            style: AppTheme.f(size, weight: weight, color: color, height: 1.2),
            child: Text(text, maxLines: 1),
          ),
        );
    return Semantics(
      checked: on,
      label: '${nightLayerName(layer)} $value',
      child: Pressable(
        scale: 0.95,
        onTap: () {
          HapticFeedback.selectionClick();
          fit.toggleNight(layer);
        },
        onLongPress: () {
          HapticFeedback.mediumImpact();
          fit.soloNight(layer);
        },
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              AnimatedContainer(
                duration: motion,
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: on ? color : color.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(4.5),
                  border: Border.all(color: on ? color : gc.textTertiary, width: 1.5),
                ),
                child: AnimatedOpacity(
                  duration: motion,
                  opacity: on ? 1 : 0,
                  child: Icon(
                    PhosphorIconsBold.check,
                    size: 10.5,
                    color: color.computeLuminance() > 0.6 ? const Color(0xFF141414) : Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  line(nightLayerName(layer), 12.5, FontWeight.w600, on ? gc.textSecondary : gc.textTertiary),
                  const SizedBox(height: 1),
                  line(value, 14.5, FontWeight.w800, on ? gc.text : gc.textSecondary),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Shapes {
  (SleepNight, Size)? _of;
  List<_Ribbon> _all = const [];

  List<_Ribbon> at(SleepNight night, Size size, List<_Ribbon> Function() make) {
    if (_of != (night, size)) {
      _of = (night, size);
      _all = make();
    }
    return _all;
  }
}

typedef _Part = ({double from, double to, int lane});

class _Ribbon {
  _Ribbon(List<_Part> parts, double height) {
    final pitch = height / _lanes.length;
    final tall = math.min(pitch * 0.5, 26.0);
    double top(int lane) => pitch * (lane + 0.5) - tall / 2;
    final start = parts.first.from, end = math.max(parts.last.to, start + 2);
    final left = [for (final p in parts.skip(1)) math.max(start, p.from - _half)];
    final right = [for (final p in parts.skip(1)) math.min(end, p.from + _half)];
    for (var i = 1; i < left.length; i++) {
      final open = left[i] - right[i - 1];
      if (open > 0 && open < 1.4) left[i] = right[i - 1] = left[i] - open / 2;
    }
    for (var i = 0; i < left.length; i++) {
      final a = parts[i].lane, b = parts[i + 1].lane;
      final high = math.min(a, b), low = math.max(a, b);
      joins.add((
        box: Rect.fromLTRB(left[i], top(high), right[i], top(low) + tall),
        high: high,
        low: low,
        from: top(high) + tall,
        to: top(low),
      ));
    }
    for (final (i, p) in parts.indexed) {
      blocks.add((
        box: Rect.fromLTRB(
            i == 0 ? start : left[i - 1], top(p.lane), i == left.length ? end : right[i], top(p.lane) + tall),
        lane: p.lane,
      ));
    }
    outline = _outline([for (final j in joins) j.box, for (final b in blocks) b.box]);
  }

  static const _half = 1.0, round = 4.0;

  final joins = <({Rect box, int high, int low, double from, double to})>[];
  final blocks = <({Rect box, int lane})>[];
  late final Path outline;

  static List<_Ribbon> of(SleepNight night, NightAxis axis, double height) {
    final runs = <List<_Part>>[];
    DateTime? last;
    for (final p in night.parts) {
      final lane = _lanes.indexWhere((l) => l.stage == (p.stage == SleepStage.asleep ? SleepStage.light : p.stage));
      final from = axis.x(p.start), to = axis.x(p.end);
      final joined = last != null && p.start.difference(last).inSeconds <= 60;
      last = p.end;
      if (!joined) {
        runs.add([(from: from, to: to, lane: lane)]);
        continue;
      }
      final run = runs.last, before = run.removeLast();
      final same = before.lane == lane;
      run.add((from: before.from, to: same ? to : from, lane: before.lane));
      if (!same) run.add((from: from, to: to, lane: lane));
    }
    return [for (final run in runs) _Ribbon(run, height)];
  }

  static Path _outline(List<Rect> pieces) {
    final edges = {for (final p in pieces) ...[p.left, p.right]}.toList()..sort();
    final up = <Offset>[], down = <Offset>[];
    void step(List<Offset> line, double x, double y) {
      if (line.isNotEmpty && line.last.dy == y) return;
      if (line.isNotEmpty) line.add(Offset(x, line.last.dy));
      line.add(Offset(x, y));
    }

    for (var i = 1; i < edges.length; i++) {
      final middle = (edges[i - 1] + edges[i]) / 2;
      final over = pieces.where((p) => p.left <= middle && middle <= p.right);
      if (over.isEmpty) continue;
      step(up, edges[i - 1], over.map((p) => p.top).reduce(math.min));
      step(down, edges[i - 1], over.map((p) => p.bottom).reduce(math.max));
    }
    if (up.isEmpty) return Path();
    up.add(Offset(edges.last, up.last.dy));
    down.add(Offset(edges.last, down.last.dy));
    return _rounded([...up, ...down.reversed]);
  }

  static Path _rounded(List<Offset> points) {
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final at = points[i];
      final before = points[(i - 1 + points.length) % points.length] - at;
      final after = points[(i + 1) % points.length] - at;
      final r = math.min(round, math.min(before.distance, after.distance) / 2);
      final into = r <= 0 ? at : at + before / before.distance * r;
      final out = r <= 0 ? at : at + after / after.distance * r;
      i == 0 ? path.moveTo(into.dx, into.dy) : path.lineTo(into.dx, into.dy);
      path.conicTo(at.dx, at.dy, out.dx, out.dy, math.sqrt1_2);
    }
    return path..close();
  }
}

class _NightPainter extends CustomPainter {
  _NightPainter({
    required this.night,
    required this.lines,
    required this.look,
    required this.spot,
    required this.shapes,
    required this.gc,
    required this.back,
    required this.wide,
  });

  final SleepNight night;
  final List<_Line> lines;
  final List<double> look;
  final _Spot? spot;
  final _Shapes shapes;
  final GymColors gc;
  final Color back;
  final bool wide;

  static const _rows = 4, _faint = 0.2;
  static const _gap = Duration(minutes: 75);

  Color _tone(Color color, double lit) => Color.lerp(back, color, ui.lerpDouble(_faint, 1, lit)!)!;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(_SleepGraphState._left, _SleepGraphState._top, size.width - _SleepGraphState._right,
        size.height - (wide ? 38 : 22));
    if (plot.width <= 0 || plot.height <= 0 || !night.end.isAfter(night.start)) return;
    final axis = NightAxis(night, plot.width);
    _frame(canvas, plot);
    _naps(canvas, plot, axis);
    _stages(canvas, plot, axis);
    final dots = _curves(canvas, plot, axis);
    _scales(canvas, size, plot);
    _times(canvas, plot, axis);
    if (spot case final spot?) _mark(canvas, size, plot, axis, spot, dots);
  }

  void _frame(Canvas canvas, Rect plot) {
    final dashes = <Offset>[
      for (var i = 0; i <= _rows; i++)
        for (var x = plot.left; x < plot.right; x += 7.6) ...[
          Offset(x, plot.top + plot.height * i / _rows),
          Offset(math.min(x + 5, plot.right), plot.top + plot.height * i / _rows),
        ],
    ];
    final pen = Paint()
      ..color = gc.border
      ..strokeWidth = 0.9;
    canvas
      ..drawPoints(ui.PointMode.lines, dashes, pen)
      ..drawLine(plot.topLeft, plot.bottomLeft, pen)
      ..drawLine(plot.topRight, plot.bottomRight, pen);
  }

  Rect _napBox(Rect plot, NightStretch s) => Rect.fromLTRB(plot.left + s.from, plot.top + plot.height * 0.33,
      plot.left + math.max(s.to, s.from + 3), plot.top + plot.height * 0.925);

  void _naps(Canvas canvas, Rect plot, NightAxis axis) {
    final lit = (look[NightLayer.deep.index] + look[NightLayer.light.index] + look[NightLayer.rem.index]) / 3;
    for (final s in axis.stretches.where((s) => s.nap)) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(_napBox(plot, s), const Radius.circular(6)),
        Paint()..color = _tone(Color.lerp(back, sleepNapColor, 0.5)!, lit),
      );
    }
  }

  void _stages(Canvas canvas, Rect plot, NightAxis axis) {
    final tones = [for (final l in _lanes) _tone(sleepStageColor(gc, l.stage!), look[l.index])];
    canvas
      ..save()
      ..translate(plot.left, plot.top);
    for (final r in shapes.at(night, plot.size, () => _Ribbon.of(night, axis, plot.height))) {
      canvas
        ..save()
        ..clipPath(r.outline);
      final pens = [
        for (final j in r.joins)
          Paint()..shader = ui.Gradient.linear(Offset(0, j.from), Offset(0, j.to), [tones[j.high], tones[j.low]]),
      ];
      for (final (i, j) in r.joins.indexed) {
        canvas.drawRect(
            Rect.fromLTRB(j.box.left - _Ribbon.round, j.from, j.box.right + _Ribbon.round, j.to), pens[i]);
      }
      for (final (i, j) in r.joins.indexed) {
        canvas.drawRect(j.box.inflate(0.3), pens[i]);
      }
      for (final b in r.blocks) {
        canvas.drawRect(b.box.inflate(0.3), Paint()..color = tones[b.lane]);
      }
      canvas.restore();
    }
    canvas.restore();
  }

  List<(Offset, Color)> _curves(Canvas canvas, Rect plot, NightAxis axis) {
    final dots = <(Offset, Color)>[];
    for (final (layer, all) in lines) {
      final show = look[layer.index];
      if (show <= 0 || all.isEmpty) continue;
      final m = layer.metric!;
      final (lo, hi) = nightScale(m, all);
      final color = nightLineColor(gc, m).withValues(alpha: show);
      Offset place(VitalReading r) => Offset(
          plot.left + axis.x(r.at), plot.bottom - (r.value.clamp(lo, hi) - lo) / (hi - lo) * plot.height);
      final path = Path();
      for (final run in readingRuns(all, _gap)) {
        final points = [for (final r in run) place(r)];
        points.length > 1 ? path.addPolygon(points, false) : canvas.drawCircle(points.single, 2, Paint()..color = color);
      }
      for (final (tone, thick) in [if (_dark(gc)) (back.withValues(alpha: 0.28 * show), 3.2), (color, 1.6)]) {
        canvas.drawPath(
          path,
          Paint()
            ..color = tone
            ..style = PaintingStyle.stroke
            ..strokeWidth = thick
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
      if (spot != null && spot!.nap == null) {
        if (_near(m, all, spot!.at) case final near?) dots.add((place(near), color));
      }
    }
    return dots;
  }

  void _scales(Canvas canvas, Size size, Rect plot) {
    final oxygen = look[NightLayer.spo2.index], stress = look[NightLayer.stress.index];
    for (final (layer, all) in lines) {
      final show = look[layer.index];
      if (show <= 0 || all.isEmpty) continue;
      final m = layer.metric!;
      final (lo, hi) = nightScale(m, all);
      final onLeft = layer == NightLayer.heartRate;
      final shift = switch (layer) { NightLayer.spo2 => -6 * stress, NightLayer.stress => 6 * oxygen, _ => 0.0 };
      void write(String text, double y, double show) {
        final tag = graphText(
            text, AppTheme.f(10.5, weight: FontWeight.w700, color: nightLineColor(gc, m).withValues(alpha: show)));
        final x = onLeft ? math.max(0.0, plot.left - 6 - tag.width) : math.min(plot.right + 6, size.width - tag.width);
        tag.paint(canvas, Offset(x, y - tag.height / 2));
      }

      for (var i = 0; i <= _rows; i++) {
        write('${(hi - (hi - lo) * i / _rows).round()}${layer == NightLayer.spo2 ? '%' : ''}',
            plot.top + plot.height * i / _rows + shift, show);
      }
      write(
        switch (layer) {
          NightLayer.heartRate => t.healthBpm.toUpperCase(),
          NightLayer.spo2 => t.healthSpo2Short,
          _ => t.healthStress,
        },
        8,
        layer == NightLayer.stress ? show * (1 - oxygen) : show,
      );
    }
  }

  void _times(Canvas canvas, Rect plot, NightAxis axis) {
    final style = AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary);
    final taken = <(double, double)>[];
    double? put(String text, double Function(double width) x, {String? under}) {
      final tag = graphText(text, style);
      final note = under == null || !wide ? null : graphText(under, style);
      final width = math.max(tag.width, note?.width ?? 0);
      final from = x(width);
      if (taken.any((s) => from < s.$2 + 6 && from + width > s.$1 - 6)) return null;
      taken.add((from, from + width));
      final end = under == t.sleepWoke;
      tag.paint(canvas, Offset(end ? from + width - tag.width : from, plot.bottom + 7));
      note?.paint(canvas, Offset(end ? from + width - note.width : from, plot.bottom + 7 + tag.height));
      return from + tag.width;
    }

    final main = axis.main;
    put(t.clockTime(main.start), (_) => plot.left + main.from, under: t.sleepFell);
    put(t.clockTime(main.end), (w) => plot.left + main.to - w, under: t.sleepWoke);
    for (final s in axis.stretches.where((s) => s.nap)) {
      final after = wide ? put(t.clockTime(s.start), (_) => plot.left + s.from, under: t.sleepNap) : null;
      if (after == null) {
        put(t.sleepNap, (w) => plot.left + (s.from + s.to - w) / 2);
      } else {
        put(t.clockTime(s.end), (w) => math.max(plot.left + s.to - w, after + 10));
      }
    }
  }

  void _mark(Canvas canvas, Size size, Rect plot, NightAxis axis, _Spot spot, List<(Offset, Color)> dots) {
    final nap = spot.nap == null ? null : axis.stretches.firstWhere((s) => s.nap && s.start == spot.nap!.start);
    final x = plot.left + (nap == null ? axis.x(spot.at) : (nap.from + nap.to) / 2);
    canvas.drawLine(
      Offset(x, 16),
      Offset(x, nap == null ? plot.bottom : _napBox(plot, nap).top),
      Paint()
        ..color = gc.text.withValues(alpha: 0.6)
        ..strokeWidth = 1.3,
    );
    for (final (at, color) in dots) {
      paintGraphDot(canvas, at, color, back, size: 4.5);
    }
    final stage = night.stageAt(spot.at);
    canvas
      ..save()
      ..translate(plot.left, 0);
    paintGraphBubble(
      canvas,
      Size(plot.width, size.height),
      gc,
      x: x - plot.left,
      y: 0,
      value: nap != null ? t.sleepNap : (stage == null ? '' : sleepStageName(stage)),
      time: nap == null ? t.clockTime(spot.at) : '${t.clockTime(nap.start)} – ${t.clockTime(nap.end)}',
      color: nap != null ? sleepNapColor : (stage == null ? gc.textSecondary : sleepStageColor(gc, stage)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_NightPainter old) => true;
}
