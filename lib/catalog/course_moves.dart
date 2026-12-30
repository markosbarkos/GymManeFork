enum CourseSlot { push, pull, legs, hips, core }

const kCourseRungs = 5;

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
    ['incline-row', 'rNG7row', 'towel-row', 'banded-row', 'vertical-row'],
    ['negative-pull-up', 'mExgrF9', 'wide-row', 'towel-row', 'banded-row', 'vertical-row'],
    ['lBDjFxJ', 'rNG5pul', 'mExgrF9', 'wide-row', 'towel-row', 'banded-row', 'vertical-row'],
    ['72BC5Za', 'mExgrF9', 'wide-row', 'towel-row', 'banded-row', 'vertical-row'],
  ],
  CourseSlot.legs: [
    ['assisted-squat'],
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

const Map<CourseSlot, List<String>> kCourseSeconds = {
  CourseSlot.push: [
    'SpYC0Kp',
    'WbNq5Xu',
    'EIeI8Vf',
    'neutral-grip-floor-press',
    'kettlebell-overhead-press',
    'staggered-push-up',
    'wide-push-up',
    'incline-push-up',
    'knee-push-up',
    'wall-push-up',
  ],
  CourseSlot.pull: [
    'RVwzP10',
    '7I6LNUG',
    'fUBheHs',
    'one-arm-dumbbell-row',
    'BJ0Hz5L',
    'eZyBC3j',
    'kettlebell-single-arm-row',
    'banded-lat-pulldown',
    'banded-row',
    'wide-row',
    'incline-row',
    'towel-row',
    'vertical-row',
  ],
  CourseSlot.legs: [
    '7zdxRTl',
    'yn8yg1r',
    'qXTaZnJ',
    'kettlebell-goblet-squat',
    'reverse-lunge',
    'bodyweight-step-up',
    'bodyweight-reverse-lunge',
    'bodyweight-sumo-squat',
    '6YUfHPL',
  ],
  CourseSlot.hips: [
    'nUwVh7b',
    'wQ2c4XD',
    'C5jncD2',
    'dumbbell-hip-thrust',
    'kettlebell-romanian-deadlift',
    'banded-glute-bridge',
    'feet-elevated-glute-bridge',
    'single-leg-glute-bridge',
    'glute-bridge-march',
    'glute-bridge',
  ],
};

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

enum CourseExtra { shoulders, calves, biceps, lowerback, triceps, upperback, sides }

const kUpperExtras = [CourseExtra.shoulders, CourseExtra.biceps, CourseExtra.triceps, CourseExtra.upperback];
const kLowerExtras = [CourseExtra.calves, CourseExtra.lowerback, CourseExtra.sides];

const Map<CourseExtra, List<String>> kCourseExtras = {
  CourseExtra.shoulders: [
    'DsgkuIt',
    'machine-lateral-raise',
    'goJ6ezq',
    '3d7wHyd',
    'band-upright-row',
    'pike-push-up',
    'dolphin-push-up',
    'wall-slide',
    'scapular-push-up',
  ],
  CourseExtra.calves: ['ykUOVze', '1kB3Wmk', '8ozhUIZ', '0jp9Rlz', 'bJYHBIN', 'bent-knee-calf-raise'],
  CourseExtra.biceps: [
    'NbVPDMW',
    '25GPyDY',
    'G08RZcQ',
    'slDvUAU',
    'machine-biceps-curl',
    'band-biceps-curl',
    'towel-biceps-curl',
    'self-resisted-curl',
  ],
  CourseExtra.lowerback: ['8urJS9b', 'superman', 'swimmers', 'superman-hold'],
  CourseExtra.triceps: [
    '3ZflifB',
    'Ser9eQp',
    'PdmaD0N',
    'kettlebell-overhead-tricep-extension',
    'RrLske5',
    'chair-dip',
    'floor-triceps-dip',
  ],
  CourseExtra.upperback: [
    'face-pull',
    'v1qBec9',
    'myfUsKf',
    'banded-face-pull',
    'band-pull-apart',
    'prone-y-raise',
    'reverse-snow-angel',
    'prone-t-raise',
  ],
  CourseExtra.sides: [
    'MvQPqVW',
    'side-plank-hip-dip',
    'banded-woodchop',
    'XVDdcoj',
    'cross-body-crunch',
    'knee-side-plank',
    'qaZVsGk',
  ],
};
