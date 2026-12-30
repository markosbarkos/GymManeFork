import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:gymmane/figure/figure_data.dart';
import 'package:gymmane/figure/figure_engine.dart';

ByteData load(String file) => ByteData.sublistView(File(file).readAsBytesSync());

void main(List<String> args) {
  final dir = args[0], size = double.parse(args[1]), out = args[2];
  final soft = double.parse(Platform.environment['FEATHER'] ?? '1');
  final body = FigureBody.read(load('$dir/body.bin'));
  final gear = FigureGear.read(load('$dir/gear.bin'));
  final moves = FigureMoves.read(load('$dir/moves.bin'), body.joints, gear);
  final engine = FigureEngine(body);
  final sink = BytesBuilder(copy: true);
  for (final item in args.skip(3)) {
    final [slug, moments] = item.split('@');
    final m = moves.read(slug);
    if (m == null) {
      stderr.writeln('There is no movement called $slug');
      exit(1);
    }
    for (final moment in moments.split(',')) {
      final still = moment == 'still', f = still ? m.stillFrame : m.frame;
      final room = (still ? 0.86 : 0.9) * size;
      engine.draw(
        m,
        still ? m.still : double.parse(moment),
        width: size,
        height: size,
        scale: math.min(room / math.max(f.wide, f.high), 0.56 * size) * m.size,
        centerX: f.middleX,
        centerY: f.middleY,
        line: math.max(still ? 0.6 / 2.6 : 0.55, size * 0.0041),
        feather: still ? 1 / 2.6 : soft,
        detail: still ? size * 2.6 : math.min(440, size / soft),
        fine: still ? size * 2.6 >= 300 : size >= 260,
      );
      final o = engine.out;
      sink.add(Uint8List.sublistView(Uint32List.fromList([o.points, o.corners])));
      sink.add(Uint8List.sublistView(Float32List.sublistView(o.xy, 0, o.points * 2)));
      sink.add(Uint8List.sublistView(o.ink, 0, o.points));
      sink.add(Uint8List.sublistView(Uint16List.sublistView(o.index, 0, o.corners)));
    }
  }
  File(out).writeAsBytesSync(sink.takeBytes());
}
