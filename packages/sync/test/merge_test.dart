import 'dart:convert';

import 'package:sync/sync.dart';
import 'package:test/test.dart';

void main() {
  _syncTests();

  test('keeps workouts from both sides and the newer settings', () {
    final phone = {
      'units': 'kg',
      'sessions': [
        {'d': '2026-11-01T10:00:00.000', 'dur': 60},
        {'d': '2026-11-03T10:00:00.000', 'dur': 50},
      ],
      'routines': [
        {'id': 'a', 'n': 'Push'},
      ],
      'live': {'ex': 1},
    };
    final web = {
      'units': 'lb',
      'sessions': [
        {'d': '2026-11-01T10:00:00.000', 'dur': 61},
        {'d': '2026-11-02T10:00:00.000', 'dur': 40},
      ],
      'routines': [
        {'id': 'a', 'n': 'Push day'},
        {'id': 'b', 'n': 'Pull'},
      ],
      'live': {'ex': 9},
      'noteMedia': {'x.jpg': 'notes/x.jpg'},
    };
    final m = mergeStates(phone, web, incomingNewer: true);
    expect(m['units'], 'lb');
    expect([for (final s in m['sessions'] as List) (s as Map)['d']],
        ['2026-11-01T10:00:00.000', '2026-11-02T10:00:00.000', '2026-11-03T10:00:00.000']);
    expect(((m['sessions'] as List).first as Map)['dur'], 61);
    expect([for (final r in m['routines'] as List) (r as Map)['n']], ['Push day', 'Pull']);
    expect(m['live'], {'ex': 1});
    expect(m.containsKey('noteMedia'), isFalse);
  });

  test('merging twice changes nothing', () {
    final a = {
      'notes': [
        {'id': '1', 't': 'a'},
      ],
      'checkins': ['x'],
    };
    final b = {
      'notes': [
        {'id': '2', 't': 'b'},
      ],
      'checkins': ['y'],
    };
    final once = mergeStates(a, b, incomingNewer: false);
    final twice = mergeStates(once, b, incomingNewer: false);
    expect(sameState(once, twice), isTrue);
    expect(once['checkins'], ['x', 'y']);
  });

  test('reads sync file names and skips its own', () {
    final at = DateTime.utc(2026, 11, 11, 9, 5, 7);
    final name = syncName('server', at);
    expect(name, 'gymmane-auto-server-2026-11-11-090507.zip');
    expect(SyncFile.parse(name)!.at, at);
    expect(SyncFile.parse('gymmane-auto-2026-11-11-090507.zip'), isNull);
    final newest = newestByDevice([
      syncName('phone', at),
      syncName('phone', at.add(const Duration(hours: 1))),
      syncName('server', at),
    ], self: 'server');
    expect(newest.keys, ['phone']);
    expect(newest['phone']!.at, at.add(const Duration(hours: 1)));
  });

  test('renames media references', () {
    final out = renameStrings({
      'notes': [
        {'m': ['old.jpg']},
      ],
    }, {'old.jpg': 'new.jpg'});
    expect(stringsIn(out), contains('new.jpg'));
  });

  group('things with the same date', () {
    Map<String, dynamic> moments(List<String> files) => {
          'moments': [
            for (final f in files) {'d': '2026-12-20T18:00:00.000', 'f': f},
          ],
        };
    Set<String> files(Map<String, dynamic> s) => {for (final m in s['moments'] as List) (m as Map)['f'] as String};

    test('two photos of one workout both survive a merge', () {
      for (final newer in [true, false]) {
        final all = mergeStates(moments(['a.jpg', 'b.jpg']), moments(['b.jpg', 'a.jpg']), incomingNewer: newer);
        expect(all['moments'], hasLength(2));
        expect(files(all), {'a.jpg', 'b.jpg'});
        final late = mergeStates(moments(['a.jpg']), moments(['b.jpg', 'a.jpg']), incomingNewer: newer);
        expect(late['moments'], hasLength(2));
        expect(files(late), {'a.jpg', 'b.jpg'});
      }
    });

    test('adding and deleting one of them travels', () {
      final phone = _Device(moments(['a.jpg']));
      final tablet = _Device(moments(['a.jpg']));
      _settle([phone, tablet], 1000);
      phone.state = moments(['a.jpg', 'b.jpg']);
      _settle([phone, tablet], 100000);
      expect(files(tablet.state), {'a.jpg', 'b.jpg'});
      tablet.state = moments(['b.jpg']);
      _settle([phone, tablet], 200000);
      expect(phone.state['moments'], hasLength(1));
      expect(files(phone.state), {'b.jpg'});
      expect(sameState(phone.state, tablet.state), isTrue);
    });
  });

  test('edits made on both sides of the same copy are joined, deletions included', () {
    final base = {
      'units': 'kg',
      'rest': 90,
      'notes': [
        {'id': 'n1', 't': 'one'},
        {'id': 'n2', 't': 'two'},
        {'id': 'n3', 't': 'three'},
      ],
    };
    final out = mergeEdits(base: base, local: {
      'units': 'lb',
      'rest': 90,
      'notes': [
        {'id': 'n1', 't': 'mine'},
        {'id': 'n2', 't': 'two'},
      ],
    }, remote: {
      'units': 'kg',
      'rest': 120,
      'notes': [
        {'id': 'n1', 't': 'theirs'},
        {'id': 'n3', 't': 'three'},
        {'id': 'n4', 't': 'new'},
      ],
    });
    expect(out['units'], 'lb');
    expect(out['rest'], 120);
    expect({for (final n in out['notes'] as List) (n as Map)['id']: n['t']}, {'n1': 'mine', 'n4': 'new'});
  });
}

class _Device {
  _Device(this.state);

  Map<String, dynamic> state;
  final ledger = SyncLedger();
  int written = 0;

  ({Map<String, dynamic> state, SyncLedger ledger, int at}) write(int now) {
    ledger.observe(state, now);
    written = now;
    return (
      state: jsonDecode(jsonEncode(state)) as Map<String, dynamic>,
      ledger: SyncLedger.fromJson(jsonDecode(jsonEncode(ledger.exportJson())))!,
      at: now,
    );
  }

  bool pull(({Map<String, dynamic> state, SyncLedger ledger, int at}) file, int now) {
    ledger.observe(state, now);
    final m = mergeTracked(state, file.state, incomingNewer: file.at > written, mine: ledger, theirs: file.ledger);
    final changed = !sameState(state, m.state);
    state = m.state;
    ledger.adopt(m, syncRecords(state));
    return changed;
  }
}

List<String> _ids(Map<String, dynamic> s, String key) => [for (final x in (s[key] as List? ?? const [])) '${(x as Map)['id']}'];

void _settle(List<_Device> devices, int from) {
  var now = from;
  for (var round = 0; round < 4; round++) {
    for (final a in devices) {
      final file = a.write(now += 1000);
      for (final b in devices) {
        if (!identical(a, b)) b.pull(file, now += 1000);
      }
    }
  }
}

Map<String, dynamic> _base() => {
      'units': 'kg',
      'routines': [
        {'id': 'r1', 'n': 'Push'},
        {'id': 'r2', 'n': 'Pull'},
      ],
      'sessions': [
        {'d': '2026-12-01T10:00:00.000', 'dur': 60},
      ],
      'favorites': {'bench': true, 'squat': true},
      'goals': {
        'bench': {'t': 100, 'd': 5},
      },
      'checkins': ['a', 'b'],
      'nutrition': {
        'log': [
          {'id': 'f1', 'kcal': 300},
        ],
      },
      'onboarded': true,
    };

void _syncTests() {
  group('keep devices in sync', () {
    test('a deletion reaches the other device and never comes back', () {
      final phone = _Device(_base());
      final tablet = _Device(_base());
      _settle([phone, tablet], 1000);
      (tablet.state['routines'] as List).removeWhere((r) => (r as Map)['id'] == 'r2');
      (tablet.state['favorites'] as Map).remove('squat');
      (tablet.state['checkins'] as List).remove('a');
      _settle([phone, tablet], 100000);
      for (final d in [phone, tablet]) {
        expect(_ids(d.state, 'routines'), ['r1']);
        expect((d.state['favorites'] as Map).keys, ['bench']);
        expect(d.state['checkins'], ['b']);
      }
    });

    test('edits to different things on each device both survive', () {
      final phone = _Device(_base());
      final tablet = _Device(_base());
      _settle([phone, tablet], 1000);
      ((phone.state['nutrition'] as Map)['log'] as List).add({'id': 'f2', 'kcal': 500});
      (tablet.state['sessions'] as List).add({'d': '2026-12-02T10:00:00.000', 'dur': 45});
      ((tablet.state['routines'] as List).first as Map)['n'] = 'Push day';
      phone.state['units'] = 'lb';
      phone.ledger.observe(phone.state, 50000);
      tablet.ledger.observe(tablet.state, 51000);
      _settle([phone, tablet], 100000);
      for (final d in [phone, tablet]) {
        expect(_ids(d.state['nutrition'] as Map<String, dynamic>, 'log'), ['f1', 'f2']);
        expect((d.state['sessions'] as List).length, 2);
        expect(((d.state['routines'] as List).first as Map)['n'], 'Push day');
        expect(d.state['units'], 'lb');
      }
      expect(sameState(phone.state, tablet.state), isTrue);
    });

    test('the later edit of the same thing wins on both devices', () {
      final phone = _Device(_base());
      final tablet = _Device(_base());
      _settle([phone, tablet], 1000);
      ((phone.state['routines'] as List).first as Map)['n'] = 'From phone';
      phone.ledger.observe(phone.state, 50000);
      ((tablet.state['routines'] as List).first as Map)['n'] = 'From tablet';
      tablet.ledger.observe(tablet.state, 60000);
      _settle([phone, tablet], 100000);
      for (final d in [phone, tablet]) {
        expect(((d.state['routines'] as List).first as Map)['n'], 'From tablet');
      }
    });

    test('an edit made after a deletion keeps the thing, an older one does not', () {
      final phone = _Device(_base());
      final tablet = _Device(_base());
      _settle([phone, tablet], 1000);
      (phone.state['routines'] as List).removeWhere((r) => (r as Map)['id'] == 'r1');
      phone.ledger.observe(phone.state, 50000);
      ((tablet.state['routines'] as List).first as Map)['n'] = 'Edited later';
      tablet.ledger.observe(tablet.state, 60000);
      (tablet.state['routines'] as List).removeWhere((r) => (r as Map)['id'] == 'r2');
      tablet.ledger.observe(tablet.state, 61000);
      ((phone.state['routines'] as List).first as Map)['n'] = 'Edited before';
      phone.ledger.observe(phone.state, 55000);
      _settle([phone, tablet], 100000);
      for (final d in [phone, tablet]) {
        expect(_ids(d.state, 'routines'), ['r1']);
        expect(((d.state['routines'] as List).first as Map)['n'], 'Edited later');
      }
    });

    test('a removed goal leaves nothing behind', () {
      final phone = _Device(_base());
      final tablet = _Device(_base());
      _settle([phone, tablet], 1000);
      (phone.state['goals'] as Map).remove('bench');
      _settle([phone, tablet], 100000);
      for (final d in [phone, tablet]) {
        expect(d.state['goals'], <String, dynamic>{});
      }
    });

    test('three devices agree and stay still', () {
      final a = _Device(_base());
      final b = _Device(_base());
      final c = _Device(_base());
      _settle([a, b, c], 1000);
      (a.state['routines'] as List).add({'id': 'r3', 'n': 'Legs'});
      (b.state['favorites'] as Map)['row'] = true;
      (c.state['routines'] as List).removeWhere((r) => (r as Map)['id'] == 'r2');
      _settle([a, b, c], 100000);
      for (final d in [a, b, c]) {
        expect(_ids(d.state, 'routines'), ['r1', 'r3']);
        expect((d.state['favorites'] as Map).keys.toSet(), {'bench', 'squat', 'row'});
      }
      final before = jsonEncode(a.state);
      final file = b.write(900000);
      expect(a.pull(file, 901000), isFalse);
      expect(jsonEncode(a.state), before);
    });

    test('a device with no history only adds, never deletes', () {
      final phone = _Device(_base());
      final fresh = _Device({
        'units': 'kg',
        'routines': [
          {'id': 'r9', 'n': 'New'},
        ],
      });
      _settle([phone, fresh], 1000);
      for (final d in [phone, fresh]) {
        expect(_ids(d.state, 'routines'), ['r1', 'r2', 'r9']);
        expect((d.state['sessions'] as List).length, 1);
      }
    });

    test('old copies without a ledger still merge like before', () {
      final phone = _Device(_base());
      phone.ledger.observe(phone.state, 1000);
      final old = _base()
        ..['units'] = 'lb'
        ..['routines'] = [
          {'id': 'r1', 'n': 'Push'},
        ];
      final m = mergeTracked(phone.state, old, incomingNewer: true, mine: phone.ledger);
      expect(m.state['units'], 'lb');
      expect(_ids(m.state, 'routines'), ['r1', 'r2']);
    });

    test('QA-216 the course goes on where most workouts were done, not where the app only counted missed days', () {
      Map<String, dynamic> phone(Map<String, dynamic> course, {int goal = 3}) => {
            ..._base(),
            'profile': {'goal': goal},
            'course': {'made': '2026-01-01', 'at': 6, 'best': 6, 'n': 30, 'goal': 3, 'due': 'a', ...course},
          };
      const steps = [[1, 'step', 6]];
      final start = phone({'log': steps});
      final used = _Device(jsonDecode(jsonEncode(start)) as Map<String, dynamic>);
      final late = _Device(jsonDecode(jsonEncode(start)) as Map<String, dynamic>);
      for (final d in [used, late]) {
        d.ledger.observe(d.state, 1000);
      }
      final right = phone({'at': 9, 'best': 9, 'n': 44, 'goal': 4, 'due': 'c', 'log': [...steps, [2, 'step', 9]]}, goal: 4);
      used.state = right;
      final missed = {'at': 1, 'quick': 6, 'light': 'x', 'goal': 2, 'due': 'b', 'log': [...steps, [3, 'missed', 40]]};
      used.ledger.observe(used.state, 2000);
      late.state = phone(missed, goal: 2);
      _settle([late, used], 9000);
      for (final d in [used, late]) {
        expect(sameState(d.state, right), isTrue, reason: jsonEncode(d.state));
      }

      late.state = jsonDecode(jsonEncode(late.state)) as Map<String, dynamic>;
      (late.state['course'] as Map)..['off'] = true..['due'] = 'd';
      _settle([late, used], 90000);
      expect((used.state['course'] as Map)['off'], isTrue, reason: 'a choice made on either phone still counts');
      expect((used.state['course'] as Map)['due'], 'd');

      final own = _Device(jsonDecode(jsonEncode(start)) as Map<String, dynamic>)..ledger.observe(start, 1000);
      own.state = phone(missed, goal: 6);
      own.pull(used.write(95000), 99000);
      expect((own.state['profile'] as Map)['goal'], 6, reason: 'a weekly goal chosen by hand stays');
      expect((own.state['course'] as Map)['at'], 9);

      final fresh = _Device(phone({'made': '2026-12-01', 'at': 1, 'best': 1, 'n': 0, 'log': [[9, 'missed', 9]]}));
      _settle([fresh, used], 200000);
      expect((used.state['course'] as Map)['at'], 9, reason: 'a new phone never takes the course away');
      expect((fresh.state['course'] as Map)['n'], 44);
    });

    group('QA-345 two phones that both trained', () {
      Map<String, dynamic> workout(int day, [int? step]) =>
          {'d': '2026-02-${'$day'.padLeft(2, '0')}T18:00:00.000', 'dur': 900, 'cs': ?step};
      Map<String, dynamic> phone(Map<String, dynamic> course, List<Map<String, dynamic>> sessions) => {
            ..._base(),
            'profile': {'goal': 2},
            'sessions': sessions,
            'course': {'made': '2026-01-01', 'goal': 2, ...course},
          };
      final start = phone({
        'at': 5,
        'n': 10,
        'good': 1,
        'cut': 1,
        'due': '2026-02-03',
        'skill': {'a': 1.0},
      }, [workout(1, 5)]);
      final long = phone({
        'at': 6,
        'n': 12,
        'due': '2026-02-09',
        'skill': {'a': 1.1, 'b': 0.9},
      }, [workout(1, 5), workout(3, 5), workout(6, 6)]);
      final short = phone({
        'at': 5,
        'n': 11,
        'good': 2,
        'cut': 1,
        'due': '2026-02-12',
        'skill': {'a': 0.8, 'c': 1.0},
      }, [workout(1, 5), workout(4, 5)]);

      ({_Device a, _Device b}) pair(Map<String, dynamic> x, Map<String, dynamic> y) {
        Map<String, dynamic> copy(Map<String, dynamic> m) => jsonDecode(jsonEncode(m)) as Map<String, dynamic>;
        final a = _Device(copy(start))..ledger.observe(start, 1000), b = _Device(copy(start))..ledger.observe(start, 1000);
        a
          ..state = copy(x)
          ..ledger.observe(x, 2000);
        b
          ..state = copy(y)
          ..ledger.observe(y, 3000);
        return (a: a, b: b);
      }

      Map course(_Device d) => d.state['course'] as Map;

      test('go on with the whole course of the one that is further, and count every workout', () {
        for (final turn in [false, true]) {
          final (:a, :b) = turn ? pair(short, long) : pair(long, short);
          _settle([a, b], 9000);
          for (final d in [a, b]) {
            expect(sameValue(course(d), {...long['course'] as Map, 'n': 13}), isTrue, reason: '${course(d)}');
            expect(d.state['sessions'], hasLength(4));
          }
        }
      });

      test('agree when both read the other at the same moment', () {
        final (:a, :b) = pair(short, long);
        final x = a.write(9000), y = b.write(9000);
        a.pull(y, 9100);
        b.pull(x, 9100);
        expect(sameState(a.state, b.state), isTrue);
        expect(course(a)['n'], 13);
        _settle([a, b], 20000);
        expect(sameState(a.state, b.state), isTrue);
        expect(course(b)['n'], 13);
      });

      test('with as many workouts each take the one whose next day is later', () {
        final other = phone({'at': 5, 'n': 12, 'due': '2026-02-10', 'left': ['x']}, [workout(1, 5), workout(2, 5), workout(7, 5)]);
        final (:a, :b) = pair(long, other);
        _settle([a, b], 9000);
        for (final d in [a, b]) {
          expect((course(d)['due'], '${course(d)['left']}', course(d)['n']), ('2026-02-10', '[x]', 14));
        }
      });

      test('keep a pause, a place and a wish of either phone', () {
        final paused = jsonDecode(jsonEncode(short)) as Map<String, dynamic>;
        (paused['course'] as Map<String, dynamic>).addAll({'off': true, 'spot': 'gym', 'liked': {'a': 'c'}});
        final (:a, :b) = pair(long, paused);
        _settle([a, b], 9000);
        for (final d in [a, b]) {
          expect((course(d)['off'], course(d)['spot'], '${course(d)['liked']}', course(d)['at'], course(d)['n']),
              (true, 'gym', '{a: c}', 6, 13));
        }
      });

      test('do not count a workout that was deleted, or an own one', () {
        final deleted = phone({'at': 6, 'n': 12, 'due': '2026-02-09'}, [workout(3, 5), workout(6, 6)]);
        final own = phone({'at': 5, 'n': 10, 'good': 1, 'due': '2026-02-03'}, [workout(1, 5), workout(4)]);
        final (:a, :b) = pair(deleted, own);
        _settle([a, b], 9000);
        for (final d in [a, b]) {
          expect((course(d)['at'], course(d)['n']), (6, 12));
          expect(d.state['sessions'], hasLength(3));
        }
      });

      test('a course that was started over on one phone is not mixed with the old one', () {
        final over = phone({'made': '2026-02-20', 'at': 1, 'n': 0, 'due': '2026-02-20'}, [workout(1, 5)]);
        for (final turn in [false, true]) {
          final (:a, :b) = turn ? pair(over, long) : pair(long, over);
          _settle([a, b], 9000);
          for (final d in [a, b]) {
            expect(sameValue(course(d), over['course']), isTrue, reason: '${course(d)}');
            expect(d.state['sessions'], hasLength(3));
          }
        }
      });

      test('a new phone takes the long course, whoever writes first', () {
        for (final turn in [false, true]) {
          final fresh = _Device(phone({'made': '2026-03-01', 'at': 1, 'n': 0, 'due': '2026-03-01'}, []));
          final old = _Device(jsonDecode(jsonEncode(long)) as Map<String, dynamic>);
          _settle(turn ? [fresh, old] : [old, fresh], 9000);
          expect(sameValue(course(fresh), long['course']), isTrue, reason: '${course(fresh)}');
          expect(sameValue(course(old), long['course']), isTrue);
        }
      });
    });

    test('device settings stay on each device', () {
      final local = {'hz': true, 'textSize': 'large', 'units': 'kg'};
      final incoming = {'hz': false, 'calm': true, 'units': 'kg'};
      final m = mergeStates(local, incoming, incomingNewer: true);
      expect(m['hz'], true);
      expect(m['textSize'], 'large');
      expect(m.containsKey('calm'), isFalse);
    });

    test('the live workout never counts as a change to sync', () {
      for (final k in ['live', 'liveStart', 'liveElapsed', 'livePaused', 'recoveryLive', 'newWorkout', 'hz', 'textSize']) {
        expect(syncLocalOnly(k), isTrue, reason: k);
      }
      expect(syncLocalOnly('sessions'), isFalse);
      final a = _base()..['live'] = {'sets': 1};
      final b = _base()..['live'] = {'sets': 2};
      expect(syncRecords(a), syncRecords(b));
    });

    test('the ledger survives being saved and read back', () {
      final d = _Device(_base());
      d.ledger.observe(d.state, 1000);
      (d.state['routines'] as List).removeLast();
      d.ledger.observe(d.state, 2000);
      final back = SyncLedger.fromJson(jsonDecode(jsonEncode(d.ledger.toJson())))!;
      expect(back.gone, d.ledger.gone);
      expect(back.stamps, d.ledger.stamps);
      expect(back.hashes, d.ledger.hashes);
    });

    test('a local edit always beats the version it replaced, even with a clock behind', () {
      final phone = _Device(_base());
      final tablet = _Device(_base());
      _settle([phone, tablet], 1000000);
      ((tablet.state['routines'] as List).first as Map)['n'] = 'Tablet';
      final file = tablet.write(2000000);
      phone.pull(file, 2001000);
      ((phone.state['routines'] as List).first as Map)['n'] = 'Phone, slow clock';
      phone.ledger.observe(phone.state, 5);
      final back = phone.write(6);
      tablet.pull(back, 2002000);
      expect(((tablet.state['routines'] as List).first as Map)['n'], 'Phone, slow clock');
    });
  });
}
