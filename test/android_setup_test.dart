import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final permissions = [
    for (final m in RegExp('<uses-permission[^>]*>').allMatches(manifest)) m[0]!,
  ];

  test('no permission that a library counts on is taken out', () {
    expect(permissions.where((p) => p.contains('tools:node="remove"')), isEmpty);
    expect(permissions.where((p) => p.contains('"android.permission.ACCESS_NETWORK_STATE"')), hasLength(1));
  });

  test('background work can never stop the app from opening', () {
    final off = RegExp(r'<meta-data\s+android:name="androidx\.work\.WorkManagerInitializer"[^>]*tools:node="remove"');
    expect(off.hasMatch(manifest), isTrue);
    final start = File('android/app/src/main/kotlin/com/gymmane/app/GymManeApplication.kt').readAsStringSync();
    expect(start, contains('Configuration.Provider'));
    expect(start, contains('setUncaughtExceptionHandler'));
  });
}
