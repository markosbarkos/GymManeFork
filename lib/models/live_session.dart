import 'guide.dart';
import 'workout.dart';

class SessionSet {
  SessionSet(this.reps, this.weight, this.done,
      {this.kind = SetKind.normal, this.rpe, this.sec, this.km, this.rest, this.note = '', this.repsR, this.goal});
  int reps;
  int? repsR;
  String? goal;
  String note;
  int? rest;
  double weight;
  bool done;
  bool half = false;
  bool passed = false;
  int? work;
  int? aim;
  int? full;
  SetSpan? span;
  SetKind kind;
  double? rpe;
  int? sec;
  double? km;

  bool get counts => kind != SetKind.warmup;

  bool get open => !done && !passed;

  int get weakReps {
    final right = repsR;
    return right == null || right > reps ? reps : right;
  }

  LoggedSet get logged => LoggedSet(weakReps, weight,
      kind: kind,
      rpe: rpe,
      sec: sec,
      km: km,
      note: note.trim(),
      left: repsR == null ? null : reps,
      right: repsR,
      work: work,
      span: span);

  SessionSet copy({bool done = false}) =>
      SessionSet(reps, weight, done, kind: kind, rpe: rpe, sec: sec, km: km, repsR: repsR, goal: goal)
        ..work = work
        ..aim = aim
        ..full = full;

  Map<String, dynamic> toJson() => {
        'r': reps,
        if (repsR != null) 'rr': repsR,
        if (goal != null) 'g': goal,
        'w': weight,
        'd': done,
        if (half && !done) 'h': true,
        if (passed) 'p': true,
        if (work != null) 'wk': work,
        if (aim != null) 'am': aim,
        if (full != null) 'fu': full,
        if (span case final s?) 'at': spanJson(s),
        if (kind != SetKind.normal) 'k': kind.index,
        if (rpe != null) 'e': rpe,
        if (sec != null) 't': sec,
        if (km != null) 'km': km,
        if (rest != null) 'rs': rest,
        if (note.isNotEmpty) 'n': note,
      };
  factory SessionSet.fromJson(Map<String, dynamic> j) => SessionSet(
        (j['r'] as num).toInt(),
        (j['w'] as num).toDouble(),
        j['d'] as bool? ?? false,
        kind: setKindFrom(j['k']),
        rpe: (j['e'] as num?)?.toDouble(),
        sec: (j['t'] as num?)?.toInt(),
        km: (j['km'] as num?)?.toDouble(),
        rest: (j['rs'] as num?)?.toInt().clamp(0, 3600),
        note: j['n'] as String? ?? '',
        repsR: (j['rr'] as num?)?.toInt(),
        goal: j['g'] as String?,
      )
        ..half = j['h'] as bool? ?? false
        ..passed = j['p'] as bool? ?? false
        ..work = (j['wk'] as num?)?.toInt()
        ..aim = (j['am'] as num?)?.toInt()
        ..full = (j['fu'] as num?)?.toInt()
        ..span = spanFrom(j['at']);
}

class SessionExercise {
  SessionExercise(this.id, this.name, this.primary, this.sets,
      {this.linkedNext = false, this.jumpNext = false, this.swappedFrom, this.slot});
  final String id;
  final String name;
  final String primary;
  final List<SessionSet> sets;
  bool linkedNext;
  bool jumpNext;
  final String? swappedFrom;
  String? slot;

  String get routineSlot => slot ?? swappedFrom ?? id;

  bool get hasUndone => sets.any((s) => !s.done);

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': name,
        'p': primary,
        's': sets.map((s) => s.toJson()).toList(),
        if (linkedNext) 'l': true,
        if (jumpNext) 'j': true,
        if (swappedFrom != null) 'sw': swappedFrom,
        if (slot != null) 'sl': slot,
      };
  factory SessionExercise.fromJson(Map<String, dynamic> j) => SessionExercise(
        j['id'] as String,
        j['n'] as String,
        j['p'] as String,
        (j['s'] as List).map((e) => SessionSet.fromJson((e as Map).cast<String, dynamic>())).toList(),
        linkedNext: j['l'] as bool? ?? false,
        jumpNext: j['j'] as bool? ?? false,
        swappedFrom: j['sw'] as String?,
        slot: j['sl'] as String?,
      );
}

enum EndWhy { hard, time, sick, just }

enum BreakKind { easy, hard, lift, bigLift }

class CourseRun {
  CourseRun(this.step, this.sets, this.day, {Map<String, String>? bases, Map<String, double>? kg})
      : bases = {...?bases},
        kg = {...?kg};

  final int step;
  final int sets;
  final DateTime day;
  final Map<String, String> bases;
  final Map<String, double> kg;
  final Map<String, int> tough = {};
  final Map<BreakKind, (int, int)> breaks = {};
  final Set<BreakKind> longer = {};
  bool eased = false;

  Map<String, dynamic> toJson() => {
        's': step,
        'n': sets,
        'd': day.toIso8601String(),
        'b': bases,
        if (kg.isNotEmpty) 'kg': kg,
        if (tough.isNotEmpty) 't': tough,
        if (breaks.isNotEmpty)
          'bk': {for (final MapEntry(key: kind, value: (rests, cuts)) in breaks.entries) kind.name: [rests, cuts]},
        if (longer.isNotEmpty) 'bl': [for (final kind in longer) kind.name],
        if (eased) 'e': true,
      };

  static CourseRun? fromJson(Object? raw) {
    if (raw is! Map || raw['s'] is! num) return null;
    final day = DateTime.tryParse('${raw['d']}');
    if (day == null) return null;
    int n(String k) => raw[k] is num ? (raw[k] as num).toInt() : 0;
    final bases = raw['b'], kg = raw['kg'], tough = raw['t'], breaks = raw['bk'], longer = raw['bl'];
    return CourseRun(n('s'), n('n'), day, bases: {
      if (bases is Map)
        for (final e in bases.entries)
          if (e.key is String && e.value is String) e.key as String: e.value as String,
    }, kg: {
      if (kg is Map)
        for (final MapEntry(:key, :value) in kg.entries)
          if (key is String && value is num && value.isFinite) key: value.toDouble(),
    })
      ..eased = raw['e'] == true
      ..breaks.addAll({
        if (breaks is Map)
          for (final kind in BreakKind.values)
            if (breaks[kind.name] case [final num rests, final num cuts]) kind: (rests.toInt(), cuts.toInt()),
      })
      ..longer.addAll([
        if (longer is List)
          for (final kind in BreakKind.values)
            if (longer.contains(kind.name)) kind,
      ])
      ..tough.addAll({
        if (tough is Map)
          for (final e in tough.entries)
            if (e.key is String && e.value is num) e.key as String: (e.value as num).toInt(),
      });
  }
}

class WorkoutSession {
  WorkoutSession();

  List<SessionExercise> exercises = [];
  int currentIndex = 0;
  bool complete = false;
  bool manual = false;
  bool deload = false;
  bool lightened = false;
  int? level;
  String? routineId;
  String? name;
  DateTime? loggedAt;
  DateTime? restEndsAt;
  int? restFrozen;
  bool restSwitch = false;
  int? summaryVolume;
  int? summarySets;
  int? summaryDuration;
  DateTime? lastDoneAt;
  int? lastDoneElapsed;
  GuideClock? guide;
  List<SetSpot> trail = [];
  EndWhy? ended;
  CourseRun? course;
  LoggedSession? reopened;
  bool fromHistory = false;

  bool get lone => exercises.length == 1 && routineId == null && !manual && course == null;

  ({int n, int of, bool warm}) get place {
    bool works(SessionExercise e) => e.sets.any((st) => st.counts);
    final at = currentIndex.clamp(0, exercises.isEmpty ? 0 : exercises.length - 1), mixed = exercises.any(works);
    final warm = mixed && !works(exercises[at]);
    bool same(SessionExercise e) => !mixed || works(e) != warm;
    return (n: exercises.take(at + 1).where(same).length, of: exercises.where(same).length, warm: warm);
  }

  int? get restRemaining {
    final frozen = restFrozen;
    if (frozen != null) return frozen;
    final end = restEndsAt;
    if (end == null) return null;
    final left = end.difference(DateTime.now()).inMilliseconds;
    return left <= 0 ? null : (left / 1000).ceil();
  }

  void clearRest() {
    restEndsAt = null;
    restFrozen = null;
    restSwitch = false;
  }

  Map<String, dynamic> toJson() => {
        'ex': exercises.map((e) => e.toJson()).toList(),
        'i': currentIndex,
        'c': complete,
        if (manual) 'm': true,
        if (deload) 'dl': true,
        if (lightened) 'lt': true,
        if (level != null) 'lv': level,
        if (routineId != null) 'r': routineId,
        if (name != null) 'n': name,
        'at': loggedAt?.toIso8601String(),
        if (restEndsAt != null) 're': restEndsAt!.toIso8601String(),
        if (restFrozen != null) 'rf': restFrozen,
        if (restSwitch && restEndsAt != null) 'rsw': true,
        'sv': summaryVolume,
        'ss': summarySets,
        'sd': summaryDuration,
        if (lastDoneAt != null) 'ld': lastDoneAt!.toIso8601String(),
        if (lastDoneElapsed != null) 'le': lastDoneElapsed,
        if (guide != null) 'gd': guide!.toJson(),
        if (trail.isNotEmpty) 'tr': [for (final t in trail) [t.ex, t.set]],
        if (ended case final why?) 'why': why.index,
        if (course case final run?) 'cr': run.toJson(),
        if (reopened case final was?) 'ro': was.toJson(),
        if (fromHistory) 'fh': true,
      };

  factory WorkoutSession.fromJson(Map<String, dynamic> j) => WorkoutSession()
    ..exercises =
        (j['ex'] as List).map((e) => SessionExercise.fromJson((e as Map).cast<String, dynamic>())).toList()
    ..currentIndex = (j['i'] as num?)?.toInt() ?? 0
    ..complete = j['c'] as bool? ?? false
    ..manual = j['m'] as bool? ?? false
    ..deload = j['dl'] as bool? ?? false
    ..lightened = j['lt'] as bool? ?? false
    ..level = (j['lv'] as num?)?.toInt().clamp(0, 2)
    ..routineId = j['r'] as String?
    ..name = j['n'] as String?
    ..loggedAt = DateTime.tryParse((j['at'] as String?) ?? '')
    ..restEndsAt = DateTime.tryParse((j['re'] as String?) ?? '')
    ..restFrozen = (j['rf'] as num?)?.toInt()
    ..restSwitch = j['rsw'] as bool? ?? false
    ..summaryVolume = (j['sv'] as num?)?.toInt()
    ..summarySets = (j['ss'] as num?)?.toInt()
    ..summaryDuration = (j['sd'] as num?)?.toInt()
    ..lastDoneAt = DateTime.tryParse((j['ld'] as String?) ?? '')
    ..lastDoneElapsed = (j['le'] as num?)?.toInt()
    ..guide = GuideClock.fromJson(j['gd'])
    ..ended = j['why'] is num ? EndWhy.values.elementAtOrNull((j['why'] as num).toInt()) : null
    ..course = CourseRun.fromJson(j['cr'])
    ..reopened = j['ro'] is Map ? LoggedSession.fromJson((j['ro'] as Map).cast<String, dynamic>()) : null
    ..fromHistory = j['fh'] == true
    ..trail = [
      for (final t in j['tr'] is List ? j['tr'] as List : const [])
        if (t is List && t.length == 2 && t[0] is num && t[1] is num) (ex: (t[0] as num).toInt(), set: (t[1] as num).toInt()),
    ];
}
