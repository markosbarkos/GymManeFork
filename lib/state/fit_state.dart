import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show PlatformDispatcher;

import 'package:app_settings/app_settings.dart';
import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sync/detailed_muscles.dart';

import '../widgets/glass.dart';
import '../catalog/detailed_muscles.dart';
import '../catalog/course_moves.dart';
import '../catalog/exercise_catalog.dart';
import '../catalog/guide_moves.dart';
import '../catalog/hardness.dart';
import '../catalog/items.dart';
import '../catalog/program_templates.dart';
import '../catalog/short_steps.dart';
import '../catalog/turns.dart';
import '../l10n/l10n.dart';
import '../models/band_workout.dart';
import '../models/exercise.dart';
import '../models/free_week.dart';
import '../models/guide.dart';
import '../models/gym_pass.dart';
import '../models/live_session.dart';
import '../models/circuit.dart';
import '../models/day_clock.dart';
import '../models/measure.dart';
import '../models/note.dart';
import '../models/nutrition.dart';
import '../models/place.dart';
import '../models/profile.dart';
import '../models/progression.dart';
import '../models/progress_shot.dart';
import '../models/recovery.dart';
import '../models/sleep_night.dart';
import '../models/workout.dart';
import '../services/alarm_store.dart';
import '../services/beeper.dart';
import '../services/device_kind.dart';
import '../services/exercise_match.dart';
import '../services/feats.dart';
import '../services/file_share.dart';
import '../services/food_library.dart';
import '../services/food_measure.dart';
import '../services/health_metrics.dart';
import '../services/health_steps.dart';
import '../services/host.dart';
import '../services/kitchen.dart';
import '../services/local_store.dart';
import '../services/media_store.dart';
import '../services/merged_ids.dart';
import '../services/notif_sound.dart';
import '../services/progress_reminder.dart';
import '../services/muscle_rest.dart';
import '../services/course.dart';
import '../services/ready_score.dart';
import '../services/plan_share.dart';
import '../services/rest_alarm.dart';
import '../services/train_reminder.dart';
import '../services/stress_help.dart';
import '../services/vitamins.dart';
import '../services/shake_mix.dart';
import '../services/voice_coach.dart';
import '../services/workout_import.dart';
import '../services/xiaomi_account.dart';
import '../services/xiaomi_cloud.dart';
import '../services/xiaomi_entry.dart';
import '../services/xiaomi_health.dart';
import '../services/xiaomi_inbox.dart';

export '../models/day_clock.dart';
export '../catalog/course_moves.dart' show CourseSlot, CourseExtra;
export '../services/course.dart';
export '../services/feats.dart';
export '../services/muscle_rest.dart';
export '../services/ready_score.dart';
export '../services/stress_help.dart';
export '../services/vitamins.dart';

part 'circuit_state.dart';
part 'coach_state.dart';
part 'course_state.dart';
part 'today_state.dart';
part 'detailed_muscle_state.dart';
part 'feats_state.dart';
part 'fit_core.dart';
part 'guide_state.dart';
part 'gym_pass_state.dart';
part 'health_state.dart';
part 'level_state.dart';
part 'library_state.dart';
part 'measures_state.dart';
part 'moments_state.dart';
part 'notes_state.dart';
part 'nutrition_state.dart';
part 'places_state.dart';
part 'recovery_state.dart';
part 'report_state.dart';
part 'rest_state.dart';
part 'routines_state.dart';
part 'settings_state.dart';
part 'stats_state.dart';
part 'steps_state.dart';
part 'time_state.dart';
part 'timeline_state.dart';
part 'tools_state.dart';
part 'workout_state.dart';
part 'xiaomi_state.dart';

class FitState extends FitCore
    with ToolsState, LibraryState, SettingsState, NotesState, PlacesState, GymPassState, MeasuresState, MomentsState, TimelineState, StatsState, XiaomiState, StepsState, RecoveryState, HealthState, CircuitState, NutritionState, RestState, ReportState, RoutinesState, LevelState, TimeState, WorkoutState, GuideState, CoachState, CourseState, FeatsState, TodayState {
  FitState() {
    setLoad = loadOf;
  }

  @override
  ReadyToday? get readyToday => readyAt(DateTime.now());

  @override
  ReadyToday? readyAt(DateTime at) {
    final today = todayDate();
    DateTime on(int day) => shiftDays(today, day);
    return ReadyScore.today(
      age: profile.age,
      sleep: (day) => nightOn(on(day))?.totalMinutes,
      hrv: (day) => healthOnDay(HealthMetric.hrv, on(day))?.first,
      resting: (day) => healthOnDay(HealthMetric.restingHr, on(day))?.first,
      stress: stressLately,
      muscles: overallRecovery(now: at),
    );
  }

  @override
  LoggedSession? get openedAgain => midWorkout && session!.fromHistory ? session!.reopened : null;

  final Map<SoundGroup, String> notifSoundNames = {};

  void _loadNotifSounds(Object? raw) {
    NotifSound.uris.clear();
    notifSoundNames.clear();
    if (raw is! Map) return;
    for (final g in SoundGroup.values) {
      final v = raw[g.name];
      if (v is! List || v.isEmpty || v.first is! String || (v.first as String).isEmpty) continue;
      NotifSound.uris[g] = v.first as String;
      notifSoundNames[g] = v.length > 1 && v[1] is String ? v[1] as String : '';
    }
  }

  static const _soundChannels = ['train_reminder', 'supplement_reminder', 'fasting', 'progress_photo'];

  Future<void> setNotifSound(SoundGroup g, String uri, {String name = ''}) async {
    if (uri.isEmpty) {
      NotifSound.uris.remove(g);
      notifSoundNames.remove(g);
    } else {
      NotifSound.uris[g] = uri;
      notifSoundNames[g] = name;
    }
    _persist();
    notifyListeners();
    await NotifSound.dropOld(_soundChannels, {
      NotifSound.channelOf('train_reminder', SoundGroup.train),
      NotifSound.channelOf('fasting', SoundGroup.food),
      NotifSound.channelOf('progress_photo', SoundGroup.other),
      'fasting_live',
    });
    switch (g) {
      case SoundGroup.train:
        syncTrainReminder();
      case SoundGroup.food:
        _syncFast();
      case SoundGroup.other:
        syncPhotoReminder();
    }
  }

  bool dataLost = false;

  void openStore() {
    final data = Store.instance.load();
    dataLost = Store.instance.unreadable;
    if (_opens(data)) {
      if (dataLost && !readOnly) Store.instance.setAside();
      return;
    }
    dataLost = true;
    if (!readOnly) Store.instance.setAside();
    _opens({
      for (final e in data.entries)
        if (_opens({e.key: e.value})) e.key: e.value,
    });
  }

  bool _opens(Map<String, dynamic> data) {
    try {
      loadFromStore(data);
      return true;
    } catch (e) {
      debugPrint('Could not open part of the saved data: ${e.runtimeType}');
      return false;
    } finally {
      _loading = false;
    }
  }

  void loadFromStore([Map<String, dynamic>? saved]) {
    final data = withMergedExercises(saved ?? Store.instance.load());
    _detailedMuscles.load(data[detailedMusclesKey]);
    _loading = true;
    if (data.isNotEmpty) {
      profile = Profile.fromJson((data['profile'] as Map?)?.cast<String, dynamic>() ?? {});
      if (const {'InlitX', 'Atleta', 'Name'}.contains(profile.name)) {
        profile.name = kDefaultName;
      }

      themePref = _themeFrom(data, fallback: 'dark');
      units = data['units'] as String? ?? 'kg';
      lengthUnits = FitCore._lengthFrom(data['lengthUnits']);

      restSeconds = _restFrom(data);
      miniRestSeconds = (data['miniRest'] as num?)?.toInt() ?? 20;
      changeRestSeconds = (data['changeRest'] as num?)?.toInt() ?? 0;
      sideRestSeconds = (data['sideRest'] as num?)?.toInt() ?? 0;
      alarmSound = data['alarmSound'] as String?;
      alarmSoundName = data['alarmSoundName'] as String?;
      RestAlarm.instance.customSoundPath = alarmSoundPath;
      _loadNotifSounds(data['notifSounds']);

      if (alarmSoundPath == null) {
        alarmSound = null;
        alarmSoundName = null;
      }
      bgPattern = data['bg'] as String? ?? 'dots';
      heatTone = data['heatTone'] as String? ?? 'ember';
      exPins = [...((data['exPins'] as List?) ?? const []).whereType<String>()];
      _loadToggles(data);
      alarmAskedAt = (data['alarmAskedAt'] as num?)?.toInt();
      onboarded = data['onboarded'] as bool? ?? false;
      favorites
        ..clear()
        ..addAll(((data['favorites'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, v as bool)));
      _loadNotes(data);
      _loadPlaces(data);
      _loadGymPasses(data);
      checkins
        ..clear()
        ..addAll(((data['checkins'] as List?) ?? []).cast<String>());
      daysOff
        ..clear()
        ..addAll(((data['daysOff'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, v as String)));
      routines
        ..clear()
        ..addAll(((data['routines'] as List?) ?? [])
            .map((e) => Routine.fromJson((e as Map).cast<String, dynamic>())));
      weeklyPlan
        ..clear()
        ..addAll(((data['weeklyPlan'] as Map?) ?? {})
            .map((k, v) => MapEntry(int.parse(k as String), v as String)));
      _loadPlanExtras(data);
      customExercises
        ..clear()
        ..addAll(((data['custom'] as List?) ?? [])
            .map((e) => Exercise.fromJson((e as Map).cast<String, dynamic>())));
      _loadMedia(data);
      _loadRepsOnly(data);
      _loadExerciseRest(data);
      _loadExerciseUnits(data);
      sessions
        ..clear()
        ..addAll(((data['sessions'] as List?) ?? [])
            .map((e) => LoggedSession.fromJson((e as Map).cast<String, dynamic>())));
      bodyweight
        ..clear()
        ..addAll(((data['bodyweight'] as List?) ?? [])
            .map((e) => BodyweightEntry.fromJson((e as Map).cast<String, dynamic>())));
      _loadMeasures(data);
      _loadShots(data);
      moments
        ..clear()
        ..addAll(((data['moments'] as List?) ?? const [])
            .map((e) => Moment.fromJson((e as Map).cast<String, dynamic>())));
      photoIntervalDays = (data['photoEvery'] as num?)?.toInt() ?? 30;
      bodyTimeline = data['bodyTl'] as bool? ?? false;
      loadNutrition((data['nutrition'] as Map?)?.cast<String, dynamic>());
      loadSteps((data['steps'] as Map?)?.cast<String, dynamic>());
      loadRecovery((data['recovery'] as Map?)?.cast<String, dynamic>());
      loadHealth((data['health'] as Map?)?.cast<String, dynamic>());
      _loadWorkoutRetries();
      loadCircuits(data['circuits'] as List?);
      loadCoach(data['coach']);
      loadCourse(data['course']);
      loadFeats(data['feats']);
      _restoreLiveSession(data);
      restoreRecoveryLive(data['recoveryLive']);
    }
    _stampMemberSince();
    _seedCalculatorsFromProfile();
    _loading = false;
    finishStaleRecovery();
    notifyListeners();
  }

  void _stampMemberSince() {
    if (profile.since != null) return;
    var first = DateTime.now();
    for (final s in sessions) {
      if (s.date.isBefore(first)) first = s.date;
    }
    profile.since = DateTime(first.year, first.month, first.day);
  }

  static String _themeFrom(Map<String, dynamic> data, {required String fallback}) {
    final pref = data['theme'];
    if (pref is String && const ['system', 'dark', 'amoled', 'light'].contains(pref)) return pref;
    final dark = data['dark'];
    if (dark is bool) return dark ? 'dark' : 'light';
    return fallback;
  }

  static double _stepFrom(Object? raw, List<double> allowed, double fallback) {
    final v = (raw as num?)?.toDouble();
    return v != null && allowed.contains(v) ? v : fallback;
  }

  void _loadToggles(Map<String, dynamic> data) {
    level = ((data['level'] as num?)?.toInt() ?? kMediumLevel).clamp(0, 2);
    cardioBase.clear();
    ((data['cardioTime'] as Map?) ?? const {}).forEach((k, v) {
      if (k is String && v is num) cardioBase[k] = v.toInt().clamp(300, 18000);
    });
    bySets = data['bySets'] != false;
    ownBySets
      ..clear()
      ..addAll({
        for (final MapEntry(:key, :value) in ((data['exBySets'] as Map?) ?? const {}).entries)
          if (key is String && value is bool) key: value,
      });
    for (final (own, key, low, high) in [
      (ownSets, 'exSets', 1, 10),
      (ownReps, 'exReps', 1, 100),
      (ownSeconds, 'exTime', 5, 600),
    ]) {
      own
        ..clear()
        ..addAll({
          for (final MapEntry(key: id, :value) in ((data[key] as Map?) ?? const {}).entries)
            if (id is String && value is num) id: value.toInt().clamp(low, high),
        });
    }
    nextKg
      ..clear()
      ..addAll({
        for (final MapEntry(:key, :value) in ((data['exKg'] as Map?) ?? const {}).entries)
          if (key is String && value is num && value.isFinite && value >= 0) key: value.toDouble(),
      });
    heatmapRange = data['heatRange'] == 'year' ? 'year' : 'weeks';
    alarmStyle = data['alarmStyle'] as String? ?? 'quiet';
    RestAlarm.instance.style = alarmStyle;
    Beeper.instance.loud = alarmStyle == 'loud';
    noSuggest
      ..clear()
      ..addAll(((data['noSuggest'] as List?) ?? const []).cast<String>());
    archived
      ..clear()
      ..addAll(((data['archived'] as List?) ?? const []).cast<String>());
    levelStay
      ..clear()
      ..addAll(((data['levelStay'] as List?) ?? const []).cast<String>());
    levelSeen
      ..clear()
      ..addAll(((data['levelSeen'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, (v as num).toInt())));
    exerciseGoals
      ..clear()
      ..addAll(((data['goals'] as Map?) ?? const {}).map((k, v) {
        final g = (v as Map).cast<String, dynamic>();
        final due = (g['d'] as num?)?.toInt();
        return MapEntry(k as String,
            (target: (g['t'] as num).toDouble(), due: due == null ? null : DateTime.fromMillisecondsSinceEpoch(due)));
      }));
    muscleGoalAll = ((data['muscleGoal'] as num?)?.toInt() ?? 12).clamp(1, StatsState.muscleGoalMax);
    routeStyle = ((data['routeStyle'] as num?)?.toInt() ?? 0).clamp(0, 2);
    routeColor = (data['routeColor'] as num?)?.toInt();
    muscleGoals
      ..clear()
      ..addAll({
        for (final MapEntry(:key, :value) in ((data['muscleGoals'] as Map?) ?? const {}).entries)
          if (key is String && value is num) key: value.toInt().clamp(0, StatsState.muscleGoalMax),
      });
    levelShown
      ..clear()
      ..addAll(((data['levelShown'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k as String, (v as List).map((x) => (x as num).toInt()).toList())));
    exerciseBar
      ..clear()
      ..addAll(((data['barKg'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k as String, (v as num).toDouble())));
    weightStacks
      ..clear()
      ..addAll(((data['stacks'] as Map?) ?? const {}).map((k, v) => MapEntry(
          k as String,
          ([for (final x in (v as List)) if (x is num && x.isFinite && x > 0) x.toDouble()]..sort()).take(60).toList())));
    videoMarks
      ..clear()
      ..addAll(((data['marks'] as Map?) ?? const {}).map((k, v) => MapEntry(
            k as String,
            (v as Map).map((i, ms) => MapEntry(int.parse(i as String), (ms as num).toInt())),
          )));
    modeOverride
      ..clear()
      ..addAll(((data['exMode'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, v as String))
        ..removeWhere((_, v) => !const ['weight', 'cardio', 'time'].contains(v)));
    secondaryOverride
      ..clear()
      ..addAll(((data['exSecondary'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k as String, (v as List).whereType<String>().toList())));
    plateBar = (data['plateBar'] as num?)?.toDouble();
    _builtInExercises = null;
    bgDim = (data['bgDim'] as num?)?.toDouble() ?? 0.55;
    showFocus = data['showFocus'] as bool? ?? true;
    List<String> blocks(Object? kept) => [...(kept as List? ?? const []).whereType<String>().where(kHomeBlocks.contains)];
    homeCards = blocks(data['homeCards']).toSet();
    homeOrder = blocks(data['homeOrder']);
    customGear = [...((data['customGear'] as List?) ?? const []).whereType<String>()];
    levelHints = data['levelHints'] as bool? ?? true;
    toastSound = data['toastSound'] as bool? ?? true;
    restGlow = data['restGlow'] == true;
    librePodsHrm = data['librePodsHrm'] == true;
    streakByGoal = data['streakGoal'] == true;
    final auto = data['autoProgress'] as String? ?? 'off';
    autoProgress = SettingsState.autoProgressModes.contains(auto) ? auto : 'off';
    Beeper.instance.chimeOn = toastSound;
    heatmapLabels = data['heatLabels'] as bool? ?? true;
    multiPlan = data['multiPlan'] as bool? ?? false;
    savedPlans
      ..clear()
      ..addAll(((data['savedPlans'] as List?) ?? const [])
          .map((e) => SavedPlan.fromJson((e as Map).cast<String, dynamic>())));
    currentPlanId = data['planId'] as String? ?? '';
    if (!savedPlans.any((p) => p.id == currentPlanId)) currentPlanId = '';
    _loadNewWorkout(data['newWorkout']);
    final weekStart = data['weekStart'];
    weekStartDay = SettingsState.weekStarts.contains(weekStart) ? weekStart as int : DateTime.monday;
    dayCutoffHour = ((data['dayCutoff'] as num?)?.toInt() ?? 0).clamp(0, kMaxDayCutoff);
    keepScreenOn = data['keepAwake'] as bool? ?? true;
    wearHeart = data['wearHeart'] as bool? ?? true;
    strapId = data['strapId'] as String? ?? '';
    strapName = data['strapName'] as String? ?? '';
    blurOn = data['blur'] as bool? ?? true;
    final size = data['textSize'];
    textSize = SettingsState.textSizes.contains(size) ? size as String : 'normal';
    calmMotion = data['calm'] as bool? ?? false;
    fineOn = data['fine'] as bool? ?? false;
    fineEffects = fineOn;
    highRefresh = data['hz'] as bool? ?? !(calmMotion && !blurOn);
    if (highRefresh) DeviceKind.setHighRefresh(true);
    showMiniBody = data['miniBody'] as bool? ?? true;
    typeNumbers = data['typeNum'] as bool? ?? false;
    aiOn = data['ai'] as bool? ?? true;
    muscleTune = data['mTune'] as bool? ?? true;
    voiceCoach = data['voice'] as bool? ?? false;
    nfcTag = data['nfc'] as bool? ?? false;
    final every = (data['deload'] as num?)?.toInt() ?? 0;
    deloadEvery = SettingsState.deloadChoices.contains(every) ? every : 0;
    deloadFrom = deloadEvery > 0 ? DateTime.tryParse((data['deloadFrom'] as String?) ?? '') ?? DateTime.now() : null;
    blurEffects = blurOn;
    lowEndAsked = data['lowEndAsked'] as bool? ?? false;
    passOn = data['pass'] as bool? ?? true;
    logRpe = data['rpe'] as bool? ?? false;
    effortScale = data['effort'] == 'rir' ? 'rir' : 'rpe';
    stepKg = _stepFrom(data['stepKg'], SettingsState.kgSteps, 2.5);
    stepLb = _stepFrom(data['stepLb'], SettingsState.lbSteps, 5);
    trainReminderMin = (data['trainAt'] as num?)?.toInt();
    smartReminder = data['trainSmart'] as bool? ?? false;
    final again = (data['trainAgain'] as num?)?.toInt() ?? 0;
    trainAgainMin = SettingsState.trainAgainOptions.contains(again) ? again : 0;
    progressStep
      ..clear()
      ..addAll(((data['progress'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k as String, (v as num).toDouble())));
    holdStep
      ..clear()
      ..addAll(((data['holdStep'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k as String, (v as num).toInt().clamp(0, 60))));
    warmupRamp = [
      for (final r in (data['warmupRamp'] as List?) ?? const [])
        if (r is List && r.length == 2 && r[0] is num && r[1] is num)
          ((r[0] as num).toInt().clamp(20, 95), (r[1] as num).toInt().clamp(1, 20))
    ];
    if (warmupRamp.isEmpty) warmupRamp = kWarmupRamp;
    repHold
      ..clear()
      ..addAll(((data['repHold'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k as String, (v as num).toInt().clamp(0, 60))));
    progressRules
      ..clear()
      ..addAll(((data['progressRules'] as Map?) ?? const {}).map(
          (k, v) => MapEntry(k as String, ProgressRule.fromJson(Map<String, dynamic>.from(v as Map)))));
    autoWarmup
      ..clear()
      ..addAll(((data['warmup'] as List?) ?? const []).cast<String>());
  }

  void _loadPlanExtras(Map<String, dynamic> data) {
    planExtras
      ..clear()
      ..addAll(((data['planExtras'] as Map?) ?? const {}).map((k, v) => MapEntry(
            int.parse(k as String),
            (v as List).cast<String>().where((id) => id != weeklyPlan[int.parse(k)]).toList(),
          )))
      ..removeWhere((_, v) => v.isEmpty);
    rotation = data['rotation'] as bool? ?? false;
    rotationIds
      ..clear()
      ..addAll(((data['rotationIds'] as List?) ?? const []).cast<String>());
    rotationNextId = data['rotationNext'] as String? ?? '';
    rotationRestDay = DateTime.tryParse(data['rotationRest'] as String? ?? '');
    planMoves
      ..clear()
      ..addAll(((data['planMoves'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k as String, (v as List).cast<String>().toList())));
  }

  static int _restFrom(Map<String, dynamic> data) {
    final rest = (data['rest'] as num?)?.toInt() ?? 0;
    return data['level'] == null && rest == 90 ? 0 : rest;
  }

  bool get trackingWorkout => isSessionActive && session?.manual == false;

  bool get screenStaysOn => (keepScreenOn && trackingWorkout) || recoveryLive != null;

  void _restoreLiveSession(Map<String, dynamic> data) {
    final live = data['live'] as Map?;
    if (live == null || readOnly) return;
    session = WorkoutSession.fromJson(live.cast<String, dynamic>());
    _elapsedBefore = (data['liveElapsed'] as num?)?.toInt() ?? 0;
    sessionPaused = data['livePaused'] as bool? ?? false;
    final started = data['liveStart'] as String?;
    final since = started == null ? null : DateTime.tryParse(started);
    final left = since ?? session!.lastDoneAt;
    final stale = left != null && DateTime.now().difference(left) > FitCore.liveStaleAfter;
    if (guiding) {
      _elapsedBefore = (data['liveSpent'] as num?)?.toInt() ?? math.max(_elapsedBefore, session!.lastDoneElapsed ?? 0);
      sessionPaused = true;
      _runningSince = null;
      if (guide == null) startGuide(run: false);
      resetRoute(stale ? 'home' : 'session');
      return;
    }
    if (!sessionPaused && since != null && stale) {
      if (!session!.manual && session!.reopened == null) _elapsedBefore += const Duration(hours: 3).inSeconds;
      sessionPaused = true;
      _runningSince = null;
      resetRoute('home');
      return;
    }
    if (sessionPaused || since == null) {
      _runningSince = null;
    } else {
      _runningSince = since;
      _startTicking(from: _runningSince);
    }
    if (!sessionPaused) syncRest();
    resetRoute('session');
  }

  void _loadMedia(Map<String, dynamic> data, {Map<String, String>? restored}) {
    exerciseMedia.clear();
    if (restored != null) {
      exerciseMedia.addAll(restored);
      return;
    }
    ((data['media'] as Map?) ?? {}).forEach((k, v) {
      if (v is String && v.isNotEmpty) exerciseMedia[k as String] = v;
    });
    for (final e in (data['custom'] as List?) ?? const []) {
      final legacy = (e as Map)['m'];
      final id = e['id'];
      if (id is String && legacy is String && legacy.isNotEmpty) {
        exerciseMedia.putIfAbsent(id, () => legacy);
      }
    }
  }

  void _loadExerciseRest(Map<String, dynamic> data) {
    exerciseRest.clear();
    ((data['exRest'] as Map?) ?? const {}).forEach((k, v) {
      final n = (v as num?)?.toInt();
      if (k is String && n != null) exerciseRest[k] = n <= 0 ? 0 : n.clamp(15, 600);
    });
  }

  void _loadExerciseUnits(Map<String, dynamic> data) {
    collapsedGroups
      ..clear()
      ..addAll(((data['collapsedGroups'] as List?) ?? const []).whereType<String>());
    groupNames
      ..clear()
      ..addAll(((data['groupNames'] as List?) ?? const []).whereType<String>().where((g) => g.trim().isNotEmpty));
    exerciseUnits.clear();
    ((data['exUnits'] as Map?) ?? const {}).forEach((k, v) {
      if (k is String && (v == 'kg' || v == 'lb')) exerciseUnits[k] = v as String;
    });
    exerciseDistance.clear();
    ((data['exDist'] as Map?) ?? const {}).forEach((k, v) {
      if (k is String && (v == 'km' || v == 'mi')) exerciseDistance[k] = v as String;
    });
  }

  void _loadRepsOnly(Map<String, dynamic> data) {
    repsOnly
      ..clear()
      ..addAll(((data['repsOnly'] as List?) ?? const []).cast<String>());
    repsOnlyOff
      ..clear()
      ..addAll(((data['repsOnlyOff'] as List?) ?? const []).cast<String>());
    eachSide
      ..clear()
      ..addAll(((data['eachSide'] as List?) ?? const []).cast<String>());
    eachSideOff
      ..clear()
      ..addAll(((data['eachSideOff'] as List?) ?? const []).cast<String>());
    keepCounting
      ..clear()
      ..addAll(((data['keepCounting'] as List?) ?? const []).cast<String>());
    pairOn
      ..clear()
      ..addAll(((data['pairOn'] as List?) ?? const []).cast<String>());
    assistedOn
      ..clear()
      ..addAll(((data['assisted'] as List?) ?? const []).cast<String>());
    assistedOff
      ..clear()
      ..addAll(((data['assistedOff'] as List?) ?? const []).cast<String>());
    bodyOn
      ..clear()
      ..addAll(((data['bodyOn'] as List?) ?? const []).cast<String>());
    bodyOff
      ..clear()
      ..addAll(((data['bodyOff'] as List?) ?? const []).cast<String>());
    bodyShare.clear();
    final share = data['bodyShare'];
    if (share is Map) {
      for (final e in share.entries) {
        final v = e.value;
        if (e.key is String && v is num && v >= 1 && v <= 100) bodyShare[e.key as String] = v.round();
      }
    }
  }

  void _loadShots(Map<String, dynamic> data, {Map<String, String>? restored}) {
    shots
      ..clear()
      ..addAll(((data['shots'] as List?) ?? const [])
          .map((e) => ProgressEntry.fromJson((e as Map).cast<String, dynamic>()))
          .where((e) => !e.isEmpty));
    if (restored == null) return;
    for (var i = 0; i < shots.length; i++) {
      final e = shots[i];
      final kept = <String, String>{};
      e.shots.forEach((pose, name) {
        final now = restored[name];
        if (now != null) kept[pose] = now;
      });
      shots[i] = e.copyWith(shots: kept);
    }
    shots.removeWhere((e) => e.isEmpty);
  }

  void _loadMeasures(Map<String, dynamic> data) {
    measures.clear();
    _tapeOnce.clear();
    for (final e in (data['measures'] as List?) ?? const []) {
      final j = (e as Map).cast<String, dynamic>();
      if (const {'bp', 'bodyfat'}.contains(j['k'])) {
        measures.add(BodyMeasure.fromJson(j));
      } else {
        _tapeOnce.add(j);
      }
    }
  }

  void _loadPlaces(Map<String, dynamic> data) {
    places.clear();
    final raw = data['places'];
    if (raw is List) {
      places.addAll(raw.map((e) => GymPlace.fromJson((e as Map).cast<String, dynamic>())));
    }
    activePlaceId = data['place'] as String? ?? '';
    if (places.every((p) => p.id != activePlaceId)) activePlaceId = '';
  }

  void _loadNotes(Map<String, dynamic> data) {
    notes.clear();
    noteFolders
      ..clear()
      ..addAll([
        for (final f in (data['noteFolders'] as List?) ?? const [])
          if (f is Map) NoteFolder.fromJson(f.cast<String, dynamic>()),
      ]);
    final raw = data['notes'];
    if (raw is List) {
      notes.addAll(raw.map((e) => GymNote.fromJson((e as Map).cast<String, dynamic>())));
      return;
    }

    var seq = 0;
    GymNote legacy(String exId, DateTime when, String text) => GymNote(
          id: 'n${when.microsecondsSinceEpoch}${seq++}',
          exerciseId: exId,
          date: _dayKey(when),
          kind: NoteKind.note,
          text: text,
          createdAt: when,
        );

    (data['exNotes'] as Map?)?.forEach((k, v) {
      for (final e in (v as List)) {
        final m = (e as Map).cast<String, dynamic>();
        final text = ((m['t'] ?? '') as String).trim();
        if (text.isEmpty) continue;
        notes.add(legacy(
            k as String, DateTime.tryParse((m['d'] ?? '') as String) ?? DateTime.now(), text));
      }
    });
    if (raw is Map) {
      raw.forEach((k, v) {
        final text = (v as String).trim();
        if (text.isNotEmpty) notes.add(legacy(k as String, DateTime.now(), text));
      });
    }
  }

  @override
  Map<String, dynamic> toJson() => {
        'profile': profile.toJson(),
        'dark': dark,
        'theme': themePref,
        'units': units,
        if (lengthUnits.isNotEmpty) 'lengthUnits': lengthUnits,
        'rest': restSeconds,
        'miniRest': miniRestSeconds,
        'changeRest': changeRestSeconds,
        'sideRest': sideRestSeconds,
        'alarmSound': alarmSound,
        'alarmSoundName': alarmSoundName,
        if (NotifSound.uris.isNotEmpty)
          'notifSounds': {
            for (final g in NotifSound.uris.keys) g.name: [NotifSound.uris[g], notifSoundNames[g] ?? ''],
          },
        'bg': bgPattern,
        'heatTone': heatTone,
        'exPins': exPins,
        'bgDim': bgDim,
        'showFocus': showFocus,
        if (homeCards.isNotEmpty) 'homeCards': [...homeCards],
        if (homeOrder.isNotEmpty) 'homeOrder': homeOrder,
        if (customGear.isNotEmpty) 'customGear': customGear,
        'levelHints': levelHints,
        'toastSound': toastSound,
        if (restGlow) 'restGlow': true,
        if (librePodsHrm) 'librePodsHrm': true,
        if (streakByGoal) 'streakGoal': true,
        if (autoProgress != 'off') 'autoProgress': autoProgress,
        'heatLabels': heatmapLabels,
        'weekStart': weekStartDay,
        if (dayCutoffHour > 0) 'dayCutoff': dayCutoffHour,
        'keepAwake': keepScreenOn,
        if (!wearHeart) 'wearHeart': false,
        if (strapId.isNotEmpty) 'strapId': strapId,
        if (strapName.isNotEmpty) 'strapName': strapName,
        if (!blurOn) 'blur': false,
        if (textSize != 'normal') 'textSize': textSize,
        if (calmMotion) 'calm': true,
        if (fineOn) 'fine': true,
        'hz': highRefresh,
        if (!showMiniBody) 'miniBody': false,
        if (typeNumbers) 'typeNum': true,
        if (!aiOn) 'ai': false,
        if (!muscleTune) 'mTune': false,
        if (voiceCoach) 'voice': true,
        if (nfcTag) 'nfc': true,
        if (deloadEvery > 0) 'deload': deloadEvery,
        if (deloadFrom != null) 'deloadFrom': deloadFrom!.toIso8601String(),
        if (lowEndAsked) 'lowEndAsked': true,
        'pass': passOn,
        'rpe': logRpe,
        'effort': effortScale,
        'stepKg': stepKg,
        'stepLb': stepLb,
        'level': level,
        if (cardioBase.isNotEmpty) 'cardioTime': cardioBase,
        if (!bySets) 'bySets': false,
        if (ownBySets.isNotEmpty) 'exBySets': ownBySets,
        if (ownSets.isNotEmpty) 'exSets': ownSets,
        if (ownReps.isNotEmpty) 'exReps': ownReps,
        if (ownSeconds.isNotEmpty) 'exTime': ownSeconds,
        if (nextKg.isNotEmpty) 'exKg': nextKg,
        'heatRange': heatmapRange,
        'alarmStyle': alarmStyle,
        'noSuggest': noSuggest.toList(),
        'archived': archived.toList(),
        'levelStay': levelStay.toList(),
        'levelSeen': Map.of(levelSeen),
        'levelShown': Map.of(levelShown),
        'goals': exerciseGoals.map((k, g) => MapEntry(k, {'t': g.target, if (g.due != null) 'd': g.due!.millisecondsSinceEpoch})),
        if (muscleGoalAll != 12) 'muscleGoal': muscleGoalAll,
        if (routeStyle != 0) 'routeStyle': routeStyle,
        if (routeColor != null) 'routeColor': routeColor,
        if (muscleGoals.isNotEmpty) 'muscleGoals': Map.of(muscleGoals),
        'barKg': exerciseBar,
        if (weightStacks.isNotEmpty) 'stacks': weightStacks,
        if (plateBar != null) 'plateBar': plateBar,
        'marks': videoMarks.map((k, v) => MapEntry(k, v.map((i, ms) => MapEntry('$i', ms)))),
        'exMode': modeOverride,
        'exSecondary': secondaryOverride,
        'trainAt': trainReminderMin,
        'trainSmart': smartReminder,
        if (trainAgainMin > 0) 'trainAgain': trainAgainMin,
        'alarmAskedAt': alarmAskedAt,
        'onboarded': onboarded,
        'favorites': favorites,
        'notes': notes.map((n) => n.toJson()).toList(),
        if (noteFolders.isNotEmpty) 'noteFolders': noteFolders.map((f) => f.toJson()).toList(),
        'places': places.map((p) => p.toJson()).toList(),
        'place': activePlaceId,
        if (gymPasses.isNotEmpty) 'passes': gymPasses.map((p) => p.toJson()).toList(),
        if (lastPassId.isNotEmpty) 'lastPass': lastPassId,
        if (quickPassId.isNotEmpty) 'quickPass': quickPassId,
        'checkins': checkins.toList(),
        if (daysOff.isNotEmpty) 'daysOff': daysOff,
        'routines': routines.map((r) => r.toJson()).toList(),
        'weeklyPlan': weeklyPlan.map((k, v) => MapEntry(k.toString(), v)),
        'planExtras': planExtras.map((k, v) => MapEntry(k.toString(), v)),
        'multiPlan': multiPlan,
        if (savedPlans.isNotEmpty) 'savedPlans': savedPlansLive.map((p) => p.toJson()).toList(),
        if (currentPlanId.isNotEmpty) 'planId': currentPlanId,
        if (newPicks.isNotEmpty) 'newWorkout': {'ids': [...newPicks], if (newName.isNotEmpty) 'name': newName},
        if (rotation) 'rotation': rotation,
        if (rotationIds.isNotEmpty) 'rotationIds': rotationIds,
        if (rotationNextId.isNotEmpty) 'rotationNext': rotationNextId,
        if (rotationRestDay != null) 'rotationRest': RoutinesState._moveKey(rotationRestDay!),
        if (planMoves.isNotEmpty) 'planMoves': planMoves,
        'custom': customExercises.map((e) => e.toJson()).toList(),
        if (_detailedMuscles.isNotEmpty) detailedMusclesKey: _detailedMuscles.toJson(),
        'media': exerciseMedia,
        'exRest': exerciseRest,
        if (exerciseUnits.isNotEmpty) 'exUnits': exerciseUnits,
        if (exerciseDistance.isNotEmpty) 'exDist': exerciseDistance,
        if (collapsedGroups.isNotEmpty) 'collapsedGroups': collapsedGroups.toList(),
        if (groupNames.isNotEmpty) 'groupNames': groupNames,
        'progress': progressStep,
        if (holdStep.isNotEmpty) 'holdStep': holdStep,
        if (repHold.isNotEmpty) 'repHold': repHold,
        if (customRamp) 'warmupRamp': [for (final r in warmupRamp) [r.$1, r.$2]],
        if (progressRules.isNotEmpty)
          'progressRules': progressRules.map((k, v) => MapEntry(k, v.toJson())),
        'warmup': autoWarmup.toList(),
        'repsOnly': repsOnly.toList(),
        'repsOnlyOff': repsOnlyOff.toList(),
        'eachSide': eachSide.toList(),
        'eachSideOff': eachSideOff.toList(),
        if (keepCounting.isNotEmpty) 'keepCounting': keepCounting.toList(),
        if (pairOn.isNotEmpty) 'pairOn': pairOn.toList(),
        if (assistedOn.isNotEmpty) 'assisted': assistedOn.toList(),
        if (assistedOff.isNotEmpty) 'assistedOff': assistedOff.toList(),
        if (bodyOn.isNotEmpty) 'bodyOn': bodyOn.toList(),
        if (bodyOff.isNotEmpty) 'bodyOff': bodyOff.toList(),
        if (bodyShare.isNotEmpty) 'bodyShare': Map.of(bodyShare),
        'sessions': _stored('sessions', sessions, (s) => s.toJson(), parts: _sessionParts),
        'bodyweight': bodyweight.map((b) => b.toJson()).toList(),
        'measures': [for (final m in measures) m.toJson(), ..._tapeOnce],
        'shots': shots.map((s) => s.toJson()).toList(),
        'moments': moments.map((m) => m.toJson()).toList(),
        'photoEvery': photoIntervalDays,
        'bodyTl': bodyTimeline,
        'nutrition': nutritionJson(),
        'steps': stepsJson(),
        'recovery': recoveryJson(),
        if (recoveryLive case final live?) 'recoveryLive': live.toJson(),
        'health': healthJson(),
        if (circuits.isNotEmpty) 'circuits': circuitsJson(),
        'coach': ?coachJson(),
        'course': ?course?.toJson(),
        'feats': featsJson(),
        if (session != null && !session!.complete) ...{
          'live': session!.toJson(),
          'liveStart': _runningSince?.toIso8601String(),
          'liveElapsed': _elapsedBefore,
          'liveSpent': sessionElapsed,
          'livePaused': sessionPaused,
        },
      };

  static List<Object?> _sessionParts(LoggedSession s) => [
        s.date,
        s.durationSec,
        s.routineId,
        s.name,
        s.hrAvg,
        s.hrMax,
        s.kcal,
        s.oxygen,
        s.split,
        s.course,
        s.felt,
        s.next,
        s.band,
        s.sleep,
        s.energy,
        s.stars,
        s.strain,
        s.route,
        s.deload,
        s.level,
        for (final e in s.exercises)
          ...[e, e.incline, e.kcal, e.heart, e.peak, e.oxygen, e.sets.length, ...e.sets],
      ];

  void clearWorkouts() {
    sessions.clear();
    _filed = null;
    levelStay.clear();
    levelSeen.clear();
    levelShown.clear();
    strengthExerciseId = null;
    _memo.clear();
    _featsSeen = featKeys;
    persistNow();
    syncTrainReminder();
    notifyListeners();
  }

  @override
  void _dayMoved(DateTime was) {
    final now = todayDate();
    if (now == was) return;
    if (nutritionDay == was) nutritionDay = now;
    countFeatDays();
    courseTidy();
  }

  void resetAllData() {
    _saveDebounce?.cancel();
    _sessionTimer?.cancel();
    _restTimer?.cancel();
    RestAlarm.instance.cancel();
    ProgressReminder.instance.cancel();
    session = null;
    _runningSince = null;
    _elapsedBefore = 0;
    sessionPaused = false;
    sessions.clear();
    bodyweight.clear();
    measures.clear();
    _tapeOnce.clear();
    shots.clear();
    photoIntervalDays = 30;
    bodyTimeline = false;
    compareFromId = null;
    compareToId = null;
    notes.clear();
    noteFolders.clear();
    moments.clear();
    loadNutrition(null);
    loadSteps(null);
    loadRecovery(null);
    recoveryLive = null;
    syncRecoveryNotice();
    loadHealth(null);
    _clearWorkoutRetries();
    signOutXiaomi(clear: true);
    circuits.clear();
    loadCoach(null);
    loadCourse(null);
    loadFeats(null);
    healthGranted = {};
    bandSources = {};
    bandSharing = {};
    strapLook = false;
    places.clear();
    activePlaceId = '';
    gymPasses.clear();
    lastPassId = '';
    quickPassId = '';
    checkins.clear();
    daysOff.clear();
    routines.clear();
    weeklyPlan.clear();
    planExtras.clear();
    multiPlan = false;
    savedPlans.clear();
    currentPlanId = '';
    rotation = false;
    rotationIds.clear();
    rotationNextId = '';
    rotationRestDay = null;
    planMoves.clear();
    newPicks.clear();
    newName = '';
    customExercises.clear();
    _detailedMuscles.load(null);
    exerciseMedia.clear();
    repsOnly.clear();
    repsOnlyOff.clear();
    eachSide.clear();
    eachSideOff.clear();
    keepCounting.clear();
    pairOn.clear();
    assistedOn.clear();
    assistedOff.clear();
    bodyOn.clear();
    bodyOff.clear();
    bodyShare.clear();
    exerciseRest.clear();
    exerciseUnits.clear();
    exerciseDistance.clear();
    collapsedGroups.clear();
    groupNames.clear();
    progressStep.clear();
    holdStep.clear();
    repHold.clear();
    warmupRamp = kWarmupRamp;
    progressRules.clear();
    autoWarmup.clear();
    noSuggest.clear();
    archived.clear();
    levelStay.clear();
    levelSeen.clear();
    levelShown.clear();
    exerciseGoals.clear();
    muscleGoals.clear();
    muscleGoalAll = 12;
    routeStyle = 0;
    routeColor = null;
    videoMarks.clear();
    exerciseBar.clear();
    weightStacks.clear();
    plateBar = null;
    modeOverride.clear();
    secondaryOverride.clear();
    _builtInExercises = null;
    level = kMediumLevel;
    cardioBase.clear();
    bySets = true;
    ownBySets.clear();
    ownSets.clear();
    ownReps.clear();
    ownSeconds.clear();
    nextKg.clear();
    restSeconds = 0;
    miniRestSeconds = 20;
    changeRestSeconds = 0;
    sideRestSeconds = 0;
    heatmapRange = 'weeks';
    MediaStore.clearAll();
    clearHanded();
    if (bgPattern == 'photo') bgPattern = 'dots';
    alarmSound = null;
    alarmSoundName = null;
    RestAlarm.instance.customSoundPath = null;
    AlarmStore.clear();
    NotifSound.uris.clear();
    notifSoundNames.clear();
    favorites.clear();
    sessionPicks.clear();
    _choosing = false;
    selectedMuscles.clear();
    profile = Profile();
    showFocus = true;
    homeCards = {};
    textSize = 'normal';
    calmMotion = false;
    fineOn = false;
    fineEffects = false;
    if (!highRefresh) DeviceKind.setHighRefresh(true);
    highRefresh = true;
    homeOrder = [];
    customGear = [];
    levelHints = true;
    toastSound = true;
    restGlow = false;
    librePodsHrm = false;
    streakByGoal = false;
    strapId = '';
    strapName = '';
    autoProgress = 'off';
    deloadEvery = 0;
    deloadFrom = null;
    exPins = [];
    showMiniBody = true;
    typeNumbers = false;
    aiOn = true;
    muscleTune = true;
    voiceCoach = false;
    nfcTag = false;
    Beeper.instance.chimeOn = true;
    heatmapLabels = true;
    weekStartDay = DateTime.monday;
    dayCutoffHour = 0;
    passOn = true;
    logRpe = false;
    effortScale = 'rpe';
    stepKg = 2.5;
    stepLb = 5;
    trainReminderMin = null;
    smartReminder = false;
    trainAgainMin = 0;
    TrainReminder.instance.cancel();
    onboarded = false;
    strengthExerciseId = null;
    _photoBytes = null;
    _photoCacheKey = null;
    _bannerBytes = null;
    _bannerCacheKey = null;
    _seedCalculatorsFromProfile();
    resetRoute('home');
    trainStep = 'select';
    persistNow().then((saved) async {
      if (!saved || Store.instance.aside == null) return;
      await Store.instance.dropAside();
      await MediaStore.clearAll();
    });
    notifyListeners();
  }

  Map<String, dynamic> backupState() {
    final state = toJson(), open = openedAgain;
    if (open == null) return state;
    final all = [...sessions, open]..sort((a, b) => a.date.compareTo(b.date));
    return {...state, 'sessions': [for (final s in all) s.toJson()]};
  }

  String exportJson() => Store.instance.exportJson(backupState());

  String exportCsv() => Store.instance.exportCsv(sessions);

  bool importJson(String raw) {
    final map = Store.instance.tryParse(raw);
    if (map == null || !looksLikeBackup(map)) return false;
    return tryApplyBackup(map);
  }

  static bool looksLikeBackup(Map<String, dynamic> map) => map['profile'] is Map && map['sessions'] is List;

  bool tryApplyBackup(Map<String, dynamic> backup,
      {Map<String, dynamic>? previous,
      Map<String, String>? restoredMedia,
      Map<String, String>? restoredNoteMedia,
      Map<String, String>? restoredShots,
      Map<String, String>? restoredMoments,
      Map<String, String>? restoredFoods,
      Map<String, String>? restoredPasses}) {
    final before = previous ?? jsonDecode(jsonEncode(Store.finite(toJson()))) as Map<String, dynamic>;
    try {
      applyBackup(backup,
          publish: previous == null,
          restoredMedia: restoredMedia,
          restoredNoteMedia: restoredNoteMedia,
          restoredShots: restoredShots,
          restoredMoments: restoredMoments,
          restoredFoods: restoredFoods,
          restoredPasses: restoredPasses);
      return true;
    } catch (e) {
      debugPrint('applyBackup failed: ${e.runtimeType}');
      applyBackup(before);
      return false;
    } finally {
      _loading = false;
    }
  }

  void applyBackup(Map<String, dynamic> backup,
      {bool publish = true,
      Map<String, String>? restoredMedia,
      Map<String, String>? restoredNoteMedia,
      Map<String, String>? restoredShots,
      Map<String, String>? restoredMoments,
      Map<String, String>? restoredFoods,
      Map<String, String>? restoredPasses}) {
    final map = withMergedExercises(backup);
    _detailedMuscles.load(map[detailedMusclesKey]);
    if (restoredMedia != null) restoredMedia = withMergedExercises(restoredMedia).cast<String, String>();
    _loading = true;
    profile = Profile.fromJson((map['profile'] as Map?)?.cast<String, dynamic>() ?? {});
    themePref = _themeFrom(map, fallback: themePref);
    units = map['units'] as String? ?? units;
    lengthUnits = FitCore._lengthFrom(map['lengthUnits']);
    if (map['rest'] is num) restSeconds = _restFrom(map);
    miniRestSeconds = (map['miniRest'] as num?)?.toInt() ?? miniRestSeconds;
    changeRestSeconds = (map['changeRest'] as num?)?.toInt() ?? changeRestSeconds;
    sideRestSeconds = (map['sideRest'] as num?)?.toInt() ?? sideRestSeconds;
    bgPattern = map['bg'] as String? ?? bgPattern;
    heatTone = map['heatTone'] as String? ?? heatTone;
    if (map['exPins'] case final List pins) exPins = [...pins.whereType<String>()];
    _loadToggles(map);
    onboarded = map['onboarded'] as bool? ?? onboarded;
    favorites
      ..clear()
      ..addAll(((map['favorites'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, v as bool)));
    _loadPlaces(map);
    _loadGymPasses(map, restored: restoredPasses);
    _loadNotes(map);
    if (restoredNoteMedia != null) _remapNoteMedia(restoredNoteMedia);
    checkins
      ..clear()
      ..addAll(((map['checkins'] as List?) ?? []).cast<String>());
    daysOff
      ..clear()
      ..addAll(((map['daysOff'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, v as String)));
    routines
      ..clear()
      ..addAll(((map['routines'] as List?) ?? [])
          .map((e) => Routine.fromJson((e as Map).cast<String, dynamic>())));
    weeklyPlan
      ..clear()
      ..addAll(((map['weeklyPlan'] as Map?) ?? {})
          .map((k, v) => MapEntry(int.parse(k as String), v as String)));
    _loadPlanExtras(map);
    customExercises
      ..clear()
      ..addAll(((map['custom'] as List?) ?? [])
          .map((e) => Exercise.fromJson((e as Map).cast<String, dynamic>())));
    _loadMedia(map, restored: restoredMedia);
    _loadRepsOnly(map);
    _loadExerciseRest(map);
    _loadExerciseUnits(map);
    sessions
      ..clear()
      ..addAll(((map['sessions'] as List?) ?? [])
          .map((e) => LoggedSession.fromJson((e as Map).cast<String, dynamic>())));
    final open = openedAgain;
    if (open != null) _dropCopy(open, changed: true);
    bodyweight
      ..clear()
      ..addAll(((map['bodyweight'] as List?) ?? [])
          .map((e) => BodyweightEntry.fromJson((e as Map).cast<String, dynamic>())));
    _loadMeasures(map);
    _loadShots(map, restored: restoredShots);
    _loadMoments(map, restored: restoredMoments);
    photoIntervalDays = (map['photoEvery'] as num?)?.toInt() ?? photoIntervalDays;
    bodyTimeline = map['bodyTl'] as bool? ?? bodyTimeline;
    loadNutrition((map['nutrition'] as Map?)?.cast<String, dynamic>(), restored: restoredFoods);
    loadSteps((map['steps'] as Map?)?.cast<String, dynamic>());
    loadRecovery((map['recovery'] as Map?)?.cast<String, dynamic>());
    loadHealth((map['health'] as Map?)?.cast<String, dynamic>());
    loadCircuits(map['circuits'] as List?);
    loadCoach(map['coach']);
    loadCourse(map['course']);
    loadFeats(map['feats']);
    if (_xiaomiSync != null && ((map['health'] as Map?)?['xiaomi'] as Map?)?['on'] != true) xiaomiJoined();
    LoggedSession? again(LoggedSession? was) => was == null
        ? null
        : sessions.firstWhere((s) => s.date.isAtSameMomentAs(was.date), orElse: () => was);
    viewedSession = again(viewedSession);
    _filed = again(_filed);
    _stampMemberSince();
    _seedCalculatorsFromProfile();
    _loading = false;
    if (!publish) return;
    _persist();
    _publishBackup();
  }

  Future<bool> saveStagedBackup(Map<String, dynamic> previous) async {
    if (await persistNow()) {
      _publishBackup();
      return true;
    }
    alarmSound = previous['alarmSound'] as String?;
    alarmSoundName = previous['alarmSoundName'] as String?;
    applyBackup(previous);
    await persistNow();
    return false;
  }

  Future<void> healthRestored() async {
    final wanted = [
      if (hcWrite) 'writeWorkouts',
      if (hcFood) 'writeNutrition',
      if (hcWeights) 'weight',
      if (hcWorkouts && !xiaomiOn) 'workouts',
    ];
    if (wanted.isEmpty) return;
    final granted = await HealthMetrics.grantedKeys();
    wanted.removeWhere(granted.contains);
    if (wanted.isNotEmpty) {
      await HealthMetrics.requestKeys(wanted);
      afterSave();
      if (hcWeights || hcWorkouts) unawaited(refreshHealth());
    }
    if (hcWrite) unawaited(_backfillWorkouts());
  }

  void _publishBackup() {
    RestAlarm.instance.customSoundPath = alarmSoundPath;
    syncTrainReminder();
    syncPhotoReminder();
    syncRecoveryNotice();
    notifyListeners();
  }

  void _loadMoments(Map<String, dynamic> map, {Map<String, String>? restored}) {
    moments
      ..clear()
      ..addAll(((map['moments'] as List?) ?? const [])
          .map((e) => Moment.fromJson((e as Map).cast<String, dynamic>()))
          .map((m) => restored == null
              ? m
              : Moment(m.date, restored[m.file] ?? m.file, note: m.note))
          .where((m) => m.file.isNotEmpty));
  }

  void _remapNoteMedia(Map<String, String> restored) {
    for (var i = 0; i < notes.length; i++) {
      final n = notes[i];
      if (n.media.isEmpty) continue;
      final kept = [
        for (final m in n.media)
          if (restored[m] != null) restored[m]!,
      ];
      notes[i] = n.copyWith(media: kept);
    }
  }

  static String _normName(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

  @override
  void syncTrainReminder() {
    nameNext();
    if (trainReminderMin == null) {
      TrainReminder.instance.cancel();
      return;
    }
    final habit = _reminderHabit;
    TrainReminder.instance.schedule(
      minuteOfDay: reminderMinute,
      minuteOn: courseOn ? (day) => isCourseDay(day) ? courseMinute(day) : null : null,
      skipToday: _busyToday || (courseOn && isCourseDay(todayDate()) ? courseDoneToday : trainedToday),
      againMinutes: trainAgainMin,
      restOn: (day) => _reminderRests(day, habit),
    );
  }

  bool get _busyToday {
    final s = session, last = s?.lastDoneAt;
    if (s == null || !midWorkout) return false;
    return s.course != null || !sessionPaused || last != null && dayOf(last) == todayDate();
  }

  Set<int> get _reminderHabit => smartReminder ? usualWeekdays.toSet() : const {};

  bool _reminderRests(DateTime day, Set<int> habit) {
    final asked = courseOn ? course!.askAt : null;
    if (asked != null && dayOf(asked) == dayOf(day)) return false;
    if (daysOff.containsKey(dayIdOf(day)) || (rotating && rotationRestOn(day))) return true;
    if (courseOn) return !isCourseDay(day) && routinesOn(day).isEmpty;
    if (habit.isNotEmpty) return !habit.contains(day.weekday);
    return !rotating && weeklyPlan.isNotEmpty && routinesOn(day).isEmpty;
  }

  bool remindsOn(DateTime day) => !_reminderRests(day, _reminderHabit);

  int get reminderMinute =>
      (smartReminder ? usualStartMinute : null) ?? trainReminderMin ?? 19 * 60;

  Exercise? matchExerciseByName(String name) => matchExercise(name, allExercises);

  bool _doableHere(Exercise e) {
    final place = activePlace, kit = kNeedsKit.contains(e.id);
    if (place == null || isCustom(e.id)) return true;
    if (!fitsHere(e)) return false;
    if (favorites[e.id] == true || exerciseHistory(e.id).isNotEmpty || kit && place.kind == 'outdoors') return true;
    final has = gear[place.kind];
    if (has != null && gearOfItems(has).containsAll(place.equipment)) return canDoWith(e, has, place.kind!);
    return !kit || const {'Barbell', 'Machine', 'Cable'}.any(place.equipment.contains);
  }

  Exercise _standIn(Exercise found, Set<String> seen, {required bool ownBar}) {
    if (_doableHere(found) || ownBar && fitsHere(found)) return found;
    bool free(Exercise e) => !isArchived(e.id) && !seen.contains(e.id);
    final listed = [for (final id in kStandIns[found.id] ?? const <String>[]) ?exerciseById(id)].where(free).toList();
    final others = alikes(found, n: 40).where((e) => free(e) && !kStretchIds.contains(e.id) && !_tooHard(e)).toList();
    return listed.where((e) => _doableHere(e) || ownBar && kNeedsKit.contains(e.id)).firstOrNull ??
        others.where(_doableHere).firstOrNull ??
        listed.where(fitsHere).firstOrNull ??
        others.firstOrNull ??
        alternativesHere(found, 1).firstOrNull ??
        found;
  }

  void _letGrow(Exercise e, Set<String> before, {required bool grows}) {
    if (autoProgress != 'off' || e.equipment != 'Barbell' || !_isBigLift(e)) return;
    if (progressStep.containsKey(e.id) || progressRules.containsKey(e.id)) return;
    if (!grows && (before.contains(e.id) || lastSetsFor(e.id).isNotEmpty)) return;
    progressStep[e.id] = fromShownFor(e.id, weightStepFor(e.id));
  }

  int applyTemplate(ProgramTemplate template) {
    final before = {for (final r in routines) for (final slot in r.exerciseIds) slotExercise(slot)};
    final planWasEmpty = weeklyPlan.isEmpty;
    var made = 0;
    final sameDay = <String, String>{};
    for (final day in template.days) {
      final resolved = <(Exercise, ProgramExercise, bool)>[];
      final seen = <String>{};
      for (final entry in day.entries) {
        final found = matchExerciseByName(entry.name);
        if (found == null) continue;
        final ex = _standIn(found, seen, ownBar: template.ownBar);
        if (!seen.add(ex.id)) continue;
        resolved.add((ex, entry, ex.id == found.id));
      }
      if (resolved.isEmpty) continue;
      final key =
          '${day.name}|${resolved.map((e) => '${e.$1.id}:${e.$2.sets}:${e.$2.reps}:${e.$2.repsMax}:${e.$2.sec}:${e.$2.rest}:${e.$2.superset}').join(',')}';
      final twin = sameDay[key];
      if (twin != null) {
        if (planWasEmpty && day.weekday != null) weeklyPlan[day.weekday!] = twin;
        continue;
      }
      final id = createRoutine(day.name);
      sameDay[key] = id;
      setRoutineGroup(id, template.name);
      for (final (ex, entry, own) in resolved) {
        toggleRoutineExercise(id, ex.id);
        final slow = !own && ex.id == 'negative-pull-up' ? entry.slow : null;
        final written = own || template.ownBar && (ownHardness(ex.id) ?? 10) > kLightOwn;
        if (entry.hasPlan && written) {
          setPlannedSets(
            id,
            ex.id,
            List.generate(
              entry.sets.clamp(1, 20),
              (_) => PlannedSet(reps: slow ?? entry.reps, repsMax: slow == null ? entry.repsMax : null, sec: entry.sec),
            ),
          );
        } else {
          bumpRoutineSets(id, ex.id, entry.sets - kDefaultRoutineSets);
        }
        if (entry.rest != null) setRoutineRest(id, ex.id, entry.rest);
        if (entry.superset) toggleChain(id, ex.id);
        if (own && entry.sides && !sidesInRoutine(id, ex.id)) toggleRoutineSides(id, ex.id);
        _letGrow(ex, before, grows: template.grows);
        final note = own ? entry.note : slow == null ? '' : kSlowNote;
        if (note.isNotEmpty) setRoutineExerciseNote(id, ex.id, note);
      }
      for (final ladder in day.ladders) {
        for (final stepId in ladder) {
          if (seen.contains(stepId)) {
            setLadder(id, stepId, ladder);
            break;
          }
        }
      }
      if (planWasEmpty && day.weekday != null) weeklyPlan[day.weekday!] = id;
      made++;
    }
    if (made == 0) return 0;
    persistNow();
    syncTrainReminder();
    notifyListeners();
    return made;
  }

  static const planTemplate = '{\n'
      '  "program": "Upper Lower",\n'
      '  "unit": "kg",\n'
      '  "routines": [\n'
      '    {\n'
      '      "name": "Upper A",\n'
      '      "days": ["Monday", "Thursday"],\n'
      '      "exercises": [\n'
      '        {"name": "Barbell Bench Press", "sets": 4, "reps": 8, "weight": 60, "rest": 90,\n'
      '         "plan": [{"type": "warmup", "reps": 10, "weight": 30}]},\n'
      '        {"name": "Barbell Bent Over Row", "reps": 8, "superset": true,\n'
      '         "plan": [{"reps": 8, "weight": 50}, {"reps": 8, "weight": 50}, {"reps": 6, "weight": 45}]},\n'
      '        {"name": "Dumbbell Biceps Curl", "sets": 3, "reps": 12,\n'
      '         "logging_note": "Log reps per arm and weight per dumbbell."}\n'
      '      ]\n'
      '    },\n'
      '    {\n'
      '      "name": "Cardio and core",\n'
      '      "days": ["Saturday"],\n'
      '      "exercises": [\n'
      '        {"name": "Treadmill Run", "sets": 1, "time": 1800, "distance": 5},\n'
      '        {"name": "Hollow Body Hold", "sets": 3, "time": 45}\n'
      '      ]\n'
      '    }\n'
      '  ]\n'
      '}';

  static const planWeeksTemplate = '{"program": "12 weeks", "weeks": [\n'
      '  {"name": "Week 1", "routines": [{"name": "Day A", "exercises": [{"name": "Barbell Full Squat", "sets": 3, "reps": 8}]}]},\n'
      '  {"name": "Week 2", "routines": [{"name": "Day A", "exercises": [{"name": "Barbell Full Squat", "sets": 4, "reps": 8}]}]}\n'
      ']}';

  String planRequestText() {
    final here = allExercises.where((e) => fitsHere(e) && !isArchived(e.id)).toList();
    final month = DateTime.now().subtract(const Duration(days: 30));
    final recent = sessions.where((s) => s.date.isAfter(month)).length;
    final records = personalRecords.take(5).toList();
    final lines = <String>[
      'GymMane · ${activePlace?.name ?? t.placeAll}',
      t.planAboutMe,
      '- ${t.planBody(profile.sex == 'female' ? t.female : t.male, profile.age, heightLabel(profile.heightCm), weightLabel(profile.weightKg))}',
      '- ${t.planDays(weeklyTarget)}',
      if (sessions.isEmpty) '- ${t.planNoHistory}' else '- ${t.planHistory(recent)}',
      if (records.isNotEmpty) '- ${t.planBestLifts}: ${records.map((r) => '${r.name} ${recordLabel(r)}').join('; ')}',
      t.planAskFirst,
      '',
      t.planIntro,
      t.planFormat,
      planTemplate,
      t.planFormatNotes,
      planWeeksTemplate,
      '',
    ];
    for (final ex in here) {
      final local = exerciseName(ex);
      final label = local == ex.name ? ex.name : '${ex.name} ($local)';
      final mode = modeOf(ex.id);
      lines.add('$label | ${ex.primary} | ${ex.equipment} | ${ex.difficulty}${mode.isEmpty ? '' : ' | $mode'}');
    }
    return lines.join('\n');
  }

  ({int added, List<String> missed, bool readable}) importPlan(String raw, {bool schedule = false}) {
    final plans = parsePlan(raw);
    if (plans.isEmpty) return (added: 0, missed: const [], readable: false);
    final result = applyPlan(plans, schedule: schedule);
    return (added: result.added, missed: result.missed, readable: true);
  }

  Exercise? _planExercise(PlanItem item, {bool create = false}) {
    final byId = item.id == null ? null : exerciseById(item.id!);
    if (byId != null && (item.name.isEmpty || !isCustom(byId.id) || byId.name == item.name)) return byId;
    final byName = matchExerciseByName(item.name);
    if (byName != null) return byName;
    if (!create || (item.muscle ?? '').isEmpty) return null;
    final muscle = kMuscles.any((m) => m.id == item.muscle) ? item.muscle! : 'chest';
    final gear = kEquipment.contains(item.equipment) ? item.equipment! : 'Other';
    final level = kDifficulties.contains(item.level) ? item.level! : 'Beginner';
    final id = addCustomExercise(
        name: item.name,
        primary: muscle,
        equipment: gear,
        difficulty: level,
        steps: item.steps,
        mode: item.mode,
        secondary: item.secondary);
    return exerciseById(id);
  }

  ({int routines, int added, List<String> missed, int owned, bool hasNewNotes}) previewPlan(
    List<PlanRoutine> plans,
  ) {
    var made = 0, added = 0, owned = 0;
    var hasNewNotes = false;
    final missed = <String>[];
    for (final plan in plans) {
      var found = 0;
      for (final item in plan.items) {
        final known = _planExercise(item) != null || (item.muscle ?? '').isNotEmpty;
        if (known) {
          found++;
        } else if (!missed.contains(item.name)) {
          missed.add(item.name);
        }
      }
      if (found == 0) continue;
      made++;
      added += found;
      final existing = _matchingRoutine(plan);
      if (existing == null) continue;
      owned++;
      final known = [for (final item in plan.items) if (_planExercise(item) != null) item];
      for (var i = 0; i < known.length && i < existing.exerciseIds.length; i++) {
        if (known[i].loggingNote.isNotEmpty && !existing.exerciseNotes.containsKey(existing.exerciseIds[i])) {
          hasNewNotes = true;
        }
      }
    }
    return (routines: made, added: added, missed: missed, owned: owned, hasNewNotes: hasNewNotes);
  }

  Routine? _ownedRoutine(PlanRoutine plan, List<String> ids) {
    final name = plan.name.isEmpty ? t.newRoutineName : plan.name;
    return routines.where((r) => _sameRoutine(r, name, ids) && r.group == plan.group).firstOrNull;
  }

  bool ownsPlan(PlanRoutine plan) => _matchingRoutine(plan) != null;

  Routine? _matchingRoutine(PlanRoutine plan) {
    final ids = <String>[];
    for (final item in plan.items) {
      final ex = _planExercise(item);
      if (ex == null) {
        if ((item.muscle ?? '').isNotEmpty) return null;
        continue;
      }
      ids.add(ex.id);
    }
    return ids.isEmpty ? null : _ownedRoutine(plan, ids);
  }

  bool _sameRoutine(Routine r, String name, List<String> ids) =>
      r.name.trim().toLowerCase() == name.trim().toLowerCase() &&
      r.exerciseIds.length == ids.length &&
      [for (var i = 0; i < ids.length; i++) slotExercise(r.exerciseIds[i]) == ids[i]].every((x) => x);

  ({int routines, int added, List<String> missed, int notesAdded}) applyPlan(List<PlanRoutine> plans,
      {bool schedule = false, bool copies = false}) {
    var made = 0, added = 0, notesAdded = 0;
    final missed = <String>[];
    for (final plan in plans) {
      final picked = <(Exercise, PlanItem)>[];
      for (final item in plan.items) {
        final ex = _planExercise(item, create: true);
        if (ex == null) {
          if (!missed.contains(item.name)) missed.add(item.name);
          continue;
        }
        picked.add((ex, item));
      }
      if (picked.isEmpty) continue;
      final name = plan.name.isEmpty ? t.newRoutineName : plan.name;
      final existing = copies ? null : _ownedRoutine(plan, [for (final p in picked) p.$1.id]);
      final id = existing?.id ?? createRoutine(name);
      final slots = <String>[...?existing?.exerciseIds];
      if (existing == null) {
        setRoutineGroup(id, plan.group);
        for (final (ex, item) in picked) {
          final slot = addRoutineSlot(id, ex.id);
          slots.add(slot);
          final sets = _plannedFrom(item, modeOf(ex.id) == 'cardio' ? 1 : kDefaultRoutineSets);
          if (sets.isNotEmpty) {
            setPlannedSets(id, slot, sets);
          } else if (item.sets != null) {
            setRoutineSetCount(id, slot, item.sets!);
          }
          final next = plan.items.elementAtOrNull(plan.items.indexOf(item) + 1);
          final linked = next != null && picked.any((p) => identical(p.$2, next));
          if (item.superset && linked) toggleChain(id, slot);
          if (item.jump && linked) toggleJump(id, slot);
          if (item.ladder.isNotEmpty) {
            final steps = [
              for (final name in item.ladder) ?_planExercise(PlanItem(name, null))?.id,
            ];
            setLadder(id, ex.id, steps.contains(ex.id) ? steps : [ex.id, ...steps]);
          }
          final rest = item.restSec;
          if (rest != null) setRoutineRest(id, slot, rest);
        }
        made++;
        added += picked.length;
      }
      final notes = routineById(id)!.exerciseNotes;
      for (var i = 0; i < picked.length && i < slots.length; i++) {
        final note = picked[i].$2.loggingNote;
        if (note.isEmpty || notes.containsKey(slots[i])) continue;
        notes[slots[i]] = note;
        notesAdded++;
      }
      if (schedule) {
        for (final d in plan.days) {
          weeklyPlan[d] = id;
          _dropMoves(d);
        }
      }
    }
    if (added > 0 || notesAdded > 0 || schedule) {
      persistNow();
      syncTrainReminder();
      notifyListeners();
    }
    return (routines: made, added: added, missed: missed, notesAdded: notesAdded);
  }

  List<PlannedSet> _plannedFrom(PlanItem item, int fallback) {
    final explicit = [
      for (final p in item.plan)
        PlannedSet(
          reps: p.reps ?? item.reps,
          repsMax: p.reps == null ? item.repsMax : p.repsMax,
          weightKg: p.weightKg ?? (p.kind == SetKind.warmup.index ? null : item.weightKg),
          kind: setKindFrom(p.kind),
          sec: p.sec ?? item.sec,
          km: p.km ?? item.km,
        ),
    ];
    final working = explicit.where((p) => p.kind != SetKind.warmup).length;
    final simple = item.reps == null && item.weightKg == null && item.sec == null && item.km == null;
    final wanted = item.sets ?? (working > 0 || simple ? working : fallback);
    if (simple && explicit.isEmpty) return const [];
    return [
      ...explicit,
      for (var i = working; i < wanted.clamp(0, 20); i++)
        PlannedSet(
          reps: item.reps,
          repsMax: item.repsMax,
          weightKg: item.weightKg,
          kind: setKindFrom(item.kind),
          sec: item.sec,
          km: item.km,
        ),
    ];
  }

  static const _kindNames = ['normal', 'warmup', 'drop', 'failure', 'restpause', 'cluster'];

  String exportPlanJson(List<Routine> list, {bool withSchedule = true}) {
    return encodePlan({
      'gymmane': 'plan',
      'v': 1,
      'unit': 'kg',
      'routines': [
        for (final r in list)
          {
            'name': routineTitle(r),
            if (r.group.isNotEmpty) 'group': r.group,
            if (withSchedule)
              'days': [for (var d = 1; d <= 7; d++) if (plannedOn(d, r.id)) d],
            'exercises': [
              for (final (:slot, :ex) in routineSlots(r))
                if (ex.id case final id)
                  {
                    'id': id,
                    'name': ex.name,
                    if (!hasPlan(r, slot) || plannedSets(r, slot).any((p) => p.kind != SetKind.warmup))
                      'sets': routineSets(r, slot),
                    'logging_note': ?r.exerciseNotes[slot],
                    if (hasPlan(r, slot))
                      'plan': [
                        for (final p in plannedSets(r, slot))
                          {
                            if (p.kind != SetKind.normal) 'type': _kindNames[p.kind.index],
                            if (p.reps != null) 'reps': p.reps,
                            if (p.repsMax != null) 'repsMax': p.repsMax,
                            if (p.weightKg != null) 'weight': _round3(p.weightKg!),
                            if (p.sec != null) 'time': p.sec,
                            if (p.km != null) 'distance': p.km,
                          },
                      ],
                    if (chainsToNext(r, slot)) 'superset': true,
                    if (jumpsToNext(r, slot)) 'jumpset': true,
                    if (ladderIn(r, id) case final steps?)
                      'progression': [for (final s in steps) ?exerciseById(s)?.name],
                    'rest': ?(routineRest(r.id, slot) ?? (hasCustomRest(id) ? restFor(id) : null)),
                    if (isCustom(id))
                      'custom': {
                        'muscle': ex.primary,
                        if (ex.secondary.isNotEmpty) 'secondary': ex.secondary,
                        'equipment': ex.equipment,
                        'level': ex.difficulty,
                        if (ex.steps.isNotEmpty) 'steps': ex.steps,
                        if (modeOf(id).isNotEmpty) 'track': modeOf(id),
                      },
                  },
            ],
          },
      ],
    });
  }

  String planSummaryText(List<Routine> list) {
    final out = <String>[];
    for (final r in list) {
      final days = [for (var d = 1; d <= 7; d++) if (plannedOn(d, r.id)) t.weekdayShort(d)];
      out.add(days.isEmpty ? routineTitle(r) : '${routineTitle(r)} · ${days.join(', ')}');
      for (final (:slot, :ex) in routineSlots(r)) {
        final planned = plannedSets(r, slot).where((p) => p.kind != SetKind.warmup).toList();
        final reps = planned.isEmpty ? null : planned.first.reps;
        final kg = planned.isEmpty ? null : planned.first.weightKg;
        final detail = StringBuffer('${routineSets(r, slot)}')..write(reps == null ? '' : ' × $reps');
        if (kg != null) detail.write(' @ ${weightLabelFor(ex.id, kg)}');
        out.add('• ${exerciseName(ex)} — $detail${chainsToNext(r, slot) ? ' +' : ''}');
      }
      out.add('');
    }
    return out.join('\n').trim();
  }

  static String _sessionKey(LoggedSession s, [DateTime? at]) =>
      '${(at ?? s.date).microsecondsSinceEpoch}|${s.exercises.map((e) => '${_importKey(e)}:${e.sets.length}').join(',')}';

  static final _otherScript = RegExp(r'(?!\p{Script=Latin})\p{L}', unicode: true);

  static String _importedId(String name) {
    final plain = _otherScript.hasMatch(name)
        ? name.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true), ' ').trim()
        : _normName(name);
    return 'imp:${plain.replaceAll(' ', '-')}';
  }

  static String _importKey(LoggedExercise e) => e.id.startsWith('imp:') ? _importedId(e.name) : e.id;

  static List<String> _workKeys(LoggedSession s) => [
        for (final e in s.exercises)
          for (final set in e.sets)
            if (set.counts)
              '${_importKey(e)}|${set.reps}|${set.weight.toStringAsFixed(2)}|${set.sec ?? 0}|${(set.km ?? 0).toStringAsFixed(2)}',
      ];

  static bool _dayAlreadyHas(Map<DateTime, List<LoggedSession>> days, LoggedSession s) {
    if (s.durationSec > 0 || s.date != dayOf(s.date)) return false;
    final have = [for (final other in days[s.date] ?? const <LoggedSession>[]) ..._workKeys(other)];
    return _workKeys(s).every(have.remove);
  }

  int importParsedSessions(List<ParsedSession> parsed) {
    final seen = {
      for (final s in sessions) ...[
        _sessionKey(s),
        if (s.durationSec > 0) _sessionKey(s, s.date.add(Duration(seconds: s.durationSec))),
      ],
    };
    final days = <DateTime, List<LoggedSession>>{};
    for (final s in sessions) {
      for (final day in {s.dayKey, dayOf(s.date.toLocal())}) {
        (days[day] ??= []).add(s);
      }
    }
    var added = 0;
    for (final ps in parsed) {
      final exs = <LoggedExercise>[];
      for (final pe in ps.exercises) {
        if (pe.sets.isEmpty) continue;
        final match = (pe.id == null ? null : exerciseById(pe.id!)) ?? matchExerciseByName(pe.name);
        final id = match?.id ?? _importedId(pe.name);
        final hint = (pe.muscle ?? '').toLowerCase();
        final primary =
            match?.primary ?? (kFilterMuscles.contains(hint) ? hint : guessMuscle(pe.name) ?? 'other');
        exs.add(LoggedExercise(id, match?.name ?? pe.name, primary,
            [for (final s in pe.sets) LoggedSet(s.reps, _importedLoad(match?.id, s), rpe: s.rpe, note: s.note, sec: s.sec, km: s.km)]));
      }
      if (exs.isEmpty) continue;
      final end = ps.atEnd ? ps.date : ps.date.add(Duration(seconds: ps.durationSec));
      final ls = LoggedSession(end, ps.durationSec, exs, hrAvg: ps.hrAvg, hrMax: ps.hrMax, route: ps.route, name: ps.name);
      final key = _sessionKey(ls);
      if (seen.contains(key) || _dayAlreadyHas(days, ls)) continue;
      sessions.add(ls);
      seen.add(key);
      added++;
    }
    if (added > 0) {
      sessions.sort((a, b) => a.date.compareTo(b.date));
      _persist();
      notifyListeners();
    }
    return added;
  }

  double _importedLoad(String? id, ParsedSet s) {
    final body = s.bodyKg ?? 0;
    if (id == null || body <= 0 || s.weightKg < body / 2 || !canCarryBody(id) || isAssisted(id)) return s.weightKg;
    if (!carriesBody(id)) return 0;
    final extra = s.weightKg - body * bodyShareOf(id) / 100;
    return extra < 0.5 ? 0 : extra;
  }

  int importParsedWeights(List<ParsedWeight> parsed) {
    final seen = bodyweight.map((e) => _dayKey(e.date)).toSet();
    final fatSeen = {for (final m in measures) if (m.key == 'bodyfat') _dayKey(m.date)};
    var added = 0;
    var fats = 0;
    for (final w in parsed) {
      if (!(w.kg >= 20 && w.kg <= 400)) continue;
      if (w.fat != null && fatSeen.add(_dayKey(w.date))) {
        measures.add(BodyMeasure(w.date, 'bodyfat', (w.fat! * 10).round() / 10));
        fats++;
      }
      if (!seen.add(_dayKey(w.date))) continue;
      bodyweight.add(BodyweightEntry(w.date, _round3(w.kg)));
      added++;
    }
    if (fats > 0 && added == 0) {
      _persist();
      notifyListeners();
    }
    if (added > 0) {
      bodyweight.sort((a, b) => a.date.compareTo(b.date));
      final latest = latestBodyweight;
      if (latest != null) {
        profile.weightKg = latest.kg;
        _seedCalculatorsFromProfile();
      }
      _persist();
      notifyListeners();
    }
    return added > 0 ? added : fats;
  }

  @override
  void setDayCutoff(int hour) {
    if (hour.clamp(0, kMaxDayCutoff) == dayCutoffHour) return;
    super.setDayCutoff(hour);
    syncTrainReminder();
    syncPhotoReminder();
  }

  bool handleBack() {
    if (choosing) {
      stopChoosing();
      return true;
    }
    switch (route) {
      case 'exercise-detail':
        closeExerciseDetail();
      case 'about':
        backFromAbout();
      case 'routines':
        backFromRoutines();
      case 'routine-edit':
        closeRoutineEdit();
      case 'places':
        backFromPlaces();
      case 'passes':
        backFromGymPasses();
      case 'timeline':
        backFromTimeline();
      case 'compare':
        backFromCompare();
      case 'train':
        trainStep == 'review' ? trainBack() : closeTrain();
      case 'preferences':
        backFromPreferences();
      case 'moments':
        backFromMoments();
      case 'ai-plan':
        backFromAiPlan();
      case 'home':
        if (routeDepth == 0) return false;
        popRoute();
        return route != 'home';
      default:
        popRoute();
    }
    return true;
  }

  @override
  Object? pageOf(String route) => switch (route) {
        'exercise-detail' => activeExerciseId,
        'routine-edit' || 'my-workout' => activeRoutineId,
        'workout' => viewedSession,
        'history' => historyMonth,
        _ => null,
      };

  @override
  bool pageBack(String route, Object? of) {
    switch (route) {
      case 'exercise-detail':
        if (of is! String || exerciseById(of) == null) return false;
        activeExerciseId = of;
      case 'routine-edit' || 'my-workout':
        final r = of is String ? _routine(of) : null;
        if (r == null || (route == 'my-workout' && routineSlots(r).isEmpty)) return false;
        activeRoutineId = r.id;
      case 'workout':
        if (of is! LoggedSession || !sessions.contains(of)) return false;
        viewedSession = of;
      case 'history':
        historyMonth = of as DateTime;
      case 'session':
        return session != null;
      case 'nutrition':
        return nutritionBeta;
    }
    return true;
  }

  void goAbout() => pushRoute('about');

  void backFromAbout() => popRoute(fallback: 'settings');

  @override
  void dispose() {
    _sessionTimer?.cancel();
    _restTimer?.cancel();
    super.dispose();
  }
}

final fit = FitState();
