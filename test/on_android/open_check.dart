import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show HitTestResult;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:gymmane/figure/figure_data.dart' show FigureMode;
import 'package:gymmane/main.dart' as app;
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/xiaomi_cloud.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/exercise_art.dart';
import 'package:gymmane/widgets/figure_view.dart';
import 'package:gymmane/widgets/ui_kit.dart' show SheetHandle;

const _secret = 'MTIzNDU2Nzg5MDEyMzQ1Ng==';
const _cache = '/data/data/com.gymmane.app/cache';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _MadeUpXiaomi.open();
  await Store.instance.init();
  if (Store.instance.load().isEmpty && !File('$_cache/fresh').existsSync()) {
    await Store.instance.save(_sample());
    await Future<void>.delayed(const Duration(seconds: 2));
  }
  final keys = XiaomiKeys(
    userId: '42',
    passToken: 'check',
    deviceId: 'wb_check',
    cUserId: 'c42',
    ssecurity: _secret,
    serviceToken: 'check',
    region: 'us',
    renewed: DateTime.now().millisecondsSinceEpoch,
    checked: XiaomiCloud.regionCheck,
  );
  await const MethodChannel('gymmane/xiaomi').invokeMethod<bool>('save', {'keys': jsonEncode(keys.toJson())});
  _count();
  _answer();
  FlutterError.onError = (d) => debugPrint('check error: ${d.exceptionAsString().replaceAll('\n', ' ')}');
  await app.main();
}

void _answer() {
  final file = File('$_cache/ask');
  var last = '';
  Timer.periodic(const Duration(milliseconds: 100), (_) {
    String ask;
    try {
      ask = file.readAsStringSync().trim();
    } catch (_) {
      return;
    }
    final cut = ask.indexOf(' ');
    if (cut < 0 || ask == last) return;
    last = ask;
    final what = ask.substring(cut + 1);
    _say(
        ask.substring(0, cut),
        switch (what) {
          'state' => jsonEncode(_state()),
          'words' => _words().join(' | '),
          'play' => _play(),
          'played' => _played,
          'cover' => _cover(),
          _ when what.startsWith('do ') => _do(what.substring(3).split(' ')),
          _ => _where(what),
        });
  });
}

String _do(List<String> what) {
  final c = fit.course;
  switch (what.first) {
    case 'years':
      _years(int.parse(what[1]));
    case 'sets' || 'time':
      fit.setBySets(what.first == 'sets');
    case 'ready' || 'start':
      fit.sessions.removeWhere((s) => s.dayKey == todayDate());
      c!
        ..due = todayDate()
        ..saidOn = todayDate()
        ..askAt = null
        ..sick = null;
      _stop();
      what.first == 'start' ? fit.startCourse() : fit.setUnits(fit.units);
      bool warms() => fit.guideSet?.kind == SetKind.warmup || fit.guide?.phase.name == 'rest';
      for (var i = 0; i < 40 && fit.session != null && warms(); i++) {
        fit.guideSkip();
      }
    case 'plank':
      _stop();
      fit
        ..setBySets(false)
        ..startWithExercise('plank-hold');
      return _do(const ['until', 'work']);
    case 'skip':
      fit.guideSkip();
      return fit.session?.complete == false ? 'live' : 'over';
    case 'until':
      for (var i = 0; i < 400 && fit.guide != null && fit.guide!.phase.name != what[1]; i++) {
        fit.guideSkip();
      }
    case 'over':
      for (var i = 0; i < 400 && fit.session?.complete == false; i++) {
        fit.guideSkip();
      }
    case 'answer':
      if (fit.isSessionComplete) fit.courseAnswer(0);
    case 'leave':
      fit.endGuide(EndWhy.just);
    case 'remind':
      fit.setTrainReminder(18 * 60);
    case 'off' || 'on':
      fit.setCourseOff(what.first == 'off');
    case 'sick':
      fit.courseSick();
    case 'better':
      fit.courseBetter();
    case 'later':
      fit.courseWait(CourseWait.later);
      c!.askAt = DateTime.now().add(Duration(seconds: int.parse(what[1])));
      fit
        ..syncTrainReminder()
        ..notifyListeners();
    case 'answered':
      unawaited(_timed());
    default:
      return 'unknown';
  }
  return 'done';
}

void _stop() {
  if (fit.isSessionComplete) fit.saveAndExit();
  if (fit.session != null) fit.discardSession();
}

int _answered = -1;

Future<void> _timed() async {
  final clock = Stopwatch(), all = <int>[];
  for (var i = 0; i < 9; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    clock
      ..reset()
      ..start();
    fit.setUnits(fit.units);
    await WidgetsBinding.instance.endOfFrame;
    all.add(clock.elapsedMilliseconds);
  }
  _answered = (all..sort())[4];
}

void _years(int workouts) {
  _stop();
  if (!fit.gear.containsKey('home')) fit.toggleSpot('home');
  fit
    ..setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 0, to: 1440)]]))
    ..makeCourse();
  final from = DateTime.now().subtract(Duration(days: workouts * 2 + 3));
  final c = Course(made: from)
    ..step = 30
    ..best = 30
    ..count = workouts
    ..due = todayDate();
  fit.course = c;
  int stepOf(int n) => 1 + (workouts - n) * 29 ~/ workouts;
  final moves = {for (var step = 1; step <= 30; step++) step: fit.courseStepMoves(step)};
  c.learned.addAll([for (final all in moves.values) for (final m in all) m.ex.id]);
  final now = DateTime.now();
  fit.sessions
    ..clear()
    ..addAll([
      for (var n = workouts; n > 0; n--)
        LoggedSession(DateTime(now.year, now.month, now.day - n * 2 - 1, 18), 1500, [
          for (final m in moves[stepOf(n)]!)
            LoggedExercise(m.ex.id, m.ex.name, m.ex.primary,
                [for (var k = 0; k < 2; k++) LoggedSet(10 + n % 5, 0, sec: fit.modeOf(m.ex.id).isEmpty ? null : 30)]),
        ], course: stepOf(n)),
    ]);
  fit.foodLog
    ..clear()
    ..addAll([
      for (var day = workouts * 2; day > 0; day--)
        for (final (i, meal) in const [Meal.breakfast, Meal.lunch, Meal.dinner].indexed)
          FoodEntry(
              id: 'f$day-$i',
              at: DateTime(now.year, now.month, now.day - day, 8 + i * 5),
              meal: meal,
              name: 'Made up meal ${day % 40}',
              grams: 300,
              per: const Macros(kcal: 640, protein: 35, carbs: 70, fat: 20)),
    ]);
  unawaited(fit.persistNow());
  fit.notifyListeners();
}

int _frames = 0;

final _born = DateTime.now().millisecondsSinceEpoch;

String _cover() {
  unawaited(const MethodChannel('gymmane/device').invokeMethod<Object?>('pickSound', {'current': null}));
  return 'asked';
}

void _say(String id, String answer) {
  const most = 700;
  final text = answer.replaceAll('\n', ' ');
  final many = math.max(1, (text.length / most).ceil());
  for (var i = 0; i < many; i++) {
    debugPrint('check says $id ${i + 1} of $many: ${text.substring(i * most, math.min(text.length, (i + 1) * most))}|');
  }
}

Map<String, Object?> _state() {
  final s = fit.session, g = fit.guide, last = fit.sessions.lastOrNull;
  final sets = [for (final e in s?.exercises ?? const []) ...e.sets];
  return {
    'born': _born,
    'route': fit.route,
    'step': fit.trainStep,
    'muscles': fit.selectedMuscles.join(','),
    'picks': fit.sessionPicks.length,
    'choosing': fit.choosing,
    'own': [for (final r in fit.routines) r.name],
    'level': fit.level,
    'live': s != null && !s.complete,
    'over': s?.complete ?? false,
    'name': fit.currentExercise?.name,
    'at': s?.currentIndex,
    'many': s?.exercises.length,
    'phase': g?.phase.name,
    'set': g?.set,
    'side': g?.side,
    'left': g?.left,
    'whole': g?.seconds,
    'runs': g?.running ?? false,
    'paused': fit.sessionPaused,
    'kg': fit.guideSet?.weight,
    'done': sets.where((st) => st.done).length,
    'sets': sets.length,
    'elapsed': s == null ? null : fit.sessionElapsed,
    'clock': DateTime.now().millisecondsSinceEpoch,
    'frames': _frames,
    'answered': _answered,
    'sheets': _sheets,
    'by': fit.bySets ? 'sets' : 'time',
    'reps': g?.reps,
    'started': fit.onboarded,
    'today': fit.today.kind.name,
    'course': switch (fit.course) {
      null => null,
      final c => {
          'step': c.step,
          'good': c.good,
          'count': c.count,
          'off': c.off,
          'sick': c.sick != null,
          'day': fit.courseDay.name,
          'spot': fit.courseSpot,
          'due': c.due?.difference(todayDate()).inDays,
          'next': daysBetween(todayDate(), fit.courseNext),
          'moves': [for (final m in fit.courseToday()) m.ex.name],
          'sets': [for (final m in fit.courseToday()) m.sets],
        },
    },
    'saved': fit.sessions.length,
    'year': fit.sessionsFrom(DateTime(DateTime.now().year), DateTime.now()).length,
    'rests': {
      for (final r in fit.muscleRests().entries)
        r.key: '${r.value.hours} h: ${[for (final p in r.value.parts.entries) '${p.key.name} ${p.value}'].join(', ')}',
    },
    'eaten': [
      for (final e in fit.entriesOn(todayDate())) '${e.meal.id} ${e.name} ${e.totalGrams.round()} g',
    ],
    'water': fit.waterOn(todayDate()),
    'last': last == null
        ? null
        : {
            'seconds': last.durationSec,
            'course': last.course,
            'felt': last.felt,
            'ex': [
              for (final e in last.exercises)
                {
                  'n': e.name,
                  's': [for (final st in e.sets) '${st.sec ?? st.reps}${st.sec == null ? ' reps' : ' s'} x ${st.weight}'],
                },
            ],
          },
  };
}

int get _sheets {
  var n = 0;
  _each((e) {
    if (e.widget is SheetHandle || e.widget is Dialog || e.widget is AlertDialog) n++;
  });
  return n;
}

void _each(void Function(Element e) see) {
  void look(Element e) {
    if (e.widget case Offstage(offstage: true)) return;
    see(e);
    e.visitChildren(look);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(look);
}

RenderBox? _seen(Element e) {
  final box = e.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize || box.size.isEmpty) return null;
  final view = View.of(e);
  final middle = box.localToGlobal(box.size.center(Offset.zero));
  if (!(Offset.zero & (view.physicalSize / view.devicePixelRatio)).contains(middle)) return null;
  final hit = HitTestResult();
  WidgetsBinding.instance.hitTestInView(hit, middle, view.viewId);
  bool under(RenderObject? o) {
    for (var at = o; at != null; at = at.parent) {
      if (at == box) return true;
    }
    return false;
  }

  return hit.path.any((h) => h.target is RenderObject && under(h.target as RenderObject)) ? box : null;
}

List<String> _words() {
  final out = <String>[];
  _each((e) {
    if (e.widget case Text(:final data?) when data.trim().isNotEmpty && _seen(e) != null) out.add(data);
  });
  return out;
}

String _where(String ask) {
  final parts = ask.split('@');
  final what = parts.first;
  String? found;
  _each((e) {
    final hit = switch (e.widget) {
      Text(:final data) => data == what,
      Semantics(:final properties) => properties.label == what,
      ExerciseArt(live: true) => what == 'Drawing',
      final other => '${other.runtimeType}' == what,
    };
    if (!hit) return;
    final box = parts.length > 1 ? e.findRenderObject() : _seen(e);
    if (box is! RenderBox || !box.hasSize) return;
    final by = View.of(e).devicePixelRatio;
    final spot = parts.length > 1 ? parts[1].split(',').map(double.parse).toList() : const [0.5, 0.5];
    final corner = box.localToGlobal(Offset.zero), size = box.size;
    final at = corner + Offset(size.width * spot[0], size.height * spot[1]);
    found = [at.dx, at.dy, corner.dx, corner.dy, corner.dx + size.width, corner.dy + size.height]
        .map((v) => (v * by).round())
        .join(' ');
  });
  return found ?? 'none';
}

String _played = 'not yet';

String _play() {
  OverlayState? over;
  _each((e) {
    if (e case StatefulElement(state: final OverlayState found)) over ??= found;
  });
  if (over == null) return 'none';
  _played = 'not yet';
  unawaited(_show(over!));
  return 'started';
}

Future<void> _show(OverlayState over) async {
  final arts = {
    for (final e in fit.allExercises)
      if (e.art.isNotEmpty) e.art,
  }.toList()
    ..sort();
  final figures = await Figures.load(), shown = ValueNotifier(''), board = GlobalKey();
  final entry = OverlayEntry(
    opaque: true,
    builder: (_) => Material(
      child: Center(
        child: RepaintBoundary(
          key: board,
          child: SizedBox.square(
            dimension: 340,
            child: ValueListenableBuilder(
              valueListenable: shown,
              builder: (_, art, _) => ExerciseArt(slug: art, height: 340, live: true),
            ),
          ),
        ),
      ),
    ),
  );
  over.insert(entry);
  final build = <int>[], raster = <int>[];
  void note(List<FrameTiming> all) {
    for (final t in all) {
      build.add(t.buildDuration.inMicroseconds);
      raster.add(t.rasterDuration.inMicroseconds);
    }
  }

  await Future<void>.delayed(const Duration(seconds: 1));
  final clock = Stopwatch()..start();
  SchedulerBinding.instance.addTimingsCallback(note);
  for (final art in arts) {
    shown.value = art;
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
  SchedulerBinding.instance.removeTimingsCallback(note);
  final seconds = clock.elapsedMilliseconds / 1000;
  final empty = <String>[], still = <String>[];
  Future<Uint8List> look() async {
    await WidgetsBinding.instance.endOfFrame;
    final image = await (board.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 0.6);
    final dots = await image.toByteData();
    image.dispose();
    return dots!.buffer.asUint8List();
  }

  int apart(Uint8List a, Uint8List b) {
    var n = 0;
    for (var i = 0; i < a.length; i += 4) {
      if ((a[i] - b[i]).abs() > 40) n++;
    }
    return n;
  }

  shown.value = '';
  await Future<void>.delayed(const Duration(milliseconds: 400));
  shown.value = arts.first;
  await Future<void>.delayed(const Duration(milliseconds: 400));
  for (final art in arts) {
    shown.value = art;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final first = await look(), blank = Uint8List(first.length);
    for (var i = 0; i < blank.length; i++) {
      blank[i] = first[(first.length ~/ 2 + 40) - (first.length ~/ 2 + 40) % 4 + i % 4];
    }
    if (apart(first, blank) < 250) empty.add(art);
    if (figures.motion(art)!.mode == FigureMode.hold) continue;
    var moved = 0;
    for (final wait in const [160, 700, 900]) {
      await Future<void>.delayed(Duration(milliseconds: wait));
      moved = apart(first, await look());
      if (moved > 5) break;
    }
    if (moved < 3) still.add(art);
  }
  entry.remove();
  double at(List<int> all, double part) => (all..sort())[((all.length - 1) * part).round()] / 1000;
  _played = jsonEncode({
    'shown': arts.length,
    'empty': empty,
    'still': still,
    'frames': build.length,
    'fps': (build.length / seconds).round(),
    'build': [at(build, 0.5), at(build, 0.95)],
    'raster': [at(raster, 0.5), at(raster, 0.95)],
  });
}

void _count() {
  var frames = 0, slow = 0, news = 0;
  final clock = Stopwatch()..start();
  SchedulerBinding.instance.addTimingsCallback((all) {
    frames += all.length;
    _frames += all.length;
    slow += all.where((t) => t.totalSpan.inMilliseconds > 100).length;
  });
  fit.addListener(() => news++);
  Timer.periodic(const Duration(seconds: 2), (_) {
    debugPrint('check ${clock.elapsed.inSeconds}s: frames $frames, slow $slow, news $news, '
        'asked ${_MadeUpXiaomi.asked}, memory ${ProcessInfo.currentRss ~/ 1048576} MB');
    frames = slow = news = _MadeUpXiaomi.asked = 0;
  });
}

@pragma('vm:entry-point')
Future<void> bandSync() async {
  await _MadeUpXiaomi.open();
  Timer.periodic(const Duration(seconds: 1), (_) => debugPrint('check hourly: asked ${_MadeUpXiaomi.asked}'));
  return app.bandSync();
}

class _MadeUpXiaomi extends HttpOverrides {
  _MadeUpXiaomi(this.port);

  final int port;

  static int asked = 0;

  static const _page = 1000;
  static const _day = 86400;

  static Future<void> open() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_answer);
    HttpOverrides.global = _MadeUpXiaomi(server.port);
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) => super.createHttpClient(context)
    ..connectionFactory = (url, proxyHost, proxyPort) => Socket.startConnect(InternetAddress.loopbackIPv4, port);

  static Future<void> _answer(HttpRequest request) async {
    asked++;
    final query = request.uri.queryParameters, path = request.uri.path;
    final response = request.response;
    if (query['_nonce'] == null || query['data'] == null) {
      response.statusCode = HttpStatus.notFound;
      return response.close();
    }
    final signed = XiaomiSeal.signedNonce(_secret, query['_nonce']!);
    final wish = jsonDecode(utf8.decode(XiaomiSeal.rc4(signed, base64.decode(query['data']!)))) as Map;
    final sports = path.endsWith('get_sport_records_by_time');
    final List<Map<String, Object?>> all;
    if (wish['params'] case final List<dynamic> wanted) {
      final now = _now;
      all = [for (final w in wanted) ..._rows('${(w as Map)['key']}', now - 2 * _day, now).take(1)];
    } else {
      final from = wish['start_time'] as int, to = math.min(wish['end_time'] as int, _now);
      all = sports
          ? _sports(from, to)
          : path.endsWith('get_aggregated_fitness_data_by_time')
              ? _daily('${wish['key']}', from, to)
              : _rows('${wish['key']}', from, to);
    }
    final start = int.tryParse('${wish['next_key']}') ?? 0, end = math.min(all.length, start + _page);
    final body = {
      'code': 0,
      'result': {
        sports ? 'sport_records' : 'data_list': all.sublist(math.min(start, all.length), end),
        'has_more': end < all.length,
        if (end < all.length) 'next_key': '$end',
      },
    };
    response.write(base64.encode(XiaomiSeal.rc4(signed, utf8.encode(jsonEncode(body)))));
    return response.close();
  }

  static int get _now => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  static Iterable<int> _every(int seconds, int from, int to) sync* {
    for (var t = to - to % seconds; t > from; t -= seconds) {
      yield t;
    }
  }

  static Map<String, Object?> _row(String key, int time, Map<String, Object?> value) =>
      {'key': key, 'time': time, 'sid': 'band', 'value': jsonEncode(value)};

  static List<Map<String, Object?>> _rows(String key, int from, int to) {
    List<Map<String, Object?>> each(int seconds, Map<String, Object?> Function(int time) value) =>
        [for (final t in _every(seconds, from, to)) _row(key, t, value(t))];
    return switch (key) {
      'heart_rate' => each(60, (t) => {'time': t, 'bpm': 55 + t ~/ 60 % 45}),
      'spo2' => each(600, (t) => {'time': t, 'spo2': 95 + t ~/ 600 % 5}),
      'stress' => each(600, (t) => {'time': t, 'stress': 15 + t ~/ 600 % 60}),
      'steps' => each(180, (t) => {'time': t, 'steps': 20 + t ~/ 180 % 30, 'distance': 20, 'calories': 1}),
      'calories' => each(120, (t) => {'time': t, 'calories': 1}),
      'resting_heart_rate' => each(_day, (t) => {'date_time': t, 'bpm': 54 + t ~/ _day % 5}),
      'sleep' => [
          for (final t in _every(_day, from, to))
            if (math.min(t + 23400, _now - 600) case final wake) _row(key, wake, _night(wake - 27000, wake)),
        ],
      _ => const [],
    };
  }

  static Map<String, Object?> _night(int bed, int wake) => {
        'bedtime': bed,
        'wake_up_time': wake,
        'avg_hrv': 45 + bed ~/ _day % 12,
        'min_hrv': 28,
        'max_hrv': 80,
        'avg_breath': 14.2,
        'items': [
          for (var (t, i) = (bed, 0); t < wake; t += 1500, i++)
            {'start_time': t, 'end_time': math.min(wake, t + 1500), 'state': const [3, 2, 3, 4, 3, 2, 4, 5][i % 8]},
        ],
      };

  static List<Map<String, Object?>> _daily(String key, int from, int to) => [
        for (final t in _every(_day, from, to))
          _row(
            key,
            t,
            switch (key) {
              'steps' => {'steps': 7000 + t ~/ _day % 9 * 400, 'distance': 5200, 'calories': 260},
              'heart_rate' => {'avg_hr': 72, 'min_hr': 48, 'max_hr': 151},
              'spo2' => {'avg_spo2': 97, 'min_spo2': 92, 'max_spo2': 100},
              'stress' => {'avg_stress': 34, 'min_stress': 6, 'max_stress': 78},
              _ => {'calories': 410},
            },
          ),
      ];

  static List<Map<String, Object?>> _sports(int from, int to) => [
        for (final t in _every(2 * _day, from, to))
          if (t + 28800 <= to)
            _row(t ~/ _day % 4 == 0 ? 'outdoor_running' : 'strength_training', t + 25200, {
              'start_time': t + 25200,
              'end_time': t + 28800,
              'duration': 3600,
              'calories': 380,
              'avg_hrm': 138,
              'max_hrm': 171,
              if (t ~/ _day % 4 == 0) 'distance': 8200,
            }),
      ];
}

Map<String, dynamic> _sample() {
  final now = DateTime.now();
  String at(int days, int hour) => DateTime(now.year, now.month, now.day - days, hour).toIso8601String();
  return {
    'onboarded': true,
    'profile': {'name': 'Check', 'sex': 'male', 'age': 28, 'born': 1998, 'h': 178, 'w': 78, 'act': 1.55, 'goal': 4},
    'units': 'kg',
    'theme': 'dark',
    'sessions': [
      for (var day = 30; day > 0; day -= 3)
        {
          'd': at(day, 8),
          'dur': 2700,
          'ex': [
            {
              'id': 'EIeI8Vf',
              'n': 'Barbell Bench Press',
              'p': 'chest',
              's': [
                for (var set = 0; set < 3; set++) {'r': 8, 'w': 60 - day * 0.5},
              ],
            },
            if (day.isEven)
              {
                'id': 'qXTaZnJ',
                'n': 'Barbell Full Squat',
                'p': 'quads',
                's': [
                  for (var set = 0; set < 3; set++) {'r': 8, 'w': 80 - day * 0.5},
                ],
              },
          ],
        },
      {
        'd': at(1, 18),
        'dur': 1800,
        'lv': 2,
        'ex': [
          for (final (id, name, muscle) in const [
            ('qXTaZnJ', 'Barbell Full Squat', 'quads'),
            ('EIeI8Vf', 'Barbell Bench Press', 'chest'),
          ])
            {
              'id': id,
              'n': name,
              'p': muscle,
              's': [
                for (var set = 0; set < 3; set++) {'r': 10, 'w': 60, 't': 40},
              ],
            },
        ],
      },
    ],
  };
}
