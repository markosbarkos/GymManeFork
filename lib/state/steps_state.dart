part of 'fit_state.dart';

mixin StepsState on FitCore {
  static const _keepDays = 30;

  bool stepsOn = false;
  int stepsGoal = 8000;
  HealthAccess stepsAccess = HealthAccess.unsupported;
  final Map<String, int> stepsByDay = {};
  final Set<String> stepsBandDays = {};
  bool stepsWaiting = false;
  Future<void>? _stepsRunning;

  static String _sk(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool get stepsAvailable => stepsAccess != HealthAccess.unsupported;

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
    final days = quick
        ? only
        : stepsBandDays.isNotEmpty || only != null
            ? stepsWeekDays
            : [for (var i = _keepDays - 1; i >= 0; i--) shiftDays(today, -i)];
    final band = await HealthSteps.read(days, band: true);
    if (quick && (band?[today] ?? 0) == 0) return;
    final all = await HealthSteps.read(days);
    if (band == null && all == null) {
      if (changed) notifyListeners();
      return;
    }
    final picked = pickSteps(today, band ?? const {}, all ?? const {});
    var dirty = stepsWaiting != picked.waiting;
    stepsWaiting = picked.waiting;
    picked.days.forEach((day, v) {
      final key = _sk(day);
      final (n, fromBand) = v;
      if (n <= 0) return;
      if (!fromBand && (band == null || picked.waiting && day == today) && stepsBandDays.contains(key)) return;
      if (stepsByDay[key] == n && stepsBandDays.contains(key) == fromBand) return;
      stepsByDay[key] = n;
      fromBand ? stepsBandDays.add(key) : stepsBandDays.remove(key);
      dirty = true;
    });
    final now = DateTime.now();
    final oldest = _sk(DateTime(now.year, now.month, now.day - _keepDays));
    final before = stepsByDay.length;
    stepsByDay.removeWhere((k, _) => k.compareTo(oldest) < 0);
    stepsBandDays.removeWhere((k) => k.compareTo(oldest) < 0);
    if (stepsByDay.length != before) dirty = true;
    if (dirty) _persist();
    if (dirty || changed) notifyListeners();
  }

  Future<bool> setStepsOn(bool on) async {
    if (on && !await HealthSteps.request()) {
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
