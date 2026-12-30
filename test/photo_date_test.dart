import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/services/photo_date.dart';

Uint8List jpeg(String? date, {Endian order = Endian.little, int tag = 0x9003}) {
  if (date == null) return Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xDA, 0, 2, 1, 2, 3]);
  final text = [...ascii.encode(date), 0];
  final tiff = ByteData(64 + text.length);
  void entry(int at, int id, int type, int count, int value) {
    tiff
      ..setUint16(at, id, order)
      ..setUint16(at + 2, type, order)
      ..setUint32(at + 4, count, order)
      ..setUint32(at + 8, value, order);
  }

  tiff
    ..setUint16(0, order == Endian.little ? 0x4949 : 0x4D4D)
    ..setUint16(2, 42, order)
    ..setUint32(4, 8, order)
    ..setUint16(8, 1, order)
    ..setUint16(30, 1, order);
  entry(10, 0x8769, 4, 1, 30);
  entry(32, tag, 2, text.length, 48);
  final body = tiff.buffer.asUint8List()..setAll(48, text);
  final size = body.length + 8;
  return Uint8List.fromList([
    0xFF, 0xD8, 0xFF, 0xE1, size >> 8, size & 255, ...ascii.encode('Exif'), 0, 0, ...body, 0xFF, 0xDA, 0, 2, 9, 9,
  ]);
}

void main() {
  test('QA-027 a photo knows the day it was taken', () {
    expect(photoTakenAt(jpeg('2026:05:04 18:30:05')), DateTime(2026, 5, 4, 18, 30, 5));
    expect(photoTakenAt(jpeg('2026:05:04 18:30:05', order: Endian.big)), DateTime(2026, 5, 4, 18, 30, 5));
    expect(photoTakenAt(jpeg('2026:05:04 18:30:05', tag: 0x9004)), DateTime(2026, 5, 4, 18, 30, 5));
  });

  test('QA-027 no date, a wrong one or a damaged file means today', () {
    expect(photoTakenAt(jpeg(null)), isNull);
    expect(photoTakenAt(jpeg('0000:00:00 00:00:00')), isNull);
    expect(photoTakenAt(jpeg('2026:13:45 18:30:05')), isNull);
    expect(photoTakenAt(jpeg('2126:05:04 18:30:05')), isNull, reason: 'a clock that was set wrong');
    final good = jpeg('2026:05:04 18:30:05');
    for (var n = 0; n < good.length; n++) {
      photoTakenAt(Uint8List.sublistView(good, 0, n));
      for (final v in [0, 1, 127, 255]) {
        photoTakenAt(Uint8List.fromList(good)..[n] = v);
      }
    }
  });
}
