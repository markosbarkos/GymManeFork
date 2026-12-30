import 'dart:math' as math;

const kRestBase = 48;
const kRestCardio = 24;
const kRestStep = 12;
const kRestMost = 96;
const kRestSets = 8;
const kRestMinutes = 60;
const kProteinPerKg = 1.2;
const kBrokenNight = 41;
const kLowOxygen = 95.0;
const kHighStress = 50.0;
const kHighBmi = 25.0;
const kLegMuscles = {'quads', 'hamstrings', 'glutes', 'calves'};

int moderateHeart(int age) => ((220 - age) * 0.64).ceil();

int vigorousHeart(int age) => ((220 - age) * 0.77).ceil();

enum RestWhy { base, work, long, legs, heart, age, bmi, sleep, oxygen, food, stress }

typedef RestNight = ({DateTime woke, int minutes, int awake, double? oxygen});

typedef RestDay = ({DateTime over, double? protein, double? stress});

class MuscleRest {
  const MuscleRest._(
    this.start,
    this.parts,
    this.hours, {
    required this.effort,
    required this.helped,
    required this.cardio,
    required this.sets,
    required this.minutes,
    required this.heart,
    required this.night,
    required this.awake,
    required this.oxygen,
    required this.protein,
    required this.stress,
  });

  factory MuscleRest({
    required DateTime start,
    int? effort,
    String? helped,
    bool legs = false,
    bool cardio = false,
    int sets = 0,
    int minutes = 0,
    int? heart,
    int age = 0,
    double bmi = 0,
    int sleepNeed = 420,
    double proteinNeed = 0,
    List<RestNight> nights = const [],
    List<RestDay> days = const [],
  }) {
    final hard = effort ?? 0;
    final fast = effort != null && heart != null && heart >= vigorousHeart(age);
    final parts = {
      RestWhy.base: cardio ? kRestCardio : kRestBase,
      if (cardio ? hard == 2 && !fast : hard > 0) RestWhy.work: (cardio ? 2 : hard) * kRestStep,
      if (effort != null && (cardio ? minutes >= kRestMinutes : sets >= kRestSets)) RestWhy.long: kRestStep,
      if (effort != null && legs && !cardio) RestWhy.legs: kRestStep,
      if (fast) RestWhy.heart: (cardio ? 2 : 1) * kRestStep,
      if (age >= 40) RestWhy.age: (age >= 65 ? 2 : 1) * kRestStep,
      if (bmi >= kHighBmi) RestWhy.bmi: kRestStep,
    };
    var hours = math.min(kRestMost, parts.values.reduce((a, b) => a + b));
    int? night, awake;
    double? oxygen, protein, stress;
    final events = <({DateTime at, RestNight? night, RestDay? day})>[
      for (final n in nights) (at: n.woke, night: n, day: null),
      for (final d in days) (at: d.over, night: null, day: d),
    ]..sort((a, b) => a.at.compareTo(b.at));
    for (final e in events) {
      if (!e.at.isAfter(start) || !e.at.isBefore(start.add(Duration(hours: hours)))) continue;
      final why = <RestWhy>[];
      if (e.night case final n?) {
        night = math.min(night ?? n.minutes, n.minutes);
        awake = math.max(awake ?? 0, n.awake);
        if (n.minutes < sleepNeed || age < 65 && n.awake >= kBrokenNight) why.add(RestWhy.sleep);
        if (n.oxygen case final o?) {
          oxygen = math.min(oxygen ?? o, o);
          if (o < kLowOxygen) why.add(RestWhy.oxygen);
        }
      }
      if (e.day case final d?) {
        if (d.protein case final p? when proteinNeed > 0) {
          protein = math.min(protein ?? p, p);
          if (p < proteinNeed) why.add(RestWhy.food);
        }
        if (d.stress case final v?) {
          stress = math.max(stress ?? 0, v);
          if (v > kHighStress) why.add(RestWhy.stress);
        }
      }
      for (final w in why) {
        parts[w] = (parts[w] ?? 0) + kRestStep;
        hours = math.min(kRestMost, hours + kRestStep);
      }
    }
    return MuscleRest._(
      start,
      parts,
      hours,
      effort: effort,
      helped: helped,
      cardio: cardio,
      sets: sets,
      minutes: minutes,
      heart: effort == null ? null : heart,
      night: night,
      awake: awake,
      oxygen: oxygen,
      protein: protein,
      stress: stress,
    );
  }

  final DateTime start;
  final Map<RestWhy, int> parts;
  final int hours;
  final int? effort;
  final String? helped;
  final bool cardio;
  final int sets;
  final int minutes;
  final int? heart;
  final int? night;
  final int? awake;
  final double? oxygen;
  final double? protein;
  final double? stress;

  DateTime get ready => start.add(Duration(hours: hours));

  bool isReady(DateTime now) => !now.isBefore(ready);

  double done(DateTime now) => (now.difference(start).inSeconds / (hours * 3600)).clamp(0.0, 1.0);

  String get sameAs => [start, hours, effort, cardio, for (final e in parts.entries) '${e.key.index}:${e.value}'].join(' ');
}
