part of 'fit_state.dart';

typedef FoodAmount = ({double servings, bool cooked});

mixin NutritionState on FitCore, ToolsState, StatsState, HealthState {
  final List<FoodItem> foods = [];
  final List<FoodEntry> foodLog = [];
  final List<WaterSip> waterLog = [];
  final List<Recipe> recipes = [];
  final Set<String> archivedRecipes = {};
  final Set<String> archivedFoods = {};
  final Set<String> archivedPlans = {};
  bool showArchivedFoods = false;
  bool showArchivedPlans = false;
  bool showArchivedRecipes = false;
  final List<Batch> batches = [];
  final List<String> favoriteFoods = [];
  final List<MealPlan> mealPlans = [];
  final Map<int, String> mealWeek = {};
  final List<MealGuide> mealGuides = [];
  final List<MealSlot> mealSlots = [...kDefaultMeals];
  final Set<Tracker> trackers = {...Tracker.values}..removeAll(kTrackersOffByDefault);
  NutritionGoals nutritionGoals = const NutritionGoals();
  bool nutritionGoalsSet = false;
  bool ownWaterGoal = false;
  bool ownFiberGoal = false;
  NutritionGoals? restGoals;
  bool addBurned = false;
  bool nutritionBeta = true;
  bool useKj = false;
  bool vesselMotion = true;
  bool hcFood = false;
  Map<String, int>? _hcFoodSent;
  Timer? _hcFoodTimer;
  bool _hcFoodBusy = false;
  double weightGoalKg = 0;
  String shakeFoodId = '';
  final List<String> shakeFoods = [];
  DateTime nutritionDay = todayDate();
  DateTime _nutritionSetOn = todayDate();
  int _foodSeq = 0;

  static String _dk(DateTime at) {
    final d = dayOf(at);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  bool get nutritionOnToday => todayDate() == nutritionDay;

  String _newId(String prefix) => '$prefix${DateTime.now().microsecondsSinceEpoch}-${_foodSeq++}';

  NutritionGoals get activeGoals => nutritionGoalsSet ? nutritionGoals : suggestedGoals;

  double get _nutritionWeight {
    final w = latestBodyweight?.kg ?? profile.weightKg;
    return w > 0 ? w : 75;
  }

  NutritionGoals get suggestedGoals {
    final kg = _nutritionWeight;
    final base = tdee > 0 ? tdee : (kg * 30).round();
    final aim = weightGoalKg <= 0 ? 0.0 : weightGoalKg - kg;
    final cutting = aim < -0.5, bulking = aim > 0.5;
    final least = profile.sex == 'female' ? 1200 : 1500;
    final kcal = (base + (cutting ? -500 : bulking ? 300 : 0)).clamp(least, 9000).toInt();
    final protein = (kg * (cutting ? 2.0 : 1.8)).round();
    final fat = (kg * 0.8).round();
    final carbs = math.max(0, ((kcal - protein * 4 - fat * 9) / 4).round());
    final water = ((kg * 35) / 250).round() * 250;
    return NutritionGoals(
      kcal: kcal,
      protein: protein,
      carbs: carbs,
      fat: fat,
      waterMl: ownWaterGoal ? nutritionGoals.waterMl : water.clamp(1000, 6000),
      glassMl: nutritionGoals.glassMl,
      fiber: ownFiberGoal ? nutritionGoals.fiber : (kcal * 14 / 1000).round().clamp(15, 60),
      sugar: nutritionGoals.sugar,
      sodium: nutritionGoals.sodium,
    );
  }

  void setNutritionGoals(NutritionGoals g) {
    final now = activeGoals;
    if (g.kcal != now.kcal || g.protein != now.protein || g.carbs != now.carbs || g.fat != now.fat) {
      nutritionGoalsSet = true;
    }
    if (g.waterMl != now.waterMl) ownWaterGoal = true;
    if (g.fiber != now.fiber) ownFiberGoal = true;
    nutritionGoals = g;
    _persist();
    notifyListeners();
  }

  bool get goalsFollowProfile => !nutritionGoalsSet && !ownWaterGoal && !ownFiberGoal;

  void followProfileGoals() {
    nutritionGoalsSet = false;
    ownWaterGoal = false;
    ownFiberGoal = false;
    _persist();
    notifyListeners();
  }

  void setRestGoals(NutritionGoals? g) {
    restGoals = g;
    _persist();
    notifyListeners();
  }

  void splitRestGoals(bool on) {
    final g = activeGoals;
    final kcal = (g.kcal * 0.85 / 10).round() * 10;
    final carbs = math.max(10, g.carbs - ((g.kcal - kcal) / 4).round());
    setRestGoals(on ? g.copyWith(kcal: kcal, carbs: carbs) : null);
  }

  bool isTrainingDay(DateTime day) {
    final key = _dayKey(day);
    if (_sessionsOnDay(key).isNotEmpty || _sessionsOnDay(shiftDays(key, -1)).any((s) => _dayKey(s.date) == key)) return true;
    if (key.isBefore(todayDate())) return false;
    return hasPlanOn(key);
  }

  NutritionGoals goalsFor(DateTime day) {
    final rest = restGoals;
    if (rest == null || isTrainingDay(day)) return activeGoals;
    final a = activeGoals;
    return rest.copyWith(
        waterMl: a.waterMl,
        glassMl: a.glassMl,
        fiber: a.fiber,
        sugar: a.sugar,
        sodium: a.sodium);
  }

  double vitalGoal(Nutrient v) => vitalNeed(v, female: profile.sex == 'female', age: profile.age);

  ({int known, int total}) vitalsCoverage(DateTime day) {
    final items = entriesOn(day).where((e) => e.total.kcal > 0).toList();
    return (known: items.where((e) => e.per.hasMicros).length, total: items.length);
  }

  int vitalGapsOn(DateTime day) =>
      entriesOn(day).where((e) => e.per.hasMicros).fold(0, (gaps, e) => gaps | e.per.microGaps);

  List<(Nutrient, double)> lowVitals(DateTime day, {int count = 4}) =>
      lowestVitals(totalOn(day), vitalGoal, count: count);

  (Nutrient, Recipe)? vitalHelp(DateTime day) {
    final fits = mealsThatFit(openMeal, count: 200);
    if (fits.isEmpty) return null;
    final gaps = vitalGapsOn(day);
    for (final (v, share) in lowVitals(day, count: Nutrient.values.length)) {
      if (share >= 1) return null;
      if (vitalGapIn(gaps, v)) continue;
      final need = vitalGoal(v);
      Recipe? best;
      var most = 0.15;
      for (final r in fits) {
        final part = vitalIn(r.total, v) / need;
        if (part > most) {
          most = part;
          best = r;
        }
      }
      if (best != null) return (v, best);
    }
    return null;
  }

  bool _microsAdded = false;

  void addLibraryMicros() {
    if (_microsAdded || !FoodLibrary.ready) return;
    _microsAdded = true;
    var changed = false;
    FoodEntry fill(FoodEntry e) {
      if (e.per.hasMicros || !e.foodId.startsWith(kLibraryPrefix) || e.grams <= 0) return e;
      final lib = FoodLibrary.byId(e.foodId)?.per100;
      if (lib == null || !lib.hasMicros) return e;
      changed = true;
      return e.copyWith(per: e.per.fillFrom(lib * (e.grams / 100)));
    }

    for (var i = 0; i < foodLog.length; i++) {
      foodLog[i] = fill(foodLog[i]);
    }
    for (var i = 0; i < recipes.length; i++) {
      final items = [for (final e in recipes[i].items) fill(e)];
      if (!listEquals(items, recipes[i].items)) recipes[i] = recipes[i].copyWith(items: items);
    }
    for (var i = 0; i < shakeMix.length; i++) {
      shakeMix[i] = fill(shakeMix[i]);
    }
    if (changed) _persist();
  }

  static const double _liftMet = 5;

  int burnedOn(DateTime day) {
    final key = _dayKey(day);
    var kcal = 0.0;
    for (final s in _sessionsOnDay(key)) {
      if (s.kcal case final counted?) {
        kcal += counted;
        continue;
      }
      var cardioSec = 0;
      for (final e in s.exercises) {
        final c = cardioKcal(s, e);
        if (c == null) continue;
        kcal += c.active;
        cardioSec += c.sec;
      }
      kcal += (_liftMet - 1) * _nutritionWeight * math.max(0, s.durationSec - cardioSec) / 3600;
    }
    return kcal.round();
  }

  ({int kcal, bool exact}) burnedShown(DateTime day) {
    final band = addBurned ? null : healthOnDay(HealthMetric.activeKcal, day)?.first;
    return band != null && band > 0 ? (kcal: band.round(), exact: true) : (kcal: burnedOn(day), exact: false);
  }

  int kcalBudgetOn(DateTime day) => goalsFor(day).kcal + (addBurned ? burnedOn(day) : 0);

  void setAddBurned(bool on) {
    addBurned = on;
    _persist();
    notifyListeners();
  }

  void setVesselMotion(bool on) {
    vesselMotion = on;
    _persist();
    notifyListeners();
  }

  void setUseKj(bool on) {
    useKj = on;
    _persist();
    notifyListeners();
  }

  int energyOf(num kcal) => (useKj ? kcal * 4.184 : kcal).round();

  double kcalFromShown(double v) => useKj ? v / 4.184 : v;

  String get energyUnit => useKj ? 'kJ' : 'kcal';

  String energyMark(Macros m) => m.guess ? '≈ ' : '';

  String energyText(Macros m) => '${energyMark(m)}${energyOf(m.kcal)} $energyUnit';

  String weightAim = '';

  void setWeightAim(String aim) {
    weightAim = const {'lose', 'gain', 'hold'}.contains(aim) ? aim : '';
    _persist();
    notifyListeners();
  }

  String get effectiveWeightAim {
    if (weightAim.isNotEmpty) return weightAim;
    final kg = latestBodyweight?.kg ?? 0;
    if (weightGoalKg <= 0 || kg <= 0) return '';
    final gap = weightGoalKg - kg;
    if (gap.abs() < kg * 0.01) return 'hold';
    return gap < 0 ? 'lose' : 'gain';
  }

  static const paceCorridors = {'lose': (-1.0, -0.5), 'gain': (0.25, 0.5), 'hold': (-0.25, 0.25)};

  ({double kgPerWeek, double pctPerWeek})? get weightPace {
    final now = DateTime.now();
    final from = now.subtract(const Duration(days: 21));
    final pts = [for (final b in bodyweight) if (!b.date.isBefore(from)) b]
      ..sort((a, b) => a.date.compareTo(b.date));
    if (pts.length < 3 || pts.last.date.difference(pts.first.date).inDays < 7) return null;
    final xs = [for (final p in pts) p.date.difference(pts.first.date).inMinutes / 1440];
    final ys = [for (final p in pts) p.kg];
    final mx = xs.reduce((a, b) => a + b) / xs.length;
    final my = ys.reduce((a, b) => a + b) / ys.length;
    var num = 0.0, den = 0.0;
    for (var i = 0; i < xs.length; i++) {
      num += (xs[i] - mx) * (ys[i] - my);
      den += (xs[i] - mx) * (xs[i] - mx);
    }
    if (den <= 0 || my <= 0) return null;
    final perWeek = num / den * 7;
    return (kgPerWeek: perWeek, pctPerWeek: perWeek / my * 100);
  }

  String? get weightPaceStatus {
    final pace = weightPace;
    final band = paceCorridors[effectiveWeightAim];
    if (pace == null || band == null) return null;
    final p = pace.pctPerWeek;
    final (lo, hi) = band;
    if (p >= lo && p <= hi) return 'onPace';
    if (effectiveWeightAim == 'hold') return 'drifting';
    final towards = effectiveWeightAim == 'lose' ? p < 0 : p > 0;
    if (!towards) return 'wrongWay';
    return p.abs() > (effectiveWeightAim == 'lose' ? -lo : hi) ? 'tooFast' : 'tooSlow';
  }

  void setWeightGoal(double kg) {
    weightGoalKg = kg > 0 ? _round3(kg) : 0;
    _persist();
    notifyListeners();
  }

  double get nutritionWeightKg => _nutritionWeight;

  Map<DateTime, List<FoodEntry>>? _foodByDay;
  int _foodByDayLen = -1;
  (List<FoodEntry>, int, Duration)? _foodByDayOf;
  Map<DateTime, int>? _waterByDay;
  int _waterByDayLen = -1;

  List<FoodItem>? _byUse;
  List<FoodItem>? _recent;
  Map<String, FoodEntry>? _lastEaten;
  int _cacheLen = -1;

  bool get _foodUnchanged => switch (_foodByDayOf) {
        (final foods, final cutoff, final zone) =>
          cutoff == dayCutoffHour && zone == DateTime.now().timeZoneOffset && listEquals(foods, foodLog),
        null => false,
      };

  void _dropCaches() {
    if (!_foodUnchanged) _foodByDay = null;
    _waterByDay = null;
    _byUse = null;
    _recent = null;
    _lastEaten = null;
  }

  bool _cacheStale() {
    if (_cacheLen == foodLog.length) return false;
    _cacheLen = foodLog.length;
    _byUse = null;
    _recent = null;
    _lastEaten = null;
    return true;
  }

  @override
  void notifyListeners() {
    _dropCaches();
    super.notifyListeners();
  }

  List<FoodEntry> entriesOn(DateTime day) {
    var index = _foodByDay;
    if (index == null || _foodByDayLen != foodLog.length) {
      index = <DateTime, List<FoodEntry>>{};
      for (final e in foodLog) {
        index.putIfAbsent(_dayKey(e.at), () => []).add(e);
      }
      for (final list in index.values) {
        list.sort((a, b) => a.at.compareTo(b.at));
      }
      _foodByDay = index;
      _foodByDayLen = foodLog.length;
      _foodByDayOf = ([...foodLog], dayCutoffHour, DateTime.now().timeZoneOffset);
    }
    return [...?index[_dayKey(day)]];
  }

  Macros totalOn(DateTime day) => entriesOn(day).fold(Macros.zero, (s, e) => s + e.total);

  ({double kcal, double protein}) leftAfter(Macros adding, {Macros replacing = Macros.zero}) {
    final day = nutritionDay;
    final eaten = totalOn(day) + replacing * -1 + adding;
    return (kcal: kcalBudgetOn(day) - eaten.kcal, protein: goalsFor(day).protein - eaten.protein);
  }

  double? fillGrams(FoodItem food, {Macros replacing = Macros.zero}) {
    if (!food.byWeight || food.macros.kcal <= 0) return null;
    final left = leftAfter(Macros.zero, replacing: replacing);
    if (left.kcal <= 0) return null;
    final perGram = food.macros * (1 / food.grams);
    var grams = left.kcal / perGram.kcal;
    if (trackerOn(Tracker.protein) && perGram.protein * 100 >= 8 && left.protein > 0) {
      grams = math.min(grams, left.protein / perGram.protein);
    }
    return grams >= 1 ? grams : null;
  }

  int waterOn(DateTime day) => sipsOn(day) + waterFromFoodOn(day);

  int waterFromFoodOn(DateTime day) {
    var ml = 0;
    for (final e in entriesOn(day)) {
      ml += e.waterMl;
    }
    return ml;
  }

  int sipsOn(DateTime day) {
    var index = _waterByDay;
    if (index == null || _waterByDayLen != waterLog.length) {
      index = <DateTime, int>{};
      for (final w in waterLog) {
        final k = _dayKey(w.at);
        index[k] = (index[k] ?? 0) + w.ml;
      }
      _waterByDay = index;
      _waterByDayLen = waterLog.length;
    }
    return index[_dayKey(day)] ?? 0;
  }

  DateTime _stampFor(DateTime day) {
    final now = DateTime.now();
    final key = _dayKey(day);
    return key == _dayKey(now) ? now : DateTime(key.year, key.month, key.day, 12);
  }

  Meal _mealAt(DateTime at) => mealForHour(at.hour < dayCutoffHour ? at.hour + 24 : at.hour, mealSlots);

  Meal get defaultMeal {
    if (nutritionOnToday) return _mealAt(DateTime.now());
    return mealSlots.any((s) => s.meal == Meal.lunch) ? Meal.lunch : mealSlots.first.meal;
  }

  Meal? pickedMeal;
  DateTime? _pickedAt;

  static const _pickLasts = Duration(minutes: 90);

  Meal get openMeal {
    final picked = pickedMeal, at = _pickedAt;
    if (picked == null || at == null || DateTime.now().difference(at) > _pickLasts) return defaultMeal;
    return mealsShown.contains(picked) ? picked : defaultMeal;
  }

  void pickMeal(Meal meal, {DateTime? at}) {
    pickedMeal = meal;
    _pickedAt = at ?? DateTime.now();
    notifyListeners();
  }

  bool trackerOn(Tracker t) => trackers.contains(t);

  void setTracker(Tracker t, bool on) {
    if (on) {
      trackers.add(t);
    } else {
      trackers.remove(t);
    }
    if (t == Tracker.fasting) _syncFast();
    _persist();
    notifyListeners();
  }

  MealSlot? slotOf(Meal m) {
    for (final s in mealSlots) {
      if (s.meal == m) return s;
    }
    return null;
  }

  String mealLabel(Meal m) {
    final custom = slotOf(m)?.name ?? '';
    if (custom.isNotEmpty) return custom;
    return switch (m) {
      Meal.breakfast => t.mealBreakfast,
      Meal.lunch => t.mealLunch,
      Meal.dinner => t.mealDinner,
      Meal.snacks => t.mealSnacks,
      _ => t.mealOther,
    };
  }

  String amountLabel(double grams, bool liquid) {
    final unit = liquid ? 'ml' : 'g';
    if (!isLb) return '${fmt(grams.round().toDouble())} $unit';
    final oz = liquid ? 29.5735 : 28.3495;
    return '${fmt((grams / oz * 10).round() / 10)} ${liquid ? 'fl oz' : 'oz'}';
  }

  static const _dryCats = {FoodCat.grain, FoodCat.legume, FoodCat.nut, FoodCat.pantry, FoodCat.spice};

  final Set<String> exactFoods = {};

  String _exactKey(String foodId) => _dryCats.contains(foodById(foodId)?.cat) ? 'dry' : foodId;

  bool exactGrams(String foodId) => exactFoods.isNotEmpty && foodId.isNotEmpty && exactFoods.contains(_exactKey(foodId));

  void setExactGrams(String foodId, bool on) {
    if (foodId.isEmpty) return;
    final key = _exactKey(foodId);
    on ? exactFoods.add(key) : exactFoods.remove(key);
    _persist();
    notifyListeners();
  }

  String amountOf(FoodEntry e) {
    final grams = e.shownGrams, tenth = (grams * 10).round() / 10;
    final small = grams < 10 && tenth > 0 && tenth != tenth.roundToDouble() ? '${fmt(tenth)} ${e.liquid ? 'ml' : 'g'}' : null;
    return !e.liquid && exactGrams(e.foodId)
        ? small ?? '${grams.round()} g'
        : (e.cooked > 0 ? null : FoodMeasure.of(e.foodId, grams)) ??
            (isLb ? null : small) ??
            amountLabel(grams, e.liquid);
  }

  String servingLabel(FoodEntry e) {
    if (e.grams > 0) {
      return e.cooked > 0 ? '${amountOf(e)} · ${t.cookedLabel.toLowerCase()}' : amountOf(e);
    }
    final serving = foodById(e.foodId)?.serving ?? '';
    if (serving.isEmpty) return e.servings == 1 ? '' : '${fmt(e.servings)} ×';
    return '${e.servings == 1 ? '' : '${fmt(e.servings)} × '}$serving';
  }

  List<Meal> get mealsShown {
    final out = [for (final s in mealSlots) s.meal];
    for (final e in entriesOn(nutritionDay)) {
      if (!out.contains(e.meal)) out.add(e.meal);
    }
    return out;
  }

  MealSlot? addMealSlot(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return null;
    final slot = MealSlot(Meal(_newId('m')), name: clean);
    mealSlots.add(slot);
    _persist();
    notifyListeners();
    return slot;
  }

  void renameMealSlot(Meal m, String name) {
    final i = mealSlots.indexWhere((s) => s.meal == m);
    if (i < 0) return;
    mealSlots[i] = mealSlots[i].copyWith(name: name.trim());
    _persist();
    notifyListeners();
  }

  void moveMealSlot(Meal m, int dir) {
    final i = mealSlots.indexWhere((s) => s.meal == m);
    final j = i + dir;
    if (i < 0 || j < 0 || j >= mealSlots.length) return;
    final slot = mealSlots.removeAt(i);
    mealSlots.insert(j, slot);
    _persist();
    notifyListeners();
  }

  ({MealSlot slot, int at, Set<String> foods, Map<String, MealPlan> plans})? _goneSlot;

  void restoreMealSlot() {
    final gone = _goneSlot;
    if (gone == null || slotOf(gone.slot.meal) != null) return;
    _goneSlot = null;
    mealSlots.insert(math.min(gone.at, mealSlots.length), gone.slot);
    for (var k = 0; k < foodLog.length; k++) {
      if (gone.foods.contains(foodLog[k].id)) foodLog[k] = foodLog[k].copyWith(meal: gone.slot.meal);
    }
    _foodByDay = null;
    for (var k = 0; k < mealPlans.length; k++) {
      mealPlans[k] = gone.plans[mealPlans[k].id] ?? mealPlans[k];
    }
    _persist();
    notifyListeners();
  }

  bool removeMealSlot(Meal m) {
    if (mealSlots.length <= 1) return false;
    final i = mealSlots.indexWhere((s) => s.meal == m);
    if (i < 0) return false;
    _goneSlot = (
      slot: mealSlots.removeAt(i),
      at: i,
      foods: {for (final e in foodLog) if (e.meal == m) e.id},
      plans: {for (final p in mealPlans) if (p.items.any((e) => e.meal == m)) p.id: p},
    );
    final into = mealSlots[math.max(0, i - 1)].meal;
    for (var k = 0; k < foodLog.length; k++) {
      if (foodLog[k].meal == m) foodLog[k] = foodLog[k].copyWith(meal: into);
    }
    _foodByDay = null;
    for (var k = 0; k < mealPlans.length; k++) {
      final p = mealPlans[k];
      if (!p.items.any((e) => e.meal == m)) continue;
      final steps = p.guides[m.id];
      mealPlans[k] = p.copyWith(
        items: [for (final e in p.items) e.meal == m ? e.copyWith(meal: into) : e],
        guides: steps == null
            ? null
            : {
                for (final g in p.guides.entries) if (g.key != m.id) g.key: g.value,
                into.id: [...?p.guides[into.id], ...steps],
              },
      );
    }
    _persist();
    notifyListeners();
    return true;
  }

  FoodEntry entryFor(FoodItem food, {double servings = 1, Meal? meal, bool cooked = false}) => FoodEntry(
        id: _newId('e'),
        at: _stampFor(nutritionDay),
        meal: meal ?? defaultMeal,
        name: food.name,
        foodId: food.id,
        servings: servings <= 0 ? 1 : servings,
        grams: food.grams,
        liquid: food.liquid,
        cooked: cooked && food.canCook ? food.cookedYield : 0,
        per: food.macros,
        water: food.water,
      );

  FoodEntry logFood(FoodItem food, {double servings = 1, Meal? meal, bool cooked = false}) {
    final e = entryFor(food, servings: servings, meal: meal, cooked: cooked);
    foodLog.add(e);
    _persist();
    notifyListeners();
    return e;
  }

  List<FoodEntry> logEntries(Iterable<FoodEntry> items, Meal meal) => _logCopies(items, meal);

  ({int kcal, int protein, int carbs, int fat, int leftKcal, int leftProtein}) mealAiTargets(Meal meal, {required bool day}) {
    final goals = goalsFor(nutritionDay);
    final budget = kcalBudgetOn(nutritionDay);
    final today = entriesOn(nutritionDay);
    final eaten = totalOn(nutritionDay);
    final leftK = math.max(0.0, budget - eaten.kcal);
    final leftP = math.max(0.0, goals.protein - eaten.protein);
    final leftC = math.max(0.0, goals.carbs - eaten.carbs);
    final leftF = math.max(0.0, goals.fat - eaten.fat);
    if (day) {
      return (kcal: budget, protein: goals.protein, carbs: goals.carbs, fat: goals.fat, leftKcal: leftK.round(), leftProtein: leftP.round());
    }
    final empty = mealSlots.where((s) => !today.any((e) => e.meal == s.meal)).length;
    final targetEmpty = !today.any((e) => e.meal == meal);
    final divisor = math.max(1, targetEmpty ? empty : empty + 1);
    final slots = math.max(1, mealSlots.length);
    double share(double left, num goal) => left > 0 ? left / divisor : goal / slots;
    int tidy(double v, int lo, int hi, int step) => ((v / step).round() * step).clamp(lo, hi);
    return (
      kcal: tidy(share(leftK, budget), 80, 1500, 10),
      protein: tidy(share(leftP, goals.protein), 5, 150, 1),
      carbs: tidy(share(leftC, goals.carbs), 5, 300, 1),
      fat: tidy(share(leftF, goals.fat), 3, 150, 1),
      leftKcal: leftK.round(),
      leftProtein: leftP.round(),
    );
  }

  FoodEntry? logQuick(String name, Macros macros, {Meal? meal}) {
    if (macros.isEmpty) return null;
    final e = FoodEntry(
      id: _newId('e'),
      at: _stampFor(nutritionDay),
      meal: meal ?? defaultMeal,
      name: name.trim(),
      per: macros,
    );
    foodLog.add(e);
    _persist();
    notifyListeners();
    return e;
  }

  FoodItem? promoteEntry(String id) {
    final i = foodLog.indexWhere((e) => e.id == id);
    if (i < 0) return null;
    final e = foodLog[i];
    final name = e.name.trim();
    if (e.foodId.isNotEmpty || name.isEmpty || e.per.isEmpty) return null;
    final key = name.toLowerCase();
    final same = foods.where((f) => f.name.trim().toLowerCase() == key && f.grams == e.grams).firstOrNull;
    final food = same ?? saveFood(name: name, grams: e.grams, liquid: e.liquid, macros: e.per, water: e.water);
    for (var j = 0; j < foodLog.length; j++) {
      final x = foodLog[j];
      if (x.foodId.isEmpty && x.name.trim().toLowerCase() == key && x.grams == e.grams) {
        foodLog[j] = x.copyWith(foodId: food.id);
      }
    }
    _foodByDay = null;
    _persist();
    notifyListeners();
    return food;
  }

  Macros perAfter(FoodEntry e, double servings) =>
      !e.per.guess || (servings - e.servings).abs() <= 0.001
          ? e.per
          : e.per.asGuess(foodById(e.foodId)?.macros.guess ?? true);

  void updateEntry(String id, {double? servings, Meal? meal}) {
    final i = foodLog.indexWhere((e) => e.id == id);
    if (i < 0) return;
    final old = foodLog[i];
    final set = servings != null && servings > 0 && (servings - old.servings).abs() > 0.001;
    foodLog[i] = old.copyWith(
      servings: servings != null && servings > 0 ? servings : null,
      meal: meal,
      per: set ? perAfter(old, servings) : null,
    );
    _foodByDay = null;
    if (old.servings != foodLog[i].servings) {
      foodLog[i] = _takePortion(foodLog[i], previous: old.batchTaken);
    }
    _persist();
    notifyListeners();
  }

  void moveEntryToDay(String id, DateTime day) {
    final i = foodLog.indexWhere((e) => e.id == id);
    if (i < 0) return;
    final old = foodLog[i].at;
    final at = atClock(day, old.hour, old.minute).add(
        Duration(seconds: old.second, milliseconds: old.millisecond, microseconds: old.microsecond));
    if (_dayKey(at) == _dayKey(old)) return;
    foodLog[i] = foodLog[i].copyWith(at: at);
    _foodByDay = null;
    _persist();
    notifyListeners();
  }

  void editEntryValues(String id, {required String name, required Macros per}) {
    final i = foodLog.indexWhere((e) => e.id == id);
    if (i < 0 || per.isEmpty) return;
    foodLog[i] = foodLog[i].copyWith(name: name.trim().isEmpty ? null : name.trim(), per: per);
    _foodByDay = null;
    _persist();
    notifyListeners();
  }

  FoodEntry? removeEntry(String id) {
    final i = foodLog.indexWhere((e) => e.id == id);
    if (i < 0) return null;
    final gone = foodLog.removeAt(i);
    _batchTake(gone.foodId, -gone.batchTaken);
    _persist();
    notifyListeners();
    return gone;
  }

  void restoreEntry(FoodEntry e) {
    if (foodLog.any((x) => x.id == e.id)) return;
    foodLog.add(_takePortion(e, restoring: true));
    _persist();
    notifyListeners();
  }

  Batch? batchById(String id) {
    for (final b in batches) {
      if (b.id == id) return b;
    }
    return null;
  }

  List<Batch> get activeBatches => [
        for (final b in batches)
          if (!b.finished) b,
      ]..sort((a, b) => b.created.compareTo(a.created));

  FoodEntry _takePortion(FoodEntry e, {double previous = 0, bool restoring = false}) {
    final batch = batchOfEntry(e);
    if (batch == null) return e;
    final wanted = restoring ? e.batchTaken : e.totalGrams;
    final taken = wanted.clamp(0, batch.leftGrams + previous).toDouble();
    _batchTake(e.foodId, taken - previous);
    return e.copyWith(batchTaken: taken);
  }

  void _batchTake(String id, double grams) {
    if (!id.startsWith('p') || grams == 0) return;
    final i = batches.indexWhere((b) => b.id == id);
    if (i < 0) return;
    final b = batches[i];
    batches[i] = b.copyWith(leftGrams: (b.leftGrams - grams).clamp(0, b.totalGrams).toDouble());
  }

  Batch? saveBatch({String? id, required String name, required List<FoodEntry> items, double cookedGrams = 0}) {
    final clean = name.trim();
    if (clean.isEmpty || items.isEmpty) return null;
    final i = id == null ? -1 : batches.indexWhere((b) => b.id == id);
    if (i >= 0) {
      final old = batches[i];
      final eaten = old.totalGrams - old.leftGrams;
      final next = old.copyWith(name: clean, items: items, cookedGrams: cookedGrams);
      if (next.totalGrams <= 0) return null;
      batches[i] = next.copyWith(leftGrams: (next.totalGrams - eaten).clamp(0, next.totalGrams).toDouble());
      _persist();
      notifyListeners();
      return batches[i];
    }
    final draft = Batch(id: _newId('p'), name: clean, items: items, created: DateTime.now(), cookedGrams: cookedGrams);
    if (draft.totalGrams <= 0) return null;
    final b = draft.copyWith(leftGrams: draft.totalGrams);
    batches.add(b);
    _persist();
    notifyListeners();
    return b;
  }

  FoodEntry? logFromBatch(Batch batch, double grams, {Meal? meal, DateTime? day}) {
    final b = batchById(batch.id);
    if (b == null || grams <= 0 || b.totalGrams <= 0) return null;
    final take = math.min(grams, b.leftGrams);
    if (take <= 0) return null;
    final today = todayDate();
    var on = _dayKey(day ?? nutritionDay);
    final last = shiftDays(today, kNutritionDaysAhead);
    if (on.isAfter(last)) on = last;
    final e = FoodEntry(
      id: _newId('e'),
      at: _stampFor(on),
      meal: meal ?? defaultMeal,
      name: b.name,
      foodId: b.id,
      servings: take / 100,
      grams: 100,
      per: b.per100,
    );
    foodLog.add(e);
    _batchTake(b.id, take);
    _persist();
    notifyListeners();
    return e;
  }

  void setBatchLeft(String id, double grams) {
    final i = batches.indexWhere((b) => b.id == id);
    if (i < 0) return;
    final b = batches[i];
    batches[i] = b.copyWith(leftGrams: grams.clamp(0, b.totalGrams).toDouble());
    _persist();
    notifyListeners();
  }

  void setBatchPortions(String id, int portions) {
    final i = batches.indexWhere((b) => b.id == id);
    if (i < 0 || batches[i].portions == portions) return;
    batches[i] = batches[i].copyWith(portions: portions);
    _persist();
    notifyListeners();
  }

  void deleteBatch(String id) {
    batches.removeWhere((b) => b.id == id);
    _persist();
    notifyListeners();
  }

  static DateTime _ownMoment(DateTime at, Set<DateTime> taken) {
    var own = at;
    while (taken.contains(own)) {
      own = own.add(const Duration(microseconds: 1));
    }
    return own;
  }

  void addWater([int? ml]) {
    final amount = ml ?? activeGoals.glassMl;
    if (amount <= 0) return;
    final now = DateTime.now();
    var at = _stampFor(nutritionDay);
    if (_dayKey(at) != _dayKey(now)) at = at.add(Duration(milliseconds: now.millisecond, microseconds: now.microsecond));
    waterLog.add(WaterSip(_ownMoment(at, {for (final w in waterLog) w.at}), amount.clamp(1, 5000)));
    _persist();
    notifyListeners();
  }

  List<WaterSip> waterSipsOn(DateTime day) {
    final key = _dayKey(day);
    return [for (final w in waterLog) if (_dayKey(w.at) == key) w];
  }

  void removeWaterSip(WaterSip sip) {
    final i = waterLog.indexWhere((w) => identical(w, sip));
    if (i < 0) return;
    waterLog.removeAt(i);
    _persist();
    notifyListeners();
  }

  bool undoWater() {
    final key = _dayKey(nutritionDay);
    final i = waterLog.lastIndexWhere((w) => _dayKey(w.at) == key);
    if (i < 0) return false;
    waterLog.removeAt(i);
    _persist();
    notifyListeners();
    return true;
  }

  String waterLabel(int ml) {
    if (isLb) return '${(ml / 29.5735).round()} fl oz';
    if (ml >= 1000) return '${fmt((ml / 10).round() / 100)} L';
    return '$ml ml';
  }

  String waterValue(int ml) => isLb ? '${(ml / 29.5735).round()}' : fmt((ml / 10).round() / 100);

  String get waterUnit => isLb ? 'fl oz' : 'L';

  FoodItem? foodById(String id) {
    for (final f in foods) {
      if (f.id == id) return f;
    }
    return FoodLibrary.byId(id)?.item;
  }

  bool isFavoriteFood(String id) => favoriteFoods.contains(id);

  void toggleFavoriteFood(String id) {
    if (!favoriteFoods.remove(id)) favoriteFoods.insert(0, id);
    _persist();
    notifyListeners();
  }

  List<FoodItem> get favoriteFoodItems => [
        for (final id in favoriteFoods)
          if (!archivedFoods.contains(id)) ?foodById(id),
      ];

  Recipe dishRecipe(ReadyDish d) => Recipe(
        id: '$kDishPrefix${d.id}',
        name: d.name,
        items: [
          for (final (slug, grams, cooked) in d.items)
            if (FoodLibrary.byId('$kLibraryPrefix$slug')?.item case final f?)
              entryFor(f, servings: (cooked && f.canCook ? grams / f.cookedYield : grams) / f.grams, cooked: cooked),
        ],
        steps: d.steps,
        minutes: d.minutes,
      );

  ({int kcal, int protein}) _fitAim(Meal meal) {
    double weight(Meal m) => m == Meal.snacks ? 1.5 : (m == Meal.breakfast ? 3 : 4);
    final today = entriesOn(nutritionDay);
    final open = {
      meal,
      for (final s in mealSlots)
        if (!today.any((e) => e.meal == s.meal)) s.meal,
    };
    final share = weight(meal) / open.fold(0.0, (sum, m) => sum + weight(m));
    final left = leftAfter(Macros.zero);
    return (kcal: math.max(80, (left.kcal * share).round()), protein: math.max(5, (left.protein * share).round()));
  }

  List<Recipe> mealsThatFit(Meal meal, {int count = 3}) {
    final left = leftAfter(Macros.zero).kcal;
    if (left < 80) return const [];
    final aim = _fitAim(meal);
    final today = _dk(nutritionDay);
    final lately = _dk(shiftDays(nutritionDay, -3));
    final kept = {for (final d in [0, -1, -2, -3]) for (final e in entriesOn(shiftDays(nutritionDay, d))) e.id};
    bool there(MealGuide g) => g.entries.isEmpty || g.entries.any(kept.contains);
    final had = {for (final g in mealGuides) if (g.day == today && there(g)) g.name};
    final soon = {for (final g in mealGuides) if (g.day.compareTo(lately) >= 0 && there(g)) g.name};
    final eaten = {for (final e in entriesOn(nutritionDay)) e.foodId};
    final scored = <(double, Recipe)>[];
    void weigh(Recipe r, double extra) {
      final total = r.total;
      if (had.contains(r.name) || total.protein < 5 || r.items.isEmpty) return;
      if (r.items.every((e) => eaten.contains(e.foodId))) return;
      final score = Kitchen.fit(total, left: left, kcal: aim.kcal, protein: aim.protein);
      if (score == null) return;
      scored.add((score + extra + (soon.contains(r.name) ? 0.3 : 0) + Kitchen.turn(r.id, today) * 0.15, r));
    }

    for (final r in activeRecipes) {
      weigh(r, r.items.isNotEmpty && r.items.first.meal == meal ? -0.15 : 4);
    }
    for (final d in FoodLibrary.dishes) {
      weigh(dishRecipe(d), _dishKinds(meal).contains(d.kind) ? 0 : 4);
    }
    scored.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, r) in scored.take(count)) r];
  }

  static Set<DishKind> _dishKinds(Meal meal) => switch (meal) {
        Meal.breakfast => const {DishKind.breakfast},
        Meal.snacks => const {DishKind.snack, DishKind.shake},
        _ => const {DishKind.main},
      };

  final Map<String, DateTime> _homeIn = {};
  final Map<String, DateTime> _homeOut = {};

  List<String> get kitchen {
    final now = DateTime.now();
    final used = FoodLibrary.usedInDishes;
    final at = {
      for (final e in _homeIn.entries)
        if (now.difference(e.value) < _keeps(e.key)) e.key: e.value,
    };
    final oldest = now.subtract(const Duration(days: 60));
    for (final e in foodLog) {
      final id = e.foodId;
      if (!id.startsWith(kLibraryPrefix) || e.at.isAfter(now) || e.at.isBefore(oldest)) continue;
      if (at[id]?.isBefore(e.at) == false || now.difference(e.at) >= _keeps(id)) continue;
      if (_homeOut[id]?.isBefore(e.at) == false || !Kitchen.cooks(id.substring(kLibraryPrefix.length), used)) continue;
      at[id] = e.at;
    }
    return at.keys.where((id) => foodById(id) != null).toList()
      ..sort((a, b) => at[b]!.compareTo(at[a]!));
  }

  static Duration _keeps(String id) => id.startsWith(kLibraryPrefix)
      ? Kitchen.keeps(id.substring(kLibraryPrefix.length))
      : const Duration(days: 60);

  void setAtHome(String id, bool on) {
    final now = DateTime.now();
    if (on) {
      _homeOut.remove(id);
      _homeIn[id] = now;
    } else {
      _homeIn.remove(id);
      _homeOut[id] = now;
    }
    _persist();
    notifyListeners();
  }

  List<({Recipe recipe, List<String> missing})> canMake(Iterable<String> foods, {int count = 3, bool shakes = false}) {
    final home = {
      for (final id in foods)
        if (id.startsWith(kLibraryPrefix)) id.substring(kLibraryPrefix.length),
    };
    if (home.isEmpty) return const [];
    final left = leftAfter(Macros.zero).kcal;
    final aim = _fitAim(openMeal);
    final kinds = shakes ? const {DishKind.shake} : _dishKinds(openMeal);
    final found = <(double, Recipe, List<String>)>[];
    final dishes = FoodLibrary.dishes.where((d) => shakes ? d.shaken : d.kind != DishKind.shake);
    for (final m in Kitchen.make(dishes, home)) {
      final r = dishRecipe(m.dish);
      final score = Kitchen.fit(r.total, left: left, kcal: aim.kcal, protein: aim.protein) ?? 3.0;
      found.add((score + (kinds.contains(m.dish.kind) ? 0 : 4) + m.missing.length * 10, r, m.missing));
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    return [
      for (final (_, r, missing) in found.take(count))
        (recipe: r, missing: [for (final slug in missing) FoodLibrary.byId('$kLibraryPrefix$slug')?.name ?? slug]),
    ];
  }

  void undoLogged(List<FoodEntry> added, {String guide = ''}) {
    for (final e in added) {
      final i = foodLog.indexWhere((x) => x.id == e.id);
      if (i < 0) continue;
      final gone = foodLog.removeAt(i);
      _batchTake(gone.foodId, -gone.batchTaken);
    }
    if (guide.isNotEmpty && added.isNotEmpty) {
      final day = _dk(added.first.at);
      final left = {for (final e in foodLog) e.id};
      mealGuides.removeWhere((g) =>
          g.day == day && g.meal == added.first.meal && g.name == guide && !g.entries.any(left.contains));
    }
    _foodByDay = null;
    _persist();
    notifyListeners();
  }

  final List<FoodEntry> shakeMix = [];

  String aiNotes = '';
  final Set<String> aiTags = {};

  static bool _samePour(FoodEntry a, FoodEntry b) =>
      a.foodId == b.foodId &&
      (a.foodId.isNotEmpty || a.name == b.name && a.grams == b.grams && a.per.kcal == b.per.kcal);

  bool pourShake(FoodEntry add) {
    if (ShakeMix.grams(shakeMix) + add.totalGrams > kShakeRoom) return false;
    final i = shakeMix.indexWhere((e) => _samePour(e, add));
    if (i < 0) {
      shakeMix.add(add);
    } else {
      final grams = shakeMix[i].totalGrams + add.totalGrams;
      shakeMix[i] = add.grams > 0
          ? add.copyWith(servings: grams / add.grams)
          : add.copyWith(servings: shakeMix[i].servings + add.servings);
    }
    _persist();
    notifyListeners();
    return true;
  }

  List<Recipe> get shakeRecipes => [for (final d in FoodLibrary.dishes) if (d.shaken) dishRecipe(d)];

  void fillShake(Iterable<FoodEntry> items) {
    shakeMix
      ..clear()
      ..addAll(items);
    _persist();
    notifyListeners();
  }

  void takeFromShake(FoodEntry one) {
    final i = shakeMix.indexWhere((e) => _samePour(e, one));
    if (i < 0) return;
    final e = shakeMix[i];
    final left = e.totalGrams - ShakeMix.step(e);
    if (e.grams <= 0 || left < 1) {
      shakeMix.removeAt(i);
    } else {
      shakeMix[i] = e.copyWith(servings: left / e.grams);
    }
    _persist();
    notifyListeners();
  }

  FoodItem? blendShake(String name) {
    if (shakeMix.isEmpty || name.trim().isEmpty) return null;
    final grams = ShakeMix.grams(shakeMix), macros = ShakeMix.total(shakeMix);
    bool alike(FoodItem f) =>
        (f.grams - grams).abs() < 0.5 &&
        (f.macros.kcal - macros.kcal).abs() < 0.5 &&
        (f.macros.protein - macros.protein).abs() < 0.1;
    FoodItem? named(String label) => foods.where((f) => f.photo == kShakePhoto && f.name == label).firstOrNull;
    var label = name.trim();
    for (var n = 2; named(label) != null && !alike(named(label)!); n++) {
      label = '${name.trim()} $n';
    }
    final same = named(label);
    final food = saveFood(
      id: same?.id,
      name: label,
      photo: kShakePhoto,
      serving: same?.serving ?? '',
      water: same?.water ?? 0,
      grams: grams,
      liquid: ShakeMix.drink(shakeMix),
      macros: macros,
      cat: FoodCat.drink,
      group: same?.group ?? '',
    );
    setShakeFood(food.id);
    return food;
  }

  List<Recipe> searchDishes(String query) => [for (final d in FoodLibrary.searchDishes(query)) dishRecipe(d)];

  List<(DishKind, List<Recipe>)> dishesFor(Meal meal) {
    final first = switch (meal) {
      Meal.breakfast => DishKind.breakfast,
      Meal.snacks => DishKind.snack,
      _ => DishKind.main,
    };
    return [
      for (final kind in [first, for (final k in DishKind.values) if (k != first) k])
        (kind, [for (final d in FoodLibrary.dishes) if (d.kind == kind) dishRecipe(d)]),
    ];
  }

  bool isOwnRecipe(String id) => recipes.any((r) => r.id == id);

  void updateRecipe(String id, List<FoodEntry> items, {List<String>? steps}) {
    final i = recipes.indexWhere((r) => r.id == id);
    if (i < 0 || items.isEmpty) return;
    recipes[i] = recipes[i].copyWith(items: items, steps: steps == null ? null : cleanSteps(steps));
    _persist();
    notifyListeners();
  }

  List<Recipe> searchRecipes(String query) {
    final q = foldText(query.trim());
    return [
      for (final r in activeRecipes)
        if (q.isEmpty || foldText(r.name).contains(q)) r,
    ];
  }

  List<FoodItem> searchFoods(String query, {FoodCat? cat, String? group}) {
    final q = foldText(query.trim());
    return [
      for (final f in foodsByUse)
        if ((q.isEmpty ? !archivedFoods.contains(f.id) : foldText(f.name).contains(q)) &&
            (cat == null || f.cat == cat) &&
            (group == null || f.group == group))
          f,
    ];
  }

  final List<FoodGroup> foodGroups = [];

  FoodGroup? foodGroupById(String id) {
    for (final g in foodGroups) {
      if (g.id == id) return g;
    }
    return null;
  }

  List<FoodItem> foodsInGroup(String id) => [for (final f in foodsByUse) if (f.group == id) f];

  String addFoodGroup(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return '';
    for (final g in foodGroups) {
      if (foldText(g.name) == foldText(clean)) return g.id;
    }
    final g = FoodGroup(_newId('g'), clean.length > 30 ? clean.substring(0, 30) : clean);
    foodGroups.add(g);
    _persist();
    notifyListeners();
    return g.id;
  }

  void renameFoodGroup(String id, String name) {
    final g = foodGroupById(id);
    final clean = name.trim();
    if (g == null || clean.isEmpty) return;
    g.name = clean.length > 30 ? clean.substring(0, 30) : clean;
    _persist();
    notifyListeners();
  }

  void deleteFoodGroup(String id) {
    foodGroups.removeWhere((g) => g.id == id);
    for (var i = 0; i < foods.length; i++) {
      if (foods[i].group == id) foods[i] = foods[i].copyWith(group: '');
    }
    _dropCaches();
    _persist();
    notifyListeners();
  }

  List<FoodItem> get recentLibraryFoods {
    _cacheStale();
    return _recent ??= _computeRecent();
  }

  List<FoodItem> _computeRecent() {
    final seen = <String>{};
    final out = <FoodItem>[];
    for (final e in [...foodLog]..sort((a, b) => b.at.compareTo(a.at))) {
      if (!e.foodId.startsWith(kLibraryPrefix) || !seen.add(e.foodId)) continue;
      final f = foodById(e.foodId);
      if (f != null) out.add(f);
      if (out.length >= 12) break;
    }
    return out;
  }

  static Map<String, int> _homeJson(Map<String, DateTime> home) {
    final oldest = DateTime.now().subtract(const Duration(days: 60));
    return {for (final e in home.entries) if (e.value.isAfter(oldest)) e.key: e.value.millisecondsSinceEpoch};
  }

  static void _loadHome(Map<String, DateTime> home, Object? j) {
    home.clear();
    if (j is! Map) return;
    for (final e in j.entries) {
      if (e.value case final num at) home['${e.key}'] = DateTime.fromMillisecondsSinceEpoch(at.toInt());
    }
  }

  Recipe? saveRecipe(String name, List<FoodEntry> items,
      {String photo = '', List<String> steps = const [], int minutes = 0}) {
    final clean = name.trim();
    if (clean.isEmpty || items.isEmpty) return null;
    final r = Recipe(
      id: _newId('r'),
      name: clean,
      items: [for (final e in items) e.copyWith(id: _newId('e'))],
      photo: photo,
      steps: cleanSteps(steps),
      minutes: minutes.clamp(0, 600),
    );
    recipes.add(r);
    _persist();
    notifyListeners();
    return r;
  }

  void setRecipePhoto(String id, String photo) {
    final i = recipes.indexWhere((r) => r.id == id);
    if (i < 0) return;
    final old = recipes[i].photo;
    if (old == photo) return;
    if (old.isNotEmpty && !isAssetPhoto(old)) MediaStore.delete(old);
    recipes[i] = recipes[i].copyWith(photo: photo);
    _persist();
    notifyListeners();
  }

  void renameRecipe(String id, String name) {
    final i = recipes.indexWhere((r) => r.id == id);
    if (i < 0 || name.trim().isEmpty) return;
    recipes[i] = recipes[i].copyWith(name: name.trim());
    _persist();
    notifyListeners();
  }

  List<Recipe> get activeRecipes => [for (final r in recipes) if (!archivedRecipes.contains(r.id)) r];

  List<Recipe> get archivedRecipeList => [for (final r in recipes) if (archivedRecipes.contains(r.id)) r];

  bool isRecipeArchived(String id) => archivedRecipes.contains(id);

  void setRecipeArchived(String id, bool on) {
    if (on ? !archivedRecipes.add(id) : !archivedRecipes.remove(id)) return;
    if (archivedRecipes.isEmpty) showArchivedRecipes = false;
    _persist();
    notifyListeners();
  }

  List<FoodItem> get archivedFoodList => [for (final f in foodsByUse) if (archivedFoods.contains(f.id)) f];

  List<MealPlan> get activeMealPlans => [for (final p in mealPlans) if (!archivedPlans.contains(p.id)) p];

  List<MealPlan> get archivedPlanList => [for (final p in mealPlans) if (archivedPlans.contains(p.id)) p];

  void setFoodArchived(String id, bool on) {
    if (on ? !archivedFoods.add(id) : !archivedFoods.remove(id)) return;
    if (archivedFoods.isEmpty) showArchivedFoods = false;
    _dropCaches();
    _persist();
    notifyListeners();
  }

  List<int> setPlanArchived(String id, bool on, {List<int> restore = const []}) {
    if (on ? !archivedPlans.add(id) : !archivedPlans.remove(id)) return const [];
    final days = [for (final e in mealWeek.entries) if (e.value == id) e.key];
    if (on) {
      mealWeek.removeWhere((_, v) => v == id);
    } else {
      for (final d in restore) {
        mealWeek.putIfAbsent(d, () => id);
      }
    }
    if (archivedPlans.isEmpty) showArchivedPlans = false;
    _persist();
    notifyListeners();
    return on ? days : const [];
  }

  void toggleArchivedFoods() {
    showArchivedFoods = !showArchivedFoods;
    notifyListeners();
  }

  void toggleArchivedPlans() {
    showArchivedPlans = !showArchivedPlans;
    notifyListeners();
  }

  void toggleArchivedRecipes() {
    showArchivedRecipes = !showArchivedRecipes;
    notifyListeners();
  }

  void deleteRecipe(String id) {
    archivedRecipes.remove(id);
    for (final r in recipes) {
      if (r.id == id && r.photo.isNotEmpty && !isAssetPhoto(r.photo)) MediaStore.delete(r.photo);
    }
    recipes.removeWhere((r) => r.id == id);
    _persist();
    notifyListeners();
  }

  List<FoodEntry> _logCopies(Iterable<FoodEntry> items, Meal meal, {double factor = 1}) {
    final at = _stampFor(nutritionDay);
    final added = [
      for (final e in items)
        _takePortion(e.copyWith(id: _newId('e'), at: at, meal: meal, servings: e.servings * factor)),
    ];
    _justLogged = added;
    if (added.isEmpty) return added;
    foodLog.addAll(added);
    _persist();
    notifyListeners();
    return added;
  }

  MealPlan? mealPlanById(String id) {
    for (final p in mealPlans) {
      if (p.id == id) return p;
    }
    return null;
  }

  MealPlan? planOn(DateTime day) => mealPlanById(mealWeek[_dayKey(day).weekday] ?? '');

  List<int> planDays(String id) => [for (final e in mealWeek.entries) if (e.value == id) e.key]..sort();

  MealPlan createMealPlan({String name = '', bool fromDay = false}) {
    final at = DateTime.now();
    final plan = MealPlan(
      id: _newId('mp'),
      name: name.trim().isEmpty ? t.mealPlanDefault(mealPlans.length + 1) : name.trim(),
      color: mealPlans.length,
      items: fromDay ? [for (final e in entriesOn(nutritionDay)) e.copyWith(id: _newId('pe'), at: at)] : const [],
    );
    mealPlans.add(plan);
    _persist();
    notifyListeners();
    return plan;
  }

  String newPlanItemId() => _newId('pe');

  MealPlan draftMealPlan({bool fromDay = false}) {
    final at = DateTime.now();
    return MealPlan(
      id: '',
      name: t.mealPlanDefault(mealPlans.length + 1),
      color: mealPlans.length,
      items: fromDay ? [for (final e in entriesOn(nutritionDay)) e.copyWith(id: _newId('pe'), at: at)] : const [],
    );
  }

  MealPlan saveMealPlan(MealPlan plan, Set<int> days) {
    final clean = plan.name.trim();
    final name = clean.isEmpty ? t.mealPlanDefault(mealPlans.length + 1) : clean;
    final i = plan.id.isEmpty ? -1 : mealPlans.indexWhere((p) => p.id == plan.id);
    final saved = i < 0
        ? MealPlan(id: _newId('mp'), name: name, color: mealPlans.length, items: plan.items, guides: plan.guides)
        : plan.copyWith(name: name);
    if (i < 0) {
      mealPlans.add(saved);
    } else {
      mealPlans[i] = saved;
    }
    mealWeek.removeWhere((_, v) => v == saved.id);
    for (final d in days) {
      if (d >= 1 && d <= 7) mealWeek[d] = saved.id;
    }
    if (days.isNotEmpty && archivedPlans.remove(saved.id) && archivedPlans.isEmpty) showArchivedPlans = false;
    _persist();
    notifyListeners();
    return saved;
  }

  ({int done, int total}) planProgress(MealPlan plan, DateTime day) {
    final logged = {for (final e in entriesOn(day)) e.meal};
    var done = 0, total = 0;
    for (final slot in mealSlots) {
      if (plan.itemsOf(slot.meal).isEmpty) continue;
      total++;
      if (logged.contains(slot.meal)) done++;
    }
    return (done: done, total: total);
  }

  void _putPlan(MealPlan plan) {
    final i = mealPlans.indexWhere((p) => p.id == plan.id);
    if (i < 0) return;
    mealPlans[i] = plan;
    _persist();
    notifyListeners();
  }

  void addPlanItem(String id, FoodEntry e) {
    final p = mealPlanById(id);
    if (p != null) _putPlan(p.copyWith(items: [...p.items, e.copyWith(id: _newId('pe'))]));
  }

  MealPlan? duplicateMealPlan(String id) {
    final p = mealPlanById(id);
    if (p == null) return null;
    final copy = MealPlan(
      id: _newId('mp'),
      name: '${p.name} 2',
      color: mealPlans.length,
      items: [for (final e in p.items) e.copyWith(id: _newId('pe'))],
      guides: p.guides,
    );
    mealPlans.add(copy);
    _persist();
    notifyListeners();
    return copy;
  }

  void deleteMealPlan(String id) {
    mealPlans.removeWhere((p) => p.id == id);
    archivedPlans.remove(id);
    mealWeek.removeWhere((_, v) => v == id);
    _persist();
    notifyListeners();
  }

  void setPlanDay(int weekday, String? id) {
    if (id == null || mealWeek[weekday] == id) {
      mealWeek.remove(weekday);
    } else {
      mealWeek[weekday] = id;
    }
    _persist();
    notifyListeners();
  }

  static const mealPlanTag = 'gymmane-meal-plans';

  bool isMealPlanText(String text) => text.contains(mealPlanTag);

  void moveMealPlan(String id, int dir) {
    final i = mealPlans.indexWhere((p) => p.id == id);
    if (i < 0) return;
    final off = archivedPlans.contains(id);
    var j = i + dir;
    while (j >= 0 && j < mealPlans.length && archivedPlans.contains(mealPlans[j].id) != off) {
      j += dir;
    }
    if (j < 0 || j >= mealPlans.length) return;
    final p = mealPlans.removeAt(i);
    mealPlans.insert(j, p);
    _persist();
    notifyListeners();
  }

  String exportMealPlansJson(List<MealPlan> chosen, {Set<int>? days}) {
    final plans = days != null ? chosen : [for (final p in chosen) mealPlanById(p.id) ?? p];
    final used = {for (final p in plans) for (final e in p.items) e.meal.id};
    return const JsonEncoder.withIndent('  ').convert({
      'kind': mealPlanTag,
      'v': 1,
      'meals': {
        for (final s in mealSlots)
          if (used.contains(s.meal.id) && !s.isDefault) s.meal.id: s.name,
      },
      'plans': [
        for (final p in plans)
          {
            'n': p.name,
            'days': days == null ? planDays(p.id) : ([...days]..sort()),
            if (p.guides.isNotEmpty) 'st': p.guides,
            'i': [for (final e in p.items) e.toJson()..remove('id')..remove('at')],
          },
      ],
    });
  }

  int importMealPlans(String text) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start < 0 || end <= start) return 0;
    Map<String, dynamic> data;
    try {
      data = (jsonDecode(text.substring(start, end + 1)) as Map).cast<String, dynamic>();
    } catch (_) {
      return 0;
    }
    if (data['kind'] != mealPlanTag) return 0;
    final slotIds = {for (final s in mealSlots) s.meal.id};
    final mapped = <String, Meal>{};
    final names = data['meals'];
    (names is Map ? names : const {}).forEach((id, name) {
      if (id is! String || slotIds.contains(id) || name is! String || name.trim().isEmpty) return;
      final slot = mealSlots.where((s) => s.name.trim().toLowerCase() == name.trim().toLowerCase()).firstOrNull ??
          addMealSlot(name);
      if (slot != null) mapped[id] = slot.meal;
    });
    final spare = slotIds.contains(Meal.snacks.id) ? Meal.snacks : mealSlots.last.meal;
    List<Object?> list(Object? v) => v is List ? v : const [];
    var count = 0;
    final at = DateTime.now();
    for (final p in list(data['plans'])) {
      if (p is! Map) continue;
      final items = <FoodEntry>[];
      for (final r in list(p['i'])) {
        final FoodEntry e;
        try {
          e = FoodEntry.fromJson({...(r as Map).cast<String, dynamic>(), 'id': _newId('pe'), 'at': at.toIso8601String()});
        } catch (_) {
          continue;
        }
        final meal = mapped[e.meal.id] ?? (slotIds.contains(e.meal.id) ? e.meal : spare);
        final local = e.foodId.isEmpty || foodById(e.foodId) != null || e.foodId.startsWith('a:');
        items.add(FoodEntry(
          id: e.id,
          at: e.at,
          meal: meal,
          name: e.name,
          foodId: local && !e.foodId.startsWith('p') ? e.foodId : '',
          servings: e.servings,
          grams: e.grams,
          liquid: e.liquid,
          cooked: e.cooked,
          per: e.per,
          water: e.water,
        ));
      }
      final steps = p['st'];
      final label = p['n'], name = label is String ? label.trim() : '';
      final plan = MealPlan(
        id: _newId('mp'),
        name: name.isEmpty ? t.mealPlanDefault(mealPlans.length + 1) : name,
        color: mealPlans.length,
        items: items,
        guides: {
          if (steps is Map)
            for (final e in steps.entries)
              if (e.value case final List raw)
                if (cleanSteps(raw) case final clean when clean.isNotEmpty) mapped['${e.key}']?.id ?? '${e.key}': clean,
        },
      );
      mealPlans.add(plan);
      for (final d in list(p['days'])) {
        if (d is num && d >= 1 && d <= 7) mealWeek.putIfAbsent(d.toInt(), () => plan.id);
      }
      count++;
    }
    if (count > 0) {
      _persist();
      notifyListeners();
    }
    return count;
  }

  static const _guideDays = 14;

  List<FoodEntry> _justLogged = const [];

  void keepGuide(Meal meal, List<String> steps, {String name = '', int minutes = 0}) {
    final added = [for (final e in _justLogged) if (e.meal == meal) e.id];
    _justLogged = const [];
    final clean = cleanSteps(steps);
    if (clean.isEmpty) return;
    final day = _dk(nutritionDay);
    final oldest = _dk(shiftDays(todayDate(), -_guideDays));
    bool same(MealGuide g) => g.day == day && g.meal == meal && g.name == name;
    final before = [for (final g in mealGuides) if (same(g)) ...g.entries];
    mealGuides
      ..removeWhere((g) => g.day.compareTo(oldest) < 0 || same(g))
      ..add(MealGuide(
          day: day, meal: meal, name: name, steps: clean, minutes: minutes, entries: [...before, ...added]));
    _persist();
    notifyListeners();
  }

  List<MealGuide> guidesFor(Meal meal) {
    final day = _dk(nutritionDay);
    final here = {for (final e in entriesOn(nutritionDay)) if (e.meal == meal) e.id};
    final seen = <(String, String)>{};
    return [
      for (final g in mealGuides)
        if (g.entries.isEmpty ? g.day == day && g.meal == meal : g.entries.any(here.contains))
          if (seen.add((g.name, g.steps.join('\n')))) g,
    ];
  }

  List<FoodEntry> logPlanMeal(MealPlan plan, Meal meal) {
    final added = _logCopies(plan.itemsOf(meal), meal);
    if (added.isNotEmpty) keepGuide(meal, plan.guides[meal.id] ?? const [], name: plan.name);
    return added;
  }

  int logPlanDay(MealPlan plan) {
    var n = 0;
    for (final slot in mealSlots) {
      if (entriesOn(nutritionDay).any((e) => e.meal == slot.meal)) continue;
      n += logPlanMeal(plan, slot.meal).length;
    }
    return n;
  }

  FoodEntry? repeatEntry(FoodEntry e) {
    final added = _logCopies([e], e.meal);
    return added.isEmpty ? null : added.first;
  }

  List<FoodEntry> logRecipe(Recipe r, {Meal? meal, double factor = 1}) {
    final into = meal ?? defaultMeal;
    final added = _logCopies(r.items, into, factor: factor <= 0 ? 1 : factor);
    if (added.isNotEmpty) keepGuide(into, r.steps, name: r.name, minutes: r.minutes);
    return added;
  }

  List<FoodEntry> copyMeal(DateTime from, Meal meal, {Meal? into}) =>
      _logCopies(entriesOn(from).where((e) => e.meal == meal), into ?? meal);

  List<FoodEntry> copyDay(DateTime from) {
    final src = entriesOn(from);
    return [
      for (final m in {for (final e in src) e.meal}) ..._logCopies(src.where((e) => e.meal == m), m),
    ];
  }

  List<FoodEntry> clearMeal(Meal meal) {
    final gone = entriesOn(nutritionDay).where((e) => e.meal == meal).toList();
    for (final e in gone) {
      foodLog.removeWhere((x) => x.id == e.id);
      _batchTake(e.foodId, -e.batchTaken);
    }
    _persist();
    notifyListeners();
    return gone;
  }

  void restoreEntries(List<FoodEntry> list) {
    for (final e in list) {
      if (foodLog.any((x) => x.id == e.id)) continue;
      foodLog.add(_takePortion(e, restoring: true));
    }
    _persist();
    notifyListeners();
  }

  Set<String> moveMeal(Meal from, Meal to) {
    if (from == to) return const {};
    return moveEntries({for (final e in entriesOn(nutritionDay)) if (e.meal == from) e.id}, to);
  }

  Set<String> moveEntries(Set<String> ids, Meal to) {
    final moved = <String>{};
    for (var i = 0; i < foodLog.length; i++) {
      if (!ids.contains(foodLog[i].id) || foodLog[i].meal == to) continue;
      foodLog[i] = foodLog[i].copyWith(meal: to);
      moved.add(foodLog[i].id);
    }
    if (moved.isEmpty) return moved;
    _foodByDay = null;
    _persist();
    notifyListeners();
    return moved;
  }

  List<DateTime> daysWithMeal(Meal? meal, {int max = 7}) {
    final out = <DateTime>[];
    final seen = <DateTime>{};
    final current = _dayKey(nutritionDay);
    for (final e in [...foodLog]..sort((a, b) => b.at.compareTo(a.at))) {
      final d = _dayKey(e.at);
      if ((meal != null && e.meal != meal) || d == current || !seen.add(d)) continue;
      out.add(d);
      if (out.length >= max) break;
    }
    return out;
  }

  Batch? batchOfEntry(FoodEntry e) => e.foodId.startsWith('p') ? batchById(e.foodId) : null;

  String photoForEntry(FoodEntry e) {
    if (e.foodId.isEmpty) return '';
    final batch = batchOfEntry(e);
    if (batch != null) {
      final items = [...batch.items]..sort((a, b) => b.grams.compareTo(a.grams));
      for (final i in items) {
        final photo = photoForEntry(i);
        if (photo.isNotEmpty) return photo;
      }
      return '';
    }
    return foodById(e.foodId)?.photo ?? '';
  }

  List<FoodItem> get foodsByUse {
    _cacheStale();
    return _byUse ??= _computeByUse();
  }

  FoodEntry? lastEaten(String foodId) {
    _cacheStale();
    return (_lastEaten ??= _computeLast())[foodId];
  }

  Map<String, FoodEntry> _computeLast() {
    final last = <String, FoodEntry>{};
    for (final e in foodLog) {
      if (e.foodId.isEmpty) continue;
      final seen = last[e.foodId];
      if (seen == null || !e.at.isBefore(seen.at)) last[e.foodId] = e;
    }
    return last;
  }

  FoodAmount? usualAmount(FoodItem f) {
    final last = lastEaten(f.id);
    if (last != null && last.servings > 0) {
      final grams = last.totalGrams;
      return (servings: f.byWeight && grams > 0 ? grams / f.grams : last.servings, cooked: last.cooked > 0 && f.canCook);
    }
    if (!f.isLibrary) return (servings: 1, cooked: false);
    if (!f.byWeight || f.canCook || f.portionGrams <= 0) return null;
    return (servings: f.portionGrams / f.grams, cooked: false);
  }

  static const _usualDays = 60;
  static const _seasoning = {FoodCat.spice, FoodCat.oil, FoodCat.sauce};
  static const _starters = ['egg', 'banana', 'bread', 'greek-yogurt', 'apple', '2-milk', 'peanut-butter', 'orange'];

  List<FoodItem> usualFoods(Meal meal) {
    final today = todayDate();
    final score = <String, int>{};
    final seen = <(String, DateTime, bool)>{};
    for (final e in foodLog) {
      if (e.foodId.isEmpty || archivedFoods.contains(e.foodId)) continue;
      final day = _dayKey(e.at), here = e.meal == meal;
      final age = daysBetween(day, today);
      if (age < 0 || age > _usualDays || !seen.add((e.foodId, day, here))) continue;
      score[e.foodId] = (score[e.foodId] ?? 0) + (here ? 3 : 1);
    }
    final ids = score.keys.toList()
      ..sort((a, b) {
        final by = score[b]!.compareTo(score[a]!);
        return by != 0 ? by : lastEaten(b)!.at.compareTo(lastEaten(a)!.at);
      });
    final out = [
      for (final id in ids)
        if (foodById(id) case final f? when !_seasoning.contains(f.cat)) f,
    ];
    for (final f in foodsByUse) {
      if (!archivedFoods.contains(f.id) && !score.containsKey(f.id)) out.add(f);
    }
    final room = out.isEmpty || out.length > 4 ? 8 : 4;
    for (final slug in _starters) {
      if (out.length >= room) break;
      final f = foodById('$kLibraryPrefix$slug');
      if (f != null && !score.containsKey(f.id)) out.add(f);
    }
    return out.take(room).toList();
  }

  FoodEntry addPortion(FoodItem f, FoodAmount amount, Meal meal) {
    final cooked = amount.cooked && f.canCook;
    for (final e in entriesOn(nutritionDay)) {
      final same = e.meal == meal &&
          e.foodId == f.id &&
          e.grams == f.grams &&
          (e.cooked > 0) == cooked &&
          e.per.kcal == f.macros.kcal &&
          e.per.protein == f.macros.protein;
      if (!same) continue;
      updateEntry(e.id, servings: e.servings + amount.servings);
      return foodLog.firstWhere((x) => x.id == e.id);
    }
    return logFood(f, servings: amount.servings, meal: meal, cooked: cooked);
  }

  void takePortion(String id, FoodAmount amount) {
    final e = foodLog.where((x) => x.id == id).firstOrNull;
    if (e == null) return;
    final left = e.servings - amount.servings;
    left > 0.001 ? updateEntry(id, servings: left) : removeEntry(id);
  }

  ({int kcal, int protein, int days, bool guess})? weekMean() {
    final today = todayDate();
    final logged = [for (final d in nutritionWeek) if (!d.isAfter(today) && entriesOn(d).isNotEmpty) d];
    final done = [for (final d in logged) if (d.isBefore(today)) d];
    final days = done.isEmpty ? logged : done;
    if (days.isEmpty) return null;
    final sum = days.fold(Macros.zero, (s, d) => s + totalOn(d));
    return (
      kcal: (sum.kcal / days.length).round(),
      protein: (sum.protein / days.length).round(),
      days: days.length,
      guess: sum.guess,
    );
  }

  List<FoodItem> _computeByUse() {
    final last = _lastEaten ??= _computeLast();
    final out = [...foods];
    out.sort((a, b) {
      final x = last[a.id]?.at, y = last[b.id]?.at;
      if (x == null && y == null) return 0;
      if (x == null) return 1;
      if (y == null) return -1;
      return y.compareTo(x);
    });
    return out;
  }

  FoodItem saveFood({
    String? id,
    required String name,
    String photo = '',
    String serving = '',
    double grams = 0,
    bool liquid = false,
    double cookedYield = 0,
    Macros macros = Macros.zero,
    FoodCat? cat,
    int water = 0,
    String group = '',
  }) {
    final clean = name.trim();
    final groupId = foodGroupById(group) == null ? '' : group;
    final i = id == null ? -1 : foods.indexWhere((f) => f.id == id);
    if (i >= 0) {
      final old = foods[i];
      if (old.photo.isNotEmpty && old.photo != photo && !isAssetPhoto(old.photo)) MediaStore.delete(old.photo);
      foods[i] = old.copyWith(
          name: clean,
          photo: photo,
          serving: serving.trim(),
          grams: grams,
          liquid: liquid,
          macros: macros,
          cookedYield: cookedYield,
          cat: () => cat,
          water: water.clamp(0, 5000),
          group: groupId);
      _persist();
      notifyListeners();
      return foods[i];
    }
    final food = FoodItem(
      id: _newId('f'),
      name: clean,
      photo: photo,
      serving: serving.trim(),
      grams: grams,
      liquid: liquid,
      cookedYield: cookedYield,
      macros: macros,
      cat: cat,
      water: water.clamp(0, 5000),
      group: groupId,
    );
    foods.add(food);
    _persist();
    notifyListeners();
    return food;
  }

  FoodItem? get shakeFood => foodById(shakeFoodId);

  void setShakeFood(String id) {
    shakeFoodId = foodById(id) == null ? '' : id;
    if (shakeFoodId.isNotEmpty && !shakeFoods.contains(id)) shakeFoods.add(id);
    _persist();
    notifyListeners();
  }

  bool isShakeFood(String id) => shakeFoods.contains(id);

  List<FoodItem> get shakeFoodItems => [for (final f in foodsByUse) if (shakeFoods.contains(f.id)) f];

  void setShakeTag(String id, bool on) {
    if (on) {
      if (foodById(id) == null || shakeFoods.contains(id)) return;
      shakeFoods.add(id);
      if (shakeFood == null) shakeFoodId = id;
    } else {
      if (!shakeFoods.remove(id)) return;
      if (shakeFoodId == id) {
        final rest = shakeFoodItems;
        shakeFoodId = rest.isEmpty ? '' : rest.first.id;
      }
    }
    _persist();
    notifyListeners();
  }

  void deleteFood(String id) {
    final i = foods.indexWhere((f) => f.id == id);
    if (i < 0) return;
    shakeFoods.remove(id);
    favoriteFoods.remove(id);
    exactFoods.remove(id);
    archivedFoods.remove(id);
    final gone = foods.removeAt(i);
    _dropCaches();
    if (shakeFoodId == id) shakeFoodId = shakeFoodItems.firstOrNull?.id ?? '';
    if (gone.photo.isNotEmpty && !isAssetPhoto(gone.photo)) MediaStore.delete(gone.photo);
    _persist();
    notifyListeners();
  }

  Future<bool> setHcFood(bool on) async {
    if (on && !(await HealthMetrics.grantedKeys()).contains('writeNutrition')) {
      await HealthMetrics.requestKeys(['writeNutrition']);
      if (!(await HealthMetrics.grantedKeys()).contains('writeNutrition')) {
        notifyListeners();
        return false;
      }
    }
    hcFood = on;
    _hcFoodSent = on ? {} : null;
    _persist();
    notifyListeners();
    return true;
  }

  @override
  void afterSave() {
    if (!hcFood) return;
    _noteFoodLeft();
    _hcFoodTimer?.cancel();
    _hcFoodTimer = Timer(const Duration(seconds: 2), syncFoodToHealth);
  }

  static bool _hcFoodCounts(FoodEntry e) {
    final m = e.total;
    return m.kcal > 0 || m.protein > 0 || m.carbs > 0 || m.fat > 0;
  }

  static int _hcFoodSig(FoodEntry e) => Object.hash(jsonEncode(e.toJson()), e.at.millisecondsSinceEpoch);

  static Map<String, Object> hcFoodRecord(FoodEntry e) {
    final m = e.total;
    return {
      'id': 'gymmane-food-${e.id}',
      'at': e.at.millisecondsSinceEpoch,
      'name': e.name,
      'meal': e.meal.id,
      'kcal': m.kcal,
      'protein': m.protein,
      'carbs': m.carbs,
      'fat': m.fat,
      'fiber': m.fiber,
      'sugar': m.sugar,
      'sat': m.sat,
      'trans': m.trans,
      'mono': m.mono,
      'poly': m.poly,
      'sodium': m.sodium,
      'chol': m.chol,
      'iron': m.iron,
      'potassium': m.potassium,
    };
  }

  ({List<FoodEntry> put, List<String> gone}) hcFoodChanges(DateTime now) {
    if (!hcFood) return (put: const [], gone: const []);
    final sent = _hcFoodSent ?? const <String, int>{};
    final since = now.subtract(const Duration(days: 30));
    final soon = now.add(const Duration(minutes: 5));
    final kept = <String>{};
    final put = <FoodEntry>[];
    for (final e in foodLog) {
      if (!_hcFoodCounts(e) || e.at.isAfter(soon) && sent[e.id] != _hcFoodSig(e)) continue;
      kept.add(e.id);
      final old = e.at.isBefore(since) && !sent.containsKey(e.id);
      if (old || e.at.isAfter(soon) || sent[e.id] == _hcFoodSig(e)) continue;
      put.add(e);
    }
    return (put: put, gone: [for (final id in sent.keys) if (!kept.contains(id)) id]);
  }

  static const _foodNote = 'foodLeft';

  void _noteFoodLeft() {
    if (readOnly) return;
    final (:put, :gone) = hcFoodChanges(DateTime.now());
    final soon = DateTime.now().add(const Duration(minutes: 5));
    final left = {
      for (final e in put) e.id,
      ...gone,
      for (final e in foodLog) if (e.at.isAfter(soon) && _hcFoodCounts(e)) e.id,
    }.join(',');
    if (left != (Store.instance.note(_foodNote) ?? '')) Store.instance.setNote(_foodNote, left);
  }

  Future<void> syncFoodToHealth() async {
    if (!hcFood) return;
    if (_hcFoodBusy) {
      afterSave();
      return;
    }
    _hcFoodBusy = true;
    try {
      final sent = _hcFoodSent ??= {};
      final (:put, :gone) = hcFoodChanges(DateTime.now());
      for (var i = 0; i < put.length; i += 200) {
        if (!hcFood) return;
        final part = put.sublist(i, math.min(put.length, i + 200));
        if (!await HealthMetrics.writeFoods([for (final e in part) hcFoodRecord(e)])) break;
        for (final e in part) {
          sent[e.id] = _hcFoodSig(e);
        }
      }
      if (gone.isNotEmpty && hcFood && await HealthMetrics.deleteFoods([for (final id in gone) 'gymmane-food-$id'])) {
        gone.forEach(sent.remove);
      }
    } finally {
      _hcFoodBusy = false;
      _noteFoodLeft();
    }
  }

  List<DateTime> get nutritionWeek {
    final start = shiftDays(nutritionDay, -((nutritionDay.weekday - weekStartDay + 7) % 7));
    return [for (var i = 0; i < 7; i++) shiftDays(start, i)];
  }

  double kcalPctOn(DateTime day) {
    final goal = kcalBudgetOn(day);
    return goal <= 0 ? 0 : (totalOn(day).kcal / goal).clamp(0, 1.5).toDouble();
  }

  static const kNutritionDaysAhead = 7;

  void setNutritionDay(DateTime day) {
    final key = _dayKey(day);
    final today = todayDate();
    final last = shiftDays(today, kNutritionDaysAhead);
    nutritionDay = key.isAfter(last) ? last : key;
    _nutritionSetOn = today;
    notifyListeners();
  }

  void rollNutritionDay() {
    final today = todayDate();
    if (_nutritionSetOn == today) return;
    if (nutritionDay == _nutritionSetOn) nutritionDay = today;
    _nutritionSetOn = today;
    notifyListeners();
  }

  void setNutritionBeta(bool on) {
    nutritionBeta = on;
    _syncFast();
    _persist();
    notifyListeners();
  }

  void goNutrition() {
    if (!nutritionBeta) return;
    nutritionDay = todayDate();
    _nutritionSetOn = nutritionDay;
    FoodLibrary.load().then((_) => notifyListeners());
    _openTab('nutrition');
  }

  static const fastLeast = 8, fastMost = 23;
  int fastGoalHours = 16;
  DateTime? fastStart;
  final List<FastRecord> fasts = [];

  bool get fasting => fastStart != null;

  DateTime? get fastEndsAt => fastStart?.add(Duration(hours: fastGoalHours));

  DateTime? get lastMealAt {
    final now = DateTime.now();
    final since = now.subtract(const Duration(hours: 24));
    DateTime? last;
    for (final e in foodLog) {
      if (e.at.isAfter(now) || e.at.isBefore(since) || e.at.hour == 12 && e.at.minute == 0 && e.at.second == 0) continue;
      if (last == null || e.at.isAfter(last)) last = e.at;
    }
    return last;
  }

  DateTime fastStartFrom(DateTime at) {
    final now = DateTime.now();
    var start = at;
    if (start.isAfter(now)) start = now;
    final floor = now.subtract(const Duration(hours: 48));
    if (start.isBefore(floor)) start = floor;
    for (final r in fasts) {
      if (start.isBefore(r.end) && !r.end.isAfter(now)) start = r.end;
    }
    return start;
  }

  void startFast({DateTime? at}) {
    fastStart = fastStartFrom(at ?? DateTime.now());
    _syncFast();
    _persist();
    notifyListeners();
  }

  void moveFastStart(DateTime at) {
    if (fastStart == null) return;
    startFast(at: at);
  }

  FastRecord? endFast() {
    final start = fastStart;
    if (start == null) return null;
    final end = DateTime.now();
    FastRecord? saved;
    if (end.difference(start).inMinutes >= 10) {
      saved = FastRecord(start, end, fastGoalHours);
      _keepFast(saved);
    }
    fastStart = null;
    _syncFast();
    _persist();
    notifyListeners();
    return saved;
  }

  void _keepFast(FastRecord r) {
    fasts.add(r);
    fasts.sort((a, b) => a.start.compareTo(b.start));
    if (fasts.length > 200) fasts.removeRange(0, fasts.length - 200);
  }

  String? fastProblem(DateTime start, DateTime end, {FastRecord? editing}) {
    if (end.isAfter(DateTime.now().add(const Duration(minutes: 1)))) return 'future';
    if (!end.isAfter(start)) return 'order';
    if (end.difference(start).inMinutes < 10) return 'short';
    final live = fastStart;
    if (live != null && end.isAfter(live)) return 'overlap';
    for (final r in fasts) {
      if (r == editing) continue;
      if (start.isBefore(r.end) && end.isAfter(r.start)) return 'overlap';
    }
    return null;
  }

  FastRecord? saveFast(DateTime start, DateTime end, {FastRecord? replacing}) {
    if (fastProblem(start, end, editing: replacing) != null) return null;
    if (replacing != null && !fasts.remove(replacing)) return null;
    final r = FastRecord(start, end, replacing?.goalHours ?? fastGoalHours);
    _keepFast(r);
    _persist();
    notifyListeners();
    return r;
  }

  void cancelFast() {
    if (fastStart == null) return;
    fastStart = null;
    _syncFast();
    _persist();
    notifyListeners();
  }

  void removeFast(FastRecord r) {
    if (!fasts.remove(r)) return;
    _persist();
    notifyListeners();
  }

  void setFastGoal(int hours) {
    final h = hours.clamp(fastLeast, fastMost);
    if (h == fastGoalHours) return;
    fastGoalHours = h;
    _syncFast();
    _persist();
    notifyListeners();
  }

  int get fastStreak {
    var n = 0;
    for (final r in fasts.reversed) {
      if (!r.reached) break;
      n++;
    }
    return n;
  }

  ({int count, int reached, Duration avg})? get fastWeek {
    final since = DateTime.now().subtract(const Duration(days: 7));
    final recent = [for (final r in fasts) if (r.end.isAfter(since)) r];
    if (recent.isEmpty) return null;
    final total = recent.fold(Duration.zero, (a, r) => a + r.length);
    return (
      count: recent.length,
      reached: recent.where((r) => r.reached).length,
      avg: Duration(minutes: total.inMinutes ~/ recent.length),
    );
  }

  void _syncFast() {
    final start = fastStart, end = fastEndsAt;
    if (!nutritionBeta || !trackerOn(Tracker.fasting) || start == null || end == null) {
      ProgressReminder.instance.cancelFast();
    } else {
      ProgressReminder.instance.showFast(start, end);
    }
  }

  Map<String, dynamic> nutritionJson() => {
        'foods': foods.map((f) => f.toJson()).toList(),
        'log': _stored('log', foodLog, (e) => e.toJson()),
        'water': waterLog.map((w) => w.toJson()).toList(),
        'goals': nutritionGoals.toJson(),
        'goalsSet': nutritionGoalsSet,
        if (ownWaterGoal) 'ownWater': true,
        if (ownFiberGoal) 'ownFiber': true,
        if (restGoals != null) 'rest': restGoals!.toJson(),
        if (addBurned) 'burned': true,
        if (!nutritionBeta) 'betaOff': true,
        if (useKj) 'kj': true,
        if (!vesselMotion) 'still': true,
        if (hcFood) 'hcFood': true,
        if (weightGoalKg > 0) 'wGoal': weightGoalKg,
        if (weightAim.isNotEmpty) 'wAim': weightAim,
        if (recipes.isNotEmpty) 'recipes': recipes.map((r) => r.toJson()).toList(),
        if (archivedRecipes.isNotEmpty) 'recArch': archivedRecipes.toList(),
        if (archivedFoods.isNotEmpty) 'foodArch': archivedFoods.toList(),
        if (archivedPlans.isNotEmpty) 'planArch': archivedPlans.toList(),
        if (favoriteFoods.isNotEmpty) 'fav': favoriteFoods,
        if (exactFoods.isNotEmpty) 'exact': exactFoods.toList(),
        if (batches.isNotEmpty) 'batches': batches.map((b) => b.toJson()).toList(),
        'meals': mealSlots.map((m) => m.toJson()).toList(),
        if (mealPlans.isNotEmpty) 'plans': mealPlans.map((p) => p.toJson()).toList(),
        if (mealGuides.isNotEmpty) 'guides': mealGuides.map((g) => g.toJson()).toList(),
        if (mealWeek.isNotEmpty) 'planWeek': mealWeek.map((k, v) => MapEntry('$k', v)),
        'trkKnown': [for (final t in Tracker.values) t.name],
        'trackers': [for (final t in Tracker.values) if (trackers.contains(t)) t.name],
        if (shakeFoodId.isNotEmpty) 'shake': shakeFoodId,
        'shakes': shakeFoods,
        if (shakeMix.isNotEmpty) 'mix': shakeMix.map((e) => e.toJson()).toList(),
        if (_homeIn.isNotEmpty) 'home': _homeJson(_homeIn),
        if (_homeOut.isNotEmpty) 'gone': _homeJson(_homeOut),
        if (foodGroups.isNotEmpty) 'groups': foodGroups.map((g) => g.toJson()).toList(),
        if (fastGoalHours != 16 || fastStart != null || fasts.isNotEmpty)
          'fast': {
            'h': fastGoalHours,
            if (fastStart case final on?) ...{'on': on.toIso8601String(), 'us': on.microsecondsSinceEpoch},
            if (fasts.isNotEmpty) 'log': fasts.map((r) => r.toJson()).toList(),
          },
      };

  void loadNutrition(Map<String, dynamic>? j, {Map<String, String>? restored}) {
    _dropCaches();
    if (j == null) {
      aiNotes = '';
      aiTags.clear();
      pickedMeal = null;
      _goneSlot = null;
    }
    List<Map<String, dynamic>> list(String k) => [
          for (final e in (j?[k] as List?) ?? const [])
            if (e is Map) e.cast<String, dynamic>(),
        ];
    foodGroups
      ..clear()
      ..addAll(list('groups').map(FoodGroup.fromJson).nonNulls);
    foods
      ..clear()
      ..addAll(list('foods').map(FoodItem.fromJson).where((f) => f.id.isNotEmpty).map((f) {
        if (restored == null || f.photo.isEmpty || isAssetPhoto(f.photo)) return f;
        return f.copyWith(photo: restored[f.photo] ?? '');
      }));
    foodLog
      ..clear()
      ..addAll(list('log').map(FoodEntry.fromJson).where((e) => e.id.isNotEmpty));
    waterLog.clear();
    final sips = <DateTime>{};
    for (final w in list('water').map(WaterSip.fromJson).where((w) => w.ml > 0)) {
      final at = _ownMoment(w.at, sips);
      sips.add(at);
      waterLog.add(at == w.at ? w : WaterSip(at, w.ml));
    }
    if (list('supps').isNotEmpty) ProgressReminder.instance.cancelSupplements();
    nutritionGoals = NutritionGoals.fromJson((j?['goals'] as Map?)?.cast<String, dynamic>());
    nutritionGoalsSet = j?['goalsSet'] as bool? ?? false;
    ownWaterGoal = j?['ownWater'] == true;
    ownFiberGoal = j?['ownFiber'] == true;
    final rest = j?['rest'];
    restGoals = rest is Map ? NutritionGoals.fromJson(rest.cast<String, dynamic>()) : null;
    addBurned = j?['burned'] as bool? ?? false;
    nutritionBeta = !(j?['betaOff'] as bool? ?? false);
    useKj = j?['kj'] as bool? ?? false;
    vesselMotion = !(j?['still'] as bool? ?? false);
    hcFood = j?['hcFood'] == true;
    final now = DateTime.now(), lately = shiftDays(todayDate(), -1);
    _hcFoodSent = hcFood
        ? _hcFoodSent ??
            {
              if (restored == null)
                for (final e in foodLog)
                  if (_hcFoodCounts(e) && !e.at.isAfter(now)) e.id: e.at.isBefore(lately) ? _hcFoodSig(e) : 0,
            }
        : null;
    if (_hcFoodSent case final sent?) {
      for (final id in (Store.instance.note(_foodNote) ?? '').split(',')) {
        if (id.isNotEmpty) sent[id] = 0;
      }
    }
    final wGoal = (j?['wGoal'] as num?)?.toDouble() ?? 0;
    weightGoalKg = wGoal.isFinite && wGoal > 0 && wGoal < 500 ? wGoal : 0;
    final aim = j?['wAim'];
    weightAim = const {'lose', 'gain', 'hold'}.contains(aim) ? aim as String : '';
    recipes
      ..clear()
      ..addAll(list('recipes').map(Recipe.fromJson).where((r) => r.id.isNotEmpty && r.items.isNotEmpty).map((r) {
        if (restored == null || r.photo.isEmpty || isAssetPhoto(r.photo)) return r;
        return r.copyWith(photo: restored[r.photo] ?? '');
      }));
    archivedRecipes
      ..clear()
      ..addAll([for (final id in (j?['recArch'] as List?) ?? const []) if (id is String && recipes.any((r) => r.id == id)) id]);
    showArchivedRecipes = false;
    for (final (set, key) in [(archivedFoods, 'foodArch'), (archivedPlans, 'planArch')]) {
      set
        ..clear()
        ..addAll([for (final id in (j?[key] as List?) ?? const []) if (id is String) id]);
    }
    showArchivedFoods = false;
    showArchivedPlans = false;
    batches
      ..clear()
      ..addAll(list('batches').map(Batch.fromJson).nonNulls);
    favoriteFoods
      ..clear()
      ..addAll({...((j?['fav'] as List?) ?? const []).whereType<String>()});
    exactFoods
      ..clear()
      ..addAll(((j?['exact'] as List?) ?? const []).whereType<String>());
    final slots = list('meals').map(MealSlot.fromJson).nonNulls.toList();
    final ids = <String>{};
    mealSlots
      ..clear()
      ..addAll(slots.isEmpty ? kDefaultMeals : slots.where((s) => ids.add(s.meal.id)));
    mealPlans
      ..clear()
      ..addAll(list('plans').map(MealPlan.fromJson).where((p) => p.id.isNotEmpty));
    mealGuides
      ..clear()
      ..addAll(list('guides').map(MealGuide.fromJson).nonNulls);
    mealWeek.clear();
    final week = j?['planWeek'];
    if (week is Map) {
      week.forEach((k, v) {
        final day = int.tryParse('$k');
        if (day != null && day >= 1 && day <= 7 && v is String && mealPlans.any((p) => p.id == v)) mealWeek[day] = v;
      });
    }
    trackers.clear();
    final saved = j?['trackers'];
    if (saved is List) {
      final byName = Tracker.values.asNameMap();
      trackers.addAll(saved.whereType<String>().map((n) => byName[n]).nonNulls);
      final knownList = j?['trkKnown'];
      final known = knownList is List
          ? knownList.whereType<String>().toSet()
          : {for (final t in Tracker.values) if (!const {Tracker.plans, Tracker.fits, Tracker.kitchen, Tracker.vitamins}.contains(t)) t.name};
      trackers.addAll(Tracker.values.where((t) => !known.contains(t.name) && !kTrackersOffByDefault.contains(t)));
    } else {
      trackers.addAll(Tracker.values.where((t) => !kTrackersOffByDefault.contains(t)));
    }
    final shake = j?['shake'] as String? ?? '';
    bool known(String id) => id.startsWith(kLibraryPrefix) || foods.any((f) => f.id == id);
    shakeFoodId = known(shake) ? shake : '';
    final tagged = j?['shakes'];
    shakeFoods
      ..clear()
      ..addAll(tagged is List
          ? {...tagged.whereType<String>().where(known)}
          : [if (shakeFoodId.isNotEmpty) shakeFoodId]);
    if (!shakeFoods.contains(shakeFoodId)) shakeFoodId = shakeFoods.isEmpty ? '' : shakeFoods.first;
    shakeMix
      ..clear()
      ..addAll([
        for (final e in (j?['mix'] as List?) ?? const [])
          if (e is Map) FoodEntry.fromJson(e.cast<String, dynamic>()),
      ]);
    _loadHome(_homeIn, j?['home']);
    _loadHome(_homeOut, j?['gone']);
    final fast = j?['fast'];
    final fastMap = fast is Map ? fast.cast<String, dynamic>() : const <String, dynamic>{};
    fastGoalHours = ((fastMap['h'] as num?)?.toInt() ?? 16).clamp(fastLeast, fastMost);
    final on = switch (fastMap['us']) {
      final num us => DateTime.fromMicrosecondsSinceEpoch(us.toInt()),
      _ => DateTime.tryParse(fastMap['on'] as String? ?? ''),
    };
    fastStart = on != null && !on.isAfter(DateTime.now()) ? on : null;
    fasts
      ..clear()
      ..addAll([
        for (final e in (fastMap['log'] as List?) ?? const [])
          if (e is Map) FastRecord.fromJson(e.cast<String, dynamic>()),
      ].nonNulls)
      ..sort((a, b) => a.start.compareTo(b.start));
    if (j == null || nutritionDay == _nutritionSetOn) nutritionDay = todayDate();
    _nutritionSetOn = todayDate();
    _syncFast();
    _microsAdded = false;
    FoodLibrary.loaded = () {
      addLibraryMicros();
      notifyListeners();
    };
    addLibraryMicros();
  }
}
