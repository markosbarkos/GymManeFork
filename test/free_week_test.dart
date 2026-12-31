import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/catalog/items.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

FreeTime at(int from, int to) => (from: from * 60, to: to * 60);

FreeWeek week(Map<int, List<FreeTime>> days) =>
    days.entries.fold(const FreeWeek(), (w, e) => w.withDay(e.key, e.value));

String answer(Object days, {String tag = 'free-times', Object version = 1}) =>
    jsonEncode({'gymmane': tag, 'version': version, 'days': days});

Map<String, Object> seven([Map<String, Object> own = const {}]) => {for (final d in kWeekKeys) d: own[d] ?? const []};

void main() {
  group('free times', () {
    test('two times that touch or cross become one, in order', () {
      var w = const FreeWeek().put(0, at(20, 21)).put(0, at(3, 4));
      expect(w[0], [at(3, 4), at(20, 21)]);
      w = w.put(0, at(4, 5));
      expect(w[0], [at(3, 5), at(20, 21)]);
      w = w.put(0, at(2, 22));
      expect(w[0], [at(2, 22)]);
      w = w.put(0, at(8, 9), instead: at(2, 22));
      expect(w[0], [at(8, 9)]);
      expect(w.drop(0, at(8, 9)).isEmpty, isTrue);
    });

    test('a workout goes in the longest time, the later one of two equal ones', () {
      final w = week({0: [at(3, 4), at(20, 21)], 1: [at(8, 11), at(17, 19)]});
      expect((w.best(0), w.best(1)), (at(20, 21), at(8, 11)));
      expect((w.best(1, need: 200), w.best(2)), (null, null));
    });

    test('the days are spread as far apart as they can be', () {
      FreeWeek on(List<int> days) => week({for (final d in days) d: [at(18, 19)]});
      expect(on([0, 1, 3, 5]).spread(2), [0, 3]);
      expect(on([0, 1, 2, 3, 4, 5, 6]).spread(2), [0, 3]);
      expect(on([0, 1, 2, 3, 4, 5, 6]).spread(3), [0, 2, 4]);
      expect(on([0, 1, 2, 3, 4]).spread(3), [0, 2, 4]);
      expect(on([5, 6]).spread(2), [5, 6]);
      expect(on([2]).spread(2), [2]);
      expect(on([]).spread(2), isEmpty);
      expect(on([0, 1, 2, 3, 4, 5, 6]).spread(5), hasLength(5));
      expect(week({1: [at(8, 9)], 4: [at(8, 12)]}).spread(1), [4]);
    });

    test('they survive saving', () {
      final w = week({0: [at(3, 4), at(20, 24)], 6: [at(0, 1)]});
      final back = FreeWeek.fromJson(jsonDecode(jsonEncode(w.toJson())));
      for (var d = 0; d < 7; d++) {
        expect(back[d], w[d]);
      }
      expect(FreeWeek.fromJson('nothing').isEmpty, isTrue);
      expect(FreeWeek.fromJson({'Mon': [[5, 3], ['a', 2], [0, 9999], [60, 120]]})[0], [at(1, 2)]);
    });
  });

  group('Ask AI', () {
    test('the example in the text it copies can be read', () {
      final w = FreeWeek.read(freeTimesPrompt.split('\n').firstWhere((l) => l.startsWith('{')))!;
      expect(w[0], [at(3, 4), at(20, 21)]);
      expect(w[1], [at(17, 19)]);
      expect(w.days, [0, 1]);
    });

    test('words and code marks around the answer do not matter', () {
      final text = 'Sure! Here it is:\n```json\n${answer(seven({'Sun': [{'from': '22:00', 'to': '24:00'}]}))}\n```\nEnjoy.';
      expect(FreeWeek.read(text)![6], [at(22, 24)]);
    });

    test('anything wrong gives nothing', () {
      Map<String, Object> mon(Object times) => seven({'Mon': times});
      Object time(String from, String to) => [{'from': from, 'to': to}];
      for (final (why, text) in [
        ('empty', ''),
        ('not json', '{hello}'),
        ('cut off', answer(mon(time('08:00', '09:00'))).substring(0, 60)),
        ('another tag', answer(mon(time('08:00', '09:00')), tag: 'meal')),
        ('another version', answer(mon(time('08:00', '09:00')), version: 2)),
        ('to before from', answer(mon(time('09:00', '08:00')))),
        ('no length', answer(mon(time('09:00', '09:00')))),
        ('after the end of the day', answer(mon(time('23:00', '24:15')))),
        ('odd minutes', answer(mon(time('08:75', '09:00')))),
        ('words', answer(mon(time('8 in the evening', '9')))),
        ('no such hour', answer(mon(time('13:00 PM', '14:00 PM')))),
        ('no free time at all', answer(seven())),
        ('a number', answer(mon([8, 9]))),
      ]) {
        expect(FreeWeek.read(text), isNull, reason: why);
      }
    });

    test('QA-331 the usual small slips of an AI are understood', () {
      Object time(String from, String to) => [{'from': from, 'to': to}];
      final good = answer(seven({'Mon': time('08:00', '09:00')}));
      for (final (why, text, want) in [
        ('curly quotes', good.replaceAllMapped(RegExp('"([^"]*)"'), (m) => '\u201c${m[1]}\u201d'), at(8, 9)),
        ('a comma too many', good.replaceFirst('}]', '},]'), at(8, 9)),
        ('hard spaces', good.replaceAll(',', ',\u00a0'), at(8, 9)),
        ('days left out', answer({'Mon': time('08:00', '09:00')}), at(8, 9)),
        ('version as text', good.replaceFirst('"version":1', '"version":"1"'), at(8, 9)),
        ('midnight as 00:00', answer(seven({'Mon': time('22:00', '00:00')})), at(22, 24)),
        ('AM and PM', answer(seven({'Mon': time('10:00 AM', '1:00 PM')})), at(10, 13)),
        ('no minutes', answer(seven({'Mon': time('8 pm', '9 p.m.')})), at(20, 21)),
        ('noon and midnight', answer(seven({'Mon': time('12:00 PM', '12:00 AM')})), at(12, 24)),
      ]) {
        expect(FreeWeek.read(text)?[0], [want], reason: why);
      }
      final both = [{'from': '08:00', 'to': '10:00'}, {'from': '09:00', 'to': '11:00'}];
      expect(FreeWeek.read(answer(seven({'Mon': both})))![0], [at(8, 11)]);
    });

    test('no text makes it stop', () {
      final random = Random(7);
      final good = answer(seven({'Tue': [{'from': '08:00', 'to': '09:00'}]}));
      for (var i = 0; i < 3000; i++) {
        final chars = good.split('');
        for (var k = 0; k < 1 + random.nextInt(4); k++) {
          final at = random.nextInt(chars.length);
          random.nextBool() ? chars.removeAt(at) : chars[at] = r'{}[]":,09x'[random.nextInt(10)];
        }
        final got = FreeWeek.read(chars.join());
        if (got != null) expect(got.isEmpty, isFalse);
      }
    });
  });

  group('places and items', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
    });

    bool can(String id, [String? at]) => (at == null ? fit.spots : [at])
        .any((spot) => canDoWith(fit.exerciseById(id)!, fit.gear[spot] ?? const {}, spot));

    test('every item has a name and every exercise asks only for things the app knows', () {
      expect({for (final i in kItems) t.itemName(i)}, hasLength(kItems.length));
      final all = {...kItems};
      for (final e in kExercises) {
        expect(kSpots.any((s) => canDoWith(e, all, s)) || kSportIcons.containsKey(e.id), isTrue,
            reason: '${e.name}: ${needsOf(e)}');
      }
      for (final list in [...kSpotItems.values, ...kSpotStart.values]) {
        expect(list.every(kItems.contains), isTrue);
      }
    });

    test('what you have decides what you can do', () {
      expect(can('I4hDWkc'), isFalse, reason: 'no place yet');
      fit.toggleSpot('home');
      expect(fit.gear, {'home': {'mat', 'chair'}});
      expect([can('I4hDWkc'), can('chair-dip'), can('lBDjFxJ'), can('SpYC0Kp'), can('EIeI8Vf')],
          [true, true, false, false, false]);
      fit.toggleItem('home', 'bar');
      expect(can('lBDjFxJ'), isTrue);
      fit.toggleItem('home', 'dumb');
      expect((can('A6wtbuL'), can('SpYC0Kp')), (true, false), reason: 'a bench press needs a bench');
    });

    test('things in two places are never mixed', () {
      fit.toggleSpot('home');
      fit.toggleSpot('gym');
      expect(fit.spots, ['home', 'gym']);
      expect([can('SpYC0Kp'), can('EIeI8Vf'), can('7zdxRTl'), can('C5jncD2')], everyElement(isTrue));
      expect((can('SpYC0Kp', 'home'), can('chair-dip', 'home'), can('chair-dip', 'gym')), (false, true, false));
      fit.toggleItem('home', 'pack');
      expect(can('PSlvNMs', 'home'), isTrue);
      fit.toggleSpot('home');
      expect(fit.spots, ['gym']);
      fit.toggleSpot('home');
      expect(fit.gear['home'], {'mat', 'chair', 'pack'}, reason: 'a tap by mistake loses nothing');
      fit.toggleSpot('home');
      fit.toggleSpot('gym');
      expect(fit.places, isEmpty, reason: 'nothing left behind');
    });

    test('the list shows the common things, then what was found by searching', () {
      fit.toggleSpot('home');
      expect(fit.itemsToShow('home', ''), kSpotItems['home']);
      expect(fit.itemsToShow('home', 'ring'), ['rings']);
      fit.toggleItem('home', 'rings');
      expect(fit.itemsToShow('home', ''), [...kSpotItems['home']!, 'rings']);
      fit.toggleSpot('gym');
      expect(fit.gear['gym'], containsAll(kSpotItems['gym']!));
      expect(fit.itemsToShow('gym', ''), isNot(contains('smith')), reason: 'the usual machines stay behind the search');
      expect(fit.itemsToShow('gym', 'smith'), ['smith']);
      expect(fit.gear['gym'], contains('smith'));
    });

    test('the places of the app follow, and an old one is used again', () {
      final old = fit.addPlace('Gym', equipment: {'Barbell'});
      fit.setPlaceBar(old, 15);
      fit.toggleSpot('gym');
      expect(fit.places, hasLength(1));
      expect((fit.places.single.id, fit.places.single.bar), (old, 15.0));
      expect(fit.places.single.equipment, containsAll(['Barbell', 'Dumbbell', 'Machine', 'Cable']));
      fit.toggleSpot('home');
      expect(fit.places.firstWhere((p) => p.kind == 'home').equipment, {'Bodyweight'});
      fit.toggleItem('home', 'band');
      expect(fit.places.firstWhere((p) => p.kind == 'home').equipment, {'Bodyweight', 'Band'});
      fit.toggleSpot('gym');
      expect(fit.places.any((p) => p.id == old), isTrue, reason: 'a place of yours is never thrown away');
    });

    test('QA-165 taking a place away and back by mistake keeps its dumbbells, plates and bar', () {
      fit.toggleSpot('home');
      final id = fit.places.single.id;
      fit
        ..toggleDumbbell(id, 10)
        ..toggleDumbbell(id, 20)
        ..setPlatePairs(id, 5, 2)
        ..setPlaceBar(id, 15)
        ..toggleItem('home', 'band')
        ..toggleSpot('home');
      expect((fit.places.length, fit.activePlaceId), (0, ''));
      fit.toggleSpot('home');
      final p = fit.places.single;
      expect((p.id, p.bar, fit.activePlaceId), (id, 15.0, id));
      expect((p.dumbbells.length, p.plates[5]), (2, 2));
      expect(p.equipment, contains('Band'));
    });

    test('it all comes back from a copy', () {
      fit.toggleSpot('home');
      fit.toggleItem('home', 'kettle');
      fit.setFreeWeek(week({0: [at(20, 21)], 3: [at(20, 21)]}));
      fit.pickSex('female');
      final copy = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      fit.resetAllData();
      expect((fit.gear.isEmpty, fit.freeWeek.isEmpty, fit.sexKnown), (true, true, false));
      fit.applyBackup(copy);
      expect(fit.gear, {'home': {'mat', 'chair', 'kettle'}});
      expect(fit.trainTimes(2), [(day: 0, time: at(20, 21)), (day: 3, time: at(20, 21))]);
      expect((fit.sexKnown, fit.profile.sex, fit.setUp), (true, 'female', true));
      expect(fit.places.single.kind, 'home');
    });
  });
}
