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
  late final Int32List age = Int32List(mesh.count);
  late final Float32List ink = Float32List(mesh.count),
      bold = Float32List(mesh.count),
      sum = Float32List(mesh.count),
      nextInk = Float32List(mesh.count),
      nextBold = Float32List(mesh.count);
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
  int _dw = 0, _dh = 0;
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
      _wasBold = Float64List(12000);
  late final Float32List _ripe = Float32List(
    [for (final f in body.strokes) f.width.length].fold(0, (a, b) => a + b),
  );
  final _full = Float32List(400);
  int _frame = 0;
  double _blend = 1, _fall = 1;
  final _px = Float64List(400),
      _py = Float64List(400),
      _pz = Float64List(400),
      _pf = Float64List(400),
      _pw = Float64List(400);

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
    if (_depth.length != _dw * _dh) _depth = Float32List(_dw * _dh);
    _depth.fillRange(0, _depth.length, _far);
    final same = identical(m, _last);
    _frame += since > 0 && since < 0.2 && same ? 1 : 2;
    _blend = since > 0 && since < 0.2 && same ? 1 - math.exp(-since / 0.035) : 1;
    _fall = _blend < 1 ? 1 - math.exp(-since / 0.012) : 1;
    _gather(m);
    _camera(m);
    _weigh(m, phase);
    _pose(m);
    _dress();
    _raster(_skin, true);
    for (var i = 0; i < _parts.length; i++) {
      _setPart(m.parts[i], _parts[i]);
      _raster(_parts[i], false);
    }
    var r = 0;
    for (final w in m.wires) {
      if (w.radius <= 0.010) continue;
      _setRope(w, _ropes[r]);
      _raster(_ropes[r++], false);
    }
    final tiny = math.max(width, height) * 0.02;
    _outline(_skin, tiny);
    for (final p in _parts) {
      _outline(p, tiny * 0.45);
    }
    for (final p in _ropes) {
      _outline(p, tiny * 0.45);
    }
    _strokes(fine);
    _parts.forEach(_edges);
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
  List<_Shape> _parts = const [], _ropes = const [];

  void _gather(FigureMotion m) {
    if (identical(m, _last)) return;
    _last = m;
    _parts = [for (final p in m.parts) _Shape(p.mesh)];
    _ropes = [
      for (final w in m.wires)
        if (w.radius > 0.010) _Shape(_ropeMesh(w.count)),
    ];
  }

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

  void _raster(_Shape s, bool cull) {
    final p = s.screen, t = s.mesh.tris, zb = _depth, w = _dw, h = _dh, q = _q;
    for (var i = 0; i < t.length; i += 3) {
      final a = t[i] * 3, b = t[i + 1] * 3, c = t[i + 2] * 3;
      final ax = p[a] * q,
          ay = p[a + 1] * q,
          bx = p[b] * q,
          by = p[b + 1] * q,
          cx = p[c] * q,
          cy = p[c + 1] * q;
      final area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
      if (cull ? area >= -1e-7 : area.abs() < 1e-7) continue;
      final lx = ax < bx ? (ax < cx ? ax : cx) : (bx < cx ? bx : cx),
          hx = ax > bx ? (ax > cx ? ax : cx) : (bx > cx ? bx : cx);
      final ly = ay < by ? (ay < cy ? ay : cy) : (by < cy ? by : cy),
          hy = ay > by ? (ay > cy ? ay : cy) : (by > cy ? by : cy);
      if (hx < 0 || hy < 0 || lx > w || ly > h) continue;
      var x0 = (lx + 0.5).floor(), x1 = (hx - 0.5).ceil(), y0 = (ly + 0.5).floor(), y1 = (hy - 0.5).ceil();
      if (x0 > 0) x0--;
      if (y0 > 0) y0--;
      if (x0 < 0) x0 = 0;
      if (y0 < 0) y0 = 0;
      if (x1 >= w) x1 = w - 1;
      if (y1 >= h) y1 = h - 1;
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
            if (z > zb[o]) zb[o] = z;
          }
          u += ux;
          v += vx;
        }
        ur += uy;
        vr += vy;
      }
    }
  }

  double _gapInk = 0, _gapBold = 0;
  bool _solid = false;

  void _beyond(double x, double y, double z, double lift) {
    final fx = x - 0.5, fy = y - 0.5, i = fx.floor(), j = fy.floor(), a = fx - i, b = fy - j;
    for (var k = 0; k < 4; k++) {
      final c = i + (k & 1), r = j + (k >> 1), w = (k & 1 == 0 ? 1 - a : a) * (k < 2 ? 1 - b : b);
      final d = c < 0 || r < 0 || c >= _dw || r >= _dh ? _far : _depth[r * _dw + c], gap = z - d;
      if (gap <= -0.008) continue;
      final open = gap >= -0.002 ? 1.0 : _ease(-0.008, -0.002, gap);
      final g = gap + lift;
      _gapInk += g >= 0.018 ? w * open : w * open * _ease(0.005, 0.018, g);
      _gapBold += g >= 0.050 ? w : w * _ease(0.012, 0.050, g);
    }
  }

  bool _covered = false;

  double _clear(double x, double y, double z) {
    final fx = x - 0.5,
        fy = y - 0.5,
        i = fx.floor(),
        j = fy.floor(),
        a = fx - i,
        b = fy - j,
        from = _solid ? 0.005 : 0.014,
        over = _solid ? 0.006 : 0.012;
    var sum = 0.0;
    _covered = true;
    for (var k = 0; k < 4; k++) {
      final c = i + (k & 1), r = j + (k >> 1), w = (k & 1 == 0 ? 1 - a : a) * (k < 2 ? 1 - b : b);
      final d = (c < 0 || r < 0 || c >= _dw || r >= _dh ? _far : _depth[r * _dw + c]) - z - from;
      if (d < 0.03) _covered = false;
      if (d <= 0) {
        sum += w;
      } else if (d < over) {
        sum += w * (1 - d / over);
      }
    }
    return _ease(0.20, 0.65, sum);
  }

  void _judge(double x, double y, double z, double nx, double ny, double lift) {
    _gapInk = 0;
    _gapBold = 0;
    final px = x * _q, py = y * _q;
    _beyond(px + nx * 1.4, py + ny * 1.4, z, lift);
    _beyond(px + nx * 2.1, py + ny * 2.1, z, lift);
    _beyond(px + nx * 2.8, py + ny * 2.8, z, lift);
    _gapInk = _ease(0.10, 1.5, _gapInk);
    _gapBold = _ease(0.10, 1.9, _gapBold);
    final at = _solid ? 1.1 : 0.8;
    _gapInk *= _clear(px + nx * at, py + ny * at, z);
  }

  void _outline(_Shape s, double tiny) {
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
    var made = 0;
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
    _remember(s, made);
    _seen.fillRange(0, made, 0);
    for (var pass = 0; pass < 2; pass++) {
      for (var i = 0; i < made; i++) {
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
        if (k > 2 || _solid && k > 1) _ink(k, true, tiny);
      }
    }
  }

  int _along(int k, int back, int at) {
    final c = _cross, o = at * 8;
    if (back >= 0) {
      final b = back * 8, dx = c[o] - c[b], dy = c[o + 1] - c[b + 1], len = math.sqrt(dx * dx + dy * dy) * _q;
      if (len > 5) {
        final cut = math.min(60, (len / 3).ceil());
        for (var i = 1; i < cut; i++) {
          final u = i / cut,
              x = c[b] + dx * u,
              y = c[b + 1] + dy * u,
              nx = c[b + 3] + (c[o + 3] - c[b + 3]) * u,
              ny = c[b + 4] + (c[o + 4] - c[b + 4]) * u,
              l = 1 / (math.sqrt(nx * nx + ny * ny) + 1e-9);
          _judge(x, y, c[b + 2] + (c[o + 2] - c[b + 2]) * u, nx * l, ny * l, c[b + 5]);
          _x[k] = x;
          _y[k] = y;
          _w[k++] = _gapInk <= 0
              ? 0
              : (1 + c[b + 6] * _gapBold) * math.sqrt(_gapInk * math.sqrt(_gapInk)) * _line;
        }
      }
    }
    final ink = _inkOf[at];
    _x[k] = c[o];
    _y[k] = c[o + 1];
    _w[k++] = ink <= 0.003 ? 0 : (1 + c[o + 6] * _boldOf[at]) * math.sqrt(ink * math.sqrt(ink)) * _line;
    return k;
  }

  void _remember(_Shape s, int made) {
    final c = _cross,
        ends = _ends,
        age = s.age,
        ink = s.ink,
        bold = s.bold,
        now = _frame,
        live = _blend < 1 && !_solid;
    for (var i = 0; i < made; i++) {
      final o = i * 8;
      _judge(c[o], c[o + 1], c[o + 2], c[o + 3], c[o + 4], c[o + 5]);
      var a = _gapInk, b = _gapBold;
      if (live) {
        final p = ends[i * 2],
            q = ends[i * 2 + 1],
            u = c[o + 7],
            wp = age[p] == now - 1 ? 1 - u + 1e-3 : 0.0,
            wq = age[q] == now - 1 ? u + 1e-3 : 0.0,
            sum = wp + wq;
        _wasInk[i] = sum > 0 ? (ink[p] * wp + ink[q] * wq) / sum : -1;
        _wasBold[i] = sum > 0 ? (bold[p] * wp + bold[q] * wq) / sum : b;
      }
      _inkOf[i] = _covered ? -1 : a;
      _boldOf[i] = b;
    }
    if (live) {
      final nb = _link, was = _wasInk, wide = _wasBold;
      for (var pass = 0; pass < 4; pass++) {
        for (var i = 0; i < made; i++) {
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
      for (var i = 0; i < made; i++) {
        final from = was[i] < 0 ? 0.0 : was[i], a = _inkOf[i];
        _inkOf[i] = a < 0 ? 0 : from + (a - from) * (a < from ? _fall : _blend);
        _boldOf[i] = wide[i] + (_boldOf[i] - wide[i]) * _blend;
      }
    }
    if (_solid) return;
    for (var i = 0; i < made; i++) {
      if (_inkOf[i] < 0) _inkOf[i] = 0;
    }
    final sum = s.sum, a2 = s.nextInk, b2 = s.nextBold;
    for (var i = 0; i < made; i++) {
      for (var k = 0; k < 2; k++) {
        final v = ends[i * 2 + k];
        sum[v] = 0;
        a2[v] = 0;
        b2[v] = 0;
      }
    }
    for (var i = 0; i < made; i++) {
      final u = c[i * 8 + 7];
      for (var k = 0; k < 2; k++) {
        final v = ends[i * 2 + k], w = (k == 0 ? 1 - u : u) + 1e-3;
        sum[v] += w;
        a2[v] += _inkOf[i] * w;
        b2[v] += _boldOf[i] * w;
      }
    }
    for (var i = 0; i < made; i++) {
      for (var k = 0; k < 2; k++) {
        final v = ends[i * 2 + k];
        if (age[v] == now) continue;
        age[v] = now;
        ink[v] = a2[v] / sum[v];
        bold[v] = b2[v] / sum[v];
      }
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
  bool _slope = false;

  double _shown(double x, double y, double z, double f) {
    final face = _ease(_lo, _hi, f);
    if (face <= 0) return 0;
    var s = _slack;
    if (_slope) {
      final c = f.clamp(0.24, 1.0);
      s += _perPixel * 0.9 * math.sqrt(1 - c * c) / c;
    }
    return face * _open(x, y, z, s);
  }

  void _grow(Float32List ripe, int at, double seen) {
    final was = ripe[at], up = seen > 0.02;
    ripe[at] = _blend >= 1 ? (up ? 1 : 0) : was + ((up ? 1 : 0) - was) * (up ? _blend : _fall);
  }

  void _trace(int n, bool smooth, double tiny, Float32List ripe, int at0) {
    var k = 0, a0 = _shown(_px[0], _py[0], _pz[0], _pf[0]);
    _grow(ripe, at0, a0);
    void put(double x, double y, double w, double a) {
      if (k > 8980) return;
      _x[k] = x;
      _y[k] = y;
      _w[k++] = a <= 0 ? 0 : w * math.sqrt(a * math.sqrt(a)) * _line;
    }

    var r0 = ripe[at0];
    put(_px[0], _py[0], _pw[0], a0 * r0);
    for (var i = 1; i < n; i++) {
      final end = _shown(_px[i], _py[i], _pz[i], _pf[i]);
      _grow(ripe, at0 + i, end);
      final r1 = ripe[at0 + i], dr = r1 - r0;
      final x0 = _px[i - 1], y0 = _py[i - 1], z0 = _pz[i - 1], f0 = _pf[i - 1], w0 = _pw[i - 1];
      final dx = _px[i] - x0,
          dy = _py[i] - y0,
          dz = _pz[i] - z0,
          df = _pf[i] - f0,
          dw = _pw[i] - w0,
          len = math.sqrt(dx * dx + dy * dy) * _q;
      final cut = len > 4 ? math.min(120, (len / 3).ceil()) : 1;
      for (var c = 1; c <= cut; c++) {
        final u1 = c / cut,
            a1 = c == cut ? end : _shown(x0 + dx * u1, y0 + dy * u1, z0 + dz * u1, f0 + df * u1);
        if ((a0 - a1).abs() > 0.3 && len / cut > 1.2) {
          var lo = (c - 1) / cut, hi = u1;
          final mid = (a0 + a1) / 2, u0 = lo;
          for (var s = 0; s < 5; s++) {
            final m = (lo + hi) / 2, a = _shown(x0 + dx * m, y0 + dy * m, z0 + dz * m, f0 + df * m);
            if (a > mid == a0 > mid) {
              lo = m;
            } else {
              hi = m;
            }
          }
          final at = (lo + hi) / 2, off = 0.9 / len;
          for (final u in [at - off, at, at + off]) {
            if (u <= u0 + 0.002 || u >= u1 - 0.002) continue;
            put(
              x0 + dx * u,
              y0 + dy * u,
              w0 + dw * u,
              _shown(x0 + dx * u, y0 + dy * u, z0 + dz * u, f0 + df * u) * (r0 + dr * u),
            );
          }
          if (c < cut) put(x0 + dx * u1, y0 + dy * u1, w0 + dw * u1, a1 * (r0 + dr * u1));
        } else if (c < cut && (a0 - a1).abs() > 0.03) {
          put(x0 + dx * u1, y0 + dy * u1, w0 + dw * u1, a1 * (r0 + dr * u1));
        }
        a0 = a1;
      }
      r0 = r1;
      put(_px[i], _py[i], _pw[i], a0 * r1);
    }
    _ink(k, smooth, tiny);
  }

  void _strokes(bool fine) {
    final v = _skin.view, n = _skin.normal;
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

  void _edges(_Shape s) {
    final r = s.turn, m = s.move;
    _slack = 0.005;
    _slope = true;
    _lo = 0;
    _hi = 0.08;
    var at = 0;
    for (final e in s.mesh.lines) {
      final from = at;
      at += e.points.length ~/ 3;
      final p = e.points, a = e.left, b = e.right, count = p.length ~/ 3, light = e.light ? 0.95 : 1.0;
      var any = false;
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
        final s = _distance / (_distance - mz) * _k, top = fa > fb ? fa : fb, low = fa > fb ? fb : fa;
        _px[i] = _ox + mx * s;
        _py[i] = _oy - my * s;
        _pz[i] = mz;
        _pf[i] = top;
        _pw[i] = (_bold - (_bold - 1) * _ease(-0.02, 0.12, low)) * light;
        if (top > 0) any = true;
      }
      if (any) {
        _trace(count, false, 0, s.ripe, from);
      } else {
        s.ripe.fillRange(from, at, 0);
      }
    }
    _slope = false;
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
    final x = _x, y = _y, w = _w, near = 1 / _q > 1.4 ? 1.0 : 0.8 / _q;
    final closed = n > 3 && (x[0] - x[n - 1]).abs() + (y[0] - y[n - 1]).abs() < 1e-3;
    var k = 1;
    for (var i = 1; i < n - 1; i++) {
      final dx = x[i] - x[k - 1], dy = y[i] - y[k - 1];
      if (dx * dx + dy * dy < near * near && !(w[i] <= 0 && w[k - 1] > 0) && !(w[i] > 0 && w[k - 1] <= 0))
        continue;
      x[k] = x[i];
      y[k] = y[i];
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
        x[i] = 0.25 * ax + 0.5 * bx + 0.25 * x[i + 1];
        y[i] = 0.25 * ay + 0.5 * by + 0.25 * y[i + 1];
        w[i] = 0.25 * aw + 0.5 * bw + 0.25 * w[i + 1];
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
    for (var i = 0; i < n;) {
      if (w[i] <= keep) {
        i++;
        continue;
      }
      var j = i;
      while (j + 1 < n && w[j + 1] > keep) {
        j++;
      }
      final from = i > 0 ? i - 1 : 0, to = j + 1 < n ? j + 1 : n - 1;
      if (to > from) _curve(from, to, smooth, tiny, closed && from == 0 && to == n - 1);
      i = j + 1;
    }
  }

  void _curve(int from, int to, bool smooth, double tiny, bool closed) {
    final x = _x, y = _y, w = _w;
    var fade = 1.0;
    if (tiny > 0) {
      var len = 0.0;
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
    if (tiny > 0 && !closed && !_solid) {
      final reach = _line * 5;
      for (var side = 0; side < 2; side++) {
        var d = 0.0;
        for (var i = 0; i < k && d < reach; i++) {
          final a = side == 0 ? i : k - 1 - i, b = side == 0 ? i + 1 : k - 2 - i;
          sw[a] *= 0.15 + 0.85 * _ease(0, reach, d);
          if (b < 0 || b >= k) break;
          final dx = sx[b] - sx[a], dy = sy[b] - sy[a];
          d += math.sqrt(dx * dx + dy * dy);
        }
      }
    }
    _strip(sx, sy, sw, 0, k - 1, fade, closed);
  }

  void _strip(Float64List x, Float64List y, Float64List w, int from, int to, double fade, bool closed) {
    final o = out;
    if (o.points + (to - from + 1) * 4 > 65000) return;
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
    var made = 0;
    for (var i = from; i <= to; i++) {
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
      if (made > 0) {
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
      a += 4;
      made++;
      nx = mx;
      ny = my;
    }
    o.points = a;
    o.corners = c;
  }
}
