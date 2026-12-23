class BandWorkout {
  const BandWorkout({
    required this.start,
    required this.end,
    required this.seconds,
    required this.sport,
    this.kcal,
    this.heart,
    this.peak,
    this.meters,
  });

  final DateTime start;
  final DateTime end;
  final int seconds;
  final String sport;
  final int? kcal;
  final int? heart;
  final int? peak;
  final double? meters;

  static const _exercises = {
    'outdoor-run': ['outdoor_running', 'trail_run', 'playground_running'],
    'running': ['indoor_running'],
    'outdoor-hike': ['outdoor_hiking', 'cross_hiking'],
    'outdoor-cycling': ['outdoor_riding', 'bmx'],
    'cycling': ['indoor_riding', 'spinning'],
    'rowing': ['rowing_machine', 'rowing'],
    'elliptical': ['elliptical_trainer'],
    'stair-climber': ['climbing_machine', 'climb_stairs', 'stepper', 'step_training'],
    'swim': ['pool_swimming', 'open_swimming', 'fancy_swimming', 'web_swimming'],
    'jump-rope': ['rope_skipping', 'bobby_jump'],
    'climbing': ['climbing', 'rock_climbing', 'indoor_rock_climbing', 'outdoor_rock_climbing'],
    'football': ['football', 'futsal', 'beach_football'],
    'basketball': ['basketball'],
    'volleyball': ['volleyball', 'beach_volleyball'],
    'tennis': ['tennis'],
    'badminton': ['badminton'],
    'squash': ['squash'],
    'table-tennis': ['pingpong'],
    'handball': ['handball'],
    'rugby': ['rugby'],
    'boxing': ['boxing', 'kickboxing', 'muay_thai'],
    'martial-arts': ['martial_arts', 'karate', 'judo', 'jiujitsu', 'taekwondo', 'wrestling', 'free_sparring', 'taichi'],
    'skiing': ['parallel_skiing', 'backcountry_skiing'],
    'surfing': ['surfing', 'indoor_surfing', 'kite_surfing'],
    'dance': [
      'dance', 'zumba', 'ballet', 'ballroom_dance', 'belly_dance', 'break_dance', 'hip_hop_dance', 'jazz',
      'latin_dance', 'modern_dance', 'national_dance', 'square_dance', 'street_dance', 'pole_dance',
    ],
    'golf': ['golf'],
  };

  static final Map<String, String> _exerciseOf = {
    for (final e in _exercises.entries)
      for (final sport in e.value) sport: e.key,
  };

  String? get exerciseId => _exerciseOf[sport];

  int secondsWithin(DateTime from, DateTime to) {
    final a = start.isAfter(from) ? start : from, b = end.isBefore(to) ? end : to;
    final both = b.difference(a).inSeconds;
    return both > 0 ? both : 0;
  }

  Map<String, dynamic> toJson() => {
        's': start.millisecondsSinceEpoch ~/ 1000,
        'e': end.millisecondsSinceEpoch ~/ 1000,
        't': seconds,
        'k': sport,
        'kcal': ?kcal,
        'hr': ?heart,
        'max': ?peak,
        'm': ?meters,
      };

  static BandWorkout? fromJson(Object? raw) {
    if (raw is! Map) return null;
    int? whole(String k) => raw[k] is num ? (raw[k] as num).toInt() : null;
    final from = whole('s'), to = whole('e'), seconds = whole('t');
    if (from == null || to == null || seconds == null || to <= from) return null;
    return BandWorkout(
      start: DateTime.fromMillisecondsSinceEpoch(from * 1000),
      end: DateTime.fromMillisecondsSinceEpoch(to * 1000),
      seconds: seconds,
      sport: raw['k'] is String ? raw['k'] as String : '',
      kcal: whole('kcal'),
      heart: whole('hr'),
      peak: whole('max'),
      meters: raw['m'] is num ? (raw['m'] as num).toDouble() : null,
    );
  }
}
