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

  test('QA-184 a tapped notification and the app icon both find the page that is open below the camera', () {
    String kotlin(String file) =>
        File('android/app/src/main/kotlin/com/gymmane/app/$file.kt').readAsStringSync();
    final door = RegExp(r'<activity\s[^>]*"\.IncomingActivity".*?</activity>', dotAll: true).firstMatch(manifest)![0]!;
    expect(door, contains('android.intent.category.INFO'), reason: 'the notification library asks for the start page');
    expect('android.intent.category.INFO'.allMatches(manifest), hasLength(1));
    expect(kotlin('IncomingActivity'), contains('addCategory(Intent.CATEGORY_LAUNCHER)'));
    expect(File('android/app/src/main/res/xml/shortcuts.xml').readAsStringSync(),
        contains('<categories android:name="android.intent.category.LAUNCHER" />'));
    for (final file in ['QuickTiles', 'LiveNotifier', 'GraphicsMode']) {
      expect(kotlin(file), contains('Intent.makeMainActivity('), reason: file);
      expect(kotlin(file), isNot(contains('getLaunchIntentForPackage')), reason: file);
    }
  });

  test('QA-187 a page that closes late leaves the parts of the new page alone', () {
    final main = File('android/app/src/main/kotlin/com/gymmane/app/MainActivity.kt').readAsStringSync();
    final end = main.substring(main.indexOf('override fun cleanUpFlutterEngine'), main.indexOf('override fun onNewIntent'));
    final guarded = end.substring(end.indexOf('if (last) {'));
    for (final part in ['NfcBridge.detach', 'HealthBridge.channel = null', 'kept = flutterEngine', 'StrapBridge.detach']) {
      expect(guarded, contains(part));
      expect(end.substring(0, end.indexOf('if (last) {')), isNot(contains(part)));
    }
    expect(main, contains('front = flutterEngine'));
  });
}
