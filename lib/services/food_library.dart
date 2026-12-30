import 'package:flutter/services.dart';

import '../models/nutrition.dart';

class LibraryFood {
  const LibraryFood({
    required this.id,
    required this.name,
    required this.per100,
    this.liquid = false,
    this.portion,
    this.portionGrams = 0,
    this.cat,
    this.approx = false,
    this.cookedYield = 0,
    this.aka = '',
    this.count = '',
    this.why = '',
  });

  final String id;
  final String name;
  final Macros per100;
  final bool liquid;
  final PortionKind? portion;
  final double portionGrams;
  final FoodCat? cat;
  final bool approx;
  final double cookedYield;
  final String aka;
  final String count;
  final String why;

  bool get counted => portionGrams > 0 && cookedYield <= 0 && count.contains('|');

  String get one => count.split('|').first;

  String get many => count.split('|').last;

  String get slug => id.substring(kLibraryPrefix.length);

  String get asset => 'assets/food/$slug.webp';

  FoodItem get item => FoodItem(
        id: id,
        name: name,
        photo: 'asset:$asset',
        grams: 100,
        liquid: liquid,
        portion: portion,
        portionGrams: portionGrams,
        macros: per100,
        cookedYield: cookedYield,
        approx: approx,
        cat: cat,
      );
}

enum DishKind { breakfast, main, snack, shake }

class ReadyDish {
  const ReadyDish({
    required this.id,
    required this.name,
    required this.items,
    this.kind = DishKind.main,
    this.minutes = 0,
    this.steps = const [],
    this.why = '',
  });

  final String id;
  final String name;
  final String why;
  final DishKind kind;
  final int minutes;
  final List<(String slug, double grams, bool cooked)> items;
  final List<String> steps;

  bool get shaken => kind == DishKind.shake && id.endsWith('-shake');
}

String foldText(String s) {
  const from = 'áàâäãåąéèêëęíìîïıóòôöõőøúùûüűñńçćčłśşšźżžğýÿёيكةأإآ';
  const to = 'aaaaaaaeeeeeiiiiiooooooouuuuunnccclssszzzgyyеیکهااا';
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final c = String.fromCharCode(r);
    final i = from.indexOf(c);
    b.write(i < 0 ? c : to[i]);
  }
  return b.toString();
}

String singular(String w) {
  if (w.length < 4 || !w.endsWith('s') || w.endsWith('ss') || w.endsWith('us')) return w;
  if (w.endsWith('ies')) return '${w.substring(0, w.length - 3)}y';
  if (RegExp(r'(o|x|ch|sh|ss)es$').hasMatch(w)) return w.substring(0, w.length - 2);
  return w.substring(0, w.length - 1);
}

bool hasWord(String text, String word) => text.contains(word) || text.contains(singular(word));

bool nearWord(String a, String b) {
  final allowed = a.length < 4 ? 0 : a.length < 8 ? 1 : 2;
  if ((a.length - b.length).abs() > allowed) return false;
  var before = <int>[];
  var row = [for (var j = 0; j <= b.length; j++) j];
  for (var i = 1; i <= a.length; i++) {
    final next = [i];
    for (var j = 1; j <= b.length; j++) {
      final same = a[i - 1] == b[j - 1];
      var best = [row[j] + 1, next[j - 1] + 1, row[j - 1] + (same ? 0 : 1)].reduce((x, y) => x < y ? x : y);
      if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1] && before[j - 2] + 1 < best) {
        best = before[j - 2] + 1;
      }
      next.add(best);
    }
    before = row;
    row = next;
  }
  return row.last <= allowed;
}

class FoodLibrary {
  FoodLibrary._();

  static final List<LibraryFood> foods = [];
  static final List<ReadyDish> dishes = [];
  static final Map<String, LibraryFood> _byId = {};
  static List<(String, String)>? _folded;
  static Future<void>? _loading;
  static Set<String>? _used;

  static bool get ready => foods.isNotEmpty;

  static void Function()? loaded;

  static Future<void> load() => _loading ??= Future.wait([
        rootBundle.loadString('assets/data/foods.tsv').then(parse),
        rootBundle.loadString('assets/data/dishes.tsv').then(parseDishes),
      ]).then((_) => loaded?.call());

  static Set<String> get usedInDishes => _used ??= {
        for (final d in dishes)
          for (final (slug, _, _) in d.items) slug,
      };

  static void parseDishes(String tsv) {
    final lines = tsv.split('\n').where((l) => l.trim().isNotEmpty).toList();
    dishes.clear();
    _used = null;
    if (lines.isEmpty) return;
    final kinds = DishKind.values.asNameMap();
    for (final line in lines.skip(1)) {
      final c = line.split('\t');
      if (c.length < 6) continue;
      dishes.add(ReadyDish(
        id: c[0],
        name: c[1],
        kind: kinds[c[2]] ?? DishKind.main,
        minutes: int.tryParse(c[3]) ?? 0,
        items: [
          for (final part in c[4].split(' '))
            if (part.split(':') case [final slug, final amount] when slug.isNotEmpty)
              (slug, double.tryParse(amount.replaceAll('c', '')) ?? 0, amount.endsWith('c')),
        ],
        steps: [for (final s in c[5].split('|')) if (s.trim().isNotEmpty) s.trim()],
        why: c.length > 6 ? c[6].trim() : '',
      ));
    }
  }

  static List<ReadyDish> searchDishes(String query) {
    final words = foldText(query.trim()).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    return [
      for (final d in dishes)
        if (words.every((w) => hasWord(foldText(d.name), w))) d,
    ];
  }

  static void parse(String tsv) {
    final lines = tsv.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) return;
    _folded = null;
    final head = lines.first.split('\t');
    int col(String k) => head.indexOf(k);
    String cell(List<String> c, String k) {
      final i = col(k);
      return i < 0 || i >= c.length ? '' : c[i];
    }

    double n(List<String> c, String k) => double.tryParse(cell(c, k)) ?? 0;

    final kinds = PortionKind.values.asNameMap();
    final cats = FoodCat.values.asNameMap();
    foods.clear();
    _byId.clear();
    for (final line in lines.skip(1)) {
      final c = line.split('\t');
      if (c.length < 13) continue;
      final aaText = cell(c, 'aa');
      final amino =
          aaText.isEmpty ? const <double>[] : [for (final v in aaText.split(',')) double.tryParse(v) ?? 0];
      final hasAmino = amino.length == Amino.values.length;
      final micro = [for (final k in kMicroColumns) n(c, k)];
      final hasMicro = kMicroColumns.any((k) => cell(c, k).isNotEmpty);
      var gaps = 0;
      if (hasMicro) {
        for (var i = 0; i < kMicroColumns.length; i++) {
          if (cell(c, kMicroColumns[i]).isEmpty) gaps |= 1 << i;
        }
        if (cell(c, 'fe').isEmpty) gaps |= 1 << Macros.ironGap;
        if (cell(c, 'ka').isEmpty) gaps |= 1 << Macros.potassiumGap;
      }
      final f = LibraryFood(
        id: c[0],
        name: cell(c, 'en'),
        per100: Macros(
          kcal: n(c, 'k'),
          protein: n(c, 'p'),
          carbs: n(c, 'c'),
          fat: n(c, 'f'),
          fiber: n(c, 'fi'),
          sugar: n(c, 'su'),
          sodium: n(c, 'na'),
          animal: n(c, 'an'),
          sat: n(c, 'sa'),
          mono: n(c, 'mu'),
          poly: n(c, 'po'),
          iron: n(c, 'fe'),
          potassium: n(c, 'ka'),
          aminoProtein: hasAmino ? n(c, 'p') : 0,
          amino: hasAmino ? amino : const [],
          micro: hasMicro ? micro : const [],
          microGaps: gaps,
        ),
        liquid: cell(c, 'ml').isNotEmpty,
        portion: kinds[cell(c, 'kind')],
        portionGrams: n(c, 'g'),
        cat: cats[cell(c, 'cat')],
        approx: cell(c, 'ax').isNotEmpty,
        cookedYield: n(c, 'cy'),
        aka: cell(c, 'aka'),
        count: cell(c, 'cn').trim(),
        why: cell(c, 'why').trim(),
      );
      foods.add(f);
      _byId[f.id] = f;
    }
  }

  static LibraryFood? byId(String id) => _byId[id];

  static ReadyDish? dish(String id) => dishes.where((d) => d.id == id).firstOrNull;

  static List<LibraryFood> inCat(FoodCat cat) => [
        for (final f in foods)
          if (f.cat == cat) f,
      ];

  static List<LibraryFood> search(String query, {FoodCat? cat, int limit = 60}) {
    final q = foldText(query.trim());
    if (q.isEmpty) return cat == null ? const [] : inCat(cat).take(limit).toList();
    final words = q.split(RegExp(r'\s+'));
    final plain = words.map(singular).join(' ');
    final first = singular(words.first);
    final starts = RegExp('(^|\\s)${RegExp.escape(first)}');
    final folded = _folded ??= [for (final f in foods) (foldText(f.name), foldText('${f.name} ${f.aka}'))];
    final scored = <(int, LibraryFood)>[];
    void collect(bool Function(String text) fits) {
      for (var i = 0; i < foods.length; i++) {
        final f = foods[i];
        if (cat != null && f.cat != cat) continue;
        final (name, all) = folded[i];
        if (!fits(all)) continue;
        final score = name == q || name == plain
            ? 0
            : name.startsWith('$plain ')
                ? 1
                : name.startsWith(q) || name.startsWith(plain)
                    ? 2
                    : starts.hasMatch(name)
                        ? 3
                        : name.contains(first)
                            ? 4
                            : 5;
        scored.add((score * 1000 + name.length, f));
      }
    }

    collect((text) => words.every((w) => hasWord(text, w)));
    if (scored.isEmpty) {
      collect((text) {
        final known = text.split(RegExp(r'\s+'));
        return words.every((w) => hasWord(text, w) || known.any((k) => nearWord(singular(w), singular(k))));
      });
    }
    scored.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final s in scored.take(limit)) s.$2];
  }
}
