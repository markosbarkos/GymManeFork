import 'dart:math' as math;

import 'live_session.dart';

enum Phase { ready, work, turn, rest, learn, again }

enum MoveKind { reps, hold, move, cardio }

const int kReadySeconds = 5;
const int kLearnSeconds = 20;
const int kAgainSeconds = 10;
const int kLeadMs = 3000;
const int kMediumLevel = 1;

DateTime Function() guideNow = DateTime.now;

int levelSets(MoveKind kind, int level) => kind == MoveKind.cardio ? 1 : 2 + level;

int levelSeconds(MoveKind kind, String difficulty, int level) {
  final hard = switch (difficulty) { 'Beginner' => 0, 'Advanced' => 2, _ => 1 };
  return switch (kind) {
    MoveKind.reps => const [[30, 40, 50], [25, 35, 45], [15, 20, 30]][hard][level],
    MoveKind.hold => const [[20, 30, 45], [15, 20, 30], [5, 10, 15]][hard][level],
    MoveKind.move => const [30, 40, 60][level],
    MoveKind.cardio => const [600, 1200, 1800][level],
  };
}

class GuideClock {
  GuideClock(this.phase, this.seconds, {this.set = 0, this.side = 0, this.own = -1, this.reps, int? left})
      : _left = left ?? seconds * 1000;

  final Phase phase;
  final int set;
  final int side;
  final int own;
  final int? reps;
  int seconds;
  int _left;
  DateTime? _endsAt;

  DateTime? get endsAt => _endsAt;

  bool get running => _endsAt != null;

  bool get counted => reps != null;

  int get rawLeftMs => _endsAt?.difference(guideNow()).inMilliseconds ?? _left;

  int get leftMs => math.max(0, rawLeftMs);

  int get left => (leftMs / 1000).ceil();

  int get goneMs => math.max(0, seconds * 1000 - (counted ? rawLeftMs : leftMs));

  void start() {
    _left = rawLeftMs;
    _endsAt = guideNow().add(Duration(milliseconds: _left));
  }

  void stop() {
    _left = rawLeftMs;
    _endsAt = null;
  }

  void lead() {
    final was = running;
    _left = kLeadMs;
    _endsAt = null;
    if (was) start();
  }

  void again(int seconds) {
    _left = seconds * 1000;
    _endsAt = null;
    start();
  }

  void stretch(int by) {
    final was = running;
    stop();
    seconds += by;
    _left += by * 1000;
    if (was) start();
  }

  Map<String, dynamic> toJson() => {
        'p': phase.index,
        's': seconds,
        'l': rawLeftMs,
        if (set > 0) 'j': set,
        if (side > 0) 'd': side,
        if (own >= 0) 'o': own,
        if (counted) 'r': reps,
      };

  static GuideClock? fromJson(Object? raw) {
    if (raw is! Map) return null;
    int? n(String k) => (raw[k] as num?)?.toInt();
    final phase = n('p'), seconds = n('s');
    if (phase == null || seconds == null || phase < 0 || phase >= Phase.values.length || seconds <= 0) return null;
    return GuideClock(Phase.values[phase], seconds,
        set: math.max(0, n('j') ?? 0),
        side: math.max(0, n('d') ?? 0),
        own: n('o') ?? -1,
        reps: n('r'),
        left: math.min(n('l') ?? seconds * 1000, seconds * 1000));
  }
}

List<int> chainIn(List<SessionExercise> exs, int at) {
  if (at < 0 || at >= exs.length) return const [];
  var start = at;
  while (start > 0 && exs[start - 1].linkedNext) {
    start--;
  }
  final chain = <int>[start];
  var i = start;
  while (i < exs.length - 1 && exs[i].linkedNext) {
    chain.add(++i);
  }
  return chain;
}

typedef SetSpot = ({int ex, int set});

typedef OpenSet = bool Function(int ex, int set);

SetSpot? _openIn(List<SessionExercise> exs, int i, OpenSet open) {
  for (var j = 0; j < exs[i].sets.length; j++) {
    if (open(i, j)) return (ex: i, set: j);
  }
  return null;
}

SetSpot? firstSpot(List<SessionExercise> exs, int from, OpenSet open) {
  for (var k = 0; k < exs.length; k++) {
    final at = _openIn(exs, (from + k) % exs.length, open);
    if (at != null) return at;
  }
  return null;
}

SetSpot? nextSpot(List<SessionExercise> exs, int from, OpenSet open) {
  final chain = chainIn(exs, from);
  if (chain.length > 1) {
    for (final i in [...chain.where((i) => i > from), ...chain.where((i) => i <= from)]) {
      final at = _openIn(exs, i, open);
      if (at != null) return at;
    }
  }
  return firstSpot(exs, from, open);
}
