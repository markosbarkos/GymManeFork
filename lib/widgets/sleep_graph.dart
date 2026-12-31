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
import 'charts.dart' show smoothPath;
import 'day_graph.dart';
import 'health_cards.dart' show healthName, healthNumber, healthUnit;
import 'ui_kit.dart';

const kSleepOrder = [SleepStage.deep, SleepStage.light, SleepStage.rem, SleepStage.awake];

const _lanes = [SleepStage.awake, SleepStage.rem, SleepStage.light, SleepStage.deep];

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
      SleepStage.deep => Color(_dark(gc) ? 0xFF4A50F0 : 0xFF2228B6),
      SleepStage.light || SleepStage.asleep => const Color(0xFF3986F6),
      SleepStage.rem => const Color(0xFF61C7FF),
      SleepStage.awake => const Color(0xFFFF763B),
    };

Color nightLineColor(GymColors gc, HealthMetric m) => switch (m) {
      HealthMetric.heartRate => Color(_dark(gc) ? 0xFFFF5959 : 0xFFE5383B),
      HealthMetric.spo2 => Color(_dark(gc) ? 0xFF09D2DF : 0xFF00A3B4),
      _ => Color(_dark(gc) ? 0xFFFFD24A : 0xFFDB9400),
    };

Color _tint(Color back, Color color, [double? by]) =>
    Color.lerp(back, color, by ?? 0.44 - 0.38 * color.computeLuminance())!;

int? nightMinutes(SleepNight? night) {
  if (night == null || fit.nightStages.isEmpty) return night?.totalMinutes;
  return night.staged ? night.minutesIn(fit.nightStages) : null;
}

String nightStageNames() => fit.nightStages.map(sleepStageName).join(' + ');

String nightLineValue(HealthMetric m, double v) {
  final unit = healthUnit(m);
  return unit.isEmpty ? healthNumber(m, v) : '${healthNumber(m, v)}${unit == '%' ? '' : ' '}$unit';
}

VitalReading? _near(HealthMetric m, List<VitalReading> all, DateTime at) =>
    nearestReading(all, at, within: Duration(minutes: m == HealthMetric.heartRate ? 15 : 30));

typedef NightStretch = ({DateTime start, DateTime end, double from, double to, bool nap});

class NightAxis {
  NightAxis(SleepNight night, double width, {bool naps = true}) {
    final spans = [
      if (naps)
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

typedef _Line = (HealthMetric, List<VitalReading>);
typedef _Spot = ({DateTime at, SleepSpan? nap});

List<_Line> _linesOf(SleepNight night) => [
      for (final m in kNightLines)
        if (fit.healthShown.contains(m))
          if (fit.readingsDuring(m, night.start, night.end) case final all
              when all.isNotEmpty || fit.dayRead(m, night.end) == DayRead.loading)
            (m, all),
    ];

class SleepGraph extends StatefulWidget {
  const SleepGraph({super.key, required this.night, required this.back, this.full = false});

  final SleepNight night;
  final Color back;
  final bool full;

  @override
  State<SleepGraph> createState() => _SleepGraphState();
}

class _SleepGraphState extends State<SleepGraph> with SingleTickerProviderStateMixin {
  late final _move = AnimationController(vsync: this, duration: const Duration(milliseconds: 280), value: 1);
  late List<_Line> _lines = _linesOf(_night);
  late List<double> _to = _goal;
  late List<double> _from = _to;
  final _shapes = _Shapes();
  _Spot? _spot;

  SleepNight get _night => widget.night;

  double get _side => widget.full ? 0 : 14;

  NightAxis _axis(double width) => NightAxis(_night, width - _side * 2, naps: widget.full);

  @override
  void didUpdateWidget(SleepGraph old) {
    super.didUpdateWidget(old);
    final nap = _spot?.nap;
    if (old.night.start != _night.start ||
        old.night.end != _night.end ||
        nap != null && _night.naps.every((n) => n.start != nap.start)) {
      _spot = null;
    }
    _lines = _linesOf(_night);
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

  List<double> get _goal {
    final picked = fit.nightStages;
    return [
      for (final s in _lanes) picked.isEmpty || picked.contains(s) ? 1 : 0,
      for (final m in kNightLines) m == fit.nightLine && _lines.any((l) => l.$1 == m) ? 1 : 0,
    ];
  }

  List<double> get _look {
    final p = Curves.easeInOut.transform(_move.value);
    return [for (var i = 0; i < _to.length; i++) ui.lerpDouble(_from[i], _to[i], p)!];
  }

  bool _again(double x, double width) {
    final spot = _spot;
    if (spot == null) return false;
    final axis = _axis(width), at = x - _side;
    final here = spot.nap == null ? (axis.x(spot.at) - at).abs() <= 12 : axis.at(at).$1.start == spot.nap!.start;
    if (here) setState(() => _spot = null);
    return here;
  }

  bool _touch(double x, double width) {
    final (part, at) = _axis(width).at(x - _side);
    final before = _spot;
    final spot = part.nap ? (at: part.start, nap: (start: part.start, end: part.end)) : (at: at, nap: null);
    if (spot == before) return false;
    setState(() => _spot = spot);
    if (before == null || before.nap != spot.nap || _night.stageAt(before.at) != _night.stageAt(spot.at)) return true;
    return _lines.any((l) => l.$1 == fit.nightLine && _near(l.$1, l.$2, before.at) != _near(l.$1, l.$2, spot.at));
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Ltr(
      child: GraphTouch(
        onTouch: _touch,
        onAgain: _again,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _move,
            builder: (context, _) {
              final look = _look;
              final graph = CustomPaint(
                size: Size.infinite,
                painter: _NightPainter(
                  night: _night,
                  lines: _lines,
                  look: look,
                  spot: _spot,
                  shapes: _shapes,
                  gc: gc,
                  back: widget.back,
                  side: _side,
                  full: widget.full,
                ),
              );
              return widget.full ? graph : SizedBox(height: _NightPainter.height(look), child: graph);
            },
          ),
        ),
      ),
    );
  }
}

class NightPicks extends StatelessWidget {
  const NightPicks({super.key, required this.night, this.inOne = false});

  final SleepNight night;
  final bool inOne;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final picked = fit.nightStages;
    final stages = [
      for (final s in kSleepOrder)
        _Pick(
          name: sleepStageName(s),
          value: sleepTime(night.minutesOf(s)),
          color: sleepStageColor(gc, s),
          on: picked.contains(s),
          faded: picked.isNotEmpty,
          onTap: () => fit.pickNightStage(s),
        ),
    ];
    final lines = [
      for (final (m, _) in _linesOf(night))
        _Pick(
          name: m == HealthMetric.spo2 ? t.healthOxygen : healthName(m),
          icon: switch (m) {
            HealthMetric.heartRate => PhosphorIconsFill.heartbeat,
            HealthMetric.spo2 => PhosphorIconsFill.drop,
            _ => PhosphorIconsFill.smileyNervous,
          },
          color: nightLineColor(gc, m),
          on: m == fit.nightLine,
          onTap: () => fit.pickNightLine(m),
        ),
    ];
    if (inOne) return Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [...stages, ...lines]);
    return Column(spacing: 8, children: [
      Row(spacing: 8, children: [for (final s in stages) Expanded(child: s)]),
      if (lines.isNotEmpty)
        Row(spacing: 8, children: [for (final (i, l) in lines.indexed) Expanded(flex: i == 0 ? 5 : 4, child: l)]),
    ]);
  }
}

class _Pick extends StatelessWidget {
  const _Pick({
    required this.name,
    required this.color,
    required this.on,
    required this.onTap,
    this.value,
    this.icon,
    this.faded = false,
  });

  final String name;
  final String? value;
  final IconData? icon;
  final Color color;
  final bool on;
  final bool faded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    const motion = Duration(milliseconds: 200);
    final ink = on
        ? gc.text
        : icon != null
            ? Color.lerp(gc.textSecondary, gc.text, 0.4)!
            : faded
                ? gc.textSecondary
                : gc.text;
    return Semantics(
      button: true,
      selected: on,
      label: [name, ?value].join(' '),
      child: Pressable(
        scale: 0.95,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: ExcludeSemantics(
          child: AnimatedContainer(
            duration: motion,
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? _tint(gc.bgRaised, color, icon == null ? null : 0.24) : gc.bgRaised2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: on ? 1 : 0), width: 1.5),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, spacing: icon == null ? 8 : 7, children: [
                if (icon == null)
                  AnimatedOpacity(
                    duration: motion,
                    opacity: faded && !on ? 0.45 : 1,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
                    ),
                  )
                else
                  Icon(icon, size: 19, color: color),
                AnimatedDefaultTextStyle(
                  duration: motion,
                  style: AppTheme.f(14.5, weight: FontWeight.w700, color: ink),
                  child: Text(name, maxLines: 1),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Rows {
  _Rows(double height) : thick = ((height - 10) * 8 / 53).clamp(1.0, 36.0) {
    _pitch = (height - 10 - thick) / 3;
  }

  final double thick;
  late final double _pitch;

  double top(int lane) => 4 + _pitch * lane;

  double bottom(int lane) => top(lane) + thick;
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
typedef _Step = ({double from, double to, double at});
typedef _Fill = ({int high, int low, Path path});

class _Fills {
  final _of = <(int, int), Path>{};

  void add(int high, int low, Rect box) => (_of[(high, low)] ??= Path()).addRect(box);

  Iterable<_Fill> get all => _of.entries.map((e) => (high: e.key.$1, low: e.key.$2, path: e.value));
}

class _Ribbon {
  _Ribbon(List<_Part> parts, _Rows rows) {
    final start = parts.first.from, end = math.max(parts.last.to, start + 4);
    final left = [for (final p in parts.skip(1)) math.max(start, p.from - _half)];
    final right = [for (final p in parts.skip(1)) math.min(end, p.from + _half)];
    final pieces = [
      for (var i = 0; i < left.length; i++)
        Rect.fromLTRB(left[i], rows.top(math.min(parts[i].lane, parts[i + 1].lane)), right[i],
            rows.bottom(math.max(parts[i].lane, parts[i + 1].lane))),
    ];
    for (final (i, p) in parts.indexed) {
      final box = Rect.fromLTRB(
          i == 0 ? start : left[i - 1], rows.top(p.lane), i == left.length ? end : right[i], rows.bottom(p.lane));
      pieces.add(box);
      blocks.add((box: RRect.fromRectAndRadius(box, Radius.circular(math.min(_outer, box.width / 2))), lane: p.lane));
    }
    outline = _outline(pieces);
    over = _overOf(parts, rows, left, right);
  }

  static const _half = 2.0, _slit = 5.0, _outer = 8.0, _inner = 6.0;

  final blocks = <({RRect box, int lane})>[];
  late final Path outline;
  late final List<_Fill> over;

  List<_Fill> _overOf(List<_Part> parts, _Rows rows, List<double> left, List<double> right) {
    final steps = [
      for (var i = 0; i < left.length; i++)
        (
          from: left[i],
          to: right[i],
          high: math.min(parts[i].lane, parts[i + 1].lane),
          low: math.max(parts[i].lane, parts[i + 1].lane),
        ),
    ];
    if (steps.every((s) => s.low - s.high < 2)) return const [];
    final links = _Fills(), rests = _Fills();
    for (var strip = 1; strip < 2 * _lanes.length - 2; strip++) {
      final lane = strip ~/ 2, gap = strip.isOdd;
      final top = gap ? rows.bottom(lane) - 1 : rows.top(lane), bottom = gap ? rows.top(lane + 1) + 1 : rows.bottom(lane);
      final spread = gap ? _inner : 0.0, reach = gap ? _inner * 2 : _slit;
      final here = [for (final s in steps) if (s.high * 2 < strip && strip < s.low * 2) s];
      for (final (i, s) in here.indexed) {
        if (s.low - s.high < 2) continue;
        final before = i == 0 ? null : here[i - 1].to, after = i == here.length - 1 ? null : here[i + 1].from;
        links.add(
          s.high,
          s.low,
          Rect.fromLTRB(
            before != null && s.from - before < reach ? (before + s.from) / 2 : s.from - spread,
            top,
            after != null && after - s.to < reach ? (s.to + after) / 2 : s.to + spread,
            bottom,
          ),
        );
      }
    }
    for (final b in blocks) {
      rests.add(b.lane, b.lane, b.box.outerRect);
    }
    for (final (i, p) in parts.indexed) {
      final next = parts.indexWhere((n) => n.lane == p.lane, i + 1);
      if (next < 0) continue;
      final from = blocks[i].box.right, to = blocks[next].box.left;
      var at = from, open = to <= from;
      for (final s in steps.sublist(i, next).where((s) => s.high < p.lane && p.lane < s.low)) {
        open |= s.from - at >= _slit;
        at = math.max(at, s.to);
      }
      if (open || to - at >= _slit) continue;
      rests.add(p.lane, p.lane, Rect.fromLTRB(from - 1, rows.top(p.lane), to + 1, rows.bottom(p.lane)));
    }
    return [...links.all, ...rests.all];
  }

  static List<_Ribbon> of(SleepNight night, NightAxis axis, _Rows rows) {
    final runs = <List<_Part>>[];
    DateTime? last;
    for (final p in night.parts) {
      final lane = _lanes.indexOf(p.stage == SleepStage.asleep ? SleepStage.light : p.stage);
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
    return [for (final run in runs) _Ribbon(run, rows)];
  }

  static Path _outline(List<Rect> pieces) {
    final edges = {for (final p in pieces) ...[p.left, p.right]}.toList()..sort();
    final up = <_Step>[], down = <_Step>[];
    void step(List<_Step> line, double from, double to, double at) {
      final last = line.lastOrNull;
      if (last?.at == at) line.removeLast();
      line.add((from: last?.at == at ? last!.from : from, to: to, at: at));
    }

    for (var i = 1; i < edges.length; i++) {
      final middle = (edges[i - 1] + edges[i]) / 2;
      final over = pieces.where((p) => p.left <= middle && middle <= p.right);
      if (over.isEmpty) continue;
      step(up, edges[i - 1], edges[i], -over.map((p) => p.top).reduce(math.min));
      step(down, edges[i - 1], edges[i], over.map((p) => p.bottom).reduce(math.max));
    }
    if (up.isEmpty) return Path();
    return _rounded([
      for (final s in _closed(up)) ...[Offset(s.from, -s.at), Offset(s.to, -s.at)],
      for (final s in _closed(down).reversed) ...[Offset(s.to, s.at), Offset(s.from, s.at)],
    ]);
  }

  static List<_Step> _closed(List<_Step> line) {
    for (var i = 1; i < line.length - 1;) {
      final a = line[i - 1], b = line[i], c = line[i + 1];
      if (b.to - b.from >= _slit || b.at >= a.at || b.at >= c.at) {
        i++;
        continue;
      }
      line.replaceRange(i - 1, i + 2, [
        if (a.at == c.at)
          (from: a.from, to: c.to, at: a.at)
        else if (a.at < c.at) ...[
          (from: a.from, to: b.to, at: a.at),
          c,
        ] else ...[
          a,
          (from: b.from, to: c.to, at: c.at),
        ],
      ]);
      i = math.max(1, i - 1);
    }
    return line;
  }

  static Path _rounded(List<Offset> points) {
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final at = points[i];
      final before = points[(i - 1 + points.length) % points.length] - at;
      final after = points[(i + 1) % points.length] - at;
      final widest = before.dx * after.dy - before.dy * after.dx > 0 ? _inner : _outer;
      final r = math.min(widest, math.min(before.distance, after.distance) / 2);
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
    required this.side,
    required this.full,
  });

  final SleepNight night;
  final List<_Line> lines;
  final List<double> look;
  final _Spot? spot;
  final _Shapes shapes;
  final GymColors gc;
  final Color back;
  final double side;
  final bool full;

  static const _above = 40.0, _below = 26.0, _stageTall = 222.0, _lineTall = 104.0;
  static const _gap = Duration(minutes: 75);

  static double _open(List<double> look) => math.min(1, look.skip(_lanes.length).fold(0.0, (a, b) => a + b));

  static double height(List<double> look) => _above + _stageTall + _lineTall * _open(look) + _below;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width - side * 2, tall = size.height - _above - _below;
    if (width <= 0 || tall <= 0 || !night.end.isAfter(night.start)) return;
    final under = full ? tall * 0.36 : _lineTall;
    final stages = Size(width, full ? tall - under * _open(look) : _stageTall);
    final axis = NightAxis(night, width, naps: full);
    canvas
      ..save()
      ..translate(side, _above);
    _drawStages(canvas, stages, axis);
    final marks = _drawLines(canvas, Rect.fromLTWH(0, stages.height, width, under), tall, axis);
    _drawTimes(canvas, axis, width, tall + 8);
    if (spot case final spot?) _drawSpot(canvas, Size(width, tall), stages.height, axis, spot, marks);
    canvas.restore();
  }

  void _drawStages(Canvas canvas, Size box, NightAxis axis) {
    final rows = _Rows(box.height);
    final picked = 1 - look.take(_lanes.length).reduce(math.min);
    final colors = [for (final s in _lanes) sleepStageColor(gc, s)];
    Color soft(Color c) => Color.lerp(back, c, 1 - 0.8 * picked)!;
    final own = [for (final c in colors) soft(c)];
    final edges = [for (var i = 0; i < _lanes.length; i++) ...[rows.top(i), rows.bottom(i)]].sublist(1, 7);
    final byHeight = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, edges.first),
        Offset(0, edges.last),
        [for (final c in own) ...[c, c]].sublist(1, 7),
        [for (final y in edges) (y - edges.first) / (edges.last - edges.first)],
      );
    Paint between(int high, int low) => Paint()
      ..blendMode = BlendMode.srcATop
      ..shader = ui.Gradient.linear(Offset(0, rows.bottom(high)), Offset(0, rows.top(low)), [own[high], own[low]]);
    for (final s in axis.stretches.where((s) => s.nap)) {
      canvas.drawRRect(_napBox(rows, s), Paint()..color = soft(Color.lerp(back, sleepNapColor, 0.6)!));
    }
    final ribbons = shapes.at(night, box, () => _Ribbon.of(night, axis, rows));
    for (final r in ribbons) {
      if (r.over.isEmpty) {
        canvas.drawPath(r.outline, byHeight);
        continue;
      }
      canvas
        ..saveLayer(r.outline.getBounds().inflate(1), Paint())
        ..drawPath(r.outline, byHeight);
      for (final f in r.over) {
        canvas.drawPath(
          f.path,
          f.high == f.low
              ? (Paint()
                ..blendMode = BlendMode.srcATop
                ..color = own[f.high])
              : between(f.high, f.low),
        );
      }
      canvas.restore();
    }
    if (picked <= 0) return;
    for (final b in ribbons.expand((r) => r.blocks)) {
      if (look[b.lane] > 0) canvas.drawRRect(b.box, Paint()..color = colors[b.lane].withValues(alpha: look[b.lane]));
    }
  }

  RRect _napBox(_Rows rows, NightStretch s) =>
      RRect.fromLTRBR(s.from, rows.top(1), math.max(s.to, s.from + 4), rows.bottom(3), const Radius.circular(8));

  List<_Mark> _drawLines(Canvas canvas, Rect box, double end, NightAxis axis) {
    final marks = <_Mark>[];
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(-side, 0, box.width + side, end));
    for (final (metric, all) in lines) {
      final show = look[_lanes.length + kNightLines.indexOf(metric)];
      if (show <= 0 || all.isEmpty) continue;
      final color = nightLineColor(gc, metric).withValues(alpha: show);
      final curve = _Curve(metric, all, axis, night, top: box.top + math.min(30, box.height * 0.29), low: box.bottom - 24);
      for (final run in curve.runs) {
        if (run.length == 1) {
          canvas.drawCircle(run.single, 2.4, Paint()..color = color);
          continue;
        }
        final line = smoothPath(run);
        canvas
          ..drawPath(
            Path.from(line)
              ..lineTo(run.last.dx, box.bottom)
              ..lineTo(run.first.dx, box.bottom)
              ..close(),
            Paint()
              ..shader = ui.Gradient.linear(
                Offset(0, box.top + 28),
                Offset(0, box.bottom),
                [color.withValues(alpha: 0.3 * show), color.withValues(alpha: 0)],
              ),
          )
          ..drawPath(
            line,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );
      }
      final at = spot?.nap == null ? spot?.at : null;
      _drawEnds(canvas, curve, box.width, color, at == null ? null : axis.x(at));
      if (at == null || metric != fit.nightLine) continue;
      if (_near(metric, all, at) case final near?) {
        marks.add((at: curve.on(axis.x(at)) ?? curve.place(near), color: color, text: nightLineValue(metric, near.value)));
      }
    }
    canvas.restore();
    return marks;
  }

  void _drawEnds(Canvas canvas, _Curve curve, double width, Color color, double? touched) {
    final style = AppTheme.f(13, weight: FontWeight.w800, color: color);
    void write(TextPainter tag, double x, double y) {
      final double left = x.clamp(0.0, math.max(0.0, width - tag.width));
      if (touched != null && touched > left - 5 && touched < left + tag.width + 5) return;
      tag.paint(canvas, Offset(left, y));
    }

    final high = curve.place(curve.most), low = curve.place(curve.least);
    final tag = graphText(nightLineValue(curve.metric, curve.most.value), style);
    final beside = [
      Rect.fromLTWH(high.dx + 9, high.dy - tag.height / 2, tag.width, tag.height),
      Rect.fromLTWH(high.dx - 9 - tag.width, high.dy - tag.height / 2, tag.width, tag.height),
    ].where((r) => r.left >= 0 && r.right <= width && !curve.crosses(r)).firstOrNull;
    canvas.drawCircle(high, 3.6, Paint()..color = color);
    write(tag, beside?.left ?? high.dx - tag.width / 2, beside?.top ?? high.dy - tag.height - 7);
    if (curve.most.value == curve.least.value) return;
    final under = graphText(healthNumber(curve.metric, curve.least.value), style);
    canvas.drawCircle(low, 3.6, Paint()..color = color);
    write(under, low.dx - under.width / 2, low.dy + 6);
  }

  void _drawTimes(Canvas canvas, NightAxis axis, double width, double y) {
    final style = AppTheme.f(13, weight: FontWeight.w700, color: gc.textSecondary);
    final taken = <(double, double)>[];
    void put(String text, double Function(double wide) x) {
      final tag = graphText(text, style);
      final double from = x(tag.width).clamp(0.0, math.max(0.0, width - tag.width));
      final to = from + tag.width;
      if (taken.any((s) => from < s.$2 + 8 && to > s.$1 - 8)) return;
      taken.add((from, to));
      tag.paint(canvas, Offset(from, y));
    }

    put(t.clockTime(night.start), (_) => axis.main.from);
    put(t.clockTime(night.end), (wide) => axis.main.to - wide);
    for (final s in axis.stretches.where((s) => s.nap)) {
      put(t.sleepNap, (wide) => (s.from + s.to - wide) / 2);
    }
  }

  void _drawSpot(Canvas canvas, Size box, double stages, NightAxis axis, _Spot spot, List<_Mark> marks) {
    final nap = spot.nap == null ? null : axis.stretches.firstWhere((s) => s.nap && s.start == spot.nap!.start);
    final x = nap == null ? axis.x(spot.at) : (nap.from + nap.to) / 2;
    canvas.drawRRect(
      RRect.fromLTRBR(x - 1, 0, x + 1, nap == null ? box.height : _Rows(stages).top(1), const Radius.circular(1)),
      Paint()..color = gc.text.withValues(alpha: 0.85),
    );
    for (final m in marks) {
      canvas
        ..drawCircle(m.at, 6.5, Paint()..color = back)
        ..drawCircle(
          m.at,
          6.5,
          Paint()
            ..color = m.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
    }
    final stage = nap == null ? night.stageAt(spot.at) : null;
    final color = nap != null ? sleepNapColor : (stage == null ? gc.textSecondary : sleepStageColor(gc, stage));
    final words = [
      for (final (text, weight, ink) in [
        (nap != null ? t.sleepNap : (stage == null ? '' : sleepStageName(stage)), FontWeight.w800, gc.text),
        (
          nap == null ? t.clockTime(spot.at) : '${t.clockTime(nap.start)} – ${t.clockTime(nap.end)}',
          FontWeight.w600,
          Color.lerp(gc.textSecondary, gc.text, 0.7)!,
        ),
        for (final m in marks) (m.text, FontWeight.w800, m.color),
      ])
        if (text.isNotEmpty) graphText(text, AppTheme.f(14, weight: weight, color: ink)),
    ];
    final wide = words.fold(30.0 + 8 * (words.length - 1), (sum, w) => sum + w.width);
    var at = wide >= box.width ? (box.width - wide) / 2 : (x - wide / 2).clamp(0.0, box.width - wide);
    canvas.drawRRect(
      RRect.fromLTRBR(at, -38, at + wide, -6, const Radius.circular(16)),
      Paint()..color = _tint(back, color),
    );
    at += 15;
    for (final w in words) {
      w.paint(canvas, Offset(at, -22 - w.height / 2));
      at += w.width + 8;
    }
  }

  @override
  bool shouldRepaint(_NightPainter old) => true;
}

typedef _Mark = ({Offset at, Color color, String text});

class _Curve {
  _Curve(this.metric, List<VitalReading> all, this._axis, SleepNight night, {required double top, required double low})
      : most = all.reduce((a, b) => b.value > a.value ? b : a),
        least = all.reduce((a, b) => b.value < a.value ? b : a) {
    final range = most.value - least.value;
    final span = math.max(range, metric == HealthMetric.spo2 ? 4.0 : 12.0);
    _scale = (low - top) / span;
    _base = low + (least.value - (span - range) / 2) * _scale;
    final mean = all.fold(0.0, (sum, r) => sum + r.value) / all.length;
    final each = math.max(180, night.end.difference(night.start).inSeconds / 80);
    for (final run in readingRuns(all, _NightPainter._gap)) {
      final kept = <VitalReading>[];
      var slot = -1;
      for (final r in run) {
        final now = r.at.difference(night.start).inSeconds ~/ each;
        final last = now == slot ? kept.last : null;
        slot = now;
        if (last == null || _end(last) && _end(r)) {
          kept.add(r);
        } else if (_end(r) || !_end(last) && (r.value - mean).abs() > (last.value - mean).abs()) {
          kept.last = r;
        }
      }
      final spots = [for (final r in kept) place(r)];
      runs.add([
        for (final (i, p) in spots.indexed)
          i == 0 || i == spots.length - 1 || _end(kept[i])
              ? p
              : Offset(p.dx, (spots[i - 1].dy + p.dy * 6 + spots[i + 1].dy) / 8),
      ]);
    }
  }

  final HealthMetric metric;
  final VitalReading most;
  final VitalReading least;
  final NightAxis _axis;
  final runs = <List<Offset>>[];
  late final double _scale, _base;

  bool _end(VitalReading r) => r == most || r == least;

  Offset place(VitalReading r) => Offset(_axis.x(r.at), _base - r.value * _scale);

  double? _between(double x) {
    for (final run in runs) {
      for (var i = 1; i < run.length; i++) {
        final a = run[i - 1], b = run[i];
        if (x >= a.dx && x <= b.dx) return b.dx <= a.dx ? a.dy : a.dy + (b.dy - a.dy) * (x - a.dx) / (b.dx - a.dx);
      }
    }
    return null;
  }

  bool crosses(Rect box) {
    for (var x = box.left; x <= box.right; x += 2) {
      final y = _between(x);
      if (y != null && y > box.top - 2 && y < box.bottom + 2) return true;
    }
    return false;
  }

  Offset? on(double x) {
    for (final run in runs) {
      if (run.length < 2 || x < run.first.dx || x > run.last.dx) continue;
      for (final m in smoothPath(run).computeMetrics()) {
        var from = 0.0, to = m.length;
        for (var i = 0; i < 24; i++) {
          final middle = (from + to) / 2;
          (m.getTangentForOffset(middle)?.position.dx ?? x) < x ? from = middle : to = middle;
        }
        final y = m.getTangentForOffset(to)?.position.dy;
        return y == null ? null : Offset(x, y);
      }
    }
    return null;
  }
}
