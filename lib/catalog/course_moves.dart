enum CourseSlot { push, pull, legs, hips, core }

const kCourseRungs = 5;

const kCourseRows = ['one-arm-dumbbell-row', 'kettlebell-single-arm-row', 'banded-row'];

const Map<CourseSlot, List<List<String>>> kCourseLadder = {
  CourseSlot.push: [
    ['wall-push-up', 'knee-push-up'],
    ['incline-push-up', 'knee-push-up'],
    ['I4hDWkc'],
    ['decline-push-up', 'x6KpKpq'],
    ['A9qxk2F'],
  ],
  CourseSlot.pull: [
    ['vertical-row'],
    ['incline-row', 'rNG7row', ...kCourseRows, 'towel-row', 'vertical-row'],
    ['negative-pull-up', 'mExgrF9', 'wide-row', ...kCourseRows, 'towel-row', 'vertical-row'],
    ['lBDjFxJ', 'rNG5pul', 'mExgrF9', 'wide-row', ...kCourseRows, 'towel-row', 'vertical-row'],
    ['72BC5Za', 'mExgrF9', 'wide-row', ...kCourseRows, 'towel-row', 'vertical-row'],
  ],
  CourseSlot.legs: [
    ['assisted-squat', 'chair-squat'],
    ['6YUfHPL'],
    ['9E25EOx'],
    ['bulgarian-split-squat', 'cossack-squat'],
    ['pistol-squat'],
  ],
  CourseSlot.hips: [
    ['glute-bridge'],
    ['single-leg-glute-bridge'],
    ['bodyweight-single-leg-deadlift'],
    ['lying-hamstring-walkout'],
    ['banded-nordic-curl', 'rNGaham', 'nordic-curl', 'lying-hamstring-walkout'],
  ],
  CourseSlot.core: [
    ['knee-plank'],
    ['plank-hold'],
    ['side-plank-hold'],
    ['uWpxD4v', 'captains-chair-knee-raise', 'hollow-body-hold'],
    ['QOA0FD0', 'l-sit-hold'],
  ],
};

const Map<CourseSlot, List<String>> kCourseWeights = {
  CourseSlot.push: [
    'SpYC0Kp',
    'WbNq5Xu',
    'ns0SIbU',
    'incline-chest-press-machine',
    'incline-dumbbell-hammer-press',
    'trqKQv2',
    'neutral-grip-floor-press',
  ],
  CourseSlot.pull: [
    'RVwzP10',
    '7I6LNUG',
    'one-arm-dumbbell-row',
    'fUBheHs',
    'close-grip-lat-pulldown',
    'BJ0Hz5L',
    '7vG5o25',
    'wide-grip-lat-pulldown',
    'single-arm-cable-row',
    'kettlebell-single-arm-row',
  ],
  CourseSlot.legs: [
    '7zdxRTl',
    'yn8yg1r',
    'hack-squat-machine',
    'reverse-lunge',
    'dumbbell-squat',
    'NNoHCEA',
    'qx4fgX7',
    'gFyFj9z',
    'kettlebell-goblet-squat',
    'kettlebell-reverse-lunge',
  ],
  CourseSlot.hips: [
    'nUwVh7b',
    'C5jncD2',
    'dumbbell-hip-thrust',
    'wQ2c4XD',
    'seated-leg-curl',
    'CqhoytW',
    'dumbbell-glute-bridge',
    'dumbbell-sumo-deadlift',
    'kettlebell-romanian-deadlift',
    'kettlebell-sumo-deadlift',
  ],
};

const Map<CourseSlot, List<String>> kCourseLater = {
  CourseSlot.push: [
    'spiderman-push-up',
    'decline-push-up',
    'A9qxk2F',
    't-push-up',
    '9WTm7dq',
    'single-leg-push-up',
    'typewriter-push-up',
    '7E06s6d',
    'rNG2pus',
    'staggered-push-up',
    'x6KpKpq',
  ],
  CourseSlot.pull: [
    'T2mxWqc',
    'neutral-grip-pull-up',
    'rNG5pul',
    'lBDjFxJ',
    'commando-pull-up',
    '72BC5Za',
    'l-sit-pull-up',
    'mExgrF9',
    'wide-row',
    'incline-row',
    'rNG7row',
    'towel-row',
    'banded-lat-pulldown',
    'banded-row',
    'vertical-row',
    'reverse-snow-angel',
    'prone-y-raise',
  ],
  CourseSlot.legs: [
    'skater-squat',
    'bulgarian-split-squat',
    'single-leg-box-squat',
    'pistol-squat',
    'beginner-shrimp-squat',
    'eccentric-pistol-squat',
    'cossack-squat',
    'intermediate-shrimp-squat',
    'assisted-pistol-squat',
    'shrimp-squat',
  ],
  CourseSlot.hips: [
    'lying-hamstring-walkout',
    'rNGaham',
    'bodyweight-single-leg-deadlift',
    'banded-nordic-curl-negative',
    'stability-ball-hamstring-curl',
    'nordic-curl',
    'banded-nordic-curl',
  ],
  CourseSlot.core: [
    'side-plank-leg-lift',
    'hollow-body-hold',
    'uWpxD4v',
    'plank-up-down',
    'QOA0FD0',
    'side-plank-rotation',
    'hollow-rock',
    'captains-chair-knee-raise',
  ],
};

const kNeedsHelper = {
  'EIeI8Vf', 'qXTaZnJ', '3TZduzM', 'zG0zs85', 'kTbSH9h', 'J6Dx1Mu', 'gfk9kD4', 'GrO65fd',
  'reverse-grip-bench-press', 's7HX1BY', 'W9pFVv1', 'Y7YcmIJ', 'barbell-lunge', 'barbell-reverse-lunge',
  'barbell-step-up', 'gGNQmVt',
};

const kSameMove = {
  'c8f5cSY', 'X6C6i5Y', '61GrD55', 'yg8Totb', '4dUn2iv', 'hl8DUh8', 'JsKq9so', 'v-bar-pushdown', '2NImIAG',
};

const kOddMoves = {
  '33AzZeV', 'VLYXo8S', 'XlZ4lAC', '1bQkKZK', 'uKyN64F', 'BbfB8Gb', 'cA9FuWG', 'Hj4FOCd', '7xeukSt',
  'kettlebell-farmer-carry', 'cable-pallof-hold', 'VBAWRPG', 'one-leg-stand', 'heel-to-toe-walk',
  'handgrip', 'swimming', 'flutter-kick', 'squat-pulse', '5VCj6iH', '6HiHHe0', 'MU9HnE7',
  'smith-upright-row', 'cable-upright-row', 'dumbbell-upright-row', 'upright-row',
};

const kOnlyWithoutWeights = {'self-resisted-curl', 'towel-biceps-curl', 'towel-twist'};

const kNeverMain = {'high-plank', 'bear-plank', 'inchworm', 'IpONWYv', 'kettlebell-side-bend'};

const kBendsBack = {
  'WW95auq', 's8nrDXF', 'EZeDVzO', 'fZFZ704', 'kettlebell-russian-twist', 'landmine-rotation', 'IpONWYv',
  'kettlebell-side-bend', 'sit-up', 'v-up', 'single-leg-v-up', 'windshield-wipers', 'TFqbd8t',
  'vertical-leg-crunch',
};

const kCompound = {
  'press', 'push-up', 'row', 'pull-up', 'squat', 'lunge', 'leg press', 'deadlift', 'hinge', 'bridge',
};

const kHeavyFirst = {'squat', 'deadlift', 'hinge', 'lunge'};

const kHipLifts = {'deadlift', 'hinge'};

const kSameKind = {'lunge': 'squat', 'leg press': 'squat', 'deadlift': 'hinge'};

const kStartSame = 0.7;
const kStartNear = 0.55;
const kStartOne = 0.4;
const kStartDays = 84;

const kRearRaises = {'v1qBec9', 'lying-rear-lateral-raise', 'cable-bent-over-rear-delt-raise'};

const kCourseTwins = {
  '6YUfHPL': 'bodyweight-sumo-squat',
  'glute-bridge': 'frog-pump',
  'knee-plank': 'dead-bug',
};

const kNoStandIn = {'side-lying-inner-thigh-raise', 'hip-adduction-machine', 'hBGWILP', 'scapular-push-up'};

const kCourseBalance = ['one-leg-stand', 'heel-to-toe-walk'];

const kWarmWhole = [
  ['marching', 'shadow-boxing'],
  ['shoulder-rolls', 'standing-knee-to-elbow'],
  ['bodyweight-good-morning', 'QChZi3x', 'standing-knee-to-elbow'],
];
const kWarmUpper = [
  ['shadow-boxing', 'marching'],
  ['shoulder-rolls'],
  ['standing-knee-to-elbow', 'bodyweight-good-morning'],
];
const kWarmLower = [
  ['marching', 'shadow-boxing'],
  ['bodyweight-good-morning'],
  ['QChZi3x', 'standing-knee-to-elbow'],
];

const kLaterLeast = 4;
const kTwinsFrom = 5;
const kRepsLeast = 5;
const kNearBest = 0.55;
const kNearReach = 0.75;
const kLiftUses = 30;
const kPlainUses = 10;
const kCoreUses = 20;
const kAllOpen = 30;
const kTwinLeast = 0.8;
const kTwinFar = 0.65;
const kTwinCore = 0.7;
const kWeightsMost = 3;
const kMoveMost = 1.1;
const kRungNear = 1.25;
const kExtraMost = 0.9;
const kWishLeast = 0.85;
const kFreeLifts = 2;
const kSkillFrom = 4;
const kFarFromBest = 0.3;

const Map<CourseSlot, List<String>> kCourseSeconds = {
  CourseSlot.push: [
    'staggered-push-up',
    'negative-push-up',
    'wide-push-up',
    'spiderman-push-up',
    'incline-push-up',
    't-push-up',
    'knee-push-up',
    '7E06s6d',
    'band-chest-fly',
    'wall-push-up',
  ],
  CourseSlot.pull: [
    'banded-lat-pulldown',
    'banded-row',
    'wide-row',
    'incline-row',
    'rNG7row',
    'towel-row',
    'vertical-row',
  ],
  CourseSlot.legs: [
    'bodyweight-step-up',
    'bodyweight-reverse-lunge',
    'deep-squat',
    'W31mMjd',
    'bodyweight-sumo-squat',
    'wall-sit',
    'bodyweight-forward-lunge',
    'banded-squat',
    'narrow-stance-squat',
    'cossack-squat',
    'squat-hold',
    'assisted-pistol-squat',
    'squat-calf-raise',
    '6YUfHPL',
    'chair-squat',
  ],
  CourseSlot.hips: [
    'banded-glute-bridge',
    'feet-elevated-glute-bridge',
    'glute-bridge-march',
    'banded-hip-thrust',
    'curtsy-lunge',
    'long-lever-glute-bridge',
    'single-leg-glute-bridge',
    'reverse-plank',
    'banded-lateral-walk',
    'squat-side-leg-lift',
    'u27Kcdz',
    'reverse-tabletop',
    'bodyweight-single-leg-deadlift',
    'glute-bridge-hold',
    'glute-bridge',
    'bodyweight-romanian-deadlift',
    'bodyweight-good-morning',
  ],
  CourseSlot.core: [
    'side-plank-hold',
    'plank-hip-dips',
    'plank-hold',
    'plank-shoulder-tap',
    'bicycle-crunch',
    'plank-leg-lift',
  ],
};

const kCourseBackFloor = ['reverse-snow-angel', 'prone-w-raise', 'prone-y-raise'];

const kCourseSpares = [
  'bird-dog',
  'dead-bug',
  'RqOtqD7',
  'side-plank-hold',
  'knee-side-plank',
  'glute-bridge',
  'side-lying-leg-raise',
  'clamshell',
  'superman',
  'prone-y-raise',
  'bJYHBIN',
  'bodyweight-reverse-lunge',
  'knee-push-up',
  'vertical-row',
];

enum CourseExtra { shoulders, calves, biceps, lowerback, triceps, upperback, sides, hips }

const kUpperExtras = [CourseExtra.shoulders, CourseExtra.biceps, CourseExtra.triceps, CourseExtra.upperback];
const kLowerExtras = [CourseExtra.calves, CourseExtra.lowerback, CourseExtra.sides, CourseExtra.hips];

const Map<CourseExtra, List<String>> kCourseExtras = {
  CourseExtra.shoulders: [
    'DsgkuIt',
    'machine-lateral-raise',
    'goJ6ezq',
    '3d7wHyd',
    '67n3r98',
    'single-arm-dumbbell-shoulder-press',
    'kettlebell-overhead-press',
    'A6wtbuL',
    'band-upright-row',
    'pike-push-up',
    'dolphin-push-up',
    'plank-shoulder-tap',
    'banded-overhead-pull-apart',
    'scapular-push-up',
    'wall-slide',
  ],
  CourseExtra.calves: [
    'ykUOVze',
    '1kB3Wmk',
    'ywaNfuh',
    'IeDEXTe',
    '0jp9Rlz',
    'bJYHBIN',
    'iPm26QU',
    'u5ESqzH',
    'band-calf-raise',
    'bent-knee-calf-raise',
  ],
  CourseExtra.biceps: [
    'NbVPDMW',
    '25GPyDY',
    'G08RZcQ',
    'slDvUAU',
    'machine-biceps-curl',
    'seated-dumbbell-curl',
    'HPlPoQA',
    'gvsWLQw',
    'band-biceps-curl',
    'towel-biceps-curl',
    'self-resisted-curl',
  ],
  CourseExtra.lowerback: [
    '8urJS9b',
    'superman',
    'swimmers',
    'superman-hold',
    'bird-dog',
    'bodyweight-good-morning',
    'bodyweight-romanian-deadlift',
    'prone-hip-extension',
  ],
  CourseExtra.triceps: [
    '3ZflifB',
    'Ser9eQp',
    'PdmaD0N',
    'rope-tricep-pushdown',
    'HEJ6DIX',
    'kettlebell-overhead-tricep-extension',
    'x6KpKpq',
    'RrLske5',
    'chair-dip',
    'floor-triceps-dip',
  ],
  CourseExtra.upperback: [
    'face-pull',
    'v1qBec9',
    'myfUsKf',
    'aqvSOQE',
    'cable-rear-delt-row',
    'banded-face-pull',
    'band-pull-apart',
    'band-reverse-fly',
    'prone-y-raise',
    'reverse-snow-angel',
    'prone-t-raise',
    'prone-w-raise',
    'prone-i-raise',
    'scapular-push-up',
    'shoulder-blade-squeeze',
  ],
  CourseExtra.sides: [
    'MvQPqVW',
    'pallof-press',
    'side-plank-hip-dip',
    'banded-woodchop',
    'XVDdcoj',
    'plank-hip-dips',
    'banded-pallof-press',
    'side-plank-rotation',
    'bicycle-crunch',
    'spiderman-plank',
    'cross-body-crunch',
    'knee-side-plank',
    'qaZVsGk',
    'standing-knee-to-elbow',
  ],
  CourseExtra.hips: [
    'clamshell',
    'standing-leg-kickback',
    'fire-hydrant',
    'standing-side-leg-lift',
    'donkey-kick',
  ],
};
