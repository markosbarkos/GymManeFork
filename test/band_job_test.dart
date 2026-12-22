import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the hourly sync starts a function that main.dart has', () {
    final kotlin = File('android/app/src/main/kotlin/com/gymmane/app/BandSync.kt').readAsStringSync();
    final entry = RegExp(r'ENTRY = "(\w+)"').firstMatch(kotlin)!.group(1);
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("@pragma('vm:entry-point')\nFuture<void> $entry() async {"));
  });

  test('both sides of the hourly sync use the same channel and words', () {
    final kotlin = File('android/app/src/main/kotlin/com/gymmane/app/BandSync.kt').readAsStringSync();
    final dart = File('lib/services/band_job.dart').readAsStringSync();
    final channel = RegExp(r'CHANNEL = "([\w/]+)"').firstMatch(kotlin)!.group(1);
    expect(dart, contains("MethodChannel('$channel')"));
    for (final word in ['refresh', 'done']) {
      expect(kotlin, contains('"$word"'));
      expect(dart, contains("'$word'"));
    }
  });
}
