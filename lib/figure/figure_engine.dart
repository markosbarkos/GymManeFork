import 'dart:math' as math;
import 'dart:typed_data';

import 'figure_data.dart';

const double _far = -1e9, _distance = 7, _bold = 2;

double _ease(double a, double b, double x) {
  final t = (x - a) / (b - a);
  if (t <= 0) return 0;
  if (t >= 1) return 1;
  return t * t * (3 - 2 * t);
}

class FigureLines {
  final Float32List xy = Float32List(1 << 17);
  final Uint8List ink = Uint8List(1 << 16);
  final Uint16List index = Uint16List(300000);
  int points = 0, corners = 0;
}

class _Trail {
  static const _cell = 0.03, _far2 = 0.012 * 0.012;
  final x = Float32List(8192), y = Float32List(8192), z = Float32List(8192), ink = Float32List(8192);
  final hand = Float32List(8192);
  final joined = Uint8List(8192);
  final _head = Int32List(1024), _next = Int32List(8192);
  int count = 0;
  double seen = 0, held = 0;

  static int _key(double a, double b) =>
      ((a / _cell).floor() * 73856093 ^ (b / _cell).floor() * 19349663) & 1023;

  void clear() {
    count = 0;
    _head.fillRange(0, 1024, -1);
  }

  void add(double px, double py, double pz, double v, double h, bool on, int a, int b) {
    if (count >= 8192) return;
    final i = count++;
    x[i] = px;
    y[i] = py;
    z[i] = pz;
    ink[i] = v;
    hand[i] = h;
    joined[i] = on ? 1 : 0;
    final j = on ? i - 1 : i;
    double at(int axis, int k) => axis == 0
        ? x[k]
        : axis == 1
        ? y[k]
        : z[k];
    final key = _key((at(a, i) + at(a, j)) / 2, (at(b, i) + at(b, j)) / 2);
    _next[i] = _head[key];
    _head[key] = i;
  }

  bool find(double px, double py, double pz, int a, int b) {
    final pa = a == 0
            ? px
            : a == 1
            ? py
            : pz,
        pb = b == 0
            ? px
            : b == 1
            ? py
            : pz;
    var best = _far2;
    var hit = false;
    for (var u = -1; u < 2; u++) {
      for (var v = -1; v < 2; v++) {
        for (var i = _head[_key(pa + u * _cell, pb + v * _cell)]; i >= 0; i = _next[i]) {
          final j = joined[i] == 1 ? i - 1 : i;
          final dx = x[i] - x[j], dy = y[i] - y[j], dz = z[i] - z[j], l = dx * dx + dy * dy + dz * dz;
          var t = l < 1e-12 ? 0.0 : ((px - x[j]) * dx + (py - y[j]) * dy + (pz - z[j]) * dz) / l;
          t = t < 0 ? 0 : (t > 1 ? 1 : t);
          final ex = px - x[j] - dx * t, ey = py - y[j] - dy * t, ez = pz - z[j] - dz * t;
          final d = ex * ex + ey * ey + ez * ez;
          if (d >= best) continue;
          best = d;
          hit = true;
          seen = ink[j] + (ink[i] - ink[j]) * t;
          held = hand[j] + (hand[i] - hand[j]) * t;
        }
      }
    }
    return hit;
  }
}

class _Shape {
  _Shape(this.mesh)
    : view = Float32List(mesh.points.length),
      normal = Float32List(mesh.points.length),
      screen = Float32List(mesh.points.length);
  final FigureMesh mesh;
  final Float32List view, normal, screen;
  final turn = Float64List(9), move = Float64List(3);
  late final Float32List ripe = Float32List(
    [for (final l in mesh.lines) l.points.length ~/ 3].fold(0, (a, b) => a + b),
  );
  int who = 0, from = 0, to = 0, firstMark = 0, lastMark = 0;
  late final Float64List kept = Float64List(ripe.length * 8);
  late final Int32List steps = _measureSteps(), first = _firstSteps();
  late final Float32List calm = Float32List(first.last);
  late final Uint8List live = Uint8List(mesh.lines.length);
  late final Int32List age = Int32List(mesh.count);
  late final Float32List ink = Float32List(mesh.count),
      bold = Float32List(mesh.count),
      sum = Float32List(mesh.count),
      nextInk = Float32List(mesh.count),
      nextBold = Float32List(mesh.count),
      free = Float32List(mesh.count),
      nextFree = Float32List(mesh.count),
      tip = Float32List(mesh.count);
  late _Trail trail = _Trail(), was = _Trail();
  late final (int, int) broad = _broad();
  bool loose = false;
  int stamp = -9;

  (int, int) _broad() {
    if (loose) return (0, 1);
    final p = mesh.points, size = Float64List(3);
    for (var a = 0; a < 3; a++) {
      var lo = 1e9, hi = -1e9;
      for (var i = a; i < p.length; i += 3) {
        if (p[i] < lo) lo = p[i];
        if (p[i] > hi) hi = p[i];
      }
      size[a] = hi - lo;
    }
    final least = size[0] < size[1] ? (size[0] < size[2] ? 0 : 2) : (size[1] < size[2] ? 1 : 2);
    return least == 0 ? (1, 2) : (least == 1 ? (0, 2) : (0, 1));
  }

  Int32List _measureSteps() {
    final to = Int32List(ripe.length);
    var at = 0;
    for (final l in mesh.lines) {
      final p = l.points;
      for (var o = 0; o < p.length; o += 3, at++) {
        if (o == 0) continue;
        final x = p[o] - p[o - 3], y = p[o + 1] - p[o - 2], z = p[o + 2] - p[o - 1];
        to[at] = to[at - 1] + (math.sqrt(x * x + y * y + z * z) / 0.03).round().clamp(1, 60);
      }
    }
    return to;
  }

  Int32List _firstSteps() {
    final to = Int32List(mesh.lines.length + 1);
    var at = 0;
    for (var i = 0; i < mesh.lines.length; i++) {
      at += mesh.lines[i].points.length ~/ 3;
      to[i + 1] = to[i] + (at > 0 ? steps[at - 1] : 0) + 1;
    }
    return to;
  }
}

class FigureEngine {
  FigureEngine(this.body)
    : _turn = Float64List(body.joints * 4),
      _place = Float64List(body.joints * 3),
      _mat = Float64List(body.joints * 9),
      _shift = Float64List(body.joints * 3),
      _skin = _Shape(body.mesh);

  final FigureBody body;
  final Float64List _turn, _place, _mat, _shift;
  final _Shape _skin;
  final out = FigureLines();

  Float32List _depth = Float32List(0);
  Int32List _cell = Int32List(0);
  Uint8List _own = Uint8List(0);
  final _mark = Float32List(30000 * 6);
  final _owner = Int32List(30000), _endA = Int32List(30000), _endB = Int32List(30000);
  int _dw = 0, _dh = 0, _base = 1, _marks = 0, _who = 0, _rule = 0;
  double _q = 1, _k = 1, _ox = 0, _oy = 0, _line = 1, _feather = 1, _perPixel = 0.004;

  final _x = Float64List(9000), _y = Float64List(9000), _w = Float64List(9000);
  final _sx = Float64List(9000), _sy = Float64List(9000), _sw = Float64List(9000);
  final _cx = Float64List(9), _cam = Float64List(9), _four = Float64List(4);
  final _index = Int32List(4);
  Float32List _facing = Float32List(0);
  Int32List _hit = Int32List(0);
  final _cross = Float64List(12000 * 8);
  final _link = Int32List(12000 * 2), _ends = Int32List(12000 * 2);
  final _seen = Uint8List(12000);
  final _inkOf = Float64List(12000),
      _boldOf = Float64List(12000),
      _wasInk = Float64List(12000),
      _wasBold = Float64List(12000),
      _roomOf = Float64List(12000),
      _wasRoom = Float64List(12000),
      _tipOf = Float64List(12000),
      _wasTip = Float64List(12000),
      _openOf = Float64List(12000),
      _cutOf = Float64List(12000),
      _underOf = Float64List(12000),
      _gripOf = Float64List(12000),
      _sideX = Float64List(12000),
      _sideY = Float64List(12000);
  late final Float32List _ripe = Float32List(
    [for (final f in body.strokes) f.width.length].fold(0, (a, b) => a + b),
  );
  final _full = Float32List(400);
  int _frame = 0;
  double _blend = 1, _fall = 1, _slow = 1, _hold = 1, _since = 0;
  final _px = Float64List(400),
      _py = Float64List(400),
      _pz = Float64List(400),
      _pf = Float64List(400),
      _pw = Float64List(400),
      _pl = Float64List(400),
      _awayX = Float64List(400),
      _awayY = Float64List(400);
  final _free = Float64List(9000);
  final _spot = Float64List(9000);
  double _give = 1, _least = 0.24, _bit = 0;
  double _dirX = 0, _dirY = 0, _wide = 1;

  void draw(
    FigureMotion m,
    double phase, {
    required double width,
    required double height,
    required double scale,
    required double centerX,
    required double centerY,
    required double line,
    double feather = 1,
    double detail = 440,
    bool fine = true,
    double since = 0,
  }) {
    out
      ..points = 0
      ..corners = 0;
    _k = scale;
    _ox = width / 2 - centerX * scale;
    _oy = height / 2 - centerY * scale;
    _line = line;
    _feather = feather;
    _q = detail / math.max(width, height);
    _perPixel = 1 / (scale * _q);
    _dw = (width * _q).ceil();
    _dh = (height * _q).ceil();
    if (_depth.length != _dw * _dh) {
      _depth = Float32List(_dw * _dh);
      _own = Uint8List(_dw * _dh);
      _cell = Int32List(_dw * _dh);
      _base = 1;
      _marks = 0;
    }
    _depth.fillRange(0, _depth.length, _far);
    _own.fillRange(0, _own.length, 0);
    _base += _marks;
    _marks = 0;
    if (_base > 0x3fffffff) {
      _cell.fillRange(0, _cell.length, 0);
      _base = 1;
    }
    final same = identical(m, _last);
    _frame += since > 0 && since < 0.2 && same ? 1 : 2;
    _blend = since > 0 && since < 0.2 && same ? 1 - math.exp(-since / 0.035) : 1;
    _fall = _blend < 1 ? 1 - math.exp(-since / 0.012) : 1;
    _slow = _blend < 1 ? 1 - math.exp(-since / 0.05) : 1;
    _hold = _blend < 1 ? 1 - math.exp(-since / 0.04) : 1;
    _since = since;
    _gather(m);
    _camera(m);
    _weigh(m, phase);
    _pose(m);
    _dress();
    _raster(_skin);
    for (var i = 0; i < _parts.length; i++) {
      _setPart(m.parts[i], _parts[i]);
      _raster(_parts[i]);
    }
    var r = 0;
    for (final w in m.wires) {
      if (w.radius <= 0.010) continue;
      _setRope(w, _ropes[r]);
      _raster(_ropes[r++]);
    }
    final tiny = math.max(width, height) * 0.02;
    _bit = tiny * 0.45;
    final shapes = _shapes;
    var made = 0;
    for (var i = 0; i < shapes.length; i++) {
      _who = shapes[i].who;
      made = _find(shapes[i], made);
    }
    for (final p in _parts) {
      _who = p.who;
      _measure(p);
    }
    _rule = 0;
    for (final p in shapes) {
      _who = p.who;
      _outline(p, p.who == 1 ? tiny : tiny * 0.45);
    }
    _who = 1;
    _rule = 2;
    _strokes(fine);
    _rule = 1;
    for (final p in _parts) {
      _who = p.who;
      _edges(p);
    }
    _rule = 0;
    for (final w in m.wires) {
      if (w.radius <= 0.010) _wire(w);
    }
  }

  void _camera(FigureMotion m) {
    final y = m.yaw * math.pi / 180,
        p = m.pitch * math.pi / 180,
        cy = math.cos(y),
        sy = math.sin(y),
        cp = math.cos(p),
        sp = math.sin(p);
    _cam
      ..[0] = cy
      ..[1] = 0
      ..[2] = sy
      ..[3] = sp * sy
      ..[4] = cp
      ..[5] = -sp * cy
      ..[6] = -cp * sy
      ..[7] = sp
      ..[8] = cp * cy;
  }

  void _weigh(FigureMotion m, double phase) {
    final k = m.keys;
    double f;
    if (m.mode == FigureMode.loop) {
      final x = (phase - phase.floorToDouble()) * k, i = x.floor() % k;
      f = x - x.floorToDouble();
      _index
        ..[0] = (i + k - 1) % k
        ..[1] = i
        ..[2] = (i + 1) % k
        ..[3] = (i + 2) % k;
    } else {
      final x = phase.clamp(0.0, 1.0) * (k - 1), i = math.min(k - 2, x.floor());
      f = x - i;
      _index
        ..[0] = math.max(0, i - 1)
        ..[1] = i
        ..[2] = i + 1
        ..[3] = math.min(k - 1, i + 2);
    }
    final f2 = f * f, f3 = f2 * f;
    _four
      ..[0] = -0.5 * f + f2 - 0.5 * f3
      ..[1] = 1 - 2.5 * f2 + 1.5 * f3
      ..[2] = 0.5 * f + 2 * f2 - 1.5 * f3
      ..[3] = -0.5 * f2 + 0.5 * f3;
  }

  void _mixTurn(Float32List from, bool one) {
    if (one) {
      final l = 1 / math.sqrt(from[0] * from[0] + from[1] * from[1] + from[2] * from[2] + from[3] * from[3]);
      for (var c = 0; c < 4; c++) {
        _cx[c] = from[c] * l;
      }
      return;
    }
    final b = _index[1] * 4;
    var w = 0.0, x = 0.0, y = 0.0, z = 0.0;
    for (var i = 0; i < 4; i++) {
      final o = _index[i] * 4;
      final dot =
          from[o] * from[b] +
          from[o + 1] * from[b + 1] +
          from[o + 2] * from[b + 2] +
          from[o + 3] * from[b + 3];
      final f = dot < 0 ? -_four[i] : _four[i];
      w += from[o] * f;
      x += from[o + 1] * f;
      y += from[o + 2] * f;
      z += from[o + 3] * f;
    }
    final l = 1 / math.sqrt(w * w + x * x + y * y + z * z);
    _cx[0] = w * l;
    _cx[1] = x * l;
    _cx[2] = y * l;
    _cx[3] = z * l;
  }

  void _mixPoint(Float32List from, int step, int at) {
    if (from.length == step) {
      _cx[0] = from[at];
      _cx[1] = from[at + 1];
      _cx[2] = from[at + 2];
      return;
    }
    var x = 0.0, y = 0.0, z = 0.0;
    for (var i = 0; i < 4; i++) {
      final o = _index[i] * step + at, f = _four[i];
      x += from[o] * f;
      y += from[o + 1] * f;
      z += from[o + 2] * f;
    }
    _cx[0] = x;
    _cx[1] = y;
    _cx[2] = z;
  }

  void _matrix(Float64List to, int at, double w, double x, double y, double z) {
    final a = 1 - 2 * (y * y + z * z), b = 2 * (x * y - z * w), c = 2 * (x * z + y * w);
    final d = 2 * (x * y + z * w), e = 1 - 2 * (x * x + z * z), f = 2 * (y * z - x * w);
    final g = 2 * (x * z - y * w), h = 2 * (y * z + x * w), i = 1 - 2 * (x * x + y * y);
    final r = _cam;
    to[at] = r[0] * a + r[1] * d + r[2] * g;
    to[at + 1] = r[0] * b + r[1] * e + r[2] * h;
    to[at + 2] = r[0] * c + r[1] * f + r[2] * i;
    to[at + 3] = r[3] * a + r[4] * d + r[5] * g;
    to[at + 4] = r[3] * b + r[4] * e + r[5] * h;
    to[at + 5] = r[3] * c + r[4] * f + r[5] * i;
    to[at + 6] = r[6] * a + r[7] * d + r[8] * g;
    to[at + 7] = r[6] * b + r[7] * e + r[8] * h;
    to[at + 8] = r[6] * c + r[7] * f + r[8] * i;
  }

  void _pose(FigureMotion m) {
    final t = _turn, p = _place, off = body.offsets, rest = body.rest, par = body.parents, r = _cam;
    _mixTurn(m.root, m.root.length == 4);
    for (var c = 0; c < 4; c++) {
      t[c] = _cx[c];
    }
    _mixPoint(m.pelvis, 3, 0);
    final x0 = _cx[0], y0 = _cx[1], z0 = _cx[2];
    p[0] = r[0] * x0 + r[1] * y0 + r[2] * z0;
    p[1] = r[3] * x0 + r[4] * y0 + r[5] * z0;
    p[2] = r[6] * x0 + r[7] * y0 + r[8] * z0;
    _matrix(_mat, 0, t[0], t[1], t[2], t[3]);
    for (var j = 1; j < body.joints; j++) {
      _mixTurn(m.turns[j], m.turns[j].length == 4);
      final w2 = _cx[0],
          x2 = _cx[1],
          y2 = _cx[2],
          z2 = _cx[3],
          a = par[j] * 4,
          w1 = t[a],
          x1 = t[a + 1],
          y1 = t[a + 2],
          z1 = t[a + 3],
          b = j * 4;
      t[b] = w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2;
      t[b + 1] = w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2;
      t[b + 2] = w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2;
      t[b + 3] = w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2;
      _matrix(_mat, j * 9, t[b], t[b + 1], t[b + 2], t[b + 3]);
      final q = par[j] * 9, o = j * 3, s = par[j] * 3, ox = off[o], oy = off[o + 1], oz = off[o + 2];
      for (var c = 0; c < 3; c++) {
        p[o + c] = p[s + c] + _mat[q + c * 3] * ox + _mat[q + c * 3 + 1] * oy + _mat[q + c * 3 + 2] * oz;
      }
    }
    for (var j = 0; j < body.joints; j++) {
      final o = j * 3, q = j * 9;
      for (var c = 0; c < 3; c++) {
        _shift[o + c] =
            p[o + c] -
            _mat[q + c * 3] * rest[o] -
            _mat[q + c * 3 + 1] * rest[o + 1] -
            _mat[q + c * 3 + 2] * rest[o + 2];
      }
    }
  }

  void _dress() {
    final v = body.mesh.points,
        to = _skin.view,
        cnt = body.counts,
        bone = body.bones,
        wt = body.weights,
        m = _mat,
        s = _shift;
    var k = 0;
    for (var i = 0, o = 0; i < cnt.length; i++, o += 3) {
      final x = v[o], y = v[o + 1], z = v[o + 2];
      var a = 0.0, b = 0.0, c = 0.0;
      for (final end = k + cnt[i]; k < end; k++) {
        final j = bone[k], q = j * 9, d = j * 3, w = wt[k];
        a += w * (m[q] * x + m[q + 1] * y + m[q + 2] * z + s[d]);
        b += w * (m[q + 3] * x + m[q + 4] * y + m[q + 5] * z + s[d + 1]);
        c += w * (m[q + 6] * x + m[q + 7] * y + m[q + 8] * z + s[d + 2]);
      }
      to[o] = a;
      to[o + 1] = b;
      to[o + 2] = c;
    }
    for (final f in body.folds) {
      _fold(f, to);
    }
    _normals(_skin);
    _project(_skin);
  }

  void _fold(FigureFold f, Float32List to) {
    final m = _mat, a = f.above * 9, b = f.below * 9, u = f.axisAbove, w = f.axisBelow, j = f.joint * 3;
    final ax = -(m[a] * u[0] + m[a + 1] * u[1] + m[a + 2] * u[2]),
        ay = -(m[a + 3] * u[0] + m[a + 4] * u[1] + m[a + 5] * u[2]),
        az = -(m[a + 6] * u[0] + m[a + 7] * u[1] + m[a + 8] * u[2]);
    final bx = m[b] * w[0] + m[b + 1] * w[1] + m[b + 2] * w[2],
        by = m[b + 3] * w[0] + m[b + 4] * w[1] + m[b + 5] * w[2],
        bz = m[b + 6] * w[0] + m[b + 7] * w[1] + m[b + 8] * w[2];
    final k = _ease(-0.35, 0.25, ax * bx + ay * by + az * bz);
    if (k <= 0) return;
    var fx = ax + bx, fy = ay + by, fz = az + bz, l = 1 / math.sqrt(fx * fx + fy * fy + fz * fz + 1e-12);
    fx *= l;
    fy *= l;
    fz *= l;
    var px = ax - bx, py = ay - by, pz = az - bz;
    l = 1 / math.sqrt(px * px + py * py + pz * pz + 1e-12);
    px *= l;
    py *= l;
    pz *= l;
    final kx = _place[j], ky = _place[j + 1], kz = _place[j + 2];
    for (final code in f.verts) {
      final o = (code & 0x7fff) * 3, side = code & 0x8000 != 0 ? -1.0 : 1.0;
      final qx = to[o] - kx, qy = to[o + 1] - ky, qz = to[o + 2] - kz, h = qx * fx + qy * fy + qz * fz;
      if (h <= 0) continue;
      final g = h >= 0.03 ? k : k * h / 0.03,
          x = (qx * px + qy * py + qz * pz) * side,
          y = 0.5 * (x + math.sqrt(x * x + 0.000144)),
          d = side * (y - x) * g;
      to[o] += px * d;
      to[o + 1] += py * d;
      to[o + 2] += pz * d;
    }
  }

  void _normals(_Shape s) {
    final p = s.view, n = s.normal, t = s.mesh.tris;
    n.fillRange(0, n.length, 0);
    for (var i = 0; i < t.length; i += 3) {
      final a = t[i] * 3, b = t[i + 1] * 3, c = t[i + 2] * 3;
      final ux = p[b] - p[a],
          uy = p[b + 1] - p[a + 1],
          uz = p[b + 2] - p[a + 2],
          vx = p[c] - p[a],
          vy = p[c + 1] - p[a + 1],
          vz = p[c + 2] - p[a + 2];
      final x = uy * vz - uz * vy, y = uz * vx - ux * vz, z = ux * vy - uy * vx;
      n[a] += x;
      n[a + 1] += y;
      n[a + 2] += z;
      n[b] += x;
      n[b + 1] += y;
      n[b + 2] += z;
      n[c] += x;
      n[c + 1] += y;
      n[c + 2] += z;
    }
    for (var i = 0; i < n.length; i += 3) {
      final l = 1 / math.sqrt(n[i] * n[i] + n[i + 1] * n[i + 1] + n[i + 2] * n[i + 2] + 1e-24);
      n[i] *= l;
      n[i + 1] *= l;
      n[i + 2] *= l;
    }
  }

  void _project(_Shape s) {
    final p = s.view, to = s.screen;
    for (var i = 0; i < p.length; i += 3) {
      final f = _distance / (_distance - p[i + 2]) * _k;
      to[i] = _ox + p[i] * f;
      to[i + 1] = _oy - p[i + 1] * f;
      to[i + 2] = p[i + 2];
    }
  }

  FigureMotion? _last;
  List<_Shape> _parts = const [], _ropes = const [], _shapes = const [];

  void _gather(FigureMotion m) {
    if (identical(m, _last)) return;
    _last = m;
    _parts = [for (final p in m.parts) _Shape(p.mesh)];
    _ropes = [
      for (final w in m.wires)
        if (w.radius > 0.010) _Shape(_ropeMesh(w.count))..loose = true,
    ];
    _shapes = [_skin, ..._parts, ..._ropes];
    _floor.fillRange(0, 256, 0);
    for (var i = 0; i < _shapes.length; i++) {
      _shapes[i].who = i + 1;
      if (i < 1 || i > _parts.length || i > 250) continue;
      final p = m.parts[i - 1];
      if (p.turns.length == 4 && p.moves.length == 3) _floor[i + 1] = 1;
    }
  }

  final _floor = Uint8List(256);
  static const _sides = 8;

  FigureMesh _ropeMesh(int n) {
    final tris = Uint16List((n - 1) * _sides * 6);
    var k = 0;
    for (var i = 0; i < n - 1; i++) {
      for (var j = 0; j < _sides; j++) {
        final a = i * _sides + j, b = i * _sides + (j + 1) % _sides, c = a + _sides, d = b + _sides;
        for (final v in [a, b, c, b, d, c]) {
          tris[k++] = v;
        }
      }
    }
    return FigureMesh(Float32List(n * _sides * 3), Float32List(n * _sides * 3), tris, const []);
  }

  void _setPart(FigurePart part, _Shape s) {
    final r = s.turn, c = _cam, v = part.mesh.points, n = part.mesh.normals, a = s.view, b = s.normal;
    _mixTurn(part.turns, part.turns.length == 4);
    _matrix(r, 0, _cx[0], _cx[1], _cx[2], _cx[3]);
    _mixPoint(part.moves, 3, 0);
    final x0 = _cx[0], y0 = _cx[1], z0 = _cx[2];
    final tx = c[0] * x0 + c[1] * y0 + c[2] * z0,
        ty = c[3] * x0 + c[4] * y0 + c[5] * z0,
        tz = c[6] * x0 + c[7] * y0 + c[8] * z0;
    for (var i = 0; i < v.length; i += 3) {
      final x = v[i], y = v[i + 1], z = v[i + 2], nx = n[i], ny = n[i + 1], nz = n[i + 2];
      a[i] = r[0] * x + r[1] * y + r[2] * z + tx;
      a[i + 1] = r[3] * x + r[4] * y + r[5] * z + ty;
      a[i + 2] = r[6] * x + r[7] * y + r[8] * z + tz;
      b[i] = r[0] * nx + r[1] * ny + r[2] * nz;
      b[i + 1] = r[3] * nx + r[4] * ny + r[5] * nz;
      b[i + 2] = r[6] * nx + r[7] * ny + r[8] * nz;
    }
    s.move
      ..[0] = tx
      ..[1] = ty
      ..[2] = tz;
    _project(s);
  }

  void _path(FigureWire w) {
    final c = _cam, step = w.count * 3;
    for (var i = 0; i < w.count; i++) {
      _mixPoint(w.points, step, i * 3);
      final x = _cx[0], y = _cx[1], z = _cx[2];
      _px[i] = c[0] * x + c[1] * y + c[2] * z;
      _py[i] = c[3] * x + c[4] * y + c[5] * z;
      _pz[i] = c[6] * x + c[7] * y + c[8] * z;
    }
  }

  void _setRope(FigureWire w, _Shape s) {
    _path(w);
    final n = w.count, a = s.view, b = s.normal;
    var ux = 0.0, uy = 0.0, uz = 0.0;
    for (var i = 0; i < n; i++) {
      final p = i > 0 ? i - 1 : 0, q = i < n - 1 ? i + 1 : n - 1;
      var dx = 0.0, dy = 0.0, dz = 0.0;
      for (final (e, f) in [(p, i), (i, q)]) {
        final x = _px[f] - _px[e],
            y = _py[f] - _py[e],
            z = _pz[f] - _pz[e],
            l = math.sqrt(x * x + y * y + z * z);
        if (l < 1e-9) continue;
        dx += x / l;
        dy += y / l;
        dz += z / l;
      }
      final l = 1 / math.sqrt(dx * dx + dy * dy + dz * dz + 1e-18);
      dx *= l;
      dy *= l;
      dz *= l;
      if (i == 0) {
        if (dz.abs() < 0.9) {
          uz = 1;
        } else {
          ux = 1;
        }
      }
      final dot = ux * dx + uy * dy + uz * dz;
      ux -= dx * dot;
      uy -= dy * dot;
      uz -= dz * dot;
      final m = 1 / math.sqrt(ux * ux + uy * uy + uz * uz + 1e-18);
      ux *= m;
      uy *= m;
      uz *= m;
      final vx = dy * uz - dz * uy, vy = dz * ux - dx * uz, vz = dx * uy - dy * ux;
      for (var j = 0; j < _sides; j++) {
        final t = j * 2 * math.pi / _sides, cs = math.cos(t), sn = math.sin(t), o = (i * _sides + j) * 3;
        final x = ux * cs + vx * sn, y = uy * cs + vy * sn, z = uz * cs + vz * sn;
        b[o] = x;
        b[o + 1] = y;
        b[o + 2] = z;
        a[o] = _px[i] + x * w.radius;
        a[o + 1] = _py[i] + y * w.radius;
        a[o + 2] = _pz[i] + z * w.radius;
      }
    }
    _project(s);
  }

  static const _palm = 255;
  late final Uint8List _hands = _handSkin();

  Uint8List _handSkin() {
    final joints = body.joints, up = body.parents, kids = Int32List(joints), hand = Uint8List(joints);
    for (var j = 0; j < joints; j++) {
      if (up[j] >= 0) kids[up[j]]++;
    }
    for (var j = 0; j < joints; j++) {
      if (up[j] >= 0 && (kids[j] >= 4 || hand[up[j]] == 1)) hand[j] = 1;
    }
    final to = Uint8List(body.mesh.count);
    for (var i = 0, o = 0; i < to.length; i++) {
      var sum = 0.0;
      for (final end = o + body.counts[i]; o < end; o++) {
        if (hand[body.bones[o]] == 1) sum += body.weights[o];
      }
      to[i] = sum > 0.5 ? _palm : 1;
    }
    return to;
  }

  late final Uint8List _shoes = Uint8List.fromList([
    for (var i = 1; i < body.mesh.points.length; i += 3) body.mesh.points[i] < 0.115 ? 1 : 0,
  ]);
  bool _shoe = false;

  void _raster(_Shape s) {
    final p = s.screen, t = s.mesh.tris, zb = _depth, own = _own, w = _dw, h = _dh, q = _q;
    final skin = s.who == 1 ? _hands : null;
    for (var i = 0; i < t.length; i += 3) {
      final a = t[i] * 3, b = t[i + 1] * 3, c = t[i + 2] * 3, who = skin == null ? s.who : skin[t[i]];
      final ax = p[a] * q,
          ay = p[a + 1] * q,
          bx = p[b] * q,
          by = p[b + 1] * q,
          cx = p[c] * q,
          cy = p[c + 1] * q;
      final area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
      if (area >= -1e-7) continue;
      final lx = ax < bx ? (ax < cx ? ax : cx) : (bx < cx ? bx : cx),
          hx = ax > bx ? (ax > cx ? ax : cx) : (bx > cx ? bx : cx);
      final ly = ay < by ? (ay < cy ? ay : cy) : (by < cy ? by : cy),
          hy = ay > by ? (ay > cy ? ay : cy) : (by > cy ? by : cy);
      if (hx < 0 || hy < 0 || lx > w || ly > h) continue;
      var x0 = (lx - 0.5).ceil(), x1 = (hx - 0.5).floor(), y0 = (ly - 0.5).ceil(), y1 = (hy - 0.5).floor();
      if (x0 < 0) x0 = 0;
      if (y0 < 0) y0 = 0;
      if (x1 >= w) x1 = w - 1;
      if (y1 >= h) y1 = h - 1;
      if (x0 > x1 || y0 > y1) continue;
      final ia = 1 / area, za = p[a + 2], zb0 = p[b + 2], zc = p[c + 2];
      final ux = (by - cy) * ia, vx = (cy - ay) * ia, uy = (cx - bx) * ia, vy = (ax - cx) * ia;
      final ex = x0 + 0.5, ey = y0 + 0.5;
      var ur = ((bx - ex) * (cy - ey) - (by - ey) * (cx - ex)) * ia,
          vr = ((cx - ex) * (ay - ey) - (cy - ey) * (ax - ex)) * ia;
      for (var y = y0; y <= y1; y++) {
        var u = ur, v = vr;
        var o = y * w + x0;
        for (var x = x0; x <= x1; x++, o++) {
          final r = 1 - u - v;
          if (u >= 0 && v >= 0 && r >= 0) {
            final z = u * za + v * zb0 + r * zc;
            if (z > zb[o]) {
              zb[o] = z;
              own[o] = who;
            }
          }
          u += ux;
          v += vx;
        }
        ur += uy;
        vr += vy;
      }
    }
  }

  double _gapInk = 0, _gapBold = 0, _gapOpen = 0;
  bool _solid = false;

  void _beyond(double x, double y, double z, double lift) {
    final fx = x - 0.5,
        fy = y - 0.5,
        i = fx.floor(),
        j = fy.floor(),
        a = fx - i,
        b = fy - j,
        skin = _who == 1;
    for (var k = 0; k < 4; k++) {
      final c = i + (k & 1), r = j + (k >> 1), w = (k & 1 == 0 ? 1 - a : a) * (k < 2 ? 1 - b : b);
      if (c < 0 || r < 0 || c >= _dw || r >= _dh) {
        _gapOpen += w;
        _gapInk += w;
        _gapBold += w;
        continue;
      }
      final at = r * _dw + c, gap = z - _depth[at], other = skin != (_own[at] == 1 || _own[at] == _palm);
      if (gap <= -0.008) {
        if (_shoe && other && gap < -0.012 && _floor[_own[at]] == 1) {
          final front = w * _ease(0.012, 0.022, -gap);
          _gapOpen += front;
          _gapInk += front;
          _gapBold += front;
        }
        continue;
      }
      final open = gap >= -0.002 ? 1.0 : _ease(-0.008, -0.002, gap);
      _gapOpen += gap > 0.12
          ? w
          : other
          ? w * open
          : w * _ease(0.05, 0.12, gap);
      final g = gap + (other ? 0.07 : lift);
      _gapInk += g >= 0.018 ? w * open : w * open * _ease(0.005, 0.018, g);
      _gapBold += g >= 0.050 ? w : w * _ease(0.012, 0.050, g);
    }
  }

  bool _covered = false;
  double _behind = 0, _under = 0, _held = 0, _front = 0;

  double _clear(double x, double y, double z, [int what = 0]) {
    final fx = x - 0.5,
        fy = y - 0.5,
        i = fx.floor(),
        j = fy.floor(),
        a = fx - i,
        b = fy - j,
        from = _solid ? 0.005 : 0.014,
        over = _solid ? 0.006 : 0.018;
    var sum = 0.0;
    _covered = true;
    for (var k = 0; k < 4; k++) {
      final c = i + (k & 1), r = j + (k >> 1), w = (k & 1 == 0 ? 1 - a : a) * (k < 2 ? 1 - b : b);
      final out = c < 0 || r < 0 || c >= _dw || r >= _dh, at = r * _dw + c;
      final flesh = !out && (_own[at] == 1 || _own[at] == _palm);
      final skip = what > 0 && !out && (_floor[_own[at]] == 1) != (what == 2);
      var d = (out || skip ? _far : _depth[at]) - z - from;
      if (!flesh && d > (what == 2 ? 0.045 : 0.02)) _front += w;
      if (d < (what == 2 ? 0.12 : 0.03)) _covered = false;
      final other = !out && _solid == flesh;
      if (other) d = what == 2 ? (d - 0.024) * 1.3 : d * (_solid ? 1.3 : 2) + from - 0.002;
      if (d <= 0) {
        sum += w;
        continue;
      }
      final hidden = d < over ? d / over : 1.0;
      sum += w * (1 - hidden);
      if (out) continue;
      if (flesh) {
        _under += w * hidden;
        if (_own[at] == _palm) _held += w * hidden;
      } else {
        _behind += w * hidden;
      }
    }
    return _ease(0.20, 0.65, sum);
  }

  void _judge(double x, double y, double z, double nx, double ny, double lift) {
    _gapInk = 0;
    _gapBold = 0;
    _gapOpen = 0;
    final px = x * _q, py = y * _q;
    _beyond(px + nx * 1.4, py + ny * 1.4, z, lift);
    _beyond(px + nx * 2.1, py + ny * 2.1, z, lift);
    _beyond(px + nx * 2.8, py + ny * 2.8, z, lift);
    _gapInk = _ease(0.10, 1.5, _gapInk);
    _gapBold = _ease(0.10, 1.9, _gapBold);
    _gapOpen = _ease(1.4, 2.7, _gapOpen);
    final at = _solid ? 1.1 : 0.8;
    _behind = 0;
    _under = 0;
    _held = 0;
    _front = 0;
    if (!_shoe) {
      _gapInk *= _clear(px + nx * at, py + ny * at, z);
    } else {
      _gapInk *= _clear(px + nx * at, py + ny * at, z, 1);
      final covered = _covered;
      _gapInk *= _clear(px, py, z, 2);
      _covered = _covered || covered;
    }
    if (_behind > 0.5) _gapOpen = -1;
  }

  int _find(_Shape s, int from) {
    final m = s.mesh,
        p = s.view,
        n = s.normal,
        sc = s.screen,
        t = m.tris,
        e = m.edges,
        lift = m.lift,
        soft = m.soft,
        count = m.count;
    if (_facing.length < count) _facing = Float32List(count);
    if (_hit.length < m.edgeCount) _hit = Int32List(m.edgeCount);
    final g = _facing, hit = _hit..fillRange(0, m.edgeCount, -1), c = _cross, nb = _link, ends = _ends;
    _solid = lift.isEmpty;
    for (var i = 0, o = 0; i < count; i++, o += 3) {
      g[i] = n[o + 2] * (_distance - p[o + 2]) - n[o] * p[o] - n[o + 1] * p[o + 1];
    }
    var made = from;
    for (var k = 0; k < t.length; k += 3) {
      final s0 = g[t[k]] > 0, s1 = g[t[k + 1]] > 0, s2 = g[t[k + 2]] > 0;
      if (s0 == s1 && s1 == s2) continue;
      var first = -1, second = -1;
      for (var d = 0; d < 3; d++) {
        final i = t[k + d], j = t[k + (d == 2 ? 0 : d + 1)];
        if ((g[i] > 0) == (g[j] > 0)) continue;
        final id = e[k + d];
        var at = hit[id];
        if (at < 0) {
          if (made >= 11990) break;
          final u = g[i] / (g[i] - g[j]), a = i * 3, b = j * 3, o = made * 8;
          final nx = n[a] + (n[b] - n[a]) * u,
              ny = -(n[a + 1] + (n[b + 1] - n[a + 1]) * u),
              l = 1 / (math.sqrt(nx * nx + ny * ny) + 1e-9);
          c[o] = sc[a] + (sc[b] - sc[a]) * u;
          c[o + 1] = sc[a + 1] + (sc[b + 1] - sc[a + 1]) * u;
          c[o + 2] = sc[a + 2] + (sc[b + 2] - sc[a + 2]) * u;
          c[o + 3] = nx * l;
          c[o + 4] = ny * l;
          c[o + 5] = lift.isEmpty ? 0 : lift[i] + (lift[j] - lift[i]) * u;
          c[o + 6] = soft.isEmpty ? _bold - 1 : (_bold - 1) * (soft[i] + (soft[j] - soft[i]) * u);
          c[o + 7] = u;
          ends[made * 2] = i;
          ends[made * 2 + 1] = j;
          nb[made * 2] = -1;
          nb[made * 2 + 1] = -1;
          at = made++;
          hit[id] = at;
        }
        if (first < 0) {
          first = at;
        } else {
          second = at;
        }
      }
      if (second < 0 || first == second) continue;
      if (nb[first * 2] < 0) {
        nb[first * 2] = second;
      } else if (nb[first * 2 + 1] < 0) {
        nb[first * 2 + 1] = second;
      }
      if (nb[second * 2] < 0) {
        nb[second * 2] = first;
      } else if (nb[second * 2 + 1] < 0) {
        nb[second * 2 + 1] = first;
      }
    }
    s
      ..from = from
      ..to = made
      ..firstMark = _marks;
    _look(s);
    _spread(from, made);
    s.lastMark = _marks;
    return made;
  }

  void _outline(_Shape s, double tiny) {
    final nb = _link, made = s.to;
    _solid = s.mesh.lift.isEmpty;
    if (_solid) {
      _rest = s.loose ? s.view : s.mesh.points;
      if (_since > 0) {
        final old = s.was;
        s.was = s.trail;
        s.trail = old..clear();
        if (s.stamp != _frame - 1) s.was.clear();
        s.stamp = _frame;
      }
    }
    _remember(s);
    _seen.fillRange(s.from, made, 0);
    for (var pass = 0; pass < 2; pass++) {
      for (var i = s.from; i < made; i++) {
        if (_seen[i] != 0 || pass == 0 && nb[i * 2] >= 0 && nb[i * 2 + 1] >= 0) continue;
        var a = i, back = -1, k = 0;
        while (a >= 0 && _seen[a] == 0 && k < 8900) {
          _seen[a] = 1;
          k = _along(k, back, a);
          var b = nb[a * 2] == back ? nb[a * 2 + 1] : nb[a * 2];
          if (b == back) b = -1;
          back = a;
          a = b;
        }
        if (pass == 1 && a == i) k = _along(k, back, a);
        if (_solid) {
          if (k > 1) {
            _between(s, k);
            _ink(k, true, tiny);
          }
        } else if (k > 2) {
          _tips(k, tiny);
          _ink(k, true, 0);
        }
        _dead.fillRange(0, k, 0);
      }
    }
    if (!_solid) _keepTips(s);
  }

  void _between(_Shape s, int n) {
    final x = _x, y = _y, w = _w, f = _tipNow, least = 4.4 * _line;
    f.fillRange(0, n, 1);
    var i = 0;
    while (i < n) {
      if (_by[i] > 0.5) {
        i++;
        continue;
      }
      var j = i, long = 0.0;
      while (j + 1 < n && _by[j + 1] <= 0.5) {
        j++;
        long += math.sqrt((x[j] - x[j - 1]) * (x[j] - x[j - 1]) + (y[j] - y[j - 1]) * (y[j] - y[j - 1]));
      }
      if (i > 0 && j < n - 1 && long < least * 1.7)
        f.fillRange(i, j + 1, _ease(least * 0.6, least * 1.7, long));
      i = j + 1;
    }
    if (_since <= 0) {
      for (var i = 0; i < n; i++) {
        w[i] *= f[i];
      }
      return;
    }
    final (a, b) = s.broad;
    final was = s.was, now = s.trail, warm = _blend < 1, fade = _since / 0.15;
    for (var i = 0; i < n; i++) {
      final px = _objX[i], py = _objY[i], pz = _objZ[i];
      var v = w[i] * f[i] / _line, h = _grip[i] > 0.02 ? 1.0 : 0.0;
      if (warm && was.find(px, py, pz, a, b)) {
        if (was.held > h) h = math.max(h, was.held - fade);
        v = was.seen + (v - was.seen) * (h > 0 ? _hold : _fall);
      }
      w[i] = v * _line;
      now.add(px, py, pz, v, h, i > 0 && now.count > 0, a, b);
    }
  }

  void _keepTips(_Shape s) {
    final c = _cross, ends = _ends, sum = s.sum, tip = s.tip;
    for (var i = s.from; i < s.to; i++) {
      for (var k = 0; k < 2; k++) {
        final v = ends[i * 2 + k];
        sum[v] = 0;
        tip[v] = 0;
      }
    }
    for (var i = s.from; i < s.to; i++) {
      final u = c[i * 8 + 7];
      for (var k = 0; k < 2; k++) {
        final v = ends[i * 2 + k], w = (k == 0 ? 1 - u : u) + 1e-3, all = sum[v] + w;
        tip[v] += (_tipOf[i] - tip[v]) * w / all;
        sum[v] = all;
      }
    }
  }

  final _nodeAt = Int32List(9010);

  final _dead = Float64List(9010);
  double _next = 0;
  static const _point = 1.7;
  final _tipNow = Float64List(9010), _openAt = Float64List(9010);
  final _by = Float64List(9010), _grip = Float64List(9010);
  final _objX = Float64List(9010), _objY = Float64List(9010), _objZ = Float64List(9010);

  void _tips(int k, double tiny) {
    final x = _x, y = _y, w = _w, f = _tipNow, nodes = _nodeAt, keep = _line * 0.10, reach = _line * 5;
    final closed = k > 3 && (x[0] - x[k - 1]).abs() + (y[0] - y[k - 1]).abs() < 1e-3, n = closed ? k - 1 : k;
    double step(int a, int b) {
      final dx = x[a] - x[b], dy = y[a] - y[b];
      return math.sqrt(dx * dx + dy * dy);
    }

    var start = 0;
    if (closed) {
      while (start < n && w[start] > keep) {
        start++;
      }
    }
    if (start == n) {
      var long = 0.0;
      for (var i = 1; i < k && long < tiny * 2; i++) {
        long += step(i - 1, i);
      }
      f.fillRange(0, n, _ease(tiny * 0.6, tiny * 1.7, long));
    } else {
      f.fillRange(0, n, 0.15);
      final from = _runFrom, to = _runTo, size = _runLong, gap = _runGap;
      int at(int c) => c + start < n ? c + start : c + start - n;
      var many = 0;
      for (var c = 0; c < n && many < 990;) {
        if (w[at(c)] <= keep) {
          c++;
          continue;
        }
        var e = c, long = 0.0;
        while (e + 1 < n && w[at(e + 1)] > keep) {
          e++;
          long += step(at(e - 1), at(e));
        }
        from[many] = c;
        to[many] = e;
        size[many++] = long;
        c = e + 1;
      }
      for (var r = 0; r < many; r++) {
        final last = r + 1 == many;
        if (last && !closed) {
          gap[r] = 1;
          continue;
        }
        final a = to[r], b = last ? from[0] + n : from[r + 1], p = at(a), q = at(b >= n ? b - n : b);
        var way = 0.0;
        for (var c = a; c < b && way < 2.4 * _line; c++) {
          way += step(at(c >= n ? c - n : c), at(c + 1 >= n ? c + 1 - n : c + 1));
          if (c > a && _openAt[at(c >= n ? c - n : c)] < 0) way = 2.4 * _line;
        }
        final hidden = gap[r] = _ease(0.6 * _line, 2.4 * _line, way);
        if (hidden >= 1) continue;
        for (var c = a + 1; c < b; c++) {
          final i = at(c >= n ? c - n : c), v = (1 - hidden) * (w[p] + (w[q] - w[p]) * (c - a) / (b - a));
          if (v > w[i]) w[i] = v;
          f[i] = 1 - 0.85 * hidden;
        }
      }
      double end(int r, int way, int deep) {
        final g = way > 0
            ? gap[r]
            : r > 0
            ? gap[r - 1]
            : closed
            ? gap[many - 1]
            : 1.0;
        if (g >= 1 || deep > 2) return g;
        final next = (r + way + many) % many;
        if (next == r) return g;
        return g + (1 - g) * (1 - _ease(0, reach, size[next])) * end(next, way, deep + 1);
      }

      double beyond(int r, int way, int deep) {
        final g = way > 0
            ? gap[r]
            : r > 0
            ? gap[r - 1]
            : closed
            ? gap[many - 1]
            : 1.0;
        final next = (r + way + many) % many;
        if (g >= 1 || deep > 2 || next == r) return 0;
        return (1 - g) * (size[next] + beyond(next, way, deep + 1));
      }

      for (var r = 0; r < many; r++) {
        final long = size[r] + (size[r] < tiny * 2 ? beyond(r, 1, 0) + beyond(r, -1, 0) : 0);
        final fade = _ease(tiny * 0.6, tiny * 1.7, long),
            head = 0.85 * end(r, -1, 0),
            tail = 0.85 * end(r, 1, 0);
        var d = 0.0;
        for (var c = from[r]; c <= to[r]; c++) {
          final i = at(c);
          if (c > from[r]) d += step(at(c - 1), i);
          f[i] =
              fade * (1 - head * (1 - _ease(0, reach, d))) * (1 - tail * (1 - _ease(0, reach, size[r] - d)));
        }
      }
    }
    _folds(n, closed, keep, reach);
    for (var i = 0; i < n; i++) {
      if (_openAt[i] > 0) f[i] += (1 - f[i]) * _openAt[i];
    }
    var last = -1;
    for (var i = 0; i < n; i++) {
      final node = nodes[i];
      if (node < 0) continue;
      final was = _wasTip[node];
      if (_blend < 1 && was >= 0) f[i] = was + (f[i] - was) * _blend;
      _tipOf[node] = f[i];
      for (var c = last + 1; last >= 0 && c < i; c++) {
        final mark = nodes[c];
        f[c] = mark == -2
            ? f[last]
            : mark == -3
            ? f[i]
            : f[last] + (f[i] - f[last]) * (c - last) / (i - last);
      }
      last = i;
    }
    for (var i = 0; i < n; i++) {
      w[i] *= f[i];
    }
    for (var i = 0; i < n; i++) {
      final gone = _dead[i];
      if (gone == 0 || w[i] <= keep) continue;
      for (var way = -1; way < 2; way += 2) {
        var d = 0.0, e = i;
        for (var c = 0; c < 40 && d < _point * _line; c++) {
          if (way > 0 || c > 0) w[e] *= 1 - 0.7 * gone * (1 - _ease(0, _point * _line, d));
          var next = e + way;
          if (closed) next = (next + n) % n;
          if (next < 0 || next >= n || w[next] <= keep * 0.3 || next == i) break;
          d += step(e, next);
          e = next;
        }
      }
    }
    if (closed) w[n] = w[0];
  }

  final _runGap = Float64List(1000);

  void _folds(int n, bool closed, double keep, double reach) {
    final x = _x, y = _y, w = _w, f = _tipNow, far = 1.3 * _line;
    if (n < 5) return;
    int beside(int i, int way) {
      final e = i + way;
      return closed ? (e + n) % n : e;
    }

    double turn(int i) {
      if (w[i] <= keep) return 0;
      var dx = 0.0, dy = 0.0, ex = 0.0, ey = 0.0;
      for (var way = -1; way < 2; way += 2) {
        var e = i;
        for (var c = 0; c < 12; c++) {
          final next = beside(e, way);
          if (next < 0 || next >= n || w[next] <= keep) break;
          e = next;
          if ((x[e] - x[i]).abs() + (y[e] - y[i]).abs() > far) break;
        }
        if (way < 0) {
          dx = x[i] - x[e];
          dy = y[i] - y[e];
        } else {
          ex = x[e] - x[i];
          ey = y[e] - y[i];
        }
      }
      final a = dx * dx + dy * dy, b = ex * ex + ey * ey;
      return a < 0.2 || b < 0.2 ? 0 : _ease(0.25, 0.75, -(dx * ex + dy * ey) / math.sqrt(a * b));
    }

    var best = 0.0, at = -1;
    for (var i = 0; i <= n; i++) {
      final t = i < n ? turn(i) : 0.0;
      if (t > best) {
        best = t;
        at = i;
      }
      if (t > 0 || at < 0) continue;
      for (var way = -1; way < 2; way += 2) {
        var d = 0.0, e = at;
        for (var c = 0; c < 400 && d < reach; c++) {
          if (way > 0 || c > 0) f[e] *= 1 - 0.85 * best * (1 - _ease(0, reach, d));
          final next = beside(e, way);
          if (next < 0 || next >= n || w[next] <= keep) break;
          final sx = x[next] - x[e], sy = y[next] - y[e];
          d += math.sqrt(sx * sx + sy * sy);
          e = next;
        }
      }
      best = 0;
      at = -1;
    }
  }

  double _inkAt(int back, int at, double u, int k) {
    final c = _cross, b = back * 8, o = at * 8;
    final x = c[b] + (c[o] - c[b]) * u,
        y = c[b + 1] + (c[o + 1] - c[b + 1]) * u,
        nx = c[b + 3] + (c[o + 3] - c[b + 3]) * u,
        ny = c[b + 4] + (c[o + 4] - c[b + 4]) * u,
        l = 1 / (math.sqrt(nx * nx + ny * ny) + 1e-9);
    _shoe = !_solid && _shoes[_ends[back * 2]] == 1;
    _judge(x, y, c[b + 2] + (c[o + 2] - c[b + 2]) * u, nx * l, ny * l, c[b + 5]);
    final a = _gapInk * (_roomOf[back] + (_roomOf[at] - _roomOf[back]) * u);
    if (k >= 0) {
      _x[k] = x;
      _y[k] = y;
      _w[k] = a <= 0.003 ? 0 : (1 + c[b + 6] * _gapBold) * math.sqrt(a * math.sqrt(a)) * _line;
      _by[k] = _under;
      _grip[k] = _held;
      _nodeAt[k] = -1;
      _sit(k, back, at, u);
    }
    return a;
  }

  Float32List _rest = Float32List(0);

  void _sit(int k, int back, int at, double u) {
    final p = _rest, ends = _ends, c = _cross;
    double on(int node, int axis) {
      final a = p[ends[node * 2] * 3 + axis], b = p[ends[node * 2 + 1] * 3 + axis];
      return a + (b - a) * c[node * 8 + 7];
    }

    if (u >= 1) {
      _objX[k] = on(at, 0);
      _objY[k] = on(at, 1);
      _objZ[k] = on(at, 2);
      return;
    }
    final x = on(back, 0), y = on(back, 1), z = on(back, 2);
    _objX[k] = x + (on(at, 0) - x) * u;
    _objY[k] = y + (on(at, 1) - y) * u;
    _objZ[k] = z + (on(at, 2) - z) * u;
  }

  int _hide(int k, int back, int at, double u0, double u1, double a0, double a1, double len) {
    if ((a0 - a1).abs() <= 0.3 || (u1 - u0) * len <= 1.2 || k > 8900) return k;
    var lo = u0, hi = u1;
    final mid = (a0 + a1) / 2;
    for (var s = 0; s < 5; s++) {
      final m = (lo + hi) / 2;
      if (_inkAt(back, at, m, -1) > mid == a0 > mid) {
        lo = m;
      } else {
        hi = m;
      }
    }
    final u = (lo + hi) / 2, out = a0 > a1 ? 1.0 : -1.0, near = u - out * 0.9 / len;
    _inkAt(back, at, (u + out * 1.6 / len).clamp(0.0, 1.0), -1);
    final by = _under, held = _held;
    _inkAt(back, at, near.clamp(u0, u1), k);
    final w = _w[k];
    void put(double u, double w) {
      if (u < 0 || u > 1) return;
      final c = _cross, b = back * 8, o = at * 8;
      _x[k] = c[b] + (c[o] - c[b]) * u;
      _y[k] = c[b + 1] + (c[o + 1] - c[b + 1]) * u;
      _by[k] = w > 0 ? 0 : by;
      _grip[k] = held;
      _nodeAt[k] = -1;
      _sit(k, back, at, u);
      _w[k++] = w;
    }

    final full = u + out * 0.5 / len, none = u + out * 1.1 / len;
    if (out < 0) put(none, 0);
    put(out > 0 ? near : full, w);
    put(out > 0 ? full : near, w);
    if (out > 0) put(none, 0);
    return k;
  }

  int _stop(int k, int back, int at, double u0, double u1, double len, bool hid, double w, double open) {
    final seen = hid ? w : _w[k - 1], left = hid ? _w[k - 1] : w, gone = left >= seen ? 0.0 : 1 - left / seen;
    if (gone < 0.03 || k > 8900) return k;
    if ((u1 - u0) * len <= 1.2) {
      if (hid) {
        _next = gone;
      } else if (_dead[k - 1] < gone) {
        _dead[k - 1] = gone;
      }
      return k;
    }
    var lo = u0, hi = u1;
    for (var s = 0; s < 5; s++) {
      final m = (lo + hi) / 2;
      _inkAt(back, at, m, -1);
      if (_front > 0.5 == hid) {
        lo = m;
      } else {
        hi = m;
      }
    }
    final c = _cross,
        b = back * 8,
        o = at * 8,
        w0 = _w[k - 1],
        open0 = _openAt[k - 1],
        u = (lo + hi) / 2,
        far = 0.6 / len;
    void put(double u, double w, double open, int mark, double dead) {
      if (u <= u0 || u >= u1) return;
      _x[k] = c[b] + (c[o] - c[b]) * u;
      _y[k] = c[b + 1] + (c[o + 1] - c[b + 1]) * u;
      _nodeAt[k] = mark;
      _openAt[k] = open;
      _dead[k] = dead;
      _w[k++] = w;
    }

    final point = _point * _line * _q / len;
    if (hid) {
      put(u - far, w0, open0, -2, gone);
      put(u, w, open, -3, gone);
      put(u + point, w, open, -3, 0);
    } else {
      put(u - point, w0, open0, -2, 0);
      put(u, w0, open0, -2, gone);
      put(u + far, w, open, -3, gone);
    }
    return k;
  }

  int _along(int k, int back, int at) {
    final c = _cross, o = at * 8;
    if (back >= 0) {
      final b = back * 8, dx = c[o] - c[b], dy = c[o + 1] - c[b + 1], len = math.sqrt(dx * dx + dy * dy) * _q;
      if (_solid) {
        final cut = len > 5 ? math.min(60, (len / 3).ceil()) : 1;
        var a0 = _inkOf[back];
        for (var i = 1; i <= cut; i++) {
          final a1 = i < cut ? _inkAt(back, at, i / cut, -1) : _inkOf[at];
          k = _hide(k, back, at, (i - 1) / cut, i / cut, a0, a1, len);
          if (i < cut) _inkAt(back, at, i / cut, k++);
          a0 = a1;
        }
      } else {
        final cut = len > 5 ? math.min(60, (len / 3).ceil()) : 1;
        var hid = _cutOf[back] > 0.5;
        for (var i = 1; i <= cut; i++) {
          final u = i / cut;
          var ink = _inkOf[at], bold = _boldOf[at], open = _openOf[at], now = _cutOf[at] > 0.5;
          if (i < cut) {
            ink = _inkAt(back, at, u, -1);
            bold = _gapBold;
            open = _gapOpen;
            now = _front > 0.5;
            if (now) ink = 0;
          }
          final w = ink <= 0.003 ? 0.0 : (1 + c[b + 6] * bold) * math.sqrt(ink * math.sqrt(ink)) * _line;
          if (hid != now) k = _stop(k, back, at, (i - 1) / cut, u, len, hid, w, open);
          hid = now;
          if (i == cut) break;
          _x[k] = c[b] + dx * u;
          _y[k] = c[b + 1] + dy * u;
          _nodeAt[k] = -1;
          _openAt[k] = open;
          _dead[k] = _next;
          _next = 0;
          _w[k++] = w;
        }
      }
    }
    final ink = _inkOf[at];
    _x[k] = c[o];
    _y[k] = c[o + 1];
    _nodeAt[k] = at;
    _openAt[k] = _openOf[at];
    _dead[k] = _next;
    _next = 0;
    if (_solid) {
      _by[k] = _underOf[at];
      _grip[k] = _gripOf[at];
      _sit(k, at, at, 1);
    }
    _w[k++] = ink <= 0.003 ? 0 : (1 + c[o + 6] * _boldOf[at]) * math.sqrt(ink * math.sqrt(ink)) * _line;
    return k;
  }

  int _lay(double x0, double y0, double x1, double y1, double nx, double ny, double z, double w) {
    if (_marks >= 30000) return -1;
    final q = _q, ax = x0 * q, ay = y0 * q, dx = x1 * q - ax, dy = y1 * q - ay, long = dx * dx + dy * dy;
    final id = _marks++, m = id * 6;
    var ux = nx, uy = ny;
    if (long > 4) {
      final len = math.sqrt(long), side = dx * ny - dy * nx < 0 ? -1 / len : 1 / len;
      ux = -dy * side;
      uy = dx * side;
    }
    _mark[m] = ax + dx / 2;
    _mark[m + 1] = ay + dy / 2;
    _mark[m + 2] = ux;
    _mark[m + 3] = uy;
    _mark[m + 4] = z;
    _mark[m + 5] = w * q;
    _owner[id] = _who;
    final code = _base + id,
        wide = _dw,
        high = _dh,
        cell = _cell,
        wx = dx < 0 ? -dx : dx,
        wy = dy < 0 ? -dy : dy;
    final cut = (wx > wy ? wx : wy).toInt() + 1, sx = dx / cut, sy = dy / cut;
    var x = ax, y = ay, r0 = -1;
    for (var i = 0; i <= cut; i++, x += sx, y += sy) {
      if (x < 0 || y < 0) {
        r0 = -1;
        continue;
      }
      final c = x.toInt(), r = y.toInt();
      if (c >= wide || r >= high) {
        r0 = -1;
        continue;
      }
      cell[r * wide + c] = code;
      if (r0 >= 0 && r0 != r) cell[r0 * wide + c] = code;
      r0 = r;
    }
    return id;
  }

  double _room(double x, double y, double z, double nx, double ny, double w, int rule, double give) {
    final q = _q, full = _bold * _line * q, px = x * q, py = y * q, ww = w * q;
    final reach = (ww + full) / 2 + 0.65 * full + 0.8,
        near = 0.15 * full,
        clear = 0.35 * full,
        wide = _dw,
        high = _dh,
        base = _base;
    final cell = _cell, mark = _mark;
    var hide = 0.0;
    for (var side = 0; side < 2; side++) {
      final sx = side == 0 ? nx : -nx, sy = side == 0 ? ny : -ny;
      var last = -1;
      for (var t = 0.0; t < reach; t += 1) {
        final x1 = px + sx * t, y1 = py + sy * t;
        if (x1 < 0 || y1 < 0) break;
        final c = x1.toInt(), r = y1.toInt();
        if (c >= wide || r >= high) break;
        final id = cell[r * wide + c] - base;
        if (id < 0 || id == last) continue;
        last = id;
        final m = id * 6, mw = mark[m + 5];
        if (mw < 0.25 * full) continue;
        final ux = mark[m + 2], uy = mark[m + 3], dot = ux * nx + uy * ny, flat = dot < 0 ? -dot : dot;
        if (flat < 0.970) continue;
        final e = (mark[m] - px) * ux + (mark[m + 1] - py) * uy,
            d = e < 0 ? -e : e,
            far = (ww + mw) / 2 + 0.65 * full;
        if (d <= near || d >= far) continue;
        final who = _owner[id], mine = who == _who;
        if (rule == 0 && (dot < 0 ? side == 1 : mine && side == 1)) continue;
        if (!mine && (rule == 2 || _who == 1)) continue;
        var h =
            _ease(near, clear, d) *
            (1 - _ease(far - 0.55 * full, far, d)) *
            _ease(0.970, 0.9945, flat) *
            _ease(0.45, 0.85, mw / ww);
        if (h <= hide) continue;
        if (!mine) {
          h *= who == 1 ? _ease(-0.06, -0.02, mark[m + 4] - z) : _ease(-0.03, 0.03, mark[m + 4] - z);
        } else if (rule == 1) {
          h *= give;
        } else if (rule == 0 && dot < 0) {
          h *= _ease(-0.5, 0.5, (mark[m + 4] - z) / 0.04 + nx * 0.8 + ny * 0.6);
        }
        if (h > hide) hide = h;
      }
    }
    return 1 - hide;
  }

  double _widthOf(int i) {
    final a = _inkOf[i];
    return a <= 0.003 ? 0 : (1 + _cross[i * 8 + 6] * _boldOf[i]) * math.sqrt(a * math.sqrt(a)) * _line;
  }

  double _widthAlong(int a, int b) {
    final c = _cross;
    return c[a * 8 + 6] >= 0.6 && c[b * 8 + 6] >= 0.6 ? (_widthOf(a) + _widthOf(b)) / 2 : 0;
  }

  void _spread(int from, int made) {
    final c = _cross, nb = _link, least = 2 / (_q * _q);
    for (var i = from, o = from * 8; i < made; i++, o += 8) {
      final l = nb[i * 2] < 0 ? i : nb[i * 2], r = nb[i * 2 + 1] < 0 ? i : nb[i * 2 + 1];
      final dx = c[r * 8] - c[l * 8], dy = c[r * 8 + 1] - c[l * 8 + 1], long = dx * dx + dy * dy;
      if (long < least) {
        _sideX[i] = c[o + 3];
        _sideY[i] = c[o + 4];
      } else {
        final f = (dx * c[o + 4] - dy * c[o + 3] < 0 ? -1 : 1) / math.sqrt(long);
        _sideX[i] = -dy * f;
        _sideY[i] = dx * f;
      }
    }
    for (var i = from; i < made; i++) {
      for (var k = 0; k < 2; k++) {
        final j = nb[i * 2 + k];
        if (j <= i || _inkOf[i] <= 0.003 && _inkOf[j] <= 0.003) continue;
        final a = i * 8, b = j * 8;
        final id = _lay(
          c[a],
          c[a + 1],
          c[b],
          c[b + 1],
          c[a + 3] + c[b + 3],
          c[a + 4] + c[b + 4],
          (c[a + 2] + c[b + 2]) / 2,
          _widthAlong(i, j),
        );
        if (id < 0) return;
        _endA[id] = i;
        _endB[id] = j;
      }
    }
  }

  void _look(_Shape s) {
    final c = _cross,
        ends = _ends,
        age = s.age,
        ink = s.ink,
        bold = s.bold,
        free = s.free,
        tip = s.tip,
        now = _frame;
    final warm = _blend < 1;
    for (var i = s.from; i < s.to; i++) {
      final o = i * 8;
      _shoe = !_solid && _shoes[ends[i * 2]] == 1;
      _judge(c[o], c[o + 1], c[o + 2], c[o + 3], c[o + 4], c[o + 5]);
      _inkOf[i] = _covered ? -1 : _gapInk;
      _boldOf[i] = _gapBold;
      _openOf[i] = _gapOpen;
      _cutOf[i] = _front;
      _underOf[i] = _under;
      _gripOf[i] = _held;
      _wasInk[i] = -1;
      _wasRoom[i] = -1;
      _wasTip[i] = -1;
      _wasBold[i] = _gapBold;
      if (!warm) continue;
      final p = ends[i * 2],
          q = ends[i * 2 + 1],
          u = c[o + 7],
          wp = age[p] == now - 1 ? 1 - u + 1e-3 : 0.0,
          wq = age[q] == now - 1 ? u + 1e-3 : 0.0,
          sum = wp + wq;
      if (sum <= 0) continue;
      _wasInk[i] = (ink[p] * wp + ink[q] * wq) / sum;
      _wasBold[i] = (bold[p] * wp + bold[q] * wq) / sum;
      _wasRoom[i] = (free[p] * wp + free[q] * wq) / sum;
      _wasTip[i] = (tip[p] * wp + tip[q] * wq) / sum;
    }
  }

  void _emerge(int from, int made) {
    final nb = _link, ink = _wasInk, tip = _wasTip, wide = _wasBold, room = _wasRoom;
    for (var i = from; i < made; i++) {
      final l = nb[i * 2], r = nb[i * 2 + 1];
      final a = l >= 0 && _cutOf[l] > 0.5, b = r >= 0 && _cutOf[r] > 0.5;
      if (_cutOf[i] > 0.5) {
        if (l >= 0 && !a || r >= 0 && !b) _inkOf[i] = -1;
        continue;
      }
      if (a == b) continue;
      final n = a ? r : l;
      if (n < 0 || ink[n] <= ink[i]) continue;
      if (ink[i] < 0) room[i] = room[n];
      ink[i] = ink[n];
      wide[i] = wide[n];
      if (tip[n] > tip[i]) tip[i] = tip[n];
    }
  }

  void _remember(_Shape s) {
    final c = _cross, ends = _ends, from = s.from, made = s.to, now = _frame;
    if (_blend < 1 && !_solid) _emerge(from, made);
    for (var i = from, o = from * 8; i < made; i++, o += 8) {
      final w = _widthOf(i), was = _wasRoom[i];
      final room = w <= 0 ? 1.0 : _room(c[o], c[o + 1], c[o + 2], _sideX[i], _sideY[i], w, 0, 1);
      _roomOf[i] = was < 0 ? room : was + (room - was) * _slow;
    }
    if (_blend < 1 && !_solid) {
      final nb = _link, was = _wasInk, wide = _wasBold;
      for (var pass = 0; pass < 4; pass++) {
        for (var i = from; i < made; i++) {
          if (was[i] >= 0) continue;
          final l = nb[i * 2], r = nb[i * 2 + 1];
          if (l < 0 || r < 0) continue;
          final a = was[l], b = was[r];
          if (a >= 0 && b >= 0) {
            was[i] = (a + b) / 2;
            wide[i] = (wide[l] + wide[r]) / 2;
          } else if (pass < 3 && (a >= 0 || b >= 0) && _link[(a >= 0 ? r : l) * 2] >= 0) {
            final f = a >= 0 ? r : l, h = nb[f * 2] == i ? nb[f * 2 + 1] : nb[f * 2];
            if (h >= 0 && was[h] >= 0) {
              was[i] = (a >= 0 ? a : b) * 0.67 + was[h] * 0.33;
              wide[i] = wide[a >= 0 ? l : r] * 0.67 + wide[h] * 0.33;
            }
          }
        }
      }
      for (var i = from; i < made; i++) {
        final start = was[i] < 0 ? 0.0 : was[i], a = _inkOf[i];
        _inkOf[i] = a < 0 ? 0 : start + (a - start) * (a < start ? _fall : _blend);
        _boldOf[i] = wide[i] + (_boldOf[i] - wide[i]) * _blend;
      }
    }
    for (var i = from; i < made; i++) {
      if (_inkOf[i] < 0) _inkOf[i] = 0;
    }
    final age = s.age, sum = s.sum, a2 = s.nextInk, b2 = s.nextBold, f2 = s.nextFree;
    for (var i = from; i < made; i++) {
      for (var k = 0; k < 2; k++) {
        final v = ends[i * 2 + k];
        sum[v] = 0;
        a2[v] = 0;
        b2[v] = 0;
        f2[v] = 0;
      }
    }
    for (var i = from; i < made; i++) {
      final u = c[i * 8 + 7];
      for (var k = 0; k < 2; k++) {
        final v = ends[i * 2 + k], w = (k == 0 ? 1 - u : u) + 1e-3;
        sum[v] += w;
        a2[v] += _inkOf[i] * w;
        b2[v] += _boldOf[i] * w;
        f2[v] += _roomOf[i] * w;
      }
    }
    for (var i = from; i < made; i++) {
      for (var k = 0; k < 2; k++) {
        final v = ends[i * 2 + k];
        if (age[v] == now) continue;
        age[v] = now;
        final f = 1 / sum[v];
        s.ink[v] = a2[v] * f;
        s.bold[v] = b2[v] * f;
        s.free[v] = f2[v] * f;
      }
    }
    for (var i = from; i < made; i++) {
      _inkOf[i] *= _roomOf[i];
    }
    for (var id = s.firstMark; id < s.lastMark; id++) {
      _mark[id * 6 + 5] = _widthAlong(_endA[id], _endB[id]) * _q;
    }
  }

  double _open(double x, double y, double z, double slack) {
    final px = x * _q, py = y * _q, i = px.floor(), j = py.floor(), a = px - i - 0.5, b = py - j - 0.5;
    var sum = 0.0;
    for (var r = -1; r <= 1; r++) {
      final wy = r == 0
              ? 0.75 - b * b
              : r < 0
              ? 0.5 * (0.5 - b) * (0.5 - b)
              : 0.5 * (0.5 + b) * (0.5 + b),
          v = j + r;
      for (var c = -1; c <= 1; c++) {
        final wx = c == 0
                ? 0.75 - a * a
                : c < 0
                ? 0.5 * (0.5 - a) * (0.5 - a)
                : 0.5 * (0.5 + a) * (0.5 + a),
            u = i + c;
        final d = u < 0 || v < 0 || u >= _dw || v >= _dh ? _far : _depth[v * _dw + u], over = d - z - slack;
        if (over <= 0) {
          sum += wx * wy;
        } else if (over < 0.006) {
          sum += wx * wy * (1 - over / 0.006);
        }
      }
    }
    return _ease(0.30, 0.80, sum);
  }

  double _lo = 0, _hi = 1, _slack = 0.008;
  bool _slope = false, _rim = false;

  double _shown(double x, double y, double z, double f, double low, double ox, double oy) {
    final edge = _rim && low < -0.02 ? _ease(0, 0.10, -0.02 - low) : 0.0;
    if (edge > 0 && f > -0.02) f += (f < 0 ? f * 3 + 0.08 : 0.08) * edge;
    final face = _ease(_lo, _hi, f);
    if (face <= 0) return 0;
    if (edge > 0) {
      final free = _clear(x * _q + ox * 1.1, y * _q + oy * 1.1, z);
      if (edge >= 1) return face * free;
      return face * (free * edge + _open(x, y, z, _slack) * (1 - edge));
    }
    var s = _slack;
    if (_slope) {
      final c = f.clamp(_least, 1.0);
      s += _perPixel * 0.9 * math.sqrt(1 - c * c) / c;
    }
    return face * _open(x, y, z, s);
  }

  void _aim(int i) {
    final dx = _px[i] - _px[i - 1], dy = _py[i] - _py[i - 1], l = math.sqrt(dx * dx + dy * dy);
    if (l > 1e-6) {
      _dirX = -dy / l;
      _dirY = dx / l;
    }
    _wide = (_pw[i] + _pw[i - 1]) / 2 * _line;
    final low = (_pl[i] + _pl[i - 1]) / 2;
    _give = _ease(-0.08, 0.12, low);
    _least = low < 0 ? 0.08 : 0.24;
  }

  void _grow(Float32List ripe, int at, double seen, int i) {
    final was = ripe[at], up = seen > 0.02;
    final to = !up
        ? 0.0
        : _rule != 2
        ? 1.0
        : _room(_px[i], _py[i], _pz[i], _dirX, _dirY, _wide, 2, 1);
    ripe[at] = _blend >= 1 ? to : was + (to - was) * (up ? _blend : _fall);
  }

  void _trace(int n, bool smooth, double tiny, Float32List ripe, int at0) {
    if (n > 1) _aim(1);
    var k = 0, a0 = _shown(_px[0], _py[0], _pz[0], _pf[0], _pl[0], _awayX[0], _awayY[0]);
    _grow(ripe, at0, a0, 0);
    final steps = _steps;
    var c0 = 0.0, c1 = 0.0;
    void put(double x, double y, double w, double a, double u) {
      if (k > 8980) return;
      _x[k] = x;
      _y[k] = y;
      _spot[k] = c0 + (c1 - c0) * u;
      _w[k++] = a <= 0 ? 0 : w * math.sqrt(a * math.sqrt(a)) * _line;
    }

    var r0 = ripe[at0];
    put(_px[0], _py[0], _pw[0], a0 * r0, 0);
    for (var i = 1; i < n; i++) {
      _aim(i);
      if (_rule == 1) {
        c0 = steps[at0 + i - 1].toDouble();
        c1 = steps[at0 + i].toDouble();
      }
      final end = _shown(_px[i], _py[i], _pz[i], _pf[i], _pl[i], _awayX[i], _awayY[i]);
      _grow(ripe, at0 + i, end, i);
      final r1 = ripe[at0 + i], dr = r1 - r0;
      final x0 = _px[i - 1], y0 = _py[i - 1], z0 = _pz[i - 1], f0 = _pf[i - 1], w0 = _pw[i - 1];
      final dx = _px[i] - x0,
          dy = _py[i] - y0,
          dz = _pz[i] - z0,
          df = _pf[i] - f0,
          dw = _pw[i] - w0,
          l0 = _pl[i - 1],
          dl = _pl[i] - l0,
          ox = _awayX[i - 1],
          oy = _awayY[i - 1],
          ex = _awayX[i] - ox,
          ey = _awayY[i] - oy,
          len = math.sqrt(dx * dx + dy * dy) * _q;
      double see(double u) =>
          _shown(x0 + dx * u, y0 + dy * u, z0 + dz * u, f0 + df * u, l0 + dl * u, ox + ex * u, oy + ey * u);
      final cut = len > 4 ? math.min(120, (len / 3).ceil()) : 1;
      for (var c = 1; c <= cut; c++) {
        final u1 = c / cut, a1 = c == cut ? end : see(u1);
        if ((a0 - a1).abs() > 0.3 && len / cut > 1.2) {
          var lo = (c - 1) / cut, hi = u1;
          final mid = (a0 + a1) / 2, u0 = lo;
          for (var s = 0; s < 5; s++) {
            final m = (lo + hi) / 2, a = see(m);
            if (a > mid == a0 > mid) {
              lo = m;
            } else {
              hi = m;
            }
          }
          final off = 0.9 / len,
              at =
                  (lo + hi) / 2 +
                  (!smooth
                      ? 0
                      : a0 > a1
                      ? -off
                      : off);
          for (final u in [at - off, at, at + off]) {
            if (u <= u0 + 0.002 || u >= u1 - 0.002) continue;
            put(x0 + dx * u, y0 + dy * u, w0 + dw * u, see(u) * (r0 + dr * u), u);
          }
          if (c < cut) put(x0 + dx * u1, y0 + dy * u1, w0 + dw * u1, a1 * (r0 + dr * u1), u1);
        } else if (c < cut && (a0 - a1).abs() > 0.03) {
          put(x0 + dx * u1, y0 + dy * u1, w0 + dw * u1, a1 * (r0 + dr * u1), u1);
        }
        a0 = a1;
      }
      r0 = r1;
      put(_px[i], _py[i], _pw[i], a0 * r1, 1);
    }
    _made = k;
    if (_rule == 1) _calm(n, at0);
    _ink(_made, smooth, tiny);
  }

  int _made = 0, _start = 0;
  bool _ring = false;
  Int32List _steps = Int32List(0);
  Float32List _still = Float32List(0);

  void _calm(int count, int at) {
    final r = _free, steps = _steps, still = _still, start = _start, many = steps[at + count - 1] + 1;
    var least = 1.0;
    for (var j = 1; j < count; j++) {
      _aim(j);
      final c0 = steps[at + j - 1], cut = steps[at + j] - c0;
      final x = _px[j - 1], y = _py[j - 1], z = _pz[j - 1], dx = _px[j] - x, dy = _py[j] - y, dz = _pz[j] - z;
      final seen = _pf[j - 1] > 0 || _pf[j] > 0;
      for (var c = j == 1 ? 0 : 1; c <= cut; c++) {
        final u = c / cut, at = start + c0 + c;
        final now = seen ? _room(x + dx * u, y + dy * u, z + dz * u, _dirX, _dirY, _wide, 1, _give) : 1.0;
        final v = _slow >= 1 ? now : still[at] + (now - still[at]) * _slow;
        still[at] = v;
        r[c0 + c] = v;
        if (v < least) least = v;
      }
    }
    if (least < 0.98) {
      if (_ring) {
        var all = 0.0;
        for (var i = 0; i < many; i++) {
          all += r[i];
        }
        final whole = _ease(0.45, 0.85, all / many);
        for (var i = 0; i < many; i++) {
          r[i] *= whole;
        }
      }
      for (var pass = 0; pass < 2; pass++) {
        var was = r[0];
        for (var i = 1; i < many - 1; i++) {
          final now = r[i];
          r[i] = 0.25 * was + 0.5 * now + 0.25 * r[i + 1];
          was = now;
        }
      }
      final x = _sx, y = _sy, w = _sw, n = _made;
      var k = 0;
      for (var i = 0; i < n && k < 8900; i++) {
        final b = _spot[i];
        if (i > 0) {
          final a = _spot[i - 1];
          if (b > a && (_w[i - 1] > 0 || _w[i] > 0)) {
            for (var c = a.floor() + 1; c < b && k < 8900; c++) {
              if (r[c] > 0.98 && r[c - 1] > 0.98 && (c + 1 >= many || r[c + 1] > 0.98)) continue;
              final u = (c - a) / (b - a);
              x[k] = _x[i - 1] + (_x[i] - _x[i - 1]) * u;
              y[k] = _y[i - 1] + (_y[i] - _y[i - 1]) * u;
              w[k++] = (_w[i - 1] + (_w[i] - _w[i - 1]) * u) * _ease(0.15, 0.85, r[c]);
            }
          }
        }
        final c = b.floor(), d = c + 1 < many ? c + 1 : c;
        x[k] = _x[i];
        y[k] = _y[i];
        w[k++] = _w[i] * _ease(0.15, 0.85, r[c] + (r[d] - r[c]) * (b - c));
      }
      _x.setRange(0, k, x);
      _y.setRange(0, k, y);
      _w.setRange(0, k, w);
      _made = k;
    }
    final z = (_pz[0] + _pz[count - 1]) / 2;
    for (var i = 1; i < _made; i++) {
      if (_w[i - 1] <= 0 && _w[i] <= 0) continue;
      final dx = _x[i] - _x[i - 1], dy = _y[i] - _y[i - 1], l = math.sqrt(dx * dx + dy * dy);
      if (l < 1e-6) continue;
      _lay(_x[i - 1], _y[i - 1], _x[i], _y[i], -dy / l, dx / l, z, (_w[i - 1] + _w[i]) / 2);
    }
  }

  void _strokes(bool fine) {
    final v = _skin.view, n = _skin.normal;
    _pl.fillRange(0, 400, 1);
    _solid = false;
    _slack = 0.008;
    _slope = true;
    var at = 0;
    for (final f in body.strokes) {
      final from = at;
      at += f.width.length;
      if (f.fine && !fine) continue;
      _lo = f.crease ? -0.02 : 0.12;
      _hi = f.crease ? 0.12 : 0.40;
      final count = f.width.length;
      var any = false;
      for (var i = 0; i < count; i++) {
        final a = f.corners[i * 3] * 3,
            b = f.corners[i * 3 + 1] * 3,
            c = f.corners[i * 3 + 2] * 3,
            u = f.uv[i * 2],
            w = f.uv[i * 2 + 1],
            r = 1 - u - w;
        var nx = n[a] * r + n[b] * u + n[c] * w,
            ny = n[a + 1] * r + n[b + 1] * u + n[c + 1] * w,
            nz = n[a + 2] * r + n[b + 2] * u + n[c + 2] * w;
        final l = 1 / math.sqrt(nx * nx + ny * ny + nz * nz + 1e-18);
        nx *= l;
        ny *= l;
        nz *= l;
        final x = v[a] * r + v[b] * u + v[c] * w + nx * 0.002,
            y = v[a + 1] * r + v[b + 1] * u + v[c + 1] * w + ny * 0.002,
            z = v[a + 2] * r + v[b + 2] * u + v[c + 2] * w + nz * 0.002;
        final ez = _distance - z, d = 1 / math.sqrt(x * x + y * y + ez * ez), s = _distance / ez * _k;
        _px[i] = _ox + x * s;
        _py[i] = _oy - y * s;
        _pz[i] = z;
        _pf[i] = (nz * ez - nx * x - ny * y) * d;
        _pw[i] = f.width[i];
        if (_pf[i] > _lo) any = true;
      }
      if (any) {
        _trace(count, true, 0, _ripe, from);
      } else {
        _ripe.fillRange(from, at, 0);
      }
    }
    _slope = false;
  }

  void _measure(_Shape s) {
    _slack = 0.005;
    _slope = true;
    _lo = 0;
    _hi = 0.08;
    _solid = true;
    final r = s.turn, m = s.move, kept = s.kept;
    var at = 0, line = 0;
    for (final e in s.mesh.lines) {
      final p = e.points, a = e.left, b = e.right, count = p.length ~/ 3, light = e.light ? 0.95 : 1.0;
      var any = false, least = 1.0;
      for (var i = 0, o = 0; i < count; i++, o += 3) {
        final ax = r[0] * a[o] + r[1] * a[o + 1] + r[2] * a[o + 2],
            ay = r[3] * a[o] + r[4] * a[o + 1] + r[5] * a[o + 2],
            az = r[6] * a[o] + r[7] * a[o + 1] + r[8] * a[o + 2];
        final bx = r[0] * b[o] + r[1] * b[o + 1] + r[2] * b[o + 2],
            by = r[3] * b[o] + r[4] * b[o + 1] + r[5] * b[o + 2],
            bz = r[6] * b[o] + r[7] * b[o + 1] + r[8] * b[o + 2];
        final x0 = r[0] * p[o] + r[1] * p[o + 1] + r[2] * p[o + 2] + m[0],
            y0 = r[3] * p[o] + r[4] * p[o + 1] + r[5] * p[o + 2] + m[1],
            z0 = r[6] * p[o] + r[7] * p[o + 1] + r[8] * p[o + 2] + m[2];
        final e0 = _distance - z0,
            d = 1 / math.sqrt(x0 * x0 + y0 * y0 + e0 * e0),
            fa = (az * e0 - ax * x0 - ay * y0) * d,
            fb = (bz * e0 - bx * x0 - by * y0) * d;
        var mx = ax + bx, my = ay + by, mz = az + bz;
        final l = 0.0015 / math.max(1e-6, math.sqrt(mx * mx + my * my + mz * mz));
        mx = x0 + mx * l;
        my = y0 + my * l;
        mz = z0 + mz * l;
        final f = _distance / (_distance - mz) * _k, top = fa > fb ? fa : fb, low = fa > fb ? fb : fa;
        _px[i] = _ox + mx * f;
        _py[i] = _oy - my * f;
        _pz[i] = mz;
        _pf[i] = top;
        _pl[i] = low;
        if (low < 0) {
          final near = fa > fb,
              vx = near ? ax : bx,
              vy = near ? ay : by,
              hx = near ? bx : ax,
              hy = near ? by : ay;
          final ox = top * hx - low * vx,
              oy = low * vy - top * hy,
              g = 1 / math.max(1e-6, math.sqrt(ox * ox + oy * oy));
          _awayX[i] = ox * g;
          _awayY[i] = oy * g;
        } else {
          _awayX[i] = 0;
          _awayY[i] = 0;
        }
        _pw[i] = (_bold - (_bold - 1) * _ease(-0.02, 0.12, low)) * light;
        if (top > (e.light || low > -0.02 ? 0 : -0.02)) any = true;
        if (top > 0 && low < least) least = low;
      }
      s.live[line++] = any ? 1 : 0;
      if (any) {
        for (var i = 0, o = at * 8; i < count; i++, o += 8) {
          kept[o] = _px[i];
          kept[o + 1] = _py[i];
          kept[o + 2] = _pz[i];
          kept[o + 3] = _pf[i];
          kept[o + 4] = _pl[i];
          kept[o + 5] = _pw[i];
          kept[o + 6] = _awayX[i];
          kept[o + 7] = _awayY[i];
        }
        if (least < 0.12 && !e.light) {
          _rim = true;
          _border(count);
          _rim = false;
        }
      }
      at += count;
    }
    _slope = false;
  }

  void _edges(_Shape s) {
    _slack = 0.005;
    _slope = true;
    _lo = 0;
    _hi = 0.08;
    _solid = true;
    _steps = s.steps;
    _still = s.calm;
    final kept = s.kept;
    var at = 0, line = 0;
    for (final e in s.mesh.lines) {
      final count = e.points.length ~/ 3;
      _start = s.first[line];
      if (s.live[line++] == 1) {
        for (var i = 0, o = at * 8; i < count; i++, o += 8) {
          _px[i] = kept[o];
          _py[i] = kept[o + 1];
          _pz[i] = kept[o + 2];
          _pf[i] = kept[o + 3];
          _pl[i] = kept[o + 4];
          _pw[i] = kept[o + 5];
          _awayX[i] = kept[o + 6];
          _awayY[i] = kept[o + 7];
        }
        _lo = e.light ? 0.05 : 0;
        _hi = e.light ? 0.20 : 0.08;
        _rim = !e.light;
        _ring = e.light && e.closed;
        _trace(count, false, 0, s.ripe, at);
      } else {
        s.ripe.fillRange(at, at + count, 0);
      }
      at += count;
    }
    _slope = false;
    _rim = false;
    _ring = false;
  }

  void _border(int n) {
    var last = _shown(_px[0], _py[0], _pz[0], _pf[0], _pl[0], _awayX[0], _awayY[0]);
    for (var i = 1; i < n; i++) {
      final now = _shown(_px[i], _py[i], _pz[i], _pf[i], _pl[i], _awayX[i], _awayY[i]);
      _aim(i);
      final firm = (1 - _give) * (last < now ? last : now);
      if (firm > 0.02) {
        _lay(_px[i - 1], _py[i - 1], _px[i], _py[i], _dirX, _dirY, (_pz[i - 1] + _pz[i]) / 2, _wide * firm);
      }
      last = now;
    }
  }

  void _wire(FigureWire w) {
    _path(w);
    final n = w.count;
    final xs = [for (var i = 0; i < n; i++) (_px[i], _py[i], _pz[i])];
    var k = 0;
    for (var i = 0; i < n; i++) {
      final (x, y, z) = xs[i];
      if (i > 0) {
        final (a, b, c) = xs[i - 1];
        final len = math.sqrt((x - a) * (x - a) + (y - b) * (y - b) + (z - c) * (z - c)),
            cut = (len / 0.03).ceil().clamp(1, 380 ~/ n);
        for (var j = 1; j < cut; j++) {
          final u = j / cut;
          _px[k] = a + (x - a) * u;
          _py[k] = b + (y - b) * u;
          _pz[k++] = c + (z - c) * u;
        }
      }
      _px[k] = x;
      _py[k] = y;
      _pz[k++] = z;
    }
    _slack = 0.012;
    _lo = 0;
    _hi = 0.5;
    for (var i = 0; i < k; i++) {
      final z = _pz[i] + w.radius, s = _distance / (_distance - z) * _k;
      _px[i] = _ox + _px[i] * s;
      _py[i] = _oy - _py[i] * s;
      _pz[i] = z;
      _pf[i] = 1;
      _pw[i] = _bold * 0.9;
    }
    _trace(k, false, 0, _full..fillRange(0, k, 1), 0);
  }

  void _ink(int n, bool smooth, double tiny) {
    if (n < 2) return;
    final x = _x, y = _y, w = _w, dead = _dead, near = 1 / _q > 1.4 ? 1.0 : 0.8 / _q;
    final closed = n > 3 && (x[0] - x[n - 1]).abs() + (y[0] - y[n - 1]).abs() < 1e-3;
    var k = 1;
    for (var i = 1; i < n - 1; i++) {
      final dx = x[i] - x[k - 1], dy = y[i] - y[k - 1];
      if (dx * dx + dy * dy < near * near && (w[i] <= 0) == (w[k - 1] <= 0)) {
        if (dead[i] == 0 || k < 2) continue;
        k--;
      }
      x[k] = x[i];
      y[k] = y[i];
      dead[k] = dead[i];
      w[k++] = w[i];
    }
    if (k > 1) {
      final dx = x[n - 1] - x[k - 1], dy = y[n - 1] - y[k - 1];
      if (dx * dx + dy * dy < near * near) k--;
    }
    x[k] = x[n - 1];
    y[k] = y[n - 1];
    w[k++] = w[n - 1];
    n = k;
    if (n < 2) return;
    if (smooth && n > 2) {
      var ax = closed ? x[n - 2] : x[0], ay = closed ? y[n - 2] : y[0], aw = closed ? w[n - 2] : w[0];
      final x1 = x[1], y1 = y[1], w1 = w[1], x0 = x[0], y0 = y[0], w0 = w[0];
      if (closed) {
        x[0] = 0.25 * ax + 0.5 * x0 + 0.25 * x1;
        y[0] = 0.25 * ay + 0.5 * y0 + 0.25 * y1;
        w[0] = 0.25 * aw + 0.5 * w0 + 0.25 * w1;
      }
      ax = x0;
      ay = y0;
      aw = w0;
      for (var i = 1; i < n - 1; i++) {
        final bx = x[i], by = y[i], bw = w[i];
        if (dead[i] == 0) {
          x[i] = 0.25 * ax + 0.5 * bx + 0.25 * x[i + 1];
          y[i] = 0.25 * ay + 0.5 * by + 0.25 * y[i + 1];
          w[i] = 0.25 * aw + 0.5 * bw + 0.25 * w[i + 1];
        }
        ax = bx;
        ay = by;
        aw = bw;
      }
      if (closed) {
        x[n - 1] = x[0];
        y[n - 1] = y[0];
        w[n - 1] = w[0];
      }
    }
    final keep = _line * 0.10;
    if (closed && w[0] > keep) {
      var h = 0;
      while (h < n && w[h] > keep) {
        h++;
      }
      if (h < n) {
        for (var i = 0; i < n; i++) {
          final o = (i + h) % (n - 1);
          _sx[i] = x[o];
          _sy[i] = y[o];
          _sw[i] = w[o];
        }
        x.setRange(0, n, _sx);
        y.setRange(0, n, _sy);
        w.setRange(0, n, _sw);
      }
    }
    var many = 0;
    for (var i = 0; i < n && many < 1000;) {
      if (w[i] <= keep) {
        i++;
        continue;
      }
      var j = i, long = 0.0;
      while (j + 1 < n && w[j + 1] > keep) {
        j++;
        final dx = x[j] - x[j - 1], dy = y[j] - y[j - 1];
        long += math.sqrt(dx * dx + dy * dy);
      }
      _runFrom[many] = i;
      _runTo[many] = j;
      _runLong[many++] = long;
      i = j + 1;
    }
    for (var r = 0; r < many; r++) {
      final i = _runFrom[r], j = _runTo[r], from = i > 0 ? i - 1 : 0, to = j + 1 < n ? j + 1 : n - 1;
      if (to <= from) continue;
      final before = r > 0
              ? r - 1
              : closed
              ? many - 1
              : -1,
          after = r + 1 < many
              ? r + 1
              : closed
              ? 0
              : -1;
      _joined = 0;
      if (before >= 0 && before != r) _joined += (1 - _apart(_runTo[before], i)) * _runLong[before];
      if (after >= 0 && after != r && after != before) {
        _joined += (1 - _apart(j, _runFrom[after])) * _runLong[after];
      }
      final part = i > 0 || j < n - 1,
          least = _rule > 0 && part
              ? _bit
              : _solid && !part
              ? 0.0
              : tiny;
      _curve(from, to, smooth, least, closed && from == 0 && to == n - 1);
    }
  }

  final _runFrom = Int32List(1000), _runTo = Int32List(1000), _runLong = Float64List(1000);
  double _joined = 0;

  double _apart(int a, int b) {
    final dx = _x[a] - _x[b], dy = _y[a] - _y[b];
    return _ease(0.6 * _line, 2.4 * _line, math.sqrt(dx * dx + dy * dy));
  }

  void _curve(int from, int to, bool smooth, double tiny, bool closed) {
    final x = _x, y = _y, hx = x[from], hy = y[from], tx = x[to], ty = y[to];
    if (!closed) {
      _near(from, from + 1);
      _near(to, to - 1);
    }
    _bend(from, to, smooth, tiny, closed);
    x[from] = hx;
    y[from] = hy;
    x[to] = tx;
    y[to] = ty;
  }

  void _near(int end, int next) {
    if (_w[end] > _line * 0.10) return;
    final dx = _x[end] - _x[next],
        dy = _y[end] - _y[next],
        long = math.sqrt(dx * dx + dy * dy),
        most = 1.2 * _line;
    if (long <= most) return;
    _x[end] = _x[next] + dx * most / long;
    _y[end] = _y[next] + dy * most / long;
  }

  void _bend(int from, int to, bool smooth, double tiny, bool closed) {
    final x = _x, y = _y, w = _w;
    var fade = 1.0;
    if (tiny > 0) {
      var len = _joined;
      for (var i = from; i < to && len < tiny * 2; i++) {
        final dx = x[i + 1] - x[i], dy = y[i + 1] - y[i];
        len += math.sqrt(dx * dx + dy * dy);
      }
      fade = _ease(tiny * 0.6, tiny * 1.7, len);
      if (fade <= 0.02) return;
    }
    if (!smooth) {
      _strip(x, y, w, from, to, fade, closed);
      return;
    }
    final sx = _sx, sy = _sy, sw = _sw, gap = 5 / (_feather > 0 ? 1 / _feather : 1);
    var k = 0;
    sx[k] = x[from];
    sy[k] = y[from];
    sw[k++] = w[from];
    for (var i = from; i < to; i++) {
      final bx = x[i], by = y[i], cx = x[i + 1], cy = y[i + 1];
      final ax = i > from
              ? x[i - 1]
              : closed
              ? x[to - 1]
              : 2 * bx - cx,
          ay = i > from
              ? y[i - 1]
              : closed
              ? y[to - 1]
              : 2 * by - cy;
      final dx = i + 2 <= to
              ? x[i + 2]
              : closed
              ? x[from + 1]
              : 2 * cx - bx,
          dy = i + 2 <= to
              ? y[i + 2]
              : closed
              ? y[from + 1]
              : 2 * cy - by;
      final l = math.max(1e-6, math.sqrt((cx - bx) * (cx - bx) + (cy - by) * (cy - by))),
          cut = math.min(8, (l / gap).ceil());
      if (cut > 1 && k < 8980) {
        final l0 = math.max(1e-6, math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay))),
            l2 = math.max(1e-6, math.sqrt((dx - cx) * (dx - cx) + (dy - cy) * (dy - cy)));
        final tx = ((bx - ax) / l0 * l + (cx - bx) / l * l0) / (l0 + l) * l,
            ty = ((by - ay) / l0 * l + (cy - by) / l * l0) / (l0 + l) * l;
        final ux = ((cx - bx) / l * l2 + (dx - cx) / l2 * l) / (l + l2) * l,
            uy = ((cy - by) / l * l2 + (dy - cy) / l2 * l) / (l + l2) * l;
        for (var j = 1; j < cut; j++) {
          final u = j / cut,
              u2 = u * u,
              u3 = u2 * u,
              h0 = 2 * u3 - 3 * u2 + 1,
              h1 = u3 - 2 * u2 + u,
              h2 = 3 * u2 - 2 * u3,
              h3 = u3 - u2;
          sx[k] = h0 * bx + h1 * tx + h2 * cx + h3 * ux;
          sy[k] = h0 * by + h1 * ty + h2 * cy + h3 * uy;
          sw[k++] = w[i] + (w[i + 1] - w[i]) * u;
        }
      }
      sx[k] = cx;
      sy[k] = cy;
      sw[k++] = w[i + 1];
    }
    _strip(sx, sy, sw, 0, k - 1, fade, closed);
  }

  void _strip(Float64List x, Float64List y, Float64List w, int from, int to, double fade, bool closed) {
    var ax = 0.0, ay = 0.0;
    for (var i = from; i < to; i++) {
      final bx = x[i + 1] - x[i], by = y[i + 1] - y[i], dot = ax * bx + ay * by;
      if (dot < 0 && dot * dot > 0.06 * (ax * ax + ay * ay) * (bx * bx + by * by)) {
        _strip(x, y, w, from, i, fade, false);
        _strip(x, y, w, i, to, fade, false);
        return;
      }
      if (bx * bx + by * by > 1e-10) {
        ax = bx;
        ay = by;
      }
    }
    final o = out;
    if (o.points + (to - from + 1) * 8 > 65000) return;
    final xy = o.xy, ink = o.ink, index = o.index, start = o.points, half = _feather / 2;
    var p = start * 2, a = start, c = o.corners;
    var nx = 0.0, ny = 0.0;
    if (closed) {
      final dx = x[to] - x[to - 1],
          dy = y[to] - y[to - 1],
          l = 1 / math.max(1e-6, math.sqrt(dx * dx + dy * dy));
      nx = -dy * l;
      ny = dx * l;
    }
    void join() {
      for (var j = 0; j < 3; j++) {
        final q = a - 4 + j, r = a + j;
        index[c] = q;
        index[c + 1] = r;
        index[c + 2] = q + 1;
        index[c + 3] = r;
        index[c + 4] = r + 1;
        index[c + 5] = q + 1;
        c += 6;
      }
    }

    var made = 0;
    for (var i = from; i <= to; i++) {
      if (made > 0 && _feather > 0) {
        final u = w[i - 1] * fade, v = w[i] * fade;
        if (u > _feather != v > _feather) {
          final dx = x[i] - x[i - 1], dy = y[i] - y[i - 1];
          if (dx * dx + dy * dy > _feather * _feather) {
            final t = (_feather - u) / (v - u), px = x[i - 1] + dx * t, py = y[i - 1] + dy * t;
            xy[p] = px - nx * _feather;
            xy[p + 1] = py - ny * _feather;
            xy[p + 2] = px;
            xy[p + 3] = py;
            xy[p + 4] = px;
            xy[p + 5] = py;
            xy[p + 6] = px + nx * _feather;
            xy[p + 7] = py + ny * _feather;
            p += 8;
            ink[a] = 0;
            ink[a + 1] = 255;
            ink[a + 2] = 255;
            ink[a + 3] = 0;
            join();
            a += 4;
          }
        }
      }
      var mx = nx, my = ny;
      if (i < to || closed) {
        final j = i < to ? i : from, dx = x[j + 1] - x[j], dy = y[j + 1] - y[j], l2 = dx * dx + dy * dy;
        if (l2 > 1e-10) {
          final l = 1 / math.sqrt(l2);
          mx = -dy * l;
          my = dx * l;
        }
      }
      if (i == from && !closed) {
        nx = mx;
        ny = my;
      }
      var jx = nx + mx, jy = ny + my;
      final jl = math.sqrt(jx * jx + jy * jy);
      if (jl > 1e-6) {
        jx /= jl;
        jy /= jl;
      } else {
        jx = mx;
        jy = my;
      }
      final f = 1 / math.max(0.6, jx * nx + jy * ny),
          ww = w[i] * fade,
          h = ww / 2,
          outer = (h + half) * f,
          inner = math.max(0.0, h - half) * f;
      final full = _feather <= 0 ? 255 : (math.min(1.0, ww / _feather) * 255).round();
      xy[p] = x[i] - jx * outer;
      xy[p + 1] = y[i] - jy * outer;
      xy[p + 2] = x[i] - jx * inner;
      xy[p + 3] = y[i] - jy * inner;
      xy[p + 4] = x[i] + jx * inner;
      xy[p + 5] = y[i] + jy * inner;
      xy[p + 6] = x[i] + jx * outer;
      xy[p + 7] = y[i] + jy * outer;
      p += 8;
      ink[a] = 0;
      ink[a + 1] = full;
      ink[a + 2] = full;
      ink[a + 3] = 0;
      if (made > 0) join();
      a += 4;
      made++;
      nx = mx;
      ny = my;
    }
    o.points = a;
    o.corners = c;
    if (!closed && made > 1) {
      _round(x[from], y[from], x[from] - x[from + 1], y[from] - y[from + 1], w[from] * fade);
      _round(x[to], y[to], x[to] - x[to - 1], y[to] - y[to - 1], w[to] * fade);
    }
  }

  void _round(double x, double y, double dx, double dy, double wide) {
    final half = _feather / 2, h = wide / 2, l2 = dx * dx + dy * dy;
    if (h < 0.12 * _line || l2 < 1e-10) return;
    final l = 1 / math.sqrt(l2), ux = dx * l, uy = dy * l, inner = math.max(0.0, h - half), outer = h + half;
    final full = _feather <= 0 ? 255 : (math.min(1.0, wide / _feather) * 255).round();
    final o = out, xy = o.xy, ink = o.ink, index = o.index, first = o.points;
    var p = first * 2, c = o.corners;
    for (var i = 0; i < 6; i++) {
      final a = _capCos[i], b = _capSin[i], rx = ux * a - uy * b, ry = uy * a + ux * b, at = first + i * 2;
      xy[p++] = x + rx * inner;
      xy[p++] = y + ry * inner;
      xy[p++] = x + rx * outer;
      xy[p++] = y + ry * outer;
      ink[at] = full;
      ink[at + 1] = 0;
      if (i == 0) continue;
      index[c++] = at - 2;
      index[c++] = at;
      index[c++] = at - 1;
      index[c++] = at;
      index[c++] = at + 1;
      index[c++] = at - 1;
      if (i == 1) continue;
      index[c++] = first;
      index[c++] = at - 2;
      index[c++] = at;
    }
    o.points = first + 12;
    o.corners = c;
  }

  static final _capCos = [for (var i = -5; i < 6; i += 2) math.cos(i * math.pi / 10)];
  static final _capSin = [for (var i = -5; i < 6; i += 2) math.sin(i * math.pi / 10)];
}
