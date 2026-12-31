import '../models/exercise.dart';
import 'muscle_studies.dart';

const kMost = 1.0;
const kSome = 0.5;
const kLittle = 0.2;
const kLightOwn = 4.0;
const kHardOwn = 7.0;
const kHardestOwn = 8.5;

double? ownHardness(String id) => _own[id];

final Map<String, List<String>> _littleOf = () {
  final out = <String, List<String>>{};
  for (final MapEntry(key: muscle, value: ids) in _little.entries) {
    for (final id in ids.split(' ')) {
      (out[id] ??= []).add(muscle);
    }
  }
  return out;
}();

Map<String, double> muscleShares(Exercise e) =>
    _shares[e.id] ??
    {
      for (final m in _littleOf[e.id] ?? const <String>[]) m: kLittle,
      for (final m in littleWork(e)) m: kLittle,
      for (final m in e.secondary) m: kSome,
      e.primary: kMost,
    };

const Map<String, Map<String, double>> _shares = {
  'wall-push-up': {'chest': 1, 'triceps': 0.5, 'shoulders': 0.5},
  'incline-push-up': {'chest': 1, 'triceps': 0.5, 'shoulders': 0.5, 'abdomen': 0.2},
  'knee-push-up': {'chest': 1, 'triceps': 0.5, 'shoulders': 0.5},
  'I4hDWkc': {'chest': 1, 'triceps': 0.5, 'shoulders': 0.5, 'abdomen': 0.2},
  'incline-row': {'back': 1, 'trapezius': 0.5, 'biceps': 0.5, 'forearm': 0.2},
  '6YUfHPL': {'quads': 1, 'glutes': 0.5, 'hamstrings': 0.2, 'lowerback': 0.2},
  '9E25EOx': {'quads': 1, 'glutes': 0.5, 'hamstrings': 0.2, 'calves': 0.2},
  'knee-plank': {'abdomen': 1, 'shoulders': 0.5, 'glutes': 0.5},
  'plank-hold': {'abdomen': 1, 'obliques': 0.5, 'shoulders': 0.2, 'glutes': 0.2},
  'side-plank-hold': {'obliques': 1, 'abdomen': 0.5, 'shoulders': 0.2, 'glutes': 0.2},
};

const Map<String, double> _own = {
  'I4hDWkc': 6.4,
  '9WTm7dq': 7.6,
  'lBDjFxJ': 7.8,
  'T2mxWqc': 7.4,
  'X6C6i5Y': 5.2,
  'TFqbd8t': 2.6,
  'QOA0FD0': 7.9,
  'XVDdcoj': 3.9,
  '72BC5Za': 9.2,
  '8urJS9b': 3.6,
  'mExgrF9': 5.3,
  'neutral-grip-pull-up': 7.5,
  'active-hang': 3.4,
  'negative-pull-up': 6.3,
  'commando-pull-up': 8.4,
  'l-sit-pull-up': 8.9,
  'towel-pull-up': 8.5,
  'towel-row': 3.0,
  'scapular-push-up': 3.2,
  'prone-t-raise': 2.1,
  'superman': 2.2,
  'superman-hold': 2.5,
  'reverse-snow-angel': 2.35,
  'band-pull-apart': 2.4,
  'banded-face-pull': 2.4,
  'banded-row': 2.9,
  'banded-lat-pulldown': 2.95,
  'A9qxk2F': 8.3,
  '7E06s6d': 7.05,
  'wigSg76': 8.0,
  'incline-push-up': 4.8,
  'knee-push-up': 4.9,
  'wide-push-up': 6.2,
  'decline-push-up': 7.2,
  'typewriter-push-up': 8.7,
  'hindu-push-up': 7.1,
  'wall-push-up': 2.0,
  'seal-jack': 2.6,
  'pike-push-up': 6.9,
  'feet-elevated-pike-push-up': 8.2,
  'handstand-push-up': 9.7,
  'wall-handstand-push-up': 9.2,
  'wall-walk': 7.8,
  'RqOtqD7': 3.4,
  'qaZVsGk': 2.5,
  'uWpxD4v': 5.9,
  'G7xoEzr': 3.9,
  'captains-chair-knee-raise': 5.4,
  'bicycle-crunch': 3.9,
  'mountain-climber': 4.4,
  'dead-bug': 2.6,
  'bird-dog': 1.9,
  'hollow-body-hold': 5.6,
  'hollow-rock': 6.4,
  'v-up': 6.1,
  'flutter-kick': 4.2,
  'lying-leg-raise': 4.7,
  'plank-shoulder-tap': 4.7,
  'plank-jack': 4.8,
  'bear-plank': 4.1,
  'bear-crawl': 4.8,
  'inchworm': 3.9,
  'l-sit-hold': 8.0,
  'side-plank-hip-dip': 5.2,
  'dragon-flag': 9.2,
  'half-burpee': 4.6,
  'squat-thrust': 4.4,
  'banded-pallof-press': 3.0,
  'banded-woodchop': 3.0,
  'banded-dead-bug': 3.2,
  '6YUfHPL': 3.4,
  'mweqJin': 3.3,
  'c8f5cSY': 2.0,
  'W31mMjd': 4.6,
  'VO2qeJg': 6.3,
  'xdYPUtE': 6.6,
  '9E25EOx': 4.9,
  'QChZi3x': 3.5,
  'wall-sit': 3.7,
  'burpee': 5.9,
  'high-knees': 3.6,
  'jumping-jack': 2.6,
  'skater-hop': 4.4,
  'lateral-shuffle': 2.9,
  'sprawl': 5.3,
  'pistol-squat': 8.4,
  'assisted-pistol-squat': 5.8,
  'shrimp-squat': 8.7,
  'skater-squat': 7.4,
  'single-leg-box-squat': 6.9,
  'banded-squat': 3.8,
  'RrLske5': 4.4,
  'x6KpKpq': 7.0,
  'chair-dip': 4.5,
  'crab-walk': 3.6,
  'BbfB8Gb': 1.7,
  'u27Kcdz': 2.9,
  'wfotm7S': 5.2,
  'glute-bridge': 2.0,
  'single-leg-glute-bridge': 3.8,
  'glute-bridge-march': 2.9,
  'curtsy-lunge': 4.5,
  'frog-pump': 1.9,
  'donkey-kick': 1.9,
  'fire-hydrant': 1.8,
  'clamshell': 1.6,
  'hip-airplane': 4.9,
  'side-lying-leg-raise': 1.9,
  'banded-glute-bridge': 2.7,
  'banded-hip-thrust': 3.1,
  'banded-frog-pump': 2.3,
  'banded-clamshell': 2.0,
  'banded-lateral-walk': 2.9,
  'banded-monster-walk': 2.9,
  'banded-donkey-kick': 2.4,
  'banded-fire-hydrant': 2.3,
  'banded-kickback': 2.3,
  'banded-standing-hip-abduction': 2.2,
  'banded-seated-hip-abduction': 2.1,
  'bJYHBIN': 2.4,
  'iPm26QU': 4.2,
  'u5ESqzH': 2.8,
  '0jp9Rlz': 3.9,
  'jump-rope': 3.9,
  'band-calf-raise': 2.6,
  '7xeukSt': 4.4,
  'uTBt1HV': 4.2,
  'lying-hamstring-walkout': 5.6,
  'stability-ball-hamstring-curl': 4.9,
  'rNG1dip': 8.8,
  'rNG2pus': 7.4,
  'rNG3fly': 9.1,
  'rNG4tri': 8.4,
  'rNG5pul': 8.0,
  'rNG6chi': 7.8,
  'rNG7row': 4.9,
  'rNG8fac': 4.1,
  'rNG9cur': 5.9,
  'band-biceps-curl': 2.6,
  'rNGaham': 6.2,
  'rNGbrol': 8.3,
  'rNGclsi': 8.4,
  'rNGdsup': 5.8,
  'rNGemus': 9.7,
  'plank-hold': 4.2,
  'bench-leg-raise': 4.8,
  'side-plank-hold': 4.6,
  'cross-body-crunch': 3.2,
  'dead-hang-hold': 3.2,
  'yuris-shoulder-band-warmup': 1.8,
  'arch-hang': 4.6,
  'parallel-bar-support-hold': 3.9,
  'band-upright-row': 2.9,
  'band-reverse-fly': 2.6,
  'assisted-squat': 2.1,
  'bulgarian-split-squat': 6.1,
  'beginner-shrimp-squat': 6.3,
  'intermediate-shrimp-squat': 7.9,
  'negative-dip': 6.0,
  'bodyweight-romanian-deadlift': 2.3,
  'bodyweight-single-leg-deadlift': 4.6,
  'banded-nordic-curl-negative': 7.2,
  'banded-nordic-curl': 8.1,
  'nordic-curl': 9.3,
  'vertical-row': 2.2,
  'incline-row': 4.7,
  'wide-row': 5.6,
  'pseudo-planche-push-up': 8.9,
  'band-chest-fly': 3.4,
  'handgrip': 2.4,
  'planche-lean': 5.6,
  'frog-stand': 5.2,
  'tuck-planche': 8.2,
  'adv-tuck-planche': 9.0,
  'straddle-planche': 9.7,
  'full-planche': 10.0,
  'tuck-front-lever': 7.0,
  'adv-tuck-front-lever': 8.3,
  'one-leg-front-lever': 8.9,
  'straddle-front-lever': 9.5,
  'full-front-lever': 10.0,
  'skin-the-cat': 7.3,
  'tuck-back-lever': 7.4,
  'adv-tuck-back-lever': 8.2,
  'straddle-back-lever': 9.1,
  'full-back-lever': 9.6,
  'wall-handstand-hold': 6.1,
  'freestanding-handstand': 8.6,
  'high-pull-up': 8.6,
  'band-muscle-up': 7.9,
  'bar-muscle-up': 9.6,
  'tuck-human-flag': 8.4,
  'human-flag-hold': 9.9,
  'negative-push-up': 5.4,
  'bodyweight-tricep-extension': 6.6,
  'one-arm-push-up': 9.6,
  'banded-overhead-pull-apart': 2.5,
  'narrow-stance-squat': 3.6,
  'deep-squat': 3.65,
  'cossack-squat': 5.8,
  'eccentric-pistol-squat': 7.4,
  'chair-squat': 2.4,
  'bodyweight-sumo-squat': 3.45,
  'squat-pulse': 3.9,
  'squat-hold': 3.6,
  'squat-side-leg-lift': 3.7,
  'squat-calf-raise': 3.6,
  'bodyweight-forward-lunge': 4.5,
  'bodyweight-reverse-lunge': 4.3,
  'bodyweight-walking-lunge': 4.7,
  'bodyweight-step-up': 4.1,
  'jumping-lunge': 6.2,
  'tuck-jump': 6.0,
  'star-jump': 4.9,
  'squat-jack': 4.3,
  'broad-jump': 5.3,
  'side-hops': 3.5,
  'pogo-hops': 3.4,
  'butt-kicks': 2.7,
  'marching': 1.7,
  'step-jack': 2.2,
  'shadow-boxing': 2.7,
  'reverse-nordic-curl': 6.8,
  'single-leg-wall-sit': 6.4,
  'standing-leg-kickback': 1.7,
  'standing-side-leg-lift': 1.7,
  'bodyweight-good-morning': 2.3,
  'tibialis-raise': 2.3,
  'bent-knee-calf-raise': 2.2,
  'one-leg-stand': 1.6,
  'heel-to-toe-walk': 1.5,
  'side-lying-inner-thigh-raise': 1.9,
  'prone-hip-extension': 1.9,
  'feet-elevated-glute-bridge': 3.2,
  'long-lever-glute-bridge': 3.6,
  'glute-bridge-hold': 2.3,
  'sit-up': 4.1,
  'curl-up': 2.1,
  'vertical-leg-crunch': 3.7,
  'scissor-kicks': 4.3,
  'windshield-wipers': 6.3,
  'lying-knee-raise': 3.0,
  'tabletop-toe-taps': 2.2,
  'heel-slides': 1.5,
  'pelvic-tilt': 1.2,
  'single-leg-v-up': 4.9,
  'boat-hold': 4.6,
  'standing-knee-to-elbow': 2.2,
  'cross-body-mountain-climber': 4.6,
  'knee-plank': 2.8,
  'high-plank': 3.8,
  'plank-up-down': 5.3,
  'plank-leg-lift': 4.8,
  'plank-arm-reach': 5.0,
  'plank-hip-dips': 4.7,
  'spiderman-plank': 5.0,
  'rocking-plank': 4.7,
  'knee-side-plank': 2.9,
  'side-plank-leg-lift': 6.6,
  'side-plank-rotation': 5.4,
  'reverse-plank': 4.1,
  'reverse-tabletop': 3.2,
  'swimmers': 2.4,
  'prone-w-raise': 2.0,
  'prone-y-raise': 2.3,
  'prone-i-raise': 2.05,
  'wall-slide': 1.6,
  'shoulder-blade-squeeze': 1.2,
  'spiderman-push-up': 7.0,
  't-push-up': 6.9,
  'staggered-push-up': 6.8,
  'single-leg-push-up': 6.9,
  'dolphin-push-up': 6.3,
  'floor-triceps-dip': 3.9,
  'chin-tuck': 1.2,
  'deep-squat-hold': 2.2,
  'self-resisted-curl': 2.4,
  'towel-biceps-curl': 2.6,
  'towel-twist': 2.2,
};

const Map<String, String> _little = {
  'chest':
      'floor-triceps-dip',
  'shoulders':
      'EIeI8Vf SpYC0Kp GrO65fd yz9nUhF I4hDWkc 9WTm7dq VBAWRPG PAgTVaK A9qxk2F PSlvNMs hl8DUh8 0CXGHya '
      'DwhEmmE WbNq5Xu xXm4nYq 7E06s6d trqKQv2 wigSg76 JsKq9so tBWXbIT VO2qeJg rNG2pus knee-plank '
      'plank-leg-lift plank-hip-dips knee-side-plank side-plank-leg-lift single-leg-push-up',
  'triceps':
      'xHKN2s8 wall-walk',
  'biceps':
      'active-hang rNGemus arch-hang straight-arm-pulldown tuck-front-lever adv-tuck-front-lever '
      'one-leg-front-lever straddle-front-lever full-front-lever band-muscle-up bar-muscle-up chin-tuck',
  'forearm':
      'ila4NZS wQ2c4XD KgI0tqW XlZ4lAC QOA0FD0 7vG5o25 one-arm-dumbbell-row close-grip-lat-pulldown '
      'wide-grip-lat-pulldown single-arm-cable-row meadows-row neutral-grip-pull-up commando-pull-up '
      'l-sit-pull-up towel-row banded-row banded-lat-pulldown rowing wall-walk uWpxD4v '
      'captains-chair-knee-raise walking treadmill-incline-walk crab-walk 1bQkKZK UfePqpx nUwVh7b '
      'dumbbell-sumo-deadlift uTBt1HV kettlebell-romanian-deadlift single-leg-romanian-deadlift '
      'landmine-romanian-deadlift kettlebell-swing kettlebell-sumo-deadlift kettlebell-single-leg-deadlift '
      'kettlebell-single-arm-row rNG5pul rNG6chi rNG7row rNG9cur rNGemus wide-row reverse-grip-lat-pulldown '
      'straight-arm-pulldown kettlebell-snatch planche-lean frog-stand tuck-planche adv-tuck-planche '
      'straddle-planche full-planche straddle-front-lever full-front-lever wall-handstand-hold '
      'band-muscle-up bar-muscle-up chin-tuck',
  'trapezius':
      'Kyd9Rz5 A6wtbuL Xy4jlWA 3eGE2JC wQ2c4XD KgI0tqW eZyBC3j BJ0Hz5L r0z6xzQ fUBheHs RVwzP10 lBDjFxJ '
      'T2mxWqc XlZ4lAC 7vG5o25 72BC5Za Gk1r408 kiJ4Z2K 7OeHptV mExgrF9 7I6LNUG HMzLjXx aaXr7ld '
      'one-arm-dumbbell-row close-grip-lat-pulldown wide-grip-lat-pulldown single-arm-cable-row meadows-row '
      'neutral-grip-pull-up active-hang negative-pull-up commando-pull-up l-sit-pull-up towel-pull-up '
      'towel-row banded-row banded-lat-pulldown rowing myfUsKf e4aFmFY aqvSOQE 67n3r98 3d7wHyd u2X71Np '
      '903mzG8 kTbSH9h upright-row machine-lateral-raise landmine-press walking treadmill-incline-walk '
      '1bQkKZK UfePqpx nUwVh7b trap-bar-deadlift dumbbell-sumo-deadlift kettlebell-romanian-deadlift '
      'single-leg-romanian-deadlift landmine-romanian-deadlift kettlebell-swing kettlebell-sumo-deadlift '
      'kettlebell-single-leg-deadlift kettlebell-single-arm-row kettlebell-overhead-press '
      'kettlebell-push-press rNG5pul rNG6chi rNG7row rNGemus arch-hang band-reverse-fly '
      'lying-rear-lateral-raise single-arm-dumbbell-shoulder-press vertical-row incline-row '
      'weighted-inverted-row reverse-grip-lat-pulldown straight-arm-pulldown kettlebell-clean-and-press '
      'kettlebell-snatch kettlebell-one-arm-military-press tuck-front-lever adv-tuck-front-lever '
      'one-leg-front-lever straddle-front-lever full-front-lever high-pull-up band-muscle-up bar-muscle-up',
  'lowerback':
      'Kyd9Rz5 A6wtbuL Xy4jlWA qXTaZnJ zG0zs85 yn8yg1r RRWFUcw qx4fgX7 qKBpF7I one-arm-dumbbell-row '
      'meadows-row xHKN2s8 67n3r98 903mzG8 landmine-press CqhoytW Y7YcmIJ gFyFj9z 0lQnxMZ W9pFVv1 wWFspEi '
      '6YUfHPL uKyN64F gfk9kD4 W31mMjd gGNQmVt xdYPUtE 9E25EOx QChZi3x s7HX1BY belt-squat landmine-squat '
      'heel-elevated-goblet-squat front-foot-elevated-split-squat smith-machine-bulgarian-split-squat '
      'smith-machine-reverse-lunge reverse-lunge dumbbell-lateral-lunge burpee high-knees jumping-jack '
      'skater-hop sprawl pistol-squat assisted-pistol-squat shrimp-squat skater-squat single-leg-box-squat '
      'banded-squat mnzcrIB GWoKnIm Kpajagk ecl28tP u27Kcdz vR1vold NNoHCEA ZuPXtCK wfotm7S 5VCj6iH '
      'hip-thrust dumbbell-hip-thrust glute-bridge single-leg-glute-bridge dumbbell-glute-bridge '
      'glute-bridge-march dumbbell-sumo-squat deficit-reverse-lunge frog-pump banded-glute-bridge '
      'banded-hip-thrust banded-frog-pump single-leg-romanian-deadlift kettlebell-goblet-squat '
      'kettlebell-front-squat kettlebell-reverse-lunge kettlebell-single-arm-row kettlebell-overhead-press '
      'kettlebell-push-press single-arm-dumbbell-shoulder-press assisted-squat bulgarian-split-squat '
      'beginner-shrimp-squat intermediate-shrimp-squat weighted-shrimp-squat barbell-lunge '
      'barbell-reverse-lunge dumbbell-squat barbell-step-up hack-squat-machine '
      'bodyweight-single-leg-deadlift kettlebell-clean-and-press kettlebell-snatch kettlebell-arnold-press '
      'kettlebell-one-arm-military-press kettlebell-two-arm-military-press narrow-stance-squat deep-squat '
      'cossack-squat eccentric-pistol-squat chair-squat bodyweight-sumo-squat squat-pulse squat-hold '
      'squat-calf-raise bodyweight-forward-lunge bodyweight-reverse-lunge bodyweight-walking-lunge '
      'bodyweight-step-up jumping-lunge tuck-jump star-jump squat-jack broad-jump step-jack '
      'reverse-nordic-curl feet-elevated-glute-bridge glute-bridge-hold reverse-tabletop',
  'abdomen':
      'I4hDWkc Kyd9Rz5 A6wtbuL Xy4jlWA lBDjFxJ T2mxWqc 72BC5Za Gk1r408 kiJ4Z2K 7OeHptV mExgrF9 HMzLjXx '
      'negative-pull-up towel-pull-up A9qxk2F PSlvNMs 7E06s6d wigSg76 incline-push-up knee-push-up '
      'wide-push-up decline-push-up typewriter-push-up hindu-push-up wall-push-up xHKN2s8 67n3r98 903mzG8 '
      'landmine-press pike-push-up feet-elevated-pike-push-up side-plank-hip-dip banded-woodchop VO2qeJg '
      'walking treadmill-incline-walk x6KpKpq uTBt1HV kettlebell-overhead-press kettlebell-push-press '
      'kettlebell-side-bend rNG5pul rNG6chi rNGemus arch-hang pseudo-planche-push-up '
      'kettlebell-clean-and-press kettlebell-arnold-press kettlebell-two-arm-military-press high-pull-up '
      'band-muscle-up bar-muscle-up knee-side-plank side-plank-leg-lift spiderman-push-up t-push-up '
      'staggered-push-up chin-tuck',
  'obliques':
      'VBAWRPG TFqbd8t QOA0FD0 RqOtqD7 EZeDVzO uWpxD4v G7xoEzr captains-chair-knee-raise mountain-climber '
      'hollow-body-hold hollow-rock v-up flutter-kick lying-leg-raise plank-shoulder-tap plank-jack '
      'bear-plank bear-crawl inchworm l-sit-hold dragon-flag half-burpee squat-thrust rNGbrol rNGclsi '
      'plank-hold bench-leg-raise sit-up vertical-leg-crunch scissor-kicks lying-knee-raise '
      'tabletop-toe-taps single-leg-v-up boat-hold knee-plank high-plank plank-up-down plank-leg-lift '
      'plank-arm-reach rocking-plank',
  'glutes':
      'VBAWRPG mountain-climber plank-shoulder-tap plank-jack bear-plank bear-crawl inchworm half-burpee '
      'squat-thrust VO2qeJg burpee high-knees jumping-jack sprawl seated-leg-curl side-plank-hold star-jump '
      'step-jack reverse-nordic-curl cross-body-mountain-climber knee-plank high-plank plank-up-down '
      'plank-arm-reach plank-hip-dips spiderman-plank rocking-plank side-plank-rotation',
  'quads':
      'wQ2c4XD XlZ4lAC qKBpF7I VBAWRPG QOA0FD0 CqhoytW uWpxD4v captains-chair-knee-raise plank-shoulder-tap '
      'plank-jack inchworm side-plank-hip-dip 1bQkKZK Kpajagk UfePqpx u27Kcdz nUwVh7b hip-thrust '
      'dumbbell-hip-thrust glute-bridge single-leg-glute-bridge dumbbell-glute-bridge glute-bridge-march '
      'frog-pump banded-glute-bridge banded-hip-thrust banded-frog-pump iPm26QU '
      'kettlebell-romanian-deadlift single-leg-romanian-deadlift landmine-romanian-deadlift '
      'kettlebell-swing kettlebell-sumo-deadlift kettlebell-single-leg-deadlift plank-hold side-plank-hold '
      'bodyweight-romanian-deadlift bodyweight-single-leg-deadlift kettlebell-snatch '
      'bodyweight-good-morning prone-hip-extension feet-elevated-glute-bridge glute-bridge-hold '
      'cross-body-mountain-climber knee-plank high-plank plank-up-down plank-leg-lift plank-arm-reach '
      'plank-hip-dips spiderman-plank rocking-plank knee-side-plank side-plank-leg-lift side-plank-rotation '
      'reverse-plank reverse-tabletop',
  'hamstrings':
      'xdYPUtE belt-squat landmine-squat heel-elevated-goblet-squat front-foot-elevated-split-squat '
      'smith-machine-bulgarian-split-squat wall-sit burpee high-knees jumping-jack skater-hop sprawl '
      'trap-bar-deadlift dumbbell-sumo-deadlift kettlebell-goblet-squat kettlebell-front-squat '
      'kettlebell-reverse-lunge narrow-stance-squat chair-squat bodyweight-sumo-squat squat-pulse '
      'squat-hold squat-calf-raise bodyweight-step-up tuck-jump star-jump squat-jack step-jack '
      'reverse-nordic-curl single-leg-wall-sit swimmers',
  'calves':
      '7zdxRTl wWFspEi 6YUfHPL QChZi3x belt-squat landmine-squat heel-elevated-goblet-squat '
      'front-foot-elevated-split-squat smith-machine-bulgarian-split-squat smith-machine-reverse-lunge '
      'reverse-lunge dumbbell-lateral-lunge wall-sit burpee high-knees sprawl pistol-squat '
      'assisted-pistol-squat shrimp-squat skater-squat single-leg-box-squat banded-squat '
      'dumbbell-sumo-squat deficit-reverse-lunge FkBIE6a C5jncD2 lying-hamstring-walkout '
      'stability-ball-hamstring-curl kettlebell-goblet-squat kettlebell-front-squat '
      'kettlebell-reverse-lunge rNGaham assisted-squat bulgarian-split-squat beginner-shrimp-squat '
      'intermediate-shrimp-squat weighted-shrimp-squat dumbbell-squat barbell-step-up hack-squat-machine '
      'bodyweight-romanian-deadlift bodyweight-single-leg-deadlift cossack-squat eccentric-pistol-squat '
      'chair-squat bodyweight-sumo-squat squat-pulse squat-hold bodyweight-forward-lunge '
      'bodyweight-reverse-lunge bodyweight-walking-lunge bodyweight-step-up reverse-nordic-curl '
      'single-leg-wall-sit bodyweight-good-morning long-lever-glute-bridge',
};
