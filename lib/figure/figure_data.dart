import 'dart:convert' show ascii;
import 'dart:math' as math;
import 'dart:typed_data';

enum FigureMode { rep, loop, hold }

class FigureStroke {
  FigureStroke(this.corners, this.uv, this.width, this.crease, this.fine);
  final Uint16List corners;
  final Float32List uv, width;
  final bool crease, fine;
}

class FigureFold {
  FigureFold(this.joint, this.above, this.below, this.axisAbove, this.axisBelow, this.verts);
  final int joint, above, below;
  final Float32List axisAbove, axisBelow;
  final Uint16List verts;
}

class FigureEdge {
  FigureEdge(this.points, this.left, this.right, this.light);
  final Float32List points, left, right;
  final bool light;
  late final bool closed = _joined();

  bool _joined() {
    final n = points.length;
    if (n < 12) return false;
    final x = points[0] - points[n - 3], y = points[1] - points[n - 2], z = points[2] - points[n - 1];
    return x * x + y * y + z * z < 1e-7;
  }
}

class FigureMesh {
  FigureMesh(this.points, this.normals, this.tris, this.lines, {Float32List? lift, Float32List? soft})
    : lift = lift ?? Float32List(0),
      soft = soft ?? Float32List(0) {
    final sides = _sidesOf(tris, points.length ~/ 3);
    edges = sides.$1;
    edgeCount = sides.$2;
  }
  final Float32List points, normals, lift, soft;
  final Uint16List tris;
  final List<FigureEdge> lines;
  late final Int32List edges;
  late final int edgeCount;
  int get count => points.length ~/ 3;
}

(Int32List, int) _sidesOf(Uint16List tris, int verts) {
  final out = Int32List(tris.length), head = Int32List(verts)..fillRange(0, verts, -1);
  final next = Int32List(tris.length), other = Int32List(tris.length);
  var n = 0;
  for (var k = 0; k < tris.length; k += 3) {
    for (var e = 0; e < 3; e++) {
      final a = tris[k + e], b = tris[k + (e + 1) % 3], lo = a < b ? a : b, hi = a < b ? b : a;
      var i = head[lo];
      while (i >= 0 && other[i] != hi) {
        i = next[i];
      }
      if (i < 0) {
        i = n++;
        other[i] = hi;
        next[i] = head[lo];
        head[lo] = i;
      }
      out[k + e] = i;
    }
  }
  return (out, n);
}

class _Reader {
  _Reader(this.data, [this.at = 0]);
  final ByteData data;
  int at;

  int u8() => data.getUint8(at++);
  int u16() => data.getUint16((at += 2) - 2, Endian.little);
  int u32() => data.getUint32((at += 4) - 4, Endian.little);
  double f32() => data.getFloat32((at += 4) - 4, Endian.little);
  void even() => at += at & 1;

  Float32List shorts(int n, double scale) {
    final out = Float32List(n);
    for (var i = 0; i < n; i++, at += 2) {
      out[i] = data.getInt16(at, Endian.little) / scale;
    }
    return out;
  }

  Float32List floats(int n) {
    final out = Float32List(n);
    for (var i = 0; i < n; i++, at += 4) {
      out[i] = data.getFloat32(at, Endian.little);
    }
    return out;
  }

  Uint16List words(int n) {
    final out = Uint16List(n);
    for (var i = 0; i < n; i++, at += 2) {
      out[i] = data.getUint16(at, Endian.little);
    }
    return out;
  }

  Uint8List bytes(int n) {
    final out = Uint8List(n);
    for (var i = 0; i < n; i++) {
      out[i] = data.getUint8(at++);
    }
    return out;
  }
}

class FigureBody {
  FigureBody._(
    this.mesh,
    this.parents,
    this.offsets,
    this.rest,
    this.counts,
    this.bones,
    this.weights,
    this.folds,
    this.strokes,
  );

  factory FigureBody.read(ByteData data) {
    final r = _Reader(data, 4);
    final nv = r.u16(), nt = r.u16(), nb = r.u16(), ns = r.u16();
    final parents = Int8List(nb);
    for (var i = 0; i < nb; i++) {
      parents[i] = data.getInt8(r.at++);
    }
    final offsets = r.floats(nb * 3), rest = r.floats(nb * 3), points = r.shorts(nv * 3, 16000);
    r.even();
    final nw = r.u32(), counts = r.bytes(nv), bones = r.bytes(nw);
    r.even();
    final weights = Float32List(nw);
    for (var i = 0; i < nw; i++) {
      weights[i] = r.u16() / 65535;
    }
    final tris = r.words(nt * 3), lift = Float32List(nv);
    for (var i = 0; i < nv; i++) {
      lift[i] = r.u8() / 1000;
    }
    final soft = Float32List(nv);
    for (var i = 0; i < nv; i++) {
      soft[i] = r.u8() / 255;
    }
    r.even();
    final folds = [
      for (var i = r.u16(); i > 0; i--)
        () {
          final n = r.u16(), j = r.u8(), a = r.u8(), b = r.u8();
          r.at++;
          return FigureFold(j, a, b, r.floats(3), r.floats(3), r.words(n));
        }(),
    ];
    final strokes = [
      for (var i = 0; i < ns; i++)
        () {
          final n = r.u8(), kind = r.u8();
          return FigureStroke(
            r.words(n * 3),
            r.shorts(n * 2, 30000),
            Float32List.fromList([for (final w in r.words(n)) w / 8000]),
            kind & 1 != 0,
            kind & 2 != 0,
          );
        }(),
    ];
    return FigureBody._(
      FigureMesh(points, Float32List(nv * 3), tris, const [], lift: lift, soft: soft),
      parents,
      offsets,
      rest,
      counts,
      bones,
      weights,
      folds,
      strokes,
    );
  }

  final FigureMesh mesh;
  final Int8List parents;
  final Float32List offsets, rest, weights;
  final Uint8List counts, bones;
  final List<FigureFold> folds;
  final List<FigureStroke> strokes;
  int get joints => parents.length;
}

class FigureGear {
  FigureGear.read(ByteData data) : _data = data {
    final r = _Reader(data, 4), n = r.u16();
    for (var i = 0; i < n; i++) {
      _starts.add(r.at);
      final nv = r.u16(), nt = r.u16(), nl = r.u16();
      r.at += nv * 12 + nt * 6;
      for (var k = 0; k < nl; k++) {
        final np = r.u8(), kind = r.u8();
        r.at += np * 6 + (kind & 1 != 0 ? np : 1) * 12;
      }
    }
  }
  final ByteData _data;
  final _starts = <int>[];
  final _made = <int, FigureMesh>{};

  int get length => _starts.length;

  FigureMesh operator [](int id) => _made[id] ??= () {
    final r = _Reader(_data, _starts[id]), nv = r.u16(), nt = r.u16(), nl = r.u16();
    final points = r.shorts(nv * 3, 10000), normals = r.shorts(nv * 3, 30000), tris = r.words(nt * 3);
    final lines = <FigureEdge>[];
    for (var k = 0; k < nl; k++) {
      final np = r.u8(), kind = r.u8(), each = kind & 1 != 0, p = r.shorts(np * 3, 10000);
      final a = r.shorts((each ? np : 1) * 3, 30000), b = r.shorts((each ? np : 1) * 3, 30000);
      lines.add(FigureEdge(p, each ? a : _spread(a, np), each ? b : _spread(b, np), kind & 2 != 0));
    }
    return FigureMesh(points, normals, tris, lines);
  }();
}

Float32List _spread(Float32List one, int n) {
  final out = Float32List(n * 3);
  for (var i = 0; i < n * 3; i++) {
    out[i] = one[i % 3];
  }
  return out;
}

class FigurePart {
  FigurePart(this.mesh, this.turns, this.moves);
  final FigureMesh mesh;
  final Float32List turns, moves;
}

class FigureWire {
  FigureWire(this.radius, this.points, this.count);
  final double radius;
  final Float32List points;
  final int count;
}

class FigureFrame {
  FigureFrame(this.left, this.top, this.right, this.bottom);
  final double left, top, right, bottom;
  double get wide => right - left;
  double get high => bottom - top;
  double get middleX => (left + right) / 2;
  double get middleY => (top + bottom) / 2;
}

class FigureMotion {
  FigureMotion._(
    this.mode,
    this.lift,
    this.keys,
    this.yaw,
    this.pitch,
    this.size,
    this.frame,
    this.seconds,
    this.still,
    this.stillFrame,
    this.pelvis,
    this.root,
    this.turns,
    this.parts,
    this.wires,
  );

  final FigureMode mode;

  final double lift;
  final int keys;
  final double yaw, pitch, size, seconds, still;
  final FigureFrame frame, stillFrame;
  final Float32List pelvis, root;
  final List<Float32List> turns;
  final List<FigurePart> parts;
  final List<FigureWire> wires;

  static const _lifts = [0.0, 0.25, -0.25, 0.5, -0.5];

  static FigureMotion _read(ByteData data, int at, int joints, FigureGear gear) {
    final r = _Reader(data, at),
        kind = r.u8(),
        mode = FigureMode.values[kind & 3],
        keys = r.u8(),
        np = r.u8(),
        nw = r.u8();
    final h = r.floats(13), flags = r.u8(), sparse = r.u8() != 0;
    final pelvis = r.shorts((flags & 1 != 0 ? 1 : keys) * 3, 10000),
        root = r.shorts((flags & 2 != 0 ? 1 : keys) * 4, 32000);
    final bits = r.bytes((joints + 7) >> 3),
        few = sparse ? r.bytes((joints + 7) >> 3) : null,
        turns = <Float32List>[Float32List(0)];
    final loop = mode == FigureMode.loop, some = loop ? keys ~/ 4 : (keys - 1) ~/ 4 + 1;
    for (var j = 1; j < joints; j++) {
      final thin = few != null && few[j >> 3] >> (j & 7) & 1 != 0;
      final n = thin
              ? some
              : bits[j >> 3] >> (j & 7) & 1 != 0
              ? keys
              : 1,
          out = Float32List(n * 4);
      for (var i = 0; i < n; i++) {
        final x = data.getInt16(r.at, Endian.little) / 32000,
            y = data.getInt16(r.at + 2, Endian.little) / 32000,
            z = data.getInt16(r.at + 4, Endian.little) / 32000;
        r.at += 6;
        out[i * 4] = math.sqrt(math.max(0, 1 - x * x - y * y - z * z));
        out[i * 4 + 1] = x;
        out[i * 4 + 2] = y;
        out[i * 4 + 3] = z;
      }
      turns.add(thin ? _filled(out, keys, loop) : out);
    }
    final parts = <FigurePart>[];
    for (var i = 0; i < np; i++) {
      final id = r.u16(), fixed = r.u8();
      r.at++;
      final q = r.shorts((fixed & 1 != 0 ? 1 : keys) * 4, 32000);
      parts.add(FigurePart(gear[id], q, r.shorts((fixed & 2 != 0 ? 1 : keys) * 3, 10000)));
    }
    final wires = <FigureWire>[];
    for (var i = 0; i < nw; i++) {
      final radius = r.u16() / 10000, n = r.u8(), one = r.u8() != 0;
      wires.add(FigureWire(radius, r.shorts((one ? 1 : keys) * n * 3, 10000), n));
    }
    return FigureMotion._(
      mode,
      _lifts[kind >> 2],
      keys,
      h[0],
      h[1],
      h[2],
      FigureFrame(h[3], h[4], h[5], h[6]),
      h[7],
      h[8],
      FigureFrame(h[9], h[10], h[11], h[12]),
      pelvis,
      root,
      turns,
      parts,
      wires,
    );
  }
}

Float32List _filled(Float32List from, int keys, bool loop) {
  final n = from.length ~/ 4, out = Float32List(keys * 4);
  for (var i = 0; i < keys; i++) {
    final a = i ~/ 4, f = i % 4 / 4, f2 = f * f, f3 = f2 * f;
    final w = [
      -0.5 * f + f2 - 0.5 * f3,
      1 - 2.5 * f2 + 1.5 * f3,
      0.5 * f + 2 * f2 - 1.5 * f3,
      -0.5 * f2 + 0.5 * f3,
    ];
    var long = 0.0;
    for (var c = 0; c < 4; c++) {
      var v = 0.0;
      for (var k = 0; k < 4; k++) {
        final at = loop ? (a + k - 1 + n) % n : math.min(n - 1, math.max(0, a + k - 1));
        v += w[k] * from[at * 4 + c];
      }
      out[i * 4 + c] = v;
      long += v * v;
    }
    long = 1 / math.sqrt(long);
    for (var c = 0; c < 4; c++) {
      out[i * 4 + c] *= long;
    }
  }
  return out;
}

class FigureMoves {
  FigureMoves.read(this._data, this._joints, this._gear) {
    final r = _Reader(_data, 4), n = r.u16(), base = r.u32();
    for (var i = 0; i < n; i++) {
      final len = r.u8(), name = ascii.decode(_data.buffer.asUint8List(_data.offsetInBytes + r.at, len));
      r.at += len;
      _starts[name] = base + r.u32();
    }
  }
  final ByteData _data;
  final int _joints;
  final FigureGear _gear;
  final _starts = <String, int>{};

  Iterable<String> get names => _starts.keys;
  bool has(String slug) => _starts.containsKey(slug);
  FigureMotion? read(String slug) => switch (_starts[slug]) {
    null => null,
    final at => FigureMotion._read(_data, at, _joints, _gear),
  };
}
