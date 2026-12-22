import 'health_metrics.dart';

enum ZoneTone { good, calm, watch, alert }

enum ZoneWord {
  relaxed,
  mild,
  moderate,
  severe,
  low,
  below,
  normal,
  high,
  slow,
  fast,
  lower,
  usual,
  higher,
  short,
  enough,
  long,
}

typedef VitalZone = ({double to, bool through, ZoneWord word, ZoneTone tone});

class VitalScale {
  const VitalScale(this.from, this.zones);

  final double from;
  final List<VitalZone> zones;

  double get to => zones.last.to;

  int indexOf(double v) {
    for (final (i, z) in zones.indexed) {
      if (v < z.to || z.through && v == z.to) return i;
    }
    return zones.length - 1;
  }

  VitalZone zoneOf(double v) => zones[indexOf(v)];

  double startOf(int i) => i == 0 ? from : zones[i - 1].to;

  double shareOf(int i) => (zones[i].to - startOf(i)) / (to - from);

  double placeOf(double v) => ((v - from) / (to - from)).clamp(0.0, 1.0);

  static const stress = VitalScale(0, [
    (to: 25, through: true, word: ZoneWord.relaxed, tone: ZoneTone.good),
    (to: 50, through: true, word: ZoneWord.mild, tone: ZoneTone.calm),
    (to: 80, through: true, word: ZoneWord.moderate, tone: ZoneTone.watch),
    (to: 100, through: true, word: ZoneWord.severe, tone: ZoneTone.alert),
  ]);

  static const oxygen = VitalScale(85, [
    (to: 90, through: false, word: ZoneWord.low, tone: ZoneTone.alert),
    (to: 95, through: false, word: ZoneWord.below, tone: ZoneTone.watch),
    (to: 100, through: true, word: ZoneWord.normal, tone: ZoneTone.good),
  ]);

  static const resting = VitalScale(40, [
    (to: 60, through: false, word: ZoneWord.low, tone: ZoneTone.calm),
    (to: 100, through: true, word: ZoneWord.normal, tone: ZoneTone.good),
    (to: 120, through: true, word: ZoneWord.high, tone: ZoneTone.watch),
  ]);

  static const breaths = VitalScale(8, [
    (to: 12, through: false, word: ZoneWord.slow, tone: ZoneTone.calm),
    (to: 20, through: true, word: ZoneWord.normal, tone: ZoneTone.good),
    (to: 24, through: true, word: ZoneWord.fast, tone: ZoneTone.watch),
  ]);

  static const sleep = VitalScale(5 * 60, [
    (to: 7 * 60, through: false, word: ZoneWord.short, tone: ZoneTone.watch),
    (to: 9 * 60, through: true, word: ZoneWord.enough, tone: ZoneTone.good),
    (to: 11 * 60, through: true, word: ZoneWord.long, tone: ZoneTone.calm),
  ]);

  static VitalScale usual(double low, double high) => VitalScale(low - (high - low), [
        (to: low, through: false, word: ZoneWord.lower, tone: ZoneTone.watch),
        (to: high, through: true, word: ZoneWord.usual, tone: ZoneTone.good),
        (to: high + (high - low), through: true, word: ZoneWord.higher, tone: ZoneTone.calm),
      ]);

  static VitalScale? of(HealthMetric m) => switch (m) {
        HealthMetric.stress => stress,
        HealthMetric.spo2 => oxygen,
        HealthMetric.restingHr => resting,
        HealthMetric.respiration => breaths,
        HealthMetric.sleep => sleep,
        _ => null,
      };
}
