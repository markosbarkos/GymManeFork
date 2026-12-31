
extension type const Meal(String id) {
  static const breakfast = Meal('breakfast');
  static const lunch = Meal('lunch');
  static const dinner = Meal('dinner');
  static const snacks = Meal('snacks');
}

class MealSlot {
  const MealSlot(this.meal, {this.name = '', this.from});

  final Meal meal;
  final String name;
  final int? from;

  bool get isDefault => kDefaultMeals.any((m) => m.meal == meal);

  MealSlot copyWith({String? name}) => MealSlot(meal, name: name ?? this.name, from: from);

  Map<String, dynamic> toJson() => {'id': meal.id, if (name.isNotEmpty) 'n': name, 'from': ?from};

  static MealSlot? fromJson(Map<String, dynamic> j) {
    final id = j['id'] as String? ?? '';
    if (id.isEmpty) return null;
    final usual = kDefaultMeals.where((m) => m.meal.id == id).firstOrNull;
    final from = usual?.from ?? (j['from'] as num?)?.toInt();
    return MealSlot(Meal(id), name: j['n'] as String? ?? '', from: from?.clamp(0, 23));
  }
}

const kDefaultMeals = [
  MealSlot(Meal.breakfast, from: 0),
  MealSlot(Meal.lunch, from: 11),
  MealSlot(Meal.dinner, from: 17),
  MealSlot(Meal.snacks, from: 15),
];

Meal mealForHour(int hour, [List<MealSlot> slots = kDefaultMeals]) {
  MealSlot? best;
  for (final s in slots) {
    final from = s.from;
    if (from == null || from > hour) continue;
    if (best == null || from > best.from!) best = s;
  }
  return (best ?? (slots.isEmpty ? kDefaultMeals.first : slots.first)).meal;
}

enum Amino { his, ile, leu, lys, saa, aaa, thr, trp, val }

const kAminoNeed = [15.0, 30.0, 59.0, 45.0, 22.0, 38.0, 23.0, 6.0, 39.0];

class Macros {
  const Macros({
    this.kcal = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.fiber = 0,
    this.sugar = 0,
    this.sodium = 0,
    this.chol = 0,
    this.animal = 0,
    this.sat = 0,
    this.trans = 0,
    this.mono = 0,
    this.poly = 0,
    this.iron = 0,
    this.potassium = 0,
    this.aminoProtein = 0,
    this.amino = const [],
    this.micro = const [],
    this.microGaps = 0,
    this.guess = false,
  });

  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double sugar;
  final double sodium;
  final double chol;
  final double animal;
  final double sat;
  final double trans;
  final double mono;
  final double poly;
  final double iron;
  final double potassium;
  final double aminoProtein;
  final List<double> amino;
  final List<double> micro;
  final int microGaps;
  final bool guess;

  static const zero = Macros();

  static const ironGap = 16;
  static const potassiumGap = 17;
  static const allGaps = (1 << 18) - 1;

  static int _sumGaps(Macros a, Macros b) {
    if (a.hasMicros && b.hasMicros) return a.microGaps | b.microGaps;
    if (a.hasMicros) return b.kcal > 0 ? allGaps : a.microGaps;
    if (b.hasMicros) return a.kcal > 0 ? allGaps : b.microGaps;
    return 0;
  }

  static List<double> _addMicro(List<double> a, List<double> b) {
    if (a.length != Micro.values.length) return b;
    if (b.length != Micro.values.length) return a;
    return [for (var i = 0; i < a.length; i++) a[i] + b[i]];
  }

  static List<double> _addAmino(List<double> a, List<double> b) {
    if (a.isEmpty) return b;
    if (b.isEmpty) return a;
    return [for (var i = 0; i < Amino.values.length; i++) a[i] + b[i]];
  }

  Macros operator +(Macros o) => Macros(
        kcal: kcal + o.kcal,
        protein: protein + o.protein,
        carbs: carbs + o.carbs,
        fat: fat + o.fat,
        fiber: fiber + o.fiber,
        sugar: sugar + o.sugar,
        sodium: sodium + o.sodium,
        chol: chol + o.chol,
        animal: animal + o.animal,
        sat: sat + o.sat,
        trans: trans + o.trans,
        mono: mono + o.mono,
        poly: poly + o.poly,
        iron: iron + o.iron,
        potassium: potassium + o.potassium,
        aminoProtein: aminoProtein + o.aminoProtein,
        amino: _addAmino(amino, o.amino),
        micro: _addMicro(micro, o.micro),
        microGaps: _sumGaps(this, o),
        guess: guess || o.guess,
      );

  Macros operator *(double k) => Macros(
        kcal: kcal * k,
        protein: protein * k,
        carbs: carbs * k,
        fat: fat * k,
        fiber: fiber * k,
        sugar: sugar * k,
        sodium: sodium * k,
        chol: chol * k,
        animal: animal * k,
        sat: sat * k,
        trans: trans * k,
        mono: mono * k,
        poly: poly * k,
        iron: iron * k,
        potassium: potassium * k,
        aminoProtein: aminoProtein * k,
        amino: [for (final a in amino) a * k],
        micro: [for (final v in micro) v * k],
        microGaps: microGaps,
        guess: guess,
      );

  Macros fillFrom(Macros other) => Macros(
        kcal: kcal,
        protein: protein,
        carbs: carbs,
        fat: fat,
        fiber: fiber,
        sugar: sugar,
        sodium: sodium,
        chol: chol,
        animal: animal,
        sat: sat,
        trans: trans,
        mono: mono,
        poly: poly,
        iron: iron > 0 ? iron : other.iron,
        potassium: potassium > 0 ? potassium : other.potassium,
        aminoProtein: aminoProtein,
        amino: amino,
        micro: hasMicros ? micro : other.micro,
        microGaps: hasMicros ? microGaps : other.microGaps,
        guess: guess,
      );

  Macros withMicro(List<double> values, {int gaps = 0}) => Macros(
        kcal: kcal,
        protein: protein,
        carbs: carbs,
        fat: fat,
        fiber: fiber,
        sugar: sugar,
        sodium: sodium,
        chol: chol,
        animal: animal,
        sat: sat,
        trans: trans,
        mono: mono,
        poly: poly,
        iron: iron,
        potassium: potassium,
        aminoProtein: aminoProtein,
        amino: amino,
        micro: values.length == Micro.values.length ? values : const [],
        microGaps: values.length == Micro.values.length ? gaps : 0,
        guess: guess,
      );

  Macros asGuess([bool on = true]) => on == guess
      ? this
      : Macros(
          kcal: kcal,
          protein: protein,
          carbs: carbs,
          fat: fat,
          fiber: fiber,
          sugar: sugar,
          sodium: sodium,
          chol: chol,
          animal: animal,
          sat: sat,
          trans: trans,
          mono: mono,
          poly: poly,
          iron: iron,
          potassium: potassium,
          aminoProtein: aminoProtein,
          amino: amino,
          micro: micro,
          microGaps: microGaps,
          guess: on,
        );

  bool get isEmpty => kcal <= 0 && protein <= 0 && carbs <= 0 && fat <= 0;

  bool get hasExtras => fiber > 0 || sugar > 0 || sodium > 0 || chol > 0;

  bool get hasFatTypes => sat > 0 || trans > 0 || mono > 0 || poly > 0;

  bool get hasMinerals => iron > 0 || potassium > 0;

  bool get hasMicros => micro.length == Micro.values.length;

  double microOf(Micro m) => hasMicros ? micro[m.index] : 0;

  bool gapAt(int bit) => microGaps & (1 << bit) != 0;

  double get plant => (protein - animal).clamp(0, double.infinity).toDouble();

  List<double> get aminoScores => aminoProtein <= 0 || amino.length != Amino.values.length
      ? const []
      : [for (var i = 0; i < amino.length; i++) amino[i] * 1000 / aminoProtein / kAminoNeed[i]];

  double get proteinQuality {
    final s = aminoScores;
    return s.isEmpty ? 0 : s.reduce((a, b) => a < b ? a : b).clamp(0, 1).toDouble();
  }

  Amino? get limitingAmino {
    final s = aminoScores;
    if (s.isEmpty) return null;
    var low = 0;
    for (var i = 1; i < s.length; i++) {
      if (s[i] < s[low]) low = i;
    }
    return s[low] >= 1 ? null : Amino.values[low];
  }

  Map<String, dynamic> toJson() => {
        if (kcal > 0) 'k': kcal,
        if (protein > 0) 'p': protein,
        if (carbs > 0) 'c': carbs,
        if (fat > 0) 'f': fat,
        if (fiber > 0) 'fi': fiber,
        if (sugar > 0) 'su': sugar,
        if (sodium > 0) 'na': sodium,
        if (chol > 0) 'ch': chol,
        if (animal > 0) 'an': animal,
        if (sat > 0) 'sa': sat,
        if (trans > 0) 'tf': trans,
        if (mono > 0) 'mu': mono,
        if (poly > 0) 'po': poly,
        if (iron > 0) 'fe': iron,
        if (potassium > 0) 'ka': potassium,
        if (aminoProtein > 0 && amino.length == Amino.values.length) ...{
          'ap': aminoProtein,
          'aa': [for (final a in amino) (a * 1000).round() / 1000],
        },
        if (hasMicros) 'mi': [for (final v in micro) v <= 0 ? 0 : double.parse(v.toStringAsPrecision(4))],
        if (hasMicros && microGaps != 0) 'mx': microGaps,
        if (guess) 'gs': true,
      };

  factory Macros.fromJson(Map<String, dynamic>? j) {
    final aa = [for (final v in (j?['aa'] as List?) ?? const []) _num(v)];
    final ok = aa.length == Amino.values.length;
    final mi = [for (final v in (j?['mi'] as List?) ?? const []) _num(v)];
    return Macros(
      kcal: _num(j?['k']),
      protein: _num(j?['p']),
      carbs: _num(j?['c']),
      fat: _num(j?['f']),
      fiber: _num(j?['fi']),
      sugar: _num(j?['su']),
      sodium: _num(j?['na']),
      chol: _num(j?['ch']),
      animal: _num(j?['an']),
      sat: _num(j?['sa']),
      trans: _num(j?['tf']),
      mono: _num(j?['mu']),
      poly: _num(j?['po']),
      iron: _num(j?['fe']),
      potassium: _num(j?['ka']),
      aminoProtein: ok ? _num(j?['ap']) : 0,
      amino: ok ? aa : const [],
      micro: mi.length == Micro.values.length ? mi : const [],
      microGaps: mi.length == Micro.values.length ? ((j?['mx'] as num?)?.toInt() ?? 0) & 0x3FFFF : 0,
      guess: j?['gs'] == true,
    );
  }
}

enum Micro {
  vitA,
  vitC,
  vitD,
  vitE,
  vitK,
  thiamin,
  riboflavin,
  niacin,
  b6,
  folate,
  b12,
  calcium,
  magnesium,
  phosphorus,
  zinc,
  selenium,
}

const kMicroColumns = ['va', 'vc', 'vd', 've', 'vk', 'b1', 'b2', 'b3', 'b6', 'b9', 'b12', 'ca', 'mg', 'ph', 'zn', 'se'];

double _num(Object? v) {
  final n = (v as num?)?.toDouble() ?? 0;
  return n.isFinite && n > 0 ? n : 0;
}

enum PortionKind { unit, slice, scoop, tbsp, tsp, cup, glass }

const kLibraryPrefix = 'a:';
const kDishPrefix = 'd:';

bool isAssetPhoto(String photo) => photo.startsWith('asset:');

String assetOfPhoto(String photo) => photo.substring(6);

enum FoodCat { fruit, veg, meat, fish, egg, dairy, grain, bakery, legume, nut, oil, pantry, drink, sauce, spice }

class FoodGroup {
  FoodGroup(this.id, this.name);

  final String id;
  String name;

  Map<String, dynamic> toJson() => {'id': id, 'n': name};

  static FoodGroup? fromJson(Map<String, dynamic> j) {
    final id = j['id'] as String? ?? '';
    final name = (j['n'] as String? ?? '').trim();
    return id.isEmpty || name.isEmpty ? null : FoodGroup(id, name);
  }
}

class FoodItem {
  const FoodItem({
    required this.id,
    required this.name,
    this.photo = '',
    this.serving = '',
    this.grams = 0,
    this.liquid = false,
    this.portion,
    this.portionGrams = 0,
    this.macros = Macros.zero,
    this.cookedYield = 0,
    this.approx = false,
    this.cat,
    this.water = 0,
    this.group = '',
  });

  final String id;
  final String name;
  final String photo;
  final String serving;
  final double grams;
  final bool liquid;
  final int water;
  final PortionKind? portion;
  final double portionGrams;
  final Macros macros;
  final double cookedYield;
  final bool approx;
  final FoodCat? cat;
  final String group;

  bool get isLibrary => id.startsWith(kLibraryPrefix);

  bool get byWeight => grams > 0;

  bool get canCook => cookedYield > 0 && grams > 0;

  FoodItem copyWith({
    String? name,
    String? photo,
    String? serving,
    double? grams,
    bool? liquid,
    Macros? macros,
    double? cookedYield,
    FoodCat? Function()? cat,
    int? water,
    String? group,
  }) =>
      FoodItem(
        id: id,
        name: name ?? this.name,
        photo: photo ?? this.photo,
        serving: serving ?? this.serving,
        grams: grams ?? this.grams,
        liquid: liquid ?? this.liquid,
        portion: portion,
        portionGrams: portionGrams,
        macros: macros ?? this.macros,
        cookedYield: cookedYield ?? this.cookedYield,
        approx: approx,
        cat: cat == null ? this.cat : cat(),
        water: water ?? this.water,
        group: group ?? this.group,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': name,
        if (photo.isNotEmpty) 'ph': photo,
        if (serving.isNotEmpty) 's': serving,
        if (grams > 0) 'g': grams,
        if (liquid) 'lq': true,
        if (cookedYield > 0) 'cy': cookedYield,
        if (cat != null) 'c': cat!.name,
        if (water > 0) 'w': water,
        if (group.isNotEmpty) 'uc': group,
        'm': macros.toJson(),
      };

  factory FoodItem.fromJson(Map<String, dynamic> j) => FoodItem(
        id: j['id'] as String? ?? '',
        name: j['n'] as String? ?? '',
        photo: j['ph'] as String? ?? '',
        serving: j['s'] as String? ?? '',
        grams: _num(j['g']),
        liquid: j['lq'] as bool? ?? false,
        cookedYield: _num(j['cy']).clamp(0, 5).toDouble(),
        macros: Macros.fromJson((j['m'] as Map?)?.cast<String, dynamic>()),
        cat: FoodCat.values.asNameMap()[j['c']],
        water: _waterMl(j['w']),
        group: j['uc'] as String? ?? '',
      );
}

int _waterMl(Object? v) => ((v as num?)?.toInt() ?? 0).clamp(0, 5000);

class FoodEntry {
  const FoodEntry({
    required this.id,
    required this.at,
    required this.meal,
    required this.name,
    this.foodId = '',
    this.servings = 1,
    this.grams = 0,
    this.liquid = false,
    this.cooked = 0,
    this.per = Macros.zero,
    this.water = 0,
    double? batchTaken,
  }) : _batchTaken = batchTaken;

  final String id;
  final DateTime at;
  final Meal meal;
  final String name;
  final String foodId;
  final double servings;
  final double grams;
  final bool liquid;
  final double cooked;
  final Macros per;
  final int water;

  Macros get total => per * servings;

  int get waterMl => water <= 0 ? 0 : (water * servings).round();

  double get totalGrams => grams * servings;

  final double? _batchTaken;
  double get batchTaken => _batchTaken?.clamp(0, totalGrams).toDouble() ?? totalGrams;

  double get shownGrams => cooked > 0 ? totalGrams * cooked : totalGrams;

  FoodEntry copyWith({String? id, DateTime? at, double? servings, Meal? meal, String? name, Macros? per,
      String? foodId, double? batchTaken}) => FoodEntry(
        id: id ?? this.id,
        at: at ?? this.at,
        meal: meal ?? this.meal,
        name: name ?? this.name,
        foodId: foodId ?? this.foodId,
        servings: servings ?? this.servings,
        grams: grams,
        liquid: liquid,
        cooked: cooked,
        per: per ?? this.per,
        water: water,
        batchTaken: batchTaken ?? _batchTaken,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'at': at.toIso8601String(),
        'ml': meal.id,
        'n': name,
        if (foodId.isNotEmpty) 'fd': foodId,
        if (_batchTaken != null && batchTaken < totalGrams) 'taken': batchTaken,
        if (servings != 1) 'x': servings,
        if (grams > 0) 'g': grams,
        if (liquid) 'lq': true,
        if (cooked > 0) 'ck': cooked,
        if (water > 0) 'w': water,
        'm': per.toJson(),
      };

  factory FoodEntry.fromJson(Map<String, dynamic> j) => FoodEntry(
        id: j['id'] as String? ?? '',
        at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
        meal: Meal(j['ml'] as String? ?? Meal.snacks.id),
        name: j['n'] as String? ?? '',
        foodId: j['fd'] as String? ?? '',
        batchTaken: j['taken'] is num ? _num(j['taken']) : null,
        servings: _servings(j['x']),
        grams: _num(j['g']),
        liquid: j['lq'] as bool? ?? false,
        cooked: _num(j['ck']).clamp(0, 5).toDouble(),
        per: Macros.fromJson((j['m'] as Map?)?.cast<String, dynamic>()),
        water: _waterMl(j['w']),
      );
}

double _servings(Object? v) {
  final n = (v as num?)?.toDouble() ?? 1;
  return n.isFinite && n > 0 ? n : 1;
}

const kMaxRecipeSteps = 15;
const kMaxStepLength = 300;

List<String> cleanSteps(Iterable<Object?> raw) => [
      for (final s in raw)
        if (s is String)
          if (s.replaceFirst(RegExp(r'^\s*(?:\d{1,2}\s*[.):-]\s+|[-•*]\s+)'), '').replaceAll(RegExp(r'\s+'), ' ').trim() case final text
              when text.isNotEmpty)
            text.length > kMaxStepLength ? text.substring(0, kMaxStepLength).trimRight() : text,
    ].take(kMaxRecipeSteps).toList();

(String, String) stepParts(String step) {
  final i = step.indexOf('. ');
  if (i <= 0 || i > 48) return (step, '');
  final rest = step.substring(i + 2).trim();
  return rest.isEmpty ? (step, '') : (step.substring(0, i), rest);
}

class MealGuide {
  const MealGuide({
    required this.day,
    required this.meal,
    required this.name,
    required this.steps,
    this.minutes = 0,
    this.entries = const [],
  });

  final String day;
  final Meal meal;
  final String name;
  final List<String> steps;
  final int minutes;
  final List<String> entries;

  Map<String, dynamic> toJson() => {
        'd': day,
        'k': '${meal.id} $name',
        'ml': meal.id,
        if (name.isNotEmpty) 'n': name,
        'st': steps,
        if (minutes > 0) 'min': minutes,
        if (entries.isNotEmpty) 'e': entries,
      };

  static MealGuide? fromJson(Map<String, dynamic> j) {
    final steps = cleanSteps((j['st'] as List?) ?? const []);
    final day = j['d'], meal = j['ml'];
    if (day is! String || meal is! String || steps.isEmpty) return null;
    return MealGuide(
      day: day,
      meal: Meal(meal),
      name: j['n'] as String? ?? '',
      steps: steps,
      minutes: ((j['min'] as num?)?.toInt() ?? 0).clamp(0, 600),
      entries: [for (final id in j['e'] is List ? j['e'] as List : const []) if (id is String) id],
    );
  }
}

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.items,
    this.photo = '',
    this.steps = const [],
    this.minutes = 0,
  });

  final String id;
  final String name;
  final List<FoodEntry> items;
  final String photo;
  final List<String> steps;
  final int minutes;

  Macros get total => items.fold(Macros.zero, (s, e) => s + e.total);

  Recipe copyWith({String? name, List<FoodEntry>? items, String? photo, List<String>? steps, int? minutes}) => Recipe(
        id: id,
        name: name ?? this.name,
        items: items ?? this.items,
        photo: photo ?? this.photo,
        steps: steps ?? this.steps,
        minutes: minutes ?? this.minutes,
      );

  Map<String, dynamic> toJson() =>
      {
        'id': id,
        'n': name,
        'i': items.map((e) => e.toJson()).toList(),
        if (photo.isNotEmpty) 'ph': photo,
        if (steps.isNotEmpty) 'st': steps,
        if (minutes > 0) 'min': minutes,
      };

  factory Recipe.fromJson(Map<String, dynamic> j) => Recipe(
        id: j['id'] as String? ?? '',
        name: j['n'] as String? ?? '',
        photo: j['ph'] as String? ?? '',
        steps: cleanSteps((j['st'] as List?) ?? const []),
        minutes: ((j['min'] as num?)?.toInt() ?? 0).clamp(0, 600),
        items: [
          for (final e in (j['i'] as List?) ?? const [])
            if (e is Map) FoodEntry.fromJson(e.cast<String, dynamic>()),
        ],
      );
}

class MealPlan {
  const MealPlan({required this.id, required this.name, required this.items, this.color = -1, this.guides = const {}});

  final String id;
  final String name;
  final List<FoodEntry> items;
  final int color;
  final Map<String, List<String>> guides;

  Macros get total => items.fold(Macros.zero, (s, e) => s + e.total);

  List<FoodEntry> itemsOf(Meal meal) => [for (final e in items) if (e.meal == meal) e];

  MealPlan copyWith({String? name, List<FoodEntry>? items, int? color, Map<String, List<String>>? guides}) => MealPlan(
      id: id,
      name: name ?? this.name,
      items: items ?? this.items,
      color: color ?? this.color,
      guides: guides ?? this.guides);

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': name,
        if (color >= 0) 'c': color,
        if (guides.isNotEmpty) 'st': guides,
        'i': items.map((e) => e.toJson()).toList(),
      };

  factory MealPlan.fromJson(Map<String, dynamic> j) => MealPlan(
        id: j['id'] as String? ?? '',
        name: j['n'] as String? ?? '',
        color: (j['c'] as num?)?.toInt() ?? -1,
        guides: {
          for (final e in ((j['st'] is Map ? j['st'] as Map : null) ?? const {}).entries)
            if (e.value is List)
              if (cleanSteps(e.value as List) case final steps when steps.isNotEmpty) '${e.key}': steps,
        },
        items: [
          for (final e in (j['i'] as List?) ?? const [])
            if (e is Map) FoodEntry.fromJson(e.cast<String, dynamic>()),
        ],
      );
}

class WaterSip {
  const WaterSip(this.at, this.ml);

  final DateTime at;
  final int ml;

  Map<String, dynamic> toJson() => {'at': at.toIso8601String(), 'ml': ml};

  factory WaterSip.fromJson(Map<String, dynamic> j) => WaterSip(
        DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
        ((j['ml'] as num?)?.toInt() ?? 0).clamp(0, 5000),
      );
}

class NutritionGoals {
  const NutritionGoals({
    this.kcal = 2200,
    this.protein = 140,
    this.carbs = 250,
    this.fat = 70,
    this.waterMl = 2500,
    this.glassMl = 250,
    this.fiber = 30,
    this.sugar = 50,
    this.sodium = 2300,
  });

  final int kcal;
  final int protein;
  final int carbs;
  final int fat;
  final int waterMl;
  final int glassMl;
  final int fiber;
  final int sugar;
  final int sodium;

  int get satLimit => (kcal * 0.1 / 9).round();

  NutritionGoals copyWith({
    int? kcal,
    int? protein,
    int? carbs,
    int? fat,
    int? waterMl,
    int? glassMl,
    int? fiber,
    int? sugar,
    int? sodium,
  }) =>
      NutritionGoals(
        kcal: kcal ?? this.kcal,
        protein: protein ?? this.protein,
        carbs: carbs ?? this.carbs,
        fat: fat ?? this.fat,
        waterMl: waterMl ?? this.waterMl,
        glassMl: glassMl ?? this.glassMl,
        fiber: fiber ?? this.fiber,
        sugar: sugar ?? this.sugar,
        sodium: sodium ?? this.sodium,
      );

  Map<String, dynamic> toJson() => {
        'k': kcal,
        'p': protein,
        'c': carbs,
        'f': fat,
        'w': waterMl,
        'g': glassMl,
        'fi': fiber,
        'su': sugar,
        'na': sodium,
      };

  factory NutritionGoals.fromJson(Map<String, dynamic>? j) {
    const d = NutritionGoals();
    int read(String k, int fallback, int max) {
      final v = (j?[k] as num?)?.toInt();
      return v == null || v <= 0 ? fallback : v.clamp(1, max);
    }

    return NutritionGoals(
      kcal: read('k', d.kcal, 9000),
      protein: read('p', d.protein, 600),
      carbs: read('c', d.carbs, 1500),
      fat: read('f', d.fat, 500),
      waterMl: read('w', d.waterMl, 10000),
      glassMl: read('g', d.glassMl, 2000),
      fiber: read('fi', d.fiber, 200),
      sugar: read('su', d.sugar, 500),
      sodium: read('na', d.sodium, 20000),
    );
  }
}

class Batch {
  const Batch({
    required this.id,
    required this.name,
    required this.items,
    required this.created,
    this.cookedGrams = 0,
    this.leftGrams = 0,
    this.portions = 4,
  });

  final String id;
  final String name;
  final List<FoodEntry> items;
  final DateTime created;
  final double cookedGrams;
  final double leftGrams;
  final int portions;

  Macros get total => items.fold(Macros.zero, (s, e) => s + e.total);

  double get rawGrams => items.fold(0.0, (s, e) => s + e.totalGrams);

  double get totalGrams => cookedGrams > 0 ? cookedGrams : rawGrams;

  bool get finished => leftGrams <= 0.5;

  double get leftShare => totalGrams <= 0 ? 0 : (leftGrams / totalGrams).clamp(0, 1).toDouble();

  Macros get per100 => totalGrams <= 0 ? Macros.zero : total * (100 / totalGrams);

  Batch copyWith({String? name, List<FoodEntry>? items, double? cookedGrams, double? leftGrams, int? portions}) => Batch(
        id: id,
        name: name ?? this.name,
        items: items ?? this.items,
        created: created,
        cookedGrams: cookedGrams ?? this.cookedGrams,
        leftGrams: leftGrams ?? this.leftGrams,
        portions: portions ?? this.portions,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': name,
        'i': items.map((e) => e.toJson()).toList(),
        'at': created.toIso8601String(),
        if (cookedGrams > 0) 'cg': cookedGrams,
        'left': leftGrams,
        if (portions != 4) 'p': portions,
      };

  static Batch? fromJson(Map<String, dynamic> j) {
    final id = j['id'] as String? ?? '';
    final items = [
      for (final e in (j['i'] as List?) ?? const [])
        if (e is Map) FoodEntry.fromJson(e.cast<String, dynamic>()),
    ];
    if (id.isEmpty || items.isEmpty) return null;
    final b = Batch(
      id: id,
      name: j['n'] as String? ?? '',
      items: items,
      created: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
      cookedGrams: _num(j['cg']),
      portions: ((j['p'] as num?)?.toInt() ?? 4).clamp(2, 12),
    );
    return b.copyWith(leftGrams: _num(j['left']).clamp(0, b.totalGrams).toDouble());
  }
}

class FastRecord {
  const FastRecord(this.start, this.end, this.goalHours);
  final DateTime start;
  final DateTime end;
  final int goalHours;

  Duration get length => end.difference(start);
  bool get reached => length.inMinutes >= goalHours * 60;

  @override
  bool operator ==(Object other) =>
      other is FastRecord && other.start == start && other.end == end && other.goalHours == goalHours;

  @override
  int get hashCode => Object.hash(start, end, goalHours);

  Map<String, dynamic> toJson() => {'s': start.toIso8601String(), 'e': end.toIso8601String(), 'g': goalHours};

  static FastRecord? fromJson(Map<String, dynamic> j) {
    final s = DateTime.tryParse(j['s'] as String? ?? '');
    final e = DateTime.tryParse(j['e'] as String? ?? '');
    final g = (j['g'] as num?)?.toInt() ?? 16;
    if (s == null || e == null || !e.isAfter(s)) return null;
    return FastRecord(s, e, g.clamp(1, 72));
  }
}

enum Tracker {
  calories,
  protein,
  carbs,
  fat,
  fiber,
  animal,
  quality,
  fats,
  sugarSodium,
  vitamins,
  water,
  shake,
  weight,
  week,
  prep,
  foods,
  plans,
  fasting,
  fits,
  kitchen,
}

const kTrackersOffByDefault = {
  Tracker.fiber,
  Tracker.animal,
  Tracker.quality,
  Tracker.fats,
  Tracker.sugarSodium,
  Tracker.fasting,
};
