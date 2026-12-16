part of 'fit_state.dart';

mixin ToolsState on FitCore {
  int calAge = 28;
  double calHeight = 175;
  double calWeight = 75;
  String calSex = 'male';
  double calActivity = 1.55;
  double? plateBar;

  void _seedCalculatorsFromProfile() {
    calAge = profile.age;
    calHeight = profile.heightCm;
    calWeight = profile.weightKg;
    calSex = profile.sex;
    calActivity = profile.activity;
  }

  double bestLift(String id) => 0;

  double get _bmr => calSex == 'male'
      ? 10 * calWeight + 6.25 * calHeight - 5 * calAge + 5
      : 10 * calWeight + 6.25 * calHeight - 5 * calAge - 161;

  int get tdee => (_bmr * calActivity).round();

  double? get suggestedActivity {
    if (sessions.isEmpty) return null;
    final since = DateTime.now().subtract(const Duration(days: 28));
    final perWeek = sessions.where((s) => s.date.isAfter(since)).length / 4;
    if (perWeek < 1) return 1.2;
    if (perWeek < 3) return 1.375;
    if (perWeek < 5.5) return 1.55;
    return 1.725;
  }

  List<double> get barOptions => isLb ? const [45, 35, 15] : const [20, 15, 10];

  List<double> get plateSizes =>
      isLb ? const [45, 35, 25, 10, 5, 2.5, 1.25] : const [25, 20, 15, 10, 5, 2.5, 2, 1.25, 1, 0.5];

  List<double> get _plateSteps =>
      isLb ? const [45, 35, 25, 10, 5, 2.5] : const [25, 20, 15, 10, 5, 2.5, 1.25];

  double get defaultBar {
    final placeBar = placeBarKg;
    if (placeBar != null) return _roundWeight(toDisplayWeight(placeBar));
    final own = plateBar;
    if (own != null) return _roundWeight(toDisplayWeight(own));
    return isLb ? 45 : 20;
  }

  Map<double, int>? get plateStockDisplay {
    final stock = plateStockKg;
    if (stock == null) return null;
    return {for (final e in stock.entries) _roundWeight(toDisplayWeight(e.key)): e.value};
  }

  List<({double weight, int count})> platesPerSide(double displayTarget, double displayBar) {
    final stock = plateStockDisplay;
    final steps = stock == null
        ? _plateSteps
        : (stock.keys.toList()..sort((a, b) => b.compareTo(a)));
    double perSide = math.max(0, (displayTarget - displayBar) / 2);
    final out = <({double weight, int count})>[];
    for (final p in steps) {
      var count = (perSide / p + 1e-6).floor();
      if (stock != null) count = math.min(count, stock[p] ?? 0);
      if (count > 0) {
        out.add((weight: p, count: count));
        perSide = _round1(perSide - count * p);
      }
    }
    return out;
  }

  double loadableTotal(double displayTarget, double displayBar) {
    final parts = platesPerSide(displayTarget, displayBar);
    return _round1(displayBar + parts.fold<double>(0, (a, p) => a + p.weight * p.count) * 2);
  }

  bool hasOwnBar(String id) => exerciseBar.containsKey(id);

  double barFor(String id, {String equipment = 'Barbell'}) {
    final kg = exerciseBar[id];
    if (kg != null) return _roundWeight(toDisplayWeight(kg));
    return equipment == 'Barbell' ? defaultBar : 0;
  }

  void setExerciseBar(String id, double? displayKg) {
    if (displayKg == null) {
      exerciseBar.remove(id);
    } else {
      exerciseBar[id] = fromDisplayWeight(displayKg.clamp(0, isLb ? 1100 : 500).toDouble());
    }
    _persist();
    notifyListeners();
  }

  String? plateHint(String equipment, double weightKg, {String id = ''}) {
    if (equipment != 'Barbell' && !hasOwnBar(id)) return null;
    final bar = barFor(id, equipment: equipment);
    final target = _roundWeight(toDisplayWeight(weightKg));
    if (target <= bar) return null;
    final parts = platesPerSide(target, bar);
    if (parts.isEmpty) return null;
    return parts
        .map((p) => p.count == 1 ? fmt(p.weight) : '${fmt(p.weight)}×${p.count}')
        .join(' · ');
  }

  bool get customRamp =>
      warmupRamp.length != kWarmupRamp.length || [for (var i = 0; i < warmupRamp.length; i++) warmupRamp[i] != kWarmupRamp[i]].any((x) => x);

  double _clamp(double v, double? min, double? max) {
    if (min != null) v = math.max(min, v);
    if (max != null) v = math.min(max, v);
    return (v * 100).round() / 100;
  }
}
