// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get save => 'SAVE';

  @override
  String get cancel => 'Cancel';

  @override
  String get done => 'DONE';

  @override
  String get set => 'Set';

  @override
  String get home => 'HOME';

  @override
  String get progress => 'PROGRESS';

  @override
  String get exercises => 'EXERCISES';

  @override
  String get settings => 'SETTINGS';

  @override
  String get today => 'TODAY';

  @override
  String get thisWeek => 'THIS WEEK';

  @override
  String get recommended => 'RECOMMENDED';

  @override
  String get goal => 'GOAL';

  @override
  String get volume => 'VOLUME';

  @override
  String get setsToday => 'SETS TODAY';

  @override
  String get prs => 'PRs';

  @override
  String get todaysRoutine => 'TODAY’S WORKOUT';

  @override
  String get startWorkout => 'START WORKOUT';

  @override
  String get routines => 'CUSTOM WORKOUTS';

  @override
  String get tools => 'TOOLS';

  @override
  String get firstSessionHint => 'Pick your muscles and start your first workout';

  @override
  String exerciseCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n exercises', one: '$n exercise');
    return '$_temp0';
  }

  @override
  String get pushDay => 'PUSH DAY';

  @override
  String get pullDay => 'PULL DAY';

  @override
  String get legDay => 'LEG DAY';

  @override
  String get pushFocus => 'Chest · Shoulders · Triceps';

  @override
  String get pullFocus => 'Back · Biceps · Traps';

  @override
  String get legFocus => 'Quads · Hamstrings · Glutes';

  @override
  String get train => 'TRAIN';

  @override
  String get tapMuscles => 'Tap what you want to train';

  @override
  String get continueBtn => 'CONTINUE';

  @override
  String get searchAllExercises => 'Search any exercise…';

  @override
  String get inProgress => 'IN PROGRESS';

  @override
  String get paused => 'PAUSED';

  @override
  String get last => 'LAST';

  @override
  String get rest => 'REST';

  @override
  String get skip => 'SKIP';

  @override
  String get addSet => '+ ADD SET';

  @override
  String get finishSession => 'FINISH SESSION';

  @override
  String get setDone => 'SET DONE';

  @override
  String get nextExercise => 'NEXT EXERCISE';

  @override
  String get dropExerciseAction => 'Drop exercise';

  @override
  String get restOff => 'Off';

  @override
  String get miniRest => 'Rest-pause and cluster rest';

  @override
  String get gymPass => 'Gym pass';

  @override
  String get gymPassEmpty => 'Get in without the card';

  @override
  String get gymPassAdd => 'Add pass';

  @override
  String get gymPassScan => 'Take a photo of the code';

  @override
  String get gymPassScanHint => 'With your phone’s camera';

  @override
  String get gymPassPhoto => 'From a photo or screenshot';

  @override
  String get gymPassPhotoHint => 'For example, a screenshot from your gym’s app';

  @override
  String get gymPassType => 'Type the number';

  @override
  String get gymPassTypeHint => 'For barcodes: the number printed under it';

  @override
  String get gymPassNotFound => 'No QR code in that picture. Try a sharper one or type the number.';

  @override
  String get gymPassName => 'Gym name';

  @override
  String get gymPassDefaultName => 'My gym';

  @override
  String get gymPassCode => 'Code';

  @override
  String get gymPassFormat => 'Code type';

  @override
  String get gymPassInvalid => 'That number doesn’t fit this code type';

  @override
  String get gymPassShowHint => 'Hold it to the reader';

  @override
  String get gymPassDeleted => 'Pass deleted';

  @override
  String get gymPassEdit => 'Edit pass';

  @override
  String get gymPassShow => 'Show at the door';

  @override
  String get gymPassPrivate => 'Only on your phone';

  @override
  String get gymPassColor => 'Colour';

  @override
  String get gymPassRescan => 'Read the code again';

  @override
  String get gymPassReading => 'Reading the code…';

  @override
  String get gymPassMember => 'Member';

  @override
  String get bodyweightNoteHint => 'Note (optional)';

  @override
  String exerciseUnitSwitch(String unit) {
    return 'Use $unit for this exercise';
  }

  @override
  String get setCol => '#';

  @override
  String get repsCol => 'REPS';

  @override
  String weightCol(String unit) {
    return 'WEIGHT ($unit)';
  }

  @override
  String get repsTitle => 'REPS';

  @override
  String weightTitle(String unit) {
    return 'WEIGHT ($unit)';
  }

  @override
  String get sessionComplete => 'WORKOUT LOGGED';

  @override
  String get finishHeadlinePr => 'New personal record';

  @override
  String get finishHeadlineGoal => 'Weekly goal reached';

  @override
  String get finishHeadlineStreak => 'Streak alive';

  @override
  String get finishHeadlineDefault => 'Another one in the bank';

  @override
  String finishBodyPr(int prs) {
    String _temp0 = intl.Intl.pluralLogic(
      prs,
      locale: localeName,
      other: '$prs exercises',
      one: 'an exercise',
    );
    return 'You lifted more than ever on $_temp0. It is in your records now.';
  }

  @override
  String get finishBodyGoal => 'You hit the sessions you set out to do this week.';

  @override
  String finishBodyStreak(int streak) {
    return '$streak days in a row. The hard part is not stopping.';
  }

  @override
  String get finishBodyDefault => 'Logged and counted. Consistency is what moves the numbers.';

  @override
  String get vsLastTime => 'VS LAST TIME';

  @override
  String get firstTime => 'First time logged';

  @override
  String prCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n new records',
      one: '$n new record',
    );
    return '$_temp0';
  }

  @override
  String get duration => 'DURATION';

  @override
  String get setsCaps => 'SETS';

  @override
  String get decrease => 'Decrease';

  @override
  String get increase => 'Increase';

  @override
  String markSet(int n) {
    return 'Mark set $n as done';
  }

  @override
  String get pauseWorkout => 'Pause workout';

  @override
  String get resumeWorkout => 'Resume workout';

  @override
  String get discardTitle => 'Discard workout?';

  @override
  String get discardBody => 'Your sets from this session will be lost.';

  @override
  String get keepTraining => 'Keep training';

  @override
  String get discard => 'Discard';

  @override
  String get notifRestChannel => 'Rest timer';

  @override
  String get notifRestChannelWhy => 'Tells you when your rest between sets is over';

  @override
  String get notifAlertChannel => 'Rest timer (alert)';

  @override
  String get notifAlertChannelWhy => 'Shows a banner the moment your rest is over';

  @override
  String get restOverTitle => 'Rest over';

  @override
  String get restOverBody => 'Back to it, next set is waiting.';

  @override
  String get allTimeSets => 'SETS';

  @override
  String get consistency => 'CONSISTENCY';

  @override
  String sessionsLogged(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sessions logged',
      one: '$n session logged',
    );
    return '$_temp0';
  }

  @override
  String streakDays(int n) {
    return '$n-day streak';
  }

  @override
  String get bodyweight => 'BODYWEIGHT';

  @override
  String get logBodyweight => 'LOG BODYWEIGHT';

  @override
  String get trackWeight => 'Track your weight over time';

  @override
  String get bodyMap => 'Body Map';

  @override
  String get days7 => '7D';

  @override
  String get days30 => '30D';

  @override
  String get days90 => '90D';

  @override
  String get days365 => '1Y';

  @override
  String get daysAll => 'All';

  @override
  String get weeklyAvgTitle => 'Weekly average';

  @override
  String weekOfDate(String date) {
    return 'Week of $date';
  }

  @override
  String weightChangeRange(String change) {
    return '$change in this period';
  }

  @override
  String get heatLow => 'Untouched';

  @override
  String get heatHigh => 'Full volume';

  @override
  String get muscleMapEmpty => 'Log a workout to light up your body';

  @override
  String get personalRecords => 'PERSONAL RECORDS';

  @override
  String oneRmEst(String w) {
    return '1RM est. $w';
  }

  @override
  String get restDayShort => 'Rest day';

  @override
  String get restDay => 'Rest day, nothing logged.';

  @override
  String get delete => 'Delete';

  @override
  String get deleteEntry => 'Delete this entry?';

  @override
  String deleteEntryBody(String name) {
    return '\"$name\" will be removed from this day, and from your records and charts.';
  }

  @override
  String get bodyweightHistory => 'HISTORY';

  @override
  String get exercisesCaps => 'EXERCISES';

  @override
  String get timeCaps => 'TIME';

  @override
  String libraryCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n exercises in your library',
      one: '$n exercise in your library',
    );
    return '$_temp0';
  }

  @override
  String get searchExercises => 'Search exercises';

  @override
  String get muscleFilter => 'MUSCLE';

  @override
  String get levelFilter => 'LEVEL';

  @override
  String get kindLabel => 'TYPE';

  @override
  String get kindStrength => 'Strength';

  @override
  String get kindCalisthenics => 'Calisthenics';

  @override
  String get kindCardio => 'Cardio';

  @override
  String get kindStretch => 'Stretching';

  @override
  String get newExercise => 'NEW EXERCISE';

  @override
  String get exerciseName => 'Exercise name';

  @override
  String get equipmentLabel => 'EQUIPMENT';

  @override
  String get addExercise => 'ADD EXERCISE';

  @override
  String get advanced => 'ADVANCED';

  @override
  String get demoMedia => 'DEMO';

  @override
  String get addMedia => 'Add media';

  @override
  String get mediaHint => 'Image, GIF or video';

  @override
  String get changeMedia => 'Change';

  @override
  String get videoSelected => 'Video selected';

  @override
  String get favouritesOnly => 'Favourites';

  @override
  String get noFavouritesYet => 'No favourites yet';

  @override
  String get noFavouritesHint => 'Tap the star on an exercise to keep it here.';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get quickAddAmount => 'How much you had';

  @override
  String get homeCardsTitle => 'Home cards';

  @override
  String get homeCardFocus => 'Suggest a workout';

  @override
  String get homeCardSteps => 'Steps';

  @override
  String get homeCardWeek => 'This week';

  @override
  String get homeCardRoutines => 'Custom workouts';

  @override
  String get homeCardRecommended => 'Suggested';

  @override
  String get textSizeSetting => 'Text size';

  @override
  String get textSizeSmall => 'Small';

  @override
  String get textSizeNormal => 'Normal';

  @override
  String get textSizeLarge => 'Large';

  @override
  String get textSizeHint => 'On top of your phone’s text size';

  @override
  String get calmMotionSetting => 'Reduce motion';

  @override
  String get calmMotionHint => 'Screens appear without sliding in';

  @override
  String get dishArchive => 'Archive';

  @override
  String get dishUnarchive => 'Restore';

  @override
  String get dishArchivedToast => 'Dish archived';

  @override
  String get filterShowLabel => 'Show';

  @override
  String get noExercisesFound => 'No exercises found';

  @override
  String get noExercisesHint => 'Try a different search or clear your filters.';

  @override
  String get personalRecord => 'PERSONAL RECORD';

  @override
  String get history => 'HISTORY';

  @override
  String get noHistory => 'No workouts with it yet';

  @override
  String get notes => 'NOTES';

  @override
  String get notePlaceholder => 'Cues, setup, how it felt…';

  @override
  String notHere(String gear, String place) {
    return 'No $gear at $place';
  }

  @override
  String get notHereWhy => 'Swap it for something you can actually load today.';

  @override
  String get altHere => 'WHAT YOU CAN DO HERE';

  @override
  String get places => 'MY PLACES';

  @override
  String get placeAll => 'Anywhere';

  @override
  String get placeNew => 'New place';

  @override
  String get placeNamePlaceholder => 'Home, gym, the park…';

  @override
  String get placeGearLabel => 'WHAT IS THERE';

  @override
  String placeExercises(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n exercises', one: '1 exercise');
    return '$_temp0 here';
  }

  @override
  String get placeEmptyTitle => 'Train wherever you are';

  @override
  String get placeEmptyBody => 'Pick one to start, edit it later.';

  @override
  String get placeDeleteTitle => 'Delete place';

  @override
  String get placeDeleteBody => 'Only the place goes. Your exercises and sessions stay.';

  @override
  String get placeGym => 'Gym';

  @override
  String get placeHome => 'Home';

  @override
  String get placeOutdoors => 'Outdoors';

  @override
  String get placeFilterLabel => 'PLACE';

  @override
  String get noGearOnly => 'No kit';

  @override
  String placeActive(String name) {
    return 'Training at $name';
  }

  @override
  String noteCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n notes',
      one: '1 note',
      zero: 'No notes',
    );
    return '$_temp0';
  }

  @override
  String get newNote => 'New note';

  @override
  String get editNote => 'Edit note';

  @override
  String get addNote => 'ADD NOTE';

  @override
  String get noteNoneForExercise => 'No notes yet';

  @override
  String get noteRemoveMedia => 'Remove attachment';

  @override
  String get deleteNoteTitle => 'Delete note';

  @override
  String get deleteNoteBody => 'The note and anything attached to it go for good.';

  @override
  String get noteToday => 'Today';

  @override
  String get noteYesterday => 'Yesterday';

  @override
  String get notePrevMonth => 'Previous month';

  @override
  String get noteNextMonth => 'Next month';

  @override
  String get measureBodyfat => 'Body fat';

  @override
  String get timeline => 'TIMELINE';

  @override
  String get timelineHint => 'Same pose, same spot, same light';

  @override
  String get timelineEmptyTitle => 'Your first photo starts the clock';

  @override
  String photoCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n photos',
      one: '1 photo',
      zero: 'No photos',
    );
    return '$_temp0';
  }

  @override
  String get poseFront => 'Front';

  @override
  String get poseSide => 'Side';

  @override
  String get poseBack => 'Back';

  @override
  String get photoEvery => 'REMIND ME';

  @override
  String photoEveryDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'Every $n days', one: 'Every day');
    return '$_temp0';
  }

  @override
  String get photoEveryOff => 'Never';

  @override
  String get timelineEvery => 'GROUP EVERY';

  @override
  String get custom => 'Custom';

  @override
  String photoNextIn(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Next photo in $n days',
      one: 'Next photo tomorrow',
    );
    return '$_temp0';
  }

  @override
  String get photoDueNow => 'Photo due: grab it today';

  @override
  String get addTodayPhotos => 'ADD TODAY’S PHOTOS';

  @override
  String posePhoto(String pose) {
    return '$pose photo';
  }

  @override
  String get compare => 'COMPARE';

  @override
  String get compareNeedTwo => 'Your next photo makes the before and after';

  @override
  String dayNumber(int n) {
    return 'Day $n';
  }

  @override
  String daysApart(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days apart',
      one: '1 day apart',
      zero: 'Same day',
    );
    return '$_temp0';
  }

  @override
  String get deleteEntryTitle => 'Delete this day';

  @override
  String get deleteDayBody => 'Its photos go with it, for good.';

  @override
  String get timelinePhotos => 'Photos';

  @override
  String get timelineBody => 'Muscle map';

  @override
  String get timelineBodyEmpty => 'Log a workout to start your muscle map';

  @override
  String get timelineBodyHint => 'Built from your own sets, nothing to upload.';

  @override
  String timelineWindow(String from, String to) {
    return '$from – $to';
  }

  @override
  String sessionCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sessions',
      one: '1 session',
      zero: 'No sessions',
    );
    return '$_temp0';
  }

  @override
  String get notifPhotoChannel => 'Progress photos';

  @override
  String get notifPhotoChannelWhy => 'A nudge when your next progress photo is due.';

  @override
  String get notifPhotoTitle => 'Time for your progress photo';

  @override
  String notifPhotoBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n days', one: '1 day');
    return '$_temp0 since the last one. Same pose, same light.';
  }

  @override
  String get share => 'SHARE';

  @override
  String get sharePick => 'What do you want to show?';

  @override
  String get shareStreak => 'Streak and consistency';

  @override
  String get shareBody => 'Muscles worked';

  @override
  String get shareCompare => 'Before and after';

  @override
  String get shareFailed => 'The card could not be built';

  @override
  String get shareWeekOf => 'LAST 7 DAYS';

  @override
  String get shareStreakLabel => 'DAY STREAK';

  @override
  String get shareSessionsLabel => 'SESSIONS';

  @override
  String get shareVolumeLabel => 'VOLUME';

  @override
  String get restForExercise => 'REST FOR THIS EXERCISE';

  @override
  String get restUsingDefault => 'Using your default';

  @override
  String get restCustom => 'Only for this one';

  @override
  String get setType => 'SET TYPE';

  @override
  String get setTypeNormal => 'Working';

  @override
  String get setTypeWarmup => 'Warm-up';

  @override
  String get setTypeDrop => 'Drop set';

  @override
  String get setTypeFailure => 'To failure';

  @override
  String get addWarmup => 'WARM-UP';

  @override
  String platesPerSide(String plates) {
    return 'Per side: $plates';
  }

  @override
  String get howTo => 'HOW TO';

  @override
  String get similar => 'SIMILAR';

  @override
  String get primaryLabel => 'PRIMARY';

  @override
  String get secondaryLabel => 'SECONDARY';

  @override
  String get none => 'None';

  @override
  String setCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n sets', one: '$n set');
    return '$_temp0';
  }

  @override
  String volumeSuffix(String v) {
    return '$v volume';
  }

  @override
  String get weeklyPlan => 'WEEKLY PLAN';

  @override
  String get yourRoutines => 'YOUR WORKOUTS';

  @override
  String get routineName => 'Workout name';

  @override
  String get schedule => 'SCHEDULE';

  @override
  String get addFromList => 'Add exercises from the list below.';

  @override
  String get addExercises => 'Add exercises';

  @override
  String get deleteRoutine => 'Delete this workout?';

  @override
  String exercisesWithCount(int n) {
    return 'EXERCISES · $n';
  }

  @override
  String setDay(String day) {
    return 'SET $day';
  }

  @override
  String get newRoutineName => 'New workout';

  @override
  String reorderHandle(String name) {
    return 'Reorder $name';
  }

  @override
  String get removeFromRoutine => 'Remove from workout';

  @override
  String get dropExercise => 'Drop this exercise?';

  @override
  String dropExerciseBody(String name) {
    return '\"$name\" leaves this workout. Nothing logged is lost.';
  }

  @override
  String get drop => 'Drop';

  @override
  String get resetData => 'Delete all my data';

  @override
  String get resetTitle => 'Delete everything?';

  @override
  String get resetBody =>
      'Your history, records, workouts, notes and profile. This cannot be undone: export a backup first if you might want it.';

  @override
  String get resetConfirm => 'Delete everything';

  @override
  String get resetDone => 'All data deleted';

  @override
  String get support => 'SUPPORT';

  @override
  String get buyCoffee => 'Buy me a coffee';

  @override
  String get cantOpenLink => 'Couldn’t open the link';

  @override
  String get theme => 'Theme';

  @override
  String get darkTheme => 'Dark';

  @override
  String get lightTheme => 'Light';

  @override
  String get amoledTheme => 'AMOLED black';

  @override
  String get editDuration => 'Workout length';

  @override
  String get sessionName => 'Workout name';

  @override
  String get nameWorkout => 'Name it';

  @override
  String get sessionNameHint => 'e.g. Legs, Push, Full body';

  @override
  String get secondaryPickHint => 'Tap the other muscles this exercise works.';

  @override
  String get unitsLabel => 'Units';

  @override
  String get restTimer => 'Rest timer';

  @override
  String get alarmBlockedTitle => 'Notifications are off';

  @override
  String get alarmBlockedBody => 'The rest alarm won’t go off with the screen locked';

  @override
  String get alarmBlockedAction => 'TURN ON';

  @override
  String get alarmSound => 'Rest alarm sound';

  @override
  String get alarmDefaultName => 'Default';

  @override
  String get alarmSoundHint => 'Use your own, up to 15 seconds';

  @override
  String get alarmChoose => 'Choose a sound…';

  @override
  String get alarmPreview => 'Play current sound';

  @override
  String get alarmReset => 'Reset to default';

  @override
  String get alarmTooLong => 'That sound is longer than 15 seconds';

  @override
  String get alarmInvalid => 'Couldn’t read that audio file';

  @override
  String alarmChanged(String name) {
    return 'Alarm sound set to \"$name\"';
  }

  @override
  String get alarmChangedDefault => 'Back to the default sound';

  @override
  String get background => 'Background';

  @override
  String get bgNone => 'None';

  @override
  String get bgDots => 'Dots';

  @override
  String get bgGrid => 'Grid';

  @override
  String get exportCsv => 'Export workouts (CSV)';

  @override
  String get exportBackup => 'Export backup (ZIP)';

  @override
  String get importBackup => 'Import backup';

  @override
  String get importHint =>
      'Pick a GymMane backup (.zip or .json). It replaces everything you have now, photos included.';

  @override
  String get import => 'Import';

  @override
  String get chooseFile => 'Choose file';

  @override
  String get importFromApp => 'Import from another app';

  @override
  String get importUnknownFormat => 'That file needs date, exercise, reps and weight columns';

  @override
  String get importZipNoWeights => 'That zip has no weight file in it';

  @override
  String importWeights(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Imported $n weigh-ins',
      one: 'Imported $n weigh-in',
    );
    return '$_temp0';
  }

  @override
  String get importReadFailed => 'Couldn’t read that file';

  @override
  String get importUnitTitle => 'Which unit is that file in?';

  @override
  String get importUnitBody => 'This export doesn’t say which unit the weights are in.';

  @override
  String get importNothing => 'Nothing new to import';

  @override
  String importDone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Imported $n sessions',
      one: 'Imported $n session',
    );
    return '$_temp0';
  }

  @override
  String get aboutGymmane => 'About GymMane';

  @override
  String get yourProfile => 'YOUR PROFILE';

  @override
  String get autofills => 'For your calories and protein';

  @override
  String get nameLabel => 'NAME';

  @override
  String get sexLabel => 'SEX';

  @override
  String get macroProtein => 'PROTEIN';

  @override
  String get macroCarbs => 'CARBS';

  @override
  String get macroFat => 'FAT';

  @override
  String get male => 'Male';

  @override
  String get female => 'Female';

  @override
  String get ageLabel => 'AGE';

  @override
  String get birthDate => 'Date of birth';

  @override
  String get heightLabel => 'HEIGHT';

  @override
  String get weightLabel => 'WEIGHT';

  @override
  String get weeklyGoal => 'WEEKLY GOAL';

  @override
  String get activityLabel => 'ACTIVITY';

  @override
  String get addPhoto => 'Add a photo';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get chooseGallery => 'Choose from gallery';

  @override
  String get backupImported => 'Backup imported';

  @override
  String get backupFailed => 'Couldn’t read that backup';

  @override
  String get nothingToExport => 'Nothing to export yet: log a session first';

  @override
  String get result => 'RESULT';

  @override
  String get neck => 'NECK';

  @override
  String get waist => 'WAIST';

  @override
  String get hip => 'HIP (for women)';

  @override
  String get targetWeight => 'TARGET WEIGHT';

  @override
  String get barWeight => 'BAR WEIGHT';

  @override
  String get perSide => 'PER SIDE';

  @override
  String get actSedentary => 'Sedentary';

  @override
  String get actLight => 'Light';

  @override
  String get actActive => 'Active';

  @override
  String get actModerate => 'Moderate';

  @override
  String get actSedentaryHint => 'Desk job and little or no training';

  @override
  String get actLightHint => 'You train 1 or 2 days a week';

  @override
  String get actModerateHint => 'You train 3 to 5 days a week';

  @override
  String get actActiveHint => 'You train 6 or 7 days a week or have a physical job';

  @override
  String activityFromWorkouts(String level) {
    return 'Your workouts say: $level';
  }

  @override
  String get activityUse => 'Use';

  @override
  String get muscleChest => 'Chest';

  @override
  String get muscleBack => 'Back';

  @override
  String get muscleLowerBack => 'Lower back';

  @override
  String get muscleShoulders => 'Shoulders';

  @override
  String get muscleBiceps => 'Biceps';

  @override
  String get muscleTriceps => 'Triceps';

  @override
  String get muscleForearm => 'Forearm';

  @override
  String get muscleTrapezius => 'Trapezius';

  @override
  String get muscleAbdomen => 'Abdomen';

  @override
  String get muscleObliques => 'Obliques';

  @override
  String get muscleQuads => 'Quads';

  @override
  String get muscleHamstrings => 'Hamstrings';

  @override
  String get muscleGlutes => 'Glutes';

  @override
  String get muscleCalves => 'Calves';

  @override
  String get mgChest => 'Chest';

  @override
  String get mgBack => 'Back';

  @override
  String get mgLegs => 'Legs';

  @override
  String get mgShoulders => 'Shoulders';

  @override
  String get mgArms => 'Arms';

  @override
  String get mgCore => 'Core';

  @override
  String get equipBarbell => 'Barbell';

  @override
  String get equipDumbbell => 'Dumbbell';

  @override
  String get equipCable => 'Cable';

  @override
  String get equipMachine => 'Machine';

  @override
  String get equipBodyweight => 'Bodyweight';

  @override
  String get equipWeighted => 'Weighted';

  @override
  String get equipBand => 'Band';

  @override
  String get equipKettlebell => 'Kettlebell';

  @override
  String get equipRings => 'Rings';

  @override
  String get equipOther => 'Other';

  @override
  String get diffBeginner => 'Beginner';

  @override
  String get diffAdvanced => 'Advanced';

  @override
  String get diffIntermediate => 'Intermediate';

  @override
  String get about => 'ABOUT';

  @override
  String version(String v) {
    return 'Version $v';
  }

  @override
  String daysUnit(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'days', one: 'day');
    return '$_temp0';
  }

  @override
  String get reset => 'RESET';

  @override
  String perWeek(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sessions a week',
      one: '$n session a week',
    );
    return '$_temp0';
  }

  @override
  String get next => 'NEXT';

  @override
  String get back => 'BACK';

  @override
  String get skip2 => 'Skip';

  @override
  String get sourceCode => 'SOURCE CODE';

  @override
  String get suggested => 'SUGGESTED';

  @override
  String get results => 'RESULTS';

  @override
  String get noMatches => 'No exercise matches that search.';

  @override
  String get editEntry => 'Edit';

  @override
  String get removeSet => 'Remove set';

  @override
  String get continueWorkout => 'CONTINUE';

  @override
  String get continueWorkoutBody => 'It opens again with its sets ticked and keeps its day.';

  @override
  String get repsOnly => 'Reps only';

  @override
  String get repsOnlyHint => 'Log this exercise without weight.';

  @override
  String get eachSide => 'Each side';

  @override
  String get eachSideHint => 'The timer runs once per side.';

  @override
  String get useDefaultArt => 'Back to the default art';

  @override
  String get focusCard => 'Today’s focus';

  @override
  String get keepScreenOn => 'Keep the screen on';

  @override
  String get hrStrapSetting => 'Heart rate monitor';

  @override
  String get hrStrapHint => 'A strap, band or watch over Bluetooth';

  @override
  String get hrStrapConnect => 'Connect';

  @override
  String get hrStrapForgetTitle => 'Forget this monitor?';

  @override
  String get hrStrapForgetBody => 'GymMane will stop reading its heart rate during workouts.';

  @override
  String get hrStrapForget => 'Forget';

  @override
  String get liveChannel => 'Ongoing workout';

  @override
  String get liveChannelWhy => 'Shows the current exercise, set and rest timer while you train';

  @override
  String get placePlates => 'Plates and bar';

  @override
  String get platesAll => 'Everything available';

  @override
  String platesOwned(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n sizes', one: '$n size');
    return '$_temp0';
  }

  @override
  String get platePairs => 'PAIRS';

  @override
  String get autoWarmup => 'Start with warm-up sets';

  @override
  String get autoWarmupHint => 'Adds the ramp-up sets when the workout opens.';

  @override
  String get trainReminder => 'Training reminder';

  @override
  String get trainReminderHint => 'Only on your planned days';

  @override
  String get reminderFree => 'When your free time starts';

  @override
  String get reminderOwn => 'For your own workouts. Your course uses your free times.';

  @override
  String get reminderExactTime => 'Exact time';

  @override
  String get toastSoundSetting => 'Message sound';

  @override
  String get notifTrainChannel => 'Training reminder';

  @override
  String get notifTrainChannelWhy => 'A nudge to train on the days you planned.';

  @override
  String get notifTrainTitle => 'Time to train';

  @override
  String get notifTrainBody => 'Your workout is waiting.';

  @override
  String get planIntro => 'Build me a training routine using only the exercises in this list.';

  @override
  String get planFormat => 'Answer with JSON only, in this shape:';

  @override
  String get planNothing => 'No exercise in that file matched your library';

  @override
  String get routineGroup => 'Group';

  @override
  String get newGroup => 'New group';

  @override
  String get noGroup => 'No group';

  @override
  String get groupNameHint => 'Push / Pull / Legs, 5×5…';

  @override
  String get filters => 'Filters';

  @override
  String get nextTime => 'NEXT';

  @override
  String get nextHold => 'same weight until you hit every rep';

  @override
  String get bgPhoto => 'Your photo';

  @override
  String get bgPhotoPick => 'Choose a photo';

  @override
  String get bgPhotoChange => 'Change photo';

  @override
  String get bgPhotoRemove => 'Remove photo';

  @override
  String get bgDim => 'HOW DARK';

  @override
  String get dimSoft => 'Soft';

  @override
  String get dimMedium => 'Medium';

  @override
  String get dimStrong => 'Strong';

  @override
  String get bgPhotoHint => 'Dimmed so the app stays readable';

  @override
  String get reminderSmart => 'Smart';

  @override
  String get reminderFixed => 'Fixed time';

  @override
  String get reminderSmartHint => 'Follows the days and time you usually train';

  @override
  String get reminderSmartEmpty => 'Log a few more workouts first';

  @override
  String habitFocus(String day) {
    return 'What you usually train on $day';
  }

  @override
  String get duplicateRoutine => 'Duplicate workout';

  @override
  String copySuffix(String name) {
    return '$name (copy)';
  }

  @override
  String get saveAsRoutine => 'SAVE AS A WORKOUT';

  @override
  String get savedAsRoutine => 'Saved in Custom workouts';

  @override
  String get templates => 'Ready-made plans';

  @override
  String get templatesHint => 'Classic programmes. Change anything after.';

  @override
  String templateAdded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n workouts added',
      one: '$n workout added',
    );
    return '$_temp0';
  }

  @override
  String get templateWeekKept => 'Your week stays as it is.';

  @override
  String get tplFullbody =>
      'Three days a week, the whole body, with a barbell. Let someone show you the lifts first.';

  @override
  String get tplPpl => 'Push, pull and legs, three days a week. For people who already train.';

  @override
  String get tplArnold => 'Six days a week. Only for very fit people.';

  @override
  String get tplUpperlower => 'Upper and lower body, four days a week. For people who already train.';

  @override
  String get tplStronglifts =>
      'Three days a week, five sets of five with a barbell. It gets heavier when you finish every set.';

  @override
  String get tplStartingstrength =>
      'Three short days a week with a barbell. It gets heavier when you finish every set.';

  @override
  String get tplHome => 'The one to start with. You need the floor and a bar to hang from.';

  @override
  String dayCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n days', one: '$n day');
    return '$_temp0';
  }

  @override
  String get logRpe => 'Log effort (RPE)';

  @override
  String get rpeHint => '10 is nothing left, 8 is two reps left.';

  @override
  String get superset => 'Superset';

  @override
  String get supersetLink => 'Chain with the next one';

  @override
  String get supersetUnlink => 'Unchain from the next one';

  @override
  String get supersetHint => 'No rest between them';

  @override
  String get jumpSet => 'Jump set';

  @override
  String get jumpSetHint => 'Rest between them too';

  @override
  String get jumpSetLink => 'Make it a jump set';

  @override
  String aiMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n names were not in your library',
      one: '1 name was not in your library',
    );
    return '$_temp0';
  }

  @override
  String get importApps => 'Which apps it reads';

  @override
  String get importOtherCsv => 'Any other CSV with date, exercise, reps and weight';

  @override
  String get importAppsHint => 'Adds your workouts. Nothing is replaced or repeated.';

  @override
  String get yearBestMonth => 'Best month';

  @override
  String get yearMonths => 'months';

  @override
  String get profile => 'Profile';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get pickBadge => 'Badge';

  @override
  String get statWorkouts => 'Workouts';

  @override
  String get statTrained => 'Trained';

  @override
  String get statSets => 'Sets';

  @override
  String get statLifted => 'Lifted';

  @override
  String get unitHours => 'h';

  @override
  String get unitDays => 'days';

  @override
  String get snapshots => 'Photos';

  @override
  String get snapNow => 'Take one';

  @override
  String get photosCard => 'Your photos';

  @override
  String get handleLabel => 'Username';

  @override
  String get setupTitle => 'Get started';

  @override
  String get setupWorkout => 'Do your first workout';

  @override
  String get setupWeight => 'Add your weight';

  @override
  String get setupPhoto => 'Take your first photo';

  @override
  String get progressTitle => 'Progress';

  @override
  String get heatToneTitle => 'Heat colour';

  @override
  String get thisWeekTitle => 'This week';

  @override
  String get momentsEmptyTitle => 'Nothing here yet';

  @override
  String get deletePhotoTitle => 'Delete this photo?';

  @override
  String get deletePhotoBody => 'It goes for good.';

  @override
  String badgeName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'gold': 'Gold',
      'blue': 'Blue',
      'green': 'Green',
      'other': 'Badge',
    });
    return '$_temp0';
  }

  @override
  String memberSince(String date) {
    return 'Since $date';
  }

  @override
  String heightCm(int n) {
    return '$n cm';
  }

  @override
  String heatToneName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'ember': 'Ember',
      'green': 'Green',
      'blue': 'Blue',
      'mono': 'Grey',
      'other': 'Colour',
    });
    return '$_temp0';
  }

  @override
  String setsThisWeek(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n sets', one: '1 set');
    return '$_temp0';
  }

  @override
  String momentCount(int n) {
    return '$n photos';
  }

  @override
  String photosSelected(int n) {
    return '$n selected';
  }

  @override
  String deletePhotosTitle(int n) {
    return 'Delete $n photos?';
  }

  @override
  String get momentsEmptyHint => 'Only on your phone';

  @override
  String get removeCover => 'Remove cover';

  @override
  String get changeCover => 'Change cover';

  @override
  String get stepLess => 'Less';

  @override
  String get stepMore => 'More';

  @override
  String get startTitle => 'Start workout';

  @override
  String get logTitle => 'Log a workout';

  @override
  String get logHint => 'No timer, just fill in what you did.';

  @override
  String get orStartFrom => 'Or start from';

  @override
  String get pickExercisesOption => 'Pick exercises';

  @override
  String get chooseFocusOption => 'Choose a focus';

  @override
  String get plannedRoutine => 'PLANNED';

  @override
  String get logWorkoutAction => 'LOG A WORKOUT';

  @override
  String get logging => 'LOGGING';

  @override
  String get placesLabel => 'My places';

  @override
  String get undo => 'Undo';

  @override
  String get deleteSet => 'Delete set';

  @override
  String get setDeleted => 'Set deleted';

  @override
  String get removeWarmup => 'Remove warm-up';

  @override
  String get addWeightAction => 'Add weight';

  @override
  String get allExercisesShort => 'All';

  @override
  String get deleteWorkout => 'Delete workout';

  @override
  String get deleteWorkoutBody => 'This workout and all its sets will be removed from your history.';

  @override
  String get themeAuto => 'Auto';

  @override
  String get themeAutoHint => 'Follows your phone';

  @override
  String get alarmStyleTitle => 'When rest ends';

  @override
  String get alarmStyleLoud => 'Always ring';

  @override
  String get alarmStyleQuiet => 'Follow silent mode';

  @override
  String get alarmStyleVibrate => 'Vibrate only';

  @override
  String get alarmStyleHint =>
      'Always ring works even on silent. Follow silent mode only vibrates when your phone is muted.';

  @override
  String get moreOptions => 'More options';

  @override
  String get suggestInWorkouts => 'Suggest in quick workouts';

  @override
  String get suggestInWorkoutsHint => 'Off keeps it out of the picks made for you';

  @override
  String distanceCol(String unit) {
    return 'DISTANCE ($unit)';
  }

  @override
  String get timeCol => 'TIME';

  @override
  String get timePerSideCol => 'TIME / SIDE';

  @override
  String get timeMinutesTitle => 'Time (minutes)';

  @override
  String get timeSecondsTitle => 'Time (seconds)';

  @override
  String distanceTitle(String unit) {
    return 'Distance ($unit)';
  }

  @override
  String get stopLabel => 'Stop';

  @override
  String startHold(String time) {
    return 'Start · $time';
  }

  @override
  String get exerciseTypeLabel => 'Log by';

  @override
  String get typeReps => 'Reps & weight';

  @override
  String get typeTime => 'Time';

  @override
  String get typeCardio => 'Distance & time';

  @override
  String get exerciseTypeHint => 'Cardio logs distance and time. Holds log time.';

  @override
  String get howToLabel => 'How to (optional)';

  @override
  String get howToHint => 'One step per line';

  @override
  String get editExercise => 'Edit exercise';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get noStepsYet => 'No steps yet. Write your own so you remember how you do it.';

  @override
  String get addSteps => 'Write the steps';

  @override
  String get setTypeRestPause => 'Rest-pause';

  @override
  String get setTypeNormalInfo => 'A regular set. It counts toward your volume and records.';

  @override
  String get setTypeWarmupInfo => 'Light sets to get ready. They don’t count toward volume or records.';

  @override
  String get setTypeDropInfo => 'Straight after a set, lower the weight and keep going without resting.';

  @override
  String get setTypeFailureInfo => 'Keep going until you can’t do another clean rep.';

  @override
  String get setTypeRestPauseInfo => 'Rest 10 to 20 seconds after the set, then squeeze out a few more reps.';

  @override
  String get planFormatNotes =>
      'Use the exercise names exactly as they appear in the list. \"sets\", \"reps\" (a number or a range like \"8-12\"), \"weight\" (in the unit given), \"rest\" in seconds and \"days\" are optional. For exercises marked cardio or time in the list, use \"time\" (seconds, or like \"30:00\") and \"distance\" (in km) instead of \"reps\"; to give each set its own values, list them in \"plan\", one entry per set with its own \"reps\" and \"weight\". \"type\" marks the kind of set: \"warmup\", \"drop\", \"failure\", \"restpause\" or \"cluster\"; on the exercise it applies to all its working sets, inside \"plan\" to that set only. \"superset\": true links an exercise with the next one, \"jumpset\": true does the same with a rest in between. For several weeks, group the routines inside \"weeks\" like the second example. Leave \"rest\" out unless it matters, the app picks it. If you give it: 20 to 30 for easy moves, 45 for small lifts, 60 to 90 for big lifts, 120 or more only for heavy sets of 6 or fewer.';

  @override
  String get planSets => 'Plan sets';

  @override
  String get planSetsHint => 'Auto starts from your last session.';

  @override
  String get planHintReps => 'Choose the type and reps of each set. Auto starts from your last session.';

  @override
  String get planHintTime => 'Choose the type and time of each set. Auto starts from your last session.';

  @override
  String get planHintTimeWeight =>
      'Choose the type, time and weight of each set. Auto starts from your last session.';

  @override
  String get planHintCardio =>
      'Choose the distance and time of each set. Auto starts from your last session.';

  @override
  String get timeOnly => 'Time only';

  @override
  String get autoValue => 'Auto';

  @override
  String get clearPlan => 'Clear plan';

  @override
  String get shareRoutine => 'Share workout';

  @override
  String get shareWeek => 'Share my week';

  @override
  String get shareWeekHint => 'All your workouts and the day each one is on.';

  @override
  String shareMessage(String name) {
    return '$name: open the file with GymMane to add it.';
  }

  @override
  String get importRoutines => 'Import workouts';

  @override
  String get importPasteHint => 'Paste a shared workout, an AI answer, JSON or CSV';

  @override
  String get pasteAction => 'Paste';

  @override
  String routineCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n workouts', one: '1 workout');
    return '$_temp0';
  }

  @override
  String get useTheirSchedule => 'Also use its weekly schedule';

  @override
  String get useTheirScheduleHint => 'Replaces what you have on those days';

  @override
  String get addToMyRoutines => 'Add to Custom workouts';

  @override
  String routinesAdded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n workouts added',
      one: '1 workout added',
    );
    return '$_temp0';
  }

  @override
  String get nothingToImport => 'Nothing here GymMane can import';

  @override
  String get aiStepCopy => 'Copy the request';

  @override
  String get aiStepAsk => 'Paste it into any AI and say what you want';

  @override
  String get copiedDone => 'Copied';

  @override
  String get aiPasteHint => 'Paste the AI’s answer here';

  @override
  String get importAction => 'Import';

  @override
  String get showFormat => 'See the format';

  @override
  String get shareAsFile => 'Share as a file';

  @override
  String get tplAbcd =>
      'Four days: chest and triceps, back and biceps, legs, shoulders and abs. For people who already train.';

  @override
  String get tplAbcde =>
      'Five days, one muscle group each: chest, back, legs, shoulders, arms. For people who already train.';

  @override
  String get livePause => 'Pause';

  @override
  String get liveResume => 'Resume';

  @override
  String liveUpNext(String name) {
    return 'Up next: $name';
  }

  @override
  String get getReady => 'Get ready';

  @override
  String sideOfTwo(String n) {
    return 'Side $n of 2';
  }

  @override
  String get switchSides => 'Switch sides';

  @override
  String get shareIntroTitle => 'Share this workout';

  @override
  String get shareIntroBody => 'They open the file in GymMane and it’s added in one tap.';

  @override
  String get removedFromRoutine => 'Removed from the workout';

  @override
  String get radarTitle => 'Last 30 days';

  @override
  String get effortSetting => 'Log effort per set';

  @override
  String get effortHint => 'RPE 10 is nothing left, 8 is two reps left. RIR counts the reps you had left.';

  @override
  String get rirHint => '0 is nothing left, 2 is two reps left.';

  @override
  String repCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n reps', one: '$n rep');
    return '$_temp0';
  }

  @override
  String get prBestSet => 'Best set';

  @override
  String get weekStartSetting => 'Week starts on';

  @override
  String get streakByGoalSetting => 'Streak by weekly goal';

  @override
  String get stepOutOfWorkout => 'Pause and leave';

  @override
  String get saveToRoutine => 'SAVE CHANGES TO WORKOUT';

  @override
  String get routineUpdated => 'Workout updated';

  @override
  String saveChangesTitle(String name) {
    return 'Save changes to $name?';
  }

  @override
  String get saveChangesBody => 'The workout keeps these changes for next time.';

  @override
  String get routineOrderChanged => 'New exercise order';

  @override
  String get mineOnly => 'Created by you';

  @override
  String createNamed(String name) {
    return 'Not here? Create “$name”';
  }

  @override
  String get orStartWith => 'Or start with';

  @override
  String get warmupFocus => 'Warm-up';

  @override
  String get warmupFocusHint => 'Mobility and activation';

  @override
  String get cardioFocus => 'Cardio';

  @override
  String get cardioFocusHint => 'Run, bike, row or skip';

  @override
  String get homeRecommended => 'Recommended on home';

  @override
  String get homeRoutines => 'Routines on home';

  @override
  String get homeWeekStats => 'This week on home';

  @override
  String get stepsToday => 'Steps today';

  @override
  String stepsOfGoal(String goal) {
    return 'of $goal';
  }

  @override
  String get stepsGoal => 'Step goal';

  @override
  String get stepsManage => 'Manage permission';

  @override
  String get routineDoneToday => 'Done for today · nice work';

  @override
  String get trainAgain => 'Train again';

  @override
  String lastDoneAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days ago',
      one: 'Done yesterday',
      zero: 'Done today',
    );
    return '$_temp0';
  }

  @override
  String get archivedFilter => 'Archived';

  @override
  String get restoreExercise => 'Restore';

  @override
  String get archivedBanner => 'Archived. It stays out of lists and suggestions; your history is kept.';

  @override
  String get videoMarksHint => 'Tap the pin to jump back here next time';

  @override
  String get videoMarkHere => 'Mark this step here';

  @override
  String get sectionGeneral => 'General';

  @override
  String get sectionTraining => 'Workouts';

  @override
  String get sectionAlerts => 'Reminders & alarm';

  @override
  String get sectionHome => 'Home';

  @override
  String get sectionData => 'Data & backup';

  @override
  String get multiPlanSetting => 'Several workouts a day';

  @override
  String get multiPlanHint => 'Tap every workout for this day, in order.';

  @override
  String routineOfDay(int n, int total) {
    return '$n of $total today';
  }

  @override
  String get planAboutMe => 'About me:';

  @override
  String planBody(String sex, int age, String height, String weight) {
    return '$sex, $age years old, $height tall, $weight.';
  }

  @override
  String planDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n days', one: '1 day');
    return 'I want to train $_temp0 a week.';
  }

  @override
  String get planNoHistory =>
      'No workouts logged yet: treat me as a beginner and keep volume and weights conservative.';

  @override
  String planHistory(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n workouts logged in the last 30 days.',
      one: '1 workout logged in the last 30 days.',
    );
    return '$_temp0';
  }

  @override
  String get planBestLifts => 'Best recent sets';

  @override
  String get planAskFirst =>
      'If you don’t know my goal (strength, muscle, fat loss or general fitness) or how long each session can last, ask me first in one short message. Once you have it, answer with JSON only.';

  @override
  String get backToTop => 'Back to top';

  @override
  String get deleteExerciseTitle => 'Delete this exercise?';

  @override
  String deleteExerciseBody(String name) {
    return '\"$name\" will be removed from your library and workouts. Your past sets are kept.';
  }

  @override
  String get exportForStravaHint =>
      'Upload it at strava.com/upload/select in a browser. The Strava app can’t import files.';

  @override
  String get manualStartTime => 'Start time';

  @override
  String get manualDuration => 'Duration';

  @override
  String get manualDurationUnset => 'Add duration';

  @override
  String get stravaRow => 'Export to Strava';

  @override
  String get stravaBeta => 'BETA';

  @override
  String get stravaIntro =>
      'Pick a workout to get a .fit file, then upload it at strava.com/upload/select in a browser.';

  @override
  String get stravaEmpty => 'No workouts to export yet.';

  @override
  String get barWeightExercise => 'Bar or sled weight';

  @override
  String get barWeightHint => 'Used to work out the plates per side';

  @override
  String get barWeightCustom => 'Your own · tap to reset';

  @override
  String get groupRename => 'Rename group';

  @override
  String get groupUngroup => 'Remove group, keep workouts';

  @override
  String get groupDeleteAll => 'Delete group and workouts';

  @override
  String groupDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String groupDeleteBody(String count) {
    return '$count will be deleted. Your workout history is kept.';
  }

  @override
  String get tplRr =>
      'Full body, three days a week, in pairs with short breaks. You need bars and a band. Move up a step when it gets easy.';

  @override
  String get levelUpKicker => 'NEXT STEP';

  @override
  String levelUpBody(int reps, String name) {
    return '3×$reps on $name two workouts in a row. Ready for the next step?';
  }

  @override
  String levelUpSwap(String routine) {
    return 'Swap it in $routine';
  }

  @override
  String get levelUpSee => 'See how it’s done';

  @override
  String get levelUpLater => 'Not now';

  @override
  String get levelUpStay => 'Keep this one';

  @override
  String levelUpSwapped(String name, String routine) {
    return '$name is now in $routine';
  }

  @override
  String get levelUpStayed => 'No more step-up tips for this one';

  @override
  String get levelHintsSetting => 'Suggest harder versions';

  @override
  String get heatmapLabelsSetting => 'Labels on the activity map';

  @override
  String get goalSet => 'Set a goal';

  @override
  String get goalTargetReps => 'TARGET REPS';

  @override
  String goalToGo(String value) {
    return '$value to go';
  }

  @override
  String get goalReached => 'Goal reached';

  @override
  String goalDaysLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n days left', one: '1 day left');
    return '$_temp0';
  }

  @override
  String get goalOverdue => 'Past the date';

  @override
  String get goalDeadline => 'DEADLINE';

  @override
  String get goalNoDeadline => 'No deadline';

  @override
  String get goalRemove => 'Remove goal';

  @override
  String get exerciseNameMissing => 'Give it a name';

  @override
  String get aliasesLabel => 'Also called (optional)';

  @override
  String get aliasesHint => 'Other names, separated by commas';

  @override
  String alsoCalled(String names) {
    return 'Also: $names';
  }

  @override
  String get addToRoutine => 'Add to a workout';

  @override
  String inRoutines(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'In $n workouts',
      one: 'In 1 workout',
      zero: 'Not in any workout yet',
    );
    return '$_temp0';
  }

  @override
  String get restInRoutine => 'Rest in this workout';

  @override
  String get restInRoutineHint => 'Same as the exercise';

  @override
  String get restInRoutineReset => 'Only here · tap to undo';

  @override
  String get swapShort => 'Swap';

  @override
  String get swapDoneBefore => 'Done before';

  @override
  String get exerciseSettings => 'Settings for this exercise';

  @override
  String get appIcon => 'App icon';

  @override
  String get appIconHint => 'How GymMane looks on your home screen';

  @override
  String get appIconColors => 'Colors';

  @override
  String get appIconDesigns => 'Designs';

  @override
  String get appIconNote => 'It may take a few seconds to change.';

  @override
  String get appIconDefault => 'Original';

  @override
  String get appIconLight => 'Light';

  @override
  String get appIconSand => 'Sand';

  @override
  String get appIconGraphite => 'Graphite';

  @override
  String get appIconSage => 'Sage';

  @override
  String get appIconNight => 'Night';

  @override
  String get appIconMaterial => 'Material';

  @override
  String get appIconMedal => 'Medal';

  @override
  String get appIconGlass => 'Glass';

  @override
  String get appIconStopwatch => 'Stopwatch';

  @override
  String get appIconMarble => 'Marble';

  @override
  String get nfcRow => 'NFC sticker';

  @override
  String get nfcRowHint => 'Tap your phone on it to see today’s workout';

  @override
  String get nfcTitle => 'NFC sticker';

  @override
  String get nfcSubtitle => 'One sticker for every day of the week';

  @override
  String get nfcPoint1 => 'Today’s workout, ready';

  @override
  String get nfcPoint1Body => 'Tap your phone on it and today’s workout opens.';

  @override
  String get nfcPoint2 => 'On rest days, it tells you';

  @override
  String get nfcPoint2Body => 'On a rest day it tells you, and you can still train.';

  @override
  String get nfcPoint3 => 'Write it once';

  @override
  String get nfcPoint3Body => 'It always opens what’s planned for today.';

  @override
  String get nfcUse => 'Use the sticker';

  @override
  String get nfcUseHint => 'When it is off, tapping the sticker does nothing';

  @override
  String get nfcWrite => 'Write a sticker';

  @override
  String get nfcOn => 'On';

  @override
  String get nfcOff => 'Off';

  @override
  String get todayRestBody => 'Your muscles grow while you recover.';

  @override
  String get todayNotNow => 'Not now';

  @override
  String get nfcWaitTitle => 'Hold the sticker to your phone';

  @override
  String get nfcWaitBody => 'Hold it against the back of your phone, near the camera, until it buzzes.';

  @override
  String get nfcTip => 'Any NTAG213, 215 or 216 sticker works.';

  @override
  String get nfcDoneTitle => 'Sticker ready';

  @override
  String get nfcDoneBody => 'Stick it on your gym bag, bottle or locker.';

  @override
  String get nfcOffTitle => 'NFC is off';

  @override
  String get nfcOffBody => 'Turn on NFC in your phone settings to write the sticker.';

  @override
  String get nfcOpenSettings => 'Open settings';

  @override
  String get nfcFailTitle => 'Couldn’t write it';

  @override
  String get nfcErrLocked => 'This sticker is locked and cannot be written.';

  @override
  String get nfcErrSmall => 'It doesn’t fit on this sticker. Use an NTAG213 or bigger.';

  @override
  String get nfcErrLost => 'The sticker moved before it was done. Hold it still and try again.';

  @override
  String get nfcErrUnsupported => 'This sticker isn’t supported. Use an NTAG213, 215 or 216.';

  @override
  String get nfcRetry => 'Try again';

  @override
  String get placeActiveNow => 'You’re here';

  @override
  String get placeTapToUse => 'tap to train here';

  @override
  String get intervalDays => 'days';

  @override
  String goalDaysShort(int done, int target) {
    String _temp0 = intl.Intl.pluralLogic(target, locale: localeName, other: '$target days', one: '1 day');
    return '$done/$_temp0';
  }

  @override
  String get dotsLevel0 => 'Beginner';

  @override
  String get dotsLevel1 => 'Intermediate';

  @override
  String get dotsLevel2 => 'Advanced';

  @override
  String get dotsLevel3 => 'Very advanced';

  @override
  String get dotsLevel4 => 'Elite';

  @override
  String get librePodsHrmSetting => 'AirPods heart rate';

  @override
  String get librePodsHrmHint => 'AirPods Pro 3, through LibrePods';

  @override
  String get weightStepSetting => 'Weight step';

  @override
  String get weightStepHint => 'What − and + add';

  @override
  String get prBestWorkout => 'Best workout';

  @override
  String get mergeExercise => 'Merge';

  @override
  String mergeExerciseInto(String name) {
    return 'Merge $name into…';
  }

  @override
  String get mergeExerciseTitle => 'Merge exercises?';

  @override
  String mergeExerciseBody(String from, String to) {
    return 'All the history of \"$from\" moves to \"$to\". \"$from\" stays in your library. This can’t be undone.';
  }

  @override
  String get mergedToast => 'History merged';

  @override
  String get nutrition => 'Nutrition';

  @override
  String nutritionHomeDetail(String energy, int protein) {
    return '$energy · $protein g protein';
  }

  @override
  String get nutritionToday => 'Today';

  @override
  String get nutritionYesterday => 'Yesterday';

  @override
  String get nutritionGoals => 'Daily goals';

  @override
  String get kcalLabel => 'CALORIES';

  @override
  String get waterLabel => 'WATER';

  @override
  String get waterCustom => 'Other amount';

  @override
  String get glassSize => 'Glass size';

  @override
  String get myFoods => 'My foods';

  @override
  String get newFood => 'New food';

  @override
  String get editFood => 'Edit food';

  @override
  String get servingLabel => 'SERVING';

  @override
  String get servingHint => '1 scoop · 30 g';

  @override
  String get perServing => 'PER SERVING';

  @override
  String get servingsLabel => 'Servings';

  @override
  String get cutoutWorking => 'Cutting out…';

  @override
  String get cutoutTry => 'Cut out';

  @override
  String get cutoutKeep => 'Whole photo';

  @override
  String deleteFoodTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteFoodBody => 'It leaves your foods. What you already logged stays.';

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get mealSnacks => 'Snacks';

  @override
  String get nothingLogged => 'Nothing logged yet.';

  @override
  String addToMeal(String meal) {
    return 'Add to $meal';
  }

  @override
  String get quickAdd => 'Quick add';

  @override
  String get quickAddHint => 'Just the numbers, without saving a food.';

  @override
  String get quickAddName => 'What was it? (optional)';

  @override
  String get logFood => 'Add';

  @override
  String loggedToast(String meal) {
    return 'Added to $meal';
  }

  @override
  String get entryRemoved => 'Removed';

  @override
  String get goalsFromProfile => 'Calculate from my profile';

  @override
  String get proteinLetter => 'P';

  @override
  String get carbsLetter => 'C';

  @override
  String get fatLetter => 'F';

  @override
  String get addBurnedLabel => 'Add burned calories';

  @override
  String get addBurnedHint => 'Adds each workout on top. Only if your activity is set to sedentary.';

  @override
  String get amountLabel => 'Amount';

  @override
  String amountIn(String unit) {
    return 'Amount ($unit)';
  }

  @override
  String get bodyweightLabel => 'Bodyweight';

  @override
  String copiedMealToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foods copied',
      one: '1 food copied',
    );
    return '$_temp0';
  }

  @override
  String get deleteSavedMealBody => 'What you already logged stays as it is.';

  @override
  String get fiberLabel => 'Fibre';

  @override
  String get sugarLabel => 'Sugar';

  @override
  String get sodiumLabel => 'Sodium';

  @override
  String get foodDatabase => 'Food database';

  @override
  String get mealOptions => 'Meal options';

  @override
  String get moreNutrients => 'Fibre, sugar and sodium';

  @override
  String per100(String unit) {
    return 'per 100 $unit';
  }

  @override
  String get perServingShort => 'per serving';

  @override
  String get foodCategory => 'CATEGORY';

  @override
  String portionUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pieces', one: '1 piece');
    return '$_temp0';
  }

  @override
  String portionSlice(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count slices', one: '1 slice');
    return '$_temp0';
  }

  @override
  String portionScoop(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count scoops', one: '1 scoop');
    return '$_temp0';
  }

  @override
  String portionTbsp(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count tbsp', one: '1 tbsp');
    return '$_temp0';
  }

  @override
  String portionTsp(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count tsp', one: '1 tsp');
    return '$_temp0';
  }

  @override
  String portionCup(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count cups', one: '1 cup');
    return '$_temp0';
  }

  @override
  String portionGlass(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count glasses', one: '1 glass');
    return '$_temp0';
  }

  @override
  String get recentFoods => 'Recent';

  @override
  String recipeItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count foods', one: '1 food');
    return '$_temp0';
  }

  @override
  String get renameLabel => 'Rename';

  @override
  String get repeatFrom => 'Repeat from';

  @override
  String get repeatNone => 'Nothing logged for this meal on other days yet.';

  @override
  String get restDayGoals => 'Different goals on rest days';

  @override
  String get trainingDays => 'Training days';

  @override
  String get restDays => 'Rest days';

  @override
  String get trainingDay => 'Training day';

  @override
  String get saveAsMeal => 'Save as a meal';

  @override
  String get savedMealNameHint => 'e.g. Usual breakfast';

  @override
  String get savedMealToast => 'Meal saved';

  @override
  String get savedMeals => 'Saved meals';

  @override
  String get searchFoodsHint => 'Search foods';

  @override
  String searchFoodsNone(String query) {
    return 'Nothing found for \"$query\". Create it as your own food.';
  }

  @override
  String get servingWeight => 'GRAMS';

  @override
  String get weekAverage => 'This week';

  @override
  String get weightGoalLabel => 'Goal weight';

  @override
  String weightGoalTitle(String unit) {
    return 'Goal weight ($unit)';
  }

  @override
  String get weightGoalReached => 'Goal reached';

  @override
  String weightToLose(String weight) {
    return '$weight to lose';
  }

  @override
  String weightToGain(String weight) {
    return '$weight to gain';
  }

  @override
  String get aminoHis => 'histidine';

  @override
  String get aminoIle => 'isoleucine';

  @override
  String get aminoLeu => 'leucine';

  @override
  String get aminoLys => 'lysine';

  @override
  String get aminoSaa => 'methionine';

  @override
  String get aminoAaa => 'phenylalanine';

  @override
  String get aminoThr => 'threonine';

  @override
  String get aminoTrp => 'tryptophan';

  @override
  String get aminoVal => 'valine';

  @override
  String get animalProtein => 'Animal protein';

  @override
  String get proteinQuality => 'Protein quality';

  @override
  String get qualityComplete => 'Complete';

  @override
  String get qualityAlmost => 'Almost complete';

  @override
  String get qualityIncomplete => 'Incomplete';

  @override
  String get qualityNoData => 'No data yet';

  @override
  String get qualityNoDataHint => 'Log foods from the list to see your amino acids.';

  @override
  String get qualityAllCovered => 'All nine essential amino acids are covered.';

  @override
  String qualityLimiting(String amino) {
    return 'Short on $amino. Pair it with foods rich in it.';
  }

  @override
  String qualityCoverage(int pct) {
    return 'Based on $pct% of your protein: your own foods have no amino acid data.';
  }

  @override
  String get fatTypes => 'Fat types';

  @override
  String get fatSaturated => 'Saturated';

  @override
  String get fatMono => 'Mono';

  @override
  String get fatPoly => 'Poly';

  @override
  String satLimitLine(String grams, int limit) {
    return 'Saturated $grams g of $limit g max (10% of calories)';
  }

  @override
  String get sugarSodium => 'Sugar and sodium';

  @override
  String get mealOther => 'Meal';

  @override
  String get mealAdd => 'Add a meal';

  @override
  String get mealAddHint => 'e.g. Pre-workout';

  @override
  String get mealsOfDay => 'Meals of the day';

  @override
  String get trackersTitle => 'Customize';

  @override
  String get trackersDaily => 'Daily summary';

  @override
  String get trackersDetail => 'In detail';

  @override
  String get trackersCards => 'Cards';

  @override
  String get prepTitle => 'Meal prep';

  @override
  String get prepNewShort => 'New batch';

  @override
  String get prepNew => 'New batch';

  @override
  String get prepEdit => 'Edit batch';

  @override
  String get prepHint => 'Cook once, eat it bit by bit';

  @override
  String get prepNameHint => 'e.g. Chicken and rice';

  @override
  String get prepDefaultName => 'Batch';

  @override
  String get prepIngredients => 'Ingredients';

  @override
  String get prepAddIngredient => 'Add ingredient';

  @override
  String get prepCookedWeight => 'COOKED WEIGHT';

  @override
  String prepCookedHint(String grams) {
    return 'Weigh the pot once cooked. Empty uses the raw total ($grams g).';
  }

  @override
  String get prepNeedWeight => 'Add the cooked weight: some ingredients have no grams.';

  @override
  String prepLeftOf(String left, String total) {
    return '$left left of $total';
  }

  @override
  String get prepOfWhatsLeft => '% of what is left';

  @override
  String get prepAll => 'All';

  @override
  String prepLogAmount(String grams) {
    return 'Log $grams';
  }

  @override
  String get prepWeighLeft => 'Weigh what is left';

  @override
  String get prepFinished => 'This batch is finished.';

  @override
  String get approxValues => 'Approximate';

  @override
  String get editValues => 'Edit values';

  @override
  String get editValuesHint => 'Only changes this entry';

  @override
  String get editLibraryHint => 'Saved as your own food, with the same photo';

  @override
  String per100Line(String energy, String unit) {
    return '$energy per 100 $unit';
  }

  @override
  String get rawLabel => 'Raw';

  @override
  String get cookedLabel => 'Cooked';

  @override
  String get rawHint => 'Weight before cooking';

  @override
  String cookedHint(String factor) {
    return 'Weight once cooked (×$factor the raw weight)';
  }

  @override
  String get servingsUnit => 'servings';

  @override
  String logAmount(String energy) {
    return 'Log · $energy';
  }

  @override
  String get catFruit => 'Fruit';

  @override
  String get catVeg => 'Veggies';

  @override
  String get catMeat => 'Meat';

  @override
  String get catFish => 'Fish';

  @override
  String get catEgg => 'Eggs';

  @override
  String get catDairy => 'Dairy';

  @override
  String get catGrain => 'Grains';

  @override
  String get catBakery => 'Bakery';

  @override
  String get catLegume => 'Legumes';

  @override
  String get catNut => 'Nuts';

  @override
  String get catOil => 'Oils';

  @override
  String get catPantry => 'Pantry';

  @override
  String get catDrink => 'Drinks';

  @override
  String get catSauce => 'Sauces';

  @override
  String get catSpice => 'Spices';

  @override
  String get searchFoodsPrompt => 'What did you eat?';

  @override
  String get repeatEntry => 'Log again';

  @override
  String get energySplit => 'Where the calories come from';

  @override
  String get typicalServing => 'Typical serving';

  @override
  String cookedYieldLine(String factor) {
    return 'Weighs $factor× its raw weight';
  }

  @override
  String get readyDishes => 'Dishes';

  @override
  String get proteinAnimalShort => 'Animal';

  @override
  String get proteinPlantShort => 'Plant';

  @override
  String kcalFromMacros(String value) {
    return 'These macros add up to about $value';
  }

  @override
  String get useValue => 'Use';

  @override
  String mealPlanDefault(int n) {
    return 'Plan $n';
  }

  @override
  String get mealPlansTitle => 'Meal plans';

  @override
  String get mealPlanNew => 'New plan';

  @override
  String fromPlan(String name) {
    return 'From $name';
  }

  @override
  String get logPlan => 'Log';

  @override
  String get planFromDay => 'Copy this day';

  @override
  String get planLogDay => 'Log the empty meals';

  @override
  String planLogged(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n foods logged',
      one: '1 food logged',
    );
    return '$_temp0';
  }

  @override
  String get planNoPlan => 'No plan';

  @override
  String get planWeekHint => 'Tap a day to give it a plan.';

  @override
  String get planDuplicate => 'Duplicate';

  @override
  String planDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get planDeleteBody => 'Your logged days stay as they are.';

  @override
  String get nutritionBeta => 'Nutrition';

  @override
  String get planShare => 'Share';

  @override
  String get planImport => 'Import a plan';

  @override
  String planImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n plans imported',
      one: '1 plan imported',
    );
    return '$_temp0';
  }

  @override
  String get planImportNone => 'That file has no meal plans.';

  @override
  String get planMoveUp => 'Move up';

  @override
  String get planMoveDown => 'Move down';

  @override
  String get cutoutEdit => 'Touch up cutout';

  @override
  String get cutoutEditHint =>
      'Drag to erase or restore. Tap an area to remove or bring it back whole. Pinch to zoom.';

  @override
  String get cutoutErase => 'Erase';

  @override
  String get cutoutRestore => 'Restore';

  @override
  String get cutoutReset => 'Back to automatic';

  @override
  String get cutoutByHand => 'Cut out by hand';

  @override
  String get planPickHint => 'Pick the plan for this day, or make a new one.';

  @override
  String planSetForDay(String day) {
    return 'Plan set for $day';
  }

  @override
  String get planSaved => 'Plan saved';

  @override
  String get planDiscardTitle => 'Discard changes?';

  @override
  String get planDiscardBody => 'What you changed won’t be saved.';

  @override
  String get planDiscard => 'Discard';

  @override
  String get planEdit => 'Edit plan';

  @override
  String get planNameHint => 'Plan name';

  @override
  String get planDaysQuestion => 'Which days?';

  @override
  String get planDaysHint => 'Shows up in Nutrition on those days';

  @override
  String get planDaysNone => 'Pick at least one day';

  @override
  String get planNothingToLog => 'Those meals are already logged';

  @override
  String get planSave => 'Save plan';

  @override
  String get planToday => 'Today’s plan';

  @override
  String get planLogRest => 'Log the rest';

  @override
  String get dishNew => 'Create my dish';

  @override
  String get dishEdit => 'Edit dish';

  @override
  String get dishNameHint => 'E.g. Mum’s lentils';

  @override
  String get dishIngredients => 'Ingredients';

  @override
  String get dishSave => 'Save dish';

  @override
  String get dishNeedsName => 'Give it a name';

  @override
  String get dishNeedsItems => 'Add at least one ingredient';

  @override
  String get mealMoveTo => 'Move to';

  @override
  String get mealClear => 'Clear meal';

  @override
  String get mealCleared => 'Meal cleared';

  @override
  String movedMealToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foods moved',
      one: '1 food moved',
    );
    return '$_temp0';
  }

  @override
  String get repeatWholeDay => 'Repeat the whole day';

  @override
  String createFoodNamed(String name) {
    return 'Create “$name”';
  }

  @override
  String get entryDay => 'Day';

  @override
  String get movedToDay => 'Moved';

  @override
  String get favFoodsEmpty => 'Tap the star on any food to keep it here';

  @override
  String get sugarLimitLabel => 'Sugar limit';

  @override
  String get sodiumLimitLabel => 'Sodium limit';

  @override
  String get waterNone => 'No water logged yet.';

  @override
  String get waterDailyGoal => 'Daily water';

  @override
  String get trackersScreen => 'Screen';

  @override
  String get vesselMotion => 'Moving water and shake';

  @override
  String get planFixedWeek => 'Fixed week';

  @override
  String get planRotation => 'Rotation';

  @override
  String get rotationHint => 'What’s next follows your last workout, not the day.';

  @override
  String get rotationEmpty => 'Add your workouts in the order you’ll do them: A, B, C…';

  @override
  String rotationProgress(int done, int total) {
    return '$done of $total done this round';
  }

  @override
  String get rotationNext => 'Next';

  @override
  String get rotationAdd => 'Add workouts';

  @override
  String get rotationPickHint => 'They go in the order you tap them.';

  @override
  String get rotationSkip => 'Skip to the next one';

  @override
  String get rotationRestart => 'Start a new round';

  @override
  String get rotationMakeNext => 'Make it the next one';

  @override
  String get rotationRemove => 'Remove from rotation';

  @override
  String rotationPlace(int n, int total) {
    return '$n of $total in the rotation';
  }

  @override
  String get moveToDay => 'Move to another day';

  @override
  String get moveToDayHint => 'Just this once';

  @override
  String get movedToast => 'Workout moved';

  @override
  String get backToPlan => 'Back to the weekly plan';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String trainedAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days ago',
      one: 'Trained yesterday',
      zero: 'Trained today',
    );
    return '$_temp0';
  }

  @override
  String get neverTrained => 'Not trained yet';

  @override
  String get previousCol => 'PREVIOUS';

  @override
  String get usePrevious => 'Use last time’s numbers';

  @override
  String get skipShort => 'Skip';

  @override
  String get moveUp => 'Move up';

  @override
  String get moveDown => 'Move down';

  @override
  String get heatRangeSetting => 'Activity calendar';

  @override
  String get heatRangeWeeks => '12 weeks';

  @override
  String get heatRangeYear => '12 months';

  @override
  String get heatRangeHint => '12 months shows the whole year. Swipe it sideways to go back.';

  @override
  String get pdfPlan => 'Plan as PDF';

  @override
  String get pdfPlanHint => 'Your week and workouts, ready to print';

  @override
  String get pdfExport => 'Export as PDF';

  @override
  String get shakeTag => 'It’s a shake';

  @override
  String get shakeUntag => 'Not a shake';

  @override
  String get pdfKicker => 'TRAINING PLAN';

  @override
  String get pdfStatDays => 'DAYS / WEEK';

  @override
  String get pdfStatMinutes => 'MIN / WORKOUT';

  @override
  String pdfMinutes(int n) {
    return '≈ $n min';
  }

  @override
  String get workoutNotesTitle => 'Exercise notes';

  @override
  String get workoutNoteEvery => 'Every time';

  @override
  String get workoutNoteNext => 'Next time';

  @override
  String get workoutNoteEveryHint => 'Shows each time you do it';

  @override
  String get workoutNoteNextHint => 'Shows the next time only, then goes away.';

  @override
  String workoutNoteFromLast(String date) {
    return 'From last time · $date';
  }

  @override
  String get workoutNoteHint => 'Seat in hole 2, pulley at 19…';

  @override
  String get assistedSetting => 'Assisted machine';

  @override
  String get assistedSettingHint => 'The weight helps you, so less is better';

  @override
  String get assistedRecordHint => 'Least assistance';

  @override
  String get trainAgainLabel => 'Haven’t trained yet? Remind me again';

  @override
  String get trainAgainOff => 'No';

  @override
  String trainAgainAfter(int n) {
    return '+$n h';
  }

  @override
  String get trainAgainHint => 'Just once, if you haven’t trained by then';

  @override
  String get notifTrainAgainBody => 'There’s still time to train today.';

  @override
  String nextDeload(int n) {
    return 'lighter: $n workouts in a row without every rep';
  }

  @override
  String get historyTitle => 'History';

  @override
  String historyWorkouts(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n WORKOUTS', one: '1 WORKOUT');
    return '$_temp0';
  }

  @override
  String get historyEmpty => 'No workouts this month';

  @override
  String get historyEmptyHint => 'Swipe to see other months';

  @override
  String historyMore(int n) {
    return '+$n more';
  }

  @override
  String get stopwatch => 'Stopwatch';

  @override
  String get proteinSource => 'Protein source';

  @override
  String get proteinMixedShort => 'Mixed';

  @override
  String get kcalActive => 'active';

  @override
  String get kcalEstimated => 'estimated';

  @override
  String get kcalYours => 'your value';

  @override
  String kcalTotalRest(String value) {
    return '$value in total, counting what you burn at rest';
  }

  @override
  String get inclineLabel => 'Incline';

  @override
  String get kcalUseOwn => 'Use my value';

  @override
  String get kcalBackToEstimate => 'Back to the estimate';

  @override
  String get kcalNeedsData => 'Add distance and time to estimate the calories';

  @override
  String get kcalHowEstimated => 'Estimated from distance, time, incline and your weight (ACSM).';

  @override
  String get kcalOwnTitle => 'Active calories';

  @override
  String get planMine => 'My plan';

  @override
  String get planNew => 'New plan';

  @override
  String get planSaveWeek => 'Save this week';

  @override
  String get planSaveWeekHint => 'Keep this week as a plan';

  @override
  String get planEmptyWeek => 'Start an empty week';

  @override
  String get planEmptyWeekHint => 'Your current week stays saved as a plan';

  @override
  String get planName => 'Plan name';

  @override
  String get planRename => 'Rename';

  @override
  String get planDelete => 'Delete plan';

  @override
  String get plansHint => 'Changes to the week are saved in the selected plan';

  @override
  String get progression => 'Progression';

  @override
  String get progManual => 'Manual';

  @override
  String get progManualHint => 'No suggestions: you choose every weight.';

  @override
  String get progLinear => 'Linear';

  @override
  String get progLinearHint => 'Hit every rep and the weight goes up.';

  @override
  String get progDouble => 'Double progression';

  @override
  String get progDoubleHint => 'More reps up to the top of the range, then more weight.';

  @override
  String get progVolume => 'Reps, sets and weight';

  @override
  String get progVolumeHint => 'Reps to the top, then one more set, then more weight.';

  @override
  String get progAmrap => 'Last set all-out';

  @override
  String get progAmrapHint => 'Last set: as many reps as you can. Double the target and it jumps twice.';

  @override
  String get progStep => 'Weight jump';

  @override
  String get progRange => 'Rep range';

  @override
  String get progSets => 'Sets';

  @override
  String get progDeload => 'Lighter after';

  @override
  String progFails(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n misses', one: '1 miss');
    return '$_temp0';
  }

  @override
  String get progDeloadPct => 'Lighten by';

  @override
  String get progApply => 'Fill in the next workout';

  @override
  String get progApplyHint => 'Off, it only shows as a suggestion.';

  @override
  String get nextMoreReps => 'same weight, one more rep';

  @override
  String get nextAddSet => 'one more set';

  @override
  String get nextAmrap => 'last set: as many as you can';

  @override
  String fillDay(String amount) {
    return 'Fill your day · $amount';
  }

  @override
  String leftAfterKcal(String kcal) {
    return 'You’ll have $kcal left';
  }

  @override
  String leftAfterBoth(String kcal, String grams) {
    return 'You’ll have $kcal and $grams g protein left';
  }

  @override
  String leftAfterOver(String kcal) {
    return '$kcal over your goal';
  }

  @override
  String get byZone => 'By area';

  @override
  String get importAlreadyHave => 'You already have these workouts. You can add them again as a copy.';

  @override
  String get importAsCopy => 'Add as a copy';

  @override
  String get routineExerciseNote => 'Note for this workout';

  @override
  String get importRoutineNotes => 'Add missing workout notes';

  @override
  String get routineNotesAdded => 'Workout notes added';

  @override
  String get importOwned => 'Already yours';

  @override
  String get setDuplicated => 'Set duplicated';

  @override
  String get setTypeCluster => 'Cluster';

  @override
  String get setTypeClusterInfo =>
      'One set split into small blocks with 15–30 seconds between them. Log the total reps.';

  @override
  String timesBodyweight(String value) {
    return '$value× your bodyweight';
  }

  @override
  String get archiveRoutine => 'Archive workout';

  @override
  String get routineArchived => 'Workout archived';

  @override
  String get archivedRoutines => 'Archived';

  @override
  String get autoBackup => 'Auto backup';

  @override
  String get autoBackupHint => 'Saves a copy of everything to a folder you pick.';

  @override
  String get autoBackupFolder => 'Choose folder';

  @override
  String get autoBackupNoFolder => 'No folder yet';

  @override
  String get autoBackupOff => 'Off';

  @override
  String get autoBackupWorkout => 'After each workout';

  @override
  String get autoBackupDaily => 'Once a day';

  @override
  String get autoBackupWeekly => 'Once a week';

  @override
  String get autoBackupOnLeave => 'When you leave the app';

  @override
  String get autoBackupKeep => 'Copies to keep';

  @override
  String autoBackupLast(String when) {
    return 'Last backup $when';
  }

  @override
  String get autoBackupNever => 'No backup yet';

  @override
  String get autoBackupLost => 'Couldn’t save the last backup. Choose the folder again.';

  @override
  String get autoBackupSaved => 'Backup saved';

  @override
  String get prepPortions => 'Portions';

  @override
  String get rotationAddRest => 'Add a rest day';

  @override
  String get rotationRestHint => 'Moves on by itself the next day';

  @override
  String get rotationRestToday => 'Today';

  @override
  String get rotationSkipRest => 'Skip this rest day';

  @override
  String rotationRestUpNext(String name) {
    return 'Next: $name';
  }

  @override
  String get trainAnyway => 'Train anyway';

  @override
  String get healthTitle => 'Health';

  @override
  String get healthSetting => 'Health data';

  @override
  String get healthPickTitle => 'Health data';

  @override
  String get healthGroupHeart => 'Heart';

  @override
  String get healthGroupActivity => 'Activity';

  @override
  String get healthRestingHr => 'Resting heart rate';

  @override
  String get healthHrv => 'Heart rate variability';

  @override
  String get healthSpo2 => 'Blood oxygen';

  @override
  String get healthRespiration => 'Breathing rate';

  @override
  String get healthBloodPressure => 'Blood pressure';

  @override
  String get healthTemperature => 'Body temperature';

  @override
  String get healthSleep => 'Sleep';

  @override
  String get healthDistance => 'Distance';

  @override
  String get healthFloors => 'Floors climbed';

  @override
  String get healthElevation => 'Elevation gained';

  @override
  String get healthActiveKcal => 'Active calories';

  @override
  String get healthNoData => 'No data yet';

  @override
  String get healthReadFailed => 'Couldn’t read it';

  @override
  String get healthAllow => 'Tap to allow';

  @override
  String get healthLast7 => 'Last 7 days';

  @override
  String get healthLow => 'Lowest';

  @override
  String get healthHigh => 'Highest';

  @override
  String get healthBpm => 'bpm';

  @override
  String get healthBreaths => 'br/min';

  @override
  String get weekTab => 'Week';

  @override
  String get muscleSetsList => 'Sets per muscle';

  @override
  String get fatTrans => 'Trans';

  @override
  String get fatTypesHint => 'Optional';

  @override
  String get ladderTitle => 'Progression';

  @override
  String get ladderHint =>
      'Easiest to hardest. After 3 sets of 8 twice in a row (5 on slow ones), it offers the next step.';

  @override
  String get ladderBuiltIn => 'Change it and it becomes this workout’s own.';

  @override
  String get ladderNone => 'None yet. Tap to build one.';

  @override
  String ladderStep(int n, int total) {
    return 'Step $n of $total';
  }

  @override
  String get ladderAdd => 'Add step';

  @override
  String get ladderInRoutine => 'In the workout';

  @override
  String get ladderClear => 'Use the app’s progression';

  @override
  String get ladderPick => 'Pick a step';

  @override
  String get settingsSearch => 'Search settings or ask';

  @override
  String get healthAllowAll => 'Turn all on';

  @override
  String get healthSeeAll => 'See all';

  @override
  String get blurSetting => 'Blur effects';

  @override
  String get blurSettingHint => 'Turn off if your phone feels slow';

  @override
  String get lowEndTitle => 'Your phone is short on memory';

  @override
  String get lowEndKeep => 'Keep it';

  @override
  String get momentsThisMonth => 'This month';

  @override
  String get momentsDays => 'Days with a photo';

  @override
  String get gymPassPicture => 'Save a picture of the code';

  @override
  String get gymPassPictureHint => 'For codes the app can’t read';

  @override
  String get gymPassPictureFormat => 'Photo';

  @override
  String get gymPassUsePicture => 'Save the photo';

  @override
  String get gymPassChangePicture => 'Change the photo';

  @override
  String get cropTitle => 'Crop the code';

  @override
  String get cropHint => 'Drag the corners so only the code is inside';

  @override
  String get rotatePhoto => 'Rotate';

  @override
  String get cardioNoSets => 'Cardio doesn’t add to your weekly sets per muscle';

  @override
  String get countsAsWater => 'Counts toward water';

  @override
  String get countsAsWaterHint => 'Logging it adds to your water too';

  @override
  String get waterPerServing => 'Water per serving';

  @override
  String get estOneRm => 'est. 1RM';

  @override
  String get newInWorkout => 'New in this workout';

  @override
  String newInWorkoutHint(String routine) {
    return 'Add it to $routine with the sets you just did';
  }

  @override
  String get addedToRoutine => 'Added';

  @override
  String get addShort => 'Add';

  @override
  String get pctBodyweight => '% bodyweight';

  @override
  String get ofBodyweight => 'of your bodyweight';

  @override
  String get noRestTimer => 'No timer';

  @override
  String get miniBodySetting => 'Small body map on workouts';

  @override
  String balanceBehind(String lift, String gap) {
    return '$lift is lagging: about $gap to catch up';
  }

  @override
  String get holdProgress => 'Progress by time';

  @override
  String get holdProgressHint => 'Adds seconds when you hold every set';

  @override
  String holdProgressOn(int s) {
    return '+$s s each time you hold every set';
  }

  @override
  String get paceTitle => 'Weekly rate';

  @override
  String get paceOn => 'On pace';

  @override
  String get paceTooFast => 'Faster than the range you set';

  @override
  String get paceTooSlow => 'Slower than the range you set';

  @override
  String get paceWrongWay => 'Going the other way';

  @override
  String get paceDrifting => 'Moving more than a hold allows';

  @override
  String get paceSetAim => 'Tap to set what you aim for';

  @override
  String get paceBasis => 'From your weigh-ins of the last 3 weeks';

  @override
  String get paceAimTitle => 'What are you aiming for?';

  @override
  String get paceAimHint => 'The card tells you if your weekly rate fits it';

  @override
  String get paceLose => 'Lose';

  @override
  String get paceHold => 'Hold';

  @override
  String get paceGain => 'Gain';

  @override
  String get paceAuto => 'Automatic';

  @override
  String get paceLoseRange => '0.5 to 1% of your weight a week';

  @override
  String get paceHoldRange => 'Within 0.25% a week';

  @override
  String get paceGainRange => '0.25 to 0.5% of your weight a week';

  @override
  String get paceAutoHint => 'From your weight goal';

  @override
  String get weekShort => 'wk';

  @override
  String get weightStack => 'Weight stack';

  @override
  String get weightStackHint => 'The weights this machine really has';

  @override
  String get weightStackOff => 'Off: normal weight steps';

  @override
  String get stackFrom => 'From';

  @override
  String get stackTo => 'To';

  @override
  String get stackEvery => 'Every';

  @override
  String get stackFill => 'Fill the stack';

  @override
  String get stackTapToFix => 'Tap a weight to fix an odd one or remove it.';

  @override
  String get stackAddWeight => 'Add a weight';

  @override
  String get stackEditWeight => 'Weight on the pin';

  @override
  String get stackClear => 'Remove the stack';

  @override
  String stackCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n weights', one: '1 weight');
    return '$_temp0';
  }

  @override
  String get healthLinksTitle => 'Also sync';

  @override
  String get healthLinkWorkouts => 'Workouts from your band';

  @override
  String get healthLinkWorkoutsHint => 'Runs, rides and sports';

  @override
  String get healthLinkWeight => 'Weigh-ins from other apps';

  @override
  String get healthLinkWeightHint => 'From your scale, last 30 days';

  @override
  String get healthLinkDenied => 'Health Connect did not give permission';

  @override
  String get healthOpenSettings => 'Open';

  @override
  String get setNote => 'Note for this set';

  @override
  String get setNoteHint => 'Grip, pain, a cue that worked…';

  @override
  String setNoteLast(String note) {
    return 'Last time: $note';
  }

  @override
  String get lastTimeNotes => 'Last time';

  @override
  String setNoteLine(int n, String note) {
    return 'Set $n · $note';
  }

  @override
  String get measureRename => 'Rename';

  @override
  String get healthLinkWrite => 'Save your workouts';

  @override
  String get healthLinkWriteHint => 'To Health Connect, with the last 30 days';

  @override
  String get healthWorkoutTitle => 'Workout';

  @override
  String get circuits => 'Timed circuits';

  @override
  String get newCircuit => 'New circuit';

  @override
  String get newTimedCircuit => 'New timed circuit';

  @override
  String get editCircuit => 'Edit circuit';

  @override
  String get circuitDefaultName => 'Circuit';

  @override
  String get circuitNameHint => 'Name, like Core finisher';

  @override
  String get circuitRounds => 'Rounds';

  @override
  String get circuitRoundRest => 'Rest between rounds';

  @override
  String get circuitWork => 'Work';

  @override
  String get circuitRest => 'Rest';

  @override
  String get circuitAdd => 'Add exercise';

  @override
  String get circuitEmpty => 'Add the exercises in order. One can go twice.';

  @override
  String circuitSummary(int steps, int rounds, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      steps,
      locale: localeName,
      other: '$steps exercises',
      one: '1 exercise',
    );
    String _temp1 = intl.Intl.pluralLogic(
      rounds,
      locale: localeName,
      other: '$rounds rounds',
      one: '1 round',
    );
    return '$_temp0 · $_temp1 · $time';
  }

  @override
  String get circuitStart => 'Start';

  @override
  String get circuitGetReady => 'Get ready';

  @override
  String circuitRoundOf(int n, int total) {
    return 'Round $n of $total';
  }

  @override
  String circuitNext(String name) {
    return 'Next: $name';
  }

  @override
  String get circuitFinishLine => 'Last one, then done';

  @override
  String get circuitDone => 'Circuit done';

  @override
  String circuitDoneBody(String time) {
    return '$time · saved to your history';
  }

  @override
  String get circuitStopTitle => 'Stop the circuit?';

  @override
  String get circuitStopBody => 'What you’ve done so far is saved to your history.';

  @override
  String get circuitStop => 'Stop';

  @override
  String get circuitKeepGoing => 'Keep going';

  @override
  String circuitDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get circuitDeleteBody => 'Workouts you already did with it stay in your history.';

  @override
  String get circuitPickExercise => 'Pick an exercise';

  @override
  String get circuitNoSteps => 'Add at least one exercise';

  @override
  String get circuitPrevious => 'Previous';

  @override
  String get circuitUpNext => 'Up next';

  @override
  String get foodGroupNew => 'New category';

  @override
  String get foodGroupHint => 'Ready meals, frozen…';

  @override
  String foodGroupCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n foods',
      one: '1 food',
      zero: 'No foods yet',
    );
    return '$_temp0';
  }

  @override
  String foodGroupDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get foodGroupDeleteBody => 'Your foods stay, just without this category.';

  @override
  String get settingsRests => 'Rest';

  @override
  String get settingsDuring => 'While you train';

  @override
  String get importCardTitle => 'Bring your workouts here';

  @override
  String get importCardBody => 'From Hevy, Strong, FitNotes and more';

  @override
  String get checkInTitle => 'How did you show up?';

  @override
  String get checkInSleep => 'Sleep';

  @override
  String get checkInEnergy => 'Energy';

  @override
  String get checkInSkip => 'Optional';

  @override
  String get checkInLevel1 => 'Awful';

  @override
  String get checkInLevel2 => 'Poor';

  @override
  String get checkInLevel3 => 'Okay';

  @override
  String get checkInLevel4 => 'Good';

  @override
  String get checkInLevel5 => 'Great';

  @override
  String readinessSleepLess(int n) {
    return 'On short-sleep days you lift $n% less';
  }

  @override
  String readinessSleepMore(int n) {
    return 'Funny: on short-sleep days you lift $n% more';
  }

  @override
  String get kindSport => 'Sport';

  @override
  String get clearWorkouts => 'Delete history only';

  @override
  String get clearWorkoutsNone => 'There are no workouts to delete';

  @override
  String clearWorkoutsTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Delete $n workouts?',
      one: 'Delete 1 workout?',
    );
    return '$_temp0';
  }

  @override
  String get clearWorkoutsBody =>
      'Your history and records go. Custom workouts, exercises, photos, nutrition and settings stay. Export a backup first if you might want them back.';

  @override
  String get clearWorkoutsConfirm => 'Delete workouts';

  @override
  String get clearWorkoutsDone => 'Workouts deleted';

  @override
  String get reportTitle => 'Report';

  @override
  String get reportHint => 'Pick the dates and share it as a PDF or CSV';

  @override
  String get reportCustom => 'Other';

  @override
  String get reportPickRange => 'Choose dates';

  @override
  String get reportEmpty => 'Nothing logged between these dates.';

  @override
  String get reportKicker => 'TRAINING REPORT';

  @override
  String reportDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n days', one: '1 day');
    return '$_temp0';
  }

  @override
  String get reportWorkouts => 'WORKOUTS';

  @override
  String get reportPerWeek => 'PER WEEK';

  @override
  String get reportHours => 'HOURS';

  @override
  String get reportVsPrev => 'Percentages compare with the same number of days just before.';

  @override
  String get reportRecords => 'New records';

  @override
  String get reportLifts => 'Exercises';

  @override
  String get reportSessionsCol => 'DAYS';

  @override
  String get reportBestCol => 'BEST 1RM';

  @override
  String get reportChangeCol => 'CHANGE';

  @override
  String get reportBestHint =>
      'Best 1RM is estimated from your sets. Change compares the first and last day of the exercise in this report.';

  @override
  String get reportMuscles => 'Sets per muscle';

  @override
  String get reportBody => 'Body and recovery';

  @override
  String reportFood(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Nutrition · average of $n days',
      one: 'Nutrition · average of 1 day',
    );
    return '$_temp0';
  }

  @override
  String reportRecordsLine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n new records',
      one: '1 new record',
    );
    return '$_temp0';
  }

  @override
  String reportLiftsLine(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n exercises', one: '1 exercise');
    return '$_temp0';
  }

  @override
  String reportFoodLine(String kcal, int protein, int days) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days days', one: '1 day');
    return '$kcal and $protein g protein a day · $_temp0 logged';
  }

  @override
  String get reportSharePdf => 'Share PDF';

  @override
  String get reportShareCsv => 'Export CSV';

  @override
  String get reportChooseCsv => 'Choose which CSV files to share.';

  @override
  String get reportWeighIns => 'Weigh-ins';

  @override
  String get reportSessionDetails => 'Workout session details';

  @override
  String fastMinutes(int n) {
    return '$n min';
  }

  @override
  String fastHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n hours', one: '1 hour');
    return '$_temp0';
  }

  @override
  String get fastTracker => 'Fasting';

  @override
  String get fastLeft => 'Time left';

  @override
  String get fastDoneLabel => 'Goal reached';

  @override
  String get fastIdle => 'Start it after your last meal';

  @override
  String fastLast(String time) {
    return 'Last fast: $time';
  }

  @override
  String fastStreak(int n) {
    return '$n in a row';
  }

  @override
  String fastReached(String time) {
    return '$time past your goal';
  }

  @override
  String fastEndsAt(String time) {
    return 'Ends at $time';
  }

  @override
  String fastSince(String time) {
    return 'Since $time';
  }

  @override
  String get fastStartedAt => 'When did you start fasting?';

  @override
  String get fastStart => 'Start fast';

  @override
  String get fastEnd => 'End fast';

  @override
  String get fastCancel => 'Cancel this fast';

  @override
  String get fastThisWeek => 'Last 7 days';

  @override
  String get fastCount => 'Fasts';

  @override
  String get fastReachedCount => 'Reached';

  @override
  String get fastAverage => 'Average';

  @override
  String get fastHistory => 'Recent fasts';

  @override
  String get notifFastLiveChannel => 'Fasting in progress';

  @override
  String get notifFastLiveChannelWhy => 'A quiet countdown while you fast.';

  @override
  String get notifRecoveryChannel => 'Recovery timer';

  @override
  String get notifRecoveryChannelWhy => 'Tells you when a sauna or cold plunge phase is over';

  @override
  String get notifRecoveryLiveChannel => 'Recovery in progress';

  @override
  String get notifRecoveryLiveChannelWhy => 'Shows the running sauna or cold plunge timer.';

  @override
  String notifRecoveryGoalAt(String time) {
    return 'Goal at $time';
  }

  @override
  String get notifRecoveryGoal => 'Goal reached';

  @override
  String notifRecoveryPhaseNow(String done, String next) {
    return '$done over · $next now';
  }

  @override
  String get notifFastChannel => 'Fasting';

  @override
  String get notifFastChannelWhy => 'Tells you when your fast is done.';

  @override
  String get notifFastLiveTitle => 'Fasting';

  @override
  String notifFastLiveBody(String time) {
    return 'Until $time';
  }

  @override
  String get notifFastDoneTitle => 'Fast done';

  @override
  String notifFastDoneBody(int n) {
    return '$n hours done. You can eat again.';
  }

  @override
  String get newExerciseHint => 'Only the name is required';

  @override
  String get perfSetting => 'Performance';

  @override
  String get perfSheetHint => 'Nicer looks or less battery use';

  @override
  String get perfLite => 'Saver';

  @override
  String get perfLiteHint => 'No blur and calmer motion. For phones that struggle.';

  @override
  String get perfBalanced => 'Balanced';

  @override
  String get perfBalancedHint => 'Blur and animations without draining the battery.';

  @override
  String get perfMax => 'Maximum';

  @override
  String get perfMaxHintNoHz => 'Finer blur everywhere. For high-end phones.';

  @override
  String get perfCustom => 'Custom';

  @override
  String get perfTweak => 'Fine-tuning';

  @override
  String get perfFine => 'Fine blur';

  @override
  String get perfFineHint => 'Softer edges and a sharper backdrop behind sheets';

  @override
  String perfHz(int hz) {
    return 'Screen at $hz Hz';
  }

  @override
  String get perfHzHint => 'Everything scrolls smoother, at a little more battery';

  @override
  String get lowEndLiteBody => 'Saver mode will run smoother on it. You can change it any time in Settings.';

  @override
  String get lowEndLiteOn => 'Turn on Saver';

  @override
  String get dayOffHint => 'Keeps your streak, no reminder';

  @override
  String get dayOffMark => 'Mark as day off';

  @override
  String get dayOffTrained => 'I trained, just didn’t log it';

  @override
  String get dayOffSick => 'Illness';

  @override
  String get dayOffTravel => 'Travel';

  @override
  String get dayOffInjury => 'Injury';

  @override
  String get dayOffRest => 'Rest';

  @override
  String get altsTitle => 'Backups';

  @override
  String get altsHint => 'In case the machine is taken';

  @override
  String altsPickHint(int count) {
    return 'Pick up to $count for when the machine is taken';
  }

  @override
  String get placeDumbbells => 'Dumbbells';

  @override
  String get dumbbellsHint => 'The weight of one dumbbell';

  @override
  String get dumbbellOther => 'Another weight';

  @override
  String get tuneTitle => 'Today’s volume';

  @override
  String get tuneHint => 'How did each muscle feel? The sets adjust for next time.';

  @override
  String get tuneLess => 'Too little';

  @override
  String get tuneRight => 'Right';

  @override
  String get tuneMore => 'Too much';

  @override
  String tuneNext(String sets, String name) {
    return 'Next time: $sets of $name';
  }

  @override
  String get tuneSame => 'Stays the same next time';

  @override
  String get tuneSetting => 'Tune sets per muscle';

  @override
  String get tuneSettingHint => 'Rate each muscle after a workout';

  @override
  String insightLoad(int pct) {
    return '$pct % more sets than your usual week. Watch your recovery.';
  }

  @override
  String insightMuscle(String muscle, int days) {
    return '$muscle: $days days untouched.';
  }

  @override
  String insightPushHeavy(int a, int b) {
    return 'You push more than you pull: $a sets against $b in four weeks.';
  }

  @override
  String insightPullHeavy(int a, int b) {
    return 'You pull more than you push: $a sets against $b in four weeks.';
  }

  @override
  String insightStronger(String name, int pct) {
    return '$name: $pct % stronger than last month.';
  }

  @override
  String recapPull(String month) {
    return 'Keep pulling to see your $month';
  }

  @override
  String get recapRelease => 'Let go';

  @override
  String recapHi(String name) {
    return 'Hi, $name';
  }

  @override
  String recapReady(String month) {
    return 'Shall we see what you did in $month?';
  }

  @override
  String get recapGo => 'Let’s go';

  @override
  String recapEmpty(String month) {
    return 'No workouts in $month yet. Your first one opens this up.';
  }

  @override
  String get recapClose => 'Close';

  @override
  String get recapShare => 'Share';

  @override
  String get recapWorkoutsKicker => 'This month you trained';

  @override
  String recapWorkouts(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'workouts', one: 'workout');
    return '$_temp0';
  }

  @override
  String recapDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'On $n different days',
      one: 'On one day',
    );
    return '$_temp0';
  }

  @override
  String get recapTimeKicker => 'Time under the bar';

  @override
  String recapLongest(String time, String date) {
    return 'Longest session: $time, on $date';
  }

  @override
  String get recapVolumeKicker => 'You moved';

  @override
  String recapCars(int n, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Like lifting $count cars',
      one: 'Like lifting a car',
    );
    return '$_temp0';
  }

  @override
  String recapTop(String name, String volume) {
    return 'Most of it: $name, $volume';
  }

  @override
  String get recapMuscleKicker => 'Muscle of the month';

  @override
  String get recapRecordsKicker => 'New records';

  @override
  String recapNoRecords(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n sets', one: '1 set');
    return 'No records this time, but $_temp0 went in the bank.';
  }

  @override
  String get recapHabitKicker => 'Your moment';

  @override
  String recapHabitStart(String time) {
    return 'You usually start at $time';
  }

  @override
  String get recapShareKicker => 'Your month, ready to share';

  @override
  String get recapTickWorkouts => 'Workouts';

  @override
  String get recapTickTime => 'Time';

  @override
  String get recapTickVolume => 'Load';

  @override
  String get recapTickRecords => 'Records';

  @override
  String recapAvg(int n) {
    return '$n min per workout on average';
  }

  @override
  String get recapLiftKicker => 'Exercise of the month';

  @override
  String get recapBest => 'Best';

  @override
  String get recapTimes => 'Days';

  @override
  String get recapAvgLabel => 'Average';

  @override
  String recapCalendarLine(int workouts, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      workouts,
      locale: localeName,
      other: '$workouts workouts',
      one: '1 workout',
    );
    String _temp1 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days days', one: '1 day');
    return '$_temp0 on $_temp1';
  }

  @override
  String get recapFavLabel => 'Your day';

  @override
  String get recapTickSteps => 'Steps';

  @override
  String get recapTickFood => 'Food';

  @override
  String get recapCardioKicker => 'Cardio';

  @override
  String recapCardioTime(int minutes, int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n workouts', one: 'one workout');
    return '$minutes min across $_temp0';
  }

  @override
  String recapCardioCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cardio workouts',
      one: 'One cardio workout',
    );
    return '$_temp0';
  }

  @override
  String recapCardioTop(String name) {
    return 'Your go-to: $name';
  }

  @override
  String get recapStepsKicker => 'You walked';

  @override
  String get recapStepsWord => 'steps';

  @override
  String recapStepsAvg(String value) {
    return '$value a day on average';
  }

  @override
  String recapStepsBest(String value, String date) {
    return 'Best day: $value, $date';
  }

  @override
  String get recapFoodKicker => 'On your plate';

  @override
  String get recapLiftRest => 'Right behind it';

  @override
  String recapSameAs(String month) {
    return 'Same as in $month';
  }

  @override
  String recapMoreThan(String value, String month) {
    return '$value more than in $month';
  }

  @override
  String recapLessThan(String value, String month) {
    return '$value less than in $month';
  }

  @override
  String get recapTickSleep => 'Sleep';

  @override
  String get recapSleepKicker => 'You slept';

  @override
  String get recapSleepAvg => 'a night on average';

  @override
  String recapSleepBest(String value, String date) {
    return 'Best night: $value, $date';
  }

  @override
  String get recapCardSummary => 'Summary';

  @override
  String get recapCardCalendar => 'Calendar';

  @override
  String get recapCardLift => 'Exercise';

  @override
  String get recapPeakKicker => 'Your toughest session';

  @override
  String get recapTickPeak => 'Session';

  @override
  String get recapFreshKicker => 'First time this month';

  @override
  String recapFresh(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'new exercises', one: 'new exercise');
    return '$_temp0';
  }

  @override
  String get recapTickFresh => 'New';

  @override
  String get recapYearWorkoutsKicker => 'This year you trained';

  @override
  String get recapYearMuscleKicker => 'Muscle of the year';

  @override
  String get recapYearShareKicker => 'Your year, ready to share';

  @override
  String get recapYearLiftKicker => 'Exercise of the year';

  @override
  String get recapYearFreshKicker => 'First time this year';

  @override
  String get recapYearFoodStarKicker => 'Your food of the year';

  @override
  String recapBestMonth(String month, int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n workouts', one: '1 workout');
    return 'Best month: $month, with $_temp0';
  }

  @override
  String recapStreak(int n) {
    return '$n days in a row, your longest streak';
  }

  @override
  String recapYearAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n workouts', one: '1 workout');
    return 'A year ago: $_temp0';
  }

  @override
  String recapForgot(String muscle) {
    return 'Left out this month: $muscle';
  }

  @override
  String recapFoodProtein(int goal) {
    return 'protein a day · goal $goal g';
  }

  @override
  String recapFoodStarDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'On your plate $n days',
      one: 'On your plate 1 day',
    );
    return '$_temp0';
  }

  @override
  String get recapFoodProteinLabel => 'Protein · g/day';

  @override
  String get recapFoodGoalDays => 'Goal met';

  @override
  String get recapFoodWaterLabel => 'Water/day';

  @override
  String recapFoodTimes(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n days', one: '1 day');
    return '$_temp0';
  }

  @override
  String get recapFoodStarKicker => 'Your food of the month';

  @override
  String get notifSoundSetting => 'Notification sounds';

  @override
  String get notifSoundHint => 'Pick a sound for each reminder. From phone uses your own sounds.';

  @override
  String get notifSoundTrain => 'Workouts';

  @override
  String get notifSoundOther => 'Photos';

  @override
  String get notifSoundNormal => 'Normal';

  @override
  String get notifSoundPhone => 'From phone';

  @override
  String get notifSoundSilent => 'Silent';

  @override
  String get notifSoundPhoneHint => 'Tap one to hear it. It saves right away.';

  @override
  String get notifSoundMore => 'Another file…';

  @override
  String get notifSoundChange => 'Change';

  @override
  String get workoutNoteAdd => 'Pinned note: seat, grip, machine…';

  @override
  String get autoProgressSetting => 'Auto progression';

  @override
  String get autoProgressRowHint => 'Suggests your next weight';

  @override
  String get autoProgressOff => 'Off';

  @override
  String get autoProgressWeight => 'Add weight';

  @override
  String get autoProgressReps => 'Add reps';

  @override
  String get autoProgressHint =>
      'Add weight: heavier once you hit every rep. Add reps: up to 12 first, then heavier from 8.';

  @override
  String get noteFolders => 'Folders';

  @override
  String get foodArchivedToast => 'Food archived';

  @override
  String get planArchivedToast => 'Plan archived';

  @override
  String get voiceSetting => 'Workout voice';

  @override
  String get voiceSettingHint => 'Says your next set out loud';

  @override
  String voiceRest(String time) {
    return 'Rest $time.';
  }

  @override
  String voiceNext(String name, String load) {
    return 'Next: $name, $load.';
  }

  @override
  String voiceLoad(int reps, String weight) {
    String _temp0 = intl.Intl.pluralLogic(reps, locale: localeName, other: '$reps reps', one: '1 rep');
    return '$_temp0 at $weight';
  }

  @override
  String voiceReps(int reps) {
    String _temp0 = intl.Intl.pluralLogic(reps, locale: localeName, other: '$reps reps', one: '1 rep');
    return '$_temp0';
  }

  @override
  String get voiceGo => 'Let\'s go!';

  @override
  String get deloadSetting => 'Deload week';

  @override
  String get deloadOff => 'Never';

  @override
  String deloadEvery(int weeks) {
    return 'Every $weeks weeks';
  }

  @override
  String get deloadHint =>
      'One easier week: half the sets, 10 % less weight. It doesn’t count for progression.';

  @override
  String get deloadRowHint => 'An easy week every few weeks';

  @override
  String get deloadNow => 'Deload week';

  @override
  String deloadIn(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'In $weeks weeks',
      one: 'Next week',
      zero: 'This week',
    );
    return '$_temp0';
  }

  @override
  String get deloadSkip => 'Train as usual';

  @override
  String get voiceSheetTitle => 'How the voice works';

  @override
  String get voicePointRest => 'Says the rest time and what comes next';

  @override
  String get voicePointCount => 'Counts 3, 2, 1 at the end of the rest';

  @override
  String get voicePointPhone => 'Plays over your music';

  @override
  String get voiceTry => 'Try the voice';

  @override
  String get voiceNoEngine => 'Your phone has no voice engine turned on.';

  @override
  String get voiceNoLang => 'Your language’s voice is missing. Download it in your phone’s voice settings.';

  @override
  String get voiceOpenSettings => 'Voice settings';

  @override
  String voiceMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String voiceSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seconds',
      one: '1 second',
    );
    return '$_temp0';
  }

  @override
  String get voiceAnd => 'and';

  @override
  String get repRecordsTitle => 'Best weight by reps';

  @override
  String get lightSession => 'Light session';

  @override
  String get lightSessionNote => 'Doesn’t count for progression';

  @override
  String get lightSessionOff => 'Turn off';

  @override
  String get repsLeftCol => 'REPS L';

  @override
  String get repsRightCol => 'REPS R';

  @override
  String get repsLeftTitle => 'LEFT REPS';

  @override
  String get repsRightTitle => 'RIGHT REPS';

  @override
  String sidesReps(int l, int r) {
    return 'L$l R$r';
  }

  @override
  String get progSchemeTitle => 'Weight progression';

  @override
  String get groupMoveUp => 'Move group up';

  @override
  String get groupMoveDown => 'Move group down';

  @override
  String get mealAiRow => 'Ask an AI';

  @override
  String get mealAiTitle => 'Meals with AI';

  @override
  String get mealAiStepAsk => 'Ask';

  @override
  String get mealAiStepPaste => 'Paste';

  @override
  String get mealAiWholeDay => 'Whole day';

  @override
  String get mealAiTarget => 'Target';

  @override
  String mealAiLeft(String kcal, int protein) {
    return 'You have $kcal and $protein g of protein left today';
  }

  @override
  String get mealAiStyle => 'Your taste';

  @override
  String get mealAiTagProtein => 'High protein';

  @override
  String get mealAiTagVeggie => 'Vegetarian';

  @override
  String get mealAiTagVegan => 'Vegan';

  @override
  String get mealAiTagNoGluten => 'Gluten free';

  @override
  String get mealAiTagNoLactose => 'Lactose free';

  @override
  String get mealAiTagQuick => 'Quick';

  @override
  String get mealAiTagNoCook => 'No cooking';

  @override
  String get mealAiTagCheap => 'Budget';

  @override
  String get mealAiNotesHint => 'I have at home… I don’t like… allergies…';

  @override
  String get mealAiOptions => 'Options';

  @override
  String get mealAiCopy => 'Copy request';

  @override
  String get mealAiCopied => 'Request copied';

  @override
  String get mealAiCopiedHint => 'Paste it into your AI and come back here with the answer';

  @override
  String get mealAiShowText => 'See the request';

  @override
  String get mealAiHideText => 'Hide the request';

  @override
  String get mealAiPasteHint => 'Paste the AI’s answer here';

  @override
  String get mealAiReview => 'Review answer';

  @override
  String get mealAiUnreadable => 'I couldn’t find any food in that text';

  @override
  String get mealAiUnreadableHint => 'Ask the AI for only the JSON, in one code block.';

  @override
  String get mealAiCopyFix => 'Copy that sentence';

  @override
  String mealAiOption(int n) {
    return 'Option $n';
  }

  @override
  String mealAiAddTo(String meal) {
    return 'Add to $meal';
  }

  @override
  String get mealAiAddDay => 'Add to today';

  @override
  String get mealAiAddPick => 'Add';

  @override
  String mealAiAdded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n foods added',
      one: '1 food added',
    );
    return '$_temp0';
  }

  @override
  String get mealAiSaveRecipe => 'Save as a recipe';

  @override
  String get mealAiSavePlan => 'Save as a plan';

  @override
  String get mealAiRecipeSaved => 'Recipe saved';

  @override
  String get mealAiPlanSaved => 'Plan saved';

  @override
  String get mealAiFlagEstimated => 'Estimated by the AI';

  @override
  String get mealAiFlagAdjusted => 'Calories fixed to match the macros';

  @override
  String get mealAiFlagDoubtful => 'Doesn’t add up, check it';

  @override
  String get mealAiFlagNoValues => 'No nutrition values';

  @override
  String get mealAiFlagNoAmount => 'No amount given';

  @override
  String get mealAiTruncated => 'The answer looks cut off. I kept the complete foods.';

  @override
  String get mealAiAmount => 'Amount';

  @override
  String mealAiTargetLine(String kcal) {
    return 'Target $kcal';
  }

  @override
  String get mealAiNothingChosen => 'Turn on at least one food';

  @override
  String get cholesterolLabel => 'Cholesterol';

  @override
  String get mealAiFlagMatched => 'Same as a food you saved';

  @override
  String get mealAiNotSame => 'Not the same';

  @override
  String get homeOrderRow => 'Order of sections';

  @override
  String get homeOrderHint => 'Hold and drag';

  @override
  String get equipNew => 'New';

  @override
  String get equipNewTitle => 'New equipment';

  @override
  String get equipNewHint => 'e.g. Weight belt';

  @override
  String get homeOrderWeekdays => 'Week checks';

  @override
  String get repsMaxTitle => 'Reps up to';

  @override
  String get repsRangeHint => 'Long press the reps to set a range like 8-12.';

  @override
  String get repsRangeClear => 'Remove range';

  @override
  String get noteLinkAdd => 'Add link';

  @override
  String get noteLinkEdit => 'Edit link';

  @override
  String get noteLinkNameHint => 'Name';

  @override
  String get noteLinkUrlHint => 'Web address';

  @override
  String get noteLinkInvalid => 'That address doesn’t look right';

  @override
  String get changeRest => 'Rest between exercises';

  @override
  String get sideRest => 'Rest between sides';

  @override
  String get gfxCompat => 'Compatible graphics';

  @override
  String get gfxCompatHint => 'For phones where letters look broken';

  @override
  String get gfxRestartTitle => 'Restart GymMane?';

  @override
  String get gfxRestartBody =>
      'It closes and opens again to change how it draws the screen. Nothing you saved is lost.';

  @override
  String get gfxRestart => 'Restart';

  @override
  String get webSynced => 'Updated with changes from another device';

  @override
  String get webSyncedPhone => 'Your phone’s changes are in';

  @override
  String get webOwnServer => 'Your server, your rules';

  @override
  String get webOwnServerWhy => 'No accounts and no third-party cloud. Your data lives where you run it.';

  @override
  String get webServerSaved => 'Saved on your server';

  @override
  String get webServerOffline => 'Can’t reach your server';

  @override
  String get webServerLocal => 'Saved in this browser';

  @override
  String get webServerTitle => 'Your server';

  @override
  String webPhoneLast(String date) {
    return 'Last copy from your phone: $date';
  }

  @override
  String get webPhoneNone => 'No copy from your phone yet';

  @override
  String get webPhoneScan => 'Get from phone';

  @override
  String get webPhoneExport => 'Send to phone';

  @override
  String get webPhoneExportDone => 'Left in the shared folder. Your phone brings it in when it syncs';

  @override
  String get webPhoneImported => 'Your phone’s changes are in';

  @override
  String get webPhoneNothing => 'Nothing new from your phone';

  @override
  String get webPhoneHow =>
      'Turn on automatic backups on your phone into a folder you sync with Syncthing. The server and the phone bring in each other’s changes on their own, and merging never deletes anything.';

  @override
  String get webPhoneGuide => 'How to set it up';

  @override
  String get webSignOut => 'Sign out';

  @override
  String get wearSyncTitle => 'Phone';

  @override
  String get wearSyncNever => 'Not synced yet';

  @override
  String wearSyncLast(String when) {
    return 'Synced $when';
  }

  @override
  String wearSyncWaiting(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n workouts waiting to go to the phone',
      one: '1 workout waiting to go to the phone',
    );
    return '$_temp0';
  }

  @override
  String get wearSyncNow => 'Sync now';

  @override
  String get wearSyncHow => 'On your phone, turn on Settings › Wear OS watch and open GymMane on both.';

  @override
  String get routinesOrder => 'Reorder workouts';

  @override
  String get routinesOrderHint => 'Drag to change the order they show in.';

  @override
  String get webPhoneOff => 'Phone sync is off on this server';

  @override
  String get autoBackupSync => 'Sync now';

  @override
  String get autoBackupMerged => 'Changes from your other devices are in';

  @override
  String get autoBackupShareHint => 'Share this folder with Syncthing to keep your devices in sync.';

  @override
  String get autoBackupKeepSync => 'Keep devices in sync';

  @override
  String get autoBackupKeepSyncHint => 'Saves after each change';

  @override
  String get webPhoneFolder => 'Shared folder';

  @override
  String get webPhoneFolderHow =>
      'Chosen when you install the server. To change it, set GYMMANE_SYNC in the server’s .env file and restart it.';

  @override
  String get webPhoneOffHow =>
      'To turn it on, remove GYMMANE_SYNC=off from the server’s .env file and restart it.';

  @override
  String webPhoneDevices(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n phones synced',
      one: '1 phone synced',
      zero: 'No phone has synced yet',
    );
    return '$_temp0';
  }

  @override
  String webPhoneError(String error) {
    return 'Couldn’t read the folder: $error';
  }

  @override
  String get foodAiRow => 'Fill in with an AI';

  @override
  String get foodAiRowHint => 'From a label, a screenshot or a link';

  @override
  String get foodAiTitle => 'Food with AI';

  @override
  String get foodAiHow =>
      'Copy the request into any AI with a photo of the label, then paste its answer here.';

  @override
  String get foodAiCheck => 'Check the values before saving.';

  @override
  String get foodAiFill => 'Fill in the food';

  @override
  String get foodAiFilled => 'Food filled in';

  @override
  String get foodAiFilledHint => 'Check the values before saving';

  @override
  String get fastAdd => 'Add a past fast';

  @override
  String get fastAddTitle => 'Add a fast';

  @override
  String get fastEditTitle => 'Edit fast';

  @override
  String get fastStartRow => 'Start';

  @override
  String get fastEndRow => 'End';

  @override
  String get fastEndedAt => 'When did you end it?';

  @override
  String fastLasted(String time) {
    return 'Lasted $time';
  }

  @override
  String get fastErrFuture => 'The end can’t be later than now';

  @override
  String get fastErrOrder => 'The end has to come after the start';

  @override
  String get fastErrShort => 'A fast lasts at least 10 minutes';

  @override
  String get fastErrOverlap => 'It overlaps another fast';

  @override
  String get fastSaved => 'Fast saved';

  @override
  String get fastAdjust => 'Adjust';

  @override
  String get keepCounting => 'Keep counting';

  @override
  String get keepCountingHint => 'Beeps at your time, then keeps counting';

  @override
  String get holdOvertime => 'Extra time';

  @override
  String get pairSetting => 'Pair of dumbbells';

  @override
  String get pairSettingHint => 'Log the weight of one. Volume counts both.';

  @override
  String get helpCommon => 'Common questions';

  @override
  String get helpQuestions => 'Questions';

  @override
  String get helpNoResults => 'Nothing matches that. Try another word';

  @override
  String get helpLbQ => 'Can I use lb for just one exercise?';

  @override
  String get helpSupersetQ => 'How do I make a superset?';

  @override
  String get helpSupersetA =>
      'While you change a workout, tap the link between two exercises to chain them. Tap it again to turn the pair into a jump set, which rests between the two.';

  @override
  String get helpRangeQ => 'How do I set a rep range like 8-12?';

  @override
  String get helpRangeA => 'While you change a workout, long press the reps.';

  @override
  String get helpRestQ => 'Can each exercise have its own rest?';

  @override
  String helpRestA(String settings, String rest, String section) {
    return 'Yes: open the exercise › $settings › $rest. Your default rest is in Settings › $section.';
  }

  @override
  String get helpSidesQ => 'How do I log left and right separately?';

  @override
  String helpSidesA(String settings, String sides) {
    return 'Open the exercise › $settings › $sides.';
  }

  @override
  String get helpPairQ => 'Dumbbells: do I log one or both?';

  @override
  String helpPairA(String pair) {
    return 'One. Turn on “$pair” in the exercise’s settings and the volume counts both.';
  }

  @override
  String get helpKeepQ => 'Can a timed set keep going past the time?';

  @override
  String helpKeepA(String keep) {
    return 'Yes: turn on “$keep” in the exercise’s settings. It beeps at your time and keeps counting until you go on.';
  }

  @override
  String get helpDayOffQ => 'How do I mark a rest, sick or travel day?';

  @override
  String get helpDayOffA =>
      'In Progress, tap the three dots, Past workouts, then the day. Your streak and the reminder leave it alone.';

  @override
  String get helpImportQ => 'Can I bring my workouts from Hevy, Strong or another app?';

  @override
  String helpImportA(String section, String row) {
    return 'Yes: Settings › $section › $row. It also reads FitNotes, Fitbod, JEFIT, StrongLifts, Liftosaur and Lyfta.';
  }

  @override
  String get helpPhoneQ => 'How do I move my data to a new phone?';

  @override
  String helpPhoneA(String section, String import) {
    return 'Export a copy in Settings › $section and open it on the new phone with “$import”.';
  }

  @override
  String get helpSlowQ => 'The app feels slow on my phone';

  @override
  String helpSlowA(String section, String perf, String lite) {
    return 'Settings › $section › $perf › $lite. It turns off blur, the heaviest part.';
  }

  @override
  String get helpStreakQ => 'Why did my streak break?';

  @override
  String helpStreakA(String section, String row) {
    return 'A planned day without a workout breaks it, a rest day of your course doesn’t. Mark a day off under Past workouts, or turn on Settings › $section › $row so only your weekly goal counts.';
  }

  @override
  String get helpPlatesQ => 'How many plates go on the bar?';

  @override
  String get helpFastQ => 'I forgot to end my fast';

  @override
  String helpFastA(String adjust) {
    return 'End it and tap “$adjust” on the notice, or tap the fast in the fasting sheet to change its times.';
  }

  @override
  String get helpRecoveryQ => 'Is sauna, cold and breath holding safe for me?';

  @override
  String get helpRecoveryA =>
      'Drink water, get out if you feel dizzy and never do intense cold alone. Hold your breath only sitting or lying down, never in water or while driving. If you have a heart or blood pressure condition, ask your doctor first.';

  @override
  String get helpGo => 'Show me';

  @override
  String get helpHomeOrderQ => 'Can I change the order of Home?';

  @override
  String helpHomeOrderA(String section, String row) {
    return 'Yes: Settings › $section › “$row”. Hold and drag the sections, or turn off the ones you don’t use.';
  }

  @override
  String get helpPickQ => 'Can I pick several exercises at once?';

  @override
  String get helpPickA =>
      'Yes: in Exercises, hold one, then tap the others. Play starts them, Save keeps them as a workout.';

  @override
  String get helpCustomQ => 'Can I create my own exercise?';

  @override
  String helpCustomA(String button) {
    return 'Yes: in Exercises, tap “$button”. You pick its name, muscles and equipment, and it works like any other.';
  }

  @override
  String get helpWarmupQ => 'Can the app add warm-up sets for me?';

  @override
  String get helpPassQ => 'Can I keep my gym membership card in the app?';

  @override
  String helpPassA(String row, String section) {
    return 'Yes: “$row” in Settings › $section. It shows the barcode or QR code to scan at the door.';
  }

  @override
  String get helpStepsQ => 'Why don’t I see my steps?';

  @override
  String get helpNfcQ => 'Can I start my workout by tapping my phone?';

  @override
  String helpNfcA(String row, String section) {
    return 'Yes, with an NFC sticker: “$row” in Settings › $section. Stick it at the gym and tapping it opens today’s workout.';
  }

  @override
  String get helpCleanQ => 'How do I make the Nutrition screen cleaner?';

  @override
  String helpCleanA(String button) {
    return 'On Nutrition, tap ••• and then “$button”. Turn off what you don’t track.';
  }

  @override
  String get wearSyncAllow => 'Allow Bluetooth';

  @override
  String get wearSyncSearching => 'Looking for the phone…';

  @override
  String get wearSyncNotFound => 'Phone not found';

  @override
  String get wearSyncBluetoothOff => 'Bluetooth is off';

  @override
  String get watchRow => 'Wear OS watch';

  @override
  String get watchTitle => 'Wear OS watch';

  @override
  String get watchSubtitle => 'Your workouts on your wrist, and back on your phone';

  @override
  String get watchPoint1 => 'Install GymMane on the watch';

  @override
  String get watchPoint1Body => 'It’s the same app as on the phone. Tap to see the install guide.';

  @override
  String get watchPoint2 => 'Open GymMane on both';

  @override
  String get watchPoint2Body => 'They sync on their own over Bluetooth.';

  @override
  String get watchPoint3 => 'Train with the watch';

  @override
  String get watchPoint3Body => 'It reaches the phone the next time both are open.';

  @override
  String get watchUse => 'Sync with the watch';

  @override
  String get watchUseHint => 'Only if you have a watch. It asks to use Bluetooth';

  @override
  String get watchTurnOnBluetooth => 'Turn on Bluetooth';

  @override
  String get watchSyncNow => 'Sync now';

  @override
  String get watchSearching => 'Looking for the watch…';

  @override
  String get watchSearchingHint => 'Open GymMane on the watch if it isn’t open yet.';

  @override
  String get watchBluetoothOff => 'Bluetooth is off.';

  @override
  String get watchNotFound => 'Couldn’t find the watch. Open GymMane on it and try again.';

  @override
  String get watchNever => 'Not synced yet.';

  @override
  String watchLast(String when) {
    return 'Synced $when.';
  }

  @override
  String watchLastWith(String name, String when) {
    return 'Synced with $name $when.';
  }

  @override
  String get watchTip => 'Not tested on every watch yet.';

  @override
  String get vitaminsTitle => 'Vitamins and minerals';

  @override
  String get ironLabel => 'Iron';

  @override
  String get potassiumLabel => 'Potassium';

  @override
  String vitaminsCoverage(int known, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total foods', one: '1 food');
    return 'Vitamins known for $known of $_temp0';
  }

  @override
  String get qsRow => 'Quick Settings tiles';

  @override
  String get qsRowHint => 'Today’s workout from the top panel';

  @override
  String get qsTitle => 'Quick Settings tiles';

  @override
  String get qsSubtitle => 'One tap from the top of your phone';

  @override
  String get qsToday => 'Today’s workout';

  @override
  String get qsTodayHint => 'Opens what’s planned for today';

  @override
  String get qsPass => 'Gym pass';

  @override
  String qsPassHint(String name) {
    return 'Opens $name so you can scan it at the door';
  }

  @override
  String get qsPassNone => 'Add your gym pass first';

  @override
  String get qsRest => 'Rest day';

  @override
  String get qsAdd => 'Add';

  @override
  String get qsAdded => 'Added';

  @override
  String get qsManual => 'Pull down Quick Settings, tap the pencil and drag the GymMane tile into yours.';

  @override
  String get qsPassUse => 'Open from Quick Settings';

  @override
  String get qsPassUseHint => 'The Quick Settings tile opens this pass';

  @override
  String get measureNoteHint => 'Note (optional)';

  @override
  String get bpHigh => 'Systolic';

  @override
  String get bpLow => 'Diastolic';

  @override
  String get bpPulse => 'Pulse';

  @override
  String get bpPulseAdd => '+ Pulse';

  @override
  String get recoveryTitle => 'Recovery';

  @override
  String get recoverySettingHint => 'Sauna, cold, breathing';

  @override
  String get recoveryKindSauna => 'Sauna';

  @override
  String get recoveryKindCold => 'Cold plunge';

  @override
  String get recoveryKindContrast => 'Contrast';

  @override
  String get recoveryKindBreath => 'Breathing';

  @override
  String get recoveryHeat => 'Heat';

  @override
  String get recoveryCold => 'Cold';

  @override
  String get recoveryRecent => 'Latest';

  @override
  String get recoveryMinutes => 'Minutes';

  @override
  String get recoveryTemp => 'Temperature';

  @override
  String get recoveryRounds => 'Rounds';

  @override
  String get recoveryAdd => 'Add';

  @override
  String get recoveryDeleteTitle => 'Delete this entry?';

  @override
  String recoveryRoundsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n rounds', one: '1 round');
    return '$_temp0';
  }

  @override
  String get breathIn => 'Breathe in';

  @override
  String get breathHold => 'Hold';

  @override
  String get breathOut => 'Breathe out';

  @override
  String get breathRest => 'Rest';

  @override
  String get breathBox => 'Box';

  @override
  String get breathRelax => 'Relax';

  @override
  String get breathEven => 'Even';

  @override
  String get breathStart => 'Start';

  @override
  String get breathDone => 'Done';

  @override
  String get mealAiNoData => 'The AI answered in words, with no data';

  @override
  String get mealAiNoDataHint => 'Paste the whole request again, or describe the meal in one sentence.';

  @override
  String get mealAiCutOff => 'The answer got cut off';

  @override
  String get mealAiCutOffHint => 'Ask it to send the rest, or to answer with fewer foods.';

  @override
  String get recoveryGoal => 'Goal';

  @override
  String get recoveryRest => 'Rest';

  @override
  String get recoveryTooShort => 'Under 10 seconds, so it wasn’t saved';

  @override
  String get recoveryStart => 'Start timer';

  @override
  String get recoveryJustLog => 'Log without the timer';

  @override
  String get recoveryWhen => 'When';

  @override
  String get recoveryWhenHelp => 'When was the session?';

  @override
  String get recoveryErrFuture => 'That time hasn’t come yet';

  @override
  String recoveryRoundOf(int n, int total) {
    return 'Round $n of $total';
  }

  @override
  String get recoveryPause => 'Pause';

  @override
  String get recoveryResume => 'Resume';

  @override
  String get recoveryNext => 'Next';

  @override
  String get recoveryFinish => 'Finish';

  @override
  String get recoveryOvertime => 'Extra';

  @override
  String get recoveryFeel => 'How did it feel?';

  @override
  String get recoveryFeelLow => 'Worse';

  @override
  String get recoveryFeelHigh => 'Better';

  @override
  String get recoveryGoalHeat => 'Heat goal (minutes a week)';

  @override
  String get recoveryGoalCold => 'Cold goal (minutes a week)';

  @override
  String recoveryOfGoal(int min) {
    return 'of $min min this week';
  }

  @override
  String recoveryBestCold(String time) {
    return 'Longest cold: $time';
  }

  @override
  String recoveryBestHold(String time) {
    return 'Longest hold: $time';
  }

  @override
  String get breathRetention => 'Retention';

  @override
  String breathRetentionHow(int breaths, int rounds) {
    return 'Sit or lie down. $breaths deep breaths, then breathe out and hold as long as is comfortable. $rounds rounds.';
  }

  @override
  String get breathFast => 'Breathe deep';

  @override
  String get breathHoldOut => 'Breathe out and hold';

  @override
  String get breathRelease => 'Breathe';

  @override
  String get breathRecover => 'Breathe in and hold';

  @override
  String get bodyLoadSetting => 'Count your body weight';

  @override
  String get bodyLoadSettingHint => 'Volume includes your body weight. Records don’t.';

  @override
  String get lengthUnitsLabel => 'Height';

  @override
  String get workoutFullView => 'Full view';

  @override
  String routineRepeatTag(int n, int total) {
    return 'Block $n of $total';
  }

  @override
  String get routineAddAgain => 'Add again';

  @override
  String get routineAddAgainHint => 'Do it again later in this workout';

  @override
  String get routineAddedAgain => 'Added again at the end';

  @override
  String get routineAddedAgainHint => 'Drag it to where you do it';

  @override
  String get restGlowSetting => 'Screen glow when rest ends';

  @override
  String get healthAddReading => 'Add a reading';

  @override
  String get reportKindSummary => 'Summary';

  @override
  String get reportKindSummaryHint => 'Totals, records and averages';

  @override
  String get reportKindTraining => 'Training';

  @override
  String get reportKindTrainingHint => 'Every workout set by set, for your coach';

  @override
  String get reportKindNutrition => 'Nutrition';

  @override
  String get reportKindNutritionHint => 'Goals, daily totals and every meal';

  @override
  String get reportKindFull => 'Everything';

  @override
  String get reportKindFullHint => 'Day by day';

  @override
  String get reportKindFullNoFoodHint => 'Day by day';

  @override
  String get reportKickerTraining => 'DETAILED TRAINING REPORT';

  @override
  String get reportKickerNutrition => 'NUTRITION REPORT';

  @override
  String get reportKickerFull => 'COMPLETE REPORT';

  @override
  String get reportWorkoutLog => 'Workout log';

  @override
  String get reportFoodLog => 'Food log';

  @override
  String get reportDayByDay => 'Day by day';

  @override
  String get reportGoalsLabel => 'Daily goal';

  @override
  String get reportGoalsRest => 'Goal on rest days';

  @override
  String get reportKcalOnTarget => 'Days within 10 % of the calorie goal';

  @override
  String get reportProteinMet => 'Days reaching the protein goal';

  @override
  String get reportDailyTotals => 'Daily totals';

  @override
  String get reportDateCol => 'DATE';

  @override
  String reportReadings(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n readings', one: '1 reading');
    return '$_temp0';
  }

  @override
  String get reportHealthAvg => 'Health · daily average';

  @override
  String get reportBodyHealth => 'Body and health';

  @override
  String get reportCopyMarkdown => 'Copy as Markdown';

  @override
  String reportDetailCap(int n) {
    return 'Detailed reports cover up to $n days, ending on the last day you chose.';
  }

  @override
  String get nutritionCopyDay => 'Copy the day';

  @override
  String get nutritionCopyFood => 'Food only';

  @override
  String get nutritionCopyFoodHint => 'Meals, foods, calories and macros';

  @override
  String get nutritionCopyAll => 'The whole day';

  @override
  String get nutritionCopyAllHint => 'Also your workout, weight and health data';

  @override
  String get routineGroupHint => 'A folder for your workouts';

  @override
  String get trendFullView => 'Full view';

  @override
  String get trendTop => 'Heaviest set';

  @override
  String get trendTopAssisted => 'Least assistance';

  @override
  String get trendReps => 'Most reps';

  @override
  String get trendVolume => 'Volume';

  @override
  String get trendTotalReps => 'Total reps';

  @override
  String get trendSlope => 'Trend';

  @override
  String get trendFlat => 'Steady';

  @override
  String trendUpMonth(String v) {
    return 'Up about $v a month';
  }

  @override
  String trendDownMonth(String v) {
    return 'Down about $v a month';
  }

  @override
  String trendUpWeek(String v) {
    return 'Up about $v a week';
  }

  @override
  String trendDownWeek(String v) {
    return 'Down about $v a week';
  }

  @override
  String get trendFlatLine => 'Steady over this period';

  @override
  String trendPerMonth(String v) {
    return '$v/mo';
  }

  @override
  String trendPerWeek(String v) {
    return '$v/wk';
  }

  @override
  String get trendNeedMore => 'Log it a couple more times in this period to see a trend.';

  @override
  String get muscleGoalsHint => 'Hard sets a week. Pick a level, then adjust any muscle.';

  @override
  String get muscleGoalsAll => 'All muscles';

  @override
  String get muscleLevelKeep => 'Maintain';

  @override
  String get muscleLevelLight => 'Light';

  @override
  String get muscleLevelStandard => 'Standard';

  @override
  String get muscleLevelHigh => 'High';

  @override
  String get muscleLevelMax => 'Very high';

  @override
  String get muscleGoalsWeek => 'Per week';

  @override
  String get muscleGoalsMonth => 'Per month';

  @override
  String get muscleGoalOff => 'Not training it';

  @override
  String get muscleGoalReset => 'Same as all';

  @override
  String get bodyShareSetting => 'Share of body weight';

  @override
  String get bodyShareHint => 'How much of your weight you move. Push-ups are about 65 %, pull-ups 100 %.';

  @override
  String bodyShareCustom(int percent) {
    return 'Your own · tap to go back to $percent %';
  }

  @override
  String get trendChange => 'Change in this period';

  @override
  String get trendCount => 'Entries';

  @override
  String get trendLow => 'Lowest';

  @override
  String get dayTapHint => 'Tap an exercise or the time to fix it.';

  @override
  String get forgotEndTitle => 'Forgot to finish?';

  @override
  String forgotEndBody(String time) {
    return 'Your last set was at $time. End the workout there?';
  }

  @override
  String forgotEndAction(String time) {
    return 'End at $time';
  }

  @override
  String get scanRow => 'Scan a barcode';

  @override
  String get scanRowHint => 'With GymMane Scanner';

  @override
  String get scannerTitle => 'GymMane Scanner';

  @override
  String get scannerKicker => 'Community app · not part of GymMane';

  @override
  String get scannerBody => 'Scan a barcode and it sends you the food, ready to check.';

  @override
  String get scannerBody2 => 'It looks products up online, so it lives in its own app.';

  @override
  String get scannerGet => 'Get GymMane Scanner';

  @override
  String get useRuler => 'Use the ruler';

  @override
  String get aiSetting => 'Features with AI';

  @override
  String get importPasteHintNoAi => 'Paste a shared workout, JSON or CSV';

  @override
  String get momentAddNote => 'Add a note';

  @override
  String get momentNoteTitle => 'Photo note';

  @override
  String get momentNoteHint => 'Pump, lighting, time of day…';

  @override
  String get saveChangesPickBody => 'Pick the changes to keep for next time.';

  @override
  String get hevyPasteRow => 'Paste a workout from Hevy';

  @override
  String get hevyPasteHint => 'In Hevy, share the workout as text, copy it and paste it here.';

  @override
  String get hevyPasteNothing => 'No sets in this text yet.';

  @override
  String get hevyImport => 'Add to history';

  @override
  String get saveToMyFoods => 'Save to My foods';

  @override
  String get savedToMyFoods => 'Saved to My foods';

  @override
  String get feelTitle => 'How did it go?';

  @override
  String get feelStars => 'Rating';

  @override
  String get feelStrain => 'Effort';

  @override
  String get strainLevel1 => 'Easy';

  @override
  String get strainLevel2 => 'Comfortable';

  @override
  String get strainLevel3 => 'Hard';

  @override
  String get strainLevel4 => 'Very hard';

  @override
  String get strainLevel5 => 'All out';

  @override
  String get inYourRoutines => 'In Custom workouts';

  @override
  String get progEffortCap => 'Max effort';

  @override
  String nextTough(String cap) {
    return 'same weight: last time went past $cap';
  }

  @override
  String get tplCalisPush =>
      'From easy push-ups to one arm. Start at Level 1, two or three days a week with a day off in between.';

  @override
  String get tplCalisPull =>
      'From rows and hangs to pull-ups. Start at Level 1, two or three days a week with a day off in between.';

  @override
  String get tplCalisSquat =>
      'From deep squats to one leg. Start at Level 1, two or three days a week with a day off in between.';

  @override
  String get holdToFinish => 'Hold to finish';

  @override
  String get arrangeAction => 'Arrange';

  @override
  String get arrangeTitle => 'Arrange this workout';

  @override
  String get arrangeSpread => 'Spread the muscles';

  @override
  String get arrangeSpreadHint => 'Reorders so the same muscle doesn’t come twice in a row';

  @override
  String get arrangePair => 'Make supersets';

  @override
  String get arrangePairHint => 'Links back-to-back exercises that share no muscle';

  @override
  String get arrangeSpreadDone => 'Workout reordered';

  @override
  String arrangePairDone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n supersets made',
      one: '1 superset made',
    );
    return '$_temp0';
  }

  @override
  String get arrangeNothing => 'Already in good order';

  @override
  String get wearHeartLive => 'Heart rate during workouts';

  @override
  String bpReadings(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n readings',
      one: '1 reading',
      zero: 'No readings yet',
    );
    return '$_temp0';
  }

  @override
  String get bpNormal => 'Normal';

  @override
  String get bpElevated => 'Elevated';

  @override
  String get bpStage1 => 'High · stage 1';

  @override
  String get bpStage2 => 'High · stage 2';

  @override
  String get bpCrisis => 'Very high';

  @override
  String get bpInNormal => 'Normal readings';

  @override
  String bpShare(int a, int b) {
    return '$a of $b';
  }

  @override
  String get bpAvgPulse => 'Average pulse';

  @override
  String get bpEmpty => 'Log your first reading';

  @override
  String get bpDeleteTitle => 'Delete this reading?';

  @override
  String get historyAsRoutine => 'Save as a workout';

  @override
  String get historyAllWarmup => 'Mark all as warm-up';

  @override
  String get historyUnmarkWarmup => 'Undo warm-up';

  @override
  String get openExerciseSettings => 'Exercise settings';

  @override
  String get hcSection => 'Health Connect';

  @override
  String get hcFoodWrite => 'Save your meals';

  @override
  String get hcFoodWriteHint => 'Also sends the last 30 days';

  @override
  String get monthlyAvgTitle => 'Monthly average';

  @override
  String get yearlyAvgTitle => 'Yearly average';

  @override
  String get weightDeleteTitle => 'Delete this weigh-in?';

  @override
  String get filterPinHint => 'Hold a filter to pin it to the bar';

  @override
  String get filterUnpinned => 'Unpinned from the bar';

  @override
  String get voicePointStart => 'Tells you the first set';

  @override
  String get dayStartSetting => 'Day starts';

  @override
  String get dayStartMidnight => 'Midnight';

  @override
  String get dayStartHint => 'Anything logged before this hour counts for the day before.';

  @override
  String get progScheme => 'Set scheme';

  @override
  String get progSchemeStraight => 'Straight';

  @override
  String get progSchemeTop => 'Top set';

  @override
  String get progSchemePyramid => 'Pyramid';

  @override
  String get progSchemeTopHint => 'One heavy set, then lighter ones. The heavy one decides when to go up.';

  @override
  String get progSchemePyramidHint =>
      'Each set lighter with 2 more reps. The first one decides when to go up.';

  @override
  String get progSchemeDrop => 'Lighter sets';

  @override
  String get progSchemeNext => 'Next time';

  @override
  String get progWave => '5/3/1';

  @override
  String get progWaveHint =>
      '4 weeks: 5s, 3s, 5/3/1 and a light one, on a training max. Hit the last set and it goes up.';

  @override
  String get progWaveTm => 'Training max';

  @override
  String get progWaveStep => 'Up each cycle';

  @override
  String get progWaveExtra => 'Light extra sets';

  @override
  String get progWaveFail => 'Missed it? Lower by';

  @override
  String progWaveWeek(int n) {
    return 'Week $n of 4';
  }

  @override
  String get progWaveNoTm => 'Set your training max to start: about 90 % of your best single.';

  @override
  String nextWave(int n) {
    return 'week $n of 4 · last set, all you can';
  }

  @override
  String get nextWaveLight => 'light week: the cycle closes here';

  @override
  String get repHold => 'Hold each rep';

  @override
  String get repHoldHint => 'For rehab and control';

  @override
  String get detailTargetPectoralisMajor => 'Pectoralis major';

  @override
  String get detailTargetPectoralisMajorClavicular => 'Pectoralis major (clavicular part)';

  @override
  String get detailTargetPectoralisMajorSternocostal => 'Pectoralis major (sternocostal part)';

  @override
  String get detailTargetPectoralisMajorAbdominal => 'Pectoralis major (abdominal part)';

  @override
  String get detailTargetPectoralisMinor => 'Pectoralis minor';

  @override
  String get detailTargetDeltoidAnterior => 'Anterior deltoid';

  @override
  String get detailTargetDeltoidLateral => 'Lateral deltoid';

  @override
  String get detailTargetDeltoidPosterior => 'Posterior deltoid';

  @override
  String get detailTargetTrapeziusUpper => 'Upper trapezius';

  @override
  String get detailTargetTrapeziusMiddle => 'Middle trapezius';

  @override
  String get detailTargetTrapeziusLower => 'Lower trapezius';

  @override
  String get detailTargetSerratusAnterior => 'Serratus anterior';

  @override
  String get detailTargetRhomboids => 'Rhomboids';

  @override
  String get detailTargetRhomboidMajor => 'Rhomboid major';

  @override
  String get detailTargetRhomboidMinor => 'Rhomboid minor';

  @override
  String get detailTargetLevatorScapulae => 'Levator scapulae';

  @override
  String get detailTargetLatissimusDorsi => 'Latissimus dorsi';

  @override
  String get detailTargetTeresMajor => 'Teres major';

  @override
  String get detailTargetSupraspinatus => 'Supraspinatus';

  @override
  String get detailTargetInfraspinatus => 'Infraspinatus';

  @override
  String get detailTargetTeresMinor => 'Teres minor';

  @override
  String get detailTargetSubscapularis => 'Subscapularis';

  @override
  String get detailTargetBicepsBrachii => 'Biceps brachii';

  @override
  String get detailTargetBicepsBrachiiLong => 'Biceps brachii (long head)';

  @override
  String get detailTargetBicepsBrachiiShort => 'Biceps brachii (short head)';

  @override
  String get detailTargetBrachialis => 'Brachialis';

  @override
  String get detailTargetBrachioradialis => 'Brachioradialis';

  @override
  String get detailTargetTricepsBrachii => 'Triceps brachii';

  @override
  String get detailTargetTricepsBrachiiLong => 'Triceps brachii (long head)';

  @override
  String get detailTargetTricepsBrachiiLateral => 'Triceps brachii (lateral head)';

  @override
  String get detailTargetTricepsBrachiiMedial => 'Triceps brachii (medial head)';

  @override
  String get detailTargetAnconeus => 'Anconeus';

  @override
  String get detailTargetForearmPronators => 'Forearm pronators';

  @override
  String get detailTargetPronatorTeres => 'Pronator teres';

  @override
  String get detailTargetPronatorQuadratus => 'Pronator quadratus';

  @override
  String get detailTargetForearmSupinators => 'Forearm supinators';

  @override
  String get detailTargetSupinator => 'Supinator';

  @override
  String get detailTargetWristFlexors => 'Wrist flexors';

  @override
  String get detailTargetFlexorCarpiRadialis => 'Flexor carpi radialis';

  @override
  String get detailTargetFlexorCarpiUlnaris => 'Flexor carpi ulnaris';

  @override
  String get detailTargetPalmarisLongus => 'Palmaris longus';

  @override
  String get detailTargetWristExtensors => 'Wrist extensors';

  @override
  String get detailTargetExtensorCarpiRadialisLongus => 'Extensor carpi radialis longus';

  @override
  String get detailTargetExtensorCarpiRadialisBrevis => 'Extensor carpi radialis brevis';

  @override
  String get detailTargetExtensorCarpiUlnaris => 'Extensor carpi ulnaris';

  @override
  String get detailTargetExtrinsicFingerFlexors => 'Extrinsic finger flexors';

  @override
  String get detailTargetFlexorDigitorumSuperficialis => 'Flexor digitorum superficialis';

  @override
  String get detailTargetFlexorDigitorumProfundus => 'Flexor digitorum profundus';

  @override
  String get detailTargetFlexorPollicisLongus => 'Flexor pollicis longus';

  @override
  String get detailTargetExtrinsicFingerExtensors => 'Extrinsic finger extensors';

  @override
  String get detailTargetExtensorDigitorum => 'Extensor digitorum';

  @override
  String get detailTargetExtensorIndicis => 'Extensor indicis';

  @override
  String get detailTargetExtensorDigitiMinimi => 'Extensor digiti minimi';

  @override
  String get detailTargetExtensorPollicisLongus => 'Extensor pollicis longus';

  @override
  String get detailTargetExtensorPollicisBrevis => 'Extensor pollicis brevis';

  @override
  String get detailTargetThenarMuscles => 'Thenar muscles';

  @override
  String get detailTargetHypothenarMuscles => 'Hypothenar muscles';

  @override
  String get detailTargetHandInterossei => 'Hand interossei';

  @override
  String get detailTargetHandLumbricals => 'Hand lumbricals';

  @override
  String get detailTargetAdductorPollicis => 'Adductor pollicis';

  @override
  String get detailTargetRectusAbdominis => 'Rectus abdominis';

  @override
  String get detailTargetAbdominalObliques => 'Abdominal obliques';

  @override
  String get detailTargetExternalOblique => 'External oblique';

  @override
  String get detailTargetInternalOblique => 'Internal oblique';

  @override
  String get detailTargetTransversusAbdominis => 'Transversus abdominis';

  @override
  String get detailTargetErectorSpinae => 'Erector spinae';

  @override
  String get detailTargetIliocostalis => 'Iliocostalis (erector spinae column)';

  @override
  String get detailTargetLongissimus => 'Longissimus (erector spinae column)';

  @override
  String get detailTargetSpinalis => 'Spinalis (erector spinae column)';

  @override
  String get detailTargetLumbarMultifidus => 'Lumbar multifidus';

  @override
  String get detailTargetSemispinalisThoracis => 'Semispinalis thoracis';

  @override
  String get detailTargetQuadratusLumborum => 'Quadratus lumborum';

  @override
  String get detailTargetQuadriceps => 'Quadriceps';

  @override
  String get detailTargetVasti => 'Vasti';

  @override
  String get detailTargetRectusFemoris => 'Rectus femoris';

  @override
  String get detailTargetVastusLateralis => 'Vastus lateralis';

  @override
  String get detailTargetVastusMedialis => 'Vastus medialis';

  @override
  String get detailTargetVastusIntermedius => 'Vastus intermedius';

  @override
  String get detailTargetHipExtendingHamstrings => 'Hip-extending hamstrings';

  @override
  String get detailTargetKneeFlexingHamstrings => 'Knee-flexing hamstrings';

  @override
  String get detailTargetBicepsFemorisLong => 'Biceps femoris (long head)';

  @override
  String get detailTargetBicepsFemorisShort => 'Biceps femoris (short head)';

  @override
  String get detailTargetSemitendinosus => 'Semitendinosus';

  @override
  String get detailTargetSemimembranosus => 'Semimembranosus';

  @override
  String get detailTargetGluteusMaximus => 'Gluteus maximus';

  @override
  String get detailTargetGluteusMedius => 'Gluteus medius';

  @override
  String get detailTargetGluteusMinimus => 'Gluteus minimus';

  @override
  String get detailTargetGlutealAbductors => 'Gluteal abductors';

  @override
  String get detailTargetTricepsSurae => 'Triceps surae';

  @override
  String get detailTargetGastrocnemiusMedial => 'Gastrocnemius (medial head)';

  @override
  String get detailTargetGastrocnemiusLateral => 'Gastrocnemius (lateral head)';

  @override
  String get detailTargetSoleus => 'Soleus';

  @override
  String get detailRegionChest => 'Chest';

  @override
  String get detailRegionShoulders => 'Shoulders and upper back';

  @override
  String get detailRegionArms => 'Arms and hands';

  @override
  String get detailRegionTrunk => 'Trunk and spine';

  @override
  String get detailRegionLegs => 'Glutes and legs';

  @override
  String get detailTargets => 'Muscles in detail';

  @override
  String get detailSets => 'Muscles in detail';

  @override
  String get detailEmptySelection => 'None yet';

  @override
  String get detailSearchTargets => 'Search muscles';

  @override
  String get detailClear => 'Clear all';

  @override
  String get detailReset => 'Restore default';

  @override
  String get detailCreate => 'Your own label';

  @override
  String get detailLabelName => 'New label';

  @override
  String get detailDuplicateLabel => 'That name is already in use';

  @override
  String get detailUnavailable => 'Removed label';

  @override
  String get detailExplain => 'A set counts for every muscle it works.';

  @override
  String get detailAnatomy => 'Muscles';

  @override
  String get detailGroups => 'Groups';

  @override
  String get detailCustom => 'Your labels';

  @override
  String get detailNoSets => 'No sets in this period yet';

  @override
  String get detailShowZero => 'Show untrained ones';

  @override
  String get detailZero => 'No sets';

  @override
  String get detailTargetNeckFlexors => 'Neck flexors';

  @override
  String get detailTargetNeckExtensors => 'Neck extensors';

  @override
  String get detailTargetNeckLateralFlexors => 'Neck lateral flexors';

  @override
  String get detailTargetSternocleidomastoid => 'Sternocleidomastoid';

  @override
  String get detailTargetScaleneAnterior => 'Anterior scalene';

  @override
  String get detailTargetScaleneMiddle => 'Middle scalene';

  @override
  String get detailTargetScalenePosterior => 'Posterior scalene';

  @override
  String get detailTargetLongusColli => 'Longus colli';

  @override
  String get detailTargetLongusCapitis => 'Longus capitis';

  @override
  String get detailTargetSpleniusCapitis => 'Splenius capitis';

  @override
  String get detailTargetSpleniusCervicis => 'Splenius cervicis';

  @override
  String get detailTargetSemispinalisCapitis => 'Semispinalis capitis';

  @override
  String get detailTargetSemispinalisCervicis => 'Semispinalis cervicis';

  @override
  String get detailTargetCervicalMultifidus => 'Cervical multifidus';

  @override
  String get detailTargetHipAdductors => 'Hip adductors';

  @override
  String get detailTargetAdductorMagnus => 'Adductor magnus';

  @override
  String get detailTargetAdductorMagnusAdductor => 'Adductor magnus (adductor part)';

  @override
  String get detailTargetAdductorMagnusIschiocondylar => 'Adductor magnus (ischiocondylar part)';

  @override
  String get detailTargetAdductorLongus => 'Adductor longus';

  @override
  String get detailTargetAdductorBrevis => 'Adductor brevis';

  @override
  String get detailTargetGracilis => 'Gracilis';

  @override
  String get detailTargetPectineus => 'Pectineus';

  @override
  String get detailTargetHipFlexors => 'Hip flexors';

  @override
  String get detailTargetIliopsoas => 'Iliopsoas';

  @override
  String get detailTargetIliacus => 'Iliacus';

  @override
  String get detailTargetPsoasMajor => 'Psoas major';

  @override
  String get detailTargetSartorius => 'Sartorius';

  @override
  String get detailTargetTensorFasciaeLatae => 'Tensor fasciae latae';

  @override
  String get detailTargetDeepHipRotators => 'Deep hip rotators';

  @override
  String get detailTargetPiriformis => 'Piriformis';

  @override
  String get detailTargetObturatorInternus => 'Obturator internus';

  @override
  String get detailTargetObturatorExternus => 'Obturator externus';

  @override
  String get detailTargetGemellusSuperior => 'Superior gemellus';

  @override
  String get detailTargetGemellusInferior => 'Inferior gemellus';

  @override
  String get detailTargetQuadratusFemoris => 'Quadratus femoris';

  @override
  String get detailTargetAnkleDorsiflexors => 'Ankle dorsiflexors';

  @override
  String get detailTargetLateralFibularis => 'Lateral fibularis muscles';

  @override
  String get detailTargetTibialisAnterior => 'Tibialis anterior';

  @override
  String get detailTargetTibialisPosterior => 'Tibialis posterior';

  @override
  String get detailTargetFibularisLongus => 'Fibularis longus';

  @override
  String get detailTargetFibularisBrevis => 'Fibularis brevis';

  @override
  String get detailTargetFibularisTertius => 'Fibularis tertius';

  @override
  String get detailTargetExtrinsicToeFlexors => 'Extrinsic toe flexors';

  @override
  String get detailTargetExtrinsicToeExtensors => 'Extrinsic toe extensors';

  @override
  String get detailTargetFlexorHallucisLongus => 'Flexor hallucis longus';

  @override
  String get detailTargetFlexorDigitorumLongus => 'Flexor digitorum longus';

  @override
  String get detailTargetExtensorHallucisLongus => 'Extensor hallucis longus';

  @override
  String get detailTargetExtensorDigitorumLongus => 'Extensor digitorum longus';

  @override
  String get detailTargetIntrinsicFootMuscles => 'Intrinsic foot muscles';

  @override
  String get detailTargetAbductorHallucis => 'Abductor hallucis';

  @override
  String get detailTargetFlexorHallucisBrevis => 'Flexor hallucis brevis';

  @override
  String get detailTargetAdductorHallucis => 'Adductor hallucis';

  @override
  String get detailTargetAbductorDigitiMinimiFoot => 'Abductor digiti minimi (foot)';

  @override
  String get detailTargetFlexorDigitiMinimiBrevisFoot => 'Flexor digiti minimi brevis (foot)';

  @override
  String get detailTargetFlexorDigitorumBrevis => 'Flexor digitorum brevis';

  @override
  String get detailTargetQuadratusPlantae => 'Quadratus plantae';

  @override
  String get detailTargetFootLumbricals => 'Foot lumbricals';

  @override
  String get detailTargetPlantarInterossei => 'Plantar interossei';

  @override
  String get detailTargetDorsalFootInterossei => 'Dorsal foot interossei';

  @override
  String get detailTargetExtensorDigitorumBrevis => 'Extensor digitorum brevis';

  @override
  String get detailTargetExtensorHallucisBrevis => 'Extensor hallucis brevis';

  @override
  String get detailRegionNeck => 'Neck';

  @override
  String get detailRegionHip => 'Hip';

  @override
  String get detailRegionFoot => 'Lower leg and foot';

  @override
  String get detailNoMatches => 'Nothing found';

  @override
  String get detailSelected => 'Selected';

  @override
  String get detailTargetGastrocnemius => 'Gastrocnemius';

  @override
  String get detailManageLabel => 'Rename or delete';

  @override
  String get detailDeleteLabel => 'Delete label?';

  @override
  String detailDeleteLabelBody(String name) {
    return '$name is removed from every exercise that uses it. Your workouts stay as they are.';
  }

  @override
  String detailCustomName(String name) {
    return '$name (yours)';
  }

  @override
  String detailDuplicateName(String name, String index) {
    return '$name ($index)';
  }

  @override
  String get detailLabelHint => 'Grip, mobility…';

  @override
  String detailCreateNamed(String name) {
    return 'Add “$name”';
  }

  @override
  String detailUnclassifiedSets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets have no detail yet.',
      one: '1 set has no detail yet.',
    );
    return '$_temp0';
  }

  @override
  String get sleepStageAwake => 'Awake';

  @override
  String get sleepStageRem => 'REM';

  @override
  String get sleepStageLight => 'Light';

  @override
  String get sleepStageDeep => 'Deep';

  @override
  String get sleepStageAsleep => 'Asleep';

  @override
  String get homeGlance => 'Today at a glance';

  @override
  String homeGlanceOf(String goal) {
    return 'of $goal';
  }

  @override
  String get recipeHowTo => 'How to make it';

  @override
  String get recipeStepsLabel => 'Steps';

  @override
  String get recipeStepsHint => 'One step per line';

  @override
  String recipeMinutes(int n) {
    return '$n min';
  }

  @override
  String get stepsFromBand => 'Mi Band';

  @override
  String get stepsFromPhone => 'Phone';

  @override
  String get dishMains => 'Lunch and dinner';

  @override
  String get dishShakes => 'Shakes and drinks';

  @override
  String dishRow(int protein, int n) {
    return '$protein g protein · $n min';
  }

  @override
  String get readyMeals => 'Ready meals and shakes';

  @override
  String get openBandApp => 'Open Mi Fitness';

  @override
  String get sleepGoal => 'Sleep goal';

  @override
  String get stepsPhoneForNow => 'Phone for now';

  @override
  String helpPlatesA(Object places) {
    return 'During a workout, tap the weight to see what goes on each side. Your gym’s plates and bar are set in “$places”.';
  }

  @override
  String helpWarmupA(Object settings, Object warm) {
    return 'Yes: open the exercise › $settings › “$warm”.';
  }

  @override
  String get bandTitle => 'Mi Band';

  @override
  String bandLast(String when) {
    return 'Last data $when';
  }

  @override
  String get bandNever => 'Nothing has arrived yet';

  @override
  String get bandJustNow => 'just now';

  @override
  String bandMinutesAgo(int n) {
    return '$n min ago';
  }

  @override
  String get healthHeartRate => 'Heart rate';

  @override
  String get bandNothing => 'Nothing yet';

  @override
  String bandStale(String when) {
    return 'No new data since $when';
  }

  @override
  String get bpGuide =>
      'Follows the US guide (AHA, 2025): normal is under 120/80. Canada’s 2025 guide also counts 130/80 and up as high.';

  @override
  String get vitalOff => 'Turned off in Health Connect';

  @override
  String get vitalOffShort => 'Turned off';

  @override
  String get vitalAverage => 'Average';

  @override
  String vitalDailyAverage(Object name) {
    return '$name, daily average';
  }

  @override
  String get foodNameHint => 'Chicken, oats, bread…';

  @override
  String get notifSoundFood => 'Fasting';

  @override
  String get shakeCard => 'Your shake';

  @override
  String get everyDay => 'Every day';

  @override
  String get healthStress => 'Stress';

  @override
  String get stressRelaxed => 'Relaxed';

  @override
  String get stressMild => 'Mild';

  @override
  String get stressModerate => 'Moderate';

  @override
  String get recoveryNoteStart => 'Note (optional)';

  @override
  String get stressSevere => 'Severe';

  @override
  String get trendWeekly => 'Each point is the average of one week.';

  @override
  String trendWeekOf(Object date) {
    return 'Week of $date';
  }

  @override
  String get fullyOffline => 'Private';

  @override
  String get fullyOfflineWhy => 'Everything stays on this phone. It only goes online for your Xiaomi data.';

  @override
  String get mealAiSubtitle => 'Works with any chatbot.';

  @override
  String get pdfFooter => 'Free and open source';

  @override
  String get stepsSetting => 'Steps';

  @override
  String helpStepsA(String row, String section) {
    return 'Sign in with Xiaomi on the Health page, or turn on “$row” in Settings › $section.';
  }

  @override
  String get vitalRangeSpo2 => 'Most healthy people: 95 to 100% (FDA)';

  @override
  String get vitalRangeHeart => 'Most adults at rest: 60 to 100 bpm, lower if fit (Mayo Clinic)';

  @override
  String get vitalRangeBreaths => 'Most adults at rest: 12 to 20 a minute (University of Michigan Health)';

  @override
  String get vitalRangeHrv => 'Compare it with your own usual, not with others.';

  @override
  String get vitalNotMedical => 'Your band is not a medical device.';

  @override
  String get xiaomiAccount => 'Xiaomi account';

  @override
  String get xiaomiSignIn => 'Sign in with Xiaomi';

  @override
  String get xiaomiSignInShort => 'Sign in';

  @override
  String get xiaomiSignOut => 'Sign out';

  @override
  String get xiaomiSignOutBody => 'What has synced so far stays on this phone.';

  @override
  String get xiaomiSignedIn => 'Signed in';

  @override
  String get xiaomiAgain => 'Sign in again';

  @override
  String get xiaomiSyncing => 'Syncing…';

  @override
  String get xiaomiFailed => 'Couldn’t sign in. Try again.';

  @override
  String get xiaomiOffline => 'No internet connection';

  @override
  String get healthUseConnect => 'Use Health Connect';

  @override
  String get xiaomiSigning => 'Signing in…';

  @override
  String get fitsTitle => 'Fits your day';

  @override
  String get kitchenTitle => 'What can I make?';

  @override
  String get kitchenAll => 'You have everything';

  @override
  String kitchenMissing(String food) {
    return 'Missing $food';
  }

  @override
  String get kitchenPick => 'What do you have?';

  @override
  String get kitchenHave => 'At home';

  @override
  String get kitchenFew => 'Add a few more foods';

  @override
  String get kitchenAsk => 'Ask AI with my foods';

  @override
  String get shakeTitle => 'Shake builder';

  @override
  String get shakeBlend => 'Blend it';

  @override
  String get shakeFull => 'The shaker is full';

  @override
  String shakeNamed(String flavor) {
    return '$flavor shake';
  }

  @override
  String get shakeSaved => 'Your shakes';

  @override
  String get vitaminA => 'Vitamin A';

  @override
  String get vitaminC => 'Vitamin C';

  @override
  String get vitaminD => 'Vitamin D';

  @override
  String get vitaminE => 'Vitamin E';

  @override
  String get vitaminK => 'Vitamin K';

  @override
  String get vitaminB1 => 'Vitamin B1';

  @override
  String get vitaminB2 => 'Vitamin B2';

  @override
  String get vitaminB3 => 'Vitamin B3';

  @override
  String get vitaminB6 => 'Vitamin B6';

  @override
  String get folateLabel => 'Folate';

  @override
  String get vitaminB12 => 'Vitamin B12';

  @override
  String get calciumLabel => 'Calcium';

  @override
  String get magnesiumLabel => 'Magnesium';

  @override
  String get phosphorusLabel => 'Phosphorus';

  @override
  String get zincLabel => 'Zinc';

  @override
  String get seleniumLabel => 'Selenium';

  @override
  String get vitaminsGroup => 'Vitamins';

  @override
  String get mineralsGroup => 'Minerals';

  @override
  String vitaminsLow(String name) {
    return 'Low on $name';
  }

  @override
  String vitaminsHelps(String meal) {
    return '$meal helps';
  }

  @override
  String get readyTitle => 'Ready to train';

  @override
  String get readyHard => 'Train hard';

  @override
  String get readyEasy => 'Go easy';

  @override
  String get readyRest => 'Rest today';

  @override
  String get readyLearning => 'Learning your normal';

  @override
  String get readyNoSleep => 'No sleep data yet';

  @override
  String readyNights(int count, int total) {
    return '$count of $total nights';
  }

  @override
  String readyWeek(int count, int total) {
    return '$count of $total nights this week';
  }

  @override
  String get readySleptWell => 'you slept well';

  @override
  String readySleptShort(int hours) {
    return 'you slept under $hours hours';
  }

  @override
  String get readyHrvUp => 'your HRV is up';

  @override
  String get readyHrvNormal => 'your HRV is normal';

  @override
  String get readyHrvLow => 'your HRV is low';

  @override
  String get readyRestingDown => 'your resting heart rate is down';

  @override
  String get readyRestingNormal => 'your resting heart rate is normal';

  @override
  String get readyRestingUp => 'your resting heart rate is up';

  @override
  String get readyTired => 'your muscles are still recovering';

  @override
  String readyOne(String first) {
    return '$first.';
  }

  @override
  String readyAnd(String first, String second) {
    return '$first and $second.';
  }

  @override
  String readyBut(String first, String second) {
    return '$first, but $second.';
  }

  @override
  String get readyHrv => 'HRV';

  @override
  String get readyResting => 'Resting';

  @override
  String amountCount(String amount, String noun) {
    return '$amount $noun';
  }

  @override
  String amountTsp(String amount) {
    return '$amount tsp';
  }

  @override
  String amountTbsp(String amount) {
    return '$amount tbsp';
  }

  @override
  String get xiaomiOpening => 'Opening Xiaomi…';

  @override
  String get xiaomiWaiting => 'Finish on Xiaomi’s page';

  @override
  String xiaomiFirstSync(int days) {
    return 'Getting your last $days days…';
  }

  @override
  String xiaomiSynced(String when) {
    return 'Synced $when';
  }

  @override
  String get xiaomiSyncTrouble => 'Couldn’t sync with Xiaomi';

  @override
  String get xiaomiSee => 'See';

  @override
  String get xiaomiStages => 'Sleep stages';

  @override
  String get xiaomiBreathing => 'Breathing';

  @override
  String get xiaomiRestingShort => 'Resting HR';

  @override
  String get xiaomiAddsThese => 'Adds these from your Mi Band';

  @override
  String get xiaomiGot => 'Got your Xiaomi data';

  @override
  String get xiaomiNone => 'No data on Xiaomi yet';

  @override
  String get xiaomiBusyNow => 'Xiaomi is busy. Trying again soon.';

  @override
  String get bandFree => 'Let Mi Fitness sync by itself';

  @override
  String get bandFreeHint => 'Set Battery to Unrestricted';

  @override
  String get bandFreeOpen => 'Open';

  @override
  String get xiaomiNoneHint => 'Turn on Sync with the cloud in Mi Fitness';

  @override
  String get xiaomiClose => 'Close';

  @override
  String healthUpdated(String time) {
    return 'Updated $time';
  }

  @override
  String get healthUpdating => 'Updating…';

  @override
  String get healthGroupVitals => 'Body';

  @override
  String get zoneLow => 'Low';

  @override
  String get zoneBelow => 'Below normal';

  @override
  String get zoneNormal => 'Normal';

  @override
  String get zoneHigh => 'High';

  @override
  String get zoneSlow => 'Slow';

  @override
  String get zoneFast => 'Fast';

  @override
  String get zoneLower => 'Lower';

  @override
  String get zoneUsual => 'Usual';

  @override
  String get zoneHigher => 'Higher';

  @override
  String get zoneShort => 'Short';

  @override
  String get zoneEnough => 'Good';

  @override
  String get zoneLong => 'Long';

  @override
  String get dayNone => 'No readings this day';

  @override
  String get dayFailed => 'Couldn’t load this day';

  @override
  String get healthLast30 => 'Last 30 days';

  @override
  String get healthOxygen => 'Oxygen';

  @override
  String get sleepNoStages => 'No stages for this night';

  @override
  String weekAvg(String value) {
    return 'avg $value';
  }

  @override
  String stepsGoalHit(int hit, int days) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days days', one: '1 day');
    return '$hit of $_temp0';
  }

  @override
  String get vitalAbout => 'What’s normal';

  @override
  String get sleepNap => 'Nap';

  @override
  String get goalsAuto => 'From your weight, height and age';

  @override
  String get basedOn => 'ORIGINAL APP';

  @override
  String get basedOnGymmane => 'Based on GymMane by InlitX';

  @override
  String get fewerOptions => 'Fewer options';

  @override
  String get dataPartLost => 'Some data couldn’t be opened. A copy is kept.';

  @override
  String get saveTrouble => 'Couldn’t save. Is your phone’s storage full?';

  @override
  String get workoutHeartComing => 'Getting your heart rate…';

  @override
  String get bandLive => 'Live heart rate';

  @override
  String get bandLiveHint => 'On the band: Settings › Share HR';

  @override
  String get bandLiveFind => 'Connecting…';

  @override
  String bandLiveNow(int bpm) {
    return '$bpm bpm now';
  }

  @override
  String bandTurnOn(String app, String setting) {
    return 'On the band: $app › swipe up › $setting';
  }

  @override
  String get bandSetHrv => 'Sleep HRV';

  @override
  String get bandSetBreaths => 'Breathing rate monitoring';

  @override
  String get bandSetStages => 'Advanced monitoring';

  @override
  String get bandSetStress => 'All-day monitoring';

  @override
  String get bandSetHeart => 'Continuous monitoring';

  @override
  String get bandLiveOff => 'Turn on Bluetooth';

  @override
  String sleepAverage(String time) {
    return '$time avg';
  }

  @override
  String sleepWithNap(String time) {
    return 'with a $time nap';
  }

  @override
  String sleepWithNapAn(String time) {
    return 'with an $time nap';
  }

  @override
  String get levelTitle => 'Difficulty';

  @override
  String get levelEasy => 'Easy';

  @override
  String get levelMedium => 'Medium';

  @override
  String get levelHard => 'Hard';

  @override
  String doseMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String doseSides(String dose) {
    return '$dose each side';
  }

  @override
  String minutesLeft(int minutes) {
    return '$minutes min left';
  }

  @override
  String setNow(int n, int total) {
    return 'Set $n of $total';
  }

  @override
  String warmupNow(int n, int total) {
    return 'Warm-up $n of $total';
  }

  @override
  String nextSet(int n, int total) {
    return 'Next: set $n of $total';
  }

  @override
  String nextWarmup(int n, int total) {
    return 'Next: warm-up $n of $total';
  }

  @override
  String nextMove(String name) {
    return 'Next: $name';
  }

  @override
  String get leftSide => 'Left side';

  @override
  String get rightSide => 'Right side';

  @override
  String get rightSideNext => 'Right side next';

  @override
  String get backOneSet => 'Back one set';

  @override
  String get skipAhead => 'Skip ahead';

  @override
  String get changeWeight => 'Change the weight';

  @override
  String get changeTime => 'Change the time';

  @override
  String doneOf(int done, int total) {
    return '$done of $total';
  }

  @override
  String get endWorkout => 'End workout';

  @override
  String twoMuscles(String a, String b) {
    return '$a and $b';
  }

  @override
  String get yourWorkout => 'Your workout';

  @override
  String get fullBody => 'Full body';

  @override
  String get removePick => 'Remove';

  @override
  String swapNamed(String name) {
    return 'Swap $name';
  }

  @override
  String doseOnce(int seconds) {
    return '$seconds s';
  }

  @override
  String get helpLevelQ => 'What do Easy, Medium and Hard change?';

  @override
  String get helpLevelA => 'How many sets you do and how long each one lasts. Pick one before you start.';

  @override
  String get helpRepsQ => 'How are my reps counted?';

  @override
  String get helpRepsA =>
      'By sets, you do the reps you see and tap Continue. By time, the drawing sets the pace: about one rep every 4 seconds with weights and every 3 without.';

  @override
  String helpLbA(String settings, String option) {
    return 'Yes: open the exercise › $settings › “$option”.';
  }

  @override
  String exerciseUnitHint(String unit) {
    return 'For weights marked in $unit';
  }

  @override
  String get effortRowHint => 'When you add a past workout';

  @override
  String get dayMorning => 'morning';

  @override
  String get dayAfternoon => 'afternoon';

  @override
  String get dayEvening => 'evening';

  @override
  String get dayNight => 'night';

  @override
  String get restTonight => 'Tonight';

  @override
  String restToday(String part) {
    return 'This $part';
  }

  @override
  String restTomorrow(String part) {
    return 'Tomorrow $part';
  }

  @override
  String restOnDay(String day, String part) {
    return '$day $part';
  }

  @override
  String get restReadyNow => 'Ready now';

  @override
  String restReadyAt(String when) {
    return 'Ready $when';
  }

  @override
  String restHours(int h) {
    return '$h h';
  }

  @override
  String restMore(int h) {
    return '+$h h';
  }

  @override
  String get restNoExtra => 'No extra time';

  @override
  String get restBasic => 'Basic rest';

  @override
  String restWorkout(String level) {
    return '$level workout';
  }

  @override
  String get restHelped => 'Only helped';

  @override
  String restHelpedMuscle(String muscle) {
    return 'Only helped your $muscle';
  }

  @override
  String get restLegs => 'Legs need longer';

  @override
  String restSlept(String time) {
    return 'Slept $time h';
  }

  @override
  String restProtein(int g) {
    return '$g g protein';
  }

  @override
  String get restMost => 'Longest wait';

  @override
  String get restNow => 'Now';

  @override
  String get recoveryStretches => 'Stretches';

  @override
  String get recoveryPast => 'Past sessions';

  @override
  String get monthTab => 'Month';

  @override
  String get yearTab => 'Year';

  @override
  String trainDaysOf(int n, int goal) {
    String _temp0 = intl.Intl.pluralLogic(goal, locale: localeName, other: '$goal days', one: '1 day');
    return '$n of $_temp0';
  }

  @override
  String trainWorkouts(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n workouts', one: '1 workout');
    return '$_temp0';
  }

  @override
  String muscleNotYet(String names) {
    return 'Not yet: $names';
  }

  @override
  String gridWeeks(int n) {
    return '$n weeks';
  }

  @override
  String get gridRest => 'Rest';

  @override
  String get gridWorkout => 'Workout';

  @override
  String get progressStrength => 'Strength';

  @override
  String progressRecords(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n records', one: '1 record');
    return '$_temp0';
  }

  @override
  String get progressBody => 'Body';

  @override
  String get progressPast => 'Past workouts';

  @override
  String get progressPhotos => 'Photos';

  @override
  String get progressAllRecords => 'All records';

  @override
  String get progressLifted => 'Lifted this month';

  @override
  String get progressNotes => 'What stands out';

  @override
  String get muscleGoalsTitle => 'Goals';

  @override
  String muscleGoalsOf(int n, int total) {
    return '$n of $total met';
  }

  @override
  String muscleCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n muscles', one: '1 muscle');
    return '$_temp0';
  }

  @override
  String get mealRecipe => 'Recipe';

  @override
  String get shakeBuildOne => 'Build one';

  @override
  String get ideasTitle => 'Meal ideas';

  @override
  String ideasFit(int n) {
    return '$n fit today';
  }

  @override
  String get ideasNone => 'Nothing more fits today';

  @override
  String get ideasHave => 'What I have';

  @override
  String get aDay => 'a day';

  @override
  String get pageSettings => 'Page settings';

  @override
  String get scanBarcode => 'Scan a barcode';

  @override
  String get removeOne => 'One less';

  @override
  String get addFood => 'Add food';

  @override
  String get foodDetails => 'Details';

  @override
  String get shakeTile => 'Shake';

  @override
  String get moreFoods => 'More foods';

  @override
  String get bodyMapHelp => 'The colours';

  @override
  String get bodyMapMost => 'Worked the longest';

  @override
  String get bodyMapLess => 'Worked less';

  @override
  String get bodyMapNone => 'Not worked yet';

  @override
  String bodyMapMinutes(String muscle, String time) {
    return '$muscle $time is how long your exercises worked it. A muscle that only helps counts for half the time.';
  }

  @override
  String get breatheMinute => 'Breathe for a minute';

  @override
  String get trendUp => 'Going up in this period';

  @override
  String get trendDown => 'Going down in this period';

  @override
  String get startNow => 'Start now';

  @override
  String get startNowHint => 'Just this exercise';

  @override
  String get startAdd => 'Add to the workout';

  @override
  String get startAddHint => 'It goes into the workout you have open';

  @override
  String get exactGrams => 'Exact grams';

  @override
  String get fastHowLong => 'How long?';

  @override
  String fastUntil(String time) {
    return 'hours, until $time';
  }

  @override
  String fastReachedAt(String time) {
    return 'hours, reached at $time';
  }

  @override
  String get fastFromNow => 'From now';

  @override
  String get fastFromMeal => 'From your last meal';

  @override
  String recapMore(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'And $n more', one: 'And one more');
    return '$_temp0';
  }

  @override
  String exerciseOf(int n, int total) {
    return 'Exercise $n of $total';
  }

  @override
  String get didFewer => 'I did fewer';

  @override
  String get howManyDid => 'How many did you do?';

  @override
  String get skipSet => 'Skip this set';

  @override
  String get endAsk => 'End workout?';

  @override
  String get endHard => 'It’s too hard';

  @override
  String get endTime => 'No time';

  @override
  String get endSick => 'I’m sick';

  @override
  String get endJust => 'Just stopping';

  @override
  String get endLater => 'Finish it later today';

  @override
  String get endGetWell => 'Get well first';

  @override
  String get endDoctor => 'Chest pain or dizzy? Get medical help now.';

  @override
  String get endCounts => 'What you did counts';

  @override
  String get allDone => 'All done';

  @override
  String get loggedLine => 'Logged';

  @override
  String get minutesUnit => 'min';

  @override
  String repsUnit(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'reps', one: 'rep');
    return '$_temp0';
  }

  @override
  String setsUnit(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'sets', one: 'set');
    return '$_temp0';
  }

  @override
  String movesUnit(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'moves', one: 'move');
    return '$_temp0';
  }

  @override
  String setsDone(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n sets done', one: '$n set done');
    return '$_temp0';
  }

  @override
  String mainlyMuscle(String muscle) {
    return 'Mainly $muscle';
  }

  @override
  String get shareIt => 'Share it';

  @override
  String get saveChangesShort => 'Save changes';

  @override
  String nextNamed(String name) {
    return 'Next: $name';
  }

  @override
  String tryNamed(String name) {
    return 'Try $name';
  }

  @override
  String get changeIt => 'Change it';

  @override
  String get goBy => 'Go by';

  @override
  String get bySetsShort => 'Sets';

  @override
  String get byTimeShort => 'Time';

  @override
  String get repsShort => 'Reps';

  @override
  String get weightShort => 'Weight';

  @override
  String get mostWork => 'Most of the work';

  @override
  String get someWork => 'Some of the work';

  @override
  String get noWork => 'Not trained here';

  @override
  String get heatMost => 'Most';

  @override
  String get heatSome => 'Some';

  @override
  String get archivedShort => 'Archived';

  @override
  String get stepsMore => 'More about it';

  @override
  String get editShort => 'Edit';

  @override
  String get familyPush => 'Push';

  @override
  String get familyPull => 'Pull';

  @override
  String get familyLegs => 'Legs';

  @override
  String get familyCore => 'Core';

  @override
  String get workoutsGoBy => 'Workouts go by';

  @override
  String aboutMinutes(int minutes) {
    return 'about $minutes min';
  }

  @override
  String get itemMat => 'Mat';

  @override
  String get itemChair => 'Chair';

  @override
  String get itemPack => 'Backpack';

  @override
  String get itemBand => 'Resistance band';

  @override
  String get itemDumb => 'Dumbbells';

  @override
  String get itemBar => 'Pull-up bar';

  @override
  String get itemBigtable => 'Heavy table that can’t tip';

  @override
  String get itemPbench => 'Park bench';

  @override
  String get itemDip => 'Dip bars';

  @override
  String get itemBench => 'Bench';

  @override
  String get itemBarbell => 'Barbell';

  @override
  String get itemCable => 'Cable machine';

  @override
  String get itemPulldown => 'Lat pulldown';

  @override
  String get itemLegpress => 'Leg press';

  @override
  String get itemKettle => 'Kettlebell';

  @override
  String get itemRope => 'Jump rope';

  @override
  String get itemRings => 'Rings';

  @override
  String get itemBox => 'Box or step';

  @override
  String get itemBall => 'Exercise ball';

  @override
  String get itemVest => 'Weight vest';

  @override
  String get itemPlate => 'Weight plates';

  @override
  String get itemSmith => 'Smith machine';

  @override
  String get itemLegcurl => 'Leg curl machine';

  @override
  String get itemLegext => 'Leg extension machine';

  @override
  String get itemRower => 'Rowing machine';

  @override
  String get itemEz => 'EZ bar';

  @override
  String get itemTreadmill => 'Treadmill';

  @override
  String get itemBike => 'Exercise bike';

  @override
  String get itemElliptical => 'Elliptical';

  @override
  String get itemStairs => 'Stair machine';

  @override
  String get itemSki => 'Ski machine';

  @override
  String get itemAirbike => 'Air bike';

  @override
  String get itemClimber => 'Vertical climber';

  @override
  String get itemSwimbench => 'Swim bench';

  @override
  String get itemChestpress => 'Chest press machine';

  @override
  String get itemShoulderpress => 'Shoulder press machine';

  @override
  String get itemPecdeck => 'Pec deck';

  @override
  String get itemHipmachine => 'Hip machine';

  @override
  String get itemCalf => 'Calf raise machine';

  @override
  String get itemHack => 'Hack squat machine';

  @override
  String get itemBeltsquat => 'Belt squat machine';

  @override
  String get itemKickback => 'Glute kickback machine';

  @override
  String get itemBackext => 'Back extension bench';

  @override
  String get itemPreacher => 'Preacher bench';

  @override
  String get itemAssist => 'Assisted pull-up machine';

  @override
  String get itemRowmachine => 'Row machine';

  @override
  String get itemLateral => 'Lateral raise machine';

  @override
  String get itemCurlmachine => 'Biceps curl machine';

  @override
  String get itemTrimachine => 'Triceps machine';

  @override
  String get itemRevhyper => 'Reverse hyper machine';

  @override
  String get itemKneechair => 'Captain’s chair';

  @override
  String get itemTbar => 'T-bar row';

  @override
  String get itemTrapbar => 'Trap bar';

  @override
  String get itemRopes => 'Battle ropes';

  @override
  String get itemGripper => 'Hand gripper';

  @override
  String get itemBicycle => 'Bicycle';

  @override
  String get itemPool => 'Pool';

  @override
  String introSteps(int n) {
    return '$n quick steps';
  }

  @override
  String get introStart => 'Let’s get started';

  @override
  String introOf(int n, int total) {
    return '$n of $total';
  }

  @override
  String get startShort => 'Start';

  @override
  String get aboutYou => 'About you';

  @override
  String get pickIt => 'Pick';

  @override
  String get whenFree => 'When are you free?';

  @override
  String get whenFreeLine => 'Tap a day, then add your times';

  @override
  String get addTime => 'Add a time';

  @override
  String get notFree => 'Not free';

  @override
  String sameTimes(String day) {
    return 'Same times as $day';
  }

  @override
  String get timeFrom => 'From';

  @override
  String get timeTo => 'To';

  @override
  String get timeBetween => 'to';

  @override
  String removeTime(String time) {
    return 'Remove $time';
  }

  @override
  String get youStart => 'You start with';

  @override
  String get youTrain => 'You train';

  @override
  String get askAi => 'Ask AI';

  @override
  String get askAiCopy => '1. Copy this to your AI';

  @override
  String get askAiPaste => '2. Paste its answer here';

  @override
  String get askAiFree => 'It asks about your week, then your free times are filled in for you.';

  @override
  String get askAiWrong => 'Nothing changed. Copy your AI’s last answer, all of it, then paste again.';

  @override
  String get askAiFilled => 'Your free times are in';

  @override
  String get whereTitle => 'Where do you want to exercise?';

  @override
  String get whereLine => 'Pick one or more';

  @override
  String get itemsTitle => 'What can you use?';

  @override
  String get itemsSearch => 'Search for more';

  @override
  String get itemsNone => 'Nothing with that name';

  @override
  String get hardTitle => 'How hard should it be?';

  @override
  String get hardLine => 'It can change as you train';

  @override
  String get hardEasy => 'Takes its time';

  @override
  String get hardMedium => 'A steady pace';

  @override
  String get hardHard => 'Moves up faster';

  @override
  String get goTitle => 'By sets or by time?';

  @override
  String get goLine => 'Change it any time in Settings';

  @override
  String get goSets => 'By sets';

  @override
  String get goSetsLine => 'Do your reps, then tap Continue';

  @override
  String get goTime => 'By time';

  @override
  String get goTimeLine => 'A timer runs each set';

  @override
  String get goSetsNote => 'Holds like the plank still go by time.';

  @override
  String get goTimeNote => 'Heavy lifts like deadlifts still go by sets.';

  @override
  String get bandYours => 'Your band';

  @override
  String get bandYoursLine => 'Sleep and heart rate come by themselves';

  @override
  String get bandLater => 'Later';

  @override
  String get courseReady => 'Your course is ready';

  @override
  String get letsGo => 'Let’s go';

  @override
  String get stoppedHalfway => 'Stopped halfway';

  @override
  String get doneToday => 'Done for today';

  @override
  String get niceWork => 'Nice work';

  @override
  String get foodTab => 'Food';

  @override
  String get whatsInIt => 'What’s in it';

  @override
  String get todayYouDo => 'Today you’ll do';

  @override
  String get carryOn => 'Carry on';

  @override
  String get notToday => 'Not today';

  @override
  String get easyStretch => 'Easy stretch';

  @override
  String get leftWord => 'left';

  @override
  String get minLeft => 'min left';

  @override
  String get yourCourse => 'Your course';

  @override
  String get myWorkouts => 'Custom workouts';

  @override
  String hoursMinutes(int h, int m) {
    return '$h h $m min';
  }

  @override
  String hoursOnly(int h) {
    return '$h h';
  }

  @override
  String get muscles => 'Muscles';

  @override
  String get nightTotal => 'Total sleep';

  @override
  String get nightDeep => 'Deep sleep';

  @override
  String get nightLight => 'Light sleep';

  @override
  String get nightRem => 'REM sleep';

  @override
  String get inUsual => 'In your usual range';

  @override
  String moreThanUsual(String amount) {
    return '$amount more than usual';
  }

  @override
  String lessThanUsual(String amount) {
    return '$amount less than usual';
  }

  @override
  String sleptFor(String time) {
    return 'You slept $time';
  }

  @override
  String sleptLonger(String time) {
    return 'You slept $time longer than usual';
  }

  @override
  String sleptLess(String time) {
    return 'You slept $time less than usual';
  }

  @override
  String get sleptUsual => 'You slept about as long as usual';

  @override
  String withMore(String first, String stages) {
    return '$first, with more $stages sleep';
  }

  @override
  String withLess(String first, String stages) {
    return '$first, with less $stages sleep';
  }

  @override
  String get stageDeep => 'deep';

  @override
  String get andWord => 'and';

  @override
  String get hrvLowLine => 'Your HRV is lower than usual, so your body needs more rest.';

  @override
  String get restingUpLine => 'Your resting heart rate is higher than usual, so your body needs more rest.';

  @override
  String get allRested => 'Your muscles are rested.';

  @override
  String get comparedUsual => 'Compared with your usual';

  @override
  String get usualKey => 'The dot is today. The colour is your usual range.';

  @override
  String stillResting(String names) {
    return 'Still resting: $names.';
  }

  @override
  String get restingTab => 'Resting';

  @override
  String get trainedTab => 'Trained';

  @override
  String stillRestingLine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n still resting',
      one: '1 still resting',
    );
    return '$_temp0';
  }

  @override
  String get allRestedLine => 'All rested';

  @override
  String get trainedWeek => 'Trained this week';

  @override
  String get tapMuscle => 'Tap a muscle';

  @override
  String get colourRested => 'Rested, good to train';

  @override
  String get colourAlmost => 'Almost rested';

  @override
  String get colourResting => 'Still resting from a workout';

  @override
  String get notThisWeek => 'Not yet this week';

  @override
  String minThisWeek(int minutes) {
    return '$minutes min this week';
  }

  @override
  String get restedWord => 'Rested';

  @override
  String ofNights(int n) {
    return 'of $n nights';
  }

  @override
  String yearsOld(int n) {
    return '$n years old';
  }

  @override
  String get yourPicture => 'Your picture';

  @override
  String get choosePhoto => 'Choose a photo';

  @override
  String get yourTraining => 'Your training';

  @override
  String get bandConnected => 'Connected';

  @override
  String get lookSetting => 'Look';

  @override
  String get allSettings => 'All settings';

  @override
  String get freeTimes => 'Free times';

  @override
  String get whereShort => 'Where';

  @override
  String get itemsShort => 'Items';

  @override
  String itemsPicked(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n picked', one: '1 picked');
    return '$_temp0';
  }

  @override
  String get pickSeveral => 'Pick several';

  @override
  String get howHard => 'How hard';

  @override
  String get notSet => 'Not set yet';

  @override
  String get closeSearch => 'Close search';

  @override
  String get createCustom => 'Create custom';

  @override
  String get generateWithAi => 'Generate with AI';

  @override
  String get startNowTitle => 'Start right away';

  @override
  String get pickMuscles => 'Pick muscles';

  @override
  String get whichExercises => 'Which exercises?';

  @override
  String get nameIt => 'What’s it called?';

  @override
  String planOn(String day, String name) {
    return '$day: $name';
  }

  @override
  String get askAnyAi => 'Ask any AI';

  @override
  String get askAnyAiLine => 'It makes your workouts';

  @override
  String get aiStepBack => 'Come back with its answer';

  @override
  String get pasteAnswer => 'Paste its answer';

  @override
  String get yourWeek => 'Your week';

  @override
  String get nothingPlanned => 'Nothing planned';

  @override
  String get photoAiTitle => 'Photo with AI';

  @override
  String get photoAiSend => '1. Send a photo to an AI';

  @override
  String get photoAiPaste => '2. Paste its answer';

  @override
  String get photoAiNote => 'Good for restaurants. Its calories are a guess, so they show a ≈.';

  @override
  String get photoAiCopied => 'The request is copied too';

  @override
  String get photoAiCopiedHint => 'Paste it if the AI asks what to do';

  @override
  String get kcalLeftWords => 'calories left';

  @override
  String get kjLeftWords => 'kilojoules left';

  @override
  String get kcalOverWords => 'calories over';

  @override
  String get kjOverWords => 'kilojoules over';

  @override
  String dayEaten(String eaten, String goal) {
    return '$eaten of $goal eaten';
  }

  @override
  String dayBurned(String kcal) {
    return '$kcal burned';
  }

  @override
  String get fastOff => 'Off';

  @override
  String fastLeftShort(String span) {
    return '$span left';
  }

  @override
  String get mealsWord => 'Meals';

  @override
  String get shakesWord => 'Shakes';

  @override
  String get shakeBuild => 'Build';

  @override
  String get shakeRecipes => 'Recipes';

  @override
  String get goodAsk => 'Is it good for you?';

  @override
  String goodFrom(String what, String food, String does) {
    return '$what from the $food $does.';
  }

  @override
  String goodIts(String what, String does) {
    return 'Its $what $does.';
  }

  @override
  String get goodFatsName => 'Healthy fats';

  @override
  String get goodProtein => 'builds and repairs muscle';

  @override
  String get goodFibre => 'keeps you full longer';

  @override
  String get goodFats => 'are good for your heart';

  @override
  String get goodVitA => 'helps you see at night';

  @override
  String get goodVitC => 'keeps your gums and teeth healthy';

  @override
  String get goodVitD => 'helps your body use calcium';

  @override
  String get goodVitK => 'helps keep your bones strong';

  @override
  String get goodB1 => 'helps turn carbs into energy';

  @override
  String get goodEnergy => 'helps turn food into energy';

  @override
  String get goodBlood => 'helps your body make red blood cells';

  @override
  String get goodBones => 'keeps your bones and teeth strong';

  @override
  String get goodMagnesium => 'helps your muscles work';

  @override
  String get goodPotassium => 'helps keep your blood pressure normal';

  @override
  String get goodZinc => 'helps your body fight germs';

  @override
  String get goodCells => 'helps protect your cells';

  @override
  String restHeart(int n) {
    return 'Heart rate $n';
  }

  @override
  String restAge(int n) {
    return 'Age $n';
  }

  @override
  String restBmi(String n) {
    return 'BMI $n';
  }

  @override
  String restAwake(int n) {
    return 'Awake $n min';
  }

  @override
  String restOxygen(int n) {
    return 'Blood oxygen $n %';
  }

  @override
  String restStress(String word) {
    return 'Stress: $word';
  }

  @override
  String restUnknown(String what) {
    return 'No data: $what';
  }

  @override
  String healthBeats(int n) {
    return '$n bpm';
  }

  @override
  String healthTop(int n) {
    return 'top $n';
  }

  @override
  String get notMeasured => 'Not measured';

  @override
  String get readyCalm => 'your stress is fine';

  @override
  String get readyTense => 'your stress is up';

  @override
  String get stressHighLine => 'Your stress is up, so your body needs more rest.';

  @override
  String get higherThanUsual => 'Higher than usual';

  @override
  String get lowerThanUsual => 'Lower than usual';

  @override
  String get stressLowers => 'What lowers your stress';

  @override
  String get stressWorkout => 'Workout';

  @override
  String stressSleep(int h) {
    return '$h hours of sleep';
  }

  @override
  String stressLess(int n) {
    return '−$n %';
  }

  @override
  String get readyAsk => 'Ready?';

  @override
  String get newMove => 'New move';

  @override
  String get waitAsk => 'What do you need?';

  @override
  String get wait30 => '30 more seconds';

  @override
  String get wait60 => '1 more minute';

  @override
  String get waitEasier => 'Make it easier';

  @override
  String get waitStop => 'Stop for today';

  @override
  String get notYet => 'Not yet';

  @override
  String get upperBody => 'Upper body';

  @override
  String get lowerBody => 'Lower body';

  @override
  String get yes => 'Yes';

  @override
  String get readyAgain => 'Ready to train again?';

  @override
  String get restOver => 'Your rest is over';

  @override
  String get laterToday => 'Later today';

  @override
  String askAgainAt(String time) {
    return 'You get asked again at $time';
  }

  @override
  String get moreRest => 'One more rest day';

  @override
  String workoutMoved(String day) {
    return 'Moved to $day';
  }

  @override
  String get nothingLost => 'Nothing lost';

  @override
  String get getWell => 'Get well first';

  @override
  String get courseWaits => 'Your course waits';

  @override
  String get easyDay => 'Easy day';

  @override
  String get bodyNeedsRest => 'Your body needs rest';

  @override
  String get courseWorkout => 'Course workout';

  @override
  String get readyNow => 'I’m ready now';

  @override
  String get imBetter => 'I’m better';

  @override
  String get howToGo => 'How do you want to go?';

  @override
  String get goEasy => 'Go easy';

  @override
  String get goEasyWhat => 'One set each';

  @override
  String get goEasyLess => 'A little less of each';

  @override
  String get goNormal => 'Go normal';

  @override
  String get goNormalWhat => 'The plan you have';

  @override
  String get goHarder => 'A little harder';

  @override
  String get goHarderWhat => 'One more set each';

  @override
  String get goHarderSets => 'More sets';

  @override
  String get goHarderMore => 'A little more of each';

  @override
  String get noHours => 'A few more hours';

  @override
  String get noTired => 'Still tired, one more rest day';

  @override
  String noTiredUntil(String day) {
    return 'Still tired, rest until $day';
  }

  @override
  String noBusy(String day) {
    return 'Too busy, do it $day';
  }

  @override
  String get noSick => 'I’m sick, pause my course';

  @override
  String breakAfter(int n) {
    return '$n s break after each set';
  }

  @override
  String breakAfterTo(int least, int most) {
    return '$least to $most s break after each set';
  }

  @override
  String get lightWeek => 'Light week';

  @override
  String get canChange => 'It can change with how you train.';

  @override
  String get sameMuscles => 'Same muscles, so your course stays on track.';

  @override
  String get nothingFits => 'Nothing else fits here';

  @override
  String get howWasIt => 'How was it?';

  @override
  String get wasEasy => 'Too easy';

  @override
  String get wasRight => 'Just right';

  @override
  String get wasHard => 'Too hard';

  @override
  String get allMovesDone => 'All exercises done';

  @override
  String get stepLearn => 'Learn the moves';

  @override
  String get stepSecond => 'A second set';

  @override
  String get stepLonger => 'Longer sets';

  @override
  String get stepShorter => 'Shorter breaks';

  @override
  String get stepSets => 'One more set';

  @override
  String get stepAgain => 'Same again';

  @override
  String get stepFresh => 'A fresh mix';

  @override
  String get stepAll => 'All your moves';

  @override
  String get partStart => 'Start';

  @override
  String get partBase => 'Base';

  @override
  String get partBuild => 'Build';

  @override
  String get partGrow => 'Grow';

  @override
  String get partAdvanced => 'Advanced';

  @override
  String partMore(int n) {
    return 'Advanced $n';
  }

  @override
  String stepNo(int n) {
    return 'Step $n';
  }

  @override
  String fromStep(int n) {
    return 'From step $n';
  }

  @override
  String partFrom(String part, int n) {
    return '$part, from step $n';
  }

  @override
  String daysAWeek(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days a week',
      one: '1 day a week',
    );
    return '$_temp0';
  }

  @override
  String workoutsOf(int done, int all) {
    String _temp0 = intl.Intl.pluralLogic(
      all,
      locale: localeName,
      other: '$done of $all workouts done',
      one: '$done of 1 workout done',
    );
    return '$_temp0';
  }

  @override
  String setsEach(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n sets each', one: '1 set each');
    return '$_temp0';
  }

  @override
  String setsEachTo(int from, int to) {
    return '$from to $to sets each';
  }

  @override
  String get takeTurns => 'Upper and lower body take turns.';

  @override
  String newMoveWith(String what) {
    return 'New move, $what';
  }

  @override
  String workoutsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n workouts', one: '1 workout');
    return '$_temp0';
  }

  @override
  String alsoMuscles(String names) {
    return 'Also $names';
  }

  @override
  String andMore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n more moves, they change each time',
      one: '1 more move, it changes each time',
    );
    return '$_temp0';
  }

  @override
  String get coursePause => 'Pause the course';

  @override
  String get courseCarryOn => 'Carry on with the course';

  @override
  String get courseOver => 'Start over';

  @override
  String get courseOverSure => 'Start the course over?';

  @override
  String get courseOverWhy => 'You go back to step 1. Your history stays.';

  @override
  String get coursePaused => 'The course is paused';

  @override
  String andLast(String first, String last) {
    return '$first and $last';
  }

  @override
  String get countForCourse => 'Count for your course';

  @override
  String get moreTime => 'More time';

  @override
  String get imReady => 'I’m ready';

  @override
  String get littleWork => 'A little of the work';

  @override
  String get heatLittle => 'A little';

  @override
  String get featsTitle => 'Achievements';

  @override
  String featsNew(int n) {
    return '$n new';
  }

  @override
  String get featWorkout => 'First workout';

  @override
  String get featPushUp => 'First push-up';

  @override
  String get featDip => 'First dip';

  @override
  String get featPullUp => 'First pull-up';

  @override
  String get featPistol => 'First pistol squat';

  @override
  String get featLSit => 'First L-sit';

  @override
  String get featHandstand => 'First handstand';

  @override
  String get featMuscleUp => 'First muscle-up';

  @override
  String get featFrontLever => 'First front lever';

  @override
  String get featHumanFlag => 'First human flag';

  @override
  String get featPlanche => 'First planche';

  @override
  String get featSquat => 'Squat your weight';

  @override
  String get featBench => 'Bench your weight';

  @override
  String get featDeadlift => 'Deadlift your weight';

  @override
  String featOfWeight(String now, String goal) {
    return '$now of $goal';
  }

  @override
  String get featLineWorkouts => 'Workouts';

  @override
  String get featLineHours => 'Hours trained';

  @override
  String get featLineWeeks => 'Weeks in a row';

  @override
  String get featLineNights => 'Nights of 7 hours';

  @override
  String get featLineSteps => 'Days of 8,000 steps';

  @override
  String get featLineProtein => 'Days with enough protein';

  @override
  String featDoneHours(int n) {
    return '$n hours trained';
  }

  @override
  String featDoneWeeks(int n) {
    return '$n weeks in a row';
  }

  @override
  String featDonePart(String part) {
    return '$part finished';
  }

  @override
  String featDoneNights(int n) {
    return '$n nights of 7 hours';
  }

  @override
  String featDoneSteps(int n) {
    return '$n days of 8,000 steps';
  }

  @override
  String featDoneProtein(int n) {
    return '$n days with enough protein';
  }
}
