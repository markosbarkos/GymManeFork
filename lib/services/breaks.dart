import 'dart:math' as math;

import '../catalog/guide_moves.dart';
import '../catalog/hardness.dart';
import '../models/exercise.dart';
import '../models/live_session.dart';

const kBreakLeast = 10;
const kBreakEasy = 20;
const kBreakHard = 75;
const kBreakSmallLift = 45;
const kBreakLift = 60;
const kBreakHeavy = 90;
const kBreakChange = 30;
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

BreakKind breakKind({required double own, required bool lifts}) =>
    lifts ? BreakKind.lift : (own <= kEasyOwn ? BreakKind.easy : BreakKind.hard);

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
