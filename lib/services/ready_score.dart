import 'dart:math' as math;

enum ReadyCall { hard, easy, rest }

enum ReadyPart { sleep, hrv, resting, stress, muscles }

enum ReadyNote { sleptWell, sleptShort, hrvUp, hrvNormal, hrvLow, restingDown, restingNormal, restingUp, calm, tense, tired }

typedef ReadyNeed = ({int low, int mid});

typedef ReadyToday = ({int? sleep, double? hrv, double? resting, double? stress, ReadyScore? score, int base, int week});

class ReadyRange {
  const ReadyRange._(this.mean, this.swc);

  static const baseDays = 60;
  static const weekDays = 7;
  static const minBase = 14;
  static const minWeek = 3;

  final double mean;
  final double swc;

  static ReadyRange? from(List<double> base) {
    if (base.length < minBase) return null;
    final mean = base.reduce((a, b) => a + b) / base.length;
    final spread = base.fold(0.0, (s, v) => s + (v - mean) * (v - mean));
    final sd = math.sqrt(spread / (base.length - 1));
    return sd > 0 ? ReadyRange._(mean, sd / 2) : null;
  }

  double? shift(List<double> week) =>
      week.length < minWeek ? null : (week.reduce((a, b) => a + b) / week.length - mean) / swc;
}

class ReadyScore {
  const ReadyScore._(this.score, this.call, this.notes, this.mixed, this.parts);

  final int score;
  final ReadyCall call;
  final List<ReadyNote> notes;
  final bool mixed;
  final Map<ReadyPart, double> parts;

  static const good = 67;
  static const fair = 34;

  static ReadyNeed need(int age) => switch (age) {
        < 14 => (low: 540, mid: 600),
        < 18 => (low: 480, mid: 540),
        < 65 => (low: 420, mid: 480),
        _ => (low: 420, mid: 450),
      };

  static double sleepPart(int minutes, ReadyNeed need) {
    final low = need.low;
    if (minutes >= low) return 80 + 20 * math.min(1.0, (minutes - low) / (need.mid - low));
    if (minutes >= low - 120) return 34 + 32 * (minutes - (low - 120)) / 120;
    return 33 * math.max(0, minutes - (low - 240)) / 120;
  }

  static double steadyPart(double shift) {
    if (shift >= -1) return 80 + 20 * math.min(1.0, (shift + 1) / 2);
    if (shift >= -2) return 34 + 32 * (shift + 2);
    return 33 * math.max(0.0, (shift + 4) / 2);
  }

  static double stressPart(double level) {
    if (level <= 50) return 100 - 33 * math.max(0.0, level) / 50;
    if (level <= 80) return 66 - 32 * (level - 50) / 30;
    return 33 * (100 - math.min(100.0, level)) / 20;
  }

  static ReadyToday? today({
    required int age,
    required int? Function(int day) sleep,
    required double? Function(int day) hrv,
    required double? Function(int day) resting,
    double? stress,
    int? muscles,
  }) {
    List<double> days(double? Function(int day) of, int from, int to, {bool log = false}) => [
          for (var i = from; i <= to; i++)
            if (of(i) case final v? when v > 0) log ? math.log(v) : v,
        ];
    const week = 1 - ReadyRange.weekDays;
    final hrvWeek = days(hrv, week, 0, log: true);
    final restWeek = days(resting, week, 0);
    final slept = days((i) => sleep(i)?.toDouble(), week, 0);
    if (hrvWeek.isEmpty && restWeek.isEmpty && slept.isEmpty) return null;
    final hrvBase = days(hrv, -ReadyRange.baseDays, -1, log: true);
    final restBase = days(resting, -ReadyRange.baseDays, -1);
    final night = sleep(0);
    final last = night == null || night <= 0 ? null : night;
    double? real(double? v) => v == null || v <= 0 ? null : v;
    return (
      sleep: last,
      hrv: real(hrv(0)),
      resting: real(resting(0)) ?? real(resting(-1)),
      stress: real(stress),
      score: of(
        age: age,
        sleep: last,
        hrv: ReadyRange.from(hrvBase)?.shift(hrvWeek),
        resting: ReadyRange.from(restBase)?.shift(restWeek),
        stress: real(stress),
        muscles: muscles,
      ),
      base: math.max(hrvBase.length, restBase.length),
      week: math.max(hrvWeek.length, restWeek.length),
    );
  }

  static ReadyCall callOf(int score) => score >= good
      ? ReadyCall.hard
      : score >= fair
          ? ReadyCall.easy
          : ReadyCall.rest;

  static ReadyScore? of({required int age, int? sleep, double? hrv, double? resting, double? stress, int? muscles}) {
    if (sleep == null || sleep <= 0 || (hrv == null && resting == null)) return null;
    final parts = <ReadyPart, double>{
      ReadyPart.sleep: sleepPart(sleep, need(age)),
      if (hrv != null) ReadyPart.hrv: steadyPart(hrv),
      if (resting != null) ReadyPart.resting: steadyPart(-resting),
      if (stress != null) ReadyPart.stress: stressPart(stress),
      if (muscles != null) ReadyPart.muscles: muscles.clamp(0, 100).toDouble(),
    };
    final score = parts.values.reduce(math.min).round();
    final weak = [for (final e in parts.entries) if (e.value.round() < good) e]
      ..sort((a, b) => a.value.compareTo(b.value));
    ReadyNote issue(ReadyPart p) => switch (p) {
          ReadyPart.sleep => ReadyNote.sleptShort,
          ReadyPart.hrv => ReadyNote.hrvLow,
          ReadyPart.resting => ReadyNote.restingUp,
          ReadyPart.stress => ReadyNote.tense,
          ReadyPart.muscles => ReadyNote.tired,
        };
    final weakParts = {for (final e in weak) e.key};
    final fine = [
      if (!weakParts.contains(ReadyPart.sleep)) ReadyNote.sleptWell,
      if (hrv != null && !weakParts.contains(ReadyPart.hrv)) hrv > 1 ? ReadyNote.hrvUp : ReadyNote.hrvNormal,
      if (resting != null && !weakParts.contains(ReadyPart.resting))
        resting < -1 ? ReadyNote.restingDown : ReadyNote.restingNormal,
      if (stress != null && !weakParts.contains(ReadyPart.stress)) ReadyNote.calm,
    ];
    final notes = switch (weak.length) {
      0 => fine.take(2).toList(),
      1 => [...fine.take(1), issue(weak.first.key)],
      _ => [for (final e in weak.take(2)) issue(e.key)],
    };
    return ReadyScore._(score, callOf(score), notes, weak.length == 1 && notes.length == 2, parts);
  }
}
