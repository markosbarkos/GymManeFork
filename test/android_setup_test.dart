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

  test('QA-109d other apps, stickers and links reach the one app that is open, never a second copy of it', () {
    final parts = [
      for (final m in RegExp(r'<(activity|activity-alias)\s[^>]*?>.*?</\1>', dotAll: true).allMatches(manifest)) m[0]!,
    ];
    String of(String part, String name) => RegExp('android:$name="([^"]+)"').firstMatch(part)?[1] ?? '';
    expect(parts, hasLength(greaterThan(10)));
    for (final part in parts.where((p) => p.contains('<intent-filter>'))) {
      final aim = part.startsWith('<activity-alias') ? of(part, 'targetActivity') : of(part, 'name');
      final launcher = part.contains('android.intent.category.LAUNCHER');
      expect(aim, launcher ? '.MainActivity' : '.IncomingActivity', reason: of(part, 'name'));
    }
    expect(File('android/app/src/main/kotlin/com/gymmane/app/MainActivity.kt').readAsStringSync(),
        contains('shouldHandleDeeplinking(): Boolean = false'),
        reason: 'Flutter would open the address of a sticker or file as a second home page');
    String kotlin(String file) =>
        File('android/app/src/main/kotlin/com/gymmane/app/$file.kt').readAsStringSync();
    for (final flag in ['NEW_TASK', 'CLEAR_TOP', 'SINGLE_TOP']) {
      expect(kotlin('IncomingActivity'), contains('FLAG_ACTIVITY_$flag'));
      expect(kotlin('QuickTiles'), contains('FLAG_ACTIVITY_$flag'));
    }
  });
}
