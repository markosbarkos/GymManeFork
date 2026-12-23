import 'dart:math' as math;

const kRestBase = 48;
const kRestStep = 12;
const kRestMost = 96;
const kProteinPerKg = 1.2;
const kLegMuscles = {'quads', 'hamstrings', 'glutes', 'calves'};

enum RestWhy { base, work, legs, sleep, food }

typedef RestNight = ({DateTime woke, int minutes});

typedef RestDay = ({DateTime over, double protein});

class MuscleRest {
  const MuscleRest._(this.start, this.parts, this.hours, this.effort, this.helped, this.night, this.protein);

  factory MuscleRest({
    required DateTime start,
    int? effort,
    String? helped,
    bool legs = false,
    int sleepNeed = 420,
    double proteinNeed = 0,
    List<RestNight> nights = const [],
    List<RestDay> days = const [],
  }) {
    final parts = {
      RestWhy.base: kRestBase,
      if ((effort ?? 0) > 0) RestWhy.work: effort! * kRestStep,
      if (effort != null && legs) RestWhy.legs: kRestStep,
    };
    var hours = math.min(kRestMost, parts.values.reduce((a, b) => a + b));
    int? night;
    double? protein;
    final events = [
      for (final n in nights) (at: n.woke, night: n.minutes, protein: null),
      for (final d in days) (at: d.over, night: null, protein: d.protein),
    ]..sort((a, b) => a.at.compareTo(b.at));
    for (final e in events) {
      if (!e.at.isAfter(start) || !e.at.isBefore(start.add(Duration(hours: hours)))) continue;
      final slept = e.night, ate = e.protein;
      RestWhy? why;
      if (slept != null) {
        night = night == null ? slept : math.min(night, slept);
        if (slept < sleepNeed) why = RestWhy.sleep;
      } else if (ate != null && proteinNeed > 0) {
        protein = protein == null ? ate : math.min(protein, ate);
        if (ate < proteinNeed) why = RestWhy.food;
      }
      if (why == null) continue;
      parts[why] = (parts[why] ?? 0) + kRestStep;
      hours = math.min(kRestMost, hours + kRestStep);
    }
    return MuscleRest._(start, parts, hours, effort, helped, night, protein);
  }

  final DateTime start;
  final Map<RestWhy, int> parts;
  final int hours;
  final int? effort;
  final String? helped;
  final int? night;
  final double? protein;

  DateTime get ready => start.add(Duration(hours: hours));

  bool isReady(DateTime now) => !now.isBefore(ready);

  double done(DateTime now) => (now.difference(start).inSeconds / (hours * 3600)).clamp(0.0, 1.0);

  int hoursLeft(DateTime now) => isReady(now) ? 0 : (ready.difference(now).inSeconds / 3600).ceil();
}
