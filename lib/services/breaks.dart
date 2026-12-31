import 'dart:math' as math;

import '../catalog/guide_moves.dart';
import '../catalog/hardness.dart';
import '../models/exercise.dart';
import '../models/live_session.dart';

const kBreakLeast = 10;
const kBreakStretch = 10;
const kBreakWarm = 20;
const kBreakWarmLast = 30;
const kBreakEasy = 20;
const kBreakHard = 75;
const kBreakSmallLift = 45;
const kBreakLift = 60;
const kBreakHeavy = 90;
const kHeavyTimes = 3.0;
const kLightTimes = 1.5;
const kHeavyReps = 6;
const kBreakChange = 30;
const kShortShare = 0.7;
const _liftCut = 45;
const _heavyTimes = 2;
const _shortMore = 15;
const kEasyOwn = 4.0;
const _easiest = 3;
const _perHardness = 9;
const _perTimes = 15;
const _usualSet = 30;
const _changeShare = 2 / 3;
const _oldEasy = 10;
const _oldMore = 15;
const _bigFamilies = {
  'press', 'leg press', 'row', 'squat', 'deadlift', 'hinge', 'bridge', 'lunge', 'pull-up', 'push-up', 'dip', 'swing',
};

int inFives(num seconds) => (seconds / 5).round() * 5;

final Map<String, String> _familyOf = {};

bool isBigLift(Exercise e) {
  final family = _familyOf[e.name] ??= moveFamily(e.name);
  if (family == 'row' && e.primary == 'shoulders') return false;
  return _bigFamilies.contains(family) || family.isEmpty && e.secondary.length > 1;
}

int ownLiftBreak(Exercise e, {required double times, required int reps}) {
  if (!isBigLift(e) || times < kLightTimes) return kBreakSmallLift;
  return times >= kHeavyTimes && reps <= kHeavyReps ? kBreakHeavy : kBreakLift;
}

BreakKind breakKind(Exercise e, double? own) {
  if (own == null) return isBigLift(e) ? BreakKind.bigLift : BreakKind.lift;
  return own <= kEasyOwn ? BreakKind.easy : BreakKind.hard;
}

int breakLeast(BreakKind kind, {required double times, required bool cut}) {
  if (kind != BreakKind.bigLift) return kBreakLeast;
  return cut && times < _heavyTimes ? _liftCut : kBreakLift;
}

int breakWhenShort(BreakKind kind, int rest) {
  final least = switch (kind) {
    BreakKind.easy => 45,
    BreakKind.hard || BreakKind.lift => 60,
    BreakKind.bigLift => 75,
  };
  return math.max(rest, math.max(least, math.min(kBreakHeavy, rest + _shortMore)));
}

double bodyBreak(double own, num seconds) =>
    (kBreakEasy + (own - _easiest) * _perHardness + ((seconds - _usualSet) / 2).clamp(-5, 10))
        .clamp(kBreakEasy, kBreakHard)
        .toDouble();

double liftBreak(Exercise e, {double times = 1}) => isBigLift(e)
    ? (kBreakLift + (times - 1) * _perTimes).clamp(kBreakLift, kBreakHeavy).toDouble()
    : kBreakSmallLift.toDouble();

int breakForOld(double usual) => usual < kBreakChange ? _oldEasy : _oldMore;

bool worksSame(Exercise a, Exercise b) =>
    (muscleShares(b)[a.primary] ?? 0) >= kSome || (muscleShares(a)[b.primary] ?? 0) >= kSome;

int changeBreak(int rest, Exercise from, Exercise to, {required bool lifts, required bool old}) {
  if (worksSame(from, to)) return rest;
  final big = lifts && isBigLift(from);
  final most = big ? kBreakLift : kBreakChange + (old ? _oldMore : 0);
  final least = math.min(rest, big ? kBreakSmallLift : kBreakLeast);
  return inFives(rest * _changeShare).clamp(least, math.max(least, most));
}
