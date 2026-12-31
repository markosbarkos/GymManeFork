import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../figure/figure_data.dart';
import '../figure/figure_engine.dart';

class Figures {
  Figures._(this.body, this.moves);

  final FigureBody body;
  final FigureMoves moves;
  final _read = <String, FigureMotion>{};

  static Figures? _ready;
  static Future<Figures>? _coming;

  static Figures? get ready => _ready;

  static Future<Figures> load() {
    final now = _ready;
    if (now != null) return SynchronousFuture(now);
    return _coming ??= _open();
  }

  static Future<Figures> _open() async {
    try {
      final files = [
        for (final name in const ['body', 'gear', 'moves']) await rootBundle.load('assets/figure/$name.bin'),
      ];
      final body = FigureBody.read(files[0]);
      return _ready = Figures._(body, FigureMoves.read(files[2], body.joints, FigureGear.read(files[1])));
    } finally {
      _coming = null;
    }
  }

  FigureMotion? motion(String slug) {
    final hit = _read.remove(slug) ?? moves.read(slug);
    if (hit == null) return null;
    _read[slug] = hit;
    if (_read.length > _keep) _read.remove(_read.keys.first);
    return hit;
  }

  static const _keep = 48;
}

double cyclePhase(FigureMode mode, double turns, [double lift = 0]) {
  if (mode == FigureMode.loop) return turns - turns.floorToDouble();
  final angle = 2 * math.pi * turns;
  return (1 - math.cos(angle + lift * (1 - math.cos(angle)))) / 2;
}

class FigureView {
  FigureView(Figures figures) : _engine = FigureEngine(figures.body);

  static const _detail = 440.0;

  final FigureEngine _engine;
  final _watch = Stopwatch();
  Int32List _shades = Int32List(0);
  double? _was;
  double _cost = 0;
  int _drawn = 0, _every = 1, _waited = 0;

  bool turn(double refreshRate, {bool slow = false}) {
    final budget = 1000 / (refreshRate > 0 ? refreshRate : 60), need = _cost * 1.6;
    if (need > _every * budget && _every < 4) {
      _every++;
    } else if (_every > 1 && need < (_every - 1) * budget * 0.7) {
      _every--;
    }
    if (++_waited < math.max(_every, slow ? refreshRate ~/ 30 : 1)) return false;
    _waited = 0;
    return true;
  }

  void paint(
    Canvas canvas,
    Size size,
    FigureMotion motion,
    double phase,
    Color color, {
    double pad = 0.07,
    double dpr = 1,
    double? at,
    bool still = false,
    bool mirrored = false,
  }) {
    _watch
      ..reset()
      ..start();
    final side = size.shortestSide, frame = still ? motion.stillFrame : motion.frame;
    if (side <= 0 || frame.wide <= 0 || frame.high <= 0) return;
    final edge = side * pad * 2;
    final fit = math.min((size.width - edge) / frame.wide, (size.height - edge) / frame.high);
    final scale = math.min(fit, side * 0.56) * motion.size, line = math.max(0.6 / dpr, side * 0.0041);
    if (scale <= 0) return;
    final was = _was, since = at == null || was == null || at <= was ? 0.0 : at - was;
    _was = at;
    final w = frame.wide * scale + line * 16, h = frame.high * scale + line * 16;
    _engine.draw(
      motion,
      phase,
      width: w,
      height: h,
      scale: scale,
      centerX: frame.middleX,
      centerY: frame.middleY,
      line: line,
      feather: 1 / dpr,
      detail: math.min(_detail, math.max(w, h) * dpr),
      fine: side * dpr >= 300,
      since: since,
    );
    final lines = _engine.out;
    if (lines.corners == 0) return;
    final n = lines.points, ink = lines.ink, rgb = color.toARGB32() & 0xFFFFFF;
    if (_shades.length < n) _shades = Int32List(n + 2048);
    for (var i = 0; i < n; i++) {
      _shades[i] = ink[i] << 24 | rgb;
    }
    final shape = ui.Vertices.raw(
      ui.VertexMode.triangles,
      Float32List.sublistView(lines.xy, 0, n * 2),
      colors: Int32List.sublistView(_shades, 0, n),
      indices: Uint16List.sublistView(lines.index, 0, lines.corners),
    );
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    if (mirrored) canvas.scale(-1, 1);
    canvas.translate(-w / 2, -h / 2);
    canvas.drawVertices(shape, BlendMode.dst, Paint());
    canvas.restore();
    shape.dispose();
    if (++_drawn > 3) _cost += (_watch.elapsedMicroseconds / 1000 - _cost) * 0.1;
  }
}
