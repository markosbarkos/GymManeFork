import 'dart:convert'; import 'dart:io'; import 'dart:typed_data'; import 'dart:math' as math;
import 'figure_data.dart'; import 'engine_full.dart';
ByteData rd(String n) => ByteData.sublistView(File('/home/user/wt12/demo/assets/figure/$n').readAsBytesSync());
Float32List fl(Object o) => Float32List.fromList([for (final v in o as List) (v as num).toDouble()]);
void main(List<String> a) {
  final body = FigureBody.read(rd('body.bin')), gear = FigureGear.read(rd('gear.bin')), moves = FigureMoves.read(rd('moves.bin'), body.joints, gear);
  final out = <String, Object>{}, scenes = jsonDecode(File('scenes.json').readAsStringSync()) as Map, any = moves.read('leg-press') ?? moves.read(moves.names.first)!;
  void one(String id, FigureMotion m, double line, double size) {
    var k = size / 3, cx = 0.0, cy = 0.0; late FigureEngine e;
    for (var turn = 0; turn < 3; turn++) {
      e = FigureEngine(body); final w = turn == 0 ? size * 2.4 : size + 60, h = w;
      e.draw(m, 0, width: w, height: h, scale: k, centerX: cx, centerY: cy, line: line, feather: 0, detail: turn == 0 ? 440 : size + 60 > 1000 ? 1000 : size + 60, fine: true);
      final o = e.out; if (o.corners == 0) { stderr.writeln('empty $id'); return; }
      var x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9; for (var i = 0; i < o.corners; i++) { final p = o.index[i]; final x = o.xy[p * 2], y = o.xy[p * 2 + 1]; x0 = math.min(x0, x); x1 = math.max(x1, x); y0 = math.min(y0, y); y1 = math.max(y1, y); }
      if (turn == 2) break; cx += ((x0 + x1) / 2 - w / 2) / k; cy += ((y0 + y1) / 2 - h / 2) / k; k *= size / math.max(x1 - x0, y1 - y0);
    }
    final o = e.out; out[id] = {'s': size + 60, 'xy': o.xy.sublist(0, o.points * 2).map((v) => double.parse(v.toStringAsFixed(1))).toList(), 'ix': o.index.sublist(0, o.corners).toList()};
  }
  one('man', FigureMotion.only(moves.read('jumping-jack')!, 0, 3, null), 4.2, 1000); one('man2', FigureMotion.only(moves.read('jumping-jack')!, -24, 3, null), 4.2, 1000);
  File('m.json').writeAsStringSync(jsonEncode(out));
}
