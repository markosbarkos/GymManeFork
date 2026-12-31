import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/l10n/l10n.dart';

void main() {
  test('English is the only language that ships', () {
    expect(AppLocalizations.supportedLocales.map((l) => '$l'), ['en']);
    final arbs = [for (final f in Directory('lib/l10n').listSync()) if (f.path.endsWith('.arb')) f.uri.pathSegments.last];
    expect(arbs, ['app_en.arb']);
    expect(Directory('android/app/src/main/res/values-es').existsSync(), isFalse);
  });

  test('every text in the file has a getter', () {
    final keys = (jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>)
        .keys
        .where((k) => !k.startsWith('@'));
    final made = File('lib/l10n/app_localizations_en.dart').readAsStringSync();
    expect([for (final k in keys) if (!RegExp('String (get )?$k\\b').hasMatch(made)) k], isEmpty);
  });

  test('plurals agree', () {
    expect(t.exerciseCount(1), '1 exercise');
    expect(t.exerciseCount(4), '4 exercises');
  });

  test('QA-199 one day and one weight are not many', () {
    expect((t.photoEveryDays(1), t.photoEveryDays(30)), ('Every day', 'Every 30 days'));
    expect(t.notifPhotoBody(1), startsWith('1 day since'));
    expect((t.stackCount(1), t.stackCount(12)), ('1 weight', '12 weights'));
  });

  test('dates and numbers read the English way', () {
    final d = DateTime(2026, 7, 16, 18, 5);
    expect(t.longDate(d), 'Thursday, Jul 16');
    expect(t.monthYear(d), 'July 2026');
    expect(t.clockTime(d), '6:05 PM');
    expect(t.hourTime(DateTime(2026, 7, 16, 18)), '6 PM');
    expect([for (var i = 1; i <= 7; i++) t.weekdayInitial(i)], ['M', 'T', 'W', 'T', 'F', 'S', 'S']);
    expect(groupedInt(12345), '12,345');
  });

  test('no English strings left hard-coded in the widgets', () {

    final pattern = RegExp(
      r"""(?:Text\(\s*|label:\s*|hintText:\s*|ScreenTitle\(\s*|title:\s*)'([^']{2,})'""",
    );

    bool looksLikeUi(String t) => RegExp(r'^[A-Z]').hasMatch(t) || t.contains(' ');

    const allowed = {'Barbell Bench Press', 'GymMane', 'GYMMANE', 'GYM · MANE', 'M', 'F', 'kg', 'lb', 'cm', 'EN', 'ES', 'NFC'};

    final offenders = <String>[];

    final ui = [Directory('lib/screens'), Directory('lib/widgets'), Directory('lib/app')];
    for (final f in ui.expand((d) => d.listSync(recursive: true)).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      for (final m in pattern.allMatches(src)) {
        final text = m.group(1)!;
        if (text.contains(r'$')) continue;
        if (!RegExp(r'[A-Za-z]{2}').hasMatch(text)) continue;
        if (!looksLikeUi(text)) continue;
        if (allowed.contains(text)) continue;
        offenders.add('${f.uri.pathSegments.last}: "$text"');
      }
    }
    expect(offenders, isEmpty, reason: 'literales sin pasar por T');
  });

  test('no screen keeps its own English calendar', () {
    final offenders = <String>[];
    final ui = [Directory('lib/screens'), Directory('lib/widgets'), Directory('lib/app')];
    for (final f in ui.expand((d) => d.listSync(recursive: true)).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      for (final word in const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Jan', 'Feb', 'Dec']) {
        if (src.contains("'$word'")) offenders.add('${f.uri.pathSegments.last}: "$word"');
      }
    }
    expect(offenders, isEmpty, reason: 'las fechas se piden a t.longDate / t.shortDate / t.weekday');
  });
}
