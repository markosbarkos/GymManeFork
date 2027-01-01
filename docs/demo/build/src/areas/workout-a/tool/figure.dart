import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:fig/figure_data.dart';
import 'package:fig/figure_engine.dart';

@JS('__fig')
external set _fig(JSObject o);

@JSExport()
class Fig {
  late FigureBody _body;
  late FigureMoves _moves;
  final _read = <String, FigureMotion>{};
  void load(JSArrayBuffer raw) {
    final b = raw.toDart, h = ByteData.view(b, 0, 12);
    final x = h.getUint32(0, Endian.little), y = h.getUint32(4, Endian.little), z = h.getUint32(8, Endian.little);
    _body = FigureBody.read(ByteData.view(b, 12, x));
    _moves = FigureMoves.read(ByteData.view(b, 12 + x + y, z), _body.joints, FigureGear.read(ByteData.view(b, 12 + x, y)));
  }

  FigureMotion? _of(String id) {
    final m = _read.remove(id) ?? _moves.read(id);
    if (m != null) {
      _read[id] = m;
      if (_read.length > 24) _read.remove(_read.keys.first);
    }
    return m;
  }

  bool has(String id) => _moves.has(id);
  // mode 0 there and back, 1 round and round, 2 held
  JSArray<JSNumber> facts(String id) {
    final m = _of(id)!;
    return [m.mode.index.toJS, m.lift.toJS, m.seconds.toJS, m.still.toJS].toJS;
  }

  JSObject pen() => createJSInteropWrapper(FigPen(this, FigureEngine(_body)));
}

@JSExport()
class FigPen {
  FigPen(this._fig, this._engine);
  final Fig _fig;
  final FigureEngine _engine;
  double w = 0, h = 0;
  int points = 0, corners = 0;
  JSFloat32Array get xy => _engine.out.xy.toJS;
  JSUint8Array get ink => _engine.out.ink.toJS;
  JSUint16Array get index => _engine.out.index.toJS;

  void draw(String id, double phase, double wide, double high, double pad, double dpr, double since, bool still) {
    final m = _fig._of(id)!, side = math.min(wide, high), frame = still ? m.stillFrame : m.frame, edge = side * pad * 2;
    final fit = math.min((wide - edge) / frame.wide, (high - edge) / frame.high);
    final scale = math.min(fit, side * 0.56) * m.size, line = math.max(0.6 / dpr, side * 0.0041);
    points = corners = 0;
    if (scale <= 0) return;
    w = frame.wide * scale + line * 16;
    h = frame.high * scale + line * 16;
    _engine.draw(m, phase,
        width: w, height: h, scale: scale, centerX: frame.middleX, centerY: frame.middleY, line: line, feather: 1 / dpr,
        detail: math.min(440, math.max(w, h) * dpr), fine: side * dpr >= 300, since: since);
    points = _engine.out.points;
    corners = _engine.out.corners;
  }
}

void main() => _fig = createJSInteropWrapper(Fig());
