part of 'fit_state.dart';

mixin CoachState on FitCore, ToolsState, LibraryState, SettingsState, PlacesState, LevelState {
  FreeWeek freeWeek = const FreeWeek();
  final Map<String, Set<String>> gear = {};
  final Map<String, Set<String>> _gearBefore = {};
  final Map<String, GymPlace> _placesBefore = {};
  final Set<String> _madePlaces = {};

  List<String> get spots => [
        for (final s in kSpots)
          if (gear.containsKey(s)) s,
      ];

  static const startDays = 2;

  int get trainDays => startDays;

  bool _sexPicked = false;

  bool get sexKnown => onboarded || _sexPicked;

  void pickSex(String sex) {
    _sexPicked = true;
    updateProfile(sex: sex);
  }

  void useImperial() {
    if (onboarded) return;
    setUnits('lb');
    setLengthUnits('in');
  }

  void finishSetup() {
    _madePlaces.clear();
    if (!onboarded) completeOnboarding();
  }

  bool get setUp => !freeWeek.isEmpty && gear.isNotEmpty;

  void loadCoach(Object? raw) {
    final j = raw is Map ? raw : const {};
    _sexPicked = j['sex'] == true;
    freeWeek = FreeWeek.fromJson(j['free']);
    _placesBefore.clear();
    gear
      ..clear()
      ..addAll(_itemsFrom(j['gear']));
    _gearBefore
      ..clear()
      ..addAll(_itemsFrom(j['had'])..removeWhere((spot, _) => gear.containsKey(spot)));
  }

  static Map<String, Set<String>> _itemsFrom(Object? raw) => {
        for (final s in kSpots)
          if ((raw is Map ? raw[s] : null) case final List list) s: {...list.whereType<String>().where(kItems.contains)},
      };

  Map<String, dynamic>? coachJson() => freeWeek.isEmpty && gear.isEmpty && _gearBefore.isEmpty && !_sexPicked
      ? null
      : {
          if (_sexPicked) 'sex': true,
          if (!freeWeek.isEmpty) 'free': freeWeek.toJson(),
          if (gear.isNotEmpty) 'gear': {for (final s in spots) s: [...gear[s]!]},
          if (_gearBefore.isNotEmpty) 'had': {for (final e in _gearBefore.entries) e.key: [...e.value]},
        };

  void setFreeWeek(FreeWeek week) {
    freeWeek = week;
    _persist();
    notifyListeners();
  }

  void toggleSpot(String spot) {
    final had = gear.remove(spot);
    had == null ? gear[spot] = _gearBefore.remove(spot) ?? {...kSpotStart[spot]!} : _gearBefore[spot] = had;
    _savePlaces();
    _persist();
    notifyListeners();
  }

  void toggleItem(String spot, String item) {
    final has = gear[spot];
    if (has == null) return;
    if (!has.remove(item)) has.add(item);
    _savePlaces();
    _persist();
    notifyListeners();
  }

  List<String> itemsToShow(String spot, String query) {
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      return [
        for (final i in kItems)
          if ((kOnlyAt[i] ?? spot) == spot && t.itemName(i).toLowerCase().contains(q)) i,
      ];
    }
    final has = gear[spot] ?? const {}, common = kSpotItems[spot]!, usual = kSpotStart[spot]!;
    return [
      for (final i in kItems)
        if (common.contains(i) || has.contains(i) && !usual.contains(i)) i,
    ];
  }

  List<int> pickDays(int n) => freeWeek.spread(n);

  List<({int day, FreeTime time})> trainTimes(int days) => [
        for (final d in pickDays(days)) (day: d, time: freeWeek.best(d)!),
      ];

  void _savePlaces() {
    places.removeWhere((p) {
      final off = _madePlaces.contains(p.id) && !gear.containsKey(p.kind);
      if (off && p.kind != null) _placesBefore[p.kind!] = p;
      return off;
    });
    if (activePlace == null) activePlaceId = '';
    for (final spot in spots) {
      final equipment = gearOfItems(gear[spot]!);
      final name = t.placePresetName(spot);
      final at = places.indexWhere((p) => p.kind == spot || p.kind == null && p.name == name);
      if (at < 0) {
        final kept = _placesBefore.remove(spot);
        if (kept != null) places.add(kept.copyWith(equipment: equipment));
        final id = kept?.id ?? addPlace(name, equipment: equipment, kind: spot);
        _madePlaces.add(id);
        if (activePlaceId.isEmpty) activePlaceId = id;
      } else {
        places[at] = places[at].copyWith(equipment: equipment, kind: spot);
      }
    }
  }
}
