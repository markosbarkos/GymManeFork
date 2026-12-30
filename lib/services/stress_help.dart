import 'dart:math' as math;

enum StressHelp { workout, sleep, breathing, sauna, cold }

typedef StressFact = ({StressHelp help, int percent, int days});

const kStressDays = 90;
const kStressLeast = 5;
const _sure = 1.3;

double _mean(List<double> all) => all.reduce((a, b) => a + b) / all.length;

double _error(List<double> all, double mean) =>
    all.fold(0.0, (n, v) => n + (v - mean) * (v - mean)) / (all.length - 1) / all.length;

List<StressFact> stressFacts(List<(DateTime day, double level)> days, bool? Function(StressHelp help, DateTime day) had) {
  final out = <StressFact>[];
  for (final help in StressHelp.values) {
    final after = <double>[], other = <double>[];
    for (final (day, level) in days) {
      final did = had(help, day);
      if (did != null) (did ? after : other).add(level);
    }
    if (after.length < kStressLeast || other.length < kStressLeast) continue;
    final low = _mean(after), usual = _mean(other), less = usual - low;
    if (less <= 0 || less < _sure * math.sqrt(_error(after, low) + _error(other, usual))) continue;
    final percent = (less / usual * 100).round();
    if (percent > 0) out.add((help: help, percent: percent, days: after.length));
  }
  return out..sort((a, b) => b.percent.compareTo(a.percent));
}
