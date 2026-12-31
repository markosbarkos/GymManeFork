part of 'fit_state.dart';

mixin StepsState on FitCore, XiaomiState {
  static const _readDays = 30;

  bool stepsOn = false;
  int stepsGoal = 8000;
  HealthAccess stepsAccess = HealthAccess.unsupported;
  final Map<String, int> stepsByDay = {};
  final Set<String> stepsBandDays = {};
  bool stepsWaiting = false;
  Future<void>? _stepsRunning;
  DateTime? _stepsRead;

  static String _sk(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool get healthConnectHere => stepsAccess != HealthAccess.unsupported;

  bool get stepsAvailable => stepsAccess != HealthAccess.unsupported || xiaomiOn;

  bool get stepsReady => stepsAccess == HealthAccess.granted || xiaomiOn;

  int get stepsToday => stepsOnDay(todayDate());

  int stepsOnDay(DateTime day) => stepsByDay[_sk(day)] ?? 0;

  bool stepsFromBand(DateTime day) => stepsBandDays.contains(_sk(day));

  static ({Map<DateTime, (int, bool)> days, bool waiting}) pickSteps(
      DateTime today, Map<DateTime, int> band, Map<DateTime, int> all) {
    final week = shiftDays(today, -6);
    final worn = band.entries.any((e) => e.value > 0 && !e.key.isBefore(week));
    final waiting = worn && (band[today] ?? 0) == 0;
    return (
      days: {
        for (final day in {...band.keys, ...all.keys})
          if ((band[day] ?? 0) > 0)
            day: (band[day]!, true)
          else
            day: (all[day] ?? 0, false),
      },
      waiting: waiting,
    );
  }

  static (int, bool) withXiaomiSteps((int, bool) own, int? cloud, {bool whole = false}) =>
      cloud != null && cloud > 0 && (whole || !own.$2 || cloud > own.$1) ? (cloud, true) : own;

  bool _wholeSteps(String key) => key != _sk(todayDate()) && xiaomi.tells('steps', key);

  @override
  void xiaomiJoined() {
    stepsOn = true;
    super.xiaomiJoined();
  }

  @override
  void xiaomiLanded() {
    if (xiaomiHeld) {
      for (final e in xiaomi.steps.entries) {
        final own = (stepsByDay[e.key] ?? 0, stepsBandDays.contains(e.key));
        final (n, worn) = withXiaomiSteps(own, e.value, whole: _wholeSteps(e.key));
        if (n <= 0 || !worn) continue;
        stepsByDay[e.key] = n;
        stepsBandDays.add(e.key);
      }
      if ((xiaomi.steps[_sk(todayDate())] ?? 0) > 0) stepsWaiting = false;
    }
    super.xiaomiLanded();
  }

  List<DateTime> get stepsWeekDays {
    final today = todayDate();
    return [for (var i = 6; i >= 0; i--) shiftDays(today, -i)];
  }

  void loadSteps(Map<String, dynamic>? j) {
    stepsOn = j?['on'] as bool? ?? false;
    stepsGoal = ((j?['goal'] as num?)?.toInt() ?? 8000).clamp(1000, 50000);
    stepsByDay
      ..clear()
      ..addAll(((j?['days'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k as String, (v as num).toInt())));
    stepsBandDays
      ..clear()
      ..addAll([for (final k in (j?['band'] as List?) ?? const []) if (k is String) k]);
    stepsWaiting = false;
    _stepsRead = stepsByDay.isEmpty ? null : DateTime.tryParse(stepsByDay.keys.reduce((a, b) => a.compareTo(b) >= 0 ? a : b));
  }

  Map<String, dynamic> stepsJson() => {
        if (stepsOn) 'on': true,
        if (stepsGoal != 8000) 'goal': stepsGoal,
        if (stepsByDay.isNotEmpty) 'days': stepsByDay,
        if (stepsBandDays.isNotEmpty) 'band': [...stepsBandDays],
      };

  Future<void> refreshSteps() => _stepsRunning ??= _syncSteps().whenComplete(() => _stepsRunning = null);

  Future<void> pollSteps() =>
      _stepsRunning ??= _syncSteps(only: [todayDate()]).whenComplete(() => _stepsRunning = null);

  Future<void> _syncSteps({List<DateTime>? only}) async {
    final access = await HealthSteps.access();
    final changed = access != stepsAccess;
    stepsAccess = access;
    if (!stepsOn || access != HealthAccess.granted) {
      if (changed) notifyListeners();
      return;
    }
    final today = todayDate();
    final quick = only != null && stepsBandDays.contains(_sk(today));
    final read = _stepsRead;
    final reach = stepsBandDays.isEmpty && only == null
        ? _readDays
        : read == null ? 7 : (daysBetween(read, today) + 1).clamp(7, _readDays);
    final days = quick ? only : [for (var i = reach - 1; i >= 0; i--) shiftDays(today, -i)];
    final band = await HealthSteps.read(days, band: true);
    if (quick && (band?[today] ?? 0) == 0) return;
    final all = await HealthSteps.read(days);
    if (!stepsOn) return;
    if (band == null && all == null) {
      if (changed) notifyListeners();
      return;
    }
    if (band != null && all != null && !quick && identical(read, _stepsRead)) _stepsRead = today;
    final picked = pickSteps(today, band ?? const {}, all ?? const {});
    final waiting = picked.waiting && (!xiaomiOn || (xiaomi.steps[_sk(today)] ?? 0) == 0);
    var dirty = stepsWaiting != waiting;
    stepsWaiting = waiting;
    picked.days.forEach((day, v) {
      final key = _sk(day);
      final (n, fromBand) =
          withXiaomiSteps(v, xiaomiOn || day != today ? xiaomi.steps[key] : null, whole: _wholeSteps(key));
      if (n <= 0) return;
      if (!fromBand && (band == null || waiting && day == today) && stepsBandDays.contains(key)) return;
      if (stepsByDay[key] == n && stepsBandDays.contains(key) == fromBand) return;
      stepsByDay[key] = n;
      fromBand ? stepsBandDays.add(key) : stepsBandDays.remove(key);
      dirty = true;
    });
    final oldest = HealthState.oldestKept(stepsByDay.keys, today);
    final before = stepsByDay.length;
    stepsByDay.removeWhere((k, _) => k.compareTo(oldest) < 0);
    stepsBandDays.removeWhere((k) => k.compareTo(oldest) < 0);
    if (stepsByDay.length != before) dirty = true;
    if (dirty) _persist();
    if (dirty || changed) notifyListeners();
  }

  Future<bool> setStepsOn(bool on) async {
    if (on && !xiaomiOn && !await HealthSteps.request()) {
      await refreshSteps();
      return false;
    }
    stepsOn = on;
    _persist();
    notifyListeners();
    if (on) await _freshSteps();
    return true;
  }

  @override
  Future<void> stepsAllowed() async {
    if (!stepsOn) {
      stepsOn = true;
      _persist();
      notifyListeners();
    }
    await _freshSteps();
  }

  Future<void> askStepsAccess() async {
    if (!await HealthSteps.request()) await HealthSteps.openSettings();
    await _freshSteps();
  }

  Future<void> _freshSteps() async {
    await _stepsRunning;
    await refreshSteps();
  }

  void setStepsGoal(int goal) {
    stepsGoal = goal.clamp(1000, 50000);
    _persist();
    notifyListeners();
  }
}
