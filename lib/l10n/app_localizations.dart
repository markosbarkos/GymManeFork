import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'SAVE'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'DONE'**
  String get done;

  /// Button that confirms a number you picked, like your weight or height. The verb, not a workout set.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get set;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'HOME'**
  String get home;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'PROGRESS'**
  String get progress;

  /// No description provided for @exercises.
  ///
  /// In en, this message translates to:
  /// **'EXERCISES'**
  String get exercises;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'SETTINGS'**
  String get settings;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'TODAY'**
  String get today;

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'THIS WEEK'**
  String get thisWeek;

  /// No description provided for @recommended.
  ///
  /// In en, this message translates to:
  /// **'RECOMMENDED'**
  String get recommended;

  /// No description provided for @goal.
  ///
  /// In en, this message translates to:
  /// **'GOAL'**
  String get goal;

  /// No description provided for @volume.
  ///
  /// In en, this message translates to:
  /// **'VOLUME'**
  String get volume;

  /// No description provided for @setsToday.
  ///
  /// In en, this message translates to:
  /// **'SETS TODAY'**
  String get setsToday;

  /// No description provided for @prs.
  ///
  /// In en, this message translates to:
  /// **'PRs'**
  String get prs;

  /// No description provided for @todaysRoutine.
  ///
  /// In en, this message translates to:
  /// **'TODAY’S WORKOUT'**
  String get todaysRoutine;

  /// No description provided for @startWorkout.
  ///
  /// In en, this message translates to:
  /// **'START WORKOUT'**
  String get startWorkout;

  /// No description provided for @routines.
  ///
  /// In en, this message translates to:
  /// **'MY WORKOUTS'**
  String get routines;

  /// No description provided for @tools.
  ///
  /// In en, this message translates to:
  /// **'TOOLS'**
  String get tools;

  /// No description provided for @firstSessionHint.
  ///
  /// In en, this message translates to:
  /// **'Pick your muscles and start your first workout'**
  String get firstSessionHint;

  /// No description provided for @exerciseCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} exercise} other{{n} exercises}}'**
  String exerciseCount(int n);

  /// No description provided for @pushDay.
  ///
  /// In en, this message translates to:
  /// **'PUSH DAY'**
  String get pushDay;

  /// No description provided for @pullDay.
  ///
  /// In en, this message translates to:
  /// **'PULL DAY'**
  String get pullDay;

  /// No description provided for @legDay.
  ///
  /// In en, this message translates to:
  /// **'LEG DAY'**
  String get legDay;

  /// No description provided for @pushFocus.
  ///
  /// In en, this message translates to:
  /// **'Chest · Shoulders · Triceps'**
  String get pushFocus;

  /// No description provided for @pullFocus.
  ///
  /// In en, this message translates to:
  /// **'Back · Biceps · Traps'**
  String get pullFocus;

  /// No description provided for @legFocus.
  ///
  /// In en, this message translates to:
  /// **'Quads · Hamstrings · Glutes'**
  String get legFocus;

  /// No description provided for @train.
  ///
  /// In en, this message translates to:
  /// **'TRAIN'**
  String get train;

  /// No description provided for @tapMuscles.
  ///
  /// In en, this message translates to:
  /// **'Tap what you want to train'**
  String get tapMuscles;

  /// No description provided for @continueBtn.
  ///
  /// In en, this message translates to:
  /// **'CONTINUE'**
  String get continueBtn;

  /// No description provided for @searchAllExercises.
  ///
  /// In en, this message translates to:
  /// **'Search any exercise…'**
  String get searchAllExercises;

  /// No description provided for @inProgress.
  ///
  /// In en, this message translates to:
  /// **'IN PROGRESS'**
  String get inProgress;

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'PAUSED'**
  String get paused;

  /// No description provided for @last.
  ///
  /// In en, this message translates to:
  /// **'LAST'**
  String get last;

  /// No description provided for @rest.
  ///
  /// In en, this message translates to:
  /// **'REST'**
  String get rest;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'SKIP'**
  String get skip;

  /// No description provided for @addSet.
  ///
  /// In en, this message translates to:
  /// **'+ ADD SET'**
  String get addSet;

  /// No description provided for @finishSession.
  ///
  /// In en, this message translates to:
  /// **'FINISH SESSION'**
  String get finishSession;

  /// No description provided for @setDone.
  ///
  /// In en, this message translates to:
  /// **'SET DONE'**
  String get setDone;

  /// No description provided for @nextExercise.
  ///
  /// In en, this message translates to:
  /// **'NEXT EXERCISE'**
  String get nextExercise;

  /// No description provided for @dropExerciseAction.
  ///
  /// In en, this message translates to:
  /// **'Drop exercise'**
  String get dropExerciseAction;

  /// No description provided for @restOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get restOff;

  /// No description provided for @miniRest.
  ///
  /// In en, this message translates to:
  /// **'Rest-pause and cluster rest'**
  String get miniRest;

  /// No description provided for @gymPass.
  ///
  /// In en, this message translates to:
  /// **'Gym pass'**
  String get gymPass;

  /// No description provided for @gymPassEmpty.
  ///
  /// In en, this message translates to:
  /// **'Get in without the card'**
  String get gymPassEmpty;

  /// No description provided for @gymPassAdd.
  ///
  /// In en, this message translates to:
  /// **'Add pass'**
  String get gymPassAdd;

  /// No description provided for @gymPassScan.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of the code'**
  String get gymPassScan;

  /// No description provided for @gymPassScanHint.
  ///
  /// In en, this message translates to:
  /// **'With your phone’s camera'**
  String get gymPassScanHint;

  /// No description provided for @gymPassPhoto.
  ///
  /// In en, this message translates to:
  /// **'From a photo or screenshot'**
  String get gymPassPhoto;

  /// No description provided for @gymPassPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'For example, a screenshot from your gym’s app'**
  String get gymPassPhotoHint;

  /// No description provided for @gymPassType.
  ///
  /// In en, this message translates to:
  /// **'Type the number'**
  String get gymPassType;

  /// No description provided for @gymPassTypeHint.
  ///
  /// In en, this message translates to:
  /// **'For barcodes: the number printed under it'**
  String get gymPassTypeHint;

  /// No description provided for @gymPassNotFound.
  ///
  /// In en, this message translates to:
  /// **'No QR code in that picture. Try a sharper one or type the number.'**
  String get gymPassNotFound;

  /// No description provided for @gymPassName.
  ///
  /// In en, this message translates to:
  /// **'Gym name'**
  String get gymPassName;

  /// No description provided for @gymPassDefaultName.
  ///
  /// In en, this message translates to:
  /// **'My gym'**
  String get gymPassDefaultName;

  /// No description provided for @gymPassCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get gymPassCode;

  /// No description provided for @gymPassFormat.
  ///
  /// In en, this message translates to:
  /// **'Code type'**
  String get gymPassFormat;

  /// No description provided for @gymPassInvalid.
  ///
  /// In en, this message translates to:
  /// **'That number doesn’t fit this code type'**
  String get gymPassInvalid;

  /// No description provided for @gymPassShowHint.
  ///
  /// In en, this message translates to:
  /// **'Hold it to the reader'**
  String get gymPassShowHint;

  /// No description provided for @gymPassDeleted.
  ///
  /// In en, this message translates to:
  /// **'Pass deleted'**
  String get gymPassDeleted;

  /// No description provided for @gymPassEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit pass'**
  String get gymPassEdit;

  /// No description provided for @gymPassShow.
  ///
  /// In en, this message translates to:
  /// **'Show at the door'**
  String get gymPassShow;

  /// No description provided for @gymPassPrivate.
  ///
  /// In en, this message translates to:
  /// **'Only on your phone'**
  String get gymPassPrivate;

  /// No description provided for @gymPassColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get gymPassColor;

  /// No description provided for @gymPassRescan.
  ///
  /// In en, this message translates to:
  /// **'Read the code again'**
  String get gymPassRescan;

  /// No description provided for @gymPassReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the code…'**
  String get gymPassReading;

  /// No description provided for @gymPassMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get gymPassMember;

  /// No description provided for @bodyweightNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get bodyweightNoteHint;

  /// No description provided for @exerciseUnitSwitch.
  ///
  /// In en, this message translates to:
  /// **'Use {unit} for this exercise'**
  String exerciseUnitSwitch(String unit);

  /// No description provided for @setCol.
  ///
  /// In en, this message translates to:
  /// **'#'**
  String get setCol;

  /// No description provided for @repsCol.
  ///
  /// In en, this message translates to:
  /// **'REPS'**
  String get repsCol;

  /// No description provided for @weightCol.
  ///
  /// In en, this message translates to:
  /// **'WEIGHT ({unit})'**
  String weightCol(String unit);

  /// No description provided for @repsTitle.
  ///
  /// In en, this message translates to:
  /// **'REPS'**
  String get repsTitle;

  /// No description provided for @weightTitle.
  ///
  /// In en, this message translates to:
  /// **'WEIGHT ({unit})'**
  String weightTitle(String unit);

  /// No description provided for @sessionComplete.
  ///
  /// In en, this message translates to:
  /// **'WORKOUT LOGGED'**
  String get sessionComplete;

  /// No description provided for @finishHeadlinePr.
  ///
  /// In en, this message translates to:
  /// **'New personal record'**
  String get finishHeadlinePr;

  /// No description provided for @finishHeadlineGoal.
  ///
  /// In en, this message translates to:
  /// **'Weekly goal reached'**
  String get finishHeadlineGoal;

  /// No description provided for @finishHeadlineStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak alive'**
  String get finishHeadlineStreak;

  /// No description provided for @finishHeadlineDefault.
  ///
  /// In en, this message translates to:
  /// **'Another one in the bank'**
  String get finishHeadlineDefault;

  /// No description provided for @finishBodyPr.
  ///
  /// In en, this message translates to:
  /// **'You lifted more than ever on {prs, plural, one{an exercise} other{{prs} exercises}}. It is in your records now.'**
  String finishBodyPr(int prs);

  /// No description provided for @finishBodyGoal.
  ///
  /// In en, this message translates to:
  /// **'You hit the sessions you set out to do this week.'**
  String get finishBodyGoal;

  /// No description provided for @finishBodyStreak.
  ///
  /// In en, this message translates to:
  /// **'{streak} days in a row. The hard part is not stopping.'**
  String finishBodyStreak(int streak);

  /// No description provided for @finishBodyDefault.
  ///
  /// In en, this message translates to:
  /// **'Logged and counted. Consistency is what moves the numbers.'**
  String get finishBodyDefault;

  /// No description provided for @vsLastTime.
  ///
  /// In en, this message translates to:
  /// **'VS LAST TIME'**
  String get vsLastTime;

  /// No description provided for @firstTime.
  ///
  /// In en, this message translates to:
  /// **'First time logged'**
  String get firstTime;

  /// No description provided for @prCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} new record} other{{n} new records}}'**
  String prCount(int n);

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'DURATION'**
  String get duration;

  /// No description provided for @setsCaps.
  ///
  /// In en, this message translates to:
  /// **'SETS'**
  String get setsCaps;

  /// No description provided for @decrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get decrease;

  /// No description provided for @increase.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get increase;

  /// No description provided for @markSet.
  ///
  /// In en, this message translates to:
  /// **'Mark set {n} as done'**
  String markSet(int n);

  /// No description provided for @pauseWorkout.
  ///
  /// In en, this message translates to:
  /// **'Pause workout'**
  String get pauseWorkout;

  /// No description provided for @resumeWorkout.
  ///
  /// In en, this message translates to:
  /// **'Resume workout'**
  String get resumeWorkout;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard workout?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'Your sets from this session will be lost.'**
  String get discardBody;

  /// No description provided for @keepTraining.
  ///
  /// In en, this message translates to:
  /// **'Keep training'**
  String get keepTraining;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @notifRestChannel.
  ///
  /// In en, this message translates to:
  /// **'Rest timer'**
  String get notifRestChannel;

  /// No description provided for @notifRestChannelWhy.
  ///
  /// In en, this message translates to:
  /// **'Tells you when your rest between sets is over'**
  String get notifRestChannelWhy;

  /// No description provided for @notifAlertChannel.
  ///
  /// In en, this message translates to:
  /// **'Rest timer (alert)'**
  String get notifAlertChannel;

  /// No description provided for @notifAlertChannelWhy.
  ///
  /// In en, this message translates to:
  /// **'Shows a banner the moment your rest is over'**
  String get notifAlertChannelWhy;

  /// No description provided for @restOverTitle.
  ///
  /// In en, this message translates to:
  /// **'Rest over'**
  String get restOverTitle;

  /// No description provided for @restOverBody.
  ///
  /// In en, this message translates to:
  /// **'Back to it, next set is waiting.'**
  String get restOverBody;

  /// No description provided for @allTimeSets.
  ///
  /// In en, this message translates to:
  /// **'SETS'**
  String get allTimeSets;

  /// No description provided for @consistency.
  ///
  /// In en, this message translates to:
  /// **'CONSISTENCY'**
  String get consistency;

  /// No description provided for @sessionsLogged.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} session logged} other{{n} sessions logged}}'**
  String sessionsLogged(int n);

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{n}-day streak'**
  String streakDays(int n);

  /// No description provided for @bodyweight.
  ///
  /// In en, this message translates to:
  /// **'BODYWEIGHT'**
  String get bodyweight;

  /// No description provided for @logBodyweight.
  ///
  /// In en, this message translates to:
  /// **'LOG BODYWEIGHT'**
  String get logBodyweight;

  /// No description provided for @trackWeight.
  ///
  /// In en, this message translates to:
  /// **'Track your weight over time'**
  String get trackWeight;

  /// No description provided for @bodyMap.
  ///
  /// In en, this message translates to:
  /// **'Body Map'**
  String get bodyMap;

  /// No description provided for @days7.
  ///
  /// In en, this message translates to:
  /// **'7D'**
  String get days7;

  /// No description provided for @days30.
  ///
  /// In en, this message translates to:
  /// **'30D'**
  String get days30;

  /// No description provided for @days90.
  ///
  /// In en, this message translates to:
  /// **'90D'**
  String get days90;

  /// No description provided for @days365.
  ///
  /// In en, this message translates to:
  /// **'1Y'**
  String get days365;

  /// No description provided for @daysAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get daysAll;

  /// No description provided for @weeklyAvgTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly average'**
  String get weeklyAvgTitle;

  /// No description provided for @weekOfDate.
  ///
  /// In en, this message translates to:
  /// **'Week of {date}'**
  String weekOfDate(String date);

  /// No description provided for @weightChangeRange.
  ///
  /// In en, this message translates to:
  /// **'{change} in this period'**
  String weightChangeRange(String change);

  /// No description provided for @heatLow.
  ///
  /// In en, this message translates to:
  /// **'Untouched'**
  String get heatLow;

  /// No description provided for @heatHigh.
  ///
  /// In en, this message translates to:
  /// **'Full volume'**
  String get heatHigh;

  /// No description provided for @muscleMapEmpty.
  ///
  /// In en, this message translates to:
  /// **'Log a workout to light up your body'**
  String get muscleMapEmpty;

  /// No description provided for @personalRecords.
  ///
  /// In en, this message translates to:
  /// **'PERSONAL RECORDS'**
  String get personalRecords;

  /// No description provided for @oneRmEst.
  ///
  /// In en, this message translates to:
  /// **'1RM est. {w}'**
  String oneRmEst(String w);

  /// No description provided for @restDayShort.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get restDayShort;

  /// No description provided for @restDay.
  ///
  /// In en, this message translates to:
  /// **'Rest day, nothing logged.'**
  String get restDay;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteEntry.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get deleteEntry;

  /// No description provided for @deleteEntryBody.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be removed from this day, and from your records and charts.'**
  String deleteEntryBody(String name);

  /// No description provided for @bodyweightHistory.
  ///
  /// In en, this message translates to:
  /// **'HISTORY'**
  String get bodyweightHistory;

  /// No description provided for @exercisesCaps.
  ///
  /// In en, this message translates to:
  /// **'EXERCISES'**
  String get exercisesCaps;

  /// No description provided for @timeCaps.
  ///
  /// In en, this message translates to:
  /// **'TIME'**
  String get timeCaps;

  /// No description provided for @libraryCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} exercise in your library} other{{n} exercises in your library}}'**
  String libraryCount(int n);

  /// No description provided for @searchExercises.
  ///
  /// In en, this message translates to:
  /// **'Search exercises'**
  String get searchExercises;

  /// No description provided for @muscleFilter.
  ///
  /// In en, this message translates to:
  /// **'MUSCLE'**
  String get muscleFilter;

  /// No description provided for @levelFilter.
  ///
  /// In en, this message translates to:
  /// **'LEVEL'**
  String get levelFilter;

  /// No description provided for @kindLabel.
  ///
  /// In en, this message translates to:
  /// **'TYPE'**
  String get kindLabel;

  /// No description provided for @kindStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get kindStrength;

  /// No description provided for @kindCalisthenics.
  ///
  /// In en, this message translates to:
  /// **'Calisthenics'**
  String get kindCalisthenics;

  /// No description provided for @kindCardio.
  ///
  /// In en, this message translates to:
  /// **'Cardio'**
  String get kindCardio;

  /// No description provided for @kindStretch.
  ///
  /// In en, this message translates to:
  /// **'Stretching'**
  String get kindStretch;

  /// No description provided for @newExercise.
  ///
  /// In en, this message translates to:
  /// **'NEW EXERCISE'**
  String get newExercise;

  /// No description provided for @exerciseName.
  ///
  /// In en, this message translates to:
  /// **'Exercise name'**
  String get exerciseName;

  /// No description provided for @equipmentLabel.
  ///
  /// In en, this message translates to:
  /// **'EQUIPMENT'**
  String get equipmentLabel;

  /// No description provided for @addExercise.
  ///
  /// In en, this message translates to:
  /// **'ADD EXERCISE'**
  String get addExercise;

  /// No description provided for @advanced.
  ///
  /// In en, this message translates to:
  /// **'ADVANCED'**
  String get advanced;

  /// No description provided for @demoMedia.
  ///
  /// In en, this message translates to:
  /// **'DEMO'**
  String get demoMedia;

  /// No description provided for @addMedia.
  ///
  /// In en, this message translates to:
  /// **'Add media'**
  String get addMedia;

  /// No description provided for @mediaHint.
  ///
  /// In en, this message translates to:
  /// **'Image, GIF or video'**
  String get mediaHint;

  /// No description provided for @changeMedia.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeMedia;

  /// No description provided for @videoSelected.
  ///
  /// In en, this message translates to:
  /// **'Video selected'**
  String get videoSelected;

  /// No description provided for @favouritesOnly.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get favouritesOnly;

  /// No description provided for @noFavouritesYet.
  ///
  /// In en, this message translates to:
  /// **'No favourites yet'**
  String get noFavouritesYet;

  /// No description provided for @noFavouritesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the star on an exercise to keep it here.'**
  String get noFavouritesHint;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @quickAddAmount.
  ///
  /// In en, this message translates to:
  /// **'How much you had'**
  String get quickAddAmount;

  /// No description provided for @homeCardsTitle.
  ///
  /// In en, this message translates to:
  /// **'Home cards'**
  String get homeCardsTitle;

  /// No description provided for @homeCardFocus.
  ///
  /// In en, this message translates to:
  /// **'Suggest a workout'**
  String get homeCardFocus;

  /// No description provided for @homeCardSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get homeCardSteps;

  /// No description provided for @homeCardWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get homeCardWeek;

  /// No description provided for @homeCardRoutines.
  ///
  /// In en, this message translates to:
  /// **'My workouts'**
  String get homeCardRoutines;

  /// No description provided for @homeCardRecommended.
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get homeCardRecommended;

  /// No description provided for @textSizeSetting.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSizeSetting;

  /// No description provided for @textSizeSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get textSizeSmall;

  /// No description provided for @textSizeNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get textSizeNormal;

  /// No description provided for @textSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get textSizeLarge;

  /// No description provided for @textSizeHint.
  ///
  /// In en, this message translates to:
  /// **'On top of your phone’s text size'**
  String get textSizeHint;

  /// No description provided for @calmMotionSetting.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get calmMotionSetting;

  /// No description provided for @calmMotionHint.
  ///
  /// In en, this message translates to:
  /// **'Screens appear without sliding in'**
  String get calmMotionHint;

  /// No description provided for @dishArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get dishArchive;

  /// No description provided for @dishUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get dishUnarchive;

  /// No description provided for @dishArchivedToast.
  ///
  /// In en, this message translates to:
  /// **'Dish archived'**
  String get dishArchivedToast;

  /// No description provided for @filterShowLabel.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get filterShowLabel;

  /// No description provided for @noExercisesFound.
  ///
  /// In en, this message translates to:
  /// **'No exercises found'**
  String get noExercisesFound;

  /// No description provided for @noExercisesHint.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or clear your filters.'**
  String get noExercisesHint;

  /// No description provided for @personalRecord.
  ///
  /// In en, this message translates to:
  /// **'PERSONAL RECORD'**
  String get personalRecord;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'HISTORY'**
  String get history;

  /// No description provided for @noHistory.
  ///
  /// In en, this message translates to:
  /// **'No workouts with it yet'**
  String get noHistory;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'NOTES'**
  String get notes;

  /// No description provided for @notePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Cues, setup, how it felt…'**
  String get notePlaceholder;

  /// No description provided for @notHere.
  ///
  /// In en, this message translates to:
  /// **'No {gear} at {place}'**
  String notHere(String gear, String place);

  /// No description provided for @notHereWhy.
  ///
  /// In en, this message translates to:
  /// **'Swap it for something you can actually load today.'**
  String get notHereWhy;

  /// No description provided for @altHere.
  ///
  /// In en, this message translates to:
  /// **'WHAT YOU CAN DO HERE'**
  String get altHere;

  /// No description provided for @places.
  ///
  /// In en, this message translates to:
  /// **'MY PLACES'**
  String get places;

  /// No description provided for @placeAll.
  ///
  /// In en, this message translates to:
  /// **'Anywhere'**
  String get placeAll;

  /// No description provided for @placeNew.
  ///
  /// In en, this message translates to:
  /// **'New place'**
  String get placeNew;

  /// No description provided for @placeNamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Home, gym, the park…'**
  String get placeNamePlaceholder;

  /// No description provided for @placeGearLabel.
  ///
  /// In en, this message translates to:
  /// **'WHAT IS THERE'**
  String get placeGearLabel;

  /// No description provided for @placeExercises.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 exercise} other{{n} exercises}} here'**
  String placeExercises(int n);

  /// No description provided for @placeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Train wherever you are'**
  String get placeEmptyTitle;

  /// No description provided for @placeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pick one to start, edit it later.'**
  String get placeEmptyBody;

  /// No description provided for @placeDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete place'**
  String get placeDeleteTitle;

  /// No description provided for @placeDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Only the place goes. Your exercises and sessions stay.'**
  String get placeDeleteBody;

  /// No description provided for @placeGym.
  ///
  /// In en, this message translates to:
  /// **'Gym'**
  String get placeGym;

  /// No description provided for @placeHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get placeHome;

  /// No description provided for @placeOutdoors.
  ///
  /// In en, this message translates to:
  /// **'Outdoors'**
  String get placeOutdoors;

  /// No description provided for @placeFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'PLACE'**
  String get placeFilterLabel;

  /// No description provided for @noGearOnly.
  ///
  /// In en, this message translates to:
  /// **'No kit'**
  String get noGearOnly;

  /// No description provided for @placeActive.
  ///
  /// In en, this message translates to:
  /// **'Training at {name}'**
  String placeActive(String name);

  /// No description provided for @noteCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No notes} one{1 note} other{{n} notes}}'**
  String noteCount(int n);

  /// No description provided for @newNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get newNote;

  /// No description provided for @editNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get editNote;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'ADD NOTE'**
  String get addNote;

  /// No description provided for @noteNoneForExercise.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get noteNoneForExercise;

  /// No description provided for @noteRemoveMedia.
  ///
  /// In en, this message translates to:
  /// **'Remove attachment'**
  String get noteRemoveMedia;

  /// No description provided for @deleteNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get deleteNoteTitle;

  /// No description provided for @deleteNoteBody.
  ///
  /// In en, this message translates to:
  /// **'The note and anything attached to it go for good.'**
  String get deleteNoteBody;

  /// No description provided for @noteToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get noteToday;

  /// No description provided for @noteYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get noteYesterday;

  /// No description provided for @notePrevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get notePrevMonth;

  /// No description provided for @noteNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get noteNextMonth;

  /// No description provided for @measureBodyfat.
  ///
  /// In en, this message translates to:
  /// **'Body fat'**
  String get measureBodyfat;

  /// No description provided for @timeline.
  ///
  /// In en, this message translates to:
  /// **'TIMELINE'**
  String get timeline;

  /// No description provided for @timelineHint.
  ///
  /// In en, this message translates to:
  /// **'Same pose, same spot, same light'**
  String get timelineHint;

  /// No description provided for @timelineEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your first photo starts the clock'**
  String get timelineEmptyTitle;

  /// No description provided for @photoCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No photos} one{1 photo} other{{n} photos}}'**
  String photoCount(int n);

  /// No description provided for @poseFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get poseFront;

  /// No description provided for @poseSide.
  ///
  /// In en, this message translates to:
  /// **'Side'**
  String get poseSide;

  /// No description provided for @poseBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get poseBack;

  /// No description provided for @photoEvery.
  ///
  /// In en, this message translates to:
  /// **'REMIND ME'**
  String get photoEvery;

  /// No description provided for @photoEveryDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Every day} other{Every {n} days}}'**
  String photoEveryDays(int n);

  /// No description provided for @photoEveryOff.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get photoEveryOff;

  /// No description provided for @timelineEvery.
  ///
  /// In en, this message translates to:
  /// **'GROUP EVERY'**
  String get timelineEvery;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @photoNextIn.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Next photo tomorrow} other{Next photo in {n} days}}'**
  String photoNextIn(int n);

  /// No description provided for @photoDueNow.
  ///
  /// In en, this message translates to:
  /// **'Photo due: grab it today'**
  String get photoDueNow;

  /// No description provided for @addTodayPhotos.
  ///
  /// In en, this message translates to:
  /// **'ADD TODAY’S PHOTOS'**
  String get addTodayPhotos;

  /// No description provided for @posePhoto.
  ///
  /// In en, this message translates to:
  /// **'{pose} photo'**
  String posePhoto(String pose);

  /// No description provided for @compare.
  ///
  /// In en, this message translates to:
  /// **'COMPARE'**
  String get compare;

  /// No description provided for @compareNeedTwo.
  ///
  /// In en, this message translates to:
  /// **'Your next photo makes the before and after'**
  String get compareNeedTwo;

  /// No description provided for @dayNumber.
  ///
  /// In en, this message translates to:
  /// **'Day {n}'**
  String dayNumber(int n);

  /// No description provided for @daysApart.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Same day} one{1 day apart} other{{n} days apart}}'**
  String daysApart(int n);

  /// No description provided for @deleteEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this day'**
  String get deleteEntryTitle;

  /// No description provided for @deleteDayBody.
  ///
  /// In en, this message translates to:
  /// **'Its photos go with it, for good.'**
  String get deleteDayBody;

  /// No description provided for @timelinePhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get timelinePhotos;

  /// No description provided for @timelineBody.
  ///
  /// In en, this message translates to:
  /// **'Muscle map'**
  String get timelineBody;

  /// No description provided for @timelineBodyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Log a workout to start your muscle map'**
  String get timelineBodyEmpty;

  /// No description provided for @timelineBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Built from your own sets, nothing to upload.'**
  String get timelineBodyHint;

  /// No description provided for @timelineWindow.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String timelineWindow(String from, String to);

  /// No description provided for @sessionCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No sessions} one{1 session} other{{n} sessions}}'**
  String sessionCount(int n);

  /// No description provided for @notifPhotoChannel.
  ///
  /// In en, this message translates to:
  /// **'Progress photos'**
  String get notifPhotoChannel;

  /// No description provided for @notifPhotoChannelWhy.
  ///
  /// In en, this message translates to:
  /// **'A nudge when your next progress photo is due.'**
  String get notifPhotoChannelWhy;

  /// No description provided for @notifPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for your progress photo'**
  String get notifPhotoTitle;

  /// No description provided for @notifPhotoBody.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 day} other{{n} days}} since the last one. Same pose, same light.'**
  String notifPhotoBody(int n);

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'SHARE'**
  String get share;

  /// No description provided for @sharePick.
  ///
  /// In en, this message translates to:
  /// **'What do you want to show?'**
  String get sharePick;

  /// No description provided for @shareStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak and consistency'**
  String get shareStreak;

  /// No description provided for @shareBody.
  ///
  /// In en, this message translates to:
  /// **'Muscles worked'**
  String get shareBody;

  /// No description provided for @shareCompare.
  ///
  /// In en, this message translates to:
  /// **'Before and after'**
  String get shareCompare;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'The card could not be built'**
  String get shareFailed;

  /// No description provided for @shareWeekOf.
  ///
  /// In en, this message translates to:
  /// **'LAST 7 DAYS'**
  String get shareWeekOf;

  /// No description provided for @shareStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'DAY STREAK'**
  String get shareStreakLabel;

  /// No description provided for @shareSessionsLabel.
  ///
  /// In en, this message translates to:
  /// **'SESSIONS'**
  String get shareSessionsLabel;

  /// No description provided for @shareVolumeLabel.
  ///
  /// In en, this message translates to:
  /// **'VOLUME'**
  String get shareVolumeLabel;

  /// No description provided for @restForExercise.
  ///
  /// In en, this message translates to:
  /// **'REST FOR THIS EXERCISE'**
  String get restForExercise;

  /// No description provided for @restUsingDefault.
  ///
  /// In en, this message translates to:
  /// **'Using your default'**
  String get restUsingDefault;

  /// No description provided for @restCustom.
  ///
  /// In en, this message translates to:
  /// **'Only for this one'**
  String get restCustom;

  /// No description provided for @setType.
  ///
  /// In en, this message translates to:
  /// **'SET TYPE'**
  String get setType;

  /// No description provided for @setTypeNormal.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get setTypeNormal;

  /// No description provided for @setTypeWarmup.
  ///
  /// In en, this message translates to:
  /// **'Warm-up'**
  String get setTypeWarmup;

  /// No description provided for @setTypeDrop.
  ///
  /// In en, this message translates to:
  /// **'Drop set'**
  String get setTypeDrop;

  /// No description provided for @setTypeFailure.
  ///
  /// In en, this message translates to:
  /// **'To failure'**
  String get setTypeFailure;

  /// No description provided for @addWarmup.
  ///
  /// In en, this message translates to:
  /// **'WARM-UP'**
  String get addWarmup;

  /// No description provided for @platesPerSide.
  ///
  /// In en, this message translates to:
  /// **'Per side: {plates}'**
  String platesPerSide(String plates);

  /// No description provided for @howTo.
  ///
  /// In en, this message translates to:
  /// **'HOW TO'**
  String get howTo;

  /// No description provided for @similar.
  ///
  /// In en, this message translates to:
  /// **'SIMILAR'**
  String get similar;

  /// No description provided for @primaryLabel.
  ///
  /// In en, this message translates to:
  /// **'PRIMARY'**
  String get primaryLabel;

  /// No description provided for @secondaryLabel.
  ///
  /// In en, this message translates to:
  /// **'SECONDARY'**
  String get secondaryLabel;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @setCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} set} other{{n} sets}}'**
  String setCount(int n);

  /// No description provided for @volumeSuffix.
  ///
  /// In en, this message translates to:
  /// **'{v} volume'**
  String volumeSuffix(String v);

  /// No description provided for @weeklyPlan.
  ///
  /// In en, this message translates to:
  /// **'WEEKLY PLAN'**
  String get weeklyPlan;

  /// No description provided for @yourRoutines.
  ///
  /// In en, this message translates to:
  /// **'YOUR WORKOUTS'**
  String get yourRoutines;

  /// No description provided for @routineName.
  ///
  /// In en, this message translates to:
  /// **'Workout name'**
  String get routineName;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'SCHEDULE'**
  String get schedule;

  /// No description provided for @addFromList.
  ///
  /// In en, this message translates to:
  /// **'Add exercises from the list below.'**
  String get addFromList;

  /// No description provided for @addExercises.
  ///
  /// In en, this message translates to:
  /// **'Add exercises'**
  String get addExercises;

  /// No description provided for @deleteRoutine.
  ///
  /// In en, this message translates to:
  /// **'Delete this workout?'**
  String get deleteRoutine;

  /// No description provided for @exercisesWithCount.
  ///
  /// In en, this message translates to:
  /// **'EXERCISES · {n}'**
  String exercisesWithCount(int n);

  /// No description provided for @setDay.
  ///
  /// In en, this message translates to:
  /// **'SET {day}'**
  String setDay(String day);

  /// No description provided for @newRoutineName.
  ///
  /// In en, this message translates to:
  /// **'New workout'**
  String get newRoutineName;

  /// No description provided for @reorderHandle.
  ///
  /// In en, this message translates to:
  /// **'Reorder {name}'**
  String reorderHandle(String name);

  /// No description provided for @removeFromRoutine.
  ///
  /// In en, this message translates to:
  /// **'Remove from workout'**
  String get removeFromRoutine;

  /// No description provided for @dropExercise.
  ///
  /// In en, this message translates to:
  /// **'Drop this exercise?'**
  String get dropExercise;

  /// No description provided for @dropExerciseBody.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" leaves this workout. Nothing logged is lost.'**
  String dropExerciseBody(String name);

  /// No description provided for @drop.
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get drop;

  /// No description provided for @resetData.
  ///
  /// In en, this message translates to:
  /// **'Delete all my data'**
  String get resetData;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete everything?'**
  String get resetTitle;

  /// No description provided for @resetBody.
  ///
  /// In en, this message translates to:
  /// **'Your history, records, workouts, notes and profile. This cannot be undone: export a backup first if you might want it.'**
  String get resetBody;

  /// No description provided for @resetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get resetConfirm;

  /// No description provided for @resetDone.
  ///
  /// In en, this message translates to:
  /// **'All data deleted'**
  String get resetDone;

  /// No description provided for @support.
  ///
  /// In en, this message translates to:
  /// **'SUPPORT'**
  String get support;

  /// No description provided for @buyCoffee.
  ///
  /// In en, this message translates to:
  /// **'Buy me a coffee'**
  String get buyCoffee;

  /// No description provided for @cantOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the link'**
  String get cantOpenLink;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkTheme;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightTheme;

  /// No description provided for @amoledTheme.
  ///
  /// In en, this message translates to:
  /// **'AMOLED black'**
  String get amoledTheme;

  /// No description provided for @editDuration.
  ///
  /// In en, this message translates to:
  /// **'Workout length'**
  String get editDuration;

  /// No description provided for @sessionName.
  ///
  /// In en, this message translates to:
  /// **'Workout name'**
  String get sessionName;

  /// No description provided for @nameWorkout.
  ///
  /// In en, this message translates to:
  /// **'Name it'**
  String get nameWorkout;

  /// No description provided for @sessionNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Legs, Push, Full body'**
  String get sessionNameHint;

  /// No description provided for @secondaryPickHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the other muscles this exercise works.'**
  String get secondaryPickHint;

  /// No description provided for @unitsLabel.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get unitsLabel;

  /// No description provided for @restTimer.
  ///
  /// In en, this message translates to:
  /// **'Rest timer'**
  String get restTimer;

  /// No description provided for @alarmBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off'**
  String get alarmBlockedTitle;

  /// No description provided for @alarmBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'The rest alarm won’t go off with the screen locked'**
  String get alarmBlockedBody;

  /// No description provided for @alarmBlockedAction.
  ///
  /// In en, this message translates to:
  /// **'TURN ON'**
  String get alarmBlockedAction;

  /// No description provided for @alarmSound.
  ///
  /// In en, this message translates to:
  /// **'Rest alarm sound'**
  String get alarmSound;

  /// No description provided for @alarmDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get alarmDefaultName;

  /// No description provided for @alarmSoundHint.
  ///
  /// In en, this message translates to:
  /// **'Use your own, up to 15 seconds'**
  String get alarmSoundHint;

  /// No description provided for @alarmChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a sound…'**
  String get alarmChoose;

  /// No description provided for @alarmPreview.
  ///
  /// In en, this message translates to:
  /// **'Play current sound'**
  String get alarmPreview;

  /// No description provided for @alarmReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get alarmReset;

  /// No description provided for @alarmTooLong.
  ///
  /// In en, this message translates to:
  /// **'That sound is longer than 15 seconds'**
  String get alarmTooLong;

  /// No description provided for @alarmInvalid.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read that audio file'**
  String get alarmInvalid;

  /// No description provided for @alarmChanged.
  ///
  /// In en, this message translates to:
  /// **'Alarm sound set to \"{name}\"'**
  String alarmChanged(String name);

  /// No description provided for @alarmChangedDefault.
  ///
  /// In en, this message translates to:
  /// **'Back to the default sound'**
  String get alarmChangedDefault;

  /// No description provided for @background.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get background;

  /// No description provided for @bgNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get bgNone;

  /// No description provided for @bgDots.
  ///
  /// In en, this message translates to:
  /// **'Dots'**
  String get bgDots;

  /// No description provided for @bgGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get bgGrid;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export workouts (CSV)'**
  String get exportCsv;

  /// No description provided for @exportBackup.
  ///
  /// In en, this message translates to:
  /// **'Export backup (ZIP)'**
  String get exportBackup;

  /// No description provided for @importBackup.
  ///
  /// In en, this message translates to:
  /// **'Import backup'**
  String get importBackup;

  /// No description provided for @importHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a GymMane backup (.zip or .json). It replaces everything you have now, photos included.'**
  String get importHint;

  /// No description provided for @import.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get import;

  /// No description provided for @chooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get chooseFile;

  /// No description provided for @importFromApp.
  ///
  /// In en, this message translates to:
  /// **'Import from another app'**
  String get importFromApp;

  /// No description provided for @importUnknownFormat.
  ///
  /// In en, this message translates to:
  /// **'That file needs date, exercise, reps and weight columns'**
  String get importUnknownFormat;

  /// No description provided for @importZipNoWeights.
  ///
  /// In en, this message translates to:
  /// **'That zip has no weight file in it'**
  String get importZipNoWeights;

  /// No description provided for @importWeights.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Imported {n} weigh-in} other{Imported {n} weigh-ins}}'**
  String importWeights(int n);

  /// No description provided for @importReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read that file'**
  String get importReadFailed;

  /// No description provided for @importUnitTitle.
  ///
  /// In en, this message translates to:
  /// **'Which unit is that file in?'**
  String get importUnitTitle;

  /// No description provided for @importUnitBody.
  ///
  /// In en, this message translates to:
  /// **'This export doesn’t say which unit the weights are in.'**
  String get importUnitBody;

  /// No description provided for @importNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing new to import'**
  String get importNothing;

  /// No description provided for @importDone.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Imported {n} session} other{Imported {n} sessions}}'**
  String importDone(int n);

  /// No description provided for @aboutGymmane.
  ///
  /// In en, this message translates to:
  /// **'About GymMane'**
  String get aboutGymmane;

  /// No description provided for @yourProfile.
  ///
  /// In en, this message translates to:
  /// **'YOUR PROFILE'**
  String get yourProfile;

  /// No description provided for @autofills.
  ///
  /// In en, this message translates to:
  /// **'For your calories and protein'**
  String get autofills;

  /// No description provided for @nameLabel.
  ///
  /// In en, this message translates to:
  /// **'NAME'**
  String get nameLabel;

  /// No description provided for @sexLabel.
  ///
  /// In en, this message translates to:
  /// **'SEX'**
  String get sexLabel;

  /// No description provided for @macroProtein.
  ///
  /// In en, this message translates to:
  /// **'PROTEIN'**
  String get macroProtein;

  /// No description provided for @macroCarbs.
  ///
  /// In en, this message translates to:
  /// **'CARBS'**
  String get macroCarbs;

  /// No description provided for @macroFat.
  ///
  /// In en, this message translates to:
  /// **'FAT'**
  String get macroFat;

  /// No description provided for @male.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get male;

  /// No description provided for @female.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get female;

  /// No description provided for @ageLabel.
  ///
  /// In en, this message translates to:
  /// **'AGE'**
  String get ageLabel;

  /// No description provided for @birthDate.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get birthDate;

  /// No description provided for @heightLabel.
  ///
  /// In en, this message translates to:
  /// **'HEIGHT'**
  String get heightLabel;

  /// No description provided for @weightLabel.
  ///
  /// In en, this message translates to:
  /// **'WEIGHT'**
  String get weightLabel;

  /// No description provided for @weeklyGoal.
  ///
  /// In en, this message translates to:
  /// **'WEEKLY GOAL'**
  String get weeklyGoal;

  /// No description provided for @activityLabel.
  ///
  /// In en, this message translates to:
  /// **'ACTIVITY'**
  String get activityLabel;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get addPhoto;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @chooseGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseGallery;

  /// No description provided for @backupImported.
  ///
  /// In en, this message translates to:
  /// **'Backup imported'**
  String get backupImported;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read that backup'**
  String get backupFailed;

  /// No description provided for @nothingToExport.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export yet: log a session first'**
  String get nothingToExport;

  /// No description provided for @result.
  ///
  /// In en, this message translates to:
  /// **'RESULT'**
  String get result;

  /// No description provided for @neck.
  ///
  /// In en, this message translates to:
  /// **'NECK'**
  String get neck;

  /// No description provided for @waist.
  ///
  /// In en, this message translates to:
  /// **'WAIST'**
  String get waist;

  /// No description provided for @hip.
  ///
  /// In en, this message translates to:
  /// **'HIP (for women)'**
  String get hip;

  /// No description provided for @targetWeight.
  ///
  /// In en, this message translates to:
  /// **'TARGET WEIGHT'**
  String get targetWeight;

  /// No description provided for @barWeight.
  ///
  /// In en, this message translates to:
  /// **'BAR WEIGHT'**
  String get barWeight;

  /// No description provided for @perSide.
  ///
  /// In en, this message translates to:
  /// **'PER SIDE'**
  String get perSide;

  /// No description provided for @actSedentary.
  ///
  /// In en, this message translates to:
  /// **'Sedentary'**
  String get actSedentary;

  /// No description provided for @actLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get actLight;

  /// No description provided for @actActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get actActive;

  /// No description provided for @actModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get actModerate;

  /// No description provided for @actSedentaryHint.
  ///
  /// In en, this message translates to:
  /// **'Desk job and little or no training'**
  String get actSedentaryHint;

  /// No description provided for @actLightHint.
  ///
  /// In en, this message translates to:
  /// **'You train 1 or 2 days a week'**
  String get actLightHint;

  /// No description provided for @actModerateHint.
  ///
  /// In en, this message translates to:
  /// **'You train 3 to 5 days a week'**
  String get actModerateHint;

  /// No description provided for @actActiveHint.
  ///
  /// In en, this message translates to:
  /// **'You train 6 or 7 days a week or have a physical job'**
  String get actActiveHint;

  /// No description provided for @activityFromWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Your workouts say: {level}'**
  String activityFromWorkouts(String level);

  /// No description provided for @activityUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get activityUse;

  /// No description provided for @muscleChest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get muscleChest;

  /// No description provided for @muscleBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get muscleBack;

  /// No description provided for @muscleLowerBack.
  ///
  /// In en, this message translates to:
  /// **'Lower back'**
  String get muscleLowerBack;

  /// No description provided for @muscleShoulders.
  ///
  /// In en, this message translates to:
  /// **'Shoulders'**
  String get muscleShoulders;

  /// No description provided for @muscleBiceps.
  ///
  /// In en, this message translates to:
  /// **'Biceps'**
  String get muscleBiceps;

  /// No description provided for @muscleTriceps.
  ///
  /// In en, this message translates to:
  /// **'Triceps'**
  String get muscleTriceps;

  /// No description provided for @muscleForearm.
  ///
  /// In en, this message translates to:
  /// **'Forearm'**
  String get muscleForearm;

  /// No description provided for @muscleTrapezius.
  ///
  /// In en, this message translates to:
  /// **'Trapezius'**
  String get muscleTrapezius;

  /// No description provided for @muscleAbdomen.
  ///
  /// In en, this message translates to:
  /// **'Abdomen'**
  String get muscleAbdomen;

  /// No description provided for @muscleObliques.
  ///
  /// In en, this message translates to:
  /// **'Obliques'**
  String get muscleObliques;

  /// No description provided for @muscleQuads.
  ///
  /// In en, this message translates to:
  /// **'Quads'**
  String get muscleQuads;

  /// No description provided for @muscleHamstrings.
  ///
  /// In en, this message translates to:
  /// **'Hamstrings'**
  String get muscleHamstrings;

  /// No description provided for @muscleGlutes.
  ///
  /// In en, this message translates to:
  /// **'Glutes'**
  String get muscleGlutes;

  /// No description provided for @muscleCalves.
  ///
  /// In en, this message translates to:
  /// **'Calves'**
  String get muscleCalves;

  /// No description provided for @mgChest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get mgChest;

  /// No description provided for @mgBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get mgBack;

  /// No description provided for @mgLegs.
  ///
  /// In en, this message translates to:
  /// **'Legs'**
  String get mgLegs;

  /// No description provided for @mgShoulders.
  ///
  /// In en, this message translates to:
  /// **'Shoulders'**
  String get mgShoulders;

  /// No description provided for @mgArms.
  ///
  /// In en, this message translates to:
  /// **'Arms'**
  String get mgArms;

  /// No description provided for @mgCore.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get mgCore;

  /// No description provided for @equipBarbell.
  ///
  /// In en, this message translates to:
  /// **'Barbell'**
  String get equipBarbell;

  /// No description provided for @equipDumbbell.
  ///
  /// In en, this message translates to:
  /// **'Dumbbell'**
  String get equipDumbbell;

  /// No description provided for @equipCable.
  ///
  /// In en, this message translates to:
  /// **'Cable'**
  String get equipCable;

  /// No description provided for @equipMachine.
  ///
  /// In en, this message translates to:
  /// **'Machine'**
  String get equipMachine;

  /// No description provided for @equipBodyweight.
  ///
  /// In en, this message translates to:
  /// **'Bodyweight'**
  String get equipBodyweight;

  /// No description provided for @equipWeighted.
  ///
  /// In en, this message translates to:
  /// **'Weighted'**
  String get equipWeighted;

  /// No description provided for @equipBand.
  ///
  /// In en, this message translates to:
  /// **'Band'**
  String get equipBand;

  /// No description provided for @equipKettlebell.
  ///
  /// In en, this message translates to:
  /// **'Kettlebell'**
  String get equipKettlebell;

  /// No description provided for @equipRings.
  ///
  /// In en, this message translates to:
  /// **'Rings'**
  String get equipRings;

  /// No description provided for @equipOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get equipOther;

  /// No description provided for @diffBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get diffBeginner;

  /// No description provided for @diffAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get diffAdvanced;

  /// No description provided for @diffIntermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get diffIntermediate;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'ABOUT'**
  String get about;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {v}'**
  String version(String v);

  /// No description provided for @daysUnit.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{day} other{days}}'**
  String daysUnit(int n);

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'RESET'**
  String get reset;

  /// No description provided for @perWeek.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} session a week} other{{n} sessions a week}}'**
  String perWeek(int n);

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'NEXT'**
  String get next;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'BACK'**
  String get back;

  /// No description provided for @skip2.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip2;

  /// No description provided for @sourceCode.
  ///
  /// In en, this message translates to:
  /// **'SOURCE CODE'**
  String get sourceCode;

  /// No description provided for @suggested.
  ///
  /// In en, this message translates to:
  /// **'SUGGESTED'**
  String get suggested;

  /// No description provided for @results.
  ///
  /// In en, this message translates to:
  /// **'RESULTS'**
  String get results;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No exercise matches that search.'**
  String get noMatches;

  /// No description provided for @editEntry.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editEntry;

  /// No description provided for @removeSet.
  ///
  /// In en, this message translates to:
  /// **'Remove set'**
  String get removeSet;

  /// No description provided for @continueWorkout.
  ///
  /// In en, this message translates to:
  /// **'CONTINUE'**
  String get continueWorkout;

  /// No description provided for @continueWorkoutBody.
  ///
  /// In en, this message translates to:
  /// **'It opens again with its sets ticked and keeps its day.'**
  String get continueWorkoutBody;

  /// No description provided for @repsOnly.
  ///
  /// In en, this message translates to:
  /// **'Reps only'**
  String get repsOnly;

  /// No description provided for @repsOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Log this exercise without weight.'**
  String get repsOnlyHint;

  /// No description provided for @eachSide.
  ///
  /// In en, this message translates to:
  /// **'Each side'**
  String get eachSide;

  /// No description provided for @eachSideHint.
  ///
  /// In en, this message translates to:
  /// **'The timer runs once per side.'**
  String get eachSideHint;

  /// No description provided for @useDefaultArt.
  ///
  /// In en, this message translates to:
  /// **'Back to the default art'**
  String get useDefaultArt;

  /// No description provided for @focusCard.
  ///
  /// In en, this message translates to:
  /// **'Today’s focus'**
  String get focusCard;

  /// No description provided for @keepScreenOn.
  ///
  /// In en, this message translates to:
  /// **'Keep the screen on'**
  String get keepScreenOn;

  /// No description provided for @hrStrapSetting.
  ///
  /// In en, this message translates to:
  /// **'Heart rate monitor'**
  String get hrStrapSetting;

  /// No description provided for @hrStrapHint.
  ///
  /// In en, this message translates to:
  /// **'A strap, band or watch over Bluetooth'**
  String get hrStrapHint;

  /// No description provided for @hrStrapConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get hrStrapConnect;

  /// No description provided for @hrStrapForgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Forget this monitor?'**
  String get hrStrapForgetTitle;

  /// No description provided for @hrStrapForgetBody.
  ///
  /// In en, this message translates to:
  /// **'GymMane will stop reading its heart rate during workouts.'**
  String get hrStrapForgetBody;

  /// No description provided for @hrStrapForget.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get hrStrapForget;

  /// No description provided for @liveChannel.
  ///
  /// In en, this message translates to:
  /// **'Ongoing workout'**
  String get liveChannel;

  /// No description provided for @liveChannelWhy.
  ///
  /// In en, this message translates to:
  /// **'Shows the current exercise, set and rest timer while you train'**
  String get liveChannelWhy;

  /// No description provided for @placePlates.
  ///
  /// In en, this message translates to:
  /// **'Plates and bar'**
  String get placePlates;

  /// No description provided for @platesAll.
  ///
  /// In en, this message translates to:
  /// **'Everything available'**
  String get platesAll;

  /// No description provided for @platesOwned.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} size} other{{n} sizes}}'**
  String platesOwned(int n);

  /// No description provided for @platePairs.
  ///
  /// In en, this message translates to:
  /// **'PAIRS'**
  String get platePairs;

  /// No description provided for @autoWarmup.
  ///
  /// In en, this message translates to:
  /// **'Start with warm-up sets'**
  String get autoWarmup;

  /// No description provided for @autoWarmupHint.
  ///
  /// In en, this message translates to:
  /// **'Adds the ramp-up sets when the workout opens.'**
  String get autoWarmupHint;

  /// No description provided for @trainReminder.
  ///
  /// In en, this message translates to:
  /// **'Training reminder'**
  String get trainReminder;

  /// No description provided for @trainReminderHint.
  ///
  /// In en, this message translates to:
  /// **'Only on your planned days'**
  String get trainReminderHint;

  /// No description provided for @reminderFree.
  ///
  /// In en, this message translates to:
  /// **'When your free time starts'**
  String get reminderFree;

  /// No description provided for @reminderOwn.
  ///
  /// In en, this message translates to:
  /// **'For your own workouts. Your course uses your free times.'**
  String get reminderOwn;

  /// No description provided for @reminderExactTime.
  ///
  /// In en, this message translates to:
  /// **'Exact time'**
  String get reminderExactTime;

  /// No description provided for @toastSoundSetting.
  ///
  /// In en, this message translates to:
  /// **'Message sound'**
  String get toastSoundSetting;

  /// No description provided for @notifTrainChannel.
  ///
  /// In en, this message translates to:
  /// **'Training reminder'**
  String get notifTrainChannel;

  /// No description provided for @notifTrainChannelWhy.
  ///
  /// In en, this message translates to:
  /// **'A nudge to train on the days you planned.'**
  String get notifTrainChannelWhy;

  /// No description provided for @notifTrainTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to train'**
  String get notifTrainTitle;

  /// No description provided for @notifTrainBody.
  ///
  /// In en, this message translates to:
  /// **'Your workout is waiting.'**
  String get notifTrainBody;

  /// No description provided for @planIntro.
  ///
  /// In en, this message translates to:
  /// **'Build me a training routine using only the exercises in this list.'**
  String get planIntro;

  /// No description provided for @planFormat.
  ///
  /// In en, this message translates to:
  /// **'Answer with JSON only, in this shape:'**
  String get planFormat;

  /// No description provided for @planNothing.
  ///
  /// In en, this message translates to:
  /// **'No exercise in that file matched your library'**
  String get planNothing;

  /// No description provided for @planFailed.
  ///
  /// In en, this message translates to:
  /// **'That file is not a workout we can read'**
  String get planFailed;

  /// No description provided for @routineGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get routineGroup;

  /// No description provided for @newGroup.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get newGroup;

  /// No description provided for @noGroup.
  ///
  /// In en, this message translates to:
  /// **'No group'**
  String get noGroup;

  /// No description provided for @groupNameHint.
  ///
  /// In en, this message translates to:
  /// **'Push / Pull / Legs, 5×5…'**
  String get groupNameHint;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @nextTime.
  ///
  /// In en, this message translates to:
  /// **'NEXT'**
  String get nextTime;

  /// No description provided for @nextHold.
  ///
  /// In en, this message translates to:
  /// **'same weight until you hit every rep'**
  String get nextHold;

  /// No description provided for @bgPhoto.
  ///
  /// In en, this message translates to:
  /// **'Your photo'**
  String get bgPhoto;

  /// No description provided for @bgPhotoPick.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get bgPhotoPick;

  /// No description provided for @bgPhotoChange.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get bgPhotoChange;

  /// No description provided for @bgPhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get bgPhotoRemove;

  /// No description provided for @bgDim.
  ///
  /// In en, this message translates to:
  /// **'HOW DARK'**
  String get bgDim;

  /// No description provided for @dimSoft.
  ///
  /// In en, this message translates to:
  /// **'Soft'**
  String get dimSoft;

  /// No description provided for @dimMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get dimMedium;

  /// No description provided for @dimStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get dimStrong;

  /// No description provided for @bgPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Dimmed so the app stays readable'**
  String get bgPhotoHint;

  /// No description provided for @reminderSmart.
  ///
  /// In en, this message translates to:
  /// **'Smart'**
  String get reminderSmart;

  /// No description provided for @reminderFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed time'**
  String get reminderFixed;

  /// No description provided for @reminderSmartHint.
  ///
  /// In en, this message translates to:
  /// **'Follows the days and time you usually train'**
  String get reminderSmartHint;

  /// No description provided for @reminderSmartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Log a few more workouts first'**
  String get reminderSmartEmpty;

  /// No description provided for @habitFocus.
  ///
  /// In en, this message translates to:
  /// **'What you usually train on {day}'**
  String habitFocus(String day);

  /// No description provided for @duplicateRoutine.
  ///
  /// In en, this message translates to:
  /// **'Duplicate workout'**
  String get duplicateRoutine;

  /// No description provided for @copySuffix.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String copySuffix(String name);

  /// No description provided for @saveAsRoutine.
  ///
  /// In en, this message translates to:
  /// **'SAVE AS A WORKOUT'**
  String get saveAsRoutine;

  /// No description provided for @savedAsRoutine.
  ///
  /// In en, this message translates to:
  /// **'Saved in My workouts'**
  String get savedAsRoutine;

  /// No description provided for @templates.
  ///
  /// In en, this message translates to:
  /// **'Ready-made plans'**
  String get templates;

  /// No description provided for @templatesHint.
  ///
  /// In en, this message translates to:
  /// **'Classic programmes. Change anything after.'**
  String get templatesHint;

  /// No description provided for @templateAdded.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} workout added} other{{n} workouts added}}'**
  String templateAdded(int n);

  /// No description provided for @tplFullbody.
  ///
  /// In en, this message translates to:
  /// **'Three full-body days a week. The one to start with.'**
  String get tplFullbody;

  /// No description provided for @tplPpl.
  ///
  /// In en, this message translates to:
  /// **'Push, pull and legs. Three or six days a week.'**
  String get tplPpl;

  /// No description provided for @tplArnold.
  ///
  /// In en, this message translates to:
  /// **'Chest and back, shoulders and arms, legs. The classic six-day split.'**
  String get tplArnold;

  /// No description provided for @tplUpperlower.
  ///
  /// In en, this message translates to:
  /// **'Upper and lower body, four days a week.'**
  String get tplUpperlower;

  /// No description provided for @tplStronglifts.
  ///
  /// In en, this message translates to:
  /// **'Two workouts, five sets of five, alternating.'**
  String get tplStronglifts;

  /// No description provided for @tplStartingstrength.
  ///
  /// In en, this message translates to:
  /// **'Squat every session, two alternating workouts.'**
  String get tplStartingstrength;

  /// No description provided for @tplHome.
  ///
  /// In en, this message translates to:
  /// **'Nothing but a bar to hang from and the floor.'**
  String get tplHome;

  /// No description provided for @dayCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} day} other{{n} days}}'**
  String dayCount(int n);

  /// No description provided for @logRpe.
  ///
  /// In en, this message translates to:
  /// **'Log effort (RPE)'**
  String get logRpe;

  /// No description provided for @rpeHint.
  ///
  /// In en, this message translates to:
  /// **'10 is nothing left, 8 is two reps left.'**
  String get rpeHint;

  /// No description provided for @superset.
  ///
  /// In en, this message translates to:
  /// **'Superset'**
  String get superset;

  /// No description provided for @supersetLink.
  ///
  /// In en, this message translates to:
  /// **'Chain with the next one'**
  String get supersetLink;

  /// No description provided for @supersetUnlink.
  ///
  /// In en, this message translates to:
  /// **'Unchain from the next one'**
  String get supersetUnlink;

  /// No description provided for @supersetHint.
  ///
  /// In en, this message translates to:
  /// **'No rest between them'**
  String get supersetHint;

  /// No description provided for @jumpSet.
  ///
  /// In en, this message translates to:
  /// **'Jump set'**
  String get jumpSet;

  /// No description provided for @jumpSetHint.
  ///
  /// In en, this message translates to:
  /// **'Rest between them too'**
  String get jumpSetHint;

  /// No description provided for @jumpSetLink.
  ///
  /// In en, this message translates to:
  /// **'Make it a jump set'**
  String get jumpSetLink;

  /// No description provided for @aiRoutine.
  ///
  /// In en, this message translates to:
  /// **'Workout with AI'**
  String get aiRoutine;

  /// No description provided for @aiMissing.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 name was not in your library} other{{n} names were not in your library}}'**
  String aiMissing(int n);

  /// No description provided for @importApps.
  ///
  /// In en, this message translates to:
  /// **'Which apps it reads'**
  String get importApps;

  /// No description provided for @importOtherCsv.
  ///
  /// In en, this message translates to:
  /// **'Any other CSV with date, exercise, reps and weight'**
  String get importOtherCsv;

  /// No description provided for @importAppsHint.
  ///
  /// In en, this message translates to:
  /// **'Adds your workouts. Nothing is replaced or repeated.'**
  String get importAppsHint;

  /// No description provided for @yearBestMonth.
  ///
  /// In en, this message translates to:
  /// **'Best month'**
  String get yearBestMonth;

  /// No description provided for @yearMonths.
  ///
  /// In en, this message translates to:
  /// **'months'**
  String get yearMonths;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @pickBadge.
  ///
  /// In en, this message translates to:
  /// **'Badge'**
  String get pickBadge;

  /// No description provided for @statWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get statWorkouts;

  /// No description provided for @statTrained.
  ///
  /// In en, this message translates to:
  /// **'Trained'**
  String get statTrained;

  /// No description provided for @statSets.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get statSets;

  /// No description provided for @statLifted.
  ///
  /// In en, this message translates to:
  /// **'Lifted'**
  String get statLifted;

  /// No description provided for @unitHours.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get unitHours;

  /// No description provided for @unitDays.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get unitDays;

  /// No description provided for @snapshots.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get snapshots;

  /// No description provided for @snapNow.
  ///
  /// In en, this message translates to:
  /// **'Take one'**
  String get snapNow;

  /// No description provided for @photosCard.
  ///
  /// In en, this message translates to:
  /// **'Your photos'**
  String get photosCard;

  /// No description provided for @handleLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get handleLabel;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get setupTitle;

  /// No description provided for @setupWorkout.
  ///
  /// In en, this message translates to:
  /// **'Do your first workout'**
  String get setupWorkout;

  /// No description provided for @setupWeight.
  ///
  /// In en, this message translates to:
  /// **'Add your weight'**
  String get setupWeight;

  /// No description provided for @setupPhoto.
  ///
  /// In en, this message translates to:
  /// **'Take your first photo'**
  String get setupPhoto;

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTitle;

  /// No description provided for @heatToneTitle.
  ///
  /// In en, this message translates to:
  /// **'Heat colour'**
  String get heatToneTitle;

  /// No description provided for @thisWeekTitle.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get thisWeekTitle;

  /// No description provided for @momentsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get momentsEmptyTitle;

  /// No description provided for @deletePhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this photo?'**
  String get deletePhotoTitle;

  /// No description provided for @deletePhotoBody.
  ///
  /// In en, this message translates to:
  /// **'It goes for good.'**
  String get deletePhotoBody;

  /// No description provided for @festiveSetting.
  ///
  /// In en, this message translates to:
  /// **'Christmas'**
  String get festiveSetting;

  /// No description provided for @festiveSettingHint.
  ///
  /// In en, this message translates to:
  /// **'Until 6 January'**
  String get festiveSettingHint;

  /// No description provided for @festiveEve.
  ///
  /// In en, this message translates to:
  /// **'Christmas Eve'**
  String get festiveEve;

  /// No description provided for @festiveChristmas.
  ///
  /// In en, this message translates to:
  /// **'Christmas Day'**
  String get festiveChristmas;

  /// No description provided for @festiveNewYearsEve.
  ///
  /// In en, this message translates to:
  /// **'New Year’s Eve'**
  String get festiveNewYearsEve;

  /// No description provided for @festiveNewYear.
  ///
  /// In en, this message translates to:
  /// **'New Year’s Day'**
  String get festiveNewYear;

  /// No description provided for @festiveKings.
  ///
  /// In en, this message translates to:
  /// **'Epiphany'**
  String get festiveKings;

  /// No description provided for @yearCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Your {year}'**
  String yearCardTitle(String year);

  /// No description provided for @badgeName.
  ///
  /// In en, this message translates to:
  /// **'{id, select, gold{Gold} blue{Blue} green{Green} other{Badge}}'**
  String badgeName(String id);

  /// No description provided for @memberSince.
  ///
  /// In en, this message translates to:
  /// **'Since {date}'**
  String memberSince(String date);

  /// No description provided for @heightCm.
  ///
  /// In en, this message translates to:
  /// **'{n} cm'**
  String heightCm(int n);

  /// No description provided for @heatToneName.
  ///
  /// In en, this message translates to:
  /// **'{id, select, ember{Ember} green{Green} blue{Blue} mono{Grey} other{Colour}}'**
  String heatToneName(String id);

  /// No description provided for @setsThisWeek.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 set} other{{n} sets}}'**
  String setsThisWeek(int n);

  /// No description provided for @momentCount.
  ///
  /// In en, this message translates to:
  /// **'{n} photos'**
  String momentCount(int n);

  /// No description provided for @photosSelected.
  ///
  /// In en, this message translates to:
  /// **'{n} selected'**
  String photosSelected(int n);

  /// No description provided for @deletePhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {n} photos?'**
  String deletePhotosTitle(int n);

  /// No description provided for @momentsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Only on your phone'**
  String get momentsEmptyHint;

  /// No description provided for @removeCover.
  ///
  /// In en, this message translates to:
  /// **'Remove cover'**
  String get removeCover;

  /// No description provided for @changeCover.
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get changeCover;

  /// No description provided for @stepLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get stepLess;

  /// No description provided for @stepMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get stepMore;

  /// No description provided for @startTitle.
  ///
  /// In en, this message translates to:
  /// **'Start workout'**
  String get startTitle;

  /// No description provided for @logTitle.
  ///
  /// In en, this message translates to:
  /// **'Log a workout'**
  String get logTitle;

  /// No description provided for @logHint.
  ///
  /// In en, this message translates to:
  /// **'No timer, just fill in what you did.'**
  String get logHint;

  /// No description provided for @orStartFrom.
  ///
  /// In en, this message translates to:
  /// **'Or start from'**
  String get orStartFrom;

  /// No description provided for @pickExercisesOption.
  ///
  /// In en, this message translates to:
  /// **'Pick exercises'**
  String get pickExercisesOption;

  /// No description provided for @chooseFocusOption.
  ///
  /// In en, this message translates to:
  /// **'Choose a focus'**
  String get chooseFocusOption;

  /// No description provided for @plannedRoutine.
  ///
  /// In en, this message translates to:
  /// **'PLANNED'**
  String get plannedRoutine;

  /// No description provided for @logWorkoutAction.
  ///
  /// In en, this message translates to:
  /// **'LOG A WORKOUT'**
  String get logWorkoutAction;

  /// No description provided for @logging.
  ///
  /// In en, this message translates to:
  /// **'LOGGING'**
  String get logging;

  /// No description provided for @placesLabel.
  ///
  /// In en, this message translates to:
  /// **'My places'**
  String get placesLabel;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @deleteSet.
  ///
  /// In en, this message translates to:
  /// **'Delete set'**
  String get deleteSet;

  /// No description provided for @setDeleted.
  ///
  /// In en, this message translates to:
  /// **'Set deleted'**
  String get setDeleted;

  /// No description provided for @removeWarmup.
  ///
  /// In en, this message translates to:
  /// **'Remove warm-up'**
  String get removeWarmup;

  /// No description provided for @addWeightAction.
  ///
  /// In en, this message translates to:
  /// **'Add weight'**
  String get addWeightAction;

  /// No description provided for @allExercisesShort.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allExercisesShort;

  /// No description provided for @deleteWorkout.
  ///
  /// In en, this message translates to:
  /// **'Delete workout'**
  String get deleteWorkout;

  /// No description provided for @deleteWorkoutBody.
  ///
  /// In en, this message translates to:
  /// **'This workout and all its sets will be removed from your history.'**
  String get deleteWorkoutBody;

  /// No description provided for @themeAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get themeAuto;

  /// No description provided for @themeAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Follows your phone'**
  String get themeAutoHint;

  /// No description provided for @alarmStyleTitle.
  ///
  /// In en, this message translates to:
  /// **'When rest ends'**
  String get alarmStyleTitle;

  /// No description provided for @alarmStyleLoud.
  ///
  /// In en, this message translates to:
  /// **'Always ring'**
  String get alarmStyleLoud;

  /// No description provided for @alarmStyleQuiet.
  ///
  /// In en, this message translates to:
  /// **'Follow silent mode'**
  String get alarmStyleQuiet;

  /// No description provided for @alarmStyleVibrate.
  ///
  /// In en, this message translates to:
  /// **'Vibrate only'**
  String get alarmStyleVibrate;

  /// No description provided for @alarmStyleHint.
  ///
  /// In en, this message translates to:
  /// **'Always ring works even on silent. Follow silent mode only vibrates when your phone is muted.'**
  String get alarmStyleHint;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @suggestInWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Suggest in quick workouts'**
  String get suggestInWorkouts;

  /// No description provided for @suggestInWorkoutsHint.
  ///
  /// In en, this message translates to:
  /// **'Off keeps it out of the picks made for you'**
  String get suggestInWorkoutsHint;

  /// No description provided for @distanceCol.
  ///
  /// In en, this message translates to:
  /// **'DISTANCE ({unit})'**
  String distanceCol(String unit);

  /// No description provided for @timeCol.
  ///
  /// In en, this message translates to:
  /// **'TIME'**
  String get timeCol;

  /// No description provided for @timePerSideCol.
  ///
  /// In en, this message translates to:
  /// **'TIME / SIDE'**
  String get timePerSideCol;

  /// No description provided for @timeMinutesTitle.
  ///
  /// In en, this message translates to:
  /// **'Time (minutes)'**
  String get timeMinutesTitle;

  /// No description provided for @timeSecondsTitle.
  ///
  /// In en, this message translates to:
  /// **'Time (seconds)'**
  String get timeSecondsTitle;

  /// No description provided for @distanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Distance ({unit})'**
  String distanceTitle(String unit);

  /// No description provided for @stopLabel.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopLabel;

  /// No description provided for @startHold.
  ///
  /// In en, this message translates to:
  /// **'Start · {time}'**
  String startHold(String time);

  /// No description provided for @exerciseTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Log by'**
  String get exerciseTypeLabel;

  /// No description provided for @typeReps.
  ///
  /// In en, this message translates to:
  /// **'Reps & weight'**
  String get typeReps;

  /// No description provided for @typeTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get typeTime;

  /// No description provided for @typeCardio.
  ///
  /// In en, this message translates to:
  /// **'Distance & time'**
  String get typeCardio;

  /// No description provided for @exerciseTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Cardio logs distance and time. Holds log time.'**
  String get exerciseTypeHint;

  /// No description provided for @howToLabel.
  ///
  /// In en, this message translates to:
  /// **'How to (optional)'**
  String get howToLabel;

  /// No description provided for @howToHint.
  ///
  /// In en, this message translates to:
  /// **'One step per line'**
  String get howToHint;

  /// No description provided for @editExercise.
  ///
  /// In en, this message translates to:
  /// **'Edit exercise'**
  String get editExercise;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @noStepsYet.
  ///
  /// In en, this message translates to:
  /// **'No steps yet. Write your own so you remember how you do it.'**
  String get noStepsYet;

  /// No description provided for @addSteps.
  ///
  /// In en, this message translates to:
  /// **'Write the steps'**
  String get addSteps;

  /// No description provided for @setTypeRestPause.
  ///
  /// In en, this message translates to:
  /// **'Rest-pause'**
  String get setTypeRestPause;

  /// No description provided for @setTypeNormalInfo.
  ///
  /// In en, this message translates to:
  /// **'A regular set. It counts toward your volume and records.'**
  String get setTypeNormalInfo;

  /// No description provided for @setTypeWarmupInfo.
  ///
  /// In en, this message translates to:
  /// **'Light sets to get ready. They don’t count toward volume or records.'**
  String get setTypeWarmupInfo;

  /// No description provided for @setTypeDropInfo.
  ///
  /// In en, this message translates to:
  /// **'Straight after a set, lower the weight and keep going without resting.'**
  String get setTypeDropInfo;

  /// No description provided for @setTypeFailureInfo.
  ///
  /// In en, this message translates to:
  /// **'Keep going until you can’t do another clean rep.'**
  String get setTypeFailureInfo;

  /// No description provided for @setTypeRestPauseInfo.
  ///
  /// In en, this message translates to:
  /// **'Rest 10 to 20 seconds after the set, then squeeze out a few more reps.'**
  String get setTypeRestPauseInfo;

  /// No description provided for @planFormatNotes.
  ///
  /// In en, this message translates to:
  /// **'Use the exercise names exactly as they appear in the list. \"sets\", \"reps\" (a number or a range like \"8-12\"), \"weight\" (in the unit given), \"rest\" in seconds and \"days\" are optional. For exercises marked cardio or time in the list, use \"time\" (seconds, or like \"30:00\") and \"distance\" (in km) instead of \"reps\"; to give each set its own values, list them in \"plan\", one entry per set with its own \"reps\" and \"weight\". \"type\" marks the kind of set: \"warmup\", \"drop\", \"failure\", \"restpause\" or \"cluster\"; on the exercise it applies to all its working sets, inside \"plan\" to that set only. \"superset\": true links an exercise with the next one, \"jumpset\": true does the same with a rest in between. For several weeks, group the routines inside \"weeks\" like the second example.'**
  String get planFormatNotes;

  /// No description provided for @planSets.
  ///
  /// In en, this message translates to:
  /// **'Plan sets'**
  String get planSets;

  /// No description provided for @planSetsHint.
  ///
  /// In en, this message translates to:
  /// **'Auto starts from your last session.'**
  String get planSetsHint;

  /// No description provided for @planHintReps.
  ///
  /// In en, this message translates to:
  /// **'Choose the type and reps of each set. Auto starts from your last session.'**
  String get planHintReps;

  /// No description provided for @planHintTime.
  ///
  /// In en, this message translates to:
  /// **'Choose the type and time of each set. Auto starts from your last session.'**
  String get planHintTime;

  /// No description provided for @planHintTimeWeight.
  ///
  /// In en, this message translates to:
  /// **'Choose the type, time and weight of each set. Auto starts from your last session.'**
  String get planHintTimeWeight;

  /// No description provided for @planHintCardio.
  ///
  /// In en, this message translates to:
  /// **'Choose the distance and time of each set. Auto starts from your last session.'**
  String get planHintCardio;

  /// No description provided for @timeOnly.
  ///
  /// In en, this message translates to:
  /// **'Time only'**
  String get timeOnly;

  /// No description provided for @autoValue.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get autoValue;

  /// No description provided for @clearPlan.
  ///
  /// In en, this message translates to:
  /// **'Clear plan'**
  String get clearPlan;

  /// No description provided for @shareRoutine.
  ///
  /// In en, this message translates to:
  /// **'Share workout'**
  String get shareRoutine;

  /// No description provided for @shareWeek.
  ///
  /// In en, this message translates to:
  /// **'Share my week'**
  String get shareWeek;

  /// No description provided for @shareWeekHint.
  ///
  /// In en, this message translates to:
  /// **'All your workouts and the day each one is on.'**
  String get shareWeekHint;

  /// No description provided for @shareMessage.
  ///
  /// In en, this message translates to:
  /// **'{name}: open the file with GymMane to add it.'**
  String shareMessage(String name);

  /// No description provided for @importRoutines.
  ///
  /// In en, this message translates to:
  /// **'Import workouts'**
  String get importRoutines;

  /// No description provided for @importPasteHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a shared workout, an AI answer, JSON or CSV'**
  String get importPasteHint;

  /// No description provided for @pasteAction.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get pasteAction;

  /// No description provided for @routineCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 workout} other{{n} workouts}}'**
  String routineCount(int n);

  /// No description provided for @useTheirSchedule.
  ///
  /// In en, this message translates to:
  /// **'Also use its weekly schedule'**
  String get useTheirSchedule;

  /// No description provided for @useTheirScheduleHint.
  ///
  /// In en, this message translates to:
  /// **'Replaces what you have on those days'**
  String get useTheirScheduleHint;

  /// No description provided for @addToMyRoutines.
  ///
  /// In en, this message translates to:
  /// **'Add to My workouts'**
  String get addToMyRoutines;

  /// No description provided for @routinesAdded.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 workout added} other{{n} workouts added}}'**
  String routinesAdded(int n);

  /// No description provided for @nothingToImport.
  ///
  /// In en, this message translates to:
  /// **'Nothing here GymMane can import'**
  String get nothingToImport;

  /// No description provided for @aiStepCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy your exercise list'**
  String get aiStepCopy;

  /// No description provided for @aiStepAsk.
  ///
  /// In en, this message translates to:
  /// **'Paste it into any AI and say what you want'**
  String get aiStepAsk;

  /// No description provided for @aiStepPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste the answer here'**
  String get aiStepPaste;

  /// No description provided for @copyForAi.
  ///
  /// In en, this message translates to:
  /// **'Copy for the AI'**
  String get copyForAi;

  /// No description provided for @copiedDone.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copiedDone;

  /// No description provided for @aiPasteHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the AI’s answer here'**
  String get aiPasteHint;

  /// No description provided for @importAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importAction;

  /// No description provided for @showFormat.
  ///
  /// In en, this message translates to:
  /// **'See the format'**
  String get showFormat;

  /// No description provided for @shareAsFile.
  ///
  /// In en, this message translates to:
  /// **'Share as a file'**
  String get shareAsFile;

  /// No description provided for @tplAbcd.
  ///
  /// In en, this message translates to:
  /// **'Four days: chest and triceps, back and biceps, legs, shoulders and abs.'**
  String get tplAbcd;

  /// No description provided for @tplAbcde.
  ///
  /// In en, this message translates to:
  /// **'Five days, one muscle group each: chest, back, legs, shoulders, arms.'**
  String get tplAbcde;

  /// No description provided for @livePause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get livePause;

  /// No description provided for @liveResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get liveResume;

  /// No description provided for @liveUpNext.
  ///
  /// In en, this message translates to:
  /// **'Up next: {name}'**
  String liveUpNext(String name);

  /// No description provided for @getReady.
  ///
  /// In en, this message translates to:
  /// **'Get ready'**
  String get getReady;

  /// No description provided for @sideOfTwo.
  ///
  /// In en, this message translates to:
  /// **'Side {n} of 2'**
  String sideOfTwo(String n);

  /// No description provided for @switchSides.
  ///
  /// In en, this message translates to:
  /// **'Switch sides'**
  String get switchSides;

  /// No description provided for @shareIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Share this workout'**
  String get shareIntroTitle;

  /// No description provided for @shareIntroBody.
  ///
  /// In en, this message translates to:
  /// **'They open the file in GymMane and it’s added in one tap.'**
  String get shareIntroBody;

  /// No description provided for @removedFromRoutine.
  ///
  /// In en, this message translates to:
  /// **'Removed from the workout'**
  String get removedFromRoutine;

  /// No description provided for @radarTitle.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get radarTitle;

  /// No description provided for @effortSetting.
  ///
  /// In en, this message translates to:
  /// **'Log effort per set'**
  String get effortSetting;

  /// No description provided for @effortHint.
  ///
  /// In en, this message translates to:
  /// **'RPE 10 is nothing left, 8 is two reps left. RIR counts the reps you had left.'**
  String get effortHint;

  /// No description provided for @rirHint.
  ///
  /// In en, this message translates to:
  /// **'0 is nothing left, 2 is two reps left.'**
  String get rirHint;

  /// No description provided for @repCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} rep} other{{n} reps}}'**
  String repCount(int n);

  /// No description provided for @prBestSet.
  ///
  /// In en, this message translates to:
  /// **'Best set'**
  String get prBestSet;

  /// No description provided for @weekStartSetting.
  ///
  /// In en, this message translates to:
  /// **'Week starts on'**
  String get weekStartSetting;

  /// No description provided for @streakByGoalSetting.
  ///
  /// In en, this message translates to:
  /// **'Streak by weekly goal'**
  String get streakByGoalSetting;

  /// No description provided for @stepOutOfWorkout.
  ///
  /// In en, this message translates to:
  /// **'Pause and leave'**
  String get stepOutOfWorkout;

  /// No description provided for @saveToRoutine.
  ///
  /// In en, this message translates to:
  /// **'SAVE CHANGES TO WORKOUT'**
  String get saveToRoutine;

  /// No description provided for @routineUpdated.
  ///
  /// In en, this message translates to:
  /// **'Workout updated'**
  String get routineUpdated;

  /// No description provided for @saveChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Save changes to {name}?'**
  String saveChangesTitle(String name);

  /// No description provided for @saveChangesBody.
  ///
  /// In en, this message translates to:
  /// **'The workout keeps these changes for next time.'**
  String get saveChangesBody;

  /// No description provided for @routineOrderChanged.
  ///
  /// In en, this message translates to:
  /// **'New exercise order'**
  String get routineOrderChanged;

  /// No description provided for @mineOnly.
  ///
  /// In en, this message translates to:
  /// **'Created by you'**
  String get mineOnly;

  /// No description provided for @createNamed.
  ///
  /// In en, this message translates to:
  /// **'Not here? Create “{name}”'**
  String createNamed(String name);

  /// No description provided for @orStartWith.
  ///
  /// In en, this message translates to:
  /// **'Or start with'**
  String get orStartWith;

  /// No description provided for @warmupFocus.
  ///
  /// In en, this message translates to:
  /// **'Warm-up'**
  String get warmupFocus;

  /// No description provided for @warmupFocusHint.
  ///
  /// In en, this message translates to:
  /// **'Mobility and activation'**
  String get warmupFocusHint;

  /// No description provided for @cardioFocus.
  ///
  /// In en, this message translates to:
  /// **'Cardio'**
  String get cardioFocus;

  /// No description provided for @cardioFocusHint.
  ///
  /// In en, this message translates to:
  /// **'Run, bike, row or skip'**
  String get cardioFocusHint;

  /// No description provided for @homeRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended on home'**
  String get homeRecommended;

  /// No description provided for @homeRoutines.
  ///
  /// In en, this message translates to:
  /// **'Routines on home'**
  String get homeRoutines;

  /// No description provided for @homeWeekStats.
  ///
  /// In en, this message translates to:
  /// **'This week on home'**
  String get homeWeekStats;

  /// No description provided for @stepsToday.
  ///
  /// In en, this message translates to:
  /// **'Steps today'**
  String get stepsToday;

  /// No description provided for @stepsOfGoal.
  ///
  /// In en, this message translates to:
  /// **'of {goal}'**
  String stepsOfGoal(String goal);

  /// No description provided for @stepsGoal.
  ///
  /// In en, this message translates to:
  /// **'Step goal'**
  String get stepsGoal;

  /// No description provided for @stepsManage.
  ///
  /// In en, this message translates to:
  /// **'Manage permission'**
  String get stepsManage;

  /// No description provided for @routineDoneToday.
  ///
  /// In en, this message translates to:
  /// **'Done for today · nice work'**
  String get routineDoneToday;

  /// No description provided for @trainAgain.
  ///
  /// In en, this message translates to:
  /// **'Train again'**
  String get trainAgain;

  /// No description provided for @lastDoneAgo.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Done today} one{Done yesterday} other{{n} days ago}}'**
  String lastDoneAgo(int n);

  /// No description provided for @archivedFilter.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archivedFilter;

  /// No description provided for @restoreExercise.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreExercise;

  /// No description provided for @archivedBanner.
  ///
  /// In en, this message translates to:
  /// **'Archived. It stays out of lists and suggestions; your history is kept.'**
  String get archivedBanner;

  /// No description provided for @videoMarksHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the pin to jump back here next time'**
  String get videoMarksHint;

  /// No description provided for @videoMarkHere.
  ///
  /// In en, this message translates to:
  /// **'Mark this step here'**
  String get videoMarkHere;

  /// No description provided for @sectionGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get sectionGeneral;

  /// No description provided for @sectionTraining.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get sectionTraining;

  /// No description provided for @sectionAlerts.
  ///
  /// In en, this message translates to:
  /// **'Reminders & alarm'**
  String get sectionAlerts;

  /// No description provided for @sectionHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get sectionHome;

  /// No description provided for @sectionData.
  ///
  /// In en, this message translates to:
  /// **'Data & backup'**
  String get sectionData;

  /// No description provided for @multiPlanSetting.
  ///
  /// In en, this message translates to:
  /// **'Several workouts a day'**
  String get multiPlanSetting;

  /// No description provided for @multiPlanHint.
  ///
  /// In en, this message translates to:
  /// **'Tap every workout for this day, in order.'**
  String get multiPlanHint;

  /// No description provided for @routineOfDay.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total} today'**
  String routineOfDay(int n, int total);

  /// No description provided for @planAboutMe.
  ///
  /// In en, this message translates to:
  /// **'About me:'**
  String get planAboutMe;

  /// No description provided for @planBody.
  ///
  /// In en, this message translates to:
  /// **'{sex}, {age} years old, {height} tall, {weight}.'**
  String planBody(String sex, int age, String height, String weight);

  /// No description provided for @planDays.
  ///
  /// In en, this message translates to:
  /// **'I want to train {n, plural, one{1 day} other{{n} days}} a week.'**
  String planDays(int n);

  /// No description provided for @planNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No workouts logged yet: treat me as a beginner and keep volume and weights conservative.'**
  String get planNoHistory;

  /// No description provided for @planHistory.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 workout logged in the last 30 days.} other{{n} workouts logged in the last 30 days.}}'**
  String planHistory(int n);

  /// No description provided for @planBestLifts.
  ///
  /// In en, this message translates to:
  /// **'Best recent sets'**
  String get planBestLifts;

  /// No description provided for @planAskFirst.
  ///
  /// In en, this message translates to:
  /// **'If you don’t know my goal (strength, muscle, fat loss or general fitness) or how long each session can last, ask me first in one short message. Once you have it, answer with JSON only.'**
  String get planAskFirst;

  /// No description provided for @backToTop.
  ///
  /// In en, this message translates to:
  /// **'Back to top'**
  String get backToTop;

  /// No description provided for @deleteExerciseTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this exercise?'**
  String get deleteExerciseTitle;

  /// No description provided for @deleteExerciseBody.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be removed from your library and workouts. Your past sets are kept.'**
  String deleteExerciseBody(String name);

  /// No description provided for @exportForStravaHint.
  ///
  /// In en, this message translates to:
  /// **'Upload it at strava.com/upload/select in a browser. The Strava app can’t import files.'**
  String get exportForStravaHint;

  /// No description provided for @manualStartTime.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get manualStartTime;

  /// No description provided for @manualDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get manualDuration;

  /// No description provided for @manualDurationUnset.
  ///
  /// In en, this message translates to:
  /// **'Add duration'**
  String get manualDurationUnset;

  /// No description provided for @stravaRow.
  ///
  /// In en, this message translates to:
  /// **'Export to Strava'**
  String get stravaRow;

  /// No description provided for @stravaBeta.
  ///
  /// In en, this message translates to:
  /// **'BETA'**
  String get stravaBeta;

  /// No description provided for @stravaIntro.
  ///
  /// In en, this message translates to:
  /// **'Pick a workout to get a .fit file, then upload it at strava.com/upload/select in a browser.'**
  String get stravaIntro;

  /// No description provided for @stravaEmpty.
  ///
  /// In en, this message translates to:
  /// **'No workouts to export yet.'**
  String get stravaEmpty;

  /// No description provided for @barWeightExercise.
  ///
  /// In en, this message translates to:
  /// **'Bar or sled weight'**
  String get barWeightExercise;

  /// No description provided for @barWeightHint.
  ///
  /// In en, this message translates to:
  /// **'Used to work out the plates per side'**
  String get barWeightHint;

  /// No description provided for @barWeightCustom.
  ///
  /// In en, this message translates to:
  /// **'Your own · tap to reset'**
  String get barWeightCustom;

  /// No description provided for @groupRename.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get groupRename;

  /// No description provided for @groupUngroup.
  ///
  /// In en, this message translates to:
  /// **'Remove group, keep workouts'**
  String get groupUngroup;

  /// No description provided for @groupDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete group and workouts'**
  String get groupDeleteAll;

  /// No description provided for @groupDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String groupDeleteTitle(String name);

  /// No description provided for @groupDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'{count} will be deleted. Your workout history is kept.'**
  String groupDeleteBody(String count);

  /// No description provided for @tplRr.
  ///
  /// In en, this message translates to:
  /// **'The r/bodyweightfitness classic: full body three days a week. Move up a step when it gets easy.'**
  String get tplRr;

  /// No description provided for @levelUpKicker.
  ///
  /// In en, this message translates to:
  /// **'NEXT STEP'**
  String get levelUpKicker;

  /// No description provided for @levelUpBody.
  ///
  /// In en, this message translates to:
  /// **'3×{reps} on {name} two workouts in a row. Ready for the next step?'**
  String levelUpBody(int reps, String name);

  /// No description provided for @levelUpSwap.
  ///
  /// In en, this message translates to:
  /// **'Swap it in {routine}'**
  String levelUpSwap(String routine);

  /// No description provided for @levelUpSee.
  ///
  /// In en, this message translates to:
  /// **'See how it’s done'**
  String get levelUpSee;

  /// No description provided for @levelUpLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get levelUpLater;

  /// No description provided for @levelUpStay.
  ///
  /// In en, this message translates to:
  /// **'Keep this one'**
  String get levelUpStay;

  /// No description provided for @levelUpSwapped.
  ///
  /// In en, this message translates to:
  /// **'{name} is now in {routine}'**
  String levelUpSwapped(String name, String routine);

  /// No description provided for @levelUpStayed.
  ///
  /// In en, this message translates to:
  /// **'No more step-up tips for this one'**
  String get levelUpStayed;

  /// No description provided for @levelHintsSetting.
  ///
  /// In en, this message translates to:
  /// **'Suggest harder versions'**
  String get levelHintsSetting;

  /// No description provided for @heatmapLabelsSetting.
  ///
  /// In en, this message translates to:
  /// **'Labels on the activity map'**
  String get heatmapLabelsSetting;

  /// No description provided for @goalSet.
  ///
  /// In en, this message translates to:
  /// **'Set a goal'**
  String get goalSet;

  /// No description provided for @goalTargetReps.
  ///
  /// In en, this message translates to:
  /// **'TARGET REPS'**
  String get goalTargetReps;

  /// No description provided for @goalToGo.
  ///
  /// In en, this message translates to:
  /// **'{value} to go'**
  String goalToGo(String value);

  /// No description provided for @goalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get goalReached;

  /// No description provided for @goalDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 day left} other{{n} days left}}'**
  String goalDaysLeft(int n);

  /// No description provided for @goalOverdue.
  ///
  /// In en, this message translates to:
  /// **'Past the date'**
  String get goalOverdue;

  /// No description provided for @goalDeadline.
  ///
  /// In en, this message translates to:
  /// **'DEADLINE'**
  String get goalDeadline;

  /// No description provided for @goalNoDeadline.
  ///
  /// In en, this message translates to:
  /// **'No deadline'**
  String get goalNoDeadline;

  /// No description provided for @goalRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove goal'**
  String get goalRemove;

  /// No description provided for @exerciseNameMissing.
  ///
  /// In en, this message translates to:
  /// **'Give it a name'**
  String get exerciseNameMissing;

  /// No description provided for @aliasesLabel.
  ///
  /// In en, this message translates to:
  /// **'Also called (optional)'**
  String get aliasesLabel;

  /// No description provided for @aliasesHint.
  ///
  /// In en, this message translates to:
  /// **'Other names, separated by commas'**
  String get aliasesHint;

  /// No description provided for @alsoCalled.
  ///
  /// In en, this message translates to:
  /// **'Also: {names}'**
  String alsoCalled(String names);

  /// No description provided for @addToRoutine.
  ///
  /// In en, this message translates to:
  /// **'Add to a workout'**
  String get addToRoutine;

  /// No description provided for @inRoutines.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Not in any workout yet} one{In 1 workout} other{In {n} workouts}}'**
  String inRoutines(int n);

  /// No description provided for @restInRoutine.
  ///
  /// In en, this message translates to:
  /// **'Rest in this workout'**
  String get restInRoutine;

  /// No description provided for @restInRoutineHint.
  ///
  /// In en, this message translates to:
  /// **'Same as the exercise'**
  String get restInRoutineHint;

  /// No description provided for @restInRoutineReset.
  ///
  /// In en, this message translates to:
  /// **'Only here · tap to undo'**
  String get restInRoutineReset;

  /// No description provided for @swapShort.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get swapShort;

  /// No description provided for @swapDoneBefore.
  ///
  /// In en, this message translates to:
  /// **'Done before'**
  String get swapDoneBefore;

  /// No description provided for @exerciseSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings for this exercise'**
  String get exerciseSettings;

  /// No description provided for @appIcon.
  ///
  /// In en, this message translates to:
  /// **'App icon'**
  String get appIcon;

  /// No description provided for @appIconHint.
  ///
  /// In en, this message translates to:
  /// **'How GymMane looks on your home screen'**
  String get appIconHint;

  /// No description provided for @appIconColors.
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get appIconColors;

  /// No description provided for @appIconDesigns.
  ///
  /// In en, this message translates to:
  /// **'Designs'**
  String get appIconDesigns;

  /// No description provided for @appIconNote.
  ///
  /// In en, this message translates to:
  /// **'It may take a few seconds to change.'**
  String get appIconNote;

  /// No description provided for @appIconDefault.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get appIconDefault;

  /// No description provided for @appIconLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appIconLight;

  /// No description provided for @appIconSand.
  ///
  /// In en, this message translates to:
  /// **'Sand'**
  String get appIconSand;

  /// No description provided for @appIconGraphite.
  ///
  /// In en, this message translates to:
  /// **'Graphite'**
  String get appIconGraphite;

  /// No description provided for @appIconSage.
  ///
  /// In en, this message translates to:
  /// **'Sage'**
  String get appIconSage;

  /// No description provided for @appIconNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get appIconNight;

  /// No description provided for @appIconMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get appIconMaterial;

  /// No description provided for @appIconMedal.
  ///
  /// In en, this message translates to:
  /// **'Medal'**
  String get appIconMedal;

  /// No description provided for @appIconGlass.
  ///
  /// In en, this message translates to:
  /// **'Glass'**
  String get appIconGlass;

  /// No description provided for @appIconStopwatch.
  ///
  /// In en, this message translates to:
  /// **'Stopwatch'**
  String get appIconStopwatch;

  /// No description provided for @appIconMarble.
  ///
  /// In en, this message translates to:
  /// **'Marble'**
  String get appIconMarble;

  /// No description provided for @nfcRow.
  ///
  /// In en, this message translates to:
  /// **'NFC sticker'**
  String get nfcRow;

  /// No description provided for @nfcRowHint.
  ///
  /// In en, this message translates to:
  /// **'Tap your phone on it to see today’s workout'**
  String get nfcRowHint;

  /// No description provided for @nfcTitle.
  ///
  /// In en, this message translates to:
  /// **'NFC sticker'**
  String get nfcTitle;

  /// No description provided for @nfcSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One sticker for every day of the week'**
  String get nfcSubtitle;

  /// No description provided for @nfcPoint1.
  ///
  /// In en, this message translates to:
  /// **'Today’s workout, ready'**
  String get nfcPoint1;

  /// No description provided for @nfcPoint1Body.
  ///
  /// In en, this message translates to:
  /// **'Tap your phone on it and today’s workout opens.'**
  String get nfcPoint1Body;

  /// No description provided for @nfcPoint2.
  ///
  /// In en, this message translates to:
  /// **'On rest days, it tells you'**
  String get nfcPoint2;

  /// No description provided for @nfcPoint2Body.
  ///
  /// In en, this message translates to:
  /// **'On a rest day it tells you, and you can still train.'**
  String get nfcPoint2Body;

  /// No description provided for @nfcPoint3.
  ///
  /// In en, this message translates to:
  /// **'Write it once'**
  String get nfcPoint3;

  /// No description provided for @nfcPoint3Body.
  ///
  /// In en, this message translates to:
  /// **'It always opens what’s planned for today.'**
  String get nfcPoint3Body;

  /// No description provided for @nfcUse.
  ///
  /// In en, this message translates to:
  /// **'Use the sticker'**
  String get nfcUse;

  /// No description provided for @nfcUseHint.
  ///
  /// In en, this message translates to:
  /// **'When it is off, tapping the sticker does nothing'**
  String get nfcUseHint;

  /// No description provided for @nfcWrite.
  ///
  /// In en, this message translates to:
  /// **'Write a sticker'**
  String get nfcWrite;

  /// No description provided for @nfcOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get nfcOn;

  /// No description provided for @nfcOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get nfcOff;

  /// No description provided for @todayRestBody.
  ///
  /// In en, this message translates to:
  /// **'Your muscles grow while you recover.'**
  String get todayRestBody;

  /// No description provided for @todayNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get todayNotNow;

  /// No description provided for @nfcWaitTitle.
  ///
  /// In en, this message translates to:
  /// **'Hold the sticker to your phone'**
  String get nfcWaitTitle;

  /// No description provided for @nfcWaitBody.
  ///
  /// In en, this message translates to:
  /// **'Hold it against the back of your phone, near the camera, until it buzzes.'**
  String get nfcWaitBody;

  /// No description provided for @nfcTip.
  ///
  /// In en, this message translates to:
  /// **'Any NTAG213, 215 or 216 sticker works.'**
  String get nfcTip;

  /// No description provided for @nfcDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Sticker ready'**
  String get nfcDoneTitle;

  /// No description provided for @nfcDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Stick it on your gym bag, bottle or locker.'**
  String get nfcDoneBody;

  /// No description provided for @nfcOffTitle.
  ///
  /// In en, this message translates to:
  /// **'NFC is off'**
  String get nfcOffTitle;

  /// No description provided for @nfcOffBody.
  ///
  /// In en, this message translates to:
  /// **'Turn on NFC in your phone settings to write the sticker.'**
  String get nfcOffBody;

  /// No description provided for @nfcOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get nfcOpenSettings;

  /// No description provided for @nfcFailTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t write it'**
  String get nfcFailTitle;

  /// No description provided for @nfcErrLocked.
  ///
  /// In en, this message translates to:
  /// **'This sticker is locked and cannot be written.'**
  String get nfcErrLocked;

  /// No description provided for @nfcErrSmall.
  ///
  /// In en, this message translates to:
  /// **'It doesn’t fit on this sticker. Use an NTAG213 or bigger.'**
  String get nfcErrSmall;

  /// No description provided for @nfcErrLost.
  ///
  /// In en, this message translates to:
  /// **'The sticker moved before it was done. Hold it still and try again.'**
  String get nfcErrLost;

  /// No description provided for @nfcErrUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This sticker isn’t supported. Use an NTAG213, 215 or 216.'**
  String get nfcErrUnsupported;

  /// No description provided for @nfcRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get nfcRetry;

  /// No description provided for @placeActiveNow.
  ///
  /// In en, this message translates to:
  /// **'You’re here'**
  String get placeActiveNow;

  /// No description provided for @placeTapToUse.
  ///
  /// In en, this message translates to:
  /// **'tap to train here'**
  String get placeTapToUse;

  /// No description provided for @intervalDays.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get intervalDays;

  /// No description provided for @goalDaysShort.
  ///
  /// In en, this message translates to:
  /// **'{done}/{target, plural, one{1 day} other{{target} days}}'**
  String goalDaysShort(int done, int target);

  /// No description provided for @dotsLevel0.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get dotsLevel0;

  /// No description provided for @dotsLevel1.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get dotsLevel1;

  /// No description provided for @dotsLevel2.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get dotsLevel2;

  /// No description provided for @dotsLevel3.
  ///
  /// In en, this message translates to:
  /// **'Very advanced'**
  String get dotsLevel3;

  /// No description provided for @dotsLevel4.
  ///
  /// In en, this message translates to:
  /// **'Elite'**
  String get dotsLevel4;

  /// No description provided for @librePodsHrmSetting.
  ///
  /// In en, this message translates to:
  /// **'AirPods heart rate'**
  String get librePodsHrmSetting;

  /// No description provided for @librePodsHrmHint.
  ///
  /// In en, this message translates to:
  /// **'AirPods Pro 3, through LibrePods'**
  String get librePodsHrmHint;

  /// No description provided for @weightStepSetting.
  ///
  /// In en, this message translates to:
  /// **'Weight step'**
  String get weightStepSetting;

  /// No description provided for @weightStepHint.
  ///
  /// In en, this message translates to:
  /// **'What − and + add'**
  String get weightStepHint;

  /// No description provided for @prBestWorkout.
  ///
  /// In en, this message translates to:
  /// **'Best workout'**
  String get prBestWorkout;

  /// No description provided for @mergeExercise.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get mergeExercise;

  /// No description provided for @mergeExerciseInto.
  ///
  /// In en, this message translates to:
  /// **'Merge {name} into…'**
  String mergeExerciseInto(String name);

  /// No description provided for @mergeExerciseTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge exercises?'**
  String get mergeExerciseTitle;

  /// No description provided for @mergeExerciseBody.
  ///
  /// In en, this message translates to:
  /// **'All the history of \"{from}\" moves to \"{to}\". \"{from}\" stays in your library. This can’t be undone.'**
  String mergeExerciseBody(String from, String to);

  /// No description provided for @mergedToast.
  ///
  /// In en, this message translates to:
  /// **'History merged'**
  String get mergedToast;

  /// No description provided for @nutrition.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get nutrition;

  /// No description provided for @nutritionHomeDetail.
  ///
  /// In en, this message translates to:
  /// **'{energy} · {protein} g protein'**
  String nutritionHomeDetail(String energy, int protein);

  /// No description provided for @nutritionToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get nutritionToday;

  /// No description provided for @nutritionYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get nutritionYesterday;

  /// No description provided for @nutritionGoals.
  ///
  /// In en, this message translates to:
  /// **'Daily goals'**
  String get nutritionGoals;

  /// No description provided for @kcalLabel.
  ///
  /// In en, this message translates to:
  /// **'CALORIES'**
  String get kcalLabel;

  /// No description provided for @waterLabel.
  ///
  /// In en, this message translates to:
  /// **'WATER'**
  String get waterLabel;

  /// No description provided for @waterCustom.
  ///
  /// In en, this message translates to:
  /// **'Other amount'**
  String get waterCustom;

  /// No description provided for @glassSize.
  ///
  /// In en, this message translates to:
  /// **'Glass size'**
  String get glassSize;

  /// No description provided for @myFoods.
  ///
  /// In en, this message translates to:
  /// **'My foods'**
  String get myFoods;

  /// No description provided for @newFood.
  ///
  /// In en, this message translates to:
  /// **'New food'**
  String get newFood;

  /// No description provided for @editFood.
  ///
  /// In en, this message translates to:
  /// **'Edit food'**
  String get editFood;

  /// No description provided for @servingLabel.
  ///
  /// In en, this message translates to:
  /// **'SERVING'**
  String get servingLabel;

  /// No description provided for @servingHint.
  ///
  /// In en, this message translates to:
  /// **'1 scoop · 30 g'**
  String get servingHint;

  /// No description provided for @perServing.
  ///
  /// In en, this message translates to:
  /// **'PER SERVING'**
  String get perServing;

  /// No description provided for @servingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Servings'**
  String get servingsLabel;

  /// No description provided for @cutoutWorking.
  ///
  /// In en, this message translates to:
  /// **'Cutting out…'**
  String get cutoutWorking;

  /// No description provided for @cutoutTry.
  ///
  /// In en, this message translates to:
  /// **'Cut out'**
  String get cutoutTry;

  /// No description provided for @cutoutKeep.
  ///
  /// In en, this message translates to:
  /// **'Whole photo'**
  String get cutoutKeep;

  /// No description provided for @deleteFoodTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteFoodTitle(String name);

  /// No description provided for @deleteFoodBody.
  ///
  /// In en, this message translates to:
  /// **'It leaves your foods. What you already logged stays.'**
  String get deleteFoodBody;

  /// No description provided for @mealBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get mealBreakfast;

  /// No description provided for @mealLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get mealLunch;

  /// No description provided for @mealDinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get mealDinner;

  /// No description provided for @mealSnacks.
  ///
  /// In en, this message translates to:
  /// **'Snacks'**
  String get mealSnacks;

  /// No description provided for @nothingLogged.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged yet.'**
  String get nothingLogged;

  /// No description provided for @addToMeal.
  ///
  /// In en, this message translates to:
  /// **'Add to {meal}'**
  String addToMeal(String meal);

  /// No description provided for @quickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get quickAdd;

  /// No description provided for @quickAddHint.
  ///
  /// In en, this message translates to:
  /// **'Just the numbers, without saving a food.'**
  String get quickAddHint;

  /// No description provided for @quickAddName.
  ///
  /// In en, this message translates to:
  /// **'What was it? (optional)'**
  String get quickAddName;

  /// No description provided for @logFood.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get logFood;

  /// No description provided for @loggedToast.
  ///
  /// In en, this message translates to:
  /// **'Added to {meal}'**
  String loggedToast(String meal);

  /// No description provided for @entryRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get entryRemoved;

  /// No description provided for @goalsFromProfile.
  ///
  /// In en, this message translates to:
  /// **'Calculate from my profile'**
  String get goalsFromProfile;

  /// No description provided for @proteinLetter.
  ///
  /// In en, this message translates to:
  /// **'P'**
  String get proteinLetter;

  /// No description provided for @carbsLetter.
  ///
  /// In en, this message translates to:
  /// **'C'**
  String get carbsLetter;

  /// No description provided for @fatLetter.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get fatLetter;

  /// No description provided for @addBurnedLabel.
  ///
  /// In en, this message translates to:
  /// **'Add burned calories'**
  String get addBurnedLabel;

  /// No description provided for @addBurnedHint.
  ///
  /// In en, this message translates to:
  /// **'Adds each workout on top. Only if your activity is set to sedentary.'**
  String get addBurnedHint;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountLabel;

  /// No description provided for @amountIn.
  ///
  /// In en, this message translates to:
  /// **'Amount ({unit})'**
  String amountIn(String unit);

  /// No description provided for @bodyweightLabel.
  ///
  /// In en, this message translates to:
  /// **'Bodyweight'**
  String get bodyweightLabel;

  /// No description provided for @copiedMealToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 food copied} other{{count} foods copied}}'**
  String copiedMealToast(int count);

  /// No description provided for @deleteSavedMealBody.
  ///
  /// In en, this message translates to:
  /// **'What you already logged stays as it is.'**
  String get deleteSavedMealBody;

  /// No description provided for @fiberLabel.
  ///
  /// In en, this message translates to:
  /// **'Fibre'**
  String get fiberLabel;

  /// No description provided for @sugarLabel.
  ///
  /// In en, this message translates to:
  /// **'Sugar'**
  String get sugarLabel;

  /// No description provided for @sodiumLabel.
  ///
  /// In en, this message translates to:
  /// **'Sodium'**
  String get sodiumLabel;

  /// No description provided for @foodDatabase.
  ///
  /// In en, this message translates to:
  /// **'Food database'**
  String get foodDatabase;

  /// No description provided for @mealOptions.
  ///
  /// In en, this message translates to:
  /// **'Meal options'**
  String get mealOptions;

  /// No description provided for @moreNutrients.
  ///
  /// In en, this message translates to:
  /// **'Fibre, sugar and sodium'**
  String get moreNutrients;

  /// No description provided for @per100.
  ///
  /// In en, this message translates to:
  /// **'per 100 {unit}'**
  String per100(String unit);

  /// No description provided for @perServingShort.
  ///
  /// In en, this message translates to:
  /// **'per serving'**
  String get perServingShort;

  /// No description provided for @foodCategory.
  ///
  /// In en, this message translates to:
  /// **'CATEGORY'**
  String get foodCategory;

  /// No description provided for @portionUnit.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 piece} other{{count} pieces}}'**
  String portionUnit(int count);

  /// No description provided for @portionSlice.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 slice} other{{count} slices}}'**
  String portionSlice(int count);

  /// No description provided for @portionScoop.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 scoop} other{{count} scoops}}'**
  String portionScoop(int count);

  /// No description provided for @portionTbsp.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 tbsp} other{{count} tbsp}}'**
  String portionTbsp(int count);

  /// No description provided for @portionTsp.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 tsp} other{{count} tsp}}'**
  String portionTsp(int count);

  /// No description provided for @portionCup.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 cup} other{{count} cups}}'**
  String portionCup(int count);

  /// No description provided for @portionGlass.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 glass} other{{count} glasses}}'**
  String portionGlass(int count);

  /// No description provided for @recentFoods.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recentFoods;

  /// No description provided for @recipeItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 food} other{{count} foods}}'**
  String recipeItems(int count);

  /// No description provided for @renameLabel.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameLabel;

  /// No description provided for @repeatFrom.
  ///
  /// In en, this message translates to:
  /// **'Repeat from'**
  String get repeatFrom;

  /// No description provided for @repeatNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged for this meal on other days yet.'**
  String get repeatNone;

  /// No description provided for @restDayGoals.
  ///
  /// In en, this message translates to:
  /// **'Different goals on rest days'**
  String get restDayGoals;

  /// No description provided for @trainingDays.
  ///
  /// In en, this message translates to:
  /// **'Training days'**
  String get trainingDays;

  /// No description provided for @restDays.
  ///
  /// In en, this message translates to:
  /// **'Rest days'**
  String get restDays;

  /// No description provided for @trainingDay.
  ///
  /// In en, this message translates to:
  /// **'Training day'**
  String get trainingDay;

  /// No description provided for @saveAsMeal.
  ///
  /// In en, this message translates to:
  /// **'Save as a meal'**
  String get saveAsMeal;

  /// No description provided for @savedMealNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Usual breakfast'**
  String get savedMealNameHint;

  /// No description provided for @savedMealToast.
  ///
  /// In en, this message translates to:
  /// **'Meal saved'**
  String get savedMealToast;

  /// No description provided for @savedMeals.
  ///
  /// In en, this message translates to:
  /// **'Saved meals'**
  String get savedMeals;

  /// No description provided for @searchFoodsHint.
  ///
  /// In en, this message translates to:
  /// **'Search foods'**
  String get searchFoodsHint;

  /// No description provided for @searchFoodsNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing found for \"{query}\". Create it as your own food.'**
  String searchFoodsNone(String query);

  /// No description provided for @servingWeight.
  ///
  /// In en, this message translates to:
  /// **'GRAMS'**
  String get servingWeight;

  /// No description provided for @weekAverage.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get weekAverage;

  /// No description provided for @weightGoalLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal weight'**
  String get weightGoalLabel;

  /// No description provided for @weightGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Goal weight ({unit})'**
  String weightGoalTitle(String unit);

  /// No description provided for @weightGoalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get weightGoalReached;

  /// No description provided for @weightToLose.
  ///
  /// In en, this message translates to:
  /// **'{weight} to lose'**
  String weightToLose(String weight);

  /// No description provided for @weightToGain.
  ///
  /// In en, this message translates to:
  /// **'{weight} to gain'**
  String weightToGain(String weight);

  /// No description provided for @aminoHis.
  ///
  /// In en, this message translates to:
  /// **'histidine'**
  String get aminoHis;

  /// No description provided for @aminoIle.
  ///
  /// In en, this message translates to:
  /// **'isoleucine'**
  String get aminoIle;

  /// No description provided for @aminoLeu.
  ///
  /// In en, this message translates to:
  /// **'leucine'**
  String get aminoLeu;

  /// No description provided for @aminoLys.
  ///
  /// In en, this message translates to:
  /// **'lysine'**
  String get aminoLys;

  /// No description provided for @aminoSaa.
  ///
  /// In en, this message translates to:
  /// **'methionine'**
  String get aminoSaa;

  /// No description provided for @aminoAaa.
  ///
  /// In en, this message translates to:
  /// **'phenylalanine'**
  String get aminoAaa;

  /// No description provided for @aminoThr.
  ///
  /// In en, this message translates to:
  /// **'threonine'**
  String get aminoThr;

  /// No description provided for @aminoTrp.
  ///
  /// In en, this message translates to:
  /// **'tryptophan'**
  String get aminoTrp;

  /// No description provided for @aminoVal.
  ///
  /// In en, this message translates to:
  /// **'valine'**
  String get aminoVal;

  /// No description provided for @animalProtein.
  ///
  /// In en, this message translates to:
  /// **'Animal protein'**
  String get animalProtein;

  /// No description provided for @proteinQuality.
  ///
  /// In en, this message translates to:
  /// **'Protein quality'**
  String get proteinQuality;

  /// No description provided for @qualityComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get qualityComplete;

  /// No description provided for @qualityAlmost.
  ///
  /// In en, this message translates to:
  /// **'Almost complete'**
  String get qualityAlmost;

  /// No description provided for @qualityIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete'**
  String get qualityIncomplete;

  /// No description provided for @qualityNoData.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get qualityNoData;

  /// No description provided for @qualityNoDataHint.
  ///
  /// In en, this message translates to:
  /// **'Log foods from the list to see your amino acids.'**
  String get qualityNoDataHint;

  /// No description provided for @qualityAllCovered.
  ///
  /// In en, this message translates to:
  /// **'All nine essential amino acids are covered.'**
  String get qualityAllCovered;

  /// No description provided for @qualityLimiting.
  ///
  /// In en, this message translates to:
  /// **'Short on {amino}. Pair it with foods rich in it.'**
  String qualityLimiting(String amino);

  /// No description provided for @qualityCoverage.
  ///
  /// In en, this message translates to:
  /// **'Based on {pct}% of your protein: your own foods have no amino acid data.'**
  String qualityCoverage(int pct);

  /// No description provided for @fatTypes.
  ///
  /// In en, this message translates to:
  /// **'Fat types'**
  String get fatTypes;

  /// No description provided for @fatSaturated.
  ///
  /// In en, this message translates to:
  /// **'Saturated'**
  String get fatSaturated;

  /// No description provided for @fatMono.
  ///
  /// In en, this message translates to:
  /// **'Mono'**
  String get fatMono;

  /// No description provided for @fatPoly.
  ///
  /// In en, this message translates to:
  /// **'Poly'**
  String get fatPoly;

  /// No description provided for @satLimitLine.
  ///
  /// In en, this message translates to:
  /// **'Saturated {grams} g of {limit} g max (10% of calories)'**
  String satLimitLine(String grams, int limit);

  /// No description provided for @sugarSodium.
  ///
  /// In en, this message translates to:
  /// **'Sugar and sodium'**
  String get sugarSodium;

  /// No description provided for @mealOther.
  ///
  /// In en, this message translates to:
  /// **'Meal'**
  String get mealOther;

  /// No description provided for @mealAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a meal'**
  String get mealAdd;

  /// No description provided for @mealAddHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Pre-workout'**
  String get mealAddHint;

  /// No description provided for @mealsOfDay.
  ///
  /// In en, this message translates to:
  /// **'Meals of the day'**
  String get mealsOfDay;

  /// No description provided for @trackersTitle.
  ///
  /// In en, this message translates to:
  /// **'Customize'**
  String get trackersTitle;

  /// No description provided for @trackersDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily summary'**
  String get trackersDaily;

  /// No description provided for @trackersDetail.
  ///
  /// In en, this message translates to:
  /// **'In detail'**
  String get trackersDetail;

  /// No description provided for @trackersCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get trackersCards;

  /// No description provided for @prepTitle.
  ///
  /// In en, this message translates to:
  /// **'Meal prep'**
  String get prepTitle;

  /// No description provided for @prepNewShort.
  ///
  /// In en, this message translates to:
  /// **'New batch'**
  String get prepNewShort;

  /// No description provided for @prepNew.
  ///
  /// In en, this message translates to:
  /// **'New batch'**
  String get prepNew;

  /// No description provided for @prepEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit batch'**
  String get prepEdit;

  /// No description provided for @prepHint.
  ///
  /// In en, this message translates to:
  /// **'Cook once, eat it bit by bit'**
  String get prepHint;

  /// No description provided for @prepNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Chicken and rice'**
  String get prepNameHint;

  /// No description provided for @prepDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Batch'**
  String get prepDefaultName;

  /// No description provided for @prepIngredients.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get prepIngredients;

  /// No description provided for @prepAddIngredient.
  ///
  /// In en, this message translates to:
  /// **'Add ingredient'**
  String get prepAddIngredient;

  /// No description provided for @prepCookedWeight.
  ///
  /// In en, this message translates to:
  /// **'COOKED WEIGHT'**
  String get prepCookedWeight;

  /// No description provided for @prepCookedHint.
  ///
  /// In en, this message translates to:
  /// **'Weigh the pot once cooked. Empty uses the raw total ({grams} g).'**
  String prepCookedHint(String grams);

  /// No description provided for @prepNeedWeight.
  ///
  /// In en, this message translates to:
  /// **'Add the cooked weight: some ingredients have no grams.'**
  String get prepNeedWeight;

  /// No description provided for @prepLeftOf.
  ///
  /// In en, this message translates to:
  /// **'{left} left of {total}'**
  String prepLeftOf(String left, String total);

  /// No description provided for @prepOfWhatsLeft.
  ///
  /// In en, this message translates to:
  /// **'% of what is left'**
  String get prepOfWhatsLeft;

  /// No description provided for @prepAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get prepAll;

  /// No description provided for @prepLogAmount.
  ///
  /// In en, this message translates to:
  /// **'Log {grams}'**
  String prepLogAmount(String grams);

  /// No description provided for @prepWeighLeft.
  ///
  /// In en, this message translates to:
  /// **'Weigh what is left'**
  String get prepWeighLeft;

  /// No description provided for @prepFinished.
  ///
  /// In en, this message translates to:
  /// **'This batch is finished.'**
  String get prepFinished;

  /// No description provided for @approxValues.
  ///
  /// In en, this message translates to:
  /// **'Approximate'**
  String get approxValues;

  /// No description provided for @editValues.
  ///
  /// In en, this message translates to:
  /// **'Edit values'**
  String get editValues;

  /// No description provided for @editValuesHint.
  ///
  /// In en, this message translates to:
  /// **'Only changes this entry'**
  String get editValuesHint;

  /// No description provided for @editLibraryHint.
  ///
  /// In en, this message translates to:
  /// **'Saved as your own food, with the same photo'**
  String get editLibraryHint;

  /// No description provided for @per100Line.
  ///
  /// In en, this message translates to:
  /// **'{energy} per 100 {unit}'**
  String per100Line(String energy, String unit);

  /// No description provided for @rawLabel.
  ///
  /// In en, this message translates to:
  /// **'Raw'**
  String get rawLabel;

  /// No description provided for @cookedLabel.
  ///
  /// In en, this message translates to:
  /// **'Cooked'**
  String get cookedLabel;

  /// No description provided for @rawHint.
  ///
  /// In en, this message translates to:
  /// **'Weight before cooking'**
  String get rawHint;

  /// No description provided for @cookedHint.
  ///
  /// In en, this message translates to:
  /// **'Weight once cooked (×{factor} the raw weight)'**
  String cookedHint(String factor);

  /// No description provided for @servingsUnit.
  ///
  /// In en, this message translates to:
  /// **'servings'**
  String get servingsUnit;

  /// No description provided for @logAmount.
  ///
  /// In en, this message translates to:
  /// **'Log · {energy}'**
  String logAmount(String energy);

  /// No description provided for @catFruit.
  ///
  /// In en, this message translates to:
  /// **'Fruit'**
  String get catFruit;

  /// No description provided for @catVeg.
  ///
  /// In en, this message translates to:
  /// **'Veggies'**
  String get catVeg;

  /// No description provided for @catMeat.
  ///
  /// In en, this message translates to:
  /// **'Meat'**
  String get catMeat;

  /// No description provided for @catFish.
  ///
  /// In en, this message translates to:
  /// **'Fish'**
  String get catFish;

  /// No description provided for @catEgg.
  ///
  /// In en, this message translates to:
  /// **'Eggs'**
  String get catEgg;

  /// No description provided for @catDairy.
  ///
  /// In en, this message translates to:
  /// **'Dairy'**
  String get catDairy;

  /// No description provided for @catGrain.
  ///
  /// In en, this message translates to:
  /// **'Grains'**
  String get catGrain;

  /// No description provided for @catBakery.
  ///
  /// In en, this message translates to:
  /// **'Bakery'**
  String get catBakery;

  /// No description provided for @catLegume.
  ///
  /// In en, this message translates to:
  /// **'Legumes'**
  String get catLegume;

  /// No description provided for @catNut.
  ///
  /// In en, this message translates to:
  /// **'Nuts'**
  String get catNut;

  /// No description provided for @catOil.
  ///
  /// In en, this message translates to:
  /// **'Oils'**
  String get catOil;

  /// No description provided for @catPantry.
  ///
  /// In en, this message translates to:
  /// **'Pantry'**
  String get catPantry;

  /// No description provided for @catDrink.
  ///
  /// In en, this message translates to:
  /// **'Drinks'**
  String get catDrink;

  /// No description provided for @catSauce.
  ///
  /// In en, this message translates to:
  /// **'Sauces'**
  String get catSauce;

  /// No description provided for @catSpice.
  ///
  /// In en, this message translates to:
  /// **'Spices'**
  String get catSpice;

  /// No description provided for @searchFoodsPrompt.
  ///
  /// In en, this message translates to:
  /// **'What did you eat?'**
  String get searchFoodsPrompt;

  /// No description provided for @repeatEntry.
  ///
  /// In en, this message translates to:
  /// **'Log again'**
  String get repeatEntry;

  /// No description provided for @energySplit.
  ///
  /// In en, this message translates to:
  /// **'Where the calories come from'**
  String get energySplit;

  /// No description provided for @typicalServing.
  ///
  /// In en, this message translates to:
  /// **'Typical serving'**
  String get typicalServing;

  /// No description provided for @cookedYieldLine.
  ///
  /// In en, this message translates to:
  /// **'Weighs {factor}× its raw weight'**
  String cookedYieldLine(String factor);

  /// No description provided for @readyDishes.
  ///
  /// In en, this message translates to:
  /// **'Dishes'**
  String get readyDishes;

  /// No description provided for @proteinAnimalShort.
  ///
  /// In en, this message translates to:
  /// **'Animal'**
  String get proteinAnimalShort;

  /// No description provided for @proteinPlantShort.
  ///
  /// In en, this message translates to:
  /// **'Plant'**
  String get proteinPlantShort;

  /// No description provided for @kcalFromMacros.
  ///
  /// In en, this message translates to:
  /// **'These macros add up to about {value}'**
  String kcalFromMacros(String value);

  /// No description provided for @useValue.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get useValue;

  /// No description provided for @mealPlanDefault.
  ///
  /// In en, this message translates to:
  /// **'Plan {n}'**
  String mealPlanDefault(int n);

  /// No description provided for @mealPlansTitle.
  ///
  /// In en, this message translates to:
  /// **'Meal plans'**
  String get mealPlansTitle;

  /// No description provided for @mealPlanNew.
  ///
  /// In en, this message translates to:
  /// **'New plan'**
  String get mealPlanNew;

  /// No description provided for @fromPlan.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String fromPlan(String name);

  /// No description provided for @logPlan.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get logPlan;

  /// No description provided for @planFromDay.
  ///
  /// In en, this message translates to:
  /// **'Copy this day'**
  String get planFromDay;

  /// No description provided for @planLogDay.
  ///
  /// In en, this message translates to:
  /// **'Log the empty meals'**
  String get planLogDay;

  /// No description provided for @planLogged.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 food logged} other{{n} foods logged}}'**
  String planLogged(int n);

  /// No description provided for @planNoPlan.
  ///
  /// In en, this message translates to:
  /// **'No plan'**
  String get planNoPlan;

  /// No description provided for @planWeekHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a day to give it a plan.'**
  String get planWeekHint;

  /// No description provided for @planDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get planDuplicate;

  /// No description provided for @planDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String planDeleteTitle(String name);

  /// No description provided for @planDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Your logged days stay as they are.'**
  String get planDeleteBody;

  /// No description provided for @nutritionBeta.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get nutritionBeta;

  /// No description provided for @planShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get planShare;

  /// No description provided for @planImport.
  ///
  /// In en, this message translates to:
  /// **'Import a plan'**
  String get planImport;

  /// No description provided for @planImported.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 plan imported} other{{n} plans imported}}'**
  String planImported(int n);

  /// No description provided for @planImportNone.
  ///
  /// In en, this message translates to:
  /// **'That file has no meal plans.'**
  String get planImportNone;

  /// No description provided for @planMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get planMoveUp;

  /// No description provided for @planMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get planMoveDown;

  /// No description provided for @cutoutEdit.
  ///
  /// In en, this message translates to:
  /// **'Touch up cutout'**
  String get cutoutEdit;

  /// No description provided for @cutoutEditHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to erase or restore. Tap an area to remove or bring it back whole. Pinch to zoom.'**
  String get cutoutEditHint;

  /// No description provided for @cutoutErase.
  ///
  /// In en, this message translates to:
  /// **'Erase'**
  String get cutoutErase;

  /// No description provided for @cutoutRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get cutoutRestore;

  /// No description provided for @cutoutReset.
  ///
  /// In en, this message translates to:
  /// **'Back to automatic'**
  String get cutoutReset;

  /// No description provided for @cutoutByHand.
  ///
  /// In en, this message translates to:
  /// **'Cut out by hand'**
  String get cutoutByHand;

  /// No description provided for @planPickHint.
  ///
  /// In en, this message translates to:
  /// **'Pick the plan for this day, or make a new one.'**
  String get planPickHint;

  /// No description provided for @planSetForDay.
  ///
  /// In en, this message translates to:
  /// **'Plan set for {day}'**
  String planSetForDay(String day);

  /// No description provided for @planSaved.
  ///
  /// In en, this message translates to:
  /// **'Plan saved'**
  String get planSaved;

  /// No description provided for @planDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get planDiscardTitle;

  /// No description provided for @planDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'What you changed won’t be saved.'**
  String get planDiscardBody;

  /// No description provided for @planDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get planDiscard;

  /// No description provided for @planEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit plan'**
  String get planEdit;

  /// No description provided for @planNameHint.
  ///
  /// In en, this message translates to:
  /// **'Plan name'**
  String get planNameHint;

  /// No description provided for @planDaysQuestion.
  ///
  /// In en, this message translates to:
  /// **'Which days?'**
  String get planDaysQuestion;

  /// No description provided for @planDaysHint.
  ///
  /// In en, this message translates to:
  /// **'Shows up in Nutrition on those days'**
  String get planDaysHint;

  /// No description provided for @planDaysNone.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one day'**
  String get planDaysNone;

  /// No description provided for @planNothingToLog.
  ///
  /// In en, this message translates to:
  /// **'Those meals are already logged'**
  String get planNothingToLog;

  /// No description provided for @planSave.
  ///
  /// In en, this message translates to:
  /// **'Save plan'**
  String get planSave;

  /// No description provided for @planToday.
  ///
  /// In en, this message translates to:
  /// **'Today’s plan'**
  String get planToday;

  /// No description provided for @planLogRest.
  ///
  /// In en, this message translates to:
  /// **'Log the rest'**
  String get planLogRest;

  /// No description provided for @dishNew.
  ///
  /// In en, this message translates to:
  /// **'Create my dish'**
  String get dishNew;

  /// No description provided for @dishEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit dish'**
  String get dishEdit;

  /// No description provided for @dishNameHint.
  ///
  /// In en, this message translates to:
  /// **'E.g. Mum’s lentils'**
  String get dishNameHint;

  /// No description provided for @dishIngredients.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get dishIngredients;

  /// No description provided for @dishSave.
  ///
  /// In en, this message translates to:
  /// **'Save dish'**
  String get dishSave;

  /// No description provided for @dishNeedsName.
  ///
  /// In en, this message translates to:
  /// **'Give it a name'**
  String get dishNeedsName;

  /// No description provided for @dishNeedsItems.
  ///
  /// In en, this message translates to:
  /// **'Add at least one ingredient'**
  String get dishNeedsItems;

  /// No description provided for @mealMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get mealMoveTo;

  /// No description provided for @mealClear.
  ///
  /// In en, this message translates to:
  /// **'Clear meal'**
  String get mealClear;

  /// No description provided for @mealCleared.
  ///
  /// In en, this message translates to:
  /// **'Meal cleared'**
  String get mealCleared;

  /// No description provided for @movedMealToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 food moved} other{{count} foods moved}}'**
  String movedMealToast(int count);

  /// No description provided for @repeatWholeDay.
  ///
  /// In en, this message translates to:
  /// **'Repeat the whole day'**
  String get repeatWholeDay;

  /// No description provided for @createFoodNamed.
  ///
  /// In en, this message translates to:
  /// **'Create “{name}”'**
  String createFoodNamed(String name);

  /// No description provided for @entryDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get entryDay;

  /// No description provided for @movedToDay.
  ///
  /// In en, this message translates to:
  /// **'Moved'**
  String get movedToDay;

  /// No description provided for @favFoodsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Tap the star on any food to keep it here'**
  String get favFoodsEmpty;

  /// No description provided for @sugarLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Sugar limit'**
  String get sugarLimitLabel;

  /// No description provided for @sodiumLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Sodium limit'**
  String get sodiumLimitLabel;

  /// No description provided for @waterNone.
  ///
  /// In en, this message translates to:
  /// **'No water logged yet.'**
  String get waterNone;

  /// No description provided for @waterDailyGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily water'**
  String get waterDailyGoal;

  /// No description provided for @trackersScreen.
  ///
  /// In en, this message translates to:
  /// **'Screen'**
  String get trackersScreen;

  /// No description provided for @vesselMotion.
  ///
  /// In en, this message translates to:
  /// **'Moving water and shake'**
  String get vesselMotion;

  /// No description provided for @planFixedWeek.
  ///
  /// In en, this message translates to:
  /// **'Fixed week'**
  String get planFixedWeek;

  /// No description provided for @planRotation.
  ///
  /// In en, this message translates to:
  /// **'Rotation'**
  String get planRotation;

  /// No description provided for @rotationTitle.
  ///
  /// In en, this message translates to:
  /// **'ROTATION'**
  String get rotationTitle;

  /// No description provided for @rotationHint.
  ///
  /// In en, this message translates to:
  /// **'What’s next follows your last workout, not the day.'**
  String get rotationHint;

  /// No description provided for @rotationEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add your workouts in the order you’ll do them: A, B, C…'**
  String get rotationEmpty;

  /// No description provided for @rotationProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done this round'**
  String rotationProgress(int done, int total);

  /// No description provided for @rotationNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get rotationNext;

  /// No description provided for @rotationAdd.
  ///
  /// In en, this message translates to:
  /// **'Add workouts'**
  String get rotationAdd;

  /// No description provided for @rotationPickHint.
  ///
  /// In en, this message translates to:
  /// **'They go in the order you tap them.'**
  String get rotationPickHint;

  /// No description provided for @rotationSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip to the next one'**
  String get rotationSkip;

  /// No description provided for @rotationRestart.
  ///
  /// In en, this message translates to:
  /// **'Start a new round'**
  String get rotationRestart;

  /// No description provided for @rotationMakeNext.
  ///
  /// In en, this message translates to:
  /// **'Make it the next one'**
  String get rotationMakeNext;

  /// No description provided for @rotationRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from rotation'**
  String get rotationRemove;

  /// No description provided for @rotationPlace.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total} in the rotation'**
  String rotationPlace(int n, int total);

  /// No description provided for @moveToDay.
  ///
  /// In en, this message translates to:
  /// **'Move to another day'**
  String get moveToDay;

  /// No description provided for @moveToDayHint.
  ///
  /// In en, this message translates to:
  /// **'Just this once'**
  String get moveToDayHint;

  /// No description provided for @movedToast.
  ///
  /// In en, this message translates to:
  /// **'Workout moved'**
  String get movedToast;

  /// No description provided for @backToPlan.
  ///
  /// In en, this message translates to:
  /// **'Back to the weekly plan'**
  String get backToPlan;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @trainedAgo.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Trained today} =1{Trained yesterday} other{{n} days ago}}'**
  String trainedAgo(int n);

  /// No description provided for @neverTrained.
  ///
  /// In en, this message translates to:
  /// **'Not trained yet'**
  String get neverTrained;

  /// No description provided for @previousCol.
  ///
  /// In en, this message translates to:
  /// **'PREVIOUS'**
  String get previousCol;

  /// No description provided for @usePrevious.
  ///
  /// In en, this message translates to:
  /// **'Use last time’s numbers'**
  String get usePrevious;

  /// No description provided for @skipShort.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipShort;

  /// No description provided for @moveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get moveDown;

  /// No description provided for @heatRangeSetting.
  ///
  /// In en, this message translates to:
  /// **'Activity calendar'**
  String get heatRangeSetting;

  /// No description provided for @heatRangeWeeks.
  ///
  /// In en, this message translates to:
  /// **'12 weeks'**
  String get heatRangeWeeks;

  /// No description provided for @heatRangeYear.
  ///
  /// In en, this message translates to:
  /// **'12 months'**
  String get heatRangeYear;

  /// No description provided for @heatRangeHint.
  ///
  /// In en, this message translates to:
  /// **'12 months shows the whole year. Swipe it sideways to go back.'**
  String get heatRangeHint;

  /// No description provided for @pdfPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan as PDF'**
  String get pdfPlan;

  /// No description provided for @pdfPlanHint.
  ///
  /// In en, this message translates to:
  /// **'Your week and workouts, ready to print'**
  String get pdfPlanHint;

  /// No description provided for @pdfExport.
  ///
  /// In en, this message translates to:
  /// **'Export as PDF'**
  String get pdfExport;

  /// No description provided for @shakeTag.
  ///
  /// In en, this message translates to:
  /// **'It’s a shake'**
  String get shakeTag;

  /// No description provided for @shakeUntag.
  ///
  /// In en, this message translates to:
  /// **'Not a shake'**
  String get shakeUntag;

  /// No description provided for @pdfKicker.
  ///
  /// In en, this message translates to:
  /// **'TRAINING PLAN'**
  String get pdfKicker;

  /// No description provided for @pdfStatDays.
  ///
  /// In en, this message translates to:
  /// **'DAYS / WEEK'**
  String get pdfStatDays;

  /// No description provided for @pdfStatMinutes.
  ///
  /// In en, this message translates to:
  /// **'MIN / WORKOUT'**
  String get pdfStatMinutes;

  /// No description provided for @pdfMinutes.
  ///
  /// In en, this message translates to:
  /// **'≈ {n} min'**
  String pdfMinutes(int n);

  /// No description provided for @workoutNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Exercise notes'**
  String get workoutNotesTitle;

  /// No description provided for @workoutNoteEvery.
  ///
  /// In en, this message translates to:
  /// **'Every time'**
  String get workoutNoteEvery;

  /// No description provided for @workoutNoteNext.
  ///
  /// In en, this message translates to:
  /// **'Next time'**
  String get workoutNoteNext;

  /// No description provided for @workoutNoteEveryHint.
  ///
  /// In en, this message translates to:
  /// **'Shows each time you do it'**
  String get workoutNoteEveryHint;

  /// No description provided for @workoutNoteNextHint.
  ///
  /// In en, this message translates to:
  /// **'Shows the next time only, then goes away.'**
  String get workoutNoteNextHint;

  /// No description provided for @workoutNoteFromLast.
  ///
  /// In en, this message translates to:
  /// **'From last time · {date}'**
  String workoutNoteFromLast(String date);

  /// No description provided for @workoutNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Seat in hole 2, pulley at 19…'**
  String get workoutNoteHint;

  /// No description provided for @assistedSetting.
  ///
  /// In en, this message translates to:
  /// **'Assisted machine'**
  String get assistedSetting;

  /// No description provided for @assistedSettingHint.
  ///
  /// In en, this message translates to:
  /// **'The weight helps you, so less is better'**
  String get assistedSettingHint;

  /// No description provided for @assistedRecordHint.
  ///
  /// In en, this message translates to:
  /// **'Least assistance'**
  String get assistedRecordHint;

  /// No description provided for @trainAgainLabel.
  ///
  /// In en, this message translates to:
  /// **'Haven’t trained yet? Remind me again'**
  String get trainAgainLabel;

  /// No description provided for @trainAgainOff.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get trainAgainOff;

  /// No description provided for @trainAgainAfter.
  ///
  /// In en, this message translates to:
  /// **'+{n} h'**
  String trainAgainAfter(int n);

  /// No description provided for @trainAgainHint.
  ///
  /// In en, this message translates to:
  /// **'Just once, if you haven’t trained by then'**
  String get trainAgainHint;

  /// No description provided for @notifTrainAgainBody.
  ///
  /// In en, this message translates to:
  /// **'There’s still time to train today.'**
  String get notifTrainAgainBody;

  /// No description provided for @nextDeload.
  ///
  /// In en, this message translates to:
  /// **'lighter: {n} workouts in a row without every rep'**
  String nextDeload(int n);

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyWorkouts.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 WORKOUT} other{{n} WORKOUTS}}'**
  String historyWorkouts(int n);

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No workouts this month'**
  String get historyEmpty;

  /// No description provided for @historyEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe to see other months'**
  String get historyEmptyHint;

  /// No description provided for @historyMore.
  ///
  /// In en, this message translates to:
  /// **'+{n} more'**
  String historyMore(int n);

  /// No description provided for @stopwatch.
  ///
  /// In en, this message translates to:
  /// **'Stopwatch'**
  String get stopwatch;

  /// No description provided for @proteinSource.
  ///
  /// In en, this message translates to:
  /// **'Protein source'**
  String get proteinSource;

  /// No description provided for @proteinMixedShort.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get proteinMixedShort;

  /// No description provided for @kcalActive.
  ///
  /// In en, this message translates to:
  /// **'active'**
  String get kcalActive;

  /// No description provided for @kcalEstimated.
  ///
  /// In en, this message translates to:
  /// **'estimated'**
  String get kcalEstimated;

  /// No description provided for @kcalYours.
  ///
  /// In en, this message translates to:
  /// **'your value'**
  String get kcalYours;

  /// No description provided for @kcalTotalRest.
  ///
  /// In en, this message translates to:
  /// **'{value} in total, counting what you burn at rest'**
  String kcalTotalRest(String value);

  /// No description provided for @inclineLabel.
  ///
  /// In en, this message translates to:
  /// **'Incline'**
  String get inclineLabel;

  /// No description provided for @kcalUseOwn.
  ///
  /// In en, this message translates to:
  /// **'Use my value'**
  String get kcalUseOwn;

  /// No description provided for @kcalBackToEstimate.
  ///
  /// In en, this message translates to:
  /// **'Back to the estimate'**
  String get kcalBackToEstimate;

  /// No description provided for @kcalNeedsData.
  ///
  /// In en, this message translates to:
  /// **'Add distance and time to estimate the calories'**
  String get kcalNeedsData;

  /// No description provided for @kcalHowEstimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated from distance, time, incline and your weight (ACSM).'**
  String get kcalHowEstimated;

  /// No description provided for @kcalOwnTitle.
  ///
  /// In en, this message translates to:
  /// **'Active calories'**
  String get kcalOwnTitle;

  /// No description provided for @planMine.
  ///
  /// In en, this message translates to:
  /// **'My plan'**
  String get planMine;

  /// No description provided for @planNew.
  ///
  /// In en, this message translates to:
  /// **'New plan'**
  String get planNew;

  /// No description provided for @planSaveWeek.
  ///
  /// In en, this message translates to:
  /// **'Save this week'**
  String get planSaveWeek;

  /// No description provided for @planSaveWeekHint.
  ///
  /// In en, this message translates to:
  /// **'Keep this week as a plan'**
  String get planSaveWeekHint;

  /// No description provided for @planEmptyWeek.
  ///
  /// In en, this message translates to:
  /// **'Start an empty week'**
  String get planEmptyWeek;

  /// No description provided for @planEmptyWeekHint.
  ///
  /// In en, this message translates to:
  /// **'Your current week stays saved as a plan'**
  String get planEmptyWeekHint;

  /// No description provided for @planName.
  ///
  /// In en, this message translates to:
  /// **'Plan name'**
  String get planName;

  /// No description provided for @planRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get planRename;

  /// No description provided for @planDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete plan'**
  String get planDelete;

  /// No description provided for @plansHint.
  ///
  /// In en, this message translates to:
  /// **'Changes to the week are saved in the selected plan'**
  String get plansHint;

  /// No description provided for @progression.
  ///
  /// In en, this message translates to:
  /// **'Progression'**
  String get progression;

  /// No description provided for @progManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get progManual;

  /// No description provided for @progManualHint.
  ///
  /// In en, this message translates to:
  /// **'No suggestions: you choose every weight.'**
  String get progManualHint;

  /// No description provided for @progLinear.
  ///
  /// In en, this message translates to:
  /// **'Linear'**
  String get progLinear;

  /// No description provided for @progLinearHint.
  ///
  /// In en, this message translates to:
  /// **'Hit every rep and the weight goes up.'**
  String get progLinearHint;

  /// No description provided for @progDouble.
  ///
  /// In en, this message translates to:
  /// **'Double progression'**
  String get progDouble;

  /// No description provided for @progDoubleHint.
  ///
  /// In en, this message translates to:
  /// **'More reps up to the top of the range, then more weight.'**
  String get progDoubleHint;

  /// No description provided for @progVolume.
  ///
  /// In en, this message translates to:
  /// **'Reps, sets and weight'**
  String get progVolume;

  /// No description provided for @progVolumeHint.
  ///
  /// In en, this message translates to:
  /// **'Reps to the top, then one more set, then more weight.'**
  String get progVolumeHint;

  /// No description provided for @progAmrap.
  ///
  /// In en, this message translates to:
  /// **'Last set all-out'**
  String get progAmrap;

  /// No description provided for @progAmrapHint.
  ///
  /// In en, this message translates to:
  /// **'Last set: as many reps as you can. Double the target and it jumps twice.'**
  String get progAmrapHint;

  /// No description provided for @progStep.
  ///
  /// In en, this message translates to:
  /// **'Weight jump'**
  String get progStep;

  /// No description provided for @progRange.
  ///
  /// In en, this message translates to:
  /// **'Rep range'**
  String get progRange;

  /// No description provided for @progSets.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get progSets;

  /// No description provided for @progDeload.
  ///
  /// In en, this message translates to:
  /// **'Lighter after'**
  String get progDeload;

  /// No description provided for @progFails.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 miss} other{{n} misses}}'**
  String progFails(int n);

  /// No description provided for @progDeloadPct.
  ///
  /// In en, this message translates to:
  /// **'Lighten by'**
  String get progDeloadPct;

  /// No description provided for @progApply.
  ///
  /// In en, this message translates to:
  /// **'Fill in the next workout'**
  String get progApply;

  /// No description provided for @progApplyHint.
  ///
  /// In en, this message translates to:
  /// **'Off, it only shows as a suggestion.'**
  String get progApplyHint;

  /// No description provided for @nextMoreReps.
  ///
  /// In en, this message translates to:
  /// **'same weight, one more rep'**
  String get nextMoreReps;

  /// No description provided for @nextAddSet.
  ///
  /// In en, this message translates to:
  /// **'one more set'**
  String get nextAddSet;

  /// No description provided for @nextAmrap.
  ///
  /// In en, this message translates to:
  /// **'last set: as many as you can'**
  String get nextAmrap;

  /// No description provided for @fillDay.
  ///
  /// In en, this message translates to:
  /// **'Fill your day · {amount}'**
  String fillDay(String amount);

  /// No description provided for @leftAfterKcal.
  ///
  /// In en, this message translates to:
  /// **'You’ll have {kcal} left'**
  String leftAfterKcal(String kcal);

  /// No description provided for @leftAfterBoth.
  ///
  /// In en, this message translates to:
  /// **'You’ll have {kcal} and {grams} g protein left'**
  String leftAfterBoth(String kcal, String grams);

  /// No description provided for @leftAfterOver.
  ///
  /// In en, this message translates to:
  /// **'{kcal} over your goal'**
  String leftAfterOver(String kcal);

  /// No description provided for @byZone.
  ///
  /// In en, this message translates to:
  /// **'By area'**
  String get byZone;

  /// No description provided for @importAlreadyHave.
  ///
  /// In en, this message translates to:
  /// **'You already have these workouts. You can add them again as a copy.'**
  String get importAlreadyHave;

  /// No description provided for @importAsCopy.
  ///
  /// In en, this message translates to:
  /// **'Add as a copy'**
  String get importAsCopy;

  /// No description provided for @routineExerciseNote.
  ///
  /// In en, this message translates to:
  /// **'Note for this workout'**
  String get routineExerciseNote;

  /// No description provided for @importRoutineNotes.
  ///
  /// In en, this message translates to:
  /// **'Add missing workout notes'**
  String get importRoutineNotes;

  /// No description provided for @routineNotesAdded.
  ///
  /// In en, this message translates to:
  /// **'Workout notes added'**
  String get routineNotesAdded;

  /// No description provided for @importOwned.
  ///
  /// In en, this message translates to:
  /// **'Already yours'**
  String get importOwned;

  /// No description provided for @setDuplicated.
  ///
  /// In en, this message translates to:
  /// **'Set duplicated'**
  String get setDuplicated;

  /// No description provided for @setTypeCluster.
  ///
  /// In en, this message translates to:
  /// **'Cluster'**
  String get setTypeCluster;

  /// No description provided for @setTypeClusterInfo.
  ///
  /// In en, this message translates to:
  /// **'One set split into small blocks with 15–30 seconds between them. Log the total reps.'**
  String get setTypeClusterInfo;

  /// No description provided for @timesBodyweight.
  ///
  /// In en, this message translates to:
  /// **'{value}× your bodyweight'**
  String timesBodyweight(String value);

  /// No description provided for @archiveRoutine.
  ///
  /// In en, this message translates to:
  /// **'Archive workout'**
  String get archiveRoutine;

  /// No description provided for @routineArchived.
  ///
  /// In en, this message translates to:
  /// **'Workout archived'**
  String get routineArchived;

  /// No description provided for @archivedRoutines.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archivedRoutines;

  /// No description provided for @autoBackup.
  ///
  /// In en, this message translates to:
  /// **'Auto backup'**
  String get autoBackup;

  /// No description provided for @autoBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Saves a copy of everything to a folder you pick.'**
  String get autoBackupHint;

  /// No description provided for @autoBackupFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get autoBackupFolder;

  /// No description provided for @autoBackupNoFolder.
  ///
  /// In en, this message translates to:
  /// **'No folder yet'**
  String get autoBackupNoFolder;

  /// No description provided for @autoBackupOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get autoBackupOff;

  /// No description provided for @autoBackupWorkout.
  ///
  /// In en, this message translates to:
  /// **'After each workout'**
  String get autoBackupWorkout;

  /// No description provided for @autoBackupDaily.
  ///
  /// In en, this message translates to:
  /// **'Once a day'**
  String get autoBackupDaily;

  /// No description provided for @autoBackupWeekly.
  ///
  /// In en, this message translates to:
  /// **'Once a week'**
  String get autoBackupWeekly;

  /// No description provided for @autoBackupOnLeave.
  ///
  /// In en, this message translates to:
  /// **'When you leave the app'**
  String get autoBackupOnLeave;

  /// No description provided for @autoBackupKeep.
  ///
  /// In en, this message translates to:
  /// **'Copies to keep'**
  String get autoBackupKeep;

  /// No description provided for @autoBackupLast.
  ///
  /// In en, this message translates to:
  /// **'Last backup {when}'**
  String autoBackupLast(String when);

  /// No description provided for @autoBackupNever.
  ///
  /// In en, this message translates to:
  /// **'No backup yet'**
  String get autoBackupNever;

  /// No description provided for @autoBackupLost.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the last backup. Choose the folder again.'**
  String get autoBackupLost;

  /// No description provided for @autoBackupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get autoBackupSaved;

  /// No description provided for @prepPortions.
  ///
  /// In en, this message translates to:
  /// **'Portions'**
  String get prepPortions;

  /// No description provided for @rotationAddRest.
  ///
  /// In en, this message translates to:
  /// **'Add a rest day'**
  String get rotationAddRest;

  /// No description provided for @rotationRestHint.
  ///
  /// In en, this message translates to:
  /// **'Moves on by itself the next day'**
  String get rotationRestHint;

  /// No description provided for @rotationRestToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get rotationRestToday;

  /// No description provided for @rotationSkipRest.
  ///
  /// In en, this message translates to:
  /// **'Skip this rest day'**
  String get rotationSkipRest;

  /// No description provided for @rotationRestUpNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {name}'**
  String rotationRestUpNext(String name);

  /// No description provided for @trainAnyway.
  ///
  /// In en, this message translates to:
  /// **'Train anyway'**
  String get trainAnyway;

  /// No description provided for @healthTitle.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get healthTitle;

  /// No description provided for @healthSetting.
  ///
  /// In en, this message translates to:
  /// **'Health data'**
  String get healthSetting;

  /// No description provided for @healthPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Health data'**
  String get healthPickTitle;

  /// No description provided for @healthGroupHeart.
  ///
  /// In en, this message translates to:
  /// **'Heart'**
  String get healthGroupHeart;

  /// No description provided for @healthGroupActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get healthGroupActivity;

  /// No description provided for @healthRestingHr.
  ///
  /// In en, this message translates to:
  /// **'Resting heart rate'**
  String get healthRestingHr;

  /// No description provided for @healthHrv.
  ///
  /// In en, this message translates to:
  /// **'Heart rate variability'**
  String get healthHrv;

  /// No description provided for @healthSpo2.
  ///
  /// In en, this message translates to:
  /// **'Blood oxygen'**
  String get healthSpo2;

  /// No description provided for @healthRespiration.
  ///
  /// In en, this message translates to:
  /// **'Breathing rate'**
  String get healthRespiration;

  /// No description provided for @healthBloodPressure.
  ///
  /// In en, this message translates to:
  /// **'Blood pressure'**
  String get healthBloodPressure;

  /// No description provided for @healthTemperature.
  ///
  /// In en, this message translates to:
  /// **'Body temperature'**
  String get healthTemperature;

  /// No description provided for @healthSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get healthSleep;

  /// No description provided for @healthDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get healthDistance;

  /// No description provided for @healthFloors.
  ///
  /// In en, this message translates to:
  /// **'Floors climbed'**
  String get healthFloors;

  /// No description provided for @healthElevation.
  ///
  /// In en, this message translates to:
  /// **'Elevation gained'**
  String get healthElevation;

  /// No description provided for @healthActiveKcal.
  ///
  /// In en, this message translates to:
  /// **'Active calories'**
  String get healthActiveKcal;

  /// No description provided for @healthNoData.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get healthNoData;

  /// No description provided for @healthReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read it'**
  String get healthReadFailed;

  /// No description provided for @healthAllow.
  ///
  /// In en, this message translates to:
  /// **'Tap to allow'**
  String get healthAllow;

  /// No description provided for @healthLast7.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get healthLast7;

  /// No description provided for @healthLow.
  ///
  /// In en, this message translates to:
  /// **'Lowest'**
  String get healthLow;

  /// No description provided for @healthHigh.
  ///
  /// In en, this message translates to:
  /// **'Highest'**
  String get healthHigh;

  /// No description provided for @healthBpm.
  ///
  /// In en, this message translates to:
  /// **'bpm'**
  String get healthBpm;

  /// No description provided for @healthBreaths.
  ///
  /// In en, this message translates to:
  /// **'br/min'**
  String get healthBreaths;

  /// No description provided for @weekTab.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get weekTab;

  /// No description provided for @muscleSetsList.
  ///
  /// In en, this message translates to:
  /// **'Sets per muscle'**
  String get muscleSetsList;

  /// No description provided for @fatTrans.
  ///
  /// In en, this message translates to:
  /// **'Trans'**
  String get fatTrans;

  /// No description provided for @fatTypesHint.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get fatTypesHint;

  /// No description provided for @ladderTitle.
  ///
  /// In en, this message translates to:
  /// **'Progression'**
  String get ladderTitle;

  /// No description provided for @ladderHint.
  ///
  /// In en, this message translates to:
  /// **'Easiest to hardest. After 3 sets of 8 twice in a row (5 on slow ones), it offers the next step.'**
  String get ladderHint;

  /// No description provided for @ladderBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Change it and it becomes this workout’s own.'**
  String get ladderBuiltIn;

  /// No description provided for @ladderNone.
  ///
  /// In en, this message translates to:
  /// **'None yet. Tap to build one.'**
  String get ladderNone;

  /// No description provided for @ladderStep.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {total}'**
  String ladderStep(int n, int total);

  /// No description provided for @ladderAdd.
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get ladderAdd;

  /// No description provided for @ladderInRoutine.
  ///
  /// In en, this message translates to:
  /// **'In the workout'**
  String get ladderInRoutine;

  /// No description provided for @ladderClear.
  ///
  /// In en, this message translates to:
  /// **'Use the app’s progression'**
  String get ladderClear;

  /// No description provided for @ladderPick.
  ///
  /// In en, this message translates to:
  /// **'Pick a step'**
  String get ladderPick;

  /// No description provided for @settingsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search settings or ask'**
  String get settingsSearch;

  /// No description provided for @healthAllowAll.
  ///
  /// In en, this message translates to:
  /// **'Turn all on'**
  String get healthAllowAll;

  /// No description provided for @healthSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get healthSeeAll;

  /// No description provided for @blurSetting.
  ///
  /// In en, this message translates to:
  /// **'Blur effects'**
  String get blurSetting;

  /// No description provided for @blurSettingHint.
  ///
  /// In en, this message translates to:
  /// **'Turn off if your phone feels slow'**
  String get blurSettingHint;

  /// No description provided for @lowEndTitle.
  ///
  /// In en, this message translates to:
  /// **'Your phone is short on memory'**
  String get lowEndTitle;

  /// No description provided for @lowEndKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get lowEndKeep;

  /// No description provided for @momentsThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get momentsThisMonth;

  /// No description provided for @momentsDays.
  ///
  /// In en, this message translates to:
  /// **'Days with a photo'**
  String get momentsDays;

  /// No description provided for @gymPassPicture.
  ///
  /// In en, this message translates to:
  /// **'Save a picture of the code'**
  String get gymPassPicture;

  /// No description provided for @gymPassPictureHint.
  ///
  /// In en, this message translates to:
  /// **'For codes the app can’t read'**
  String get gymPassPictureHint;

  /// No description provided for @gymPassPictureFormat.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get gymPassPictureFormat;

  /// No description provided for @gymPassUsePicture.
  ///
  /// In en, this message translates to:
  /// **'Save the photo'**
  String get gymPassUsePicture;

  /// No description provided for @gymPassChangePicture.
  ///
  /// In en, this message translates to:
  /// **'Change the photo'**
  String get gymPassChangePicture;

  /// No description provided for @cropTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop the code'**
  String get cropTitle;

  /// No description provided for @cropHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the corners so only the code is inside'**
  String get cropHint;

  /// No description provided for @rotatePhoto.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get rotatePhoto;

  /// No description provided for @cardioNoSets.
  ///
  /// In en, this message translates to:
  /// **'Cardio doesn’t add to your weekly sets per muscle'**
  String get cardioNoSets;

  /// No description provided for @countsAsWater.
  ///
  /// In en, this message translates to:
  /// **'Counts toward water'**
  String get countsAsWater;

  /// No description provided for @countsAsWaterHint.
  ///
  /// In en, this message translates to:
  /// **'Logging it adds to your water too'**
  String get countsAsWaterHint;

  /// No description provided for @waterPerServing.
  ///
  /// In en, this message translates to:
  /// **'Water per serving'**
  String get waterPerServing;

  /// No description provided for @estOneRm.
  ///
  /// In en, this message translates to:
  /// **'est. 1RM'**
  String get estOneRm;

  /// No description provided for @newInWorkout.
  ///
  /// In en, this message translates to:
  /// **'New in this workout'**
  String get newInWorkout;

  /// No description provided for @newInWorkoutHint.
  ///
  /// In en, this message translates to:
  /// **'Add it to {routine} with the sets you just did'**
  String newInWorkoutHint(String routine);

  /// No description provided for @addedToRoutine.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get addedToRoutine;

  /// No description provided for @addShort.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addShort;

  /// No description provided for @pctBodyweight.
  ///
  /// In en, this message translates to:
  /// **'% bodyweight'**
  String get pctBodyweight;

  /// No description provided for @ofBodyweight.
  ///
  /// In en, this message translates to:
  /// **'of your bodyweight'**
  String get ofBodyweight;

  /// No description provided for @noRestTimer.
  ///
  /// In en, this message translates to:
  /// **'No timer'**
  String get noRestTimer;

  /// No description provided for @miniBodySetting.
  ///
  /// In en, this message translates to:
  /// **'Small body map on workouts'**
  String get miniBodySetting;

  /// No description provided for @balanceBehind.
  ///
  /// In en, this message translates to:
  /// **'{lift} is lagging: about {gap} to catch up'**
  String balanceBehind(String lift, String gap);

  /// No description provided for @holdProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress by time'**
  String get holdProgress;

  /// No description provided for @holdProgressHint.
  ///
  /// In en, this message translates to:
  /// **'Adds seconds when you hold every set'**
  String get holdProgressHint;

  /// No description provided for @holdProgressOn.
  ///
  /// In en, this message translates to:
  /// **'+{s} s each time you hold every set'**
  String holdProgressOn(int s);

  /// No description provided for @paceTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly rate'**
  String get paceTitle;

  /// No description provided for @paceOn.
  ///
  /// In en, this message translates to:
  /// **'On pace'**
  String get paceOn;

  /// No description provided for @paceTooFast.
  ///
  /// In en, this message translates to:
  /// **'Faster than the range you set'**
  String get paceTooFast;

  /// No description provided for @paceTooSlow.
  ///
  /// In en, this message translates to:
  /// **'Slower than the range you set'**
  String get paceTooSlow;

  /// No description provided for @paceWrongWay.
  ///
  /// In en, this message translates to:
  /// **'Going the other way'**
  String get paceWrongWay;

  /// No description provided for @paceDrifting.
  ///
  /// In en, this message translates to:
  /// **'Moving more than a hold allows'**
  String get paceDrifting;

  /// No description provided for @paceSetAim.
  ///
  /// In en, this message translates to:
  /// **'Tap to set what you aim for'**
  String get paceSetAim;

  /// No description provided for @paceBasis.
  ///
  /// In en, this message translates to:
  /// **'From your weigh-ins of the last 3 weeks'**
  String get paceBasis;

  /// No description provided for @paceAimTitle.
  ///
  /// In en, this message translates to:
  /// **'What are you aiming for?'**
  String get paceAimTitle;

  /// No description provided for @paceAimHint.
  ///
  /// In en, this message translates to:
  /// **'The card tells you if your weekly rate fits it'**
  String get paceAimHint;

  /// No description provided for @paceLose.
  ///
  /// In en, this message translates to:
  /// **'Lose'**
  String get paceLose;

  /// No description provided for @paceHold.
  ///
  /// In en, this message translates to:
  /// **'Hold'**
  String get paceHold;

  /// No description provided for @paceGain.
  ///
  /// In en, this message translates to:
  /// **'Gain'**
  String get paceGain;

  /// No description provided for @paceAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get paceAuto;

  /// No description provided for @paceLoseRange.
  ///
  /// In en, this message translates to:
  /// **'0.5 to 1% of your weight a week'**
  String get paceLoseRange;

  /// No description provided for @paceHoldRange.
  ///
  /// In en, this message translates to:
  /// **'Within 0.25% a week'**
  String get paceHoldRange;

  /// No description provided for @paceGainRange.
  ///
  /// In en, this message translates to:
  /// **'0.25 to 0.5% of your weight a week'**
  String get paceGainRange;

  /// No description provided for @paceAutoHint.
  ///
  /// In en, this message translates to:
  /// **'From your weight goal'**
  String get paceAutoHint;

  /// No description provided for @weekShort.
  ///
  /// In en, this message translates to:
  /// **'wk'**
  String get weekShort;

  /// No description provided for @weightStack.
  ///
  /// In en, this message translates to:
  /// **'Weight stack'**
  String get weightStack;

  /// No description provided for @weightStackHint.
  ///
  /// In en, this message translates to:
  /// **'The weights this machine really has'**
  String get weightStackHint;

  /// No description provided for @weightStackOff.
  ///
  /// In en, this message translates to:
  /// **'Off: normal weight steps'**
  String get weightStackOff;

  /// No description provided for @stackFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get stackFrom;

  /// No description provided for @stackTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get stackTo;

  /// No description provided for @stackEvery.
  ///
  /// In en, this message translates to:
  /// **'Every'**
  String get stackEvery;

  /// No description provided for @stackFill.
  ///
  /// In en, this message translates to:
  /// **'Fill the stack'**
  String get stackFill;

  /// No description provided for @stackTapToFix.
  ///
  /// In en, this message translates to:
  /// **'Tap a weight to fix an odd one or remove it.'**
  String get stackTapToFix;

  /// No description provided for @stackAddWeight.
  ///
  /// In en, this message translates to:
  /// **'Add a weight'**
  String get stackAddWeight;

  /// No description provided for @stackEditWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight on the pin'**
  String get stackEditWeight;

  /// No description provided for @stackClear.
  ///
  /// In en, this message translates to:
  /// **'Remove the stack'**
  String get stackClear;

  /// No description provided for @stackCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 weight} other{{n} weights}}'**
  String stackCount(int n);

  /// No description provided for @healthLinksTitle.
  ///
  /// In en, this message translates to:
  /// **'Also sync'**
  String get healthLinksTitle;

  /// No description provided for @healthLinkWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts from your band'**
  String get healthLinkWorkouts;

  /// No description provided for @healthLinkWorkoutsHint.
  ///
  /// In en, this message translates to:
  /// **'Runs, rides and sports'**
  String get healthLinkWorkoutsHint;

  /// No description provided for @healthLinkWeight.
  ///
  /// In en, this message translates to:
  /// **'Weigh-ins from other apps'**
  String get healthLinkWeight;

  /// No description provided for @healthLinkWeightHint.
  ///
  /// In en, this message translates to:
  /// **'From your scale, last 30 days'**
  String get healthLinkWeightHint;

  /// No description provided for @healthLinkDenied.
  ///
  /// In en, this message translates to:
  /// **'Health Connect did not give permission'**
  String get healthLinkDenied;

  /// No description provided for @healthOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get healthOpenSettings;

  /// No description provided for @setNote.
  ///
  /// In en, this message translates to:
  /// **'Note for this set'**
  String get setNote;

  /// No description provided for @setNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Grip, pain, a cue that worked…'**
  String get setNoteHint;

  /// No description provided for @setNoteLast.
  ///
  /// In en, this message translates to:
  /// **'Last time: {note}'**
  String setNoteLast(String note);

  /// No description provided for @lastTimeNotes.
  ///
  /// In en, this message translates to:
  /// **'Last time'**
  String get lastTimeNotes;

  /// No description provided for @setNoteLine.
  ///
  /// In en, this message translates to:
  /// **'Set {n} · {note}'**
  String setNoteLine(int n, String note);

  /// No description provided for @measureRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get measureRename;

  /// No description provided for @healthLinkWrite.
  ///
  /// In en, this message translates to:
  /// **'Save your workouts'**
  String get healthLinkWrite;

  /// No description provided for @healthLinkWriteHint.
  ///
  /// In en, this message translates to:
  /// **'To Health Connect, with the last 30 days'**
  String get healthLinkWriteHint;

  /// No description provided for @healthWorkoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Workout'**
  String get healthWorkoutTitle;

  /// No description provided for @circuits.
  ///
  /// In en, this message translates to:
  /// **'Timed circuits'**
  String get circuits;

  /// No description provided for @circuitsHint.
  ///
  /// In en, this message translates to:
  /// **'Work and rest by the clock'**
  String get circuitsHint;

  /// No description provided for @newCircuit.
  ///
  /// In en, this message translates to:
  /// **'New circuit'**
  String get newCircuit;

  /// No description provided for @editCircuit.
  ///
  /// In en, this message translates to:
  /// **'Edit circuit'**
  String get editCircuit;

  /// No description provided for @circuitDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Circuit'**
  String get circuitDefaultName;

  /// No description provided for @circuitNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name, like Core finisher'**
  String get circuitNameHint;

  /// No description provided for @circuitRounds.
  ///
  /// In en, this message translates to:
  /// **'Rounds'**
  String get circuitRounds;

  /// No description provided for @circuitRoundRest.
  ///
  /// In en, this message translates to:
  /// **'Rest between rounds'**
  String get circuitRoundRest;

  /// No description provided for @circuitWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get circuitWork;

  /// No description provided for @circuitRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get circuitRest;

  /// No description provided for @circuitAdd.
  ///
  /// In en, this message translates to:
  /// **'Add exercise'**
  String get circuitAdd;

  /// No description provided for @circuitEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add the exercises in order. One can go twice.'**
  String get circuitEmpty;

  /// No description provided for @circuitSummary.
  ///
  /// In en, this message translates to:
  /// **'{steps, plural, one{1 exercise} other{{steps} exercises}} · {rounds, plural, one{1 round} other{{rounds} rounds}} · {time}'**
  String circuitSummary(int steps, int rounds, String time);

  /// No description provided for @circuitStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get circuitStart;

  /// No description provided for @circuitGetReady.
  ///
  /// In en, this message translates to:
  /// **'Get ready'**
  String get circuitGetReady;

  /// No description provided for @circuitRoundOf.
  ///
  /// In en, this message translates to:
  /// **'Round {n} of {total}'**
  String circuitRoundOf(int n, int total);

  /// No description provided for @circuitNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {name}'**
  String circuitNext(String name);

  /// No description provided for @circuitFinishLine.
  ///
  /// In en, this message translates to:
  /// **'Last one, then done'**
  String get circuitFinishLine;

  /// No description provided for @circuitDone.
  ///
  /// In en, this message translates to:
  /// **'Circuit done'**
  String get circuitDone;

  /// No description provided for @circuitDoneBody.
  ///
  /// In en, this message translates to:
  /// **'{time} · saved to your history'**
  String circuitDoneBody(String time);

  /// No description provided for @circuitStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop the circuit?'**
  String get circuitStopTitle;

  /// No description provided for @circuitStopBody.
  ///
  /// In en, this message translates to:
  /// **'What you’ve done so far is saved to your history.'**
  String get circuitStopBody;

  /// No description provided for @circuitStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get circuitStop;

  /// No description provided for @circuitKeepGoing.
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get circuitKeepGoing;

  /// No description provided for @circuitDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String circuitDeleteTitle(String name);

  /// No description provided for @circuitDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Workouts you already did with it stay in your history.'**
  String get circuitDeleteBody;

  /// No description provided for @circuitPickExercise.
  ///
  /// In en, this message translates to:
  /// **'Pick an exercise'**
  String get circuitPickExercise;

  /// No description provided for @circuitNoSteps.
  ///
  /// In en, this message translates to:
  /// **'Add at least one exercise'**
  String get circuitNoSteps;

  /// No description provided for @circuitPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get circuitPrevious;

  /// No description provided for @circuitUpNext.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get circuitUpNext;

  /// No description provided for @foodGroupNew.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get foodGroupNew;

  /// No description provided for @foodGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Ready meals, frozen…'**
  String get foodGroupHint;

  /// No description provided for @foodGroupCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No foods yet} one{1 food} other{{n} foods}}'**
  String foodGroupCount(int n);

  /// No description provided for @foodGroupDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String foodGroupDeleteTitle(String name);

  /// No description provided for @foodGroupDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Your foods stay, just without this category.'**
  String get foodGroupDeleteBody;

  /// No description provided for @settingsRests.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get settingsRests;

  /// No description provided for @settingsDuring.
  ///
  /// In en, this message translates to:
  /// **'While you train'**
  String get settingsDuring;

  /// No description provided for @importCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Bring your workouts here'**
  String get importCardTitle;

  /// No description provided for @importCardBody.
  ///
  /// In en, this message translates to:
  /// **'From Hevy, Strong, FitNotes and more'**
  String get importCardBody;

  /// No description provided for @checkInTitle.
  ///
  /// In en, this message translates to:
  /// **'How did you show up?'**
  String get checkInTitle;

  /// No description provided for @checkInSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get checkInSleep;

  /// No description provided for @checkInEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get checkInEnergy;

  /// No description provided for @checkInSkip.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get checkInSkip;

  /// No description provided for @checkInLevel1.
  ///
  /// In en, this message translates to:
  /// **'Awful'**
  String get checkInLevel1;

  /// No description provided for @checkInLevel2.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get checkInLevel2;

  /// No description provided for @checkInLevel3.
  ///
  /// In en, this message translates to:
  /// **'Okay'**
  String get checkInLevel3;

  /// No description provided for @checkInLevel4.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get checkInLevel4;

  /// No description provided for @checkInLevel5.
  ///
  /// In en, this message translates to:
  /// **'Great'**
  String get checkInLevel5;

  /// No description provided for @readinessSleepLess.
  ///
  /// In en, this message translates to:
  /// **'On short-sleep days you lift {n}% less'**
  String readinessSleepLess(int n);

  /// No description provided for @readinessSleepMore.
  ///
  /// In en, this message translates to:
  /// **'Funny: on short-sleep days you lift {n}% more'**
  String readinessSleepMore(int n);

  /// No description provided for @kindSport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get kindSport;

  /// No description provided for @clearWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Delete history only'**
  String get clearWorkouts;

  /// No description provided for @clearWorkoutsNone.
  ///
  /// In en, this message translates to:
  /// **'There are no workouts to delete'**
  String get clearWorkoutsNone;

  /// No description provided for @clearWorkoutsTitle.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Delete 1 workout?} other{Delete {n} workouts?}}'**
  String clearWorkoutsTitle(int n);

  /// No description provided for @clearWorkoutsBody.
  ///
  /// In en, this message translates to:
  /// **'Your history and records go. My workouts, exercises, photos, nutrition and settings stay. Export a backup first if you might want them back.'**
  String get clearWorkoutsBody;

  /// No description provided for @clearWorkoutsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete workouts'**
  String get clearWorkoutsConfirm;

  /// No description provided for @clearWorkoutsDone.
  ///
  /// In en, this message translates to:
  /// **'Workouts deleted'**
  String get clearWorkoutsDone;

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportTitle;

  /// No description provided for @reportHint.
  ///
  /// In en, this message translates to:
  /// **'Pick the dates and share it as a PDF or CSV'**
  String get reportHint;

  /// No description provided for @reportCustom.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reportCustom;

  /// No description provided for @reportPickRange.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get reportPickRange;

  /// No description provided for @reportEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged between these dates.'**
  String get reportEmpty;

  /// No description provided for @reportKicker.
  ///
  /// In en, this message translates to:
  /// **'TRAINING REPORT'**
  String get reportKicker;

  /// No description provided for @reportDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 day} other{{n} days}}'**
  String reportDays(int n);

  /// No description provided for @reportWorkouts.
  ///
  /// In en, this message translates to:
  /// **'WORKOUTS'**
  String get reportWorkouts;

  /// No description provided for @reportPerWeek.
  ///
  /// In en, this message translates to:
  /// **'PER WEEK'**
  String get reportPerWeek;

  /// No description provided for @reportHours.
  ///
  /// In en, this message translates to:
  /// **'HOURS'**
  String get reportHours;

  /// No description provided for @reportVsPrev.
  ///
  /// In en, this message translates to:
  /// **'Percentages compare with the same number of days just before.'**
  String get reportVsPrev;

  /// No description provided for @reportRecords.
  ///
  /// In en, this message translates to:
  /// **'New records'**
  String get reportRecords;

  /// No description provided for @reportLifts.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get reportLifts;

  /// No description provided for @reportSessionsCol.
  ///
  /// In en, this message translates to:
  /// **'DAYS'**
  String get reportSessionsCol;

  /// No description provided for @reportBestCol.
  ///
  /// In en, this message translates to:
  /// **'BEST 1RM'**
  String get reportBestCol;

  /// No description provided for @reportChangeCol.
  ///
  /// In en, this message translates to:
  /// **'CHANGE'**
  String get reportChangeCol;

  /// No description provided for @reportBestHint.
  ///
  /// In en, this message translates to:
  /// **'Best 1RM is estimated from your sets. Change compares the first and last day of the exercise in this report.'**
  String get reportBestHint;

  /// No description provided for @reportMuscles.
  ///
  /// In en, this message translates to:
  /// **'Sets per muscle'**
  String get reportMuscles;

  /// No description provided for @reportBody.
  ///
  /// In en, this message translates to:
  /// **'Body and recovery'**
  String get reportBody;

  /// No description provided for @reportFood.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Nutrition · average of 1 day} other{Nutrition · average of {n} days}}'**
  String reportFood(int n);

  /// No description provided for @reportRecordsLine.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 new record} other{{n} new records}}'**
  String reportRecordsLine(int n);

  /// No description provided for @reportLiftsLine.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 exercise} other{{n} exercises}}'**
  String reportLiftsLine(int n);

  /// No description provided for @reportFoodLine.
  ///
  /// In en, this message translates to:
  /// **'{kcal} and {protein} g protein a day · {days, plural, one{1 day} other{{days} days}} logged'**
  String reportFoodLine(String kcal, int protein, int days);

  /// No description provided for @reportSharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get reportSharePdf;

  /// No description provided for @reportShareCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get reportShareCsv;

  /// No description provided for @reportChooseCsv.
  ///
  /// In en, this message translates to:
  /// **'Choose which CSV files to share.'**
  String get reportChooseCsv;

  /// No description provided for @reportWeighIns.
  ///
  /// In en, this message translates to:
  /// **'Weigh-ins'**
  String get reportWeighIns;

  /// No description provided for @reportSessionDetails.
  ///
  /// In en, this message translates to:
  /// **'Workout session details'**
  String get reportSessionDetails;

  /// No description provided for @fastMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String fastMinutes(int n);

  /// No description provided for @fastHours.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 hour} other{{n} hours}}'**
  String fastHours(int n);

  /// No description provided for @fastTracker.
  ///
  /// In en, this message translates to:
  /// **'Fasting'**
  String get fastTracker;

  /// No description provided for @fastLeft.
  ///
  /// In en, this message translates to:
  /// **'Time left'**
  String get fastLeft;

  /// No description provided for @fastDoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get fastDoneLabel;

  /// No description provided for @fastIdle.
  ///
  /// In en, this message translates to:
  /// **'Start it after your last meal'**
  String get fastIdle;

  /// No description provided for @fastLast.
  ///
  /// In en, this message translates to:
  /// **'Last fast: {time}'**
  String fastLast(String time);

  /// No description provided for @fastStreak.
  ///
  /// In en, this message translates to:
  /// **'{n} in a row'**
  String fastStreak(int n);

  /// No description provided for @fastReached.
  ///
  /// In en, this message translates to:
  /// **'{time} past your goal'**
  String fastReached(String time);

  /// No description provided for @fastEndsAt.
  ///
  /// In en, this message translates to:
  /// **'Ends at {time}'**
  String fastEndsAt(String time);

  /// No description provided for @fastSince.
  ///
  /// In en, this message translates to:
  /// **'Since {time}'**
  String fastSince(String time);

  /// No description provided for @fastStartedAt.
  ///
  /// In en, this message translates to:
  /// **'When did you start fasting?'**
  String get fastStartedAt;

  /// No description provided for @fastStart.
  ///
  /// In en, this message translates to:
  /// **'Start fast'**
  String get fastStart;

  /// No description provided for @fastEnd.
  ///
  /// In en, this message translates to:
  /// **'End fast'**
  String get fastEnd;

  /// No description provided for @fastCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel this fast'**
  String get fastCancel;

  /// No description provided for @fastThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get fastThisWeek;

  /// No description provided for @fastCount.
  ///
  /// In en, this message translates to:
  /// **'Fasts'**
  String get fastCount;

  /// No description provided for @fastReachedCount.
  ///
  /// In en, this message translates to:
  /// **'Reached'**
  String get fastReachedCount;

  /// No description provided for @fastAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get fastAverage;

  /// No description provided for @fastHistory.
  ///
  /// In en, this message translates to:
  /// **'Recent fasts'**
  String get fastHistory;

  /// No description provided for @notifFastLiveChannel.
  ///
  /// In en, this message translates to:
  /// **'Fasting in progress'**
  String get notifFastLiveChannel;

  /// No description provided for @notifFastLiveChannelWhy.
  ///
  /// In en, this message translates to:
  /// **'A quiet countdown while you fast.'**
  String get notifFastLiveChannelWhy;

  /// No description provided for @notifRecoveryChannel.
  ///
  /// In en, this message translates to:
  /// **'Recovery timer'**
  String get notifRecoveryChannel;

  /// No description provided for @notifRecoveryChannelWhy.
  ///
  /// In en, this message translates to:
  /// **'Tells you when a sauna or cold plunge phase is over'**
  String get notifRecoveryChannelWhy;

  /// No description provided for @notifRecoveryLiveChannel.
  ///
  /// In en, this message translates to:
  /// **'Recovery in progress'**
  String get notifRecoveryLiveChannel;

  /// No description provided for @notifRecoveryLiveChannelWhy.
  ///
  /// In en, this message translates to:
  /// **'Shows the running sauna or cold plunge timer.'**
  String get notifRecoveryLiveChannelWhy;

  /// No description provided for @notifRecoveryGoalAt.
  ///
  /// In en, this message translates to:
  /// **'Goal at {time}'**
  String notifRecoveryGoalAt(String time);

  /// No description provided for @notifRecoveryGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get notifRecoveryGoal;

  /// No description provided for @notifRecoveryPhaseNow.
  ///
  /// In en, this message translates to:
  /// **'{done} over · {next} now'**
  String notifRecoveryPhaseNow(String done, String next);

  /// No description provided for @notifFastChannel.
  ///
  /// In en, this message translates to:
  /// **'Fasting'**
  String get notifFastChannel;

  /// No description provided for @notifFastChannelWhy.
  ///
  /// In en, this message translates to:
  /// **'Tells you when your fast is done.'**
  String get notifFastChannelWhy;

  /// No description provided for @notifFastLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Fasting'**
  String get notifFastLiveTitle;

  /// No description provided for @notifFastLiveBody.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String notifFastLiveBody(String time);

  /// No description provided for @notifFastDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Fast done'**
  String get notifFastDoneTitle;

  /// No description provided for @notifFastDoneBody.
  ///
  /// In en, this message translates to:
  /// **'{n} hours done. You can eat again.'**
  String notifFastDoneBody(int n);

  /// No description provided for @newExerciseHint.
  ///
  /// In en, this message translates to:
  /// **'Only the name is required'**
  String get newExerciseHint;

  /// No description provided for @perfSetting.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get perfSetting;

  /// No description provided for @perfSheetHint.
  ///
  /// In en, this message translates to:
  /// **'Nicer looks or less battery use'**
  String get perfSheetHint;

  /// No description provided for @perfLite.
  ///
  /// In en, this message translates to:
  /// **'Saver'**
  String get perfLite;

  /// No description provided for @perfLiteHint.
  ///
  /// In en, this message translates to:
  /// **'No blur and calmer motion. For phones that struggle.'**
  String get perfLiteHint;

  /// No description provided for @perfBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get perfBalanced;

  /// No description provided for @perfBalancedHint.
  ///
  /// In en, this message translates to:
  /// **'Blur and animations without draining the battery.'**
  String get perfBalancedHint;

  /// No description provided for @perfMax.
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get perfMax;

  /// No description provided for @perfMaxHintNoHz.
  ///
  /// In en, this message translates to:
  /// **'Finer blur everywhere. For high-end phones.'**
  String get perfMaxHintNoHz;

  /// No description provided for @perfCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get perfCustom;

  /// No description provided for @perfTweak.
  ///
  /// In en, this message translates to:
  /// **'Fine-tuning'**
  String get perfTweak;

  /// No description provided for @perfFine.
  ///
  /// In en, this message translates to:
  /// **'Fine blur'**
  String get perfFine;

  /// No description provided for @perfFineHint.
  ///
  /// In en, this message translates to:
  /// **'Softer edges and a sharper backdrop behind sheets'**
  String get perfFineHint;

  /// No description provided for @perfHz.
  ///
  /// In en, this message translates to:
  /// **'Screen at {hz} Hz'**
  String perfHz(int hz);

  /// No description provided for @perfHzHint.
  ///
  /// In en, this message translates to:
  /// **'Everything scrolls smoother, at a little more battery'**
  String get perfHzHint;

  /// No description provided for @lowEndLiteBody.
  ///
  /// In en, this message translates to:
  /// **'Saver mode will run smoother on it. You can change it any time in Settings.'**
  String get lowEndLiteBody;

  /// No description provided for @lowEndLiteOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on Saver'**
  String get lowEndLiteOn;

  /// No description provided for @dayOffHint.
  ///
  /// In en, this message translates to:
  /// **'Keeps your streak, no reminder'**
  String get dayOffHint;

  /// No description provided for @dayOffMark.
  ///
  /// In en, this message translates to:
  /// **'Mark as day off'**
  String get dayOffMark;

  /// No description provided for @dayOffTrained.
  ///
  /// In en, this message translates to:
  /// **'I trained, just didn’t log it'**
  String get dayOffTrained;

  /// No description provided for @dayOffSick.
  ///
  /// In en, this message translates to:
  /// **'Illness'**
  String get dayOffSick;

  /// No description provided for @dayOffTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get dayOffTravel;

  /// No description provided for @dayOffInjury.
  ///
  /// In en, this message translates to:
  /// **'Injury'**
  String get dayOffInjury;

  /// No description provided for @dayOffRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get dayOffRest;

  /// No description provided for @altsTitle.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get altsTitle;

  /// No description provided for @altsHint.
  ///
  /// In en, this message translates to:
  /// **'In case the machine is taken'**
  String get altsHint;

  /// No description provided for @altsPickHint.
  ///
  /// In en, this message translates to:
  /// **'Pick up to {count} for when the machine is taken'**
  String altsPickHint(int count);

  /// No description provided for @placeDumbbells.
  ///
  /// In en, this message translates to:
  /// **'Dumbbells'**
  String get placeDumbbells;

  /// No description provided for @dumbbellsHint.
  ///
  /// In en, this message translates to:
  /// **'The weight of one dumbbell'**
  String get dumbbellsHint;

  /// No description provided for @dumbbellOther.
  ///
  /// In en, this message translates to:
  /// **'Another weight'**
  String get dumbbellOther;

  /// No description provided for @tuneTitle.
  ///
  /// In en, this message translates to:
  /// **'Today’s volume'**
  String get tuneTitle;

  /// No description provided for @tuneHint.
  ///
  /// In en, this message translates to:
  /// **'How did each muscle feel? The sets adjust for next time.'**
  String get tuneHint;

  /// No description provided for @tuneLess.
  ///
  /// In en, this message translates to:
  /// **'Too little'**
  String get tuneLess;

  /// No description provided for @tuneRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get tuneRight;

  /// No description provided for @tuneMore.
  ///
  /// In en, this message translates to:
  /// **'Too much'**
  String get tuneMore;

  /// No description provided for @tuneNext.
  ///
  /// In en, this message translates to:
  /// **'Next time: {sets} of {name}'**
  String tuneNext(String sets, String name);

  /// No description provided for @tuneSame.
  ///
  /// In en, this message translates to:
  /// **'Stays the same next time'**
  String get tuneSame;

  /// No description provided for @tuneSetting.
  ///
  /// In en, this message translates to:
  /// **'Tune sets per muscle'**
  String get tuneSetting;

  /// No description provided for @tuneSettingHint.
  ///
  /// In en, this message translates to:
  /// **'Rate each muscle after a workout'**
  String get tuneSettingHint;

  /// No description provided for @insightLoad.
  ///
  /// In en, this message translates to:
  /// **'{pct} % more sets than your usual week. Watch your recovery.'**
  String insightLoad(int pct);

  /// No description provided for @insightMuscle.
  ///
  /// In en, this message translates to:
  /// **'{muscle}: {days} days untouched.'**
  String insightMuscle(String muscle, int days);

  /// No description provided for @insightPushHeavy.
  ///
  /// In en, this message translates to:
  /// **'You push more than you pull: {a} sets against {b} in four weeks.'**
  String insightPushHeavy(int a, int b);

  /// No description provided for @insightPullHeavy.
  ///
  /// In en, this message translates to:
  /// **'You pull more than you push: {a} sets against {b} in four weeks.'**
  String insightPullHeavy(int a, int b);

  /// No description provided for @insightStronger.
  ///
  /// In en, this message translates to:
  /// **'{name}: {pct} % stronger than last month.'**
  String insightStronger(String name, int pct);

  /// No description provided for @recapPull.
  ///
  /// In en, this message translates to:
  /// **'Keep pulling to see your {month}'**
  String recapPull(String month);

  /// No description provided for @recapRelease.
  ///
  /// In en, this message translates to:
  /// **'Let go'**
  String get recapRelease;

  /// No description provided for @recapHi.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}'**
  String recapHi(String name);

  /// No description provided for @recapReady.
  ///
  /// In en, this message translates to:
  /// **'Shall we see what you did in {month}?'**
  String recapReady(String month);

  /// No description provided for @recapGo.
  ///
  /// In en, this message translates to:
  /// **'Let’s go'**
  String get recapGo;

  /// No description provided for @recapEmpty.
  ///
  /// In en, this message translates to:
  /// **'No workouts in {month} yet. Your first one opens this up.'**
  String recapEmpty(String month);

  /// No description provided for @recapClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get recapClose;

  /// No description provided for @recapShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get recapShare;

  /// No description provided for @recapWorkoutsKicker.
  ///
  /// In en, this message translates to:
  /// **'This month you trained'**
  String get recapWorkoutsKicker;

  /// No description provided for @recapWorkouts.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{workout} other{workouts}}'**
  String recapWorkouts(int n);

  /// No description provided for @recapDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{On one day} other{On {n} different days}}'**
  String recapDays(int n);

  /// No description provided for @recapTimeKicker.
  ///
  /// In en, this message translates to:
  /// **'Time under the bar'**
  String get recapTimeKicker;

  /// No description provided for @recapLongest.
  ///
  /// In en, this message translates to:
  /// **'Longest session: {time}, on {date}'**
  String recapLongest(String time, String date);

  /// No description provided for @recapVolumeKicker.
  ///
  /// In en, this message translates to:
  /// **'You moved'**
  String get recapVolumeKicker;

  /// No description provided for @recapCars.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Like lifting a car} other{Like lifting {count} cars}}'**
  String recapCars(int n, String count);

  /// No description provided for @recapTop.
  ///
  /// In en, this message translates to:
  /// **'Most of it: {name}, {volume}'**
  String recapTop(String name, String volume);

  /// No description provided for @recapMuscleKicker.
  ///
  /// In en, this message translates to:
  /// **'Muscle of the month'**
  String get recapMuscleKicker;

  /// No description provided for @recapRecordsKicker.
  ///
  /// In en, this message translates to:
  /// **'New records'**
  String get recapRecordsKicker;

  /// No description provided for @recapNoRecords.
  ///
  /// In en, this message translates to:
  /// **'No records this time, but {n, plural, one{1 set} other{{n} sets}} went in the bank.'**
  String recapNoRecords(int n);

  /// No description provided for @recapHabitKicker.
  ///
  /// In en, this message translates to:
  /// **'Your moment'**
  String get recapHabitKicker;

  /// No description provided for @recapHabitStart.
  ///
  /// In en, this message translates to:
  /// **'You usually start at {time}'**
  String recapHabitStart(String time);

  /// No description provided for @recapShareKicker.
  ///
  /// In en, this message translates to:
  /// **'Your month, ready to share'**
  String get recapShareKicker;

  /// No description provided for @recapTickWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get recapTickWorkouts;

  /// No description provided for @recapTickTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get recapTickTime;

  /// No description provided for @recapTickVolume.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get recapTickVolume;

  /// No description provided for @recapTickRecords.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get recapTickRecords;

  /// No description provided for @recapAvg.
  ///
  /// In en, this message translates to:
  /// **'{n} min per workout on average'**
  String recapAvg(int n);

  /// No description provided for @recapLiftKicker.
  ///
  /// In en, this message translates to:
  /// **'Exercise of the month'**
  String get recapLiftKicker;

  /// No description provided for @recapBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get recapBest;

  /// No description provided for @recapTimes.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get recapTimes;

  /// No description provided for @recapAvgLabel.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get recapAvgLabel;

  /// No description provided for @recapCalendarLine.
  ///
  /// In en, this message translates to:
  /// **'{workouts, plural, one{1 workout} other{{workouts} workouts}} on {days, plural, one{1 day} other{{days} days}}'**
  String recapCalendarLine(int workouts, int days);

  /// No description provided for @recapFavLabel.
  ///
  /// In en, this message translates to:
  /// **'Your day'**
  String get recapFavLabel;

  /// No description provided for @recapTickSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get recapTickSteps;

  /// No description provided for @recapTickFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get recapTickFood;

  /// No description provided for @recapCardioKicker.
  ///
  /// In en, this message translates to:
  /// **'Cardio'**
  String get recapCardioKicker;

  /// No description provided for @recapCardioTime.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min across {n, plural, =1{one workout} other{{n} workouts}}'**
  String recapCardioTime(int minutes, int n);

  /// No description provided for @recapCardioCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One cardio workout} other{{n} cardio workouts}}'**
  String recapCardioCount(int n);

  /// No description provided for @recapCardioTop.
  ///
  /// In en, this message translates to:
  /// **'Your go-to: {name}'**
  String recapCardioTop(String name);

  /// No description provided for @recapStepsKicker.
  ///
  /// In en, this message translates to:
  /// **'You walked'**
  String get recapStepsKicker;

  /// No description provided for @recapStepsWord.
  ///
  /// In en, this message translates to:
  /// **'steps'**
  String get recapStepsWord;

  /// No description provided for @recapStepsAvg.
  ///
  /// In en, this message translates to:
  /// **'{value} a day on average'**
  String recapStepsAvg(String value);

  /// No description provided for @recapStepsBest.
  ///
  /// In en, this message translates to:
  /// **'Best day: {value}, {date}'**
  String recapStepsBest(String value, String date);

  /// No description provided for @recapFoodKicker.
  ///
  /// In en, this message translates to:
  /// **'On your plate'**
  String get recapFoodKicker;

  /// No description provided for @recapLiftRest.
  ///
  /// In en, this message translates to:
  /// **'Right behind it'**
  String get recapLiftRest;

  /// No description provided for @recapSameAs.
  ///
  /// In en, this message translates to:
  /// **'Same as in {month}'**
  String recapSameAs(String month);

  /// No description provided for @recapMoreThan.
  ///
  /// In en, this message translates to:
  /// **'{value} more than in {month}'**
  String recapMoreThan(String value, String month);

  /// No description provided for @recapLessThan.
  ///
  /// In en, this message translates to:
  /// **'{value} less than in {month}'**
  String recapLessThan(String value, String month);

  /// No description provided for @recapTickSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get recapTickSleep;

  /// No description provided for @recapSleepKicker.
  ///
  /// In en, this message translates to:
  /// **'You slept'**
  String get recapSleepKicker;

  /// No description provided for @recapSleepAvg.
  ///
  /// In en, this message translates to:
  /// **'a night on average'**
  String get recapSleepAvg;

  /// No description provided for @recapSleepBest.
  ///
  /// In en, this message translates to:
  /// **'Best night: {value}, {date}'**
  String recapSleepBest(String value, String date);

  /// No description provided for @recapCardSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get recapCardSummary;

  /// No description provided for @recapCardCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get recapCardCalendar;

  /// No description provided for @recapCardLift.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get recapCardLift;

  /// No description provided for @recapPeakKicker.
  ///
  /// In en, this message translates to:
  /// **'Your toughest session'**
  String get recapPeakKicker;

  /// No description provided for @recapTickPeak.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get recapTickPeak;

  /// No description provided for @recapFreshKicker.
  ///
  /// In en, this message translates to:
  /// **'First time this month'**
  String get recapFreshKicker;

  /// No description provided for @recapFresh.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{new exercise} other{new exercises}}'**
  String recapFresh(int n);

  /// No description provided for @recapTickFresh.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get recapTickFresh;

  /// No description provided for @recapYearWorkoutsKicker.
  ///
  /// In en, this message translates to:
  /// **'This year you trained'**
  String get recapYearWorkoutsKicker;

  /// No description provided for @recapYearMuscleKicker.
  ///
  /// In en, this message translates to:
  /// **'Muscle of the year'**
  String get recapYearMuscleKicker;

  /// No description provided for @recapYearShareKicker.
  ///
  /// In en, this message translates to:
  /// **'Your year, ready to share'**
  String get recapYearShareKicker;

  /// No description provided for @recapYearLiftKicker.
  ///
  /// In en, this message translates to:
  /// **'Exercise of the year'**
  String get recapYearLiftKicker;

  /// No description provided for @recapYearFreshKicker.
  ///
  /// In en, this message translates to:
  /// **'First time this year'**
  String get recapYearFreshKicker;

  /// No description provided for @recapYearFoodStarKicker.
  ///
  /// In en, this message translates to:
  /// **'Your food of the year'**
  String get recapYearFoodStarKicker;

  /// No description provided for @recapBestMonth.
  ///
  /// In en, this message translates to:
  /// **'Best month: {month}, with {n, plural, =1{1 workout} other{{n} workouts}}'**
  String recapBestMonth(String month, int n);

  /// No description provided for @recapStreak.
  ///
  /// In en, this message translates to:
  /// **'{n} days in a row, your longest streak'**
  String recapStreak(int n);

  /// No description provided for @recapYearAgo.
  ///
  /// In en, this message translates to:
  /// **'A year ago: {n, plural, =1{1 workout} other{{n} workouts}}'**
  String recapYearAgo(int n);

  /// No description provided for @recapForgot.
  ///
  /// In en, this message translates to:
  /// **'Left out this month: {muscle}'**
  String recapForgot(String muscle);

  /// No description provided for @recapFoodProtein.
  ///
  /// In en, this message translates to:
  /// **'protein a day · goal {goal} g'**
  String recapFoodProtein(int goal);

  /// No description provided for @recapFoodStarDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{On your plate 1 day} other{On your plate {n} days}}'**
  String recapFoodStarDays(int n);

  /// No description provided for @recapFoodProteinLabel.
  ///
  /// In en, this message translates to:
  /// **'Protein · g/day'**
  String get recapFoodProteinLabel;

  /// No description provided for @recapFoodGoalDays.
  ///
  /// In en, this message translates to:
  /// **'Goal met'**
  String get recapFoodGoalDays;

  /// No description provided for @recapFoodWaterLabel.
  ///
  /// In en, this message translates to:
  /// **'Water/day'**
  String get recapFoodWaterLabel;

  /// No description provided for @recapFoodTimes.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day} other{{n} days}}'**
  String recapFoodTimes(int n);

  /// No description provided for @recapFoodStarKicker.
  ///
  /// In en, this message translates to:
  /// **'Your food of the month'**
  String get recapFoodStarKicker;

  /// No description provided for @notifSoundSetting.
  ///
  /// In en, this message translates to:
  /// **'Notification sounds'**
  String get notifSoundSetting;

  /// No description provided for @notifSoundHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a sound for each reminder. From phone uses your own sounds.'**
  String get notifSoundHint;

  /// No description provided for @notifSoundTrain.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get notifSoundTrain;

  /// No description provided for @notifSoundOther.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get notifSoundOther;

  /// No description provided for @notifSoundNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get notifSoundNormal;

  /// No description provided for @notifSoundPhone.
  ///
  /// In en, this message translates to:
  /// **'From phone'**
  String get notifSoundPhone;

  /// No description provided for @notifSoundSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get notifSoundSilent;

  /// No description provided for @notifSoundPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Tap one to hear it. It saves right away.'**
  String get notifSoundPhoneHint;

  /// No description provided for @notifSoundMore.
  ///
  /// In en, this message translates to:
  /// **'Another file…'**
  String get notifSoundMore;

  /// No description provided for @notifSoundChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get notifSoundChange;

  /// No description provided for @workoutNoteAdd.
  ///
  /// In en, this message translates to:
  /// **'Pinned note: seat, grip, machine…'**
  String get workoutNoteAdd;

  /// No description provided for @autoProgressSetting.
  ///
  /// In en, this message translates to:
  /// **'Auto progression'**
  String get autoProgressSetting;

  /// No description provided for @autoProgressRowHint.
  ///
  /// In en, this message translates to:
  /// **'Suggests your next weight'**
  String get autoProgressRowHint;

  /// No description provided for @autoProgressOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get autoProgressOff;

  /// No description provided for @autoProgressWeight.
  ///
  /// In en, this message translates to:
  /// **'Add weight'**
  String get autoProgressWeight;

  /// No description provided for @autoProgressReps.
  ///
  /// In en, this message translates to:
  /// **'Add reps'**
  String get autoProgressReps;

  /// No description provided for @autoProgressHint.
  ///
  /// In en, this message translates to:
  /// **'Add weight: heavier once you hit every rep. Add reps: up to 12 first, then heavier from 8.'**
  String get autoProgressHint;

  /// No description provided for @noteFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get noteFolders;

  /// No description provided for @foodArchivedToast.
  ///
  /// In en, this message translates to:
  /// **'Food archived'**
  String get foodArchivedToast;

  /// No description provided for @planArchivedToast.
  ///
  /// In en, this message translates to:
  /// **'Plan archived'**
  String get planArchivedToast;

  /// No description provided for @voiceSetting.
  ///
  /// In en, this message translates to:
  /// **'Workout voice'**
  String get voiceSetting;

  /// No description provided for @voiceSettingHint.
  ///
  /// In en, this message translates to:
  /// **'Says your next set out loud'**
  String get voiceSettingHint;

  /// No description provided for @voiceRest.
  ///
  /// In en, this message translates to:
  /// **'Rest {time}.'**
  String voiceRest(String time);

  /// No description provided for @voiceNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {name}, {load}.'**
  String voiceNext(String name, String load);

  /// No description provided for @voiceLoad.
  ///
  /// In en, this message translates to:
  /// **'{reps, plural, one{1 rep} other{{reps} reps}} at {weight}'**
  String voiceLoad(int reps, String weight);

  /// No description provided for @voiceReps.
  ///
  /// In en, this message translates to:
  /// **'{reps, plural, one{1 rep} other{{reps} reps}}'**
  String voiceReps(int reps);

  /// No description provided for @voiceGo.
  ///
  /// In en, this message translates to:
  /// **'Let\'s go!'**
  String get voiceGo;

  /// No description provided for @deloadSetting.
  ///
  /// In en, this message translates to:
  /// **'Deload week'**
  String get deloadSetting;

  /// No description provided for @deloadOff.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get deloadOff;

  /// No description provided for @deloadEvery.
  ///
  /// In en, this message translates to:
  /// **'Every {weeks} weeks'**
  String deloadEvery(int weeks);

  /// No description provided for @deloadHint.
  ///
  /// In en, this message translates to:
  /// **'One easier week: half the sets, 10 % less weight. It doesn’t count for progression.'**
  String get deloadHint;

  /// No description provided for @deloadRowHint.
  ///
  /// In en, this message translates to:
  /// **'An easy week every few weeks'**
  String get deloadRowHint;

  /// No description provided for @deloadNow.
  ///
  /// In en, this message translates to:
  /// **'Deload week'**
  String get deloadNow;

  /// No description provided for @deloadIn.
  ///
  /// In en, this message translates to:
  /// **'{weeks, plural, =0{This week} =1{Next week} other{In {weeks} weeks}}'**
  String deloadIn(int weeks);

  /// No description provided for @deloadSkip.
  ///
  /// In en, this message translates to:
  /// **'Train as usual'**
  String get deloadSkip;

  /// No description provided for @voiceSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'How the voice works'**
  String get voiceSheetTitle;

  /// No description provided for @voicePointRest.
  ///
  /// In en, this message translates to:
  /// **'Says the rest time and what comes next'**
  String get voicePointRest;

  /// No description provided for @voicePointCount.
  ///
  /// In en, this message translates to:
  /// **'Counts 3, 2, 1 at the end of the rest'**
  String get voicePointCount;

  /// No description provided for @voicePointPhone.
  ///
  /// In en, this message translates to:
  /// **'Plays over your music'**
  String get voicePointPhone;

  /// No description provided for @voiceTry.
  ///
  /// In en, this message translates to:
  /// **'Try the voice'**
  String get voiceTry;

  /// No description provided for @voiceNoEngine.
  ///
  /// In en, this message translates to:
  /// **'Your phone has no voice engine turned on.'**
  String get voiceNoEngine;

  /// No description provided for @voiceNoLang.
  ///
  /// In en, this message translates to:
  /// **'Your language’s voice is missing. Download it in your phone’s voice settings.'**
  String get voiceNoLang;

  /// No description provided for @voiceOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Voice settings'**
  String get voiceOpenSettings;

  /// No description provided for @voiceMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String voiceMinutes(int count);

  /// No description provided for @voiceSeconds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 second} other{{count} seconds}}'**
  String voiceSeconds(int count);

  /// No description provided for @voiceAnd.
  ///
  /// In en, this message translates to:
  /// **'and'**
  String get voiceAnd;

  /// No description provided for @repRecordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Best weight by reps'**
  String get repRecordsTitle;

  /// No description provided for @lightSession.
  ///
  /// In en, this message translates to:
  /// **'Light session'**
  String get lightSession;

  /// No description provided for @lightSessionNote.
  ///
  /// In en, this message translates to:
  /// **'Doesn’t count for progression'**
  String get lightSessionNote;

  /// No description provided for @lightSessionOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get lightSessionOff;

  /// No description provided for @repsLeftCol.
  ///
  /// In en, this message translates to:
  /// **'REPS L'**
  String get repsLeftCol;

  /// No description provided for @repsRightCol.
  ///
  /// In en, this message translates to:
  /// **'REPS R'**
  String get repsRightCol;

  /// No description provided for @repsLeftTitle.
  ///
  /// In en, this message translates to:
  /// **'LEFT REPS'**
  String get repsLeftTitle;

  /// No description provided for @repsRightTitle.
  ///
  /// In en, this message translates to:
  /// **'RIGHT REPS'**
  String get repsRightTitle;

  /// No description provided for @sidesReps.
  ///
  /// In en, this message translates to:
  /// **'L{l} R{r}'**
  String sidesReps(int l, int r);

  /// No description provided for @progSchemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Weight progression'**
  String get progSchemeTitle;

  /// No description provided for @groupMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move group up'**
  String get groupMoveUp;

  /// No description provided for @groupMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move group down'**
  String get groupMoveDown;

  /// No description provided for @mealAiRow.
  ///
  /// In en, this message translates to:
  /// **'Ask an AI'**
  String get mealAiRow;

  /// No description provided for @mealAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Meals with AI'**
  String get mealAiTitle;

  /// No description provided for @mealAiStepAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get mealAiStepAsk;

  /// No description provided for @mealAiStepPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get mealAiStepPaste;

  /// No description provided for @mealAiWholeDay.
  ///
  /// In en, this message translates to:
  /// **'Whole day'**
  String get mealAiWholeDay;

  /// No description provided for @mealAiTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get mealAiTarget;

  /// No description provided for @mealAiLeft.
  ///
  /// In en, this message translates to:
  /// **'You have {kcal} and {protein} g of protein left today'**
  String mealAiLeft(String kcal, int protein);

  /// No description provided for @mealAiStyle.
  ///
  /// In en, this message translates to:
  /// **'Your taste'**
  String get mealAiStyle;

  /// No description provided for @mealAiTagProtein.
  ///
  /// In en, this message translates to:
  /// **'High protein'**
  String get mealAiTagProtein;

  /// No description provided for @mealAiTagVeggie.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get mealAiTagVeggie;

  /// No description provided for @mealAiTagVegan.
  ///
  /// In en, this message translates to:
  /// **'Vegan'**
  String get mealAiTagVegan;

  /// No description provided for @mealAiTagNoGluten.
  ///
  /// In en, this message translates to:
  /// **'Gluten free'**
  String get mealAiTagNoGluten;

  /// No description provided for @mealAiTagNoLactose.
  ///
  /// In en, this message translates to:
  /// **'Lactose free'**
  String get mealAiTagNoLactose;

  /// No description provided for @mealAiTagQuick.
  ///
  /// In en, this message translates to:
  /// **'Quick'**
  String get mealAiTagQuick;

  /// No description provided for @mealAiTagNoCook.
  ///
  /// In en, this message translates to:
  /// **'No cooking'**
  String get mealAiTagNoCook;

  /// No description provided for @mealAiTagCheap.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get mealAiTagCheap;

  /// No description provided for @mealAiNotesHint.
  ///
  /// In en, this message translates to:
  /// **'I have at home… I don’t like… allergies…'**
  String get mealAiNotesHint;

  /// No description provided for @mealAiOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get mealAiOptions;

  /// No description provided for @mealAiCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy request'**
  String get mealAiCopy;

  /// No description provided for @mealAiCopied.
  ///
  /// In en, this message translates to:
  /// **'Request copied'**
  String get mealAiCopied;

  /// No description provided for @mealAiCopiedHint.
  ///
  /// In en, this message translates to:
  /// **'Paste it into your AI and come back here with the answer'**
  String get mealAiCopiedHint;

  /// No description provided for @mealAiShowText.
  ///
  /// In en, this message translates to:
  /// **'See the request'**
  String get mealAiShowText;

  /// No description provided for @mealAiHideText.
  ///
  /// In en, this message translates to:
  /// **'Hide the request'**
  String get mealAiHideText;

  /// No description provided for @mealAiPasteHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the AI’s answer here'**
  String get mealAiPasteHint;

  /// No description provided for @mealAiReview.
  ///
  /// In en, this message translates to:
  /// **'Review answer'**
  String get mealAiReview;

  /// No description provided for @mealAiUnreadable.
  ///
  /// In en, this message translates to:
  /// **'I couldn’t find any food in that text'**
  String get mealAiUnreadable;

  /// No description provided for @mealAiUnreadableHint.
  ///
  /// In en, this message translates to:
  /// **'Ask the AI for only the JSON, in one code block.'**
  String get mealAiUnreadableHint;

  /// No description provided for @mealAiCopyFix.
  ///
  /// In en, this message translates to:
  /// **'Copy that sentence'**
  String get mealAiCopyFix;

  /// No description provided for @mealAiOption.
  ///
  /// In en, this message translates to:
  /// **'Option {n}'**
  String mealAiOption(int n);

  /// No description provided for @mealAiAddTo.
  ///
  /// In en, this message translates to:
  /// **'Add to {meal}'**
  String mealAiAddTo(String meal);

  /// No description provided for @mealAiAddDay.
  ///
  /// In en, this message translates to:
  /// **'Add to today'**
  String get mealAiAddDay;

  /// No description provided for @mealAiAddPick.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get mealAiAddPick;

  /// No description provided for @mealAiAdded.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 food added} other{{n} foods added}}'**
  String mealAiAdded(int n);

  /// No description provided for @mealAiSaveRecipe.
  ///
  /// In en, this message translates to:
  /// **'Save as a recipe'**
  String get mealAiSaveRecipe;

  /// No description provided for @mealAiSavePlan.
  ///
  /// In en, this message translates to:
  /// **'Save as a plan'**
  String get mealAiSavePlan;

  /// No description provided for @mealAiRecipeSaved.
  ///
  /// In en, this message translates to:
  /// **'Recipe saved'**
  String get mealAiRecipeSaved;

  /// No description provided for @mealAiPlanSaved.
  ///
  /// In en, this message translates to:
  /// **'Plan saved'**
  String get mealAiPlanSaved;

  /// No description provided for @mealAiFlagEstimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated by the AI'**
  String get mealAiFlagEstimated;

  /// No description provided for @mealAiFlagAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Calories fixed to match the macros'**
  String get mealAiFlagAdjusted;

  /// No description provided for @mealAiFlagDoubtful.
  ///
  /// In en, this message translates to:
  /// **'Doesn’t add up, check it'**
  String get mealAiFlagDoubtful;

  /// No description provided for @mealAiFlagNoValues.
  ///
  /// In en, this message translates to:
  /// **'No nutrition values'**
  String get mealAiFlagNoValues;

  /// No description provided for @mealAiFlagNoAmount.
  ///
  /// In en, this message translates to:
  /// **'No amount given'**
  String get mealAiFlagNoAmount;

  /// No description provided for @mealAiTruncated.
  ///
  /// In en, this message translates to:
  /// **'The answer looks cut off. I kept the complete foods.'**
  String get mealAiTruncated;

  /// No description provided for @mealAiAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get mealAiAmount;

  /// No description provided for @mealAiTargetLine.
  ///
  /// In en, this message translates to:
  /// **'Target {kcal}'**
  String mealAiTargetLine(String kcal);

  /// No description provided for @mealAiNothingChosen.
  ///
  /// In en, this message translates to:
  /// **'Turn on at least one food'**
  String get mealAiNothingChosen;

  /// No description provided for @cholesterolLabel.
  ///
  /// In en, this message translates to:
  /// **'Cholesterol'**
  String get cholesterolLabel;

  /// No description provided for @mealAiFlagMatched.
  ///
  /// In en, this message translates to:
  /// **'Same as a food you saved'**
  String get mealAiFlagMatched;

  /// No description provided for @mealAiNotSame.
  ///
  /// In en, this message translates to:
  /// **'Not the same'**
  String get mealAiNotSame;

  /// No description provided for @homeOrderRow.
  ///
  /// In en, this message translates to:
  /// **'Order of sections'**
  String get homeOrderRow;

  /// No description provided for @homeOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Hold and drag'**
  String get homeOrderHint;

  /// No description provided for @equipNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get equipNew;

  /// No description provided for @equipNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New equipment'**
  String get equipNewTitle;

  /// No description provided for @equipNewHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Weight belt'**
  String get equipNewHint;

  /// No description provided for @homeOrderWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Week checks'**
  String get homeOrderWeekdays;

  /// No description provided for @repsMaxTitle.
  ///
  /// In en, this message translates to:
  /// **'Reps up to'**
  String get repsMaxTitle;

  /// No description provided for @repsRangeHint.
  ///
  /// In en, this message translates to:
  /// **'Long press the reps to set a range like 8-12.'**
  String get repsRangeHint;

  /// No description provided for @repsRangeClear.
  ///
  /// In en, this message translates to:
  /// **'Remove range'**
  String get repsRangeClear;

  /// No description provided for @noteLinkAdd.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get noteLinkAdd;

  /// No description provided for @noteLinkEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit link'**
  String get noteLinkEdit;

  /// No description provided for @noteLinkNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get noteLinkNameHint;

  /// No description provided for @noteLinkUrlHint.
  ///
  /// In en, this message translates to:
  /// **'Web address'**
  String get noteLinkUrlHint;

  /// No description provided for @noteLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'That address doesn’t look right'**
  String get noteLinkInvalid;

  /// No description provided for @changeRest.
  ///
  /// In en, this message translates to:
  /// **'Rest between exercises'**
  String get changeRest;

  /// No description provided for @sideRest.
  ///
  /// In en, this message translates to:
  /// **'Rest between sides'**
  String get sideRest;

  /// No description provided for @gfxCompat.
  ///
  /// In en, this message translates to:
  /// **'Compatible graphics'**
  String get gfxCompat;

  /// No description provided for @gfxCompatHint.
  ///
  /// In en, this message translates to:
  /// **'For phones where letters look broken'**
  String get gfxCompatHint;

  /// No description provided for @gfxRestartTitle.
  ///
  /// In en, this message translates to:
  /// **'Restart GymMane?'**
  String get gfxRestartTitle;

  /// No description provided for @gfxRestartBody.
  ///
  /// In en, this message translates to:
  /// **'It closes and opens again to change how it draws the screen. Nothing you saved is lost.'**
  String get gfxRestartBody;

  /// No description provided for @gfxRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get gfxRestart;

  /// No description provided for @webSynced.
  ///
  /// In en, this message translates to:
  /// **'Updated with changes from another device'**
  String get webSynced;

  /// No description provided for @webSyncedPhone.
  ///
  /// In en, this message translates to:
  /// **'Your phone’s changes are in'**
  String get webSyncedPhone;

  /// No description provided for @webOwnServer.
  ///
  /// In en, this message translates to:
  /// **'Your server, your rules'**
  String get webOwnServer;

  /// No description provided for @webOwnServerWhy.
  ///
  /// In en, this message translates to:
  /// **'No accounts and no third-party cloud. Your data lives where you run it.'**
  String get webOwnServerWhy;

  /// No description provided for @webServerSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved on your server'**
  String get webServerSaved;

  /// No description provided for @webServerOffline.
  ///
  /// In en, this message translates to:
  /// **'Can’t reach your server'**
  String get webServerOffline;

  /// No description provided for @webServerLocal.
  ///
  /// In en, this message translates to:
  /// **'Saved in this browser'**
  String get webServerLocal;

  /// No description provided for @webServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Your server'**
  String get webServerTitle;

  /// No description provided for @webPhoneLast.
  ///
  /// In en, this message translates to:
  /// **'Last copy from your phone: {date}'**
  String webPhoneLast(String date);

  /// No description provided for @webPhoneNone.
  ///
  /// In en, this message translates to:
  /// **'No copy from your phone yet'**
  String get webPhoneNone;

  /// No description provided for @webPhoneScan.
  ///
  /// In en, this message translates to:
  /// **'Get from phone'**
  String get webPhoneScan;

  /// No description provided for @webPhoneExport.
  ///
  /// In en, this message translates to:
  /// **'Send to phone'**
  String get webPhoneExport;

  /// No description provided for @webPhoneExportDone.
  ///
  /// In en, this message translates to:
  /// **'Left in the shared folder. Your phone brings it in when it syncs'**
  String get webPhoneExportDone;

  /// No description provided for @webPhoneImported.
  ///
  /// In en, this message translates to:
  /// **'Your phone’s changes are in'**
  String get webPhoneImported;

  /// No description provided for @webPhoneNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing new from your phone'**
  String get webPhoneNothing;

  /// No description provided for @webPhoneHow.
  ///
  /// In en, this message translates to:
  /// **'Turn on automatic backups on your phone into a folder you sync with Syncthing. The server and the phone bring in each other’s changes on their own, and merging never deletes anything.'**
  String get webPhoneHow;

  /// No description provided for @webPhoneGuide.
  ///
  /// In en, this message translates to:
  /// **'How to set it up'**
  String get webPhoneGuide;

  /// No description provided for @webSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get webSignOut;

  /// No description provided for @wearSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get wearSyncTitle;

  /// No description provided for @wearSyncNever.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get wearSyncNever;

  /// No description provided for @wearSyncLast.
  ///
  /// In en, this message translates to:
  /// **'Synced {when}'**
  String wearSyncLast(String when);

  /// No description provided for @wearSyncWaiting.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 workout waiting to go to the phone} other{{n} workouts waiting to go to the phone}}'**
  String wearSyncWaiting(int n);

  /// No description provided for @wearSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get wearSyncNow;

  /// No description provided for @wearSyncHow.
  ///
  /// In en, this message translates to:
  /// **'On your phone, turn on Settings › Wear OS watch and open GymMane on both.'**
  String get wearSyncHow;

  /// No description provided for @routinesOrder.
  ///
  /// In en, this message translates to:
  /// **'Reorder workouts'**
  String get routinesOrder;

  /// No description provided for @routinesOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to change the order they show in.'**
  String get routinesOrderHint;

  /// No description provided for @webPhoneOff.
  ///
  /// In en, this message translates to:
  /// **'Phone sync is off on this server'**
  String get webPhoneOff;

  /// No description provided for @autoBackupSync.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get autoBackupSync;

  /// No description provided for @autoBackupMerged.
  ///
  /// In en, this message translates to:
  /// **'Changes from your other devices are in'**
  String get autoBackupMerged;

  /// No description provided for @autoBackupShareHint.
  ///
  /// In en, this message translates to:
  /// **'Share this folder with Syncthing to keep your devices in sync.'**
  String get autoBackupShareHint;

  /// No description provided for @autoBackupKeepSync.
  ///
  /// In en, this message translates to:
  /// **'Keep devices in sync'**
  String get autoBackupKeepSync;

  /// No description provided for @autoBackupKeepSyncHint.
  ///
  /// In en, this message translates to:
  /// **'Saves after each change'**
  String get autoBackupKeepSyncHint;

  /// No description provided for @webPhoneFolder.
  ///
  /// In en, this message translates to:
  /// **'Shared folder'**
  String get webPhoneFolder;

  /// No description provided for @webPhoneFolderHow.
  ///
  /// In en, this message translates to:
  /// **'Chosen when you install the server. To change it, set GYMMANE_SYNC in the server’s .env file and restart it.'**
  String get webPhoneFolderHow;

  /// No description provided for @webPhoneOffHow.
  ///
  /// In en, this message translates to:
  /// **'To turn it on, remove GYMMANE_SYNC=off from the server’s .env file and restart it.'**
  String get webPhoneOffHow;

  /// No description provided for @webPhoneDevices.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No phone has synced yet} =1{1 phone synced} other{{n} phones synced}}'**
  String webPhoneDevices(int n);

  /// No description provided for @webPhoneError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read the folder: {error}'**
  String webPhoneError(String error);

  /// No description provided for @foodAiRow.
  ///
  /// In en, this message translates to:
  /// **'Fill in with an AI'**
  String get foodAiRow;

  /// No description provided for @foodAiRowHint.
  ///
  /// In en, this message translates to:
  /// **'From a label, a screenshot or a link'**
  String get foodAiRowHint;

  /// No description provided for @foodAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Food with AI'**
  String get foodAiTitle;

  /// No description provided for @foodAiHow.
  ///
  /// In en, this message translates to:
  /// **'Copy the request into any AI with a photo of the label, then paste its answer here.'**
  String get foodAiHow;

  /// No description provided for @foodAiCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the values before saving.'**
  String get foodAiCheck;

  /// No description provided for @foodAiFill.
  ///
  /// In en, this message translates to:
  /// **'Fill in the food'**
  String get foodAiFill;

  /// No description provided for @foodAiFilled.
  ///
  /// In en, this message translates to:
  /// **'Food filled in'**
  String get foodAiFilled;

  /// No description provided for @foodAiFilledHint.
  ///
  /// In en, this message translates to:
  /// **'Check the values before saving'**
  String get foodAiFilledHint;

  /// No description provided for @fastAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a past fast'**
  String get fastAdd;

  /// No description provided for @fastAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a fast'**
  String get fastAddTitle;

  /// No description provided for @fastEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit fast'**
  String get fastEditTitle;

  /// No description provided for @fastStartRow.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get fastStartRow;

  /// No description provided for @fastEndRow.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get fastEndRow;

  /// No description provided for @fastEndedAt.
  ///
  /// In en, this message translates to:
  /// **'When did you end it?'**
  String get fastEndedAt;

  /// No description provided for @fastLasted.
  ///
  /// In en, this message translates to:
  /// **'Lasted {time}'**
  String fastLasted(String time);

  /// No description provided for @fastErrFuture.
  ///
  /// In en, this message translates to:
  /// **'The end can’t be later than now'**
  String get fastErrFuture;

  /// No description provided for @fastErrOrder.
  ///
  /// In en, this message translates to:
  /// **'The end has to come after the start'**
  String get fastErrOrder;

  /// No description provided for @fastErrShort.
  ///
  /// In en, this message translates to:
  /// **'A fast lasts at least 10 minutes'**
  String get fastErrShort;

  /// No description provided for @fastErrOverlap.
  ///
  /// In en, this message translates to:
  /// **'It overlaps another fast'**
  String get fastErrOverlap;

  /// No description provided for @fastSaved.
  ///
  /// In en, this message translates to:
  /// **'Fast saved'**
  String get fastSaved;

  /// No description provided for @fastAdjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get fastAdjust;

  /// No description provided for @keepCounting.
  ///
  /// In en, this message translates to:
  /// **'Keep counting'**
  String get keepCounting;

  /// No description provided for @keepCountingHint.
  ///
  /// In en, this message translates to:
  /// **'Beeps at your time, then keeps counting'**
  String get keepCountingHint;

  /// No description provided for @holdOvertime.
  ///
  /// In en, this message translates to:
  /// **'Extra time'**
  String get holdOvertime;

  /// No description provided for @pairSetting.
  ///
  /// In en, this message translates to:
  /// **'Pair of dumbbells'**
  String get pairSetting;

  /// No description provided for @pairSettingHint.
  ///
  /// In en, this message translates to:
  /// **'Log the weight of one. Volume counts both.'**
  String get pairSettingHint;

  /// No description provided for @helpCommon.
  ///
  /// In en, this message translates to:
  /// **'Common questions'**
  String get helpCommon;

  /// No description provided for @helpQuestions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get helpQuestions;

  /// No description provided for @helpNoResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches that. Try another word'**
  String get helpNoResults;

  /// No description provided for @helpLbQ.
  ///
  /// In en, this message translates to:
  /// **'Can I use lb for just one exercise?'**
  String get helpLbQ;

  /// No description provided for @helpSupersetQ.
  ///
  /// In en, this message translates to:
  /// **'How do I make a superset?'**
  String get helpSupersetQ;

  /// No description provided for @helpSupersetA.
  ///
  /// In en, this message translates to:
  /// **'While you change a workout, tap the link between two exercises to chain them. Tap it again to turn the pair into a jump set, which rests between the two.'**
  String get helpSupersetA;

  /// No description provided for @helpRangeQ.
  ///
  /// In en, this message translates to:
  /// **'How do I set a rep range like 8-12?'**
  String get helpRangeQ;

  /// No description provided for @helpRangeA.
  ///
  /// In en, this message translates to:
  /// **'While you change a workout, long press the reps.'**
  String get helpRangeA;

  /// No description provided for @helpRestQ.
  ///
  /// In en, this message translates to:
  /// **'Can each exercise have its own rest?'**
  String get helpRestQ;

  /// No description provided for @helpRestA.
  ///
  /// In en, this message translates to:
  /// **'Yes: open the exercise › {settings} › {rest}. Your default rest is in Settings › {section}.'**
  String helpRestA(String settings, String rest, String section);

  /// No description provided for @helpSidesQ.
  ///
  /// In en, this message translates to:
  /// **'How do I log left and right separately?'**
  String get helpSidesQ;

  /// No description provided for @helpSidesA.
  ///
  /// In en, this message translates to:
  /// **'Open the exercise › {settings} › {sides}.'**
  String helpSidesA(String settings, String sides);

  /// No description provided for @helpPairQ.
  ///
  /// In en, this message translates to:
  /// **'Dumbbells: do I log one or both?'**
  String get helpPairQ;

  /// No description provided for @helpPairA.
  ///
  /// In en, this message translates to:
  /// **'One. Turn on “{pair}” in the exercise’s settings and the volume counts both.'**
  String helpPairA(String pair);

  /// No description provided for @helpKeepQ.
  ///
  /// In en, this message translates to:
  /// **'Can a timed set keep going past the time?'**
  String get helpKeepQ;

  /// No description provided for @helpKeepA.
  ///
  /// In en, this message translates to:
  /// **'Yes: turn on “{keep}” in the exercise’s settings. It beeps at your time and keeps counting until you go on.'**
  String helpKeepA(String keep);

  /// No description provided for @helpDayOffQ.
  ///
  /// In en, this message translates to:
  /// **'How do I mark a rest, sick or travel day?'**
  String get helpDayOffQ;

  /// No description provided for @helpDayOffA.
  ///
  /// In en, this message translates to:
  /// **'In Progress, tap the three dots, Past workouts, then the day. Your streak and the reminder leave it alone.'**
  String get helpDayOffA;

  /// No description provided for @helpImportQ.
  ///
  /// In en, this message translates to:
  /// **'Can I bring my workouts from Hevy, Strong or another app?'**
  String get helpImportQ;

  /// No description provided for @helpImportA.
  ///
  /// In en, this message translates to:
  /// **'Yes: Settings › {section} › {row}. It also reads FitNotes, Fitbod, JEFIT, StrongLifts, Liftosaur and Lyfta.'**
  String helpImportA(String section, String row);

  /// No description provided for @helpPhoneQ.
  ///
  /// In en, this message translates to:
  /// **'How do I move my data to a new phone?'**
  String get helpPhoneQ;

  /// No description provided for @helpPhoneA.
  ///
  /// In en, this message translates to:
  /// **'Export a copy in Settings › {section} and open it on the new phone with “{import}”.'**
  String helpPhoneA(String section, String import);

  /// No description provided for @helpSlowQ.
  ///
  /// In en, this message translates to:
  /// **'The app feels slow on my phone'**
  String get helpSlowQ;

  /// No description provided for @helpSlowA.
  ///
  /// In en, this message translates to:
  /// **'Settings › {section} › {perf} › {lite}. It turns off blur, the heaviest part.'**
  String helpSlowA(String section, String perf, String lite);

  /// No description provided for @helpStreakQ.
  ///
  /// In en, this message translates to:
  /// **'Why did my streak break?'**
  String get helpStreakQ;

  /// No description provided for @helpStreakA.
  ///
  /// In en, this message translates to:
  /// **'A planned day without a workout breaks it, a rest day of your course doesn’t. Mark a day off under Past workouts, or turn on Settings › {section} › {row} so only your weekly goal counts.'**
  String helpStreakA(String section, String row);

  /// No description provided for @helpPlatesQ.
  ///
  /// In en, this message translates to:
  /// **'How many plates go on the bar?'**
  String get helpPlatesQ;

  /// No description provided for @helpFastQ.
  ///
  /// In en, this message translates to:
  /// **'I forgot to end my fast'**
  String get helpFastQ;

  /// No description provided for @helpFastA.
  ///
  /// In en, this message translates to:
  /// **'End it and tap “{adjust}” on the notice, or tap the fast in the fasting sheet to change its times.'**
  String helpFastA(String adjust);

  /// No description provided for @helpGo.
  ///
  /// In en, this message translates to:
  /// **'Show me'**
  String get helpGo;

  /// No description provided for @helpHomeOrderQ.
  ///
  /// In en, this message translates to:
  /// **'Can I change the order of Home?'**
  String get helpHomeOrderQ;

  /// No description provided for @helpHomeOrderA.
  ///
  /// In en, this message translates to:
  /// **'Yes: Settings › {section} › “{row}”. Hold and drag the sections, or turn off the ones you don’t use.'**
  String helpHomeOrderA(String section, String row);

  /// No description provided for @helpCustomQ.
  ///
  /// In en, this message translates to:
  /// **'Can I create my own exercise?'**
  String get helpCustomQ;

  /// No description provided for @helpCustomA.
  ///
  /// In en, this message translates to:
  /// **'Yes: in Exercises, tap “{button}”. You pick its name, muscles and equipment, and it works like any other.'**
  String helpCustomA(String button);

  /// No description provided for @helpWarmupQ.
  ///
  /// In en, this message translates to:
  /// **'Can the app add warm-up sets for me?'**
  String get helpWarmupQ;

  /// No description provided for @helpPassQ.
  ///
  /// In en, this message translates to:
  /// **'Can I keep my gym membership card in the app?'**
  String get helpPassQ;

  /// No description provided for @helpPassA.
  ///
  /// In en, this message translates to:
  /// **'Yes: “{row}” in Settings › {section}. It shows the barcode or QR code to scan at the door.'**
  String helpPassA(String row, String section);

  /// No description provided for @helpStepsQ.
  ///
  /// In en, this message translates to:
  /// **'Why don’t I see my steps?'**
  String get helpStepsQ;

  /// No description provided for @helpNfcQ.
  ///
  /// In en, this message translates to:
  /// **'Can I start my workout by tapping my phone?'**
  String get helpNfcQ;

  /// No description provided for @helpNfcA.
  ///
  /// In en, this message translates to:
  /// **'Yes, with an NFC sticker: “{row}” in Settings › {section}. Stick it at the gym and tapping it opens today’s workout.'**
  String helpNfcA(String row, String section);

  /// No description provided for @helpCleanQ.
  ///
  /// In en, this message translates to:
  /// **'How do I make the Nutrition screen cleaner?'**
  String get helpCleanQ;

  /// No description provided for @helpCleanA.
  ///
  /// In en, this message translates to:
  /// **'On Nutrition, tap ••• and then “{button}”. Turn off what you don’t track.'**
  String helpCleanA(String button);

  /// No description provided for @wearSyncAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow Bluetooth'**
  String get wearSyncAllow;

  /// No description provided for @wearSyncSearching.
  ///
  /// In en, this message translates to:
  /// **'Looking for the phone…'**
  String get wearSyncSearching;

  /// No description provided for @wearSyncNotFound.
  ///
  /// In en, this message translates to:
  /// **'Phone not found'**
  String get wearSyncNotFound;

  /// No description provided for @wearSyncBluetoothOff.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is off'**
  String get wearSyncBluetoothOff;

  /// No description provided for @watchRow.
  ///
  /// In en, this message translates to:
  /// **'Wear OS watch'**
  String get watchRow;

  /// No description provided for @watchTitle.
  ///
  /// In en, this message translates to:
  /// **'Wear OS watch'**
  String get watchTitle;

  /// No description provided for @watchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your workouts on your wrist, and back on your phone'**
  String get watchSubtitle;

  /// No description provided for @watchPoint1.
  ///
  /// In en, this message translates to:
  /// **'Install GymMane on the watch'**
  String get watchPoint1;

  /// No description provided for @watchPoint1Body.
  ///
  /// In en, this message translates to:
  /// **'It’s the same app as on the phone. Tap to see the install guide.'**
  String get watchPoint1Body;

  /// No description provided for @watchPoint2.
  ///
  /// In en, this message translates to:
  /// **'Open GymMane on both'**
  String get watchPoint2;

  /// No description provided for @watchPoint2Body.
  ///
  /// In en, this message translates to:
  /// **'They sync on their own over Bluetooth.'**
  String get watchPoint2Body;

  /// No description provided for @watchPoint3.
  ///
  /// In en, this message translates to:
  /// **'Train with the watch'**
  String get watchPoint3;

  /// No description provided for @watchPoint3Body.
  ///
  /// In en, this message translates to:
  /// **'It reaches the phone the next time both are open.'**
  String get watchPoint3Body;

  /// No description provided for @watchUse.
  ///
  /// In en, this message translates to:
  /// **'Sync with the watch'**
  String get watchUse;

  /// No description provided for @watchUseHint.
  ///
  /// In en, this message translates to:
  /// **'Only if you have a watch. It asks to use Bluetooth'**
  String get watchUseHint;

  /// No description provided for @watchTurnOnBluetooth.
  ///
  /// In en, this message translates to:
  /// **'Turn on Bluetooth'**
  String get watchTurnOnBluetooth;

  /// No description provided for @watchSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get watchSyncNow;

  /// No description provided for @watchSearching.
  ///
  /// In en, this message translates to:
  /// **'Looking for the watch…'**
  String get watchSearching;

  /// No description provided for @watchSearchingHint.
  ///
  /// In en, this message translates to:
  /// **'Open GymMane on the watch if it isn’t open yet.'**
  String get watchSearchingHint;

  /// No description provided for @watchBluetoothOff.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is off.'**
  String get watchBluetoothOff;

  /// No description provided for @watchNotFound.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find the watch. Open GymMane on it and try again.'**
  String get watchNotFound;

  /// No description provided for @watchNever.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet.'**
  String get watchNever;

  /// No description provided for @watchLast.
  ///
  /// In en, this message translates to:
  /// **'Synced {when}.'**
  String watchLast(String when);

  /// No description provided for @watchLastWith.
  ///
  /// In en, this message translates to:
  /// **'Synced with {name} {when}.'**
  String watchLastWith(String name, String when);

  /// No description provided for @watchTip.
  ///
  /// In en, this message translates to:
  /// **'Not tested on every watch yet.'**
  String get watchTip;

  /// No description provided for @vitaminsTitle.
  ///
  /// In en, this message translates to:
  /// **'Vitamins and minerals'**
  String get vitaminsTitle;

  /// No description provided for @ironLabel.
  ///
  /// In en, this message translates to:
  /// **'Iron'**
  String get ironLabel;

  /// No description provided for @potassiumLabel.
  ///
  /// In en, this message translates to:
  /// **'Potassium'**
  String get potassiumLabel;

  /// No description provided for @vitaminsCoverage.
  ///
  /// In en, this message translates to:
  /// **'Vitamins known for {known} of {total, plural, one{1 food} other{{total} foods}}'**
  String vitaminsCoverage(int known, int total);

  /// No description provided for @qsRow.
  ///
  /// In en, this message translates to:
  /// **'Quick Settings tiles'**
  String get qsRow;

  /// No description provided for @qsRowHint.
  ///
  /// In en, this message translates to:
  /// **'Today’s workout from the top panel'**
  String get qsRowHint;

  /// No description provided for @qsTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Settings tiles'**
  String get qsTitle;

  /// No description provided for @qsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One tap from the top of your phone'**
  String get qsSubtitle;

  /// No description provided for @qsToday.
  ///
  /// In en, this message translates to:
  /// **'Today’s workout'**
  String get qsToday;

  /// No description provided for @qsTodayHint.
  ///
  /// In en, this message translates to:
  /// **'Opens what’s planned for today'**
  String get qsTodayHint;

  /// No description provided for @qsPass.
  ///
  /// In en, this message translates to:
  /// **'Gym pass'**
  String get qsPass;

  /// No description provided for @qsPassHint.
  ///
  /// In en, this message translates to:
  /// **'Opens {name} so you can scan it at the door'**
  String qsPassHint(String name);

  /// No description provided for @qsPassNone.
  ///
  /// In en, this message translates to:
  /// **'Add your gym pass first'**
  String get qsPassNone;

  /// No description provided for @qsRest.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get qsRest;

  /// No description provided for @qsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get qsAdd;

  /// No description provided for @qsAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get qsAdded;

  /// No description provided for @qsManual.
  ///
  /// In en, this message translates to:
  /// **'Pull down Quick Settings, tap the pencil and drag the GymMane tile into yours.'**
  String get qsManual;

  /// No description provided for @qsPassUse.
  ///
  /// In en, this message translates to:
  /// **'Open from Quick Settings'**
  String get qsPassUse;

  /// No description provided for @qsPassUseHint.
  ///
  /// In en, this message translates to:
  /// **'The Quick Settings tile opens this pass'**
  String get qsPassUseHint;

  /// No description provided for @measureNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get measureNoteHint;

  /// No description provided for @bpHigh.
  ///
  /// In en, this message translates to:
  /// **'Systolic'**
  String get bpHigh;

  /// No description provided for @bpLow.
  ///
  /// In en, this message translates to:
  /// **'Diastolic'**
  String get bpLow;

  /// No description provided for @bpPulse.
  ///
  /// In en, this message translates to:
  /// **'Pulse'**
  String get bpPulse;

  /// No description provided for @bpPulseAdd.
  ///
  /// In en, this message translates to:
  /// **'+ Pulse'**
  String get bpPulseAdd;

  /// No description provided for @recoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery'**
  String get recoveryTitle;

  /// No description provided for @recoverySettingHint.
  ///
  /// In en, this message translates to:
  /// **'Sauna, cold, breathing'**
  String get recoverySettingHint;

  /// No description provided for @recoveryKindSauna.
  ///
  /// In en, this message translates to:
  /// **'Sauna'**
  String get recoveryKindSauna;

  /// No description provided for @recoveryKindCold.
  ///
  /// In en, this message translates to:
  /// **'Cold plunge'**
  String get recoveryKindCold;

  /// No description provided for @recoveryKindContrast.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get recoveryKindContrast;

  /// No description provided for @recoveryKindBreath.
  ///
  /// In en, this message translates to:
  /// **'Breathing'**
  String get recoveryKindBreath;

  /// No description provided for @recoveryDescSauna.
  ///
  /// In en, this message translates to:
  /// **'Time, heat and rounds'**
  String get recoveryDescSauna;

  /// No description provided for @recoveryDescCold.
  ///
  /// In en, this message translates to:
  /// **'Ice bath or cold shower'**
  String get recoveryDescCold;

  /// No description provided for @recoveryDescContrast.
  ///
  /// In en, this message translates to:
  /// **'Hot and cold rounds'**
  String get recoveryDescContrast;

  /// No description provided for @recoveryDescBreath.
  ///
  /// In en, this message translates to:
  /// **'Guided breaths'**
  String get recoveryDescBreath;

  /// No description provided for @recoveryHeat.
  ///
  /// In en, this message translates to:
  /// **'Heat'**
  String get recoveryHeat;

  /// No description provided for @recoveryCold.
  ///
  /// In en, this message translates to:
  /// **'Cold'**
  String get recoveryCold;

  /// No description provided for @recoveryRecent.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get recoveryRecent;

  /// No description provided for @recoveryMinutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get recoveryMinutes;

  /// No description provided for @recoveryTemp.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get recoveryTemp;

  /// No description provided for @recoveryRounds.
  ///
  /// In en, this message translates to:
  /// **'Rounds'**
  String get recoveryRounds;

  /// No description provided for @recoveryAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get recoveryAdd;

  /// No description provided for @recoveryNoteHint.
  ///
  /// In en, this message translates to:
  /// **'How did it feel? (optional)'**
  String get recoveryNoteHint;

  /// No description provided for @recoveryDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get recoveryDeleteTitle;

  /// No description provided for @recoveryRoundsCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 round} other{{n} rounds}}'**
  String recoveryRoundsCount(int n);

  /// No description provided for @breathIn.
  ///
  /// In en, this message translates to:
  /// **'Breathe in'**
  String get breathIn;

  /// No description provided for @breathHold.
  ///
  /// In en, this message translates to:
  /// **'Hold'**
  String get breathHold;

  /// No description provided for @breathOut.
  ///
  /// In en, this message translates to:
  /// **'Breathe out'**
  String get breathOut;

  /// No description provided for @breathRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get breathRest;

  /// No description provided for @breathBox.
  ///
  /// In en, this message translates to:
  /// **'Box'**
  String get breathBox;

  /// No description provided for @breathRelax.
  ///
  /// In en, this message translates to:
  /// **'Relax'**
  String get breathRelax;

  /// No description provided for @breathEven.
  ///
  /// In en, this message translates to:
  /// **'Even'**
  String get breathEven;

  /// No description provided for @breathStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get breathStart;

  /// No description provided for @breathDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get breathDone;

  /// No description provided for @mealAiNoData.
  ///
  /// In en, this message translates to:
  /// **'The AI answered in words, with no data'**
  String get mealAiNoData;

  /// No description provided for @mealAiNoDataHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the whole request again, or describe the meal in one sentence.'**
  String get mealAiNoDataHint;

  /// No description provided for @mealAiCutOff.
  ///
  /// In en, this message translates to:
  /// **'The answer got cut off'**
  String get mealAiCutOff;

  /// No description provided for @mealAiCutOffHint.
  ///
  /// In en, this message translates to:
  /// **'Ask it to send the rest, or to answer with fewer foods.'**
  String get mealAiCutOffHint;

  /// No description provided for @recoveryGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get recoveryGoal;

  /// No description provided for @recoveryRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get recoveryRest;

  /// No description provided for @recoveryTooShort.
  ///
  /// In en, this message translates to:
  /// **'Under 10 seconds, so it wasn’t saved'**
  String get recoveryTooShort;

  /// No description provided for @recoveryStart.
  ///
  /// In en, this message translates to:
  /// **'Start timer'**
  String get recoveryStart;

  /// No description provided for @recoveryJustLog.
  ///
  /// In en, this message translates to:
  /// **'Log without the timer'**
  String get recoveryJustLog;

  /// No description provided for @recoveryWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get recoveryWhen;

  /// No description provided for @recoveryWhenHelp.
  ///
  /// In en, this message translates to:
  /// **'When was the session?'**
  String get recoveryWhenHelp;

  /// No description provided for @recoveryErrFuture.
  ///
  /// In en, this message translates to:
  /// **'That time hasn’t come yet'**
  String get recoveryErrFuture;

  /// No description provided for @recoveryRoundOf.
  ///
  /// In en, this message translates to:
  /// **'Round {n} of {total}'**
  String recoveryRoundOf(int n, int total);

  /// No description provided for @recoveryPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get recoveryPause;

  /// No description provided for @recoveryResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get recoveryResume;

  /// No description provided for @recoveryNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get recoveryNext;

  /// No description provided for @recoveryFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get recoveryFinish;

  /// No description provided for @recoveryOvertime.
  ///
  /// In en, this message translates to:
  /// **'Extra'**
  String get recoveryOvertime;

  /// No description provided for @recoveryFeel.
  ///
  /// In en, this message translates to:
  /// **'How did it feel?'**
  String get recoveryFeel;

  /// No description provided for @recoveryFeelLow.
  ///
  /// In en, this message translates to:
  /// **'Worse'**
  String get recoveryFeelLow;

  /// No description provided for @recoveryFeelHigh.
  ///
  /// In en, this message translates to:
  /// **'Better'**
  String get recoveryFeelHigh;

  /// No description provided for @recoveryGoalHeat.
  ///
  /// In en, this message translates to:
  /// **'Heat goal (minutes a week)'**
  String get recoveryGoalHeat;

  /// No description provided for @recoveryGoalCold.
  ///
  /// In en, this message translates to:
  /// **'Cold goal (minutes a week)'**
  String get recoveryGoalCold;

  /// No description provided for @recoveryOfGoal.
  ///
  /// In en, this message translates to:
  /// **'of {min} min this week'**
  String recoveryOfGoal(int min);

  /// No description provided for @recoveryBestCold.
  ///
  /// In en, this message translates to:
  /// **'Longest cold: {time}'**
  String recoveryBestCold(String time);

  /// No description provided for @recoveryBestHold.
  ///
  /// In en, this message translates to:
  /// **'Longest hold: {time}'**
  String recoveryBestHold(String time);

  /// No description provided for @recoveryTipTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get recoveryTipTitle;

  /// No description provided for @recoveryTipBody.
  ///
  /// In en, this message translates to:
  /// **'Drink water, get out if you feel dizzy and never do intense cold alone. If you have a heart or blood pressure condition, ask your doctor first.'**
  String get recoveryTipBody;

  /// No description provided for @recoveryTipOk.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get recoveryTipOk;

  /// No description provided for @breathRetention.
  ///
  /// In en, this message translates to:
  /// **'Retention'**
  String get breathRetention;

  /// No description provided for @breathRetentionHow.
  ///
  /// In en, this message translates to:
  /// **'{breaths} deep breaths, then breathe out and hold as long as is comfortable. {rounds} rounds.'**
  String breathRetentionHow(int breaths, int rounds);

  /// No description provided for @breathRetentionSafe.
  ///
  /// In en, this message translates to:
  /// **'Sit or lie down, never in water or while driving.'**
  String get breathRetentionSafe;

  /// No description provided for @breathFast.
  ///
  /// In en, this message translates to:
  /// **'Breathe deep'**
  String get breathFast;

  /// No description provided for @breathHoldOut.
  ///
  /// In en, this message translates to:
  /// **'Breathe out and hold'**
  String get breathHoldOut;

  /// No description provided for @breathRelease.
  ///
  /// In en, this message translates to:
  /// **'Breathe'**
  String get breathRelease;

  /// No description provided for @breathRecover.
  ///
  /// In en, this message translates to:
  /// **'Breathe in and hold'**
  String get breathRecover;

  /// No description provided for @bodyLoadSetting.
  ///
  /// In en, this message translates to:
  /// **'Count your body weight'**
  String get bodyLoadSetting;

  /// No description provided for @bodyLoadSettingHint.
  ///
  /// In en, this message translates to:
  /// **'Volume includes your body weight. Records don’t.'**
  String get bodyLoadSettingHint;

  /// No description provided for @lengthUnitsLabel.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get lengthUnitsLabel;

  /// No description provided for @workoutFullView.
  ///
  /// In en, this message translates to:
  /// **'Full view'**
  String get workoutFullView;

  /// No description provided for @routineRepeatTag.
  ///
  /// In en, this message translates to:
  /// **'Block {n} of {total}'**
  String routineRepeatTag(int n, int total);

  /// No description provided for @routineAddAgain.
  ///
  /// In en, this message translates to:
  /// **'Add again'**
  String get routineAddAgain;

  /// No description provided for @routineAddAgainHint.
  ///
  /// In en, this message translates to:
  /// **'Do it again later in this workout'**
  String get routineAddAgainHint;

  /// No description provided for @routineAddedAgain.
  ///
  /// In en, this message translates to:
  /// **'Added again at the end'**
  String get routineAddedAgain;

  /// No description provided for @routineAddedAgainHint.
  ///
  /// In en, this message translates to:
  /// **'Drag it to where you do it'**
  String get routineAddedAgainHint;

  /// No description provided for @restGlowSetting.
  ///
  /// In en, this message translates to:
  /// **'Screen glow when rest ends'**
  String get restGlowSetting;

  /// No description provided for @healthAddReading.
  ///
  /// In en, this message translates to:
  /// **'Add a reading'**
  String get healthAddReading;

  /// No description provided for @reportKindSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get reportKindSummary;

  /// No description provided for @reportKindSummaryHint.
  ///
  /// In en, this message translates to:
  /// **'Totals, records and averages'**
  String get reportKindSummaryHint;

  /// No description provided for @reportKindTraining.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get reportKindTraining;

  /// No description provided for @reportKindTrainingHint.
  ///
  /// In en, this message translates to:
  /// **'Every workout set by set, for your coach'**
  String get reportKindTrainingHint;

  /// No description provided for @reportKindNutrition.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get reportKindNutrition;

  /// No description provided for @reportKindNutritionHint.
  ///
  /// In en, this message translates to:
  /// **'Goals, daily totals and every meal'**
  String get reportKindNutritionHint;

  /// No description provided for @reportKindFull.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get reportKindFull;

  /// No description provided for @reportKindFullHint.
  ///
  /// In en, this message translates to:
  /// **'Day by day'**
  String get reportKindFullHint;

  /// No description provided for @reportKindFullNoFoodHint.
  ///
  /// In en, this message translates to:
  /// **'Day by day'**
  String get reportKindFullNoFoodHint;

  /// No description provided for @reportKickerTraining.
  ///
  /// In en, this message translates to:
  /// **'DETAILED TRAINING REPORT'**
  String get reportKickerTraining;

  /// No description provided for @reportKickerNutrition.
  ///
  /// In en, this message translates to:
  /// **'NUTRITION REPORT'**
  String get reportKickerNutrition;

  /// No description provided for @reportKickerFull.
  ///
  /// In en, this message translates to:
  /// **'COMPLETE REPORT'**
  String get reportKickerFull;

  /// No description provided for @reportWorkoutLog.
  ///
  /// In en, this message translates to:
  /// **'Workout log'**
  String get reportWorkoutLog;

  /// No description provided for @reportFoodLog.
  ///
  /// In en, this message translates to:
  /// **'Food log'**
  String get reportFoodLog;

  /// No description provided for @reportDayByDay.
  ///
  /// In en, this message translates to:
  /// **'Day by day'**
  String get reportDayByDay;

  /// No description provided for @reportGoalsLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get reportGoalsLabel;

  /// No description provided for @reportGoalsRest.
  ///
  /// In en, this message translates to:
  /// **'Goal on rest days'**
  String get reportGoalsRest;

  /// No description provided for @reportKcalOnTarget.
  ///
  /// In en, this message translates to:
  /// **'Days within 10 % of the calorie goal'**
  String get reportKcalOnTarget;

  /// No description provided for @reportProteinMet.
  ///
  /// In en, this message translates to:
  /// **'Days reaching the protein goal'**
  String get reportProteinMet;

  /// No description provided for @reportDailyTotals.
  ///
  /// In en, this message translates to:
  /// **'Daily totals'**
  String get reportDailyTotals;

  /// No description provided for @reportDateCol.
  ///
  /// In en, this message translates to:
  /// **'DATE'**
  String get reportDateCol;

  /// No description provided for @reportReadings.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 reading} other{{n} readings}}'**
  String reportReadings(int n);

  /// No description provided for @reportHealthAvg.
  ///
  /// In en, this message translates to:
  /// **'Health · daily average'**
  String get reportHealthAvg;

  /// No description provided for @reportBodyHealth.
  ///
  /// In en, this message translates to:
  /// **'Body and health'**
  String get reportBodyHealth;

  /// No description provided for @reportCopyMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Copy as Markdown'**
  String get reportCopyMarkdown;

  /// No description provided for @reportDetailCap.
  ///
  /// In en, this message translates to:
  /// **'Detailed reports cover up to {n} days, ending on the last day you chose.'**
  String reportDetailCap(int n);

  /// No description provided for @nutritionCopyDay.
  ///
  /// In en, this message translates to:
  /// **'Copy the day'**
  String get nutritionCopyDay;

  /// No description provided for @nutritionCopyFood.
  ///
  /// In en, this message translates to:
  /// **'Food only'**
  String get nutritionCopyFood;

  /// No description provided for @nutritionCopyFoodHint.
  ///
  /// In en, this message translates to:
  /// **'Meals, foods, calories and macros'**
  String get nutritionCopyFoodHint;

  /// No description provided for @nutritionCopyAll.
  ///
  /// In en, this message translates to:
  /// **'The whole day'**
  String get nutritionCopyAll;

  /// No description provided for @nutritionCopyAllHint.
  ///
  /// In en, this message translates to:
  /// **'Also your workout, weight and health data'**
  String get nutritionCopyAllHint;

  /// No description provided for @routineGroupHint.
  ///
  /// In en, this message translates to:
  /// **'A folder for your workouts'**
  String get routineGroupHint;

  /// No description provided for @trendFullView.
  ///
  /// In en, this message translates to:
  /// **'Full view'**
  String get trendFullView;

  /// No description provided for @trendTop.
  ///
  /// In en, this message translates to:
  /// **'Heaviest set'**
  String get trendTop;

  /// No description provided for @trendTopAssisted.
  ///
  /// In en, this message translates to:
  /// **'Least assistance'**
  String get trendTopAssisted;

  /// No description provided for @trendReps.
  ///
  /// In en, this message translates to:
  /// **'Most reps'**
  String get trendReps;

  /// No description provided for @trendVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get trendVolume;

  /// No description provided for @trendTotalReps.
  ///
  /// In en, this message translates to:
  /// **'Total reps'**
  String get trendTotalReps;

  /// No description provided for @trendSlope.
  ///
  /// In en, this message translates to:
  /// **'Trend'**
  String get trendSlope;

  /// No description provided for @trendFlat.
  ///
  /// In en, this message translates to:
  /// **'Steady'**
  String get trendFlat;

  /// No description provided for @trendUpMonth.
  ///
  /// In en, this message translates to:
  /// **'Up about {v} a month'**
  String trendUpMonth(String v);

  /// No description provided for @trendDownMonth.
  ///
  /// In en, this message translates to:
  /// **'Down about {v} a month'**
  String trendDownMonth(String v);

  /// No description provided for @trendUpWeek.
  ///
  /// In en, this message translates to:
  /// **'Up about {v} a week'**
  String trendUpWeek(String v);

  /// No description provided for @trendDownWeek.
  ///
  /// In en, this message translates to:
  /// **'Down about {v} a week'**
  String trendDownWeek(String v);

  /// No description provided for @trendFlatLine.
  ///
  /// In en, this message translates to:
  /// **'Steady over this period'**
  String get trendFlatLine;

  /// No description provided for @trendPerMonth.
  ///
  /// In en, this message translates to:
  /// **'{v}/mo'**
  String trendPerMonth(String v);

  /// No description provided for @trendPerWeek.
  ///
  /// In en, this message translates to:
  /// **'{v}/wk'**
  String trendPerWeek(String v);

  /// No description provided for @trendNeedMore.
  ///
  /// In en, this message translates to:
  /// **'Log it a couple more times in this period to see a trend.'**
  String get trendNeedMore;

  /// No description provided for @muscleGoalsHint.
  ///
  /// In en, this message translates to:
  /// **'Hard sets a week. Pick a level, then adjust any muscle.'**
  String get muscleGoalsHint;

  /// No description provided for @muscleGoalsAll.
  ///
  /// In en, this message translates to:
  /// **'All muscles'**
  String get muscleGoalsAll;

  /// No description provided for @muscleLevelKeep.
  ///
  /// In en, this message translates to:
  /// **'Maintain'**
  String get muscleLevelKeep;

  /// No description provided for @muscleLevelLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get muscleLevelLight;

  /// No description provided for @muscleLevelStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get muscleLevelStandard;

  /// No description provided for @muscleLevelHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get muscleLevelHigh;

  /// No description provided for @muscleLevelMax.
  ///
  /// In en, this message translates to:
  /// **'Very high'**
  String get muscleLevelMax;

  /// No description provided for @muscleGoalsWeek.
  ///
  /// In en, this message translates to:
  /// **'Per week'**
  String get muscleGoalsWeek;

  /// No description provided for @muscleGoalsMonth.
  ///
  /// In en, this message translates to:
  /// **'Per month'**
  String get muscleGoalsMonth;

  /// No description provided for @muscleGoalOff.
  ///
  /// In en, this message translates to:
  /// **'Not training it'**
  String get muscleGoalOff;

  /// No description provided for @muscleGoalReset.
  ///
  /// In en, this message translates to:
  /// **'Same as all'**
  String get muscleGoalReset;

  /// No description provided for @bodyShareSetting.
  ///
  /// In en, this message translates to:
  /// **'Share of body weight'**
  String get bodyShareSetting;

  /// No description provided for @bodyShareHint.
  ///
  /// In en, this message translates to:
  /// **'How much of your weight you move. Push-ups are about 65 %, pull-ups 100 %.'**
  String get bodyShareHint;

  /// No description provided for @bodyShareCustom.
  ///
  /// In en, this message translates to:
  /// **'Your own · tap to go back to {percent} %'**
  String bodyShareCustom(int percent);

  /// No description provided for @trendChange.
  ///
  /// In en, this message translates to:
  /// **'Change in this period'**
  String get trendChange;

  /// No description provided for @trendCount.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get trendCount;

  /// No description provided for @trendLow.
  ///
  /// In en, this message translates to:
  /// **'Lowest'**
  String get trendLow;

  /// No description provided for @dayTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an exercise or the time to fix it.'**
  String get dayTapHint;

  /// No description provided for @forgotEndTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot to finish?'**
  String get forgotEndTitle;

  /// No description provided for @forgotEndBody.
  ///
  /// In en, this message translates to:
  /// **'Your last set was at {time}. End the workout there?'**
  String forgotEndBody(String time);

  /// No description provided for @forgotEndAction.
  ///
  /// In en, this message translates to:
  /// **'End at {time}'**
  String forgotEndAction(String time);

  /// No description provided for @scanRow.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode'**
  String get scanRow;

  /// No description provided for @scanRowHint.
  ///
  /// In en, this message translates to:
  /// **'With GymMane Scanner'**
  String get scanRowHint;

  /// No description provided for @scannerTitle.
  ///
  /// In en, this message translates to:
  /// **'GymMane Scanner'**
  String get scannerTitle;

  /// No description provided for @scannerKicker.
  ///
  /// In en, this message translates to:
  /// **'Community app · not part of GymMane'**
  String get scannerKicker;

  /// No description provided for @scannerBody.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode and it sends you the food, ready to check.'**
  String get scannerBody;

  /// No description provided for @scannerBody2.
  ///
  /// In en, this message translates to:
  /// **'It looks products up online, so it lives in its own app.'**
  String get scannerBody2;

  /// No description provided for @scannerGet.
  ///
  /// In en, this message translates to:
  /// **'Get GymMane Scanner'**
  String get scannerGet;

  /// No description provided for @useRuler.
  ///
  /// In en, this message translates to:
  /// **'Use the ruler'**
  String get useRuler;

  /// No description provided for @aiSetting.
  ///
  /// In en, this message translates to:
  /// **'Features with AI'**
  String get aiSetting;

  /// No description provided for @importPasteHintNoAi.
  ///
  /// In en, this message translates to:
  /// **'Paste a shared workout, JSON or CSV'**
  String get importPasteHintNoAi;

  /// No description provided for @momentAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get momentAddNote;

  /// No description provided for @momentNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo note'**
  String get momentNoteTitle;

  /// No description provided for @momentNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Pump, lighting, time of day…'**
  String get momentNoteHint;

  /// No description provided for @saveChangesPickBody.
  ///
  /// In en, this message translates to:
  /// **'Pick the changes to keep for next time.'**
  String get saveChangesPickBody;

  /// No description provided for @hevyPasteRow.
  ///
  /// In en, this message translates to:
  /// **'Paste a workout from Hevy'**
  String get hevyPasteRow;

  /// No description provided for @hevyPasteHint.
  ///
  /// In en, this message translates to:
  /// **'In Hevy, share the workout as text, copy it and paste it here.'**
  String get hevyPasteHint;

  /// No description provided for @hevyPasteNothing.
  ///
  /// In en, this message translates to:
  /// **'No sets in this text yet.'**
  String get hevyPasteNothing;

  /// No description provided for @hevyImport.
  ///
  /// In en, this message translates to:
  /// **'Add to history'**
  String get hevyImport;

  /// No description provided for @saveToMyFoods.
  ///
  /// In en, this message translates to:
  /// **'Save to My foods'**
  String get saveToMyFoods;

  /// No description provided for @savedToMyFoods.
  ///
  /// In en, this message translates to:
  /// **'Saved to My foods'**
  String get savedToMyFoods;

  /// No description provided for @feelTitle.
  ///
  /// In en, this message translates to:
  /// **'How did it go?'**
  String get feelTitle;

  /// No description provided for @feelStars.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get feelStars;

  /// No description provided for @feelStrain.
  ///
  /// In en, this message translates to:
  /// **'Effort'**
  String get feelStrain;

  /// No description provided for @strainLevel1.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get strainLevel1;

  /// No description provided for @strainLevel2.
  ///
  /// In en, this message translates to:
  /// **'Comfortable'**
  String get strainLevel2;

  /// No description provided for @strainLevel3.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get strainLevel3;

  /// No description provided for @strainLevel4.
  ///
  /// In en, this message translates to:
  /// **'Very hard'**
  String get strainLevel4;

  /// No description provided for @strainLevel5.
  ///
  /// In en, this message translates to:
  /// **'All out'**
  String get strainLevel5;

  /// No description provided for @inYourRoutines.
  ///
  /// In en, this message translates to:
  /// **'In My workouts'**
  String get inYourRoutines;

  /// No description provided for @progEffortCap.
  ///
  /// In en, this message translates to:
  /// **'Max effort'**
  String get progEffortCap;

  /// No description provided for @nextTough.
  ///
  /// In en, this message translates to:
  /// **'same weight: last time went past {cap}'**
  String nextTough(String cap);

  /// No description provided for @tplCalisPush.
  ///
  /// In en, this message translates to:
  /// **'5-level bodyweight push progression from negatives to one-arm push-ups'**
  String get tplCalisPush;

  /// No description provided for @tplCalisPull.
  ///
  /// In en, this message translates to:
  /// **'Warm-up plus 5 levels from rows and hangs to strict pull-ups'**
  String get tplCalisPull;

  /// No description provided for @tplCalisSquat.
  ///
  /// In en, this message translates to:
  /// **'Warm-up plus 5 levels from deep squats to unassisted pistol squats'**
  String get tplCalisSquat;

  /// No description provided for @holdToFinish.
  ///
  /// In en, this message translates to:
  /// **'Hold to finish'**
  String get holdToFinish;

  /// No description provided for @arrangeAction.
  ///
  /// In en, this message translates to:
  /// **'Arrange'**
  String get arrangeAction;

  /// No description provided for @arrangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Arrange this workout'**
  String get arrangeTitle;

  /// No description provided for @arrangeSpread.
  ///
  /// In en, this message translates to:
  /// **'Spread the muscles'**
  String get arrangeSpread;

  /// No description provided for @arrangeSpreadHint.
  ///
  /// In en, this message translates to:
  /// **'Reorders so the same muscle doesn’t come twice in a row'**
  String get arrangeSpreadHint;

  /// No description provided for @arrangePair.
  ///
  /// In en, this message translates to:
  /// **'Make supersets'**
  String get arrangePair;

  /// No description provided for @arrangePairHint.
  ///
  /// In en, this message translates to:
  /// **'Links back-to-back exercises that share no muscle'**
  String get arrangePairHint;

  /// No description provided for @arrangeSpreadDone.
  ///
  /// In en, this message translates to:
  /// **'Workout reordered'**
  String get arrangeSpreadDone;

  /// No description provided for @arrangePairDone.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 superset made} other{{n} supersets made}}'**
  String arrangePairDone(int n);

  /// No description provided for @arrangeNothing.
  ///
  /// In en, this message translates to:
  /// **'Already in good order'**
  String get arrangeNothing;

  /// No description provided for @wearHeartLive.
  ///
  /// In en, this message translates to:
  /// **'Heart rate during workouts'**
  String get wearHeartLive;

  /// No description provided for @bpReadings.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No readings yet} one{1 reading} other{{n} readings}}'**
  String bpReadings(int n);

  /// No description provided for @bpNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get bpNormal;

  /// No description provided for @bpElevated.
  ///
  /// In en, this message translates to:
  /// **'Elevated'**
  String get bpElevated;

  /// No description provided for @bpStage1.
  ///
  /// In en, this message translates to:
  /// **'High · stage 1'**
  String get bpStage1;

  /// No description provided for @bpStage2.
  ///
  /// In en, this message translates to:
  /// **'High · stage 2'**
  String get bpStage2;

  /// No description provided for @bpCrisis.
  ///
  /// In en, this message translates to:
  /// **'Very high'**
  String get bpCrisis;

  /// No description provided for @bpInNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal readings'**
  String get bpInNormal;

  /// No description provided for @bpShare.
  ///
  /// In en, this message translates to:
  /// **'{a} of {b}'**
  String bpShare(int a, int b);

  /// No description provided for @bpAvgPulse.
  ///
  /// In en, this message translates to:
  /// **'Average pulse'**
  String get bpAvgPulse;

  /// No description provided for @bpEmpty.
  ///
  /// In en, this message translates to:
  /// **'Log your first reading'**
  String get bpEmpty;

  /// No description provided for @bpDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this reading?'**
  String get bpDeleteTitle;

  /// No description provided for @historyAsRoutine.
  ///
  /// In en, this message translates to:
  /// **'Save as a workout'**
  String get historyAsRoutine;

  /// No description provided for @historyAllWarmup.
  ///
  /// In en, this message translates to:
  /// **'Mark all as warm-up'**
  String get historyAllWarmup;

  /// No description provided for @historyUnmarkWarmup.
  ///
  /// In en, this message translates to:
  /// **'Undo warm-up'**
  String get historyUnmarkWarmup;

  /// No description provided for @openExerciseSettings.
  ///
  /// In en, this message translates to:
  /// **'Exercise settings'**
  String get openExerciseSettings;

  /// No description provided for @hcSection.
  ///
  /// In en, this message translates to:
  /// **'Health Connect'**
  String get hcSection;

  /// No description provided for @hcFoodWrite.
  ///
  /// In en, this message translates to:
  /// **'Save your meals'**
  String get hcFoodWrite;

  /// No description provided for @hcFoodWriteHint.
  ///
  /// In en, this message translates to:
  /// **'Also sends the last 30 days'**
  String get hcFoodWriteHint;

  /// No description provided for @monthlyAvgTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly average'**
  String get monthlyAvgTitle;

  /// No description provided for @yearlyAvgTitle.
  ///
  /// In en, this message translates to:
  /// **'Yearly average'**
  String get yearlyAvgTitle;

  /// No description provided for @weightDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this weigh-in?'**
  String get weightDeleteTitle;

  /// No description provided for @filterPinHint.
  ///
  /// In en, this message translates to:
  /// **'Hold a filter to pin it to the bar'**
  String get filterPinHint;

  /// No description provided for @filterUnpinned.
  ///
  /// In en, this message translates to:
  /// **'Unpinned from the bar'**
  String get filterUnpinned;

  /// No description provided for @voicePointStart.
  ///
  /// In en, this message translates to:
  /// **'Tells you the first set'**
  String get voicePointStart;

  /// No description provided for @dayStartSetting.
  ///
  /// In en, this message translates to:
  /// **'Day starts'**
  String get dayStartSetting;

  /// No description provided for @dayStartMidnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get dayStartMidnight;

  /// No description provided for @dayStartHint.
  ///
  /// In en, this message translates to:
  /// **'Anything logged before this hour counts for the day before.'**
  String get dayStartHint;

  /// No description provided for @progScheme.
  ///
  /// In en, this message translates to:
  /// **'Set scheme'**
  String get progScheme;

  /// No description provided for @progSchemeStraight.
  ///
  /// In en, this message translates to:
  /// **'Straight'**
  String get progSchemeStraight;

  /// No description provided for @progSchemeTop.
  ///
  /// In en, this message translates to:
  /// **'Top set'**
  String get progSchemeTop;

  /// No description provided for @progSchemePyramid.
  ///
  /// In en, this message translates to:
  /// **'Pyramid'**
  String get progSchemePyramid;

  /// No description provided for @progSchemeTopHint.
  ///
  /// In en, this message translates to:
  /// **'One heavy set, then lighter ones. The heavy one decides when to go up.'**
  String get progSchemeTopHint;

  /// No description provided for @progSchemePyramidHint.
  ///
  /// In en, this message translates to:
  /// **'Each set lighter with 2 more reps. The first one decides when to go up.'**
  String get progSchemePyramidHint;

  /// No description provided for @progSchemeDrop.
  ///
  /// In en, this message translates to:
  /// **'Lighter sets'**
  String get progSchemeDrop;

  /// No description provided for @progSchemeNext.
  ///
  /// In en, this message translates to:
  /// **'Next time'**
  String get progSchemeNext;

  /// No description provided for @progWave.
  ///
  /// In en, this message translates to:
  /// **'5/3/1'**
  String get progWave;

  /// No description provided for @progWaveHint.
  ///
  /// In en, this message translates to:
  /// **'4 weeks: 5s, 3s, 5/3/1 and a light one, on a training max. Hit the last set and it goes up.'**
  String get progWaveHint;

  /// No description provided for @progWaveTm.
  ///
  /// In en, this message translates to:
  /// **'Training max'**
  String get progWaveTm;

  /// No description provided for @progWaveStep.
  ///
  /// In en, this message translates to:
  /// **'Up each cycle'**
  String get progWaveStep;

  /// No description provided for @progWaveExtra.
  ///
  /// In en, this message translates to:
  /// **'Light extra sets'**
  String get progWaveExtra;

  /// No description provided for @progWaveFail.
  ///
  /// In en, this message translates to:
  /// **'Missed it? Lower by'**
  String get progWaveFail;

  /// No description provided for @progWaveWeek.
  ///
  /// In en, this message translates to:
  /// **'Week {n} of 4'**
  String progWaveWeek(int n);

  /// No description provided for @progWaveNoTm.
  ///
  /// In en, this message translates to:
  /// **'Set your training max to start: about 90 % of your best single.'**
  String get progWaveNoTm;

  /// No description provided for @nextWave.
  ///
  /// In en, this message translates to:
  /// **'week {n} of 4 · last set, all you can'**
  String nextWave(int n);

  /// No description provided for @nextWaveLight.
  ///
  /// In en, this message translates to:
  /// **'light week: the cycle closes here'**
  String get nextWaveLight;

  /// No description provided for @repHold.
  ///
  /// In en, this message translates to:
  /// **'Hold each rep'**
  String get repHold;

  /// No description provided for @repHoldHint.
  ///
  /// In en, this message translates to:
  /// **'For rehab and control'**
  String get repHoldHint;

  /// No description provided for @detailTargetPectoralisMajor.
  ///
  /// In en, this message translates to:
  /// **'Pectoralis major'**
  String get detailTargetPectoralisMajor;

  /// No description provided for @detailTargetPectoralisMajorClavicular.
  ///
  /// In en, this message translates to:
  /// **'Pectoralis major (clavicular part)'**
  String get detailTargetPectoralisMajorClavicular;

  /// No description provided for @detailTargetPectoralisMajorSternocostal.
  ///
  /// In en, this message translates to:
  /// **'Pectoralis major (sternocostal part)'**
  String get detailTargetPectoralisMajorSternocostal;

  /// No description provided for @detailTargetPectoralisMajorAbdominal.
  ///
  /// In en, this message translates to:
  /// **'Pectoralis major (abdominal part)'**
  String get detailTargetPectoralisMajorAbdominal;

  /// No description provided for @detailTargetPectoralisMinor.
  ///
  /// In en, this message translates to:
  /// **'Pectoralis minor'**
  String get detailTargetPectoralisMinor;

  /// No description provided for @detailTargetDeltoidAnterior.
  ///
  /// In en, this message translates to:
  /// **'Anterior deltoid'**
  String get detailTargetDeltoidAnterior;

  /// No description provided for @detailTargetDeltoidLateral.
  ///
  /// In en, this message translates to:
  /// **'Lateral deltoid'**
  String get detailTargetDeltoidLateral;

  /// No description provided for @detailTargetDeltoidPosterior.
  ///
  /// In en, this message translates to:
  /// **'Posterior deltoid'**
  String get detailTargetDeltoidPosterior;

  /// No description provided for @detailTargetTrapeziusUpper.
  ///
  /// In en, this message translates to:
  /// **'Upper trapezius'**
  String get detailTargetTrapeziusUpper;

  /// No description provided for @detailTargetTrapeziusMiddle.
  ///
  /// In en, this message translates to:
  /// **'Middle trapezius'**
  String get detailTargetTrapeziusMiddle;

  /// No description provided for @detailTargetTrapeziusLower.
  ///
  /// In en, this message translates to:
  /// **'Lower trapezius'**
  String get detailTargetTrapeziusLower;

  /// No description provided for @detailTargetSerratusAnterior.
  ///
  /// In en, this message translates to:
  /// **'Serratus anterior'**
  String get detailTargetSerratusAnterior;

  /// No description provided for @detailTargetRhomboids.
  ///
  /// In en, this message translates to:
  /// **'Rhomboids'**
  String get detailTargetRhomboids;

  /// No description provided for @detailTargetRhomboidMajor.
  ///
  /// In en, this message translates to:
  /// **'Rhomboid major'**
  String get detailTargetRhomboidMajor;

  /// No description provided for @detailTargetRhomboidMinor.
  ///
  /// In en, this message translates to:
  /// **'Rhomboid minor'**
  String get detailTargetRhomboidMinor;

  /// No description provided for @detailTargetLevatorScapulae.
  ///
  /// In en, this message translates to:
  /// **'Levator scapulae'**
  String get detailTargetLevatorScapulae;

  /// No description provided for @detailTargetLatissimusDorsi.
  ///
  /// In en, this message translates to:
  /// **'Latissimus dorsi'**
  String get detailTargetLatissimusDorsi;

  /// No description provided for @detailTargetTeresMajor.
  ///
  /// In en, this message translates to:
  /// **'Teres major'**
  String get detailTargetTeresMajor;

  /// No description provided for @detailTargetSupraspinatus.
  ///
  /// In en, this message translates to:
  /// **'Supraspinatus'**
  String get detailTargetSupraspinatus;

  /// No description provided for @detailTargetInfraspinatus.
  ///
  /// In en, this message translates to:
  /// **'Infraspinatus'**
  String get detailTargetInfraspinatus;

  /// No description provided for @detailTargetTeresMinor.
  ///
  /// In en, this message translates to:
  /// **'Teres minor'**
  String get detailTargetTeresMinor;

  /// No description provided for @detailTargetSubscapularis.
  ///
  /// In en, this message translates to:
  /// **'Subscapularis'**
  String get detailTargetSubscapularis;

  /// No description provided for @detailTargetBicepsBrachii.
  ///
  /// In en, this message translates to:
  /// **'Biceps brachii'**
  String get detailTargetBicepsBrachii;

  /// No description provided for @detailTargetBicepsBrachiiLong.
  ///
  /// In en, this message translates to:
  /// **'Biceps brachii (long head)'**
  String get detailTargetBicepsBrachiiLong;

  /// No description provided for @detailTargetBicepsBrachiiShort.
  ///
  /// In en, this message translates to:
  /// **'Biceps brachii (short head)'**
  String get detailTargetBicepsBrachiiShort;

  /// No description provided for @detailTargetBrachialis.
  ///
  /// In en, this message translates to:
  /// **'Brachialis'**
  String get detailTargetBrachialis;

  /// No description provided for @detailTargetBrachioradialis.
  ///
  /// In en, this message translates to:
  /// **'Brachioradialis'**
  String get detailTargetBrachioradialis;

  /// No description provided for @detailTargetTricepsBrachii.
  ///
  /// In en, this message translates to:
  /// **'Triceps brachii'**
  String get detailTargetTricepsBrachii;

  /// No description provided for @detailTargetTricepsBrachiiLong.
  ///
  /// In en, this message translates to:
  /// **'Triceps brachii (long head)'**
  String get detailTargetTricepsBrachiiLong;

  /// No description provided for @detailTargetTricepsBrachiiLateral.
  ///
  /// In en, this message translates to:
  /// **'Triceps brachii (lateral head)'**
  String get detailTargetTricepsBrachiiLateral;

  /// No description provided for @detailTargetTricepsBrachiiMedial.
  ///
  /// In en, this message translates to:
  /// **'Triceps brachii (medial head)'**
  String get detailTargetTricepsBrachiiMedial;

  /// No description provided for @detailTargetAnconeus.
  ///
  /// In en, this message translates to:
  /// **'Anconeus'**
  String get detailTargetAnconeus;

  /// No description provided for @detailTargetForearmPronators.
  ///
  /// In en, this message translates to:
  /// **'Forearm pronators'**
  String get detailTargetForearmPronators;

  /// No description provided for @detailTargetPronatorTeres.
  ///
  /// In en, this message translates to:
  /// **'Pronator teres'**
  String get detailTargetPronatorTeres;

  /// No description provided for @detailTargetPronatorQuadratus.
  ///
  /// In en, this message translates to:
  /// **'Pronator quadratus'**
  String get detailTargetPronatorQuadratus;

  /// No description provided for @detailTargetForearmSupinators.
  ///
  /// In en, this message translates to:
  /// **'Forearm supinators'**
  String get detailTargetForearmSupinators;

  /// No description provided for @detailTargetSupinator.
  ///
  /// In en, this message translates to:
  /// **'Supinator'**
  String get detailTargetSupinator;

  /// No description provided for @detailTargetWristFlexors.
  ///
  /// In en, this message translates to:
  /// **'Wrist flexors'**
  String get detailTargetWristFlexors;

  /// No description provided for @detailTargetFlexorCarpiRadialis.
  ///
  /// In en, this message translates to:
  /// **'Flexor carpi radialis'**
  String get detailTargetFlexorCarpiRadialis;

  /// No description provided for @detailTargetFlexorCarpiUlnaris.
  ///
  /// In en, this message translates to:
  /// **'Flexor carpi ulnaris'**
  String get detailTargetFlexorCarpiUlnaris;

  /// No description provided for @detailTargetPalmarisLongus.
  ///
  /// In en, this message translates to:
  /// **'Palmaris longus'**
  String get detailTargetPalmarisLongus;

  /// No description provided for @detailTargetWristExtensors.
  ///
  /// In en, this message translates to:
  /// **'Wrist extensors'**
  String get detailTargetWristExtensors;

  /// No description provided for @detailTargetExtensorCarpiRadialisLongus.
  ///
  /// In en, this message translates to:
  /// **'Extensor carpi radialis longus'**
  String get detailTargetExtensorCarpiRadialisLongus;

  /// No description provided for @detailTargetExtensorCarpiRadialisBrevis.
  ///
  /// In en, this message translates to:
  /// **'Extensor carpi radialis brevis'**
  String get detailTargetExtensorCarpiRadialisBrevis;

  /// No description provided for @detailTargetExtensorCarpiUlnaris.
  ///
  /// In en, this message translates to:
  /// **'Extensor carpi ulnaris'**
  String get detailTargetExtensorCarpiUlnaris;

  /// No description provided for @detailTargetExtrinsicFingerFlexors.
  ///
  /// In en, this message translates to:
  /// **'Extrinsic finger flexors'**
  String get detailTargetExtrinsicFingerFlexors;

  /// No description provided for @detailTargetFlexorDigitorumSuperficialis.
  ///
  /// In en, this message translates to:
  /// **'Flexor digitorum superficialis'**
  String get detailTargetFlexorDigitorumSuperficialis;

  /// No description provided for @detailTargetFlexorDigitorumProfundus.
  ///
  /// In en, this message translates to:
  /// **'Flexor digitorum profundus'**
  String get detailTargetFlexorDigitorumProfundus;

  /// No description provided for @detailTargetFlexorPollicisLongus.
  ///
  /// In en, this message translates to:
  /// **'Flexor pollicis longus'**
  String get detailTargetFlexorPollicisLongus;

  /// No description provided for @detailTargetExtrinsicFingerExtensors.
  ///
  /// In en, this message translates to:
  /// **'Extrinsic finger extensors'**
  String get detailTargetExtrinsicFingerExtensors;

  /// No description provided for @detailTargetExtensorDigitorum.
  ///
  /// In en, this message translates to:
  /// **'Extensor digitorum'**
  String get detailTargetExtensorDigitorum;

  /// No description provided for @detailTargetExtensorIndicis.
  ///
  /// In en, this message translates to:
  /// **'Extensor indicis'**
  String get detailTargetExtensorIndicis;

  /// No description provided for @detailTargetExtensorDigitiMinimi.
  ///
  /// In en, this message translates to:
  /// **'Extensor digiti minimi'**
  String get detailTargetExtensorDigitiMinimi;

  /// No description provided for @detailTargetExtensorPollicisLongus.
  ///
  /// In en, this message translates to:
  /// **'Extensor pollicis longus'**
  String get detailTargetExtensorPollicisLongus;

  /// No description provided for @detailTargetExtensorPollicisBrevis.
  ///
  /// In en, this message translates to:
  /// **'Extensor pollicis brevis'**
  String get detailTargetExtensorPollicisBrevis;

  /// No description provided for @detailTargetThenarMuscles.
  ///
  /// In en, this message translates to:
  /// **'Thenar muscles'**
  String get detailTargetThenarMuscles;

  /// No description provided for @detailTargetHypothenarMuscles.
  ///
  /// In en, this message translates to:
  /// **'Hypothenar muscles'**
  String get detailTargetHypothenarMuscles;

  /// No description provided for @detailTargetHandInterossei.
  ///
  /// In en, this message translates to:
  /// **'Hand interossei'**
  String get detailTargetHandInterossei;

  /// No description provided for @detailTargetHandLumbricals.
  ///
  /// In en, this message translates to:
  /// **'Hand lumbricals'**
  String get detailTargetHandLumbricals;

  /// No description provided for @detailTargetAdductorPollicis.
  ///
  /// In en, this message translates to:
  /// **'Adductor pollicis'**
  String get detailTargetAdductorPollicis;

  /// No description provided for @detailTargetRectusAbdominis.
  ///
  /// In en, this message translates to:
  /// **'Rectus abdominis'**
  String get detailTargetRectusAbdominis;

  /// No description provided for @detailTargetAbdominalObliques.
  ///
  /// In en, this message translates to:
  /// **'Abdominal obliques'**
  String get detailTargetAbdominalObliques;

  /// No description provided for @detailTargetExternalOblique.
  ///
  /// In en, this message translates to:
  /// **'External oblique'**
  String get detailTargetExternalOblique;

  /// No description provided for @detailTargetInternalOblique.
  ///
  /// In en, this message translates to:
  /// **'Internal oblique'**
  String get detailTargetInternalOblique;

  /// No description provided for @detailTargetTransversusAbdominis.
  ///
  /// In en, this message translates to:
  /// **'Transversus abdominis'**
  String get detailTargetTransversusAbdominis;

  /// No description provided for @detailTargetErectorSpinae.
  ///
  /// In en, this message translates to:
  /// **'Erector spinae'**
  String get detailTargetErectorSpinae;

  /// No description provided for @detailTargetIliocostalis.
  ///
  /// In en, this message translates to:
  /// **'Iliocostalis (erector spinae column)'**
  String get detailTargetIliocostalis;

  /// No description provided for @detailTargetLongissimus.
  ///
  /// In en, this message translates to:
  /// **'Longissimus (erector spinae column)'**
  String get detailTargetLongissimus;

  /// No description provided for @detailTargetSpinalis.
  ///
  /// In en, this message translates to:
  /// **'Spinalis (erector spinae column)'**
  String get detailTargetSpinalis;

  /// No description provided for @detailTargetLumbarMultifidus.
  ///
  /// In en, this message translates to:
  /// **'Lumbar multifidus'**
  String get detailTargetLumbarMultifidus;

  /// No description provided for @detailTargetSemispinalisThoracis.
  ///
  /// In en, this message translates to:
  /// **'Semispinalis thoracis'**
  String get detailTargetSemispinalisThoracis;

  /// No description provided for @detailTargetQuadratusLumborum.
  ///
  /// In en, this message translates to:
  /// **'Quadratus lumborum'**
  String get detailTargetQuadratusLumborum;

  /// No description provided for @detailTargetQuadriceps.
  ///
  /// In en, this message translates to:
  /// **'Quadriceps'**
  String get detailTargetQuadriceps;

  /// No description provided for @detailTargetVasti.
  ///
  /// In en, this message translates to:
  /// **'Vasti'**
  String get detailTargetVasti;

  /// No description provided for @detailTargetRectusFemoris.
  ///
  /// In en, this message translates to:
  /// **'Rectus femoris'**
  String get detailTargetRectusFemoris;

  /// No description provided for @detailTargetVastusLateralis.
  ///
  /// In en, this message translates to:
  /// **'Vastus lateralis'**
  String get detailTargetVastusLateralis;

  /// No description provided for @detailTargetVastusMedialis.
  ///
  /// In en, this message translates to:
  /// **'Vastus medialis'**
  String get detailTargetVastusMedialis;

  /// No description provided for @detailTargetVastusIntermedius.
  ///
  /// In en, this message translates to:
  /// **'Vastus intermedius'**
  String get detailTargetVastusIntermedius;

  /// No description provided for @detailTargetHipExtendingHamstrings.
  ///
  /// In en, this message translates to:
  /// **'Hip-extending hamstrings'**
  String get detailTargetHipExtendingHamstrings;

  /// No description provided for @detailTargetKneeFlexingHamstrings.
  ///
  /// In en, this message translates to:
  /// **'Knee-flexing hamstrings'**
  String get detailTargetKneeFlexingHamstrings;

  /// No description provided for @detailTargetBicepsFemorisLong.
  ///
  /// In en, this message translates to:
  /// **'Biceps femoris (long head)'**
  String get detailTargetBicepsFemorisLong;

  /// No description provided for @detailTargetBicepsFemorisShort.
  ///
  /// In en, this message translates to:
  /// **'Biceps femoris (short head)'**
  String get detailTargetBicepsFemorisShort;

  /// No description provided for @detailTargetSemitendinosus.
  ///
  /// In en, this message translates to:
  /// **'Semitendinosus'**
  String get detailTargetSemitendinosus;

  /// No description provided for @detailTargetSemimembranosus.
  ///
  /// In en, this message translates to:
  /// **'Semimembranosus'**
  String get detailTargetSemimembranosus;

  /// No description provided for @detailTargetGluteusMaximus.
  ///
  /// In en, this message translates to:
  /// **'Gluteus maximus'**
  String get detailTargetGluteusMaximus;

  /// No description provided for @detailTargetGluteusMedius.
  ///
  /// In en, this message translates to:
  /// **'Gluteus medius'**
  String get detailTargetGluteusMedius;

  /// No description provided for @detailTargetGluteusMinimus.
  ///
  /// In en, this message translates to:
  /// **'Gluteus minimus'**
  String get detailTargetGluteusMinimus;

  /// No description provided for @detailTargetGlutealAbductors.
  ///
  /// In en, this message translates to:
  /// **'Gluteal abductors'**
  String get detailTargetGlutealAbductors;

  /// No description provided for @detailTargetTricepsSurae.
  ///
  /// In en, this message translates to:
  /// **'Triceps surae'**
  String get detailTargetTricepsSurae;

  /// No description provided for @detailTargetGastrocnemiusMedial.
  ///
  /// In en, this message translates to:
  /// **'Gastrocnemius (medial head)'**
  String get detailTargetGastrocnemiusMedial;

  /// No description provided for @detailTargetGastrocnemiusLateral.
  ///
  /// In en, this message translates to:
  /// **'Gastrocnemius (lateral head)'**
  String get detailTargetGastrocnemiusLateral;

  /// No description provided for @detailTargetSoleus.
  ///
  /// In en, this message translates to:
  /// **'Soleus'**
  String get detailTargetSoleus;

  /// No description provided for @detailRegionChest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get detailRegionChest;

  /// No description provided for @detailRegionShoulders.
  ///
  /// In en, this message translates to:
  /// **'Shoulders and upper back'**
  String get detailRegionShoulders;

  /// No description provided for @detailRegionArms.
  ///
  /// In en, this message translates to:
  /// **'Arms and hands'**
  String get detailRegionArms;

  /// No description provided for @detailRegionTrunk.
  ///
  /// In en, this message translates to:
  /// **'Trunk and spine'**
  String get detailRegionTrunk;

  /// No description provided for @detailRegionLegs.
  ///
  /// In en, this message translates to:
  /// **'Glutes and legs'**
  String get detailRegionLegs;

  /// No description provided for @detailTargets.
  ///
  /// In en, this message translates to:
  /// **'Muscles in detail'**
  String get detailTargets;

  /// No description provided for @detailSets.
  ///
  /// In en, this message translates to:
  /// **'Muscles in detail'**
  String get detailSets;

  /// No description provided for @detailEmptySelection.
  ///
  /// In en, this message translates to:
  /// **'None yet'**
  String get detailEmptySelection;

  /// No description provided for @detailSearchTargets.
  ///
  /// In en, this message translates to:
  /// **'Search muscles'**
  String get detailSearchTargets;

  /// No description provided for @detailClear.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get detailClear;

  /// No description provided for @detailReset.
  ///
  /// In en, this message translates to:
  /// **'Restore default'**
  String get detailReset;

  /// No description provided for @detailCreate.
  ///
  /// In en, this message translates to:
  /// **'Your own label'**
  String get detailCreate;

  /// No description provided for @detailLabelName.
  ///
  /// In en, this message translates to:
  /// **'New label'**
  String get detailLabelName;

  /// No description provided for @detailDuplicateLabel.
  ///
  /// In en, this message translates to:
  /// **'That name is already in use'**
  String get detailDuplicateLabel;

  /// No description provided for @detailUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Removed label'**
  String get detailUnavailable;

  /// No description provided for @detailExplain.
  ///
  /// In en, this message translates to:
  /// **'A set counts for every muscle it works.'**
  String get detailExplain;

  /// No description provided for @detailAnatomy.
  ///
  /// In en, this message translates to:
  /// **'Muscles'**
  String get detailAnatomy;

  /// No description provided for @detailGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get detailGroups;

  /// No description provided for @detailCustom.
  ///
  /// In en, this message translates to:
  /// **'Your labels'**
  String get detailCustom;

  /// No description provided for @detailNoSets.
  ///
  /// In en, this message translates to:
  /// **'No sets in this period yet'**
  String get detailNoSets;

  /// No description provided for @detailShowZero.
  ///
  /// In en, this message translates to:
  /// **'Show untrained ones'**
  String get detailShowZero;

  /// No description provided for @detailZero.
  ///
  /// In en, this message translates to:
  /// **'No sets'**
  String get detailZero;

  /// No description provided for @detailTargetNeckFlexors.
  ///
  /// In en, this message translates to:
  /// **'Neck flexors'**
  String get detailTargetNeckFlexors;

  /// No description provided for @detailTargetNeckExtensors.
  ///
  /// In en, this message translates to:
  /// **'Neck extensors'**
  String get detailTargetNeckExtensors;

  /// No description provided for @detailTargetNeckLateralFlexors.
  ///
  /// In en, this message translates to:
  /// **'Neck lateral flexors'**
  String get detailTargetNeckLateralFlexors;

  /// No description provided for @detailTargetSternocleidomastoid.
  ///
  /// In en, this message translates to:
  /// **'Sternocleidomastoid'**
  String get detailTargetSternocleidomastoid;

  /// No description provided for @detailTargetScaleneAnterior.
  ///
  /// In en, this message translates to:
  /// **'Anterior scalene'**
  String get detailTargetScaleneAnterior;

  /// No description provided for @detailTargetScaleneMiddle.
  ///
  /// In en, this message translates to:
  /// **'Middle scalene'**
  String get detailTargetScaleneMiddle;

  /// No description provided for @detailTargetScalenePosterior.
  ///
  /// In en, this message translates to:
  /// **'Posterior scalene'**
  String get detailTargetScalenePosterior;

  /// No description provided for @detailTargetLongusColli.
  ///
  /// In en, this message translates to:
  /// **'Longus colli'**
  String get detailTargetLongusColli;

  /// No description provided for @detailTargetLongusCapitis.
  ///
  /// In en, this message translates to:
  /// **'Longus capitis'**
  String get detailTargetLongusCapitis;

  /// No description provided for @detailTargetSpleniusCapitis.
  ///
  /// In en, this message translates to:
  /// **'Splenius capitis'**
  String get detailTargetSpleniusCapitis;

  /// No description provided for @detailTargetSpleniusCervicis.
  ///
  /// In en, this message translates to:
  /// **'Splenius cervicis'**
  String get detailTargetSpleniusCervicis;

  /// No description provided for @detailTargetSemispinalisCapitis.
  ///
  /// In en, this message translates to:
  /// **'Semispinalis capitis'**
  String get detailTargetSemispinalisCapitis;

  /// No description provided for @detailTargetSemispinalisCervicis.
  ///
  /// In en, this message translates to:
  /// **'Semispinalis cervicis'**
  String get detailTargetSemispinalisCervicis;

  /// No description provided for @detailTargetCervicalMultifidus.
  ///
  /// In en, this message translates to:
  /// **'Cervical multifidus'**
  String get detailTargetCervicalMultifidus;

  /// No description provided for @detailTargetHipAdductors.
  ///
  /// In en, this message translates to:
  /// **'Hip adductors'**
  String get detailTargetHipAdductors;

  /// No description provided for @detailTargetAdductorMagnus.
  ///
  /// In en, this message translates to:
  /// **'Adductor magnus'**
  String get detailTargetAdductorMagnus;

  /// No description provided for @detailTargetAdductorMagnusAdductor.
  ///
  /// In en, this message translates to:
  /// **'Adductor magnus (adductor part)'**
  String get detailTargetAdductorMagnusAdductor;

  /// No description provided for @detailTargetAdductorMagnusIschiocondylar.
  ///
  /// In en, this message translates to:
  /// **'Adductor magnus (ischiocondylar part)'**
  String get detailTargetAdductorMagnusIschiocondylar;

  /// No description provided for @detailTargetAdductorLongus.
  ///
  /// In en, this message translates to:
  /// **'Adductor longus'**
  String get detailTargetAdductorLongus;

  /// No description provided for @detailTargetAdductorBrevis.
  ///
  /// In en, this message translates to:
  /// **'Adductor brevis'**
  String get detailTargetAdductorBrevis;

  /// No description provided for @detailTargetGracilis.
  ///
  /// In en, this message translates to:
  /// **'Gracilis'**
  String get detailTargetGracilis;

  /// No description provided for @detailTargetPectineus.
  ///
  /// In en, this message translates to:
  /// **'Pectineus'**
  String get detailTargetPectineus;

  /// No description provided for @detailTargetHipFlexors.
  ///
  /// In en, this message translates to:
  /// **'Hip flexors'**
  String get detailTargetHipFlexors;

  /// No description provided for @detailTargetIliopsoas.
  ///
  /// In en, this message translates to:
  /// **'Iliopsoas'**
  String get detailTargetIliopsoas;

  /// No description provided for @detailTargetIliacus.
  ///
  /// In en, this message translates to:
  /// **'Iliacus'**
  String get detailTargetIliacus;

  /// No description provided for @detailTargetPsoasMajor.
  ///
  /// In en, this message translates to:
  /// **'Psoas major'**
  String get detailTargetPsoasMajor;

  /// No description provided for @detailTargetSartorius.
  ///
  /// In en, this message translates to:
  /// **'Sartorius'**
  String get detailTargetSartorius;

  /// No description provided for @detailTargetTensorFasciaeLatae.
  ///
  /// In en, this message translates to:
  /// **'Tensor fasciae latae'**
  String get detailTargetTensorFasciaeLatae;

  /// No description provided for @detailTargetDeepHipRotators.
  ///
  /// In en, this message translates to:
  /// **'Deep hip rotators'**
  String get detailTargetDeepHipRotators;

  /// No description provided for @detailTargetPiriformis.
  ///
  /// In en, this message translates to:
  /// **'Piriformis'**
  String get detailTargetPiriformis;

  /// No description provided for @detailTargetObturatorInternus.
  ///
  /// In en, this message translates to:
  /// **'Obturator internus'**
  String get detailTargetObturatorInternus;

  /// No description provided for @detailTargetObturatorExternus.
  ///
  /// In en, this message translates to:
  /// **'Obturator externus'**
  String get detailTargetObturatorExternus;

  /// No description provided for @detailTargetGemellusSuperior.
  ///
  /// In en, this message translates to:
  /// **'Superior gemellus'**
  String get detailTargetGemellusSuperior;

  /// No description provided for @detailTargetGemellusInferior.
  ///
  /// In en, this message translates to:
  /// **'Inferior gemellus'**
  String get detailTargetGemellusInferior;

  /// No description provided for @detailTargetQuadratusFemoris.
  ///
  /// In en, this message translates to:
  /// **'Quadratus femoris'**
  String get detailTargetQuadratusFemoris;

  /// No description provided for @detailTargetAnkleDorsiflexors.
  ///
  /// In en, this message translates to:
  /// **'Ankle dorsiflexors'**
  String get detailTargetAnkleDorsiflexors;

  /// No description provided for @detailTargetLateralFibularis.
  ///
  /// In en, this message translates to:
  /// **'Lateral fibularis muscles'**
  String get detailTargetLateralFibularis;

  /// No description provided for @detailTargetTibialisAnterior.
  ///
  /// In en, this message translates to:
  /// **'Tibialis anterior'**
  String get detailTargetTibialisAnterior;

  /// No description provided for @detailTargetTibialisPosterior.
  ///
  /// In en, this message translates to:
  /// **'Tibialis posterior'**
  String get detailTargetTibialisPosterior;

  /// No description provided for @detailTargetFibularisLongus.
  ///
  /// In en, this message translates to:
  /// **'Fibularis longus'**
  String get detailTargetFibularisLongus;

  /// No description provided for @detailTargetFibularisBrevis.
  ///
  /// In en, this message translates to:
  /// **'Fibularis brevis'**
  String get detailTargetFibularisBrevis;

  /// No description provided for @detailTargetFibularisTertius.
  ///
  /// In en, this message translates to:
  /// **'Fibularis tertius'**
  String get detailTargetFibularisTertius;

  /// No description provided for @detailTargetExtrinsicToeFlexors.
  ///
  /// In en, this message translates to:
  /// **'Extrinsic toe flexors'**
  String get detailTargetExtrinsicToeFlexors;

  /// No description provided for @detailTargetExtrinsicToeExtensors.
  ///
  /// In en, this message translates to:
  /// **'Extrinsic toe extensors'**
  String get detailTargetExtrinsicToeExtensors;

  /// No description provided for @detailTargetFlexorHallucisLongus.
  ///
  /// In en, this message translates to:
  /// **'Flexor hallucis longus'**
  String get detailTargetFlexorHallucisLongus;

  /// No description provided for @detailTargetFlexorDigitorumLongus.
  ///
  /// In en, this message translates to:
  /// **'Flexor digitorum longus'**
  String get detailTargetFlexorDigitorumLongus;

  /// No description provided for @detailTargetExtensorHallucisLongus.
  ///
  /// In en, this message translates to:
  /// **'Extensor hallucis longus'**
  String get detailTargetExtensorHallucisLongus;

  /// No description provided for @detailTargetExtensorDigitorumLongus.
  ///
  /// In en, this message translates to:
  /// **'Extensor digitorum longus'**
  String get detailTargetExtensorDigitorumLongus;

  /// No description provided for @detailTargetIntrinsicFootMuscles.
  ///
  /// In en, this message translates to:
  /// **'Intrinsic foot muscles'**
  String get detailTargetIntrinsicFootMuscles;

  /// No description provided for @detailTargetAbductorHallucis.
  ///
  /// In en, this message translates to:
  /// **'Abductor hallucis'**
  String get detailTargetAbductorHallucis;

  /// No description provided for @detailTargetFlexorHallucisBrevis.
  ///
  /// In en, this message translates to:
  /// **'Flexor hallucis brevis'**
  String get detailTargetFlexorHallucisBrevis;

  /// No description provided for @detailTargetAdductorHallucis.
  ///
  /// In en, this message translates to:
  /// **'Adductor hallucis'**
  String get detailTargetAdductorHallucis;

  /// No description provided for @detailTargetAbductorDigitiMinimiFoot.
  ///
  /// In en, this message translates to:
  /// **'Abductor digiti minimi (foot)'**
  String get detailTargetAbductorDigitiMinimiFoot;

  /// No description provided for @detailTargetFlexorDigitiMinimiBrevisFoot.
  ///
  /// In en, this message translates to:
  /// **'Flexor digiti minimi brevis (foot)'**
  String get detailTargetFlexorDigitiMinimiBrevisFoot;

  /// No description provided for @detailTargetFlexorDigitorumBrevis.
  ///
  /// In en, this message translates to:
  /// **'Flexor digitorum brevis'**
  String get detailTargetFlexorDigitorumBrevis;

  /// No description provided for @detailTargetQuadratusPlantae.
  ///
  /// In en, this message translates to:
  /// **'Quadratus plantae'**
  String get detailTargetQuadratusPlantae;

  /// No description provided for @detailTargetFootLumbricals.
  ///
  /// In en, this message translates to:
  /// **'Foot lumbricals'**
  String get detailTargetFootLumbricals;

  /// No description provided for @detailTargetPlantarInterossei.
  ///
  /// In en, this message translates to:
  /// **'Plantar interossei'**
  String get detailTargetPlantarInterossei;

  /// No description provided for @detailTargetDorsalFootInterossei.
  ///
  /// In en, this message translates to:
  /// **'Dorsal foot interossei'**
  String get detailTargetDorsalFootInterossei;

  /// No description provided for @detailTargetExtensorDigitorumBrevis.
  ///
  /// In en, this message translates to:
  /// **'Extensor digitorum brevis'**
  String get detailTargetExtensorDigitorumBrevis;

  /// No description provided for @detailTargetExtensorHallucisBrevis.
  ///
  /// In en, this message translates to:
  /// **'Extensor hallucis brevis'**
  String get detailTargetExtensorHallucisBrevis;

  /// No description provided for @detailRegionNeck.
  ///
  /// In en, this message translates to:
  /// **'Neck'**
  String get detailRegionNeck;

  /// No description provided for @detailRegionHip.
  ///
  /// In en, this message translates to:
  /// **'Hip'**
  String get detailRegionHip;

  /// No description provided for @detailRegionFoot.
  ///
  /// In en, this message translates to:
  /// **'Lower leg and foot'**
  String get detailRegionFoot;

  /// No description provided for @detailNoMatches.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get detailNoMatches;

  /// No description provided for @detailSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get detailSelected;

  /// No description provided for @detailTargetGastrocnemius.
  ///
  /// In en, this message translates to:
  /// **'Gastrocnemius'**
  String get detailTargetGastrocnemius;

  /// No description provided for @detailManageLabel.
  ///
  /// In en, this message translates to:
  /// **'Rename or delete'**
  String get detailManageLabel;

  /// No description provided for @detailDeleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete label?'**
  String get detailDeleteLabel;

  /// No description provided for @detailDeleteLabelBody.
  ///
  /// In en, this message translates to:
  /// **'{name} is removed from every exercise that uses it. Your workouts stay as they are.'**
  String detailDeleteLabelBody(String name);

  /// No description provided for @detailCustomName.
  ///
  /// In en, this message translates to:
  /// **'{name} (yours)'**
  String detailCustomName(String name);

  /// No description provided for @detailDuplicateName.
  ///
  /// In en, this message translates to:
  /// **'{name} ({index})'**
  String detailDuplicateName(String name, String index);

  /// No description provided for @detailLabelHint.
  ///
  /// In en, this message translates to:
  /// **'Grip, mobility…'**
  String get detailLabelHint;

  /// No description provided for @detailCreateNamed.
  ///
  /// In en, this message translates to:
  /// **'Add “{name}”'**
  String detailCreateNamed(String name);

  /// No description provided for @detailUnclassifiedSets.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 set has no detail yet.} other{{count} sets have no detail yet.}}'**
  String detailUnclassifiedSets(int count);

  /// No description provided for @sleepStageAwake.
  ///
  /// In en, this message translates to:
  /// **'Awake'**
  String get sleepStageAwake;

  /// No description provided for @sleepStageRem.
  ///
  /// In en, this message translates to:
  /// **'REM'**
  String get sleepStageRem;

  /// No description provided for @sleepStageLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get sleepStageLight;

  /// No description provided for @sleepStageDeep.
  ///
  /// In en, this message translates to:
  /// **'Deep'**
  String get sleepStageDeep;

  /// No description provided for @sleepStageAsleep.
  ///
  /// In en, this message translates to:
  /// **'Asleep'**
  String get sleepStageAsleep;

  /// No description provided for @homeGlance.
  ///
  /// In en, this message translates to:
  /// **'Today at a glance'**
  String get homeGlance;

  /// No description provided for @homeGlanceOf.
  ///
  /// In en, this message translates to:
  /// **'of {goal}'**
  String homeGlanceOf(String goal);

  /// No description provided for @recipeHowTo.
  ///
  /// In en, this message translates to:
  /// **'How to make it'**
  String get recipeHowTo;

  /// No description provided for @recipeStepsLabel.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get recipeStepsLabel;

  /// No description provided for @recipeStepsHint.
  ///
  /// In en, this message translates to:
  /// **'One step per line'**
  String get recipeStepsHint;

  /// No description provided for @recipeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String recipeMinutes(int n);

  /// No description provided for @stepsFromBand.
  ///
  /// In en, this message translates to:
  /// **'Mi Band'**
  String get stepsFromBand;

  /// No description provided for @stepsFromPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get stepsFromPhone;

  /// No description provided for @dishMains.
  ///
  /// In en, this message translates to:
  /// **'Lunch and dinner'**
  String get dishMains;

  /// No description provided for @dishShakes.
  ///
  /// In en, this message translates to:
  /// **'Shakes and drinks'**
  String get dishShakes;

  /// No description provided for @dishRow.
  ///
  /// In en, this message translates to:
  /// **'{protein} g protein · {n} min'**
  String dishRow(int protein, int n);

  /// No description provided for @readyMeals.
  ///
  /// In en, this message translates to:
  /// **'Ready meals and shakes'**
  String get readyMeals;

  /// No description provided for @openBandApp.
  ///
  /// In en, this message translates to:
  /// **'Open Mi Fitness'**
  String get openBandApp;

  /// No description provided for @sleepGoal.
  ///
  /// In en, this message translates to:
  /// **'Sleep goal'**
  String get sleepGoal;

  /// No description provided for @stepsPhoneForNow.
  ///
  /// In en, this message translates to:
  /// **'Phone for now'**
  String get stepsPhoneForNow;

  /// No description provided for @helpPlatesA.
  ///
  /// In en, this message translates to:
  /// **'During a workout, tap the weight to see what goes on each side. Your gym’s plates and bar are set in “{places}”.'**
  String helpPlatesA(Object places);

  /// No description provided for @helpWarmupA.
  ///
  /// In en, this message translates to:
  /// **'Yes: open the exercise › {settings} › “{warm}”.'**
  String helpWarmupA(Object settings, Object warm);

  /// No description provided for @bandTitle.
  ///
  /// In en, this message translates to:
  /// **'Mi Band'**
  String get bandTitle;

  /// No description provided for @bandLast.
  ///
  /// In en, this message translates to:
  /// **'Last data {when}'**
  String bandLast(String when);

  /// No description provided for @bandNever.
  ///
  /// In en, this message translates to:
  /// **'Nothing has arrived yet'**
  String get bandNever;

  /// No description provided for @bandJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get bandJustNow;

  /// No description provided for @bandMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} min ago'**
  String bandMinutesAgo(int n);

  /// No description provided for @healthHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Heart rate'**
  String get healthHeartRate;

  /// No description provided for @bandNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get bandNothing;

  /// No description provided for @bandStale.
  ///
  /// In en, this message translates to:
  /// **'No new data since {when}'**
  String bandStale(String when);

  /// No description provided for @bpGuide.
  ///
  /// In en, this message translates to:
  /// **'Follows the US guide (AHA, 2025): normal is under 120/80. Canada’s 2025 guide also counts 130/80 and up as high.'**
  String get bpGuide;

  /// No description provided for @vitalOff.
  ///
  /// In en, this message translates to:
  /// **'Turned off in Health Connect'**
  String get vitalOff;

  /// No description provided for @vitalOffShort.
  ///
  /// In en, this message translates to:
  /// **'Turned off'**
  String get vitalOffShort;

  /// No description provided for @vitalAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get vitalAverage;

  /// No description provided for @vitalDailyAverage.
  ///
  /// In en, this message translates to:
  /// **'{name}, daily average'**
  String vitalDailyAverage(Object name);

  /// No description provided for @foodNameHint.
  ///
  /// In en, this message translates to:
  /// **'Chicken, oats, bread…'**
  String get foodNameHint;

  /// No description provided for @notifSoundFood.
  ///
  /// In en, this message translates to:
  /// **'Fasting'**
  String get notifSoundFood;

  /// No description provided for @shakeCard.
  ///
  /// In en, this message translates to:
  /// **'Your shake'**
  String get shakeCard;

  /// No description provided for @everyDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get everyDay;

  /// No description provided for @healthStress.
  ///
  /// In en, this message translates to:
  /// **'Stress'**
  String get healthStress;

  /// No description provided for @stressRelaxed.
  ///
  /// In en, this message translates to:
  /// **'Relaxed'**
  String get stressRelaxed;

  /// No description provided for @stressMild.
  ///
  /// In en, this message translates to:
  /// **'Mild'**
  String get stressMild;

  /// No description provided for @stressModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get stressModerate;

  /// No description provided for @recoveryNoteStart.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get recoveryNoteStart;

  /// No description provided for @stressSevere.
  ///
  /// In en, this message translates to:
  /// **'Severe'**
  String get stressSevere;

  /// No description provided for @trendWeekly.
  ///
  /// In en, this message translates to:
  /// **'Each point is the average of one week.'**
  String get trendWeekly;

  /// No description provided for @trendWeekOf.
  ///
  /// In en, this message translates to:
  /// **'Week of {date}'**
  String trendWeekOf(Object date);

  /// No description provided for @fullyOffline.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get fullyOffline;

  /// No description provided for @fullyOfflineWhy.
  ///
  /// In en, this message translates to:
  /// **'Everything stays on this phone. It only goes online for your Xiaomi data.'**
  String get fullyOfflineWhy;

  /// No description provided for @mealAiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Works with any chatbot.'**
  String get mealAiSubtitle;

  /// No description provided for @pdfFooter.
  ///
  /// In en, this message translates to:
  /// **'Free and open source'**
  String get pdfFooter;

  /// No description provided for @stepsSetting.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get stepsSetting;

  /// No description provided for @helpStepsA.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Xiaomi on the Health page, or turn on “{row}” in Settings › {section}.'**
  String helpStepsA(String row, String section);

  /// No description provided for @vitalRangeSpo2.
  ///
  /// In en, this message translates to:
  /// **'Most healthy people: 95 to 100% (FDA)'**
  String get vitalRangeSpo2;

  /// No description provided for @vitalRangeHeart.
  ///
  /// In en, this message translates to:
  /// **'Most adults at rest: 60 to 100 bpm, lower if fit (Mayo Clinic)'**
  String get vitalRangeHeart;

  /// No description provided for @vitalRangeBreaths.
  ///
  /// In en, this message translates to:
  /// **'Most adults at rest: 12 to 20 a minute (University of Michigan Health)'**
  String get vitalRangeBreaths;

  /// No description provided for @vitalRangeHrv.
  ///
  /// In en, this message translates to:
  /// **'Compare it with your own usual, not with others.'**
  String get vitalRangeHrv;

  /// No description provided for @vitalNotMedical.
  ///
  /// In en, this message translates to:
  /// **'Your band is not a medical device.'**
  String get vitalNotMedical;

  /// No description provided for @xiaomiAccount.
  ///
  /// In en, this message translates to:
  /// **'Xiaomi account'**
  String get xiaomiAccount;

  /// No description provided for @xiaomiSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Xiaomi'**
  String get xiaomiSignIn;

  /// No description provided for @xiaomiSignInShort.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get xiaomiSignInShort;

  /// No description provided for @xiaomiSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get xiaomiSignOut;

  /// No description provided for @xiaomiSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'What has synced so far stays on this phone.'**
  String get xiaomiSignOutBody;

  /// No description provided for @xiaomiSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get xiaomiSignedIn;

  /// No description provided for @xiaomiAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get xiaomiAgain;

  /// No description provided for @xiaomiSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get xiaomiSyncing;

  /// No description provided for @xiaomiFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t sign in. Try again.'**
  String get xiaomiFailed;

  /// No description provided for @xiaomiOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get xiaomiOffline;

  /// No description provided for @healthUseConnect.
  ///
  /// In en, this message translates to:
  /// **'Use Health Connect'**
  String get healthUseConnect;

  /// No description provided for @xiaomiSigning.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get xiaomiSigning;

  /// No description provided for @fitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Fits your day'**
  String get fitsTitle;

  /// No description provided for @kitchenTitle.
  ///
  /// In en, this message translates to:
  /// **'What can I make?'**
  String get kitchenTitle;

  /// No description provided for @kitchenAll.
  ///
  /// In en, this message translates to:
  /// **'You have everything'**
  String get kitchenAll;

  /// No description provided for @kitchenMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing {food}'**
  String kitchenMissing(String food);

  /// No description provided for @kitchenPick.
  ///
  /// In en, this message translates to:
  /// **'What do you have?'**
  String get kitchenPick;

  /// No description provided for @kitchenHave.
  ///
  /// In en, this message translates to:
  /// **'At home'**
  String get kitchenHave;

  /// No description provided for @kitchenFew.
  ///
  /// In en, this message translates to:
  /// **'Add a few more foods'**
  String get kitchenFew;

  /// No description provided for @kitchenAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask AI with my foods'**
  String get kitchenAsk;

  /// No description provided for @shakeTitle.
  ///
  /// In en, this message translates to:
  /// **'Shake builder'**
  String get shakeTitle;

  /// No description provided for @shakeBlend.
  ///
  /// In en, this message translates to:
  /// **'Blend it'**
  String get shakeBlend;

  /// No description provided for @shakeFull.
  ///
  /// In en, this message translates to:
  /// **'The shaker is full'**
  String get shakeFull;

  /// No description provided for @shakeNamed.
  ///
  /// In en, this message translates to:
  /// **'{flavor} shake'**
  String shakeNamed(String flavor);

  /// No description provided for @shakeSaved.
  ///
  /// In en, this message translates to:
  /// **'Your shakes'**
  String get shakeSaved;

  /// No description provided for @vitaminA.
  ///
  /// In en, this message translates to:
  /// **'Vitamin A'**
  String get vitaminA;

  /// No description provided for @vitaminC.
  ///
  /// In en, this message translates to:
  /// **'Vitamin C'**
  String get vitaminC;

  /// No description provided for @vitaminD.
  ///
  /// In en, this message translates to:
  /// **'Vitamin D'**
  String get vitaminD;

  /// No description provided for @vitaminE.
  ///
  /// In en, this message translates to:
  /// **'Vitamin E'**
  String get vitaminE;

  /// No description provided for @vitaminK.
  ///
  /// In en, this message translates to:
  /// **'Vitamin K'**
  String get vitaminK;

  /// No description provided for @vitaminB1.
  ///
  /// In en, this message translates to:
  /// **'Vitamin B1'**
  String get vitaminB1;

  /// No description provided for @vitaminB2.
  ///
  /// In en, this message translates to:
  /// **'Vitamin B2'**
  String get vitaminB2;

  /// No description provided for @vitaminB3.
  ///
  /// In en, this message translates to:
  /// **'Vitamin B3'**
  String get vitaminB3;

  /// No description provided for @vitaminB6.
  ///
  /// In en, this message translates to:
  /// **'Vitamin B6'**
  String get vitaminB6;

  /// No description provided for @folateLabel.
  ///
  /// In en, this message translates to:
  /// **'Folate'**
  String get folateLabel;

  /// No description provided for @vitaminB12.
  ///
  /// In en, this message translates to:
  /// **'Vitamin B12'**
  String get vitaminB12;

  /// No description provided for @calciumLabel.
  ///
  /// In en, this message translates to:
  /// **'Calcium'**
  String get calciumLabel;

  /// No description provided for @magnesiumLabel.
  ///
  /// In en, this message translates to:
  /// **'Magnesium'**
  String get magnesiumLabel;

  /// No description provided for @phosphorusLabel.
  ///
  /// In en, this message translates to:
  /// **'Phosphorus'**
  String get phosphorusLabel;

  /// No description provided for @zincLabel.
  ///
  /// In en, this message translates to:
  /// **'Zinc'**
  String get zincLabel;

  /// No description provided for @seleniumLabel.
  ///
  /// In en, this message translates to:
  /// **'Selenium'**
  String get seleniumLabel;

  /// No description provided for @vitaminsGroup.
  ///
  /// In en, this message translates to:
  /// **'Vitamins'**
  String get vitaminsGroup;

  /// No description provided for @mineralsGroup.
  ///
  /// In en, this message translates to:
  /// **'Minerals'**
  String get mineralsGroup;

  /// No description provided for @vitaminsLow.
  ///
  /// In en, this message translates to:
  /// **'Low on {name}'**
  String vitaminsLow(String name);

  /// No description provided for @vitaminsHelps.
  ///
  /// In en, this message translates to:
  /// **'{meal} helps'**
  String vitaminsHelps(String meal);

  /// No description provided for @readyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to train'**
  String get readyTitle;

  /// No description provided for @readyHard.
  ///
  /// In en, this message translates to:
  /// **'Train hard'**
  String get readyHard;

  /// No description provided for @readyEasy.
  ///
  /// In en, this message translates to:
  /// **'Go easy'**
  String get readyEasy;

  /// No description provided for @readyRest.
  ///
  /// In en, this message translates to:
  /// **'Rest today'**
  String get readyRest;

  /// No description provided for @readyLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning your normal'**
  String get readyLearning;

  /// No description provided for @readyNoSleep.
  ///
  /// In en, this message translates to:
  /// **'No sleep data yet'**
  String get readyNoSleep;

  /// No description provided for @readyNights.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} nights'**
  String readyNights(int count, int total);

  /// No description provided for @readyWeek.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} nights this week'**
  String readyWeek(int count, int total);

  /// No description provided for @readySleptWell.
  ///
  /// In en, this message translates to:
  /// **'you slept well'**
  String get readySleptWell;

  /// No description provided for @readySleptShort.
  ///
  /// In en, this message translates to:
  /// **'you slept under {hours} hours'**
  String readySleptShort(int hours);

  /// No description provided for @readyHrvUp.
  ///
  /// In en, this message translates to:
  /// **'your HRV is up'**
  String get readyHrvUp;

  /// No description provided for @readyHrvNormal.
  ///
  /// In en, this message translates to:
  /// **'your HRV is normal'**
  String get readyHrvNormal;

  /// No description provided for @readyHrvLow.
  ///
  /// In en, this message translates to:
  /// **'your HRV is low'**
  String get readyHrvLow;

  /// No description provided for @readyRestingDown.
  ///
  /// In en, this message translates to:
  /// **'your resting heart rate is down'**
  String get readyRestingDown;

  /// No description provided for @readyRestingNormal.
  ///
  /// In en, this message translates to:
  /// **'your resting heart rate is normal'**
  String get readyRestingNormal;

  /// No description provided for @readyRestingUp.
  ///
  /// In en, this message translates to:
  /// **'your resting heart rate is up'**
  String get readyRestingUp;

  /// No description provided for @readyTired.
  ///
  /// In en, this message translates to:
  /// **'your muscles are still recovering'**
  String get readyTired;

  /// No description provided for @readyOne.
  ///
  /// In en, this message translates to:
  /// **'{first}.'**
  String readyOne(String first);

  /// No description provided for @readyAnd.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}.'**
  String readyAnd(String first, String second);

  /// No description provided for @readyBut.
  ///
  /// In en, this message translates to:
  /// **'{first}, but {second}.'**
  String readyBut(String first, String second);

  /// No description provided for @readyHrv.
  ///
  /// In en, this message translates to:
  /// **'HRV'**
  String get readyHrv;

  /// No description provided for @readyResting.
  ///
  /// In en, this message translates to:
  /// **'Resting'**
  String get readyResting;

  /// No description provided for @amountCount.
  ///
  /// In en, this message translates to:
  /// **'{amount} {noun}'**
  String amountCount(String amount, String noun);

  /// No description provided for @amountTsp.
  ///
  /// In en, this message translates to:
  /// **'{amount} tsp'**
  String amountTsp(String amount);

  /// No description provided for @amountTbsp.
  ///
  /// In en, this message translates to:
  /// **'{amount} tbsp'**
  String amountTbsp(String amount);

  /// No description provided for @xiaomiOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening Xiaomi…'**
  String get xiaomiOpening;

  /// No description provided for @xiaomiWaiting.
  ///
  /// In en, this message translates to:
  /// **'Finish on Xiaomi’s page'**
  String get xiaomiWaiting;

  /// No description provided for @xiaomiFirstSync.
  ///
  /// In en, this message translates to:
  /// **'Getting your last {days} days…'**
  String xiaomiFirstSync(int days);

  /// No description provided for @xiaomiSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced {when}'**
  String xiaomiSynced(String when);

  /// No description provided for @xiaomiSyncTrouble.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t sync with Xiaomi'**
  String get xiaomiSyncTrouble;

  /// No description provided for @xiaomiSee.
  ///
  /// In en, this message translates to:
  /// **'See'**
  String get xiaomiSee;

  /// No description provided for @xiaomiStages.
  ///
  /// In en, this message translates to:
  /// **'Sleep stages'**
  String get xiaomiStages;

  /// No description provided for @xiaomiBreathing.
  ///
  /// In en, this message translates to:
  /// **'Breathing'**
  String get xiaomiBreathing;

  /// No description provided for @xiaomiRestingShort.
  ///
  /// In en, this message translates to:
  /// **'Resting HR'**
  String get xiaomiRestingShort;

  /// No description provided for @xiaomiAddsThese.
  ///
  /// In en, this message translates to:
  /// **'Adds these from your Mi Band'**
  String get xiaomiAddsThese;

  /// No description provided for @xiaomiGot.
  ///
  /// In en, this message translates to:
  /// **'Got your Xiaomi data'**
  String get xiaomiGot;

  /// No description provided for @xiaomiNone.
  ///
  /// In en, this message translates to:
  /// **'No data on Xiaomi yet'**
  String get xiaomiNone;

  /// No description provided for @xiaomiBusyNow.
  ///
  /// In en, this message translates to:
  /// **'Xiaomi is busy. Trying again soon.'**
  String get xiaomiBusyNow;

  /// No description provided for @bandFree.
  ///
  /// In en, this message translates to:
  /// **'Let Mi Fitness sync by itself'**
  String get bandFree;

  /// No description provided for @bandFreeHint.
  ///
  /// In en, this message translates to:
  /// **'Set Battery to Unrestricted'**
  String get bandFreeHint;

  /// No description provided for @bandFreeOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get bandFreeOpen;

  /// No description provided for @xiaomiNoneHint.
  ///
  /// In en, this message translates to:
  /// **'Turn on Sync with the cloud in Mi Fitness'**
  String get xiaomiNoneHint;

  /// No description provided for @xiaomiClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get xiaomiClose;

  /// No description provided for @healthUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String healthUpdated(String time);

  /// No description provided for @healthUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get healthUpdating;

  /// No description provided for @healthGroupVitals.
  ///
  /// In en, this message translates to:
  /// **'Body'**
  String get healthGroupVitals;

  /// No description provided for @zoneLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get zoneLow;

  /// No description provided for @zoneBelow.
  ///
  /// In en, this message translates to:
  /// **'Below normal'**
  String get zoneBelow;

  /// No description provided for @zoneNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get zoneNormal;

  /// No description provided for @zoneHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get zoneHigh;

  /// No description provided for @zoneSlow.
  ///
  /// In en, this message translates to:
  /// **'Slow'**
  String get zoneSlow;

  /// No description provided for @zoneFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get zoneFast;

  /// No description provided for @zoneLower.
  ///
  /// In en, this message translates to:
  /// **'Lower'**
  String get zoneLower;

  /// No description provided for @zoneUsual.
  ///
  /// In en, this message translates to:
  /// **'Usual'**
  String get zoneUsual;

  /// No description provided for @zoneHigher.
  ///
  /// In en, this message translates to:
  /// **'Higher'**
  String get zoneHigher;

  /// No description provided for @zoneShort.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get zoneShort;

  /// No description provided for @zoneEnough.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get zoneEnough;

  /// No description provided for @zoneLong.
  ///
  /// In en, this message translates to:
  /// **'Long'**
  String get zoneLong;

  /// No description provided for @dayNone.
  ///
  /// In en, this message translates to:
  /// **'No readings this day'**
  String get dayNone;

  /// No description provided for @dayFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this day'**
  String get dayFailed;

  /// No description provided for @healthLast30.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get healthLast30;

  /// No description provided for @healthOxygen.
  ///
  /// In en, this message translates to:
  /// **'Oxygen'**
  String get healthOxygen;

  /// No description provided for @sleepNoStages.
  ///
  /// In en, this message translates to:
  /// **'No stages for this night'**
  String get sleepNoStages;

  /// No description provided for @weekAvg.
  ///
  /// In en, this message translates to:
  /// **'avg {value}'**
  String weekAvg(String value);

  /// No description provided for @stepsGoalHit.
  ///
  /// In en, this message translates to:
  /// **'{hit} of {days, plural, =1{1 day} other{{days} days}}'**
  String stepsGoalHit(int hit, int days);

  /// No description provided for @vitalAbout.
  ///
  /// In en, this message translates to:
  /// **'What’s normal'**
  String get vitalAbout;

  /// No description provided for @sleepNap.
  ///
  /// In en, this message translates to:
  /// **'Nap'**
  String get sleepNap;

  /// No description provided for @goalsAuto.
  ///
  /// In en, this message translates to:
  /// **'From your weight, height and age'**
  String get goalsAuto;

  /// No description provided for @basedOn.
  ///
  /// In en, this message translates to:
  /// **'ORIGINAL APP'**
  String get basedOn;

  /// No description provided for @basedOnGymmane.
  ///
  /// In en, this message translates to:
  /// **'Based on GymMane by InlitX'**
  String get basedOnGymmane;

  /// No description provided for @fewerOptions.
  ///
  /// In en, this message translates to:
  /// **'Fewer options'**
  String get fewerOptions;

  /// No description provided for @dataPartLost.
  ///
  /// In en, this message translates to:
  /// **'Some data couldn’t be opened. A copy is kept.'**
  String get dataPartLost;

  /// No description provided for @saveTrouble.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save. Is your phone’s storage full?'**
  String get saveTrouble;

  /// No description provided for @workoutHeartComing.
  ///
  /// In en, this message translates to:
  /// **'Getting your heart rate…'**
  String get workoutHeartComing;

  /// No description provided for @bandLive.
  ///
  /// In en, this message translates to:
  /// **'Live heart rate'**
  String get bandLive;

  /// No description provided for @bandLiveHint.
  ///
  /// In en, this message translates to:
  /// **'On the band: Settings › Share HR'**
  String get bandLiveHint;

  /// No description provided for @bandLiveFind.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get bandLiveFind;

  /// No description provided for @bandLiveNow.
  ///
  /// In en, this message translates to:
  /// **'{bpm} bpm now'**
  String bandLiveNow(int bpm);

  /// No description provided for @bandTurnOn.
  ///
  /// In en, this message translates to:
  /// **'On the band: {app} › swipe up › {setting}'**
  String bandTurnOn(String app, String setting);

  /// No description provided for @bandSetHrv.
  ///
  /// In en, this message translates to:
  /// **'Sleep HRV'**
  String get bandSetHrv;

  /// No description provided for @bandSetBreaths.
  ///
  /// In en, this message translates to:
  /// **'Breathing rate monitoring'**
  String get bandSetBreaths;

  /// No description provided for @bandSetStages.
  ///
  /// In en, this message translates to:
  /// **'Advanced monitoring'**
  String get bandSetStages;

  /// No description provided for @bandSetStress.
  ///
  /// In en, this message translates to:
  /// **'All-day monitoring'**
  String get bandSetStress;

  /// No description provided for @bandSetHeart.
  ///
  /// In en, this message translates to:
  /// **'Continuous monitoring'**
  String get bandSetHeart;

  /// No description provided for @bandLiveOff.
  ///
  /// In en, this message translates to:
  /// **'Turn on Bluetooth'**
  String get bandLiveOff;

  /// No description provided for @sleepAverage.
  ///
  /// In en, this message translates to:
  /// **'{time} avg'**
  String sleepAverage(String time);

  /// No description provided for @sleepWithNap.
  ///
  /// In en, this message translates to:
  /// **'with a {time} nap'**
  String sleepWithNap(String time);

  /// No description provided for @sleepWithNapAn.
  ///
  /// In en, this message translates to:
  /// **'with an {time} nap'**
  String sleepWithNapAn(String time);

  /// No description provided for @levelTitle.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get levelTitle;

  /// No description provided for @levelEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get levelEasy;

  /// No description provided for @levelMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get levelMedium;

  /// No description provided for @levelHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get levelHard;

  /// No description provided for @doseMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String doseMinutes(int minutes);

  /// No description provided for @doseSides.
  ///
  /// In en, this message translates to:
  /// **'{dose} each side'**
  String doseSides(String dose);

  /// No description provided for @minutesLeft.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min left'**
  String minutesLeft(int minutes);

  /// No description provided for @setNow.
  ///
  /// In en, this message translates to:
  /// **'Set {n} of {total}'**
  String setNow(int n, int total);

  /// No description provided for @warmupNow.
  ///
  /// In en, this message translates to:
  /// **'Warm-up {n} of {total}'**
  String warmupNow(int n, int total);

  /// No description provided for @nextSet.
  ///
  /// In en, this message translates to:
  /// **'Next: set {n} of {total}'**
  String nextSet(int n, int total);

  /// No description provided for @nextWarmup.
  ///
  /// In en, this message translates to:
  /// **'Next: warm-up {n} of {total}'**
  String nextWarmup(int n, int total);

  /// No description provided for @nextMove.
  ///
  /// In en, this message translates to:
  /// **'Next: {name}'**
  String nextMove(String name);

  /// No description provided for @leftSide.
  ///
  /// In en, this message translates to:
  /// **'Left side'**
  String get leftSide;

  /// No description provided for @rightSide.
  ///
  /// In en, this message translates to:
  /// **'Right side'**
  String get rightSide;

  /// No description provided for @rightSideNext.
  ///
  /// In en, this message translates to:
  /// **'Right side next'**
  String get rightSideNext;

  /// No description provided for @backOneSet.
  ///
  /// In en, this message translates to:
  /// **'Back one set'**
  String get backOneSet;

  /// No description provided for @skipAhead.
  ///
  /// In en, this message translates to:
  /// **'Skip ahead'**
  String get skipAhead;

  /// No description provided for @changeWeight.
  ///
  /// In en, this message translates to:
  /// **'Change the weight'**
  String get changeWeight;

  /// No description provided for @changeTime.
  ///
  /// In en, this message translates to:
  /// **'Change the time'**
  String get changeTime;

  /// No description provided for @doneOf.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String doneOf(int done, int total);

  /// No description provided for @endWorkout.
  ///
  /// In en, this message translates to:
  /// **'End workout'**
  String get endWorkout;

  /// No description provided for @twoMuscles.
  ///
  /// In en, this message translates to:
  /// **'{a} and {b}'**
  String twoMuscles(String a, String b);

  /// No description provided for @yourWorkout.
  ///
  /// In en, this message translates to:
  /// **'Your workout'**
  String get yourWorkout;

  /// No description provided for @fullBody.
  ///
  /// In en, this message translates to:
  /// **'Full body'**
  String get fullBody;

  /// No description provided for @removePick.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removePick;

  /// No description provided for @swapNamed.
  ///
  /// In en, this message translates to:
  /// **'Swap {name}'**
  String swapNamed(String name);

  /// No description provided for @doseOnce.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String doseOnce(int seconds);

  /// No description provided for @helpLevelQ.
  ///
  /// In en, this message translates to:
  /// **'What do Easy, Medium and Hard change?'**
  String get helpLevelQ;

  /// No description provided for @helpLevelA.
  ///
  /// In en, this message translates to:
  /// **'How many sets you do and how long each one lasts. Pick one before you start.'**
  String get helpLevelA;

  /// No description provided for @helpRepsQ.
  ///
  /// In en, this message translates to:
  /// **'How are my reps counted?'**
  String get helpRepsQ;

  /// No description provided for @helpRepsA.
  ///
  /// In en, this message translates to:
  /// **'By sets, you do the reps you see and tap Continue. By time, the drawing sets the pace: about one rep every 4 seconds with weights and every 3 without.'**
  String get helpRepsA;

  /// No description provided for @helpLbA.
  ///
  /// In en, this message translates to:
  /// **'Yes: open the exercise › {settings} › “{option}”.'**
  String helpLbA(String settings, String option);

  /// No description provided for @exerciseUnitHint.
  ///
  /// In en, this message translates to:
  /// **'For weights marked in {unit}'**
  String exerciseUnitHint(String unit);

  /// No description provided for @effortRowHint.
  ///
  /// In en, this message translates to:
  /// **'When you add a past workout'**
  String get effortRowHint;

  /// No description provided for @dayMorning.
  ///
  /// In en, this message translates to:
  /// **'morning'**
  String get dayMorning;

  /// No description provided for @dayAfternoon.
  ///
  /// In en, this message translates to:
  /// **'afternoon'**
  String get dayAfternoon;

  /// No description provided for @dayEvening.
  ///
  /// In en, this message translates to:
  /// **'evening'**
  String get dayEvening;

  /// No description provided for @dayNight.
  ///
  /// In en, this message translates to:
  /// **'night'**
  String get dayNight;

  /// No description provided for @restTonight.
  ///
  /// In en, this message translates to:
  /// **'Tonight'**
  String get restTonight;

  /// No description provided for @restToday.
  ///
  /// In en, this message translates to:
  /// **'This {part}'**
  String restToday(String part);

  /// No description provided for @restTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow {part}'**
  String restTomorrow(String part);

  /// No description provided for @restOnDay.
  ///
  /// In en, this message translates to:
  /// **'{day} {part}'**
  String restOnDay(String day, String part);

  /// No description provided for @restReadyNow.
  ///
  /// In en, this message translates to:
  /// **'Ready now'**
  String get restReadyNow;

  /// No description provided for @restReadyAt.
  ///
  /// In en, this message translates to:
  /// **'Ready {when}'**
  String restReadyAt(String when);

  /// No description provided for @restHours.
  ///
  /// In en, this message translates to:
  /// **'{h} h'**
  String restHours(int h);

  /// No description provided for @restMore.
  ///
  /// In en, this message translates to:
  /// **'+{h} h'**
  String restMore(int h);

  /// No description provided for @restNoExtra.
  ///
  /// In en, this message translates to:
  /// **'No extra time'**
  String get restNoExtra;

  /// No description provided for @restBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic rest'**
  String get restBasic;

  /// No description provided for @restWorkout.
  ///
  /// In en, this message translates to:
  /// **'{level} workout'**
  String restWorkout(String level);

  /// No description provided for @restHelped.
  ///
  /// In en, this message translates to:
  /// **'Only helped'**
  String get restHelped;

  /// No description provided for @restHelpedMuscle.
  ///
  /// In en, this message translates to:
  /// **'Only helped your {muscle}'**
  String restHelpedMuscle(String muscle);

  /// No description provided for @restLegs.
  ///
  /// In en, this message translates to:
  /// **'Legs need longer'**
  String get restLegs;

  /// No description provided for @restSlept.
  ///
  /// In en, this message translates to:
  /// **'Slept {time} h'**
  String restSlept(String time);

  /// No description provided for @restProtein.
  ///
  /// In en, this message translates to:
  /// **'{g} g protein'**
  String restProtein(int g);

  /// No description provided for @restMost.
  ///
  /// In en, this message translates to:
  /// **'Longest wait'**
  String get restMost;

  /// No description provided for @restNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get restNow;

  /// No description provided for @recoveryStretches.
  ///
  /// In en, this message translates to:
  /// **'Stretches'**
  String get recoveryStretches;

  /// No description provided for @recoveryPast.
  ///
  /// In en, this message translates to:
  /// **'Past sessions'**
  String get recoveryPast;

  /// No description provided for @monthTab.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get monthTab;

  /// No description provided for @yearTab.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get yearTab;

  /// No description provided for @trainDaysOf.
  ///
  /// In en, this message translates to:
  /// **'{n} of {goal, plural, one{1 day} other{{goal} days}}'**
  String trainDaysOf(int n, int goal);

  /// No description provided for @trainWorkouts.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 workout} other{{n} workouts}}'**
  String trainWorkouts(int n);

  /// No description provided for @muscleNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet: {names}'**
  String muscleNotYet(String names);

  /// No description provided for @gridWeeks.
  ///
  /// In en, this message translates to:
  /// **'{n} weeks'**
  String gridWeeks(int n);

  /// No description provided for @gridRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get gridRest;

  /// No description provided for @gridWorkout.
  ///
  /// In en, this message translates to:
  /// **'Workout'**
  String get gridWorkout;

  /// No description provided for @progressStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get progressStrength;

  /// No description provided for @progressRecords.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 record} other{{n} records}}'**
  String progressRecords(int n);

  /// No description provided for @progressBody.
  ///
  /// In en, this message translates to:
  /// **'Body'**
  String get progressBody;

  /// No description provided for @progressPast.
  ///
  /// In en, this message translates to:
  /// **'Past workouts'**
  String get progressPast;

  /// No description provided for @progressPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get progressPhotos;

  /// No description provided for @progressAllRecords.
  ///
  /// In en, this message translates to:
  /// **'All records'**
  String get progressAllRecords;

  /// No description provided for @progressLifted.
  ///
  /// In en, this message translates to:
  /// **'Lifted this month'**
  String get progressLifted;

  /// No description provided for @progressNotes.
  ///
  /// In en, this message translates to:
  /// **'What stands out'**
  String get progressNotes;

  /// No description provided for @muscleGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get muscleGoalsTitle;

  /// No description provided for @muscleGoalsOf.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total} met'**
  String muscleGoalsOf(int n, int total);

  /// No description provided for @muscleCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 muscle} other{{n} muscles}}'**
  String muscleCount(int n);

  /// No description provided for @mealRecipe.
  ///
  /// In en, this message translates to:
  /// **'Recipe'**
  String get mealRecipe;

  /// No description provided for @shakeBuildOne.
  ///
  /// In en, this message translates to:
  /// **'Build one'**
  String get shakeBuildOne;

  /// No description provided for @ideasTitle.
  ///
  /// In en, this message translates to:
  /// **'Meal ideas'**
  String get ideasTitle;

  /// No description provided for @ideasFit.
  ///
  /// In en, this message translates to:
  /// **'{n} fit today'**
  String ideasFit(int n);

  /// No description provided for @ideasNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing more fits today'**
  String get ideasNone;

  /// No description provided for @ideasHave.
  ///
  /// In en, this message translates to:
  /// **'What I have'**
  String get ideasHave;

  /// No description provided for @aDay.
  ///
  /// In en, this message translates to:
  /// **'a day'**
  String get aDay;

  /// No description provided for @pageSettings.
  ///
  /// In en, this message translates to:
  /// **'Page settings'**
  String get pageSettings;

  /// No description provided for @scanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode'**
  String get scanBarcode;

  /// No description provided for @removeOne.
  ///
  /// In en, this message translates to:
  /// **'One less'**
  String get removeOne;

  /// No description provided for @addFood.
  ///
  /// In en, this message translates to:
  /// **'Add food'**
  String get addFood;

  /// No description provided for @foodDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get foodDetails;

  /// No description provided for @shakeTile.
  ///
  /// In en, this message translates to:
  /// **'Shake'**
  String get shakeTile;

  /// No description provided for @moreFoods.
  ///
  /// In en, this message translates to:
  /// **'More foods'**
  String get moreFoods;

  /// No description provided for @bodyMapHelp.
  ///
  /// In en, this message translates to:
  /// **'The colours'**
  String get bodyMapHelp;

  /// No description provided for @bodyMapMost.
  ///
  /// In en, this message translates to:
  /// **'Worked the longest'**
  String get bodyMapMost;

  /// No description provided for @bodyMapLess.
  ///
  /// In en, this message translates to:
  /// **'Worked less'**
  String get bodyMapLess;

  /// No description provided for @bodyMapNone.
  ///
  /// In en, this message translates to:
  /// **'Not worked yet'**
  String get bodyMapNone;

  /// No description provided for @bodyMapMinutes.
  ///
  /// In en, this message translates to:
  /// **'{muscle} {time} is how long your exercises worked it. A muscle that only helps counts for half the time.'**
  String bodyMapMinutes(String muscle, String time);

  /// No description provided for @breatheMinute.
  ///
  /// In en, this message translates to:
  /// **'Breathe for a minute'**
  String get breatheMinute;

  /// No description provided for @trendUp.
  ///
  /// In en, this message translates to:
  /// **'Going up in this period'**
  String get trendUp;

  /// No description provided for @trendDown.
  ///
  /// In en, this message translates to:
  /// **'Going down in this period'**
  String get trendDown;

  /// No description provided for @startNow.
  ///
  /// In en, this message translates to:
  /// **'Start now'**
  String get startNow;

  /// No description provided for @startNowHint.
  ///
  /// In en, this message translates to:
  /// **'Just this exercise'**
  String get startNowHint;

  /// No description provided for @startAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to the workout'**
  String get startAdd;

  /// No description provided for @startAddHint.
  ///
  /// In en, this message translates to:
  /// **'It goes into the workout you have open'**
  String get startAddHint;

  /// No description provided for @exactGrams.
  ///
  /// In en, this message translates to:
  /// **'Exact grams'**
  String get exactGrams;

  /// No description provided for @fastHowLong.
  ///
  /// In en, this message translates to:
  /// **'How long?'**
  String get fastHowLong;

  /// No description provided for @fastUntil.
  ///
  /// In en, this message translates to:
  /// **'hours, until {time}'**
  String fastUntil(String time);

  /// No description provided for @fastReachedAt.
  ///
  /// In en, this message translates to:
  /// **'hours, reached at {time}'**
  String fastReachedAt(String time);

  /// No description provided for @fastFromNow.
  ///
  /// In en, this message translates to:
  /// **'From now'**
  String get fastFromNow;

  /// No description provided for @fastFromMeal.
  ///
  /// In en, this message translates to:
  /// **'From your last meal'**
  String get fastFromMeal;

  /// No description provided for @recapMore.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{And one more} other{And {n} more}}'**
  String recapMore(int n);

  /// No description provided for @exerciseOf.
  ///
  /// In en, this message translates to:
  /// **'Exercise {n} of {total}'**
  String exerciseOf(int n, int total);

  /// No description provided for @didFewer.
  ///
  /// In en, this message translates to:
  /// **'I did fewer'**
  String get didFewer;

  /// No description provided for @howManyDid.
  ///
  /// In en, this message translates to:
  /// **'How many did you do?'**
  String get howManyDid;

  /// No description provided for @skipSet.
  ///
  /// In en, this message translates to:
  /// **'Skip this set'**
  String get skipSet;

  /// No description provided for @endAsk.
  ///
  /// In en, this message translates to:
  /// **'End workout?'**
  String get endAsk;

  /// No description provided for @endHard.
  ///
  /// In en, this message translates to:
  /// **'It’s too hard'**
  String get endHard;

  /// No description provided for @endTime.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get endTime;

  /// No description provided for @endSick.
  ///
  /// In en, this message translates to:
  /// **'I’m sick'**
  String get endSick;

  /// No description provided for @endJust.
  ///
  /// In en, this message translates to:
  /// **'Just stopping'**
  String get endJust;

  /// No description provided for @endLater.
  ///
  /// In en, this message translates to:
  /// **'Finish it later today'**
  String get endLater;

  /// No description provided for @endGetWell.
  ///
  /// In en, this message translates to:
  /// **'Get well first'**
  String get endGetWell;

  /// No description provided for @endDoctor.
  ///
  /// In en, this message translates to:
  /// **'Chest pain or dizzy? Get medical help now.'**
  String get endDoctor;

  /// No description provided for @endCounts.
  ///
  /// In en, this message translates to:
  /// **'What you did counts'**
  String get endCounts;

  /// No description provided for @allDone.
  ///
  /// In en, this message translates to:
  /// **'All done'**
  String get allDone;

  /// No description provided for @loggedLine.
  ///
  /// In en, this message translates to:
  /// **'Logged'**
  String get loggedLine;

  /// No description provided for @minutesUnit.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get minutesUnit;

  /// No description provided for @repsUnit.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{rep} other{reps}}'**
  String repsUnit(int n);

  /// No description provided for @setsUnit.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{set} other{sets}}'**
  String setsUnit(int n);

  /// No description provided for @movesUnit.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{move} other{moves}}'**
  String movesUnit(int n);

  /// No description provided for @setsDone.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} set done} other{{n} sets done}}'**
  String setsDone(int n);

  /// No description provided for @mainlyMuscle.
  ///
  /// In en, this message translates to:
  /// **'Mainly {muscle}'**
  String mainlyMuscle(String muscle);

  /// No description provided for @shareIt.
  ///
  /// In en, this message translates to:
  /// **'Share it'**
  String get shareIt;

  /// No description provided for @saveChangesShort.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChangesShort;

  /// No description provided for @nextNamed.
  ///
  /// In en, this message translates to:
  /// **'Next: {name}'**
  String nextNamed(String name);

  /// No description provided for @tryNamed.
  ///
  /// In en, this message translates to:
  /// **'Try {name}'**
  String tryNamed(String name);

  /// No description provided for @changeIt.
  ///
  /// In en, this message translates to:
  /// **'Change it'**
  String get changeIt;

  /// No description provided for @goBy.
  ///
  /// In en, this message translates to:
  /// **'Go by'**
  String get goBy;

  /// No description provided for @bySetsShort.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get bySetsShort;

  /// No description provided for @byTimeShort.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get byTimeShort;

  /// No description provided for @repsShort.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get repsShort;

  /// No description provided for @weightShort.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get weightShort;

  /// No description provided for @mostWork.
  ///
  /// In en, this message translates to:
  /// **'Most of the work'**
  String get mostWork;

  /// No description provided for @someWork.
  ///
  /// In en, this message translates to:
  /// **'Some of the work'**
  String get someWork;

  /// No description provided for @noWork.
  ///
  /// In en, this message translates to:
  /// **'Not trained here'**
  String get noWork;

  /// No description provided for @heatMost.
  ///
  /// In en, this message translates to:
  /// **'Most'**
  String get heatMost;

  /// No description provided for @heatSome.
  ///
  /// In en, this message translates to:
  /// **'Some'**
  String get heatSome;

  /// No description provided for @archivedShort.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archivedShort;

  /// No description provided for @stepsMore.
  ///
  /// In en, this message translates to:
  /// **'More about it'**
  String get stepsMore;

  /// No description provided for @editShort.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editShort;

  /// No description provided for @familyPush.
  ///
  /// In en, this message translates to:
  /// **'Push'**
  String get familyPush;

  /// No description provided for @familyPull.
  ///
  /// In en, this message translates to:
  /// **'Pull'**
  String get familyPull;

  /// No description provided for @familyLegs.
  ///
  /// In en, this message translates to:
  /// **'Legs'**
  String get familyLegs;

  /// No description provided for @familyCore.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get familyCore;

  /// No description provided for @workoutsGoBy.
  ///
  /// In en, this message translates to:
  /// **'Workouts go by'**
  String get workoutsGoBy;

  /// No description provided for @aboutMinutes.
  ///
  /// In en, this message translates to:
  /// **'about {minutes} min'**
  String aboutMinutes(int minutes);

  /// No description provided for @itemMat.
  ///
  /// In en, this message translates to:
  /// **'Mat'**
  String get itemMat;

  /// No description provided for @itemChair.
  ///
  /// In en, this message translates to:
  /// **'Chair'**
  String get itemChair;

  /// No description provided for @itemPack.
  ///
  /// In en, this message translates to:
  /// **'Backpack'**
  String get itemPack;

  /// No description provided for @itemBand.
  ///
  /// In en, this message translates to:
  /// **'Resistance band'**
  String get itemBand;

  /// No description provided for @itemDumb.
  ///
  /// In en, this message translates to:
  /// **'Dumbbells'**
  String get itemDumb;

  /// No description provided for @itemBar.
  ///
  /// In en, this message translates to:
  /// **'Pull-up bar'**
  String get itemBar;

  /// No description provided for @itemBigtable.
  ///
  /// In en, this message translates to:
  /// **'Heavy table that can’t tip'**
  String get itemBigtable;

  /// No description provided for @itemPbench.
  ///
  /// In en, this message translates to:
  /// **'Park bench'**
  String get itemPbench;

  /// No description provided for @itemDip.
  ///
  /// In en, this message translates to:
  /// **'Dip bars'**
  String get itemDip;

  /// No description provided for @itemBench.
  ///
  /// In en, this message translates to:
  /// **'Bench'**
  String get itemBench;

  /// No description provided for @itemBarbell.
  ///
  /// In en, this message translates to:
  /// **'Barbell'**
  String get itemBarbell;

  /// No description provided for @itemCable.
  ///
  /// In en, this message translates to:
  /// **'Cable machine'**
  String get itemCable;

  /// No description provided for @itemPulldown.
  ///
  /// In en, this message translates to:
  /// **'Lat pulldown'**
  String get itemPulldown;

  /// No description provided for @itemLegpress.
  ///
  /// In en, this message translates to:
  /// **'Leg press'**
  String get itemLegpress;

  /// No description provided for @itemKettle.
  ///
  /// In en, this message translates to:
  /// **'Kettlebell'**
  String get itemKettle;

  /// No description provided for @itemRope.
  ///
  /// In en, this message translates to:
  /// **'Jump rope'**
  String get itemRope;

  /// No description provided for @itemRings.
  ///
  /// In en, this message translates to:
  /// **'Rings'**
  String get itemRings;

  /// No description provided for @itemBox.
  ///
  /// In en, this message translates to:
  /// **'Box or step'**
  String get itemBox;

  /// No description provided for @itemBall.
  ///
  /// In en, this message translates to:
  /// **'Exercise ball'**
  String get itemBall;

  /// No description provided for @itemVest.
  ///
  /// In en, this message translates to:
  /// **'Weight vest'**
  String get itemVest;

  /// No description provided for @itemPlate.
  ///
  /// In en, this message translates to:
  /// **'Weight plates'**
  String get itemPlate;

  /// No description provided for @itemSmith.
  ///
  /// In en, this message translates to:
  /// **'Smith machine'**
  String get itemSmith;

  /// No description provided for @itemLegcurl.
  ///
  /// In en, this message translates to:
  /// **'Leg curl machine'**
  String get itemLegcurl;

  /// No description provided for @itemLegext.
  ///
  /// In en, this message translates to:
  /// **'Leg extension machine'**
  String get itemLegext;

  /// No description provided for @itemRower.
  ///
  /// In en, this message translates to:
  /// **'Rowing machine'**
  String get itemRower;

  /// No description provided for @itemEz.
  ///
  /// In en, this message translates to:
  /// **'EZ bar'**
  String get itemEz;

  /// No description provided for @itemTreadmill.
  ///
  /// In en, this message translates to:
  /// **'Treadmill'**
  String get itemTreadmill;

  /// No description provided for @itemBike.
  ///
  /// In en, this message translates to:
  /// **'Exercise bike'**
  String get itemBike;

  /// No description provided for @itemElliptical.
  ///
  /// In en, this message translates to:
  /// **'Elliptical'**
  String get itemElliptical;

  /// No description provided for @itemStairs.
  ///
  /// In en, this message translates to:
  /// **'Stair machine'**
  String get itemStairs;

  /// No description provided for @itemSki.
  ///
  /// In en, this message translates to:
  /// **'Ski machine'**
  String get itemSki;

  /// No description provided for @itemAirbike.
  ///
  /// In en, this message translates to:
  /// **'Air bike'**
  String get itemAirbike;

  /// No description provided for @itemClimber.
  ///
  /// In en, this message translates to:
  /// **'Vertical climber'**
  String get itemClimber;

  /// No description provided for @itemSwimbench.
  ///
  /// In en, this message translates to:
  /// **'Swim bench'**
  String get itemSwimbench;

  /// No description provided for @itemChestpress.
  ///
  /// In en, this message translates to:
  /// **'Chest press machine'**
  String get itemChestpress;

  /// No description provided for @itemShoulderpress.
  ///
  /// In en, this message translates to:
  /// **'Shoulder press machine'**
  String get itemShoulderpress;

  /// No description provided for @itemPecdeck.
  ///
  /// In en, this message translates to:
  /// **'Pec deck'**
  String get itemPecdeck;

  /// No description provided for @itemHipmachine.
  ///
  /// In en, this message translates to:
  /// **'Hip machine'**
  String get itemHipmachine;

  /// No description provided for @itemCalf.
  ///
  /// In en, this message translates to:
  /// **'Calf raise machine'**
  String get itemCalf;

  /// No description provided for @itemHack.
  ///
  /// In en, this message translates to:
  /// **'Hack squat machine'**
  String get itemHack;

  /// No description provided for @itemBeltsquat.
  ///
  /// In en, this message translates to:
  /// **'Belt squat machine'**
  String get itemBeltsquat;

  /// No description provided for @itemKickback.
  ///
  /// In en, this message translates to:
  /// **'Glute kickback machine'**
  String get itemKickback;

  /// No description provided for @itemBackext.
  ///
  /// In en, this message translates to:
  /// **'Back extension bench'**
  String get itemBackext;

  /// No description provided for @itemPreacher.
  ///
  /// In en, this message translates to:
  /// **'Preacher bench'**
  String get itemPreacher;

  /// No description provided for @itemAssist.
  ///
  /// In en, this message translates to:
  /// **'Assisted pull-up machine'**
  String get itemAssist;

  /// No description provided for @itemRowmachine.
  ///
  /// In en, this message translates to:
  /// **'Row machine'**
  String get itemRowmachine;

  /// No description provided for @itemLateral.
  ///
  /// In en, this message translates to:
  /// **'Lateral raise machine'**
  String get itemLateral;

  /// No description provided for @itemCurlmachine.
  ///
  /// In en, this message translates to:
  /// **'Biceps curl machine'**
  String get itemCurlmachine;

  /// No description provided for @itemTrimachine.
  ///
  /// In en, this message translates to:
  /// **'Triceps machine'**
  String get itemTrimachine;

  /// No description provided for @itemRevhyper.
  ///
  /// In en, this message translates to:
  /// **'Reverse hyper machine'**
  String get itemRevhyper;

  /// No description provided for @itemKneechair.
  ///
  /// In en, this message translates to:
  /// **'Captain’s chair'**
  String get itemKneechair;

  /// No description provided for @itemTbar.
  ///
  /// In en, this message translates to:
  /// **'T-bar row'**
  String get itemTbar;

  /// No description provided for @itemTrapbar.
  ///
  /// In en, this message translates to:
  /// **'Trap bar'**
  String get itemTrapbar;

  /// No description provided for @itemRopes.
  ///
  /// In en, this message translates to:
  /// **'Battle ropes'**
  String get itemRopes;

  /// No description provided for @itemGripper.
  ///
  /// In en, this message translates to:
  /// **'Hand gripper'**
  String get itemGripper;

  /// No description provided for @itemBicycle.
  ///
  /// In en, this message translates to:
  /// **'Bicycle'**
  String get itemBicycle;

  /// No description provided for @itemPool.
  ///
  /// In en, this message translates to:
  /// **'Pool'**
  String get itemPool;

  /// No description provided for @introSteps.
  ///
  /// In en, this message translates to:
  /// **'{n} quick steps'**
  String introSteps(int n);

  /// No description provided for @introStart.
  ///
  /// In en, this message translates to:
  /// **'Let’s get started'**
  String get introStart;

  /// No description provided for @introOf.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total}'**
  String introOf(int n, int total);

  /// No description provided for @startShort.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startShort;

  /// No description provided for @aboutYou.
  ///
  /// In en, this message translates to:
  /// **'About you'**
  String get aboutYou;

  /// No description provided for @pickIt.
  ///
  /// In en, this message translates to:
  /// **'Pick'**
  String get pickIt;

  /// No description provided for @whenFree.
  ///
  /// In en, this message translates to:
  /// **'When are you free?'**
  String get whenFree;

  /// No description provided for @whenFreeLine.
  ///
  /// In en, this message translates to:
  /// **'Tap a day, then add your times'**
  String get whenFreeLine;

  /// No description provided for @addTime.
  ///
  /// In en, this message translates to:
  /// **'Add a time'**
  String get addTime;

  /// No description provided for @notFree.
  ///
  /// In en, this message translates to:
  /// **'Not free'**
  String get notFree;

  /// No description provided for @sameTimes.
  ///
  /// In en, this message translates to:
  /// **'Same times as {day}'**
  String sameTimes(String day);

  /// No description provided for @timeFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get timeFrom;

  /// No description provided for @timeTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get timeTo;

  /// No description provided for @timeBetween.
  ///
  /// In en, this message translates to:
  /// **'to'**
  String get timeBetween;

  /// No description provided for @removeTime.
  ///
  /// In en, this message translates to:
  /// **'Remove {time}'**
  String removeTime(String time);

  /// No description provided for @youStart.
  ///
  /// In en, this message translates to:
  /// **'You start with'**
  String get youStart;

  /// No description provided for @youTrain.
  ///
  /// In en, this message translates to:
  /// **'You train'**
  String get youTrain;

  /// No description provided for @askAi.
  ///
  /// In en, this message translates to:
  /// **'Ask AI'**
  String get askAi;

  /// No description provided for @askAiCopy.
  ///
  /// In en, this message translates to:
  /// **'1. Copy this to your AI'**
  String get askAiCopy;

  /// No description provided for @askAiPaste.
  ///
  /// In en, this message translates to:
  /// **'2. Paste its answer here'**
  String get askAiPaste;

  /// No description provided for @askAiFree.
  ///
  /// In en, this message translates to:
  /// **'It asks about your week, then your free times are filled in for you.'**
  String get askAiFree;

  /// No description provided for @askAiWrong.
  ///
  /// In en, this message translates to:
  /// **'Nothing changed. Copy your AI’s last answer, all of it, then paste again.'**
  String get askAiWrong;

  /// No description provided for @askAiFilled.
  ///
  /// In en, this message translates to:
  /// **'Your free times are in'**
  String get askAiFilled;

  /// No description provided for @whereTitle.
  ///
  /// In en, this message translates to:
  /// **'Where do you want to exercise?'**
  String get whereTitle;

  /// No description provided for @whereLine.
  ///
  /// In en, this message translates to:
  /// **'Pick one or more'**
  String get whereLine;

  /// No description provided for @itemsTitle.
  ///
  /// In en, this message translates to:
  /// **'What can you use?'**
  String get itemsTitle;

  /// No description provided for @itemsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search for more'**
  String get itemsSearch;

  /// No description provided for @itemsNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing with that name'**
  String get itemsNone;

  /// No description provided for @hardTitle.
  ///
  /// In en, this message translates to:
  /// **'How hard should it be?'**
  String get hardTitle;

  /// No description provided for @hardLine.
  ///
  /// In en, this message translates to:
  /// **'It can change as you train'**
  String get hardLine;

  /// No description provided for @hardEasy.
  ///
  /// In en, this message translates to:
  /// **'Takes its time'**
  String get hardEasy;

  /// No description provided for @hardMedium.
  ///
  /// In en, this message translates to:
  /// **'A steady pace'**
  String get hardMedium;

  /// No description provided for @hardHard.
  ///
  /// In en, this message translates to:
  /// **'Moves up faster'**
  String get hardHard;

  /// No description provided for @goTitle.
  ///
  /// In en, this message translates to:
  /// **'By sets or by time?'**
  String get goTitle;

  /// No description provided for @goLine.
  ///
  /// In en, this message translates to:
  /// **'Change it any time in Settings'**
  String get goLine;

  /// No description provided for @goSets.
  ///
  /// In en, this message translates to:
  /// **'By sets'**
  String get goSets;

  /// No description provided for @goSetsLine.
  ///
  /// In en, this message translates to:
  /// **'Do your reps, then tap Continue'**
  String get goSetsLine;

  /// No description provided for @goTime.
  ///
  /// In en, this message translates to:
  /// **'By time'**
  String get goTime;

  /// No description provided for @goTimeLine.
  ///
  /// In en, this message translates to:
  /// **'A timer runs each set'**
  String get goTimeLine;

  /// No description provided for @goSetsNote.
  ///
  /// In en, this message translates to:
  /// **'Holds like the plank still go by time.'**
  String get goSetsNote;

  /// No description provided for @goTimeNote.
  ///
  /// In en, this message translates to:
  /// **'Heavy lifts like deadlifts still go by sets.'**
  String get goTimeNote;

  /// No description provided for @bandYours.
  ///
  /// In en, this message translates to:
  /// **'Your band'**
  String get bandYours;

  /// No description provided for @bandYoursLine.
  ///
  /// In en, this message translates to:
  /// **'Sleep and heart rate come by themselves'**
  String get bandYoursLine;

  /// No description provided for @bandLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get bandLater;

  /// No description provided for @courseReady.
  ///
  /// In en, this message translates to:
  /// **'Your course is ready'**
  String get courseReady;

  /// No description provided for @letsGo.
  ///
  /// In en, this message translates to:
  /// **'Let’s go'**
  String get letsGo;

  /// No description provided for @stoppedHalfway.
  ///
  /// In en, this message translates to:
  /// **'Stopped halfway'**
  String get stoppedHalfway;

  /// No description provided for @doneToday.
  ///
  /// In en, this message translates to:
  /// **'Done for today'**
  String get doneToday;

  /// No description provided for @niceWork.
  ///
  /// In en, this message translates to:
  /// **'Nice work'**
  String get niceWork;

  /// No description provided for @foodTab.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get foodTab;

  /// No description provided for @whatsInIt.
  ///
  /// In en, this message translates to:
  /// **'What’s in it'**
  String get whatsInIt;

  /// No description provided for @todayYouDo.
  ///
  /// In en, this message translates to:
  /// **'Today you’ll do'**
  String get todayYouDo;

  /// No description provided for @carryOn.
  ///
  /// In en, this message translates to:
  /// **'Carry on'**
  String get carryOn;

  /// No description provided for @notToday.
  ///
  /// In en, this message translates to:
  /// **'Not today'**
  String get notToday;

  /// No description provided for @easyStretch.
  ///
  /// In en, this message translates to:
  /// **'Easy stretch'**
  String get easyStretch;

  /// No description provided for @leftWord.
  ///
  /// In en, this message translates to:
  /// **'left'**
  String get leftWord;

  /// No description provided for @minLeft.
  ///
  /// In en, this message translates to:
  /// **'min left'**
  String get minLeft;

  /// No description provided for @yourCourse.
  ///
  /// In en, this message translates to:
  /// **'Your course'**
  String get yourCourse;

  /// No description provided for @myWorkouts.
  ///
  /// In en, this message translates to:
  /// **'My workouts'**
  String get myWorkouts;

  /// No description provided for @hoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{h} h {m} min'**
  String hoursMinutes(int h, int m);

  /// No description provided for @hoursOnly.
  ///
  /// In en, this message translates to:
  /// **'{h} h'**
  String hoursOnly(int h);

  /// No description provided for @muscles.
  ///
  /// In en, this message translates to:
  /// **'Muscles'**
  String get muscles;

  /// No description provided for @nightTotal.
  ///
  /// In en, this message translates to:
  /// **'Total sleep'**
  String get nightTotal;

  /// No description provided for @nightDeep.
  ///
  /// In en, this message translates to:
  /// **'Deep sleep'**
  String get nightDeep;

  /// No description provided for @nightLight.
  ///
  /// In en, this message translates to:
  /// **'Light sleep'**
  String get nightLight;

  /// No description provided for @nightRem.
  ///
  /// In en, this message translates to:
  /// **'REM sleep'**
  String get nightRem;

  /// No description provided for @inUsual.
  ///
  /// In en, this message translates to:
  /// **'In your usual range'**
  String get inUsual;

  /// No description provided for @moreThanUsual.
  ///
  /// In en, this message translates to:
  /// **'{amount} more than usual'**
  String moreThanUsual(String amount);

  /// No description provided for @lessThanUsual.
  ///
  /// In en, this message translates to:
  /// **'{amount} less than usual'**
  String lessThanUsual(String amount);

  /// No description provided for @sleptFor.
  ///
  /// In en, this message translates to:
  /// **'You slept {time}'**
  String sleptFor(String time);

  /// No description provided for @sleptLonger.
  ///
  /// In en, this message translates to:
  /// **'You slept {time} longer than usual'**
  String sleptLonger(String time);

  /// No description provided for @sleptLess.
  ///
  /// In en, this message translates to:
  /// **'You slept {time} less than usual'**
  String sleptLess(String time);

  /// No description provided for @sleptUsual.
  ///
  /// In en, this message translates to:
  /// **'You slept about as long as usual'**
  String get sleptUsual;

  /// No description provided for @withMore.
  ///
  /// In en, this message translates to:
  /// **'{first}, with more {stages} sleep'**
  String withMore(String first, String stages);

  /// No description provided for @withLess.
  ///
  /// In en, this message translates to:
  /// **'{first}, with less {stages} sleep'**
  String withLess(String first, String stages);

  /// No description provided for @stageDeep.
  ///
  /// In en, this message translates to:
  /// **'deep'**
  String get stageDeep;

  /// No description provided for @andWord.
  ///
  /// In en, this message translates to:
  /// **'and'**
  String get andWord;

  /// No description provided for @hrvLowLine.
  ///
  /// In en, this message translates to:
  /// **'Your HRV is lower than usual, so your body needs more rest.'**
  String get hrvLowLine;

  /// No description provided for @restingUpLine.
  ///
  /// In en, this message translates to:
  /// **'Your resting heart rate is higher than usual, so your body needs more rest.'**
  String get restingUpLine;

  /// No description provided for @allRested.
  ///
  /// In en, this message translates to:
  /// **'Your muscles are rested.'**
  String get allRested;

  /// No description provided for @comparedUsual.
  ///
  /// In en, this message translates to:
  /// **'Compared with your usual'**
  String get comparedUsual;

  /// No description provided for @usualKey.
  ///
  /// In en, this message translates to:
  /// **'The dot is today. The colour is your usual range.'**
  String get usualKey;

  /// No description provided for @stillResting.
  ///
  /// In en, this message translates to:
  /// **'Still resting: {names}.'**
  String stillResting(String names);

  /// No description provided for @restingTab.
  ///
  /// In en, this message translates to:
  /// **'Resting'**
  String get restingTab;

  /// No description provided for @trainedTab.
  ///
  /// In en, this message translates to:
  /// **'Trained'**
  String get trainedTab;

  /// No description provided for @stillRestingLine.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 still resting} other{{n} still resting}}'**
  String stillRestingLine(int n);

  /// No description provided for @allRestedLine.
  ///
  /// In en, this message translates to:
  /// **'All rested'**
  String get allRestedLine;

  /// No description provided for @trainedWeek.
  ///
  /// In en, this message translates to:
  /// **'Trained this week'**
  String get trainedWeek;

  /// No description provided for @tapMuscle.
  ///
  /// In en, this message translates to:
  /// **'Tap a muscle'**
  String get tapMuscle;

  /// No description provided for @colourRested.
  ///
  /// In en, this message translates to:
  /// **'Rested, good to train'**
  String get colourRested;

  /// No description provided for @colourAlmost.
  ///
  /// In en, this message translates to:
  /// **'Almost rested'**
  String get colourAlmost;

  /// No description provided for @colourResting.
  ///
  /// In en, this message translates to:
  /// **'Still resting from a workout'**
  String get colourResting;

  /// No description provided for @notThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Not yet this week'**
  String get notThisWeek;

  /// No description provided for @minThisWeek.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min this week'**
  String minThisWeek(int minutes);

  /// No description provided for @restedWord.
  ///
  /// In en, this message translates to:
  /// **'Rested'**
  String get restedWord;

  /// No description provided for @ofNights.
  ///
  /// In en, this message translates to:
  /// **'of {n} nights'**
  String ofNights(int n);

  /// No description provided for @yearsOld.
  ///
  /// In en, this message translates to:
  /// **'{n} years old'**
  String yearsOld(int n);

  /// No description provided for @yourPicture.
  ///
  /// In en, this message translates to:
  /// **'Your picture'**
  String get yourPicture;

  /// No description provided for @choosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get choosePhoto;

  /// No description provided for @yourTraining.
  ///
  /// In en, this message translates to:
  /// **'Your training'**
  String get yourTraining;

  /// No description provided for @bandConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get bandConnected;

  /// No description provided for @lookSetting.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get lookSetting;

  /// No description provided for @allSettings.
  ///
  /// In en, this message translates to:
  /// **'All settings'**
  String get allSettings;

  /// No description provided for @freeTimes.
  ///
  /// In en, this message translates to:
  /// **'Free times'**
  String get freeTimes;

  /// No description provided for @whereShort.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get whereShort;

  /// No description provided for @itemsShort.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get itemsShort;

  /// No description provided for @itemsPicked.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 picked} other{{n} picked}}'**
  String itemsPicked(int n);

  /// No description provided for @howHard.
  ///
  /// In en, this message translates to:
  /// **'How hard'**
  String get howHard;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set yet'**
  String get notSet;

  /// No description provided for @closeSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get closeSearch;

  /// No description provided for @makeOne.
  ///
  /// In en, this message translates to:
  /// **'Make one'**
  String get makeOne;

  /// No description provided for @makeOneAi.
  ///
  /// In en, this message translates to:
  /// **'Make one with AI'**
  String get makeOneAi;

  /// No description provided for @orPickOne.
  ///
  /// In en, this message translates to:
  /// **'Or just pick one'**
  String get orPickOne;

  /// No description provided for @pickMuscles.
  ///
  /// In en, this message translates to:
  /// **'Pick muscles'**
  String get pickMuscles;

  /// No description provided for @moreWays.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreWays;

  /// No description provided for @importShort.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importShort;

  /// No description provided for @yourWeek.
  ///
  /// In en, this message translates to:
  /// **'Your week'**
  String get yourWeek;

  /// No description provided for @nothingPlanned.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned'**
  String get nothingPlanned;

  /// No description provided for @photoAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo with AI'**
  String get photoAiTitle;

  /// No description provided for @photoAiSend.
  ///
  /// In en, this message translates to:
  /// **'1. Send a photo to an AI'**
  String get photoAiSend;

  /// No description provided for @photoAiPaste.
  ///
  /// In en, this message translates to:
  /// **'2. Paste its answer'**
  String get photoAiPaste;

  /// No description provided for @photoAiNote.
  ///
  /// In en, this message translates to:
  /// **'Good for restaurants. Its calories are a guess, so they show a ≈.'**
  String get photoAiNote;

  /// No description provided for @photoAiCopied.
  ///
  /// In en, this message translates to:
  /// **'The request is copied too'**
  String get photoAiCopied;

  /// No description provided for @photoAiCopiedHint.
  ///
  /// In en, this message translates to:
  /// **'Paste it if the AI asks what to do'**
  String get photoAiCopiedHint;

  /// No description provided for @kcalLeftWords.
  ///
  /// In en, this message translates to:
  /// **'calories left'**
  String get kcalLeftWords;

  /// No description provided for @kjLeftWords.
  ///
  /// In en, this message translates to:
  /// **'kilojoules left'**
  String get kjLeftWords;

  /// No description provided for @kcalOverWords.
  ///
  /// In en, this message translates to:
  /// **'calories over'**
  String get kcalOverWords;

  /// No description provided for @kjOverWords.
  ///
  /// In en, this message translates to:
  /// **'kilojoules over'**
  String get kjOverWords;

  /// No description provided for @dayEaten.
  ///
  /// In en, this message translates to:
  /// **'{eaten} of {goal} eaten'**
  String dayEaten(String eaten, String goal);

  /// No description provided for @dayBurned.
  ///
  /// In en, this message translates to:
  /// **'{kcal} burned'**
  String dayBurned(String kcal);

  /// No description provided for @fastOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get fastOff;

  /// No description provided for @fastLeftShort.
  ///
  /// In en, this message translates to:
  /// **'{span} left'**
  String fastLeftShort(String span);

  /// No description provided for @mealsWord.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get mealsWord;

  /// No description provided for @shakesWord.
  ///
  /// In en, this message translates to:
  /// **'Shakes'**
  String get shakesWord;

  /// No description provided for @shakeBuild.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get shakeBuild;

  /// No description provided for @shakeRecipes.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get shakeRecipes;

  /// No description provided for @goodAsk.
  ///
  /// In en, this message translates to:
  /// **'Is it good for you?'**
  String get goodAsk;

  /// No description provided for @goodFrom.
  ///
  /// In en, this message translates to:
  /// **'{what} from the {food} {does}.'**
  String goodFrom(String what, String food, String does);

  /// No description provided for @goodIts.
  ///
  /// In en, this message translates to:
  /// **'Its {what} {does}.'**
  String goodIts(String what, String does);

  /// No description provided for @goodFatsName.
  ///
  /// In en, this message translates to:
  /// **'Healthy fats'**
  String get goodFatsName;

  /// No description provided for @goodProtein.
  ///
  /// In en, this message translates to:
  /// **'builds and repairs muscle'**
  String get goodProtein;

  /// No description provided for @goodFibre.
  ///
  /// In en, this message translates to:
  /// **'keeps you full longer'**
  String get goodFibre;

  /// No description provided for @goodFats.
  ///
  /// In en, this message translates to:
  /// **'are good for your heart'**
  String get goodFats;

  /// No description provided for @goodVitA.
  ///
  /// In en, this message translates to:
  /// **'helps you see at night'**
  String get goodVitA;

  /// No description provided for @goodVitC.
  ///
  /// In en, this message translates to:
  /// **'keeps your gums and teeth healthy'**
  String get goodVitC;

  /// No description provided for @goodVitD.
  ///
  /// In en, this message translates to:
  /// **'helps your body use calcium'**
  String get goodVitD;

  /// No description provided for @goodVitK.
  ///
  /// In en, this message translates to:
  /// **'helps keep your bones strong'**
  String get goodVitK;

  /// No description provided for @goodB1.
  ///
  /// In en, this message translates to:
  /// **'helps turn carbs into energy'**
  String get goodB1;

  /// No description provided for @goodEnergy.
  ///
  /// In en, this message translates to:
  /// **'helps turn food into energy'**
  String get goodEnergy;

  /// No description provided for @goodBlood.
  ///
  /// In en, this message translates to:
  /// **'helps your body make red blood cells'**
  String get goodBlood;

  /// No description provided for @goodBones.
  ///
  /// In en, this message translates to:
  /// **'keeps your bones and teeth strong'**
  String get goodBones;

  /// No description provided for @goodMagnesium.
  ///
  /// In en, this message translates to:
  /// **'helps your muscles work'**
  String get goodMagnesium;

  /// No description provided for @goodPotassium.
  ///
  /// In en, this message translates to:
  /// **'helps keep your blood pressure normal'**
  String get goodPotassium;

  /// No description provided for @goodZinc.
  ///
  /// In en, this message translates to:
  /// **'helps your body fight germs'**
  String get goodZinc;

  /// No description provided for @goodCells.
  ///
  /// In en, this message translates to:
  /// **'helps protect your cells'**
  String get goodCells;

  /// No description provided for @restHeart.
  ///
  /// In en, this message translates to:
  /// **'Heart rate {n}'**
  String restHeart(int n);

  /// No description provided for @restAge.
  ///
  /// In en, this message translates to:
  /// **'Age {n}'**
  String restAge(int n);

  /// No description provided for @restBmi.
  ///
  /// In en, this message translates to:
  /// **'BMI {n}'**
  String restBmi(String n);

  /// No description provided for @restAwake.
  ///
  /// In en, this message translates to:
  /// **'Awake {n} min'**
  String restAwake(int n);

  /// No description provided for @restOxygen.
  ///
  /// In en, this message translates to:
  /// **'Blood oxygen {n} %'**
  String restOxygen(int n);

  /// No description provided for @restStress.
  ///
  /// In en, this message translates to:
  /// **'Stress: {word}'**
  String restStress(String word);

  /// No description provided for @restUnknown.
  ///
  /// In en, this message translates to:
  /// **'No data: {what}'**
  String restUnknown(String what);

  /// No description provided for @healthBeats.
  ///
  /// In en, this message translates to:
  /// **'{n} bpm'**
  String healthBeats(int n);

  /// No description provided for @healthTop.
  ///
  /// In en, this message translates to:
  /// **'top {n}'**
  String healthTop(int n);

  /// No description provided for @notMeasured.
  ///
  /// In en, this message translates to:
  /// **'Not measured'**
  String get notMeasured;

  /// No description provided for @readyCalm.
  ///
  /// In en, this message translates to:
  /// **'your stress is fine'**
  String get readyCalm;

  /// No description provided for @readyTense.
  ///
  /// In en, this message translates to:
  /// **'your stress is up'**
  String get readyTense;

  /// No description provided for @stressHighLine.
  ///
  /// In en, this message translates to:
  /// **'Your stress is up, so your body needs more rest.'**
  String get stressHighLine;

  /// No description provided for @higherThanUsual.
  ///
  /// In en, this message translates to:
  /// **'Higher than usual'**
  String get higherThanUsual;

  /// No description provided for @lowerThanUsual.
  ///
  /// In en, this message translates to:
  /// **'Lower than usual'**
  String get lowerThanUsual;

  /// No description provided for @stressLowers.
  ///
  /// In en, this message translates to:
  /// **'What lowers your stress'**
  String get stressLowers;

  /// No description provided for @stressWorkout.
  ///
  /// In en, this message translates to:
  /// **'Workout'**
  String get stressWorkout;

  /// No description provided for @stressSleep.
  ///
  /// In en, this message translates to:
  /// **'{h} hours of sleep'**
  String stressSleep(int h);

  /// No description provided for @stressLess.
  ///
  /// In en, this message translates to:
  /// **'−{n} %'**
  String stressLess(int n);

  /// No description provided for @readyAsk.
  ///
  /// In en, this message translates to:
  /// **'Ready?'**
  String get readyAsk;

  /// No description provided for @newMove.
  ///
  /// In en, this message translates to:
  /// **'New move'**
  String get newMove;

  /// No description provided for @waitAsk.
  ///
  /// In en, this message translates to:
  /// **'What do you need?'**
  String get waitAsk;

  /// No description provided for @wait30.
  ///
  /// In en, this message translates to:
  /// **'30 more seconds'**
  String get wait30;

  /// No description provided for @wait60.
  ///
  /// In en, this message translates to:
  /// **'1 more minute'**
  String get wait60;

  /// No description provided for @waitEasier.
  ///
  /// In en, this message translates to:
  /// **'Make it easier'**
  String get waitEasier;

  /// No description provided for @waitStop.
  ///
  /// In en, this message translates to:
  /// **'Stop for today'**
  String get waitStop;

  /// No description provided for @notYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get notYet;

  /// No description provided for @upperBody.
  ///
  /// In en, this message translates to:
  /// **'Upper body'**
  String get upperBody;

  /// No description provided for @lowerBody.
  ///
  /// In en, this message translates to:
  /// **'Lower body'**
  String get lowerBody;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @readyAgain.
  ///
  /// In en, this message translates to:
  /// **'Ready to train again?'**
  String get readyAgain;

  /// No description provided for @restOver.
  ///
  /// In en, this message translates to:
  /// **'Your rest is over'**
  String get restOver;

  /// No description provided for @laterToday.
  ///
  /// In en, this message translates to:
  /// **'Later today'**
  String get laterToday;

  /// No description provided for @askAgainAt.
  ///
  /// In en, this message translates to:
  /// **'You get asked again at {time}'**
  String askAgainAt(String time);

  /// No description provided for @moreRest.
  ///
  /// In en, this message translates to:
  /// **'One more rest day'**
  String get moreRest;

  /// No description provided for @workoutMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved to {day}'**
  String workoutMoved(String day);

  /// No description provided for @nothingLost.
  ///
  /// In en, this message translates to:
  /// **'Nothing lost'**
  String get nothingLost;

  /// No description provided for @getWell.
  ///
  /// In en, this message translates to:
  /// **'Get well first'**
  String get getWell;

  /// No description provided for @courseWaits.
  ///
  /// In en, this message translates to:
  /// **'Your course waits'**
  String get courseWaits;

  /// No description provided for @easyDay.
  ///
  /// In en, this message translates to:
  /// **'Easy day'**
  String get easyDay;

  /// No description provided for @bodyNeedsRest.
  ///
  /// In en, this message translates to:
  /// **'Your body needs rest'**
  String get bodyNeedsRest;

  /// No description provided for @courseWorkout.
  ///
  /// In en, this message translates to:
  /// **'Course workout'**
  String get courseWorkout;

  /// No description provided for @readyNow.
  ///
  /// In en, this message translates to:
  /// **'I’m ready now'**
  String get readyNow;

  /// No description provided for @imBetter.
  ///
  /// In en, this message translates to:
  /// **'I’m better'**
  String get imBetter;

  /// No description provided for @howToGo.
  ///
  /// In en, this message translates to:
  /// **'How do you want to go?'**
  String get howToGo;

  /// No description provided for @goEasy.
  ///
  /// In en, this message translates to:
  /// **'Go easy'**
  String get goEasy;

  /// No description provided for @goEasyWhat.
  ///
  /// In en, this message translates to:
  /// **'One set each'**
  String get goEasyWhat;

  /// No description provided for @goEasyLess.
  ///
  /// In en, this message translates to:
  /// **'A little less of each'**
  String get goEasyLess;

  /// No description provided for @goNormal.
  ///
  /// In en, this message translates to:
  /// **'Go normal'**
  String get goNormal;

  /// No description provided for @goNormalWhat.
  ///
  /// In en, this message translates to:
  /// **'The plan you have'**
  String get goNormalWhat;

  /// No description provided for @goHarder.
  ///
  /// In en, this message translates to:
  /// **'A little harder'**
  String get goHarder;

  /// No description provided for @goHarderWhat.
  ///
  /// In en, this message translates to:
  /// **'One more set each'**
  String get goHarderWhat;

  /// No description provided for @goHarderSets.
  ///
  /// In en, this message translates to:
  /// **'More sets'**
  String get goHarderSets;

  /// No description provided for @goHarderMore.
  ///
  /// In en, this message translates to:
  /// **'A little more of each'**
  String get goHarderMore;

  /// No description provided for @noHours.
  ///
  /// In en, this message translates to:
  /// **'A few more hours'**
  String get noHours;

  /// No description provided for @noTired.
  ///
  /// In en, this message translates to:
  /// **'Still tired, one more rest day'**
  String get noTired;

  /// No description provided for @noTiredUntil.
  ///
  /// In en, this message translates to:
  /// **'Still tired, rest until {day}'**
  String noTiredUntil(String day);

  /// No description provided for @noBusy.
  ///
  /// In en, this message translates to:
  /// **'Too busy, do it {day}'**
  String noBusy(String day);

  /// No description provided for @noSick.
  ///
  /// In en, this message translates to:
  /// **'I’m sick, pause my course'**
  String get noSick;

  /// No description provided for @breakAfter.
  ///
  /// In en, this message translates to:
  /// **'{n} s break after each set'**
  String breakAfter(int n);

  /// No description provided for @breakAfterTo.
  ///
  /// In en, this message translates to:
  /// **'{least} to {most} s break after each set'**
  String breakAfterTo(int least, int most);

  /// No description provided for @lightWeek.
  ///
  /// In en, this message translates to:
  /// **'Light week'**
  String get lightWeek;

  /// No description provided for @canChange.
  ///
  /// In en, this message translates to:
  /// **'It can change with how you train.'**
  String get canChange;

  /// No description provided for @sameMuscles.
  ///
  /// In en, this message translates to:
  /// **'Same muscles, so your course stays on track.'**
  String get sameMuscles;

  /// No description provided for @nothingFits.
  ///
  /// In en, this message translates to:
  /// **'Nothing else fits here'**
  String get nothingFits;

  /// No description provided for @howWasIt.
  ///
  /// In en, this message translates to:
  /// **'How was it?'**
  String get howWasIt;

  /// No description provided for @wasEasy.
  ///
  /// In en, this message translates to:
  /// **'Too easy'**
  String get wasEasy;

  /// No description provided for @wasRight.
  ///
  /// In en, this message translates to:
  /// **'Just right'**
  String get wasRight;

  /// No description provided for @wasHard.
  ///
  /// In en, this message translates to:
  /// **'Too hard'**
  String get wasHard;

  /// No description provided for @allMovesDone.
  ///
  /// In en, this message translates to:
  /// **'All exercises done'**
  String get allMovesDone;

  /// No description provided for @stepLearn.
  ///
  /// In en, this message translates to:
  /// **'Learn the moves'**
  String get stepLearn;

  /// No description provided for @stepSecond.
  ///
  /// In en, this message translates to:
  /// **'A second set'**
  String get stepSecond;

  /// No description provided for @stepLonger.
  ///
  /// In en, this message translates to:
  /// **'Longer sets'**
  String get stepLonger;

  /// No description provided for @stepShorter.
  ///
  /// In en, this message translates to:
  /// **'Shorter breaks'**
  String get stepShorter;

  /// No description provided for @stepSets.
  ///
  /// In en, this message translates to:
  /// **'One more set'**
  String get stepSets;

  /// No description provided for @stepAgain.
  ///
  /// In en, this message translates to:
  /// **'Same again'**
  String get stepAgain;

  /// No description provided for @stepFresh.
  ///
  /// In en, this message translates to:
  /// **'A fresh mix'**
  String get stepFresh;

  /// No description provided for @stepAll.
  ///
  /// In en, this message translates to:
  /// **'All the new moves'**
  String get stepAll;

  /// No description provided for @partStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get partStart;

  /// No description provided for @partBase.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get partBase;

  /// No description provided for @partBuild.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get partBuild;

  /// No description provided for @partGrow.
  ///
  /// In en, this message translates to:
  /// **'Grow'**
  String get partGrow;

  /// No description provided for @partAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get partAdvanced;

  /// No description provided for @partMore.
  ///
  /// In en, this message translates to:
  /// **'Advanced {n}'**
  String partMore(int n);

  /// No description provided for @stepNo.
  ///
  /// In en, this message translates to:
  /// **'Step {n}'**
  String stepNo(int n);

  /// No description provided for @fromStep.
  ///
  /// In en, this message translates to:
  /// **'From step {n}'**
  String fromStep(int n);

  /// No description provided for @partFrom.
  ///
  /// In en, this message translates to:
  /// **'{part}, from step {n}'**
  String partFrom(String part, int n);

  /// No description provided for @daysAWeek.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 day a week} other{{n} days a week}}'**
  String daysAWeek(int n);

  /// No description provided for @workoutsOf.
  ///
  /// In en, this message translates to:
  /// **'{all, plural, one{{done} of 1 workout done} other{{done} of {all} workouts done}}'**
  String workoutsOf(int done, int all);

  /// No description provided for @setsEach.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 set each} other{{n} sets each}}'**
  String setsEach(int n);

  /// No description provided for @setsEachTo.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to} sets each'**
  String setsEachTo(int from, int to);

  /// No description provided for @takeTurns.
  ///
  /// In en, this message translates to:
  /// **'Upper and lower body take turns.'**
  String get takeTurns;

  /// No description provided for @newMoveWith.
  ///
  /// In en, this message translates to:
  /// **'New move, {what}'**
  String newMoveWith(String what);

  /// No description provided for @workoutsN.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 workout} other{{n} workouts}}'**
  String workoutsN(int n);

  /// No description provided for @alsoMuscles.
  ///
  /// In en, this message translates to:
  /// **'Also {names}'**
  String alsoMuscles(String names);

  /// No description provided for @andMore.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 more move, it changes each time} other{{n} more moves, they change each time}}'**
  String andMore(int n);

  /// No description provided for @coursePause.
  ///
  /// In en, this message translates to:
  /// **'Pause the course'**
  String get coursePause;

  /// No description provided for @courseCarryOn.
  ///
  /// In en, this message translates to:
  /// **'Carry on with the course'**
  String get courseCarryOn;

  /// No description provided for @courseOver.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get courseOver;

  /// No description provided for @courseOverSure.
  ///
  /// In en, this message translates to:
  /// **'Start the course over?'**
  String get courseOverSure;

  /// No description provided for @courseOverWhy.
  ///
  /// In en, this message translates to:
  /// **'You go back to step 1. Your history stays.'**
  String get courseOverWhy;

  /// No description provided for @coursePaused.
  ///
  /// In en, this message translates to:
  /// **'The course is paused'**
  String get coursePaused;

  /// No description provided for @andLast.
  ///
  /// In en, this message translates to:
  /// **'{first} and {last}'**
  String andLast(String first, String last);

  /// No description provided for @countForCourse.
  ///
  /// In en, this message translates to:
  /// **'Count for your course'**
  String get countForCourse;

  /// No description provided for @moreTime.
  ///
  /// In en, this message translates to:
  /// **'More time'**
  String get moreTime;

  /// No description provided for @imReady.
  ///
  /// In en, this message translates to:
  /// **'I’m ready'**
  String get imReady;

  /// No description provided for @littleWork.
  ///
  /// In en, this message translates to:
  /// **'A little of the work'**
  String get littleWork;

  /// No description provided for @heatLittle.
  ///
  /// In en, this message translates to:
  /// **'A little'**
  String get heatLittle;

  /// No description provided for @featsTitle.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get featsTitle;

  /// No description provided for @featsNew.
  ///
  /// In en, this message translates to:
  /// **'{n} new'**
  String featsNew(int n);

  /// No description provided for @featWorkout.
  ///
  /// In en, this message translates to:
  /// **'First workout'**
  String get featWorkout;

  /// No description provided for @featPushUp.
  ///
  /// In en, this message translates to:
  /// **'First push-up'**
  String get featPushUp;

  /// No description provided for @featDip.
  ///
  /// In en, this message translates to:
  /// **'First dip'**
  String get featDip;

  /// No description provided for @featPullUp.
  ///
  /// In en, this message translates to:
  /// **'First pull-up'**
  String get featPullUp;

  /// No description provided for @featPistol.
  ///
  /// In en, this message translates to:
  /// **'First pistol squat'**
  String get featPistol;

  /// No description provided for @featLSit.
  ///
  /// In en, this message translates to:
  /// **'First L-sit'**
  String get featLSit;

  /// No description provided for @featHandstand.
  ///
  /// In en, this message translates to:
  /// **'First handstand'**
  String get featHandstand;

  /// No description provided for @featMuscleUp.
  ///
  /// In en, this message translates to:
  /// **'First muscle-up'**
  String get featMuscleUp;

  /// No description provided for @featFrontLever.
  ///
  /// In en, this message translates to:
  /// **'First front lever'**
  String get featFrontLever;

  /// No description provided for @featHumanFlag.
  ///
  /// In en, this message translates to:
  /// **'First human flag'**
  String get featHumanFlag;

  /// No description provided for @featPlanche.
  ///
  /// In en, this message translates to:
  /// **'First planche'**
  String get featPlanche;

  /// No description provided for @featSquat.
  ///
  /// In en, this message translates to:
  /// **'Squat your weight'**
  String get featSquat;

  /// No description provided for @featBench.
  ///
  /// In en, this message translates to:
  /// **'Bench your weight'**
  String get featBench;

  /// No description provided for @featDeadlift.
  ///
  /// In en, this message translates to:
  /// **'Deadlift your weight'**
  String get featDeadlift;

  /// No description provided for @featOfWeight.
  ///
  /// In en, this message translates to:
  /// **'{now} of {goal}'**
  String featOfWeight(String now, String goal);

  /// No description provided for @featLineWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get featLineWorkouts;

  /// No description provided for @featLineHours.
  ///
  /// In en, this message translates to:
  /// **'Hours trained'**
  String get featLineHours;

  /// No description provided for @featLineWeeks.
  ///
  /// In en, this message translates to:
  /// **'Weeks in a row'**
  String get featLineWeeks;

  /// No description provided for @featLineNights.
  ///
  /// In en, this message translates to:
  /// **'Nights of 7 hours'**
  String get featLineNights;

  /// No description provided for @featLineSteps.
  ///
  /// In en, this message translates to:
  /// **'Days of 8,000 steps'**
  String get featLineSteps;

  /// No description provided for @featLineProtein.
  ///
  /// In en, this message translates to:
  /// **'Days with enough protein'**
  String get featLineProtein;

  /// No description provided for @featDoneHours.
  ///
  /// In en, this message translates to:
  /// **'{n} hours trained'**
  String featDoneHours(int n);

  /// No description provided for @featDoneWeeks.
  ///
  /// In en, this message translates to:
  /// **'{n} weeks in a row'**
  String featDoneWeeks(int n);

  /// No description provided for @featDonePart.
  ///
  /// In en, this message translates to:
  /// **'{part} finished'**
  String featDonePart(String part);

  /// No description provided for @featDoneNights.
  ///
  /// In en, this message translates to:
  /// **'{n} nights of 7 hours'**
  String featDoneNights(int n);

  /// No description provided for @featDoneSteps.
  ///
  /// In en, this message translates to:
  /// **'{n} days of 8,000 steps'**
  String featDoneSteps(int n);

  /// No description provided for @featDoneProtein.
  ///
  /// In en, this message translates to:
  /// **'{n} days with enough protein'**
  String featDoneProtein(int n);
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
