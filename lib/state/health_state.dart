part of 'fit_state.dart';

enum VitalKind { reading, daily }

typedef Vital = ({DateTime at, List<double> values, VitalKind kind});

enum DayRead { ready, loading, empty, failed }

enum NightPart { total, deep, light, rem, resting, hrv, stress }

typedef Usual = ({double low, double high});

typedef NightLine = ({NightPart part, double now, Usual? usual});

mixin HealthState on FitCore, ToolsState, LibraryState, XiaomiState, StepsState {
  static const healthDays = 30;
  static const healthKept = 365;

  final Set<HealthMetric> healthShown = {};

  Set<HealthMetric> healthGranted = {};
  final Set<HealthMetric> healthFailed = {};
  final Map<HealthMetric, Map<String, List<double>>> healthByDay = {};
  final Map<String, SleepNight> healthNights = {};
  final Map<HealthMetric, Map<String, List<double>>> _daysAside = {};
  final Map<String, SleepNight> _nightsAside = {};
  DateTime? healthSyncedAt;
  Map<String, BandSource> bandSources = {};
  Map<String, BandShare> bandSharing = {};
  String bandApp = '';
  bool? bandUnrestricted;
  DateTime? _bandWoken;
  final Map<HealthMetric, List<VitalReading>> healthReadings = {};
  DateTime? _healthFullAt;
  DateTime? _extrasAt;
  String? _changeToken;
  Future<void>? _healthRunning;
  Future<void>? _freshening;
  DateTime? _freshAt;
  bool healthBusy = false;
  bool hcWeights = false;
  bool hcWrite = false;
  bool hcWorkouts = false;
  bool _workoutsOff = false;
  DateTime? _workoutsFrom;
  final Set<int> hcSeenWeights = {};
  final Set<int> hcSeenWorkouts = {};

  static const hcWorkoutKinds = [
    'outdoor-run',
    'running',
    'outdoor-walk',
    'outdoor-hike',
    'outdoor-cycling',
    'cycling',
    'rowing',
    'rowing',
    'elliptical',
    'stair-climber',
    'stair-climber',
    'swim',
    'swim',
    'climbing',
    'football',
    'basketball',
    'volleyball',
    'tennis',
    'padel',
    'badminton',
    'squash',
    'table-tennis',
    'handball',
    'rugby',
    'boxing',
    'martial-arts',
    'skiing',
    'surfing',
    'dance',
    'golf',
  ];

  Future<bool> setHcWrite(bool on) async {
    if (on && !(await HealthMetrics.grantedKeys()).contains('writeWorkouts')) {
      await HealthMetrics.requestKeys(['writeWorkouts']);
      if (!(await HealthMetrics.grantedKeys()).contains('writeWorkouts')) {
        notifyListeners();
        return false;
      }
    }
    hcWrite = on;
    if (!on) _clearWorkoutRetries();
    _persist();
    notifyListeners();
    if (on) _backfillWorkouts();
    return true;
  }

  bool _backfilling = false;

  Future<void> _backfillWorkouts() async {
    if (_backfilling) return;
    _backfilling = true;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final since = DateTime.now().subtract(const Duration(days: 30));
      for (final s in sessions.where((s) => s.date.isAfter(since)).toList()) {
        if (!hcWrite) break;
        if (_hasWorkout(healthWorkoutId(s))) await _sendWorkout(s);
      }
    } finally {
      _backfilling = false;
    }
  }

  static String healthWorkoutId(LoggedSession s) => 'gymmane-${s.date.millisecondsSinceEpoch}';

  String healthWorkoutType(LoggedSession s) {
    if (s.exercises.isEmpty || s.exercises.any((e) => countsForMuscles(e.id))) return 'strength';
    final id = s.exercises.first.id.toLowerCase();
    if (kSportIcons.containsKey(id)) return id;
    bool has(List<String> words) => words.any(id.contains);
    if (has(['treadmill'])) return 'treadmill';
    if (has(['run', 'jog', 'sprint'])) return 'running';
    if (has(['walk', 'hike'])) return 'walking';
    if (has(['stationary', 'spin', 'assault', 'air-bike', 'airbike'])) return 'stationaryBike';
    if (has(['bike', 'cycl'])) return 'biking';
    if (has(['row'])) return 'rowing';
    if (has(['elliptical'])) return 'elliptical';
    if (has(['stair', 'step-mill', 'stepmill'])) return 'stairs';
    if (has(['swim'])) return 'swimming';
    return 'other';
  }

  String healthWorkoutNotes(LoggedSession s) {
    final text = s.moves.map((e) => e.name).join(' · ');
    return text.length > 500 ? '${text.substring(0, 497)}…' : text;
  }

  static String healthSegmentKind(String name) {
    final n = ' ${name.toLowerCase().replaceAll(RegExp(r'[-_]'), ' ')} ';
    bool has(List<String> words) => words.any(n.contains);
    if (has(['stretch'])) return 'unknown';
    if (has(['deadlift'])) return 'deadlift';
    if (has(['hip thrust', 'glute bridge'])) return 'hipThrust';
    if (has(['leg press'])) return 'legPress';
    if (has(['leg curl', 'hamstring curl', 'nordic'])) return 'legCurl';
    if (has(['leg extension'])) return 'legExtension';
    if (has(['leg raise', 'knee raise'])) return 'legRaise';
    if (has(['lunge', 'split squat'])) return 'lunge';
    if (has(['squat thrust', 'burpee'])) return 'burpee';
    if (has(['squat'])) return 'squat';
    if (has(['bench press', 'chest press', 'floor press'])) return 'benchPress';
    if (has(['pulldown', 'pull down'])) return 'latPullDown';
    if (has(['pull up', 'pullup', 'chin up', 'chinup'])) return 'pullUp';
    if (has(['tricep']) && has(['extension', 'pushdown', 'skull'])) {
      return has(['single arm', 'one arm']) ? 'singleArmTricepsExtension' : 'doubleArmTricepsExtension';
    }
    if (has(['lateral raise'])) return has(['dumbbell']) ? 'dumbbellLateralRaise' : 'lateralRaise';
    if (has(['front raise'])) return has(['dumbbell']) ? 'dumbbellFrontRaise' : 'frontRaise';
    if (has([' curl'])) return 'armCurl';
    if (has(['shoulder press', 'overhead press', 'military press', 'arnold press', 'push press'])) {
      return has(['barbell']) ? 'barbellShoulderPress' : 'shoulderPress';
    }
    if (has(['dumbbell row'])) return 'dumbbellRow';
    if (has(['plank'])) return 'plank';
    if (has(['crunch'])) return 'crunch';
    if (has(['sit up', 'situp'])) return 'sitUp';
    if (has(['kettlebell swing'])) return 'kettlebellSwing';
    if (has(['back extension', 'hyperextension'])) return 'backExtension';
    if (has(['mountain climber'])) return 'mountainClimber';
    if (has(['jumping jack'])) return 'jumpingJack';
    if (has(['jump rope'])) return 'jumpRope';
    if (has(['ball slam', 'slam ball'])) return 'ballSlam';
    return 'weightlifting';
  }

  List<Map<String, Object>> healthWorkoutSegments(LoggedSession s) {
    if (healthWorkoutType(s) != 'strength') return const [];
    final done = s.exercises.where((e) => e.sets.isNotEmpty).toList();
    final total = done.fold<int>(0, (n, e) => n + e.sets.length);
    final start = s.day.millisecondsSinceEpoch;
    final span = s.date.millisecondsSinceEpoch - start;
    if (total == 0 || span <= 0) return const [];
    final out = <Map<String, Object>>[];
    var count = 0;
    for (final e in done) {
      final from = start + span * count ~/ total;
      count += e.sets.length;
      final to = start + span * count ~/ total;
      if (to <= from) continue;
      final reps = e.sets.fold<int>(0, (n, x) => n + (x.sided ? x.left! + x.right! : x.reps));
      out.add({
        'start': from,
        'end': to,
        'type': countsForMuscles(e.id) ? healthSegmentKind(exerciseById(e.id)?.name ?? e.name) : 'unknown',
        'reps': reps,
      });
    }
    return out;
  }

  void goHealth() {
    _openTab('health');
    refreshHealth();
  }

  @override
  bool isWatchImport(LoggedSession s) =>
      s.routineId == null &&
      s.name == null &&
      s.exercises.length == 1 &&
      s.exercises.single.sets.length == 1 &&
      s.exercises.single.sets.single.sec == s.durationSec &&
      hcSeenWorkouts.contains(s.day.millisecondsSinceEpoch ~/ 60000);

  bool _fromBand(LoggedSession s) {
    if (isWatchImport(s)) return true;
    final e = s.exercises.length == 1 ? s.exercises.single : null;
    if (e == null || s.routineId != null || e.sets.any((x) => x.reps > 0) || _spansOf(s, e).isNotEmpty) return false;
    final from = s.day.millisecondsSinceEpoch ~/ 60000 - _shortest ~/ 60, to = s.date.millisecondsSinceEpoch ~/ 60000;
    return hcSeenWorkouts.any((m) => m >= from && m < to);
  }

  static const _retryNote = 'pendingWorkouts';
  static const _goneNote = 'goneWorkouts';
  final _pendingWorkouts = <String>{};
  final _goneWorkouts = <String>{};
  final _sendingWorkouts = <String, Object>{};

  void _clearWorkoutRetries() {
    _pendingWorkouts.clear();
    _goneWorkouts.clear();
    _sendingWorkouts.clear();
    if (readOnly) return;
    for (final note in [_retryNote, _goneNote]) {
      if ((Store.instance.note(note) ?? '').isNotEmpty) Store.instance.setNote(note, '');
    }
  }

  void _loadWorkoutRetries() {
    if (!hcWrite) return;
    for (final (note, into) in [(_retryNote, _pendingWorkouts), (_goneNote, _goneWorkouts)]) {
      final ids = Store.instance.note(note) ?? '';
      if (ids.isNotEmpty) into.addAll(ids.split(','));
    }
  }

  void _rememberWorkout(String id, bool pending) => _noteWorkout(_retryNote, _pendingWorkouts, id, pending);

  void _noteWorkout(String note, Set<String> ids, String id, bool on) {
    final changed = on ? ids.add(id) : ids.remove(id);
    if (changed && !readOnly) Store.instance.setNote(note, ids.join(','));
  }

  bool _hasWorkout(String id) => [...sessions, ?openedAgain].any((s) => healthWorkoutId(s) == id);

  Future<void> _dropWorkout(String id) async {
    _noteWorkout(_goneNote, _goneWorkouts, id, true);
    final gone = await deleteHealthWorkout(id);
    if (!gone) return;
    _noteWorkout(_goneNote, _goneWorkouts, id, false);
    final back = hcWrite ? sessions.where((s) => healthWorkoutId(s) == id).firstOrNull : null;
    if (back != null) await _sendWorkout(back);
  }

  Future<void> _sendWorkout(LoggedSession s) async {
    if (readOnly || !hcWrite || s.durationSec <= 0 || _fromBand(s)) return;
    final id = healthWorkoutId(s);
    final attempt = Object();
    _sendingWorkouts[id] = attempt;
    _noteWorkout(_goneNote, _goneWorkouts, id, false);
    _rememberWorkout(id, true);
    final sent = await writeHealthWorkout(s);
    if (_sendingWorkouts[id] != attempt) {
      if (sent && hcWrite && !_hasWorkout(id)) await _dropWorkout(id);
      return;
    }
    _sendingWorkouts.remove(id);
    _rememberWorkout(id, !sent && hcWrite && _hasWorkout(id));
  }

  Future<bool> writeHealthWorkout(LoggedSession s) {
    final title = s.name?.trim().isNotEmpty == true ? s.name!.trim() : t.healthWorkoutTitle;
    return HealthMetrics.writeWorkout(
      id: healthWorkoutId(s),
      start: s.day,
      end: s.date,
      type: healthWorkoutType(s),
      title: title,
      notes: healthWorkoutNotes(s),
      segments: healthWorkoutSegments(s),
    );
  }

  @override
  void healthSave(LoggedSession s) {
    if (hcWrite) _sendWorkout(s);
  }

  @override
  void healthForget(LoggedSession s) {
    final id = healthWorkoutId(s);
    _sendingWorkouts.remove(id);
    _rememberWorkout(id, false);
    if (hcWrite && !readOnly) unawaited(_dropWorkout(id));
  }

  Future<bool> deleteHealthWorkout(String id) => HealthMetrics.deleteWorkout(id);

  Future<bool> setHcWeights(bool on) async {
    if (on && !(await HealthMetrics.grantedKeys()).contains('weight')) {
      await HealthMetrics.requestKeys(['weight']);
      if (!(await HealthMetrics.grantedKeys()).contains('weight')) {
        notifyListeners();
        return false;
      }
    }
    hcWeights = on;
    _persist();
    notifyListeners();
    if (on) refreshHealth();
    return true;
  }

  Future<bool> setHcWorkouts(bool on) async {
    if (on && !xiaomiOn && !(await HealthMetrics.grantedKeys()).contains('workouts')) {
      await HealthMetrics.requestKeys(['workouts']);
      if (!(await HealthMetrics.grantedKeys()).contains('workouts')) {
        notifyListeners();
        return false;
      }
    }
    _takeWorkouts(on, from: DateTime.now().subtract(const Duration(days: _backDays)));
    _persist();
    notifyListeners();
    if (!on) return true;
    refreshHealth();
    unawaited(fileBand());
    return true;
  }

  void _takeWorkouts(bool on, {DateTime? from}) {
    hcWorkouts = on;
    _workoutsOff = !on;
    _workoutsFrom = on ? from : null;
  }

  static const _backDays = 30;
  static const _shortest = 180;

  DateTime get _bandSince {
    final edge = DateTime.now().subtract(const Duration(days: _backDays)), from = _workoutsFrom;
    return from != null && from.isAfter(edge) ? from : edge;
  }

  bool _newWorkout(DateTime start, DateTime end) {
    final minute = start.millisecondsSinceEpoch ~/ 60000;
    if (hcSeenWorkouts.any((m) => (m - minute).abs() * 60 < _shortest)) return false;
    hcSeenWorkouts.add(minute);
    final half = end.difference(start).inSeconds ~/ 2;
    return !sessions.any((s) {
      final from = s.day.isAfter(start) ? s.day : start;
      final to = s.date.isBefore(end) ? s.date : end;
      return to.difference(from).inSeconds > half;
    });
  }

  int importBandWorkouts() {
    if (!hcWorkouts || !xiaomiHeld || midWorkout) return 0;
    final since = _bandSince;
    var added = 0;
    for (final w in xiaomi.workouts.values.toList()..sort((a, b) => a.start.compareTo(b.start))) {
      final id = w.exerciseId;
      final ex = id == null ? null : exerciseById(id);
      if (ex == null || w.seconds < _shortest || w.start.isBefore(since) || !_newWorkout(w.start, w.end)) continue;
      final km = w.meters == null ? null : _round3(w.meters! / 1000);
      sessions.add(LoggedSession(
        w.start.add(Duration(seconds: w.seconds)),
        w.seconds,
        [
          LoggedExercise(ex.id, ex.name, ex.primary, [LoggedSet(0, 0, sec: w.seconds, km: km)], kcal: w.kcal),
        ],
        hrAvg: w.heart,
        hrMax: w.peak,
        kcal: w.kcal,
        band: w.heart == null ? BandHeart.waiting : BandHeart.all,
      ));
      added++;
    }
    if (added > 0) sessions.sort((a, b) => a.date.compareTo(b.date));
    return added;
  }

  int importWatchWorkouts(List<List<double>> rows) {
    if (midWorkout) return 0;
    final since = _workoutsFrom;
    var added = 0;
    for (final r in rows) {
      if (r.length < 3) continue;
      final kind = r[2].round();
      final id = kind < 0 ? null : hcWorkoutKinds.elementAtOrNull(kind);
      final ex = id == null || id == 'outdoor-walk' ? null : exerciseById(id);
      final start = DateTime.fromMillisecondsSinceEpoch(r[0].round());
      final seconds = (r[1] - r[0]) ~/ 1000;
      final end = start.add(Duration(seconds: seconds));
      if (ex == null || seconds < _shortest || seconds > 24 * 3600) continue;
      if ((since?.isAfter(start) ?? false) || !_newWorkout(start, end)) continue;
      sessions.add(LoggedSession(end, seconds, [
        LoggedExercise(ex.id, ex.name, ex.primary, [LoggedSet(0, 0, sec: seconds)]),
      ]));
      added++;
    }
    if (added > 0) sessions.sort((a, b) => a.date.compareTo(b.date));
    return added;
  }

  bool importWeighIns(List<List<double>> rows) {
    var added = false;
    for (final r in rows) {
      final at = DateTime.fromMillisecondsSinceEpoch(r[0].round());
      final kg = r[1];
      final key = r[0].round() ~/ 60000;
      if (!kg.isFinite || kg < 20 || kg > 400 || !hcSeenWeights.add(key)) continue;
      final dup = bodyweight.any((b) => (b.date.difference(at).inMinutes).abs() <= 120 && (b.kg - kg).abs() < 0.06);
      if (dup) continue;
      bodyweight.add(BodyweightEntry(at, (kg * 100).round() / 100));
      added = true;
    }
    if (added) {
      bodyweight.sort((a, b) => a.date.compareTo(b.date));
      profile.weightKg = bodyweight.last.kg;
      _seedCalculatorsFromProfile();
    }
    return added;
  }

  static ({int avg, int max})? heartOver(List<VitalReading> all, DateTime from, DateTime to) {
    final read = [for (final r in all) if (!r.at.isBefore(from) && !r.at.isAfter(to)) r];
    if (read.length < 3 || read.last.at.difference(read.first.at) * 2 < to.difference(from)) return null;
    var sum = 0.0, top = 0.0;
    var held = 0;
    for (final (i, r) in read.indexed) {
      final until = i + 1 < read.length ? read[i + 1].at : to;
      final seconds = until.difference(r.at).inSeconds.clamp(1, 600);
      sum += r.value * seconds;
      held += seconds;
      top = math.max(top, r.value);
    }
    return (avg: (sum / held).round(), max: top.round());
  }

  static bool bandCounts(LoggedSession s) =>
      s.durationSec >= _shortest && s.date.microsecondsSinceEpoch % Duration.microsecondsPerSecond != 0;

  List<BandWorkout> bandWorkoutsIn(LoggedSession s) {
    final parts = [
      for (final w in xiaomi.workouts.values)
        if (w.secondsWithin(s.day, s.date) * 5 >= w.seconds * 3) w,
    ];
    final inside = parts.fold(0, (n, w) => n + w.secondsWithin(s.day, s.date));
    return inside * 5 >= s.durationSec * 3 ? parts : const [];
  }

  static (int?, int?, int?, BandHeart) _bandPart(LoggedSession s) => (s.hrAvg, s.hrMax, s.kcal, s.band);

  bool fileBandWorkouts(LoggedSession s) {
    final parts = bandWorkoutsIn(s);
    if (parts.isEmpty) return false;
    final before = _bandPart(s);
    if (parts.every((w) => w.kcal != null)) s.kcal = parts.fold<int>(0, (n, w) => n + w.kcal!);
    if (!s.liveHeart && parts.every((w) => w.heart != null)) {
      final seconds = parts.fold(0, (n, w) => n + w.seconds);
      s
        ..hrAvg = (parts.fold(0, (n, w) => n + w.heart! * w.seconds) / seconds).round()
        ..hrMax = parts.map((w) => w.peak ?? w.heart!).reduce(math.max)
        ..band = BandHeart.all;
    }
    return before != _bandPart(s);
  }

  Future<bool?> fileBandHeart(LoggedSession s) async {
    const heart = HealthMetric.heartRate;
    final newest = healthReadings[heart]?.lastOrNull?.at;
    if (!healthShown.contains(heart) || newest == null || newest.isBefore(s.day)) return false;
    final turn = _pastTurn;
    if (_before(s.day)) await loadReadings(heart, s.day, s.date);
    if (turn != _pastTurn || _pastFailed.any((k) => k.$1 == heart && _covers(s, k.$2))) return null;
    if (!sessions.contains(s) || !s.bandWaiting) return false;
    final before = _bandPart(s);
    final over = newest.isAfter(s.date);
    final got = s.liveHeart ? null : heartOver(readingsDuring(heart, s.day, s.date), s.day, s.date);
    if (got != null) {
      s
        ..hrAvg = got.avg
        ..hrMax = got.max
        ..band = over ? BandHeart.all : BandHeart.some;
    } else if (over) {
      s.band = BandHeart.none;
    }
    return before != _bandPart(s);
  }

  static const _after = Duration(seconds: 30);

  static int? _mean(List<VitalReading> all) =>
      all.isEmpty ? null : (all.fold(0.0, (n, r) => n + r.value) / all.length).round();

  static List<SetSpan> _spansOf(LoggedSession s, LoggedExercise e) => [
        for (final x in e.spans)
          if (x.from.isBefore(s.date) && s.day.difference(x.to) < const Duration(hours: 2)) x,
      ];

  Future<bool?> fileBandParts(LoggedSession s) async {
    const heart = HealthMetric.heartRate, air = HealthMetric.spo2;
    final spans = [for (final e in s.exercises) ..._spansOf(s, e)];
    final newest = healthReadings[heart]?.lastOrNull?.at;
    if (s.split || newest == null || newest.isBefore(s.day)) return false;
    final old = _before(s.day);
    if (old && spans.isEmpty) return false;
    final from = spans.fold(s.day, (a, x) => x.from.isBefore(a) ? x.from : a);
    final to = s.date.add(_after);
    if (old) {
      final turn = _pastTurn;
      for (final m in [heart, if (healthShown.contains(air)) air]) {
        await loadReadings(m, from, to);
        if (turn != _pastTurn || _pastFailed.any((k) => k.$1 == m && _covers(s, k.$2))) return null;
      }
    }
    if (!sessions.contains(s)) return false;
    final beats = healthShown.contains(heart) ? readingsDuring(heart, from, to) : const <VitalReading>[];
    final airs = healthShown.contains(air) ? readingsDuring(air, from, to) : const <VitalReading>[];
    (int?, List<(int?, int?, int?)>) now() => (s.oxygen, [for (final e in s.exercises) (e.heart, e.peak, e.oxygen)]);
    final (oxygen, parts) = now();
    s.oxygen = _mean(airs) ?? s.oxygen;
    for (final e in s.exercises) {
      final own = _spansOf(s, e);
      if (own.isEmpty) continue;
      bool within(VitalReading r, DateTime a, DateTime b) => !r.at.isBefore(a) && !r.at.isAfter(b);
      final felt = [for (final r in beats) if (own.any((x) => within(r, x.from, x.to.add(_after)))) r];
      if (felt.length > 1) {
        e
          ..heart = _mean(felt)
          ..peak = felt.map((r) => r.value).reduce(math.max).round();
      }
      final first = own.map((x) => x.from).reduce((a, b) => a.isBefore(b) ? a : b);
      final last = own.map((x) => x.to).reduce((a, b) => a.isAfter(b) ? a : b);
      e.oxygen = _mean([for (final r in airs) if (within(r, first, last.add(_after))) r]) ?? e.oxygen;
    }
    s.split = newest.isAfter(to);
    final (after, own) = now();
    return s.split || after != oxygen || !listEquals(own, parts);
  }

  static bool _covers(LoggedSession s, String day) =>
      HealthMetrics.dayKey(dayOf(s.day)) == day || HealthMetrics.dayKey(dayOf(s.date)) == day;

  bool _filing = false;
  bool _fileAgain = false;

  Future<void> fileBand() async {
    if (readOnly) return;
    if (_filing) {
      _fileAgain = true;
      return;
    }
    _filing = true;
    void keep(bool changed) {
      if (!changed) return;
      _persist();
      notifyListeners();
    }

    try {
      final fresh = importBandWorkouts() > 0;
      final since = DateTime.now().subtract(const Duration(days: _backDays));
      final recent = [for (final s in sessions) if (s.date.isAfter(since) && (bandCounts(s) || isWatchImport(s))) s];
      final open = [for (final s in recent) if (s.kcal == null || s.bandWaiting) s];
      keep([for (final s in open) fileBandWorkouts(s)].contains(true) || fresh);
      for (final s in recent.reversed.where((s) => s.bandWaiting)) {
        final changed = await fileBandHeart(s);
        if (changed == null) break;
        keep(changed);
      }
      for (final s in recent.reversed.where((s) => !s.split)) {
        final changed = await fileBandParts(s);
        if (changed == null) break;
        keep(changed);
      }
      if (recent.isEmpty || !recent.last.bandWaiting) _bandHurry = null;
    } finally {
      _filing = false;
      if (_fileAgain) {
        _fileAgain = false;
        unawaited(fileBand());
      }
    }
  }

  DateTime? _bandHurry;

  bool get bandHurry => _bandHurry?.isAfter(DateTime.now()) ?? false;

  @override
  bool get bandWorn {
    final at = bandLastAt;
    return healthShown.contains(HealthMetric.heartRate) &&
        at != null &&
        DateTime.now().difference(at) < const Duration(days: 1);
  }

  bool bandBringing(LoggedSession s) => bandHurry && bandWorn && s.bandWaiting && s.hrAvg == null;

  @override
  void bandAfterWorkout(LoggedSession s) {
    if (!onAndroid || !bandCounts(s) || (!xiaomiOn && bandLastAt == null)) return;
    _bandHurry = DateTime.now().add(const Duration(minutes: 5));
    wakeBand(asked: true);
    refreshXiaomiSoon();
  }

  @override
  void _bandMoved(LoggedSession s) {
    if (!bandCounts(s)) return;
    if (!s.liveHeart) {
      s
        ..hrAvg = null
        ..hrMax = null
        ..band = BandHeart.waiting;
    }
    s
      ..kcal = null
      ..oxygen = null
      ..split = false;
    unawaited(fileBand());
  }

  @override
  void xiaomiSynced() {
    super.xiaomiSynced();
    unawaited(fileBand());
  }

  Future<void> syncHealthExtras() async {
    if (hcWrite && !readOnly) {
      for (final id in _goneWorkouts.toList()) {
        if (!hcWrite || !_goneWorkouts.contains(id)) continue;
        _hasWorkout(id) ? _noteWorkout(_goneNote, _goneWorkouts, id, false) : await _dropWorkout(id);
      }
      for (final id in _pendingWorkouts.toList()) {
        if (!hcWrite) break;
        if (_sendingWorkouts.containsKey(id) || !_pendingWorkouts.contains(id)) continue;
        final s = sessions.where((s) => healthWorkoutId(s) == id).firstOrNull;
        if (s == null && _hasWorkout(id)) continue;
        if (s == null || s.durationSec <= 0 || _fromBand(s)) {
          _rememberWorkout(id, false);
        } else {
          await _sendWorkout(s);
        }
      }
    }
    if (!hcWeights && !hcWorkouts) return;
    final keys = await HealthMetrics.grantedKeys();
    final now = DateTime.now();
    var dirty = false;
    if (hcWeights && keys.contains('weight')) {
      final rows = await HealthMetrics.readKey('weight', now.subtract(const Duration(days: 30)), now);
      if (rows != null && hcWeights && importWeighIns(rows)) dirty = true;
    }
    if (hcWorkouts && keys.contains('workouts')) {
      final rows = await HealthMetrics.readKey('workouts', now.subtract(const Duration(days: 30)), now);
      if (rows != null && hcWorkouts && importWatchWorkouts(rows) > 0) dirty = true;
    }
    if (!dirty) return;
    _persist();
    notifyListeners();
  }

  List<HealthMetric> get _healthOn => [for (final m in HealthMetric.values) if (healthShown.contains(m)) m];

  List<HealthMetric> get healthMetrics => [for (final m in _healthOn) if (!healthWaiting(m)) m];

  bool healthWaiting(HealthMetric m) =>
      m.onlyWithData && healthShown.contains(m) && (healthByDay[m]?.isEmpty ?? true);

  bool healthKnown(HealthMetric m) =>
      !m.onlyWithData ||
      _daysAside.containsKey(m) ||
      [healthByDay[m], xiaomi.days[m]].any((days) => days?.isNotEmpty ?? false);

  void _showHealth(Iterable<HealthMetric> metrics) {
    healthShown.addAll(metrics);
    for (final m in metrics) {
      if (_daysAside.remove(m) case final days?) healthByDay[m] = {...days, ...?healthByDay[m]};
      if (m != HealthMetric.sleep) continue;
      final nights = {..._nightsAside, ...healthNights};
      healthNights
        ..clear()
        ..addAll(nights);
      _nightsAside.clear();
    }
  }

  void _hideHealth(HealthMetric m) {
    healthShown.remove(m);
    if (healthByDay.remove(m) case final days? when days.isNotEmpty) _daysAside[m] = {...?_daysAside[m], ...days};
    if (m != HealthMetric.sleep) return;
    _nightsAside.addAll(healthNights);
    healthNights.clear();
  }

  bool healthAllowed(HealthMetric m) => xiaomiOn || healthGranted.contains(m) || (healthByDay[m]?.isNotEmpty ?? false);

  Vital? vital(HealthMetric m) {
    final daily = healthLatest(m);
    if (!m.pointwise || m == HealthMetric.stress) return daily == null ? null : (at: daily.day, values: daily.values, kind: VitalKind.daily);
    final best = healthReadings[m]?.lastOrNull;
    if (best != null && (daily == null || !daily.day.isAfter(dayOf(best.at)))) {
      return (at: best.at, values: [best.value], kind: VitalKind.reading);
    }
    return daily == null ? null : (at: daily.day, values: daily.values, kind: VitalKind.daily);
  }

  final Set<SleepStage> nightStages = {};
  HealthMetric? nightLine = HealthMetric.heartRate;
  final Map<(HealthMetric, String), List<VitalReading>> _past = {};
  final Map<(HealthMetric, String), Future<void>> _pastRunning = {};
  final Set<(HealthMetric, String)> _pastFailed = {};
  int _pastTurn = 0;

  static bool _before(DateTime day) => dayOf(day).isBefore(shiftDays(todayDate(), -1));

  List<VitalReading> readingsOn(HealthMetric m, DateTime day) {
    final at = dayOf(day);
    final past = _before(at) ? _past[(m, HealthMetrics.dayKey(at))] : null;
    return past ??
        [
          for (final r in healthReadings[m] ?? const <VitalReading>[])
            if (dayOf(r.at) == at) r,
        ];
  }

  List<VitalReading> readingsDuring(HealthMetric m, DateTime from, DateTime to) => [
        for (var d = dayOf(from); !d.isAfter(to); d = shiftDays(d, 1))
          for (final r in readingsOn(m, d))
            if (!r.at.isBefore(from) && !r.at.isAfter(to)) r,
      ];

  DayRead dayRead(HealthMetric m, DateTime day) {
    if (readingsOn(m, day).length > 1) return DayRead.ready;
    final key = (m, HealthMetrics.dayKey(day));
    if (_pastRunning.containsKey(key) || !_before(day) && healthBusy) return DayRead.loading;
    return _pastFailed.contains(key) ? DayRead.failed : DayRead.empty;
  }

  bool readsThroughDay(HealthMetric m) =>
      XiaomiHealth.groupOf(m) != null || readingsOn(m, vital(m)?.at ?? todayDate()).length > 1;

  Future<void> loadReadings(HealthMetric m, DateTime from, [DateTime? until]) {
    final last = dayOf(until ?? from);
    final days = [
      for (var d = dayOf(from); !d.isAfter(last); d = shiftDays(d, 1))
        if (m.pointwise && _before(d)) d,
    ];
    final missing = [
      for (final d in days)
        if ((m, HealthMetrics.dayKey(d)) case final key
            when !_pastRunning.containsKey(key) && (!_past.containsKey(key) || _pastFailed.contains(key)))
          d,
    ];
    if (missing.isNotEmpty) {
      final run = _readPast(m, missing);
      for (final d in missing) {
        _pastRunning[(m, HealthMetrics.dayKey(d))] = run;
      }
    }
    return Future.wait([for (final d in days) ?_pastRunning[(m, HealthMetrics.dayKey(d))]]);
  }

  Future<void> _readPast(HealthMetric m, List<DateTime> days) async {
    final turn = _pastTurn;
    final from = days.first, to = shiftDays(days.last, 1);
    final keys = [for (final d in days) (m, HealthMetrics.dayKey(d))];
    try {
      final (own, cloud) = await (
        healthGranted.contains(m) ? _ownReadings(m, from, to) : Future.value(const <VitalReading>[]),
        xiaomiReadings(m, from, to),
      ).wait;
      if (turn != _pastTurn) return;
      final all = bothReadings(own ?? const [], cloud);
      for (final key in keys) {
        final found = [for (final r in all) if (HealthMetrics.dayKey(r.at) == key.$2) r];
        final lost = own == null || cloud == null;
        lost ? _pastFailed.add(key) : _pastFailed.remove(key);
        if (found.isNotEmpty || !lost) _past[key] = found;
      }
    } finally {
      if (turn == _pastTurn) keys.forEach(_pastRunning.remove);
      notifyListeners();
    }
  }

  Future<List<VitalReading>?> _ownReadings(HealthMetric m, DateTime from, DateTime to) async {
    final rows = await switch (m) {
      HealthMetric.heartRate => HealthMetrics.readKey('workoutHr', from, to),
      HealthMetric.restingHr => HealthMetrics.readKey('restingNow', from, to),
      _ => HealthMetrics.read(m, from, to),
    };
    return rows == null ? null : HealthMetrics.readingsOf(rows);
  }

  void _dropPast() {
    _pastTurn++;
    _past.clear();
    _pastRunning.clear();
    _pastFailed.clear();
  }

  Future<void> loadNight(SleepNight night) => Future.wait([
        for (final m in kNightLines)
          if (healthShown.contains(m)) loadReadings(m, night.start, night.end),
      ]);

  void pickNightStage(SleepStage stage) {
    if (!nightStages.remove(stage)) nightStages.add(stage);
    if (nightStages.length == 4) nightStages.clear();
    notifyListeners();
  }

  void pickNightLine(HealthMetric metric) {
    nightLine = nightLine == metric ? null : metric;
    _persist();
    notifyListeners();
  }

  Usual? usualRange(HealthMetric m, DateTime day) => _usual((d) => healthOnDay(m, d)?.first, day);

  double? get stressLately {
    final today = todayDate();
    double? on(DateTime day) => healthOnDay(HealthMetric.stress, day)?.first;
    return on(today) ?? on(shiftDays(today, -1));
  }

  List<NightLine> get nightLines {
    final today = todayDate();
    double? of(NightPart part, DateTime day) {
      final night = nightOn(day);
      double? stage(SleepStage s) => night == null || !night.staged ? null : night.minutesOf(s).toDouble();
      return switch (part) {
        NightPart.total => night == null || night.totalMinutes <= 0 ? null : night.totalMinutes.toDouble(),
        NightPart.deep => stage(SleepStage.deep),
        NightPart.light => stage(SleepStage.light),
        NightPart.rem => stage(SleepStage.rem),
        NightPart.resting => healthOnDay(HealthMetric.restingHr, day)?.first,
        NightPart.hrv => healthOnDay(HealthMetric.hrv, day)?.first,
        NightPart.stress => day == today ? stressLately : healthOnDay(HealthMetric.stress, day)?.first,
      };
    }

    return [
      for (final part in NightPart.values)
        if (of(part, today) case final now?) (part: part, now: now, usual: _usual((d) => of(part, d), today)),
    ];
  }

  static const _nightsLeast = 14;
  static const _farBelow = 120;

  int? get sleptLess {
    final today = todayDate(), slept = sleptOn(today) ?? 0;
    final before = [for (var i = 1; i <= healthDays; i++) ?sleptOn(shiftDays(today, -i))].where((m) => m > 0);
    if (slept <= 0 || before.length < _nightsLeast) return null;
    final less = (before.reduce((a, b) => a + b) / before.length).round() - slept;
    return less >= _farBelow ? less : null;
  }

  Usual? _usual(double? Function(DateTime day) of, DateTime day) {
    final before = [for (var i = 1; i <= healthDays; i++) ?of(shiftDays(day, -i))];
    if (before.length < 7) return null;
    final mean = before.reduce((a, b) => a + b) / before.length;
    final spread = math.sqrt(before.fold(0.0, (s, v) => s + (v - mean) * (v - mean)) / (before.length - 1));
    final wide = math.max(spread, mean.abs() * 0.03);
    return (low: mean - wide, high: mean + wide);
  }

  Future<bool> allowAllHealth() async {
    final missing = [for (final m in HealthMetric.offered) if (!healthGranted.contains(m)) m.name];
    if (!(await HealthMetrics.grantedKeys()).contains('steps')) missing.add('steps');
    if (missing.isNotEmpty) {
      await HealthMetrics.requestKeys(missing);
      healthGranted = await HealthMetrics.granted();
    }
    if ((await HealthMetrics.grantedKeys()).contains('steps')) await stepsAllowed();
    final now = [for (final m in HealthMetric.offered) if (healthGranted.contains(m)) m];
    if (now.isEmpty) {
      notifyListeners();
      return false;
    }
    _showHealth([...now, HealthMetric.stress]);
    _persist();
    notifyListeners();
    await _healthRunning;
    await refreshHealth();
    return now.length == HealthMetric.offered.length;
  }

  void loadHealth(Map<String, dynamic>? j) {
    hcWeights = j?['w'] == true;
    sleepGoal = ((j?['sleepGoal'] as num?)?.toInt() ?? 8 * 60).clamp(5 * 60, 11 * 60);
    hcWrite = j?['wo'] == true;
    hcWorkouts = j?['imp'] == true;
    _workoutsOff = j?['impOff'] == true;
    final from = j?['impFrom'];
    _workoutsFrom = from is num ? DateTime.fromMillisecondsSinceEpoch(from.toInt()) : null;
    hcSeenWorkouts
      ..clear()
      ..addAll([for (final k in (j?['seenWo'] as List?) ?? const []) if (k is num) k.toInt()]);
    hcSeenWeights
      ..clear()
      ..addAll([for (final k in (j?['seen'] as List?) ?? const []) if (k is num) k.toInt()]);
    final byName = HealthMetric.values.asNameMap();
    healthShown
      ..clear()
      ..addAll([for (final k in (j?['on'] as List?) ?? const []) ?byName[k]].where(HealthMetric.listed.contains));
    if (j?['hr'] == true) healthShown.add(HealthMetric.heartRate);
    if (healthShown.isNotEmpty && j?['stress'] != true) healthShown.add(HealthMetric.stress);
    final aside = j?['aside'] as Map?;
    for (final (into, raw) in [(healthByDay, j?['days']), (_daysAside, aside?['days'])]) {
      into.clear();
      ((raw as Map?) ?? const {}).forEach((k, v) {
        final m = byName[k];
        if (m == null || v is! Map) return;
        if (!HealthMetric.listed.contains(m) && m != HealthMetric.bloodPressure) return;
        final days = v.map((d, xs) => MapEntry(d as String, [for (final x in xs as List) (x as num).toDouble()]));
        if (m == HealthMetric.restingHr) days.removeWhere((_, xs) => xs.length > 1);
        into[m] = days;
      });
    }
    for (final (into, raw) in [(healthNights, j?['nights']), (_nightsAside, aside?['nights'])]) {
      into.clear();
      ((raw as Map?) ?? const {}).forEach((k, v) {
        final night = SleepNight.fromJson(v);
        if (k is String && night != null) into[k] = night;
      });
    }
    _showHealth({...healthShown});
    if (healthShown.isNotEmpty) HealthMetric.listed.where((m) => !healthShown.contains(m)).forEach(_hideHealth);
    VitalReading? reading(Object? v) => v is List && v.length == 2 && v.every((x) => x is num)
        ? (at: DateTime.fromMillisecondsSinceEpoch((v[0] as num).toInt()), value: (v[1] as num).toDouble())
        : null;
    healthReadings.clear();
    ((j?['last'] as Map?) ?? const {}).forEach((k, v) {
      final m = byName[k];
      final r = reading(v);
      if (m != null && m.pointwise && r != null) healthReadings[m] = [r];
    });
    nightStages.clear();
    final line = j?['nightLine'];
    nightLine = line == 'none'
        ? null
        : kNightLines.firstWhere((m) => m.name == line, orElse: () => HealthMetric.heartRate);
    _dropPast();
    loadXiaomi((j?['xiaomi'] as Map?)?.cast<String, dynamic>());
    healthSyncedAt = null;
    _healthFullAt = null;
    _changeToken = null;
    _bandHurry = null;
  }

  Map<String, dynamic> healthJson() => {
        if (healthShown.isNotEmpty) 'on': [for (final m in _healthOn) m.name],
        if (healthShown.isNotEmpty) 'stress': true,
        if (healthByDay.isNotEmpty) 'days': {for (final e in healthByDay.entries) e.key.name: e.value},
        if (healthNights.isNotEmpty) 'nights': _nightsJson(healthNights),
        if (_daysAside.isNotEmpty || _nightsAside.isNotEmpty)
          'aside': {
            if (_daysAside.isNotEmpty) 'days': {for (final e in _daysAside.entries) e.key.name: e.value},
            if (_nightsAside.isNotEmpty) 'nights': _nightsJson(_nightsAside),
          },
        if (healthReadings.isNotEmpty)
          'last': {
            for (final e in healthReadings.entries)
              if (e.value.lastOrNull case final r?) e.key.name: [r.at.millisecondsSinceEpoch, r.value],
          },
        'xiaomi': ?xiaomiJson,
        if (nightLine != HealthMetric.heartRate) 'nightLine': nightLine?.name ?? 'none',
        if (sleepGoal != 8 * 60) 'sleepGoal': sleepGoal,
        if (hcWeights) 'w': true,
        if (hcWrite) 'wo': true,
        if (hcWorkouts) 'imp': true,
        if (_workoutsOff) 'impOff': true,
        'impFrom': ?_workoutsFrom?.millisecondsSinceEpoch,
        if (hcSeenWorkouts.isNotEmpty) 'seenWo': [...hcSeenWorkouts.toList()..sort()].reversed.take(400).toList(),
        if (hcSeenWeights.isNotEmpty) 'seen': [...hcSeenWeights.toList()..sort()].reversed.take(400).toList(),
      };

  Iterable<BodyMeasure> get _handPressure => measures.where((m) => m.key == 'bp' && m.low != null);

  List<double>? healthOnDay(HealthMetric m, DateTime day) {
    final key = HealthMetrics.dayKey(day);
    final synced = healthByDay[m]?[key];
    if (m != HealthMetric.bloodPressure) return synced;
    final readings = [
      for (final b in _handPressure)
        if (HealthMetrics.dayKey(b.date) == key) [b.value, b.low!],
      if (synced != null && synced.length > 1) synced,
    ];
    if (readings.isEmpty) return synced;
    return [
      for (var i = 0; i < 2; i++) readings.fold(0.0, (s, r) => s + r[i]) / readings.length,
    ];
  }

  ({DateTime day, List<double> values})? healthLatest(HealthMetric m) {
    final keys = {
      ...?healthByDay[m]?.keys,
      if (m == HealthMetric.bloodPressure)
        for (final b in _handPressure) HealthMetrics.dayKey(b.date),
    };
    if (keys.isEmpty) return null;
    final key = keys.reduce((a, b) => a.compareTo(b) >= 0 ? a : b);
    final day = DateTime.parse(key);
    return (day: day, values: healthOnDay(m, day)!);
  }

  SleepNight? nightOn(DateTime day) => healthNights[HealthMetrics.dayKey(day)];

  @override
  int? sleptOn(DateTime day) => nightOn(day)?.totalMinutes;

  @override
  int? sleptBefore(DateTime day, DateTime at) {
    final night = nightOn(day);
    return sleptOn(night != null && night.end.isAfter(at) ? shiftDays(day, -1) : day);
  }

  ({DateTime day, SleepNight night})? get lastNight {
    final latest = healthLatest(HealthMetric.sleep);
    final night = latest == null ? null : nightOn(latest.day);
    return night == null ? null : (day: latest!.day, night: night);
  }

  int sleepGoal = 8 * 60;

  void setSleepGoal(int minutes) {
    sleepGoal = minutes.clamp(5 * 60, 11 * 60);
    _persist();
    notifyListeners();
  }

  bool get bandDataStale {
    final today = todayDate();
    final newest = [
      for (final m in const [HealthMetric.heartRate, HealthMetric.restingHr, HealthMetric.sleep])
        if (healthShown.contains(m) && healthGranted.contains(m)) healthLatest(m)?.day,
    ];
    if (newest.isEmpty) return false;
    return newest.every((d) => d == null || daysBetween(d, today) > 1);
  }

  DateTime? get bandLastAt {
    DateTime? last;
    for (final s in bandSources.values) {
      final at = s.band ? s.at : null;
      if (at != null && (last == null || at.isAfter(last))) last = at;
    }
    return last;
  }

  bool get bandQuiet {
    final at = bandLastAt;
    return at == null ? bandDataStale : DateTime.now().difference(at).inHours >= 3;
  }

  void wakeBand({bool asked = false}) {
    if (!onAndroid || (!xiaomiOn && bandLastAt == null)) return;
    final now = DateTime.now(), last = bandLastAt, woken = _bandWoken;
    if (!asked && last != null && now.difference(last).inMinutes.abs() < 10) return;
    if (woken != null && now.difference(woken).inMinutes.abs() < (asked ? 1 : 5)) return;
    _bandWoken = now;
    unawaited(XiaomiAccount.wake());
  }

  bool get bandBehind {
    final at = bandLastAt;
    return at == null || DateTime.now().difference(at) > const Duration(minutes: 5);
  }

  static const _calm = Duration(seconds: 30);

  bool get onPhone => onMobile;

  Future<void> freshen({bool start = false, bool asked = false}) =>
      _freshening ??= _freshen(start, asked).whenComplete(() => _freshening = null);

  Future<void> _freshen(bool start, bool asked) async {
    final now = DateTime.now(), before = _freshAt;
    _freshAt = now;
    healthBusy = onPhone && (healthShown.isNotEmpty || stepsOn || xiaomiOn);
    if (healthBusy && !start) notifyListeners();
    wakeBand(asked: true);
    try {
      await Future.wait([
        refreshSteps(),
        refreshHealth().then((_) => wakeBand(asked: true)),
        start ? startXiaomi() : refreshXiaomi(force: asked || before == null || now.difference(before).abs() >= _calm),
      ]);
    } finally {
      if (healthBusy) {
        healthBusy = false;
        notifyListeners();
      }
    }
  }

  void freshenAgain() {
    if ((bandBehind || bandHurry) && !healthBusy) refreshXiaomiIfMoved();
  }

  Future<void> refreshBand() async {
    final found = await HealthMetrics.sources();
    final sharing = await HealthMetrics.sharing();
    final free = await XiaomiAccount.unrestricted();
    if (found == null && sharing == null && free == bandUnrestricted) return;
    bandUnrestricted = free;
    if (found != null) bandSources = withXiaomiSeen(found);
    if (sharing != null) {
      bandSharing = sharing.state;
      bandApp = sharing.app;
    }
    notifyListeners();
  }

  Map<String, BandSource> withXiaomiSeen(Map<String, BandSource> own) => {
        ...own,
        if (xiaomiHeld)
          for (final e in xiaomi.last.entries)
            if (own[e.key]?.at case final at when at == null || e.value.isAfter(at))
              e.key: (at: e.value, app: t.xiaomiAccount, band: true),
      };

  Map<String, List<double>> withXiaomi(HealthMetric m, Map<String, List<double>> own) {
    if (!xiaomiHeld) return own;
    if (m == HealthMetric.sleep) return {...own, ...sleepDays(healthNights)};
    final cloud = xiaomi.days[m] ?? const <String, List<double>>{};
    final today = todayDate(), now = HealthMetrics.dayKey(today);
    bool said(String day) => xiaomi.tells(m.name, day);
    return {
      ...own,
      for (final e in cloud.entries)
        e.key: switch (own[e.key]) {
          final mine? when m.summed && mine.first >= e.value.first && (e.key == now || !said(e.key)) => mine,
          _ => e.value,
        },
      if (XiaomiHealth.groupOf(m) != null)
        for (final d in [shiftDays(today, -1), today])
          if (HealthMetrics.dayKey(d) case final key when cloud.containsKey(key))
            if (XiaomiHealth.averages(readingsOn(m, d))[key] case final read?)
              key: said(key) ? XiaomiHealth.widened(cloud[key]!, read) : read,
    };
  }

  static SleepNight fullerNight(SleepNight own, SleepNight cloud) {
    if (own.staged != cloud.staged) return own.staged ? own : cloud;
    return own.end.isAfter(cloud.end) ? own : cloud;
  }

  Map<String, SleepNight> withXiaomiNights(Map<String, SleepNight> own) => SleepNight.withoutPieces({
        ...own,
        if (xiaomiHeld)
          for (final e in xiaomi.nights.entries)
            e.key: own[e.key] == null ? e.value : fullerNight(own[e.key]!, e.value),
      }, HealthMetrics.dayKey);

  void _keepNights(Map<String, SleepNight> nights) {
    healthByDay[HealthMetric.sleep]?.removeWhere((day, _) => healthNights.containsKey(day) && !nights.containsKey(day));
    healthNights
      ..clear()
      ..addAll(nights);
  }

  static List<VitalReading> bothReadings(List<VitalReading> own, List<VitalReading>? cloud) {
    if (cloud == null || cloud.isEmpty) return own;
    final byMinute = {for (final r in [...cloud, ...own]) r.at.millisecondsSinceEpoch ~/ 60000: r};
    return byMinute.values.toList()..sort((a, b) => a.at.compareTo(b.at));
  }

  @override
  Future<void> signOutXiaomi({bool clear = false}) {
    _dropPast();
    return super.signOutXiaomi(clear: clear);
  }

  @override
  void xiaomiJoined() {
    _dropPast();
    _showHealth(HealthMetric.listed);
    for (final s in sessions) {
      if (s.band == BandHeart.none && bandCounts(s)) s.band = BandHeart.waiting;
    }
    super.xiaomiJoined();
    wakeBand(asked: true);
  }

  @override
  void xiaomiLanded() {
    if (xiaomiOn && !hcWorkouts && !_workoutsOff) _takeWorkouts(true, from: todayDate());
    if (xiaomiHeld) {
      if (healthShown.contains(HealthMetric.sleep)) {
        _keepNights(withXiaomiNights(healthNights));
      }
      final from = shiftDays(todayDate(), -1);
      for (final m in _healthOn) {
        if (m.pointwise) keepReadings(m, healthReadings[m] ?? const [], from);
        final days = withXiaomi(m, healthByDay[m] ?? const {});
        if (days.isNotEmpty) healthByDay[m] = days;
      }
      bandSources = withXiaomiSeen(bandSources);
      healthSyncedAt = DateTime.now();
    }
    super.xiaomiLanded();
    syncTrainReminder();
  }

  Future<bool?> checkBand() async {
    final got = await HealthMetrics.changes(_changeToken);
    _changeToken = got?.token;
    return got?.changed;
  }

  void tickHealth() {
    if (bandSources.isNotEmpty || healthReadings.isNotEmpty) notifyListeners();
  }

  List<DateTime> healthLastDays(int n) {
    final now = DateTime.now();
    return [for (var i = n - 1; i >= 0; i--) DateTime(now.year, now.month, now.day - i)];
  }

  bool _within(DateTime? at, int minutes) {
    final now = DateTime.now();
    return at != null && dayOf(at) == dayOf(now) && now.difference(at).inMinutes.abs() < minutes;
  }

  Future<void> refreshHealth({bool quick = false}) => _healthRunning ??= () async {
        final light = quick && _within(_healthFullAt, 30);
        await _syncHealth(quick: light);
        unawaited(fileBand());
        if (healthShown.isNotEmpty) await refreshBand();
        if (light && _within(_extrasAt, 5)) return;
        _extrasAt = DateTime.now();
        await syncHealthExtras();
      }()
          .whenComplete(() => _healthRunning = null);

  Future<void> _syncHealth({bool quick = false}) async {
    if (healthShown.isEmpty) return;
    final granted = await HealthMetrics.granted();
    var dirty = !setEquals(granted, healthGranted);
    if (dirty) _changeToken = null;
    healthGranted = granted;
    final now = DateTime.now();
    final recent = DateTime(now.year, now.month, now.day - 1);
    final to = DateTime(now.year, now.month, now.day + 1);
    for (final m in _healthOn) {
      if (!granted.contains(m)) continue;
      final back = !quick ? healthDays - 1 : (m == HealthMetric.sleep ? 2 : 1);
      final from = DateTime(now.year, now.month, now.day - back);
      final read = await _readDays(m, from, to, quick: quick);
      if (!healthShown.contains(m)) continue;
      if (read == null) {
        dirty |= healthFailed.add(m);
        continue;
      }
      dirty |= await _readNow(m, recent, to);
      if (!healthShown.contains(m)) continue;
      final edge = HealthMetrics.dayKey(recent);
      final days = withXiaomi(
        m,
        quick
            ? {
                ...?healthByDay[m],
                for (final e in read.entries)
                  if (e.key.compareTo(edge) >= 0) e.key: e.value,
              }
            : {...keptDays(healthByDay[m], read.keys, now), ...read},
      );
      dirty |= healthFailed.remove(m);
      if (m == HealthMetric.sleep && _nightsMoved) {
        dirty = true;
        _nightsMoved = false;
      }
      if (_sameDays(healthByDay[m], days)) continue;
      healthByDay[m] = days;
      dirty = true;
    }
    if (!quick) _healthFullAt = now;
    healthSyncedAt = now;
    if (dirty) {
      _persist();
      syncTrainReminder();
    }
    notifyListeners();
  }

  Future<Map<String, List<double>>?> _readDays(HealthMetric m, DateTime from, DateTime to, {bool quick = false}) async {
    if (m == HealthMetric.sleep) {
      final found = await HealthMetrics.readNights(from, to);
      if (!healthShown.contains(m)) return null;
      if (found != null && found.isNotEmpty) {
        final nights = withXiaomiNights(mergeNights(healthNights, found, from, quick: quick));
        _nightsMoved = jsonEncode(_nightsJson(healthNights)) != jsonEncode(_nightsJson(nights));
        _keepNights(nights);
        return sleepDays(nights);
      }
    }
    final rows = await HealthMetrics.read(m, from, to);
    if (rows == null) return null;
    if (m.pointwise && !m.daily) _rows[m] = rows;
    return HealthMetrics.byDay(m, rows);
  }

  static Map<String, SleepNight> mergeNights(
      Map<String, SleepNight> old, Map<String, SleepNight> found, DateTime from, {bool quick = false}) {
    final second = shiftDays(dayOf(from), 1);
    final edge = HealthMetrics.dayKey(second);
    final whole = {for (final e in found.entries) if (e.key.compareTo(edge) >= 0) e.key: e.value};
    return quick ? {...old, ...whole} : {...found, ...keptDays(old, whole.keys, DateTime.now()), ...whole};
  }

  static Map<String, T> keptDays<T>(Map<String, T>? all, Iterable<String> read, DateTime now) {
    if (all == null || all.isEmpty) return {};
    final today = HealthMetrics.dayKey(now), edge = oldestKept(all.keys, now);
    final first = read.isEmpty ? null : read.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
    bool gone(String day) => first != null && day.compareTo(first) >= 0 && day.compareTo(today) <= 0;
    return {
      for (final e in all.entries)
        if (e.key.compareTo(edge) >= 0 && !gone(e.key)) e.key: e.value,
    };
  }

  static String oldestKept(Iterable<String> days, DateTime now) {
    final last = days.fold('', (a, b) => a.compareTo(b) >= 0 ? a : b);
    final newest = last.compareTo(HealthMetrics.dayKey(now)) < 0 ? DateTime.tryParse(last) : null;
    return HealthMetrics.dayKey(shiftDays(newest ?? now, -healthKept));
  }

  final Map<HealthMetric, List<List<double>>> _rows = {};

  Future<bool> _readNow(HealthMetric m, DateTime from, DateTime to) async {
    if (!m.pointwise) return false;
    final rows = switch (m) {
      HealthMetric.heartRate => await HealthMetrics.readKey('workoutHr', from, to),
      HealthMetric.restingHr => await HealthMetrics.readKey('restingNow', from, to),
      _ => _rows.remove(m),
    };
    return rows != null && healthShown.contains(m) && keepReadings(m, HealthMetrics.readingsOf(rows), from);
  }

  bool keepReadings(HealthMetric m, List<VitalReading> own, DateTime from) {
    final all = bothReadings(own, xiaomiHeld ? xiaomi.readings[m] : null);
    final recent = [for (final r in all) if (!r.at.isBefore(from)) r];
    final next = recent.isNotEmpty ? recent : [if (all.isNotEmpty) all.last];
    final old = healthReadings[m];
    if (next.isEmpty) return false;
    final same = old != null && old.length == next.length && old.first == next.first && old.last == next.last;
    healthReadings[m] = next;
    return !same;
  }

  bool _nightsMoved = false;

  static Map<String, dynamic> _nightsJson(Map<String, SleepNight> nights) =>
      {for (final k in nights.keys.toList()..sort()) k: nights[k]!.toJson()};

  static Map<String, List<double>> sleepDays(Map<String, SleepNight> nights) =>
      {for (final e in nights.entries) if (e.value.totalMinutes > 0) e.key: [e.value.totalMinutes.toDouble()]};

  static bool _sameDays(Map<String, List<double>>? a, Map<String, List<double>> b) {
    if (a == null || a.length != b.length) return false;
    for (final e in b.entries) {
      final o = a[e.key];
      if (o == null || !listEquals(o, e.value)) return false;
    }
    return true;
  }

  Future<bool> setHealthMetric(HealthMetric m, bool on) async {
    if (on && !xiaomiOn && m != HealthMetric.stress && !healthGranted.contains(m)) {
      final ok = await HealthMetrics.request([m]);
      healthGranted = await HealthMetrics.granted();
      if (!ok && !healthGranted.contains(m)) {
        notifyListeners();
        return false;
      }
    }
    if (on) {
      _showHealth([m]);
    } else {
      _hideHealth(m);
      healthReadings.remove(m);
      _past.removeWhere((k, _) => k.$1 == m);
    }
    _persist();
    notifyListeners();
    if (on) {
      if (xiaomiOn) xiaomiLanded();
      await _healthRunning;
      await refreshHealth();
    }
    return true;
  }
}
