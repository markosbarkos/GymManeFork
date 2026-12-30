import '../models/exercise.dart';

const List<({String from, List<String> muscles, String ids})> kMuscleStudies = [
  (
    from: 'PMC4126284',
    muscles: ['abdomen', 'shoulders'],
    ids: 'I4hDWkc A9qxk2F PSlvNMs 7E06s6d wigSg76 rNG2pus single-leg-push-up incline-push-up '
        'wide-push-up decline-push-up typewriter-push-up pseudo-planche-push-up staggered-push-up '
        'spiderman-push-up t-push-up x6KpKpq',
  ),
  (
    from: 'PMC7706677',
    muscles: ['shoulders'],
    ids: 'EIeI8Vf SpYC0Kp WbNq5Xu trqKQv2 JsKq9so 7jGOBF3 J6Dx1Mu WcHl7ru yz9nUhF tBWXbIT 0CXGHya',
  ),
  (
    from: 'PMC4590897',
    muscles: ['trapezius'],
    ids: 'Kyd9Rz5 A6wtbuL Xy4jlWA 67n3r98 3d7wHyd 903mzG8 kTbSH9h SGY8Zui kettlebell-overhead-press '
        'single-arm-dumbbell-shoulder-press kettlebell-one-arm-military-press kettlebell-push-press',
  ),
  (
    from: 'PMC7345922',
    muscles: ['obliques'],
    ids: 'single-arm-dumbbell-shoulder-press kettlebell-one-arm-military-press',
  ),
  (
    from: '21068680',
    muscles: ['chest', 'trapezius', 'obliques', 'lowerback'],
    ids: 'lBDjFxJ T2mxWqc Gk1r408 HMzLjXx 72BC5Za neutral-grip-pull-up negative-pull-up commando-pull-up '
        'l-sit-pull-up towel-pull-up rNG5pul rNG6chi high-pull-up',
  ),
  (
    from: '21068680',
    muscles: ['chest', 'trapezius'],
    ids: 'kiJ4Z2K 7OeHptV',
  ),
  (
    from: '21068680',
    muscles: ['trapezius', 'obliques', 'lowerback'],
    ids: 'rNGemus band-muscle-up bar-muscle-up',
  ),
  (
    from: '24245055',
    muscles: ['chest', 'trapezius'],
    ids: 'RVwzP10 close-grip-lat-pulldown wide-grip-lat-pulldown reverse-grip-lat-pulldown '
        'banded-lat-pulldown',
  ),
  (
    from: '26422610',
    muscles: ['trapezius', 'lowerback', 'abdomen'],
    ids: 'incline-row wide-row weighted-inverted-row rNG7row mExgrF9',
  ),
  (
    from: 'PMC8240816',
    muscles: ['trapezius'],
    ids: 'fUBheHs 7I6LNUG single-arm-cable-row banded-row eZyBC3j BJ0Hz5L r0z6xzQ aaXr7ld '
        'one-arm-dumbbell-row kettlebell-single-arm-row meadows-row 7vG5o25 S9zHIvU nFUwqG6',
  ),
  (
    from: 'PMC8240816',
    muscles: ['lowerback'],
    ids: 'fUBheHs single-arm-cable-row',
  ),
  (
    from: 'PMC12148905',
    muscles: ['calves'],
    ids: 'ila4NZS KgI0tqW trap-bar-deadlift dumbbell-sumo-deadlift kettlebell-sumo-deadlift',
  ),
  (
    from: '32107499',
    muscles: ['hamstrings'],
    ids: 'dumbbell-sumo-deadlift',
  ),
  (
    from: '24662228',
    muscles: ['lowerback'],
    ids: 'qXTaZnJ zG0zs85 yn8yg1r Y7YcmIJ W9pFVv1 gfk9kD4 s7HX1BY vR1vold mnzcrIB dumbbell-squat '
        'dumbbell-sumo-squat heel-elevated-goblet-squat kettlebell-goblet-squat kettlebell-front-squat',
  ),
  (
    from: '24662228',
    muscles: ['calves', 'hamstrings'],
    ids: 'dumbbell-squat dumbbell-sumo-squat heel-elevated-goblet-squat kettlebell-goblet-squat '
        'kettlebell-front-squat',
  ),
  (
    from: '24662228',
    muscles: ['obliques'],
    ids: 'gfk9kD4',
  ),
  (
    from: 'PMC6392278',
    muscles: ['abdomen', 'obliques', 'lowerback'],
    ids: 'RRWFUcw qx4fgX7 gGNQmVt 9E25EOx front-foot-elevated-split-squat reverse-lunge ecl28tP '
        'barbell-lunge barbell-reverse-lunge deficit-reverse-lunge kettlebell-reverse-lunge '
        'bodyweight-forward-lunge bodyweight-reverse-lunge bodyweight-walking-lunge '
        'bulgarian-split-squat kettlebell-lunge-pass-through',
  ),
  (
    from: 'PMC6544005',
    muscles: ['quads'],
    ids: 'CqhoytW hip-thrust dumbbell-hip-thrust banded-hip-thrust',
  ),
  (
    from: 'PMC6544005',
    muscles: ['lowerback'],
    ids: 'CqhoytW hip-thrust dumbbell-hip-thrust banded-hip-thrust qKBpF7I',
  ),
  (
    from: 'PMC155519',
    muscles: ['lowerback'],
    ids: 'u27Kcdz glute-bridge single-leg-glute-bridge dumbbell-glute-bridge glute-bridge-march '
        'banded-glute-bridge feet-elevated-glute-bridge glute-bridge-hold long-lever-glute-bridge '
        'lying-hamstring-walkout stability-ball-hamstring-curl rNGaham',
  ),
  (
    from: 'PMC4922527',
    muscles: ['obliques', 'quads', 'back'],
    ids: 'plank-hold VBAWRPG plank-leg-lift plank-arm-reach rocking-plank plank-hip-dips spiderman-plank',
  ),
  (
    from: 'PMC4922527',
    muscles: ['obliques', 'quads'],
    ids: 'high-plank plank-shoulder-tap plank-jack plank-up-down mountain-climber '
        'cross-body-mountain-climber',
  ),
  (
    from: 'PMC4922527',
    muscles: ['obliques'],
    ids: 'knee-plank',
  ),
  (
    from: 'PMC4922527',
    muscles: ['abdomen', 'lowerback'],
    ids: 'side-plank-hold side-plank-hip-dip VO2qeJg side-plank-leg-lift side-plank-rotation '
        'knee-side-plank',
  ),
  (
    from: '18560185',
    muscles: ['glutes'],
    ids: 'side-plank-hold VO2qeJg side-plank-rotation',
  ),
  (
    from: 'PMC4922527',
    muscles: ['lowerback'],
    ids: '6bOA1Oi',
  ),
  (
    from: 'PMC4922527',
    muscles: ['obliques'],
    ids: 'TFqbd8t vertical-leg-crunch curl-up',
  ),
  (
    from: 'PMC155519',
    muscles: ['obliques', 'quads'],
    ids: 'sit-up EZeDVzO',
  ),
  (
    from: 'PMC155519',
    muscles: ['obliques'],
    ids: 'RqOtqD7',
  ),
  (
    from: '16649890',
    muscles: ['obliques', 'back'],
    ids: 'QOA0FD0 uWpxD4v',
  ),
  (
    from: '16649890',
    muscles: ['obliques'],
    ids: 'captains-chair-knee-raise',
  ),
  (
    from: '16494072',
    muscles: ['obliques', 'back', 'chest', 'triceps'],
    ids: '7M66AVi rNGbrol',
  ),
];

final Map<String, Set<String>> _worked = () {
  final out = <String, Set<String>>{};
  for (final study in kMuscleStudies) {
    for (final id in study.ids.split(' ')) {
      (out[id] ??= {}).addAll(study.muscles);
    }
  }
  return out;
}();

List<String> littleWork(Exercise e) => [
      for (final m in _worked[e.id] ?? const <String>{})
        if (m != e.primary && !e.secondary.contains(m)) m,
    ];
