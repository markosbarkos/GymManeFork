import 'dart:io' show Platform;
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:intl/intl.dart';

import 'app_localizations.dart';
import 'app_localizations_en.dart';

export 'app_localizations.dart';

const voiceLocale = 'en';

final AppLocalizations t = AppLocalizationsEn();

final _grouped = NumberFormat.decimalPattern('en_US');

String groupedInt(int n) => _grouped.format(n);

String health(String text) => !kIsWeb && Platform.isIOS ? text.replaceAll('Health Connect', 'Apple Health') : text;

extension GymL10n on AppLocalizations {
  String finishHeadline({required int prs, required int streak, required bool goalHit}) {
    if (prs > 0) return finishHeadlinePr;
    if (goalHit) return finishHeadlineGoal;
    if (streak >= 3) return finishHeadlineStreak;
    return finishHeadlineDefault;
  }

  String finishBody({required int prs, required int streak, required bool goalHit}) {
    if (prs > 0) return finishBodyPr(prs);
    if (goalHit) return finishBodyGoal;
    if (streak >= 3) return finishBodyStreak(streak);
    return finishBodyDefault;
  }

  String templateBlurb(String id) => switch (id) {
        'fullbody' => tplFullbody,
        'ppl' => tplPpl,
        'arnold' => tplArnold,
        'upperlower' => tplUpperlower,
        'abcd' => tplAbcd,
        'abcde' => tplAbcde,
        'stronglifts' => tplStronglifts,
        'startingstrength' => tplStartingstrength,
        'rr' => tplRr,
        'calis-push' => tplCalisPush,
        'calis-pull' => tplCalisPull,
        'calis-squat' => tplCalisSquat,
        _ => tplHome,
      };

  String dotsLevelName(int level) => switch (level) {
        0 => dotsLevel0,
        1 => dotsLevel1,
        2 => dotsLevel2,
        3 => dotsLevel3,
        _ => dotsLevel4,
      };

  String activityHint(double v) => switch (v) {
        1.2 => actSedentaryHint,
        1.375 => actLightHint,
        1.725 => actActiveHint,
        _ => actModerateHint,
      };

  String activityKey(double v) => switch (v) {
        1.2 => 'Sedentary',
        1.375 => 'Light',
        1.725 => 'Active',
        _ => 'Moderate',
      };

  String activityName(String key) => switch (key) {
        'Sedentary' => actSedentary,
        'Light' => actLight,
        'Active' => actActive,
        _ => actModerate,
      };

  String family(String id) => switch (id) {
        'push' => familyPush,
        'pull' => familyPull,
        'legs' => familyLegs,
        _ => familyCore,
      };

  String muscle(String id) => switch (id) {
        'chest' => muscleChest,
        'back' => muscleBack,
        'lowerback' => muscleLowerBack,
        'shoulders' => muscleShoulders,
        'biceps' => muscleBiceps,
        'triceps' => muscleTriceps,
        'forearm' => muscleForearm,
        'trapezius' => muscleTrapezius,
        'abdomen' => muscleAbdomen,
        'obliques' => muscleObliques,
        'quads' => muscleQuads,
        'hamstrings' => muscleHamstrings,
        'glutes' => muscleGlutes,
        'calves' => muscleCalves,
        _ => id,
      };

  String poseName(String pose) => switch (pose) {
        'front' => poseFront,
        'side' => poseSide,
        _ => poseBack,
      };

  String placePresetName(String preset) => switch (preset) {
        'gym' => placeGym,
        'home' => placeHome,
        _ => placeOutdoors,
      };

  String photoInterval(int days) => days <= 0 ? photoEveryOff : photoEveryDays(days);

  String muscleGroupName(String key) => switch (key) {
        'Chest' => mgChest,
        'Back' => mgBack,
        'Legs' => mgLegs,
        'Shoulders' => mgShoulders,
        'Arms' => mgArms,
        'Core' => mgCore,
        _ => key,
      };

  String equipment(String id) => switch (id) {
        'Barbell' => equipBarbell,
        'Dumbbell' => equipDumbbell,
        'Cable' => equipCable,
        'Machine' => equipMachine,
        'Bodyweight' => equipBodyweight,
        'Weighted' => equipWeighted,
        'Band' => equipBand,
        'Kettlebell' => equipKettlebell,
        'Rings' => equipRings,
        'Other' => equipOther,
        _ => id.isEmpty ? equipOther : id,
      };

  String itemName(String id) => switch (id) {
        'mat' => itemMat,
        'chair' => itemChair,
        'pack' => itemPack,
        'band' => itemBand,
        'dumb' => itemDumb,
        'bar' => itemBar,
        'bigtable' => itemBigtable,
        'pbench' => itemPbench,
        'dip' => itemDip,
        'bench' => itemBench,
        'barbell' => itemBarbell,
        'cable' => itemCable,
        'pulldown' => itemPulldown,
        'legpress' => itemLegpress,
        'kettle' => itemKettle,
        'rope' => itemRope,
        'rings' => itemRings,
        'box' => itemBox,
        'ball' => itemBall,
        'vest' => itemVest,
        'plate' => itemPlate,
        'smith' => itemSmith,
        'legcurl' => itemLegcurl,
        'legext' => itemLegext,
        'rower' => itemRower,
        'ez' => itemEz,
        'treadmill' => itemTreadmill,
        'bike' => itemBike,
        'elliptical' => itemElliptical,
        'stairs' => itemStairs,
        'ski' => itemSki,
        'airbike' => itemAirbike,
        'climber' => itemClimber,
        'swimbench' => itemSwimbench,
        'chestpress' => itemChestpress,
        'shoulderpress' => itemShoulderpress,
        'pecdeck' => itemPecdeck,
        'hipmachine' => itemHipmachine,
        'calf' => itemCalf,
        'hack' => itemHack,
        'beltsquat' => itemBeltsquat,
        'kickback' => itemKickback,
        'backext' => itemBackext,
        'preacher' => itemPreacher,
        'assist' => itemAssist,
        'rowmachine' => itemRowmachine,
        'lateral' => itemLateral,
        'curlmachine' => itemCurlmachine,
        'trimachine' => itemTrimachine,
        'revhyper' => itemRevhyper,
        'kneechair' => itemKneechair,
        'tbar' => itemTbar,
        'trapbar' => itemTrapbar,
        'ropes' => itemRopes,
        'gripper' => itemGripper,
        'bicycle' => itemBicycle,
        'pool' => itemPool,
        _ => id,
      };

  String exerciseKind(String id) => switch (id) {
        'calisthenics' => kindCalisthenics,
        'cardio' => kindCardio,
        'stretch' => kindStretch,
        'sport' => kindSport,
        _ => kindStrength,
      };

  String difficulty(String id) => switch (id) {
        'Beginner' => diffBeginner,
        'Advanced' => diffAdvanced,
        _ => diffIntermediate,
      };

  String weekday(int w) =>
      capitalize(DateFormat.EEEE().format(DateTime(2024, 1, w)));

  String weekdayInline(int w) => DateFormat.EEEE().format(DateTime(2024, 1, w));

  String weekdayShort(int w) =>
      capitalize(DateFormat.E().format(DateTime(2024, 1, w)));

  String weekdayInitial(int w) =>
      DateFormat('').dateSymbols.NARROWWEEKDAYS[w % 7];

  String monthInitial(int m) =>
      DateFormat('').dateSymbols.NARROWMONTHS[m - 1];

  String monthShort(int m) =>
      capitalize(DateFormat.MMM().format(DateTime(2024, m)).replaceAll('.', ''));

  String monthInline(int m) => DateFormat.MMMM().format(DateTime(2024, m));

  String monthName(int m) =>
      capitalize(DateFormat.MMMM().format(DateTime(2024, m)));

  String monthYear(DateTime d) => capitalize(DateFormat.yMMMM().format(d));

  String fullDate(DateTime d) => '${weekday(d.weekday)}, ${shortDateYear(d)}';

  String longDate(DateTime d) => '${weekday(d.weekday)}, ${shortDate(d)}';

  String dayAhead(DateTime d, int days) => switch (days) {
        <= 0 => noteToday,
        1 => tomorrow,
        < 7 => weekday(d.weekday),
        _ => longDate(d),
      };

  String dayAheadInline(DateTime d, int days) => days < 2 ? dayAhead(d, days).toLowerCase() : dayAhead(d, days);

  String shortDate(DateTime d) => DateFormat.MMMd().format(d);

  String clockTime(DateTime d) => PlatformDispatcher.instance.alwaysUse24HourFormat
      ? DateFormat.Hm().format(d)
      : DateFormat.jm().format(d).replaceAll('\u202f', ' ');

  String hourTime(DateTime d) => PlatformDispatcher.instance.alwaysUse24HourFormat
      ? DateFormat.Hm().format(d)
      : DateFormat.j().format(d).replaceAll('\u202f', ' ');

  String shortDateYear(DateTime d) => DateFormat.yMMMd().format(d);

  String shortMonthYear(DateTime d) => DateFormat.yMMM().format(d);
}

String listOfMuscles(Iterable<String> ids) {
  final names = [for (final (i, id) in ids.indexed) i == 0 ? t.muscle(id) : t.muscle(id).toLowerCase()];
  return names.length < 2 ? names.join() : t.andLast(names.take(names.length - 1).join(', '), names.last);
}

String capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
