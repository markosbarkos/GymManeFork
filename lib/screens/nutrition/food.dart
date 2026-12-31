part of '../nutrition_screen.dart';

Future<void> showAddFoodSheet(BuildContext context, Meal meal,
        {ValueChanged<FoodEntry>? onPick, bool dishes = false}) =>
    _sheet<void>(context, (_) => _AddFoodSheet(meal: meal, onPick: onPick, dishes: dishes));

String _dishKindName(DishKind k) => switch (k) {
      DishKind.breakfast => t.mealBreakfast,
      DishKind.main => t.dishMains,
      DishKind.snack => t.mealSnacks,
      DishKind.shake => t.dishShakes,
    };

String catName(FoodCat c) => switch (c) {
      FoodCat.fruit => t.catFruit,
      FoodCat.veg => t.catVeg,
      FoodCat.meat => t.catMeat,
      FoodCat.fish => t.catFish,
      FoodCat.egg => t.catEgg,
      FoodCat.dairy => t.catDairy,
      FoodCat.grain => t.catGrain,
      FoodCat.bakery => t.catBakery,
      FoodCat.legume => t.catLegume,
      FoodCat.nut => t.catNut,
      FoodCat.oil => t.catOil,
      FoodCat.pantry => t.catPantry,
      FoodCat.drink => t.catDrink,
      FoodCat.sauce => t.catSauce,
      FoodCat.spice => t.catSpice,
    };

const _catSlug = {
  FoodCat.fruit: 'banana',
  FoodCat.veg: 'broccoli',
  FoodCat.meat: 'chicken-breast',
  FoodCat.fish: 'salmon',
  FoodCat.egg: 'egg',
  FoodCat.dairy: 'greek-yogurt',
  FoodCat.grain: 'rolled-oats',
  FoodCat.bakery: 'bread',
  FoodCat.legume: 'lentils',
  FoodCat.nut: 'almonds',
  FoodCat.oil: 'olive-oil',
  FoodCat.pantry: 'honey',
  FoodCat.drink: 'orange-juice',
  FoodCat.sauce: 'ketchup',
  FoodCat.spice: 'cinnamon',
};

String catPhoto(FoodCat c) => 'asset:assets/food/${_catSlug[c]}.webp';

class _AddFoodSheet extends StatefulWidget {
  const _AddFoodSheet({required this.meal, this.onPick, this.dishes = false});

  final Meal meal;
  final ValueChanged<FoodEntry>? onPick;
  final bool dishes;

  @override
  State<_AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends State<_AddFoodSheet> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  FoodCat? _cat;
  String? _group;
  late bool _dishes = widget.dishes;
  late Meal _meal = widget.meal;
  late bool _all = widget.dishes || _picking;
  bool _stars = false;
  late List<FoodItem> _usual = fit.usualFoods(_meal);
  final _portions = <String, FoodAmount?>{};
  final _added = <(Meal, String), List<(String, FoodAmount)>>{};

  bool get _picking => widget.onPick != null;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_searching);
    _whenLoaded(this, () => _usual = fit.usualFoods(_meal));
  }

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _searching() {
    if (mounted) setState(() => _all = _all || _focus.hasFocus);
  }

  void _usualAgain() {
    _query.clear();
    _focus.unfocus();
    setState(() {
      _all = false;
      _cat = null;
      _group = null;
      _dishes = false;
    });
  }

  void _pickMeal(Meal meal) {
    if (meal == _meal) return;
    HapticFeedback.selectionClick();
    fit.pickMeal(meal);
    setState(() {
      _meal = meal;
      _usual = fit.usualFoods(meal);
    });
  }

  FoodAmount? _portionOf(FoodItem f) => _portions.putIfAbsent(f.id, () => fit.usualAmount(f));

  int _countOf(FoodItem f) {
    final had = _added[(_meal, f.id)];
    if (had == null || had.isEmpty) return 0;
    final now = {for (final e in fit.entriesOn(fit.nutritionDay)) if (e.meal == _meal) e.id};
    had.removeWhere((x) => !now.contains(x.$1));
    return had.length;
  }

  void _note(FoodItem f, FoodEntry e, FoodAmount amount) =>
      setState(() => (_added[(e.meal, f.id)] ??= []).add((e.id, amount)));

  void _tap(FoodItem f) {
    final amount = _picking ? null : _portionOf(f);
    if (amount == null) {
      _open(f);
      return;
    }
    HapticFeedback.lightImpact();
    _focus.unfocus();
    _note(f, fit.addPortion(f, amount, _meal), amount);
  }

  void _less(FoodItem f) {
    final had = _added[(_meal, f.id)];
    if (had == null || had.isEmpty) return;
    HapticFeedback.selectionClick();
    final (entry, amount) = had.removeLast();
    fit.takePortion(entry, amount);
    setState(() {});
  }

  Future<void> _scan() async {
    HapticFeedback.selectionClick();
    fit.pickMeal(_meal);
    final nav = Navigator.of(context);
    if (await CommunityApps.openScanner()) {
      if (mounted) nav.pop();
    } else if (mounted) {
      showScannerInfo(context);
    }
  }

  void _closeIf(bool? done) {
    if (done == true && mounted) Navigator.of(context).pop();
  }

  bool _opening = false;

  Future<bool> _warm(FoodItem f) async {
    if (_opening) return false;
    _opening = true;
    await FoodSticker.warm(context, f.photo);
    _opening = false;
    return mounted;
  }

  Future<void> _open(FoodItem f) async {
    if (!await _warm(f) || !mounted) return;
    final before = fit.foodLog.length;
    final done = await showLogFoodSheet(context, f, _meal, onPick: widget.onPick);
    if (_picking) return _closeIf(done);
    if (done != true || !mounted || fit.foodLog.length <= before) return;
    final e = fit.foodLog.last;
    final amount = (servings: e.servings, cooked: e.cooked > 0);
    _portions[f.id] = amount;
    _note(f, e, amount);
  }

  Future<void> _create(String name) async {
    if (widget.onPick == null) {
      Navigator.of(context).pop();
      showFoodEditor(context, name: name);
      return;
    }
    final f = await showFoodEditor(context, name: name);
    if (f != null && mounted) await _open(f);
  }

  Future<void> _info(FoodItem f) async {
    if (!await _warm(f) || !mounted) return;
    _closeIf(await showFoodInfoSheet(context, f, _meal, onPick: widget.onPick));
  }

  Future<void> _openRecipe(Recipe r) async {
    final pick = widget.onPick;
    if (pick == null) {
      _closeIf(await showRecipeSheet(context, r, _meal));
      return;
    }
    Navigator.of(context).pop();
    HapticFeedback.lightImpact();
    for (final e in r.items) {
      pick(e.copyWith(meal: _meal));
    }
  }

  (String, FoodCat?, bool)? _libraryKey;
  List<FoodItem> _libraryHit = const [];

  List<FoodItem> _library(String q) {
    final key = (q, _cat, FoodLibrary.ready);
    if (key == _libraryKey) return _libraryHit;
    _libraryKey = key;
    final found = FoodLibrary.search(q, cat: _cat, limit: _cat != null && q.isEmpty ? 200 : 60);
    if (q.isEmpty) return _libraryHit = [for (final f in found) f.item];
    final want = foldText(q);
    int rank(LibraryFood f) {
      final name = foldText(f.name);
      if (name == want) return 0;
      if (fit.lastEaten(f.id) != null) return 1;
      if (!name.startsWith(want)) return 4;
      return FoodLibrary.usedInDishes.contains(f.slug) ? 2 : 3;
    }

    final order = [for (final (i, f) in found.indexed) (rank(f), i)]
      ..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    return _libraryHit = [for (final (_, i) in order) found[i].item];
  }

  static const _firstFoods = 8;

  Widget _section(GymColors gc, String title, {String? trailing}) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10, left: 2),
        child: Row(children: [
          Expanded(child: _kicker(gc, title.toUpperCase())),
          if (trailing != null) Text(trailing, style: AppTheme.f(11, weight: FontWeight.w700, color: gc.textTertiary)),
        ]),
      );

  Widget _tile(FoodItem f, int lines) {
    final amount = _picking ? null : _portionOf(f);
    return _QuickFood(
      food: f,
      amount: amount,
      count: _countOf(f),
      lines: lines,
      onTap: () => _tap(f),
      onHold: () => amount == null ? _info(f) : _open(f),
      onLess: () => _less(f),
    );
  }

  Widget _grid(List<FoodItem> foods, {int lines = 2}) => SliverLayoutBuilder(
        builder: (context, box) => SliverGrid.builder(
          gridDelegate: _QuickFood.layout(context, box.crossAxisExtent, lines),
          itemCount: foods.length,
          itemBuilder: (context, i) => _tile(foods[i], lines),
        ),
      );

  Widget _boxGrid(List<FoodItem> foods) => LayoutBuilder(
        builder: (context, box) => GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: _QuickFood.layout(context, box.maxWidth, 2),
          itemCount: foods.length,
          itemBuilder: (context, i) => _tile(foods[i], 2),
        ),
      );

  Widget _cats(GymColors gc) => SizedBox(
        height: 92,
        child: ListView(
          key: const PageStorageKey('h-food-171'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            _catChip(
              gc,
              selected: _dishes,
              label: t.readyDishes,
              art: FoodPlate(
                items: [
                  for (final s in const ['rice', 'chicken-breast', 'broccoli'])
                    ('asset:assets/food/$s.webp', s),
                ],
                size: 50,
              ),
              onTap: () => setState(() {
                _dishes = !_dishes;
                _cat = null;
                _group = null;
              }),
            ),
            const SizedBox(width: 6),
            for (final c in FoodCat.values) ...[
              Pressable(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _cat = _cat == c ? null : c;
                    _dishes = false;
                    _group = null;
                  });
                },
                scale: 0.93,
                child: SizedBox(
                  width: 70,
                  child: Column(children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: _cat == c ? gc.accentSoft : gc.bgRaised2,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _cat == c ? gc.accent.withValues(alpha: 0.75) : Colors.transparent, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: FoodSticker(photo: catPhoto(c), name: catName(c), size: 46, tilt: false, shadow: false),
                    ),
                    const SizedBox(height: 6),
                    Text(catName(c),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(11, weight: FontWeight.w700, color: _cat == c ? gc.accent : gc.textSecondary)),
                  ]),
                ),
              ),
              const SizedBox(width: 6),
            ],
            for (final g in fit.foodGroups) ...[
              GestureDetector(
                onLongPress: () => _groupMenu(g),
                child: _catChip(
                  gc,
                  selected: _group == g.id,
                  label: g.name,
                  art: _groupArt(gc, g),
                  onTap: () => setState(() {
                    _group = _group == g.id ? null : g.id;
                    _cat = null;
                    _dishes = false;
                  }),
                ),
              ),
              const SizedBox(width: 6),
            ],
          ],
        ),
      );

  Widget _groupArt(GymColors gc, FoodGroup g) {
    final withPhoto = [for (final f in fit.foodsInGroup(g.id)) if (f.photo.isNotEmpty) f];
    if (withPhoto.isNotEmpty) {
      return FoodSticker(photo: withPhoto.first.photo, name: withPhoto.first.name, size: 46, tilt: false, shadow: false);
    }
    return Text(g.name.characters.first.toUpperCase(),
        style: AppTheme.f(22, weight: FontWeight.w800, color: gc.textSecondary));
  }

  Future<void> _groupMenu(FoodGroup g) async {
    HapticFeedback.mediumImpact();
    final action = await showAppSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      place: Place.food,
      builder: (sheet) {
        final gc = sheet.gc;
        return Container(
          decoration: sheetDecoration(gc),
          clipBehavior: Clip.antiAlias,
          child: SheetScroll(padding: sheetPad(sheet), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SheetHandle(),
            const SizedBox(height: 16),
            SheetTitle(g.name, subtitle: t.foodGroupCount(fit.foodsInGroup(g.id).length)),
            const SizedBox(height: 14),
            OptionGroup([
              OptionItem(t.measureRename,
                  icon: PhosphorIconsRegular.pencilSimple, onTap: () => Navigator.of(sheet).pop('rename')),
              OptionItem(t.delete,
                  icon: PhosphorIconsRegular.trash, danger: true, onTap: () => Navigator.of(sheet).pop('delete')),
            ]),
          ])),
        );
      },
    );
    if (!mounted || action == null) return;
    if (action == 'rename') {
      final name = await askText(context, title: t.measureRename, initial: g.name);
      if (name != null) fit.renameFoodGroup(g.id, name);
    } else {
      final ok = await askConfirm(context,
          title: t.foodGroupDeleteTitle(g.name), body: t.foodGroupDeleteBody, confirmLabel: t.delete, danger: true);
      if (!ok) return;
      if (_group == g.id) _group = null;
      fit.deleteFoodGroup(g.id);
    }
    if (mounted) setState(() {});
  }

  Widget _catChip(GymColors gc,
          {required bool selected, required String label, required Widget art, required VoidCallback onTap}) =>
      Pressable(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        scale: 0.93,
        child: SizedBox(
          width: 70,
          child: Column(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: selected ? gc.accentSoft : gc.bgRaised2,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: selected ? gc.accent.withValues(alpha: 0.75) : Colors.transparent, width: 1.5),
              ),
              alignment: Alignment.center,
              child: art,
            ),
            const SizedBox(height: 6),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(11, weight: FontWeight.w700, color: selected ? gc.accent : gc.textSecondary)),
          ]),
        ),
      );

  Widget _recipeRow(Recipe r) => _FoodRow(
        leading: FoodPlate(items: _plateOf(r.items), size: 40, photo: r.photo),
        title: r.name,
        detail: '${_kcalOf(r.total)} · ${t.recipeItems(r.items.length)}',
        onTap: () => _openRecipe(r),
      );

  Widget _dishTile(Recipe r) => _FoodRow(
        leading: FoodPlate(items: _plateOf(r.items), size: 46, photo: r.photo),
        title: r.name,
        detail: '${_kcalOf(r.total)} · ${t.dishRow(r.total.protein.round(), r.minutes)}',
        onTap: () => _openRecipe(r),
      );

  Widget _wide(GymColors gc, IconData icon, Tone tone, String label, VoidCallback onTap, {bool on = false}) => Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: Pressable(
            scale: 0.96,
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: 54),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(color: on ? _key(gc) : gc.bgRaised2, borderRadius: BorderRadius.circular(24)),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, size: 21, color: tone.color),
                const SizedBox(width: 9),
                Flexible(child: FitText(label, style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text))),
              ]),
            ),
          ),
        ),
      );

  Widget _askAi() => LineTile(
        icon: PhosphorIconsFill.sparkle,
        color: Tone.yellow.color,
        label: t.mealAiRow,
        onTap: () {
          Navigator.of(context).pop();
          showMealAiSheet(context, _meal, onPick: widget.onPick);
        },
      );

  List<Widget> _short(GymColors gc) {
    final favs = _stars ? fit.favoriteFoodItems : _usual;
    return [
      const SizedBox(height: 14),
      if (_stars && favs.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
          child: Column(children: [
            Icon(PhosphorIconsFill.star, size: 30, color: Tone.yellow.color),
            const SizedBox(height: 10),
            Text(t.favFoodsEmpty,
                textAlign: TextAlign.center,
                style: AppTheme.f(14, weight: FontWeight.w600, color: gc.textSecondary, height: 1.4)),
          ]),
        )
      else
        _grid(favs),
      const SizedBox(height: 14),
      Row(children: [
        _wide(gc, PhosphorIconsFill.star, Tone.yellow, t.favouritesOnly, () {
          HapticFeedback.selectionClick();
          setState(() => _stars = !_stars);
        }, on: _stars),
        const SizedBox(width: 8),
        _wide(gc, PhosphorIconsFill.bookmarkSimple, Tone.orange, t.savedMeals,
            () => showSavedMealsSheet(context, into: _meal)),
      ]),
      if (fit.aiOn) ...[const SizedBox(height: 8), _askAi()],
      const SizedBox(height: 14),
      PrimaryButton(label: t.done, height: 58, onTap: () => Navigator.of(context).pop()),
    ];
  }

  List<Widget> _long(GymColors gc) {
    final q = _query.text.trim();
    final picking = _picking;
    final grouped = _group != null;
    final browsing = q.isNotEmpty || _cat != null || _dishes || grouped;
    final recipes = _cat != null || grouped || (!picking && q.isEmpty) ? const <Recipe>[] : fit.searchRecipes(q);
    final dishes = _cat != null || grouped || (q.isEmpty && !_dishes) ? const <Recipe>[] : fit.searchDishes(q);
    final mine = _dishes && q.isEmpty ? const <FoodItem>[] : fit.searchFoods(q, cat: _cat, group: _group);
    final library = (_dishes && q.isEmpty) || grouped ? const <FoodItem>[] : _library(q);
    final recents = browsing || !picking ? const <FoodItem>[] : fit.recentLibraryFoods;
    final nothing = browsing && recipes.isEmpty && dishes.isEmpty && mine.isEmpty && library.isEmpty;
    final typed = q.isNotEmpty && !grouped;
    final first = typed ? [...mine, ...library].take(_firstFoods).toList() : const <FoodItem>[];
    final more = typed ? [...mine, ...library].skip(_firstFoods).toList() : const <FoodItem>[];
    return [
      const SizedBox(height: 14),
      _Bleed(_cats(gc)),
      if (!browsing && !picking) ...[const SizedBox(height: 14), _grid(_usual)],
      if (first.isNotEmpty) ...[const SizedBox(height: 14), _grid(first)],
      if (picking && fit.aiOn && q.isEmpty && _cat == null && !grouped && !_dishes) ...[
        const SizedBox(height: 14),
        _askAi(),
      ],
      if (recipes.isNotEmpty && !(_dishes && q.isEmpty)) ...[
        _section(gc, t.savedMeals),
        for (final r in recipes) _recipeRow(r),
      ],
      if (_dishes && q.isEmpty)
        for (final (kind, list) in fit.dishesFor(_meal)) ...[
          _section(gc, _dishKindName(kind), trailing: '${list.length}'),
          for (final r in list) _dishTile(r),
        ]
      else if (dishes.isNotEmpty) ...[
        _section(gc, t.readyDishes),
        for (final r in dishes) _dishTile(r),
      ],
      if (mine.isNotEmpty && !typed) ...[
        _section(gc, grouped ? (fit.foodGroupById(_group!)?.name ?? t.myFoods) : t.myFoods,
            trailing: grouped ? '${mine.length}' : null),
        _grid(mine),
      ],
      if (q.isEmpty && _cat == null && !grouped && !_dishes && fit.archivedFoods.isNotEmpty)
        _ArchivedFold(
          count: fit.archivedFoodList.length,
          open: fit.showArchivedFoods,
          onToggle: fit.toggleArchivedFoods,
          child: _boxGrid(fit.archivedFoodList),
        ),
      if (recents.isNotEmpty) ...[_section(gc, t.recentFoods), _grid(recents)],
      if (library.isNotEmpty && !typed) ...[
        _section(gc, _cat == null ? t.foodDatabase : catName(_cat!), trailing: '${library.length}'),
        _grid(library),
      ],
      if (more.isNotEmpty) ...[_section(gc, t.moreFoods, trailing: '${more.length}'), _grid(more)],
      if (nothing)
        Padding(
          padding: const EdgeInsets.only(top: 26),
          child: Column(children: [
            Text(t.searchFoodsNone(q),
                textAlign: TextAlign.center, style: AppTheme.s(14, color: gc.textSecondary, height: 1.45)),
            if (q.isNotEmpty) ...[
              const SizedBox(height: 14),
              PrimaryButton(
                label: t.createFoodNamed(q),
                height: 52,
                onTap: () => _create(q),
              ),
            ],
          ]),
        ),
      const SizedBox(height: 18),
      Row(children: [
        _wide(gc, PhosphorIconsBold.plus, Tone.peach, t.newFood, () => _create(q)),
        if (!picking) ...[
          const SizedBox(width: 8),
          _wide(gc, PhosphorIconsFill.lightning, Tone.gold, t.quickAdd, () {
            Navigator.of(context).pop();
            showQuickAddSheet(context, _meal);
          }),
        ],
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final media = MediaQuery.of(context);
    final back = _all && !_picking;
    final tight = KeyboardSpace.of(context) > 60 && media.size.height < 500;
    final pad = sheetPad(context, bottom: 18);
    Widget side(Widget child) => Padding(padding: EdgeInsets.only(left: pad.left, right: pad.right), child: child);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.92),
        height: _all ? media.size.height * 0.92 : null,
        padding: EdgeInsets.only(top: pad.top, bottom: _focus.hasFocus ? 0 : pad.bottom),
        decoration: sheetDecoration(gc),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          if (tight)
            const SizedBox.shrink()
          else
            side(_picking ? SheetTitle(t.prepAddIngredient) : _MealSwitch(value: _meal, onPick: _pickMeal)),
          SizedBox(height: tight ? 0 : 12),
          side(Row(children: [
            Expanded(
              child: _SearchInput(
                controller: _query,
                focus: _focus,
                hint: t.searchFoodsPrompt,
                onChanged: (_) => setState(() {}),
                onBack: back ? _usualAgain : null,
              ),
            ),
            if (fit.aiOn && !_picking) ...[
              const SizedBox(width: 8),
              _RoundKey(PhosphorIconsBold.camera, label: t.photoAiTitle, color: Tone.peach.color, onTap: () {
                Navigator.of(context).pop();
                showPhotoAiSheet(context, _meal);
              }),
            ],
            if (CommunityApps.canScan && !_picking) ...[
              const SizedBox(width: 8),
              _RoundKey(PhosphorIconsBold.barcode, label: t.scanBarcode, color: Tone.blue.color, onTap: _scan),
            ],
          ])),
          Flexible(
            fit: _all ? FlexFit.tight : FlexFit.loose,
            child: CustomScrollView(
              shrinkWrap: !_all,
              slivers: [
                for (final s in _all ? _long(gc) : _short(gc))
                  if (s is _Bleed)
                    SliverToBoxAdapter(child: s.child)
                  else
                    SliverPadding(
                      padding: EdgeInsets.only(left: pad.left, right: pad.right),
                      sliver: s is SliverLayoutBuilder ? s : SliverToBoxAdapter(child: s),
                    ),
              ],
            ),
          ),
          if (back && !tight && !_focus.hasFocus && _added.values.any((x) => x.isNotEmpty)) ...[
            const SizedBox(height: 12),
            side(PrimaryButton(label: t.done, height: 58, onTap: () => Navigator.of(context).pop())),
          ],
        ]),
      ),
    );
  }
}

class _Bleed extends StatelessWidget {
  const _Bleed(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

class _MealSwitch extends StatelessWidget {
  const _MealSwitch({required this.value, required this.onPick});

  final Meal value;
  final ValueChanged<Meal> onPick;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final meals = [...fit.mealsShown];
    if (!meals.contains(value)) meals.add(value);
    final few = meals.length <= 4;
    Widget chip(Meal m) => Semantics(
          button: true,
          selected: m == value,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onPick(m),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 44,
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(horizontal: few ? 4 : 16),
              decoration: BoxDecoration(
                color: m == value ? gc.ember : gc.ember.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(100),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(mealName(m),
                    maxLines: 1,
                    style: AppTheme.f(14, weight: FontWeight.w800, color: m == value ? gc.onEmber : softInk(gc))),
              ),
            ),
          ),
        );
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(100)),
      child: few
          ? Row(children: [for (final m in meals) Expanded(child: chip(m))])
          : SingleChildScrollView(
              key: const PageStorageKey('h-add-meals'),
              scrollDirection: Axis.horizontal,
              child: Row(children: [for (final m in meals) chip(m)]),
            ),
    );
  }
}

class _QuickFood extends StatelessWidget {
  const _QuickFood({
    required this.food,
    required this.amount,
    required this.count,
    required this.lines,
    required this.onTap,
    required this.onHold,
    required this.onLess,
  });

  final FoodItem food;
  final FoodAmount? amount;
  final int count;
  final int lines;
  final VoidCallback onTap;
  final VoidCallback onHold;
  final VoidCallback onLess;

  static const _name = 13.0;
  static const _note = 12.0;
  static const _line = 1.28;

  static SliverGridDelegate layout(BuildContext context, double width, int lines) {
    final scale = MediaQuery.textScalerOf(context);
    final across = math.max(4, (width / 104).floor());
    final side = (width - 8 * (across - 1)) / across;
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: across,
      crossAxisSpacing: 8,
      mainAxisSpacing: 12,
      mainAxisExtent: side + 8 + scale.scale(_name) * _line * lines + scale.scale(_note) * _line + 3,
    );
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final f = food;
    final portion = amount;
    final kcal = f.macros.kcal * (portion?.servings ?? 1);
    final per = portion == null && f.byWeight ? ' / ${_amount(f.grams, f.liquid)}' : ' ${fit.energyUnit}';
    return Semantics(
      button: true,
      label: '${t.addShort} ${f.name}',
      value: count > 0 ? '$count' : null,
      child: Pressable(
        scale: 0.94,
        onTap: onTap,
        onLongPress: onHold,
        child: Stack(clipBehavior: Clip.none, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: _box(gc),
                alignment: Alignment.center,
                child: LayoutBuilder(
                  builder: (context, box) => FoodSticker(
                      photo: f.photo, name: f.name, size: box.maxWidth * 0.76, tilt: false, shadow: false),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(f.name,
                maxLines: lines,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(_name, weight: FontWeight.w700, color: gc.text, height: _line)),
            const SizedBox(height: 1),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('${f.approx || f.macros.guess ? '≈ ' : ''}${fit.energyOf(kcal)}$per',
                  maxLines: 1,
                  style: AppTheme.f(_note, weight: FontWeight.w600, color: gc.textSecondary, height: _line)),
            ),
          ]),
          if (count > 0)
            PositionedDirectional(
              end: -5,
              top: -5,
              child: Semantics(
                button: true,
                label: t.removeOne,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onLess,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(color: Tone.green.color, borderRadius: BorderRadius.circular(13)),
                    child: Text('$count',
                        style: AppTheme.f(14, weight: FontWeight.w900, color: const Color(0xFF0A0A0A), height: 1.2)),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _SearchInput extends StatelessWidget {
  const _SearchInput(
      {required this.controller, required this.focus, required this.hint, required this.onChanged, this.onBack});

  final TextEditingController controller;
  final FocusNode focus;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(100)),
      child: Row(children: [
        if (onBack case final back?)
          Semantics(
            button: true,
            label: sentenceCase(t.back),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: back,
              child: SizedBox(
                  width: 49, height: 52, child: Icon(PhosphorIconsBold.arrowLeft, size: 18, color: gc.text)),
            ),
          )
        else
          SizedBox(
            width: 49,
            height: 52,
            child: Icon(PhosphorIconsBold.magnifyingGlass, size: 18, color: softInk(gc)),
          ),
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focus,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text),
            cursorColor: gc.accent,
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              hintText: hint,
              hintStyle: AppTheme.f(15.5, weight: FontWeight.w600, color: gc.textSecondary),
            ),
          ),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, v, _) => v.text.isEmpty
              ? const SizedBox(width: 10)
              : Semantics(
                  button: true,
                  label: MaterialLocalizations.of(context).deleteButtonTooltip,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      controller.clear();
                      onChanged('');
                    },
                    child: SizedBox(
                      width: 38,
                      height: 48,
                      child: Icon(PhosphorIconsBold.xCircle, size: 18, color: gc.textTertiary),
                    ),
                  ),
                ),
        ),
      ]),
    );
  }
}

class _FoodRow extends StatelessWidget {
  const _FoodRow({required this.leading, required this.title, required this.detail, required this.onTap});

  final Widget leading;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
        decoration: _box(gc, 24),
        child: Row(children: [
          SizedBox(width: 38, height: 38, child: Center(child: leading)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text)),
              const SizedBox(height: 2),
              Text(detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textSecondary)),
            ]),
          ),
          Icon(PhosphorIconsBold.plus, size: 15, color: gc.accent),
        ]),
      ),
    );
  }
}

Future<bool?> showFoodInfoSheet(BuildContext context, FoodItem food, Meal meal,
        {ValueChanged<FoodEntry>? onPick, bool look = false}) =>
    _sheet<bool>(context, (_) => _FoodInfoSheet(food: food, meal: meal, onPick: onPick, look: look));

class _FoodInfoSheet extends StatelessWidget {
  const _FoodInfoSheet({required this.food, required this.meal, this.onPick, this.look = false});

  final FoodItem food;
  final Meal meal;
  final ValueChanged<FoodEntry>? onPick;
  final bool look;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final f = food;
    final m = f.macros;
    final unit = _unitOf(f.liquid);
    final picking = onPick != null;
    final per100 = f.isLibrary || f.grams == 100;
    final split = [
      (m.protein * 4, gc.protein, t.macroProtein),
      (m.carbs * 4, gc.carbs, t.macroCarbs),
      (m.fat * 9, gc.fat, t.macroFat),
    ];
    final sum = split.fold(0.0, (s, p) => s + p.$1);
    Widget legend((double, Color, String) p) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: p.$2, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(sentenceCase(p.$3),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(11.5, weight: FontWeight.w700, color: gc.textSecondary)),
              ),
            ]),
            const SizedBox(height: 3),
            Text(sum <= 0 ? '—' : '${(p.$1 / sum * 100).round()} %',
                style: AppTheme.f(16, weight: FontWeight.w800, color: gc.text)),
          ]),
        );
    Widget fact(IconData icon, String label, String value) => Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
          decoration: _box(gc, 24),
          child: Row(children: [
            Icon(icon, size: 16, color: gc.textSecondary),
            const SizedBox(width: 10),
            Text(label, style: AppTheme.f(13, weight: FontWeight.w600, color: gc.textSecondary)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(value,
                  textAlign: TextAlign.end,
                  style: AppTheme.f(13.5, weight: FontWeight.w800, color: gc.text)),
            ),
          ]),
        );
    return _sheetFrame(context, [
      _FoodHero(photo: f.photo, name: f.name, favId: f.id),
      const SizedBox(height: 6),
      SheetTitle(f.name,
          about: whyFood(f),
          ask: t.goodAsk,
          subtitle: [
            if (f.cat != null) catName(f.cat!),
            if (per100) t.per100Line(_energy(m.kcal), unit) else if (f.serving.isNotEmpty) f.serving,
          ].join(' · ')),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: _box(gc),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _kicker(gc, t.energySplit.toUpperCase()),
          const SizedBox(height: 12),
          _SplitBar(parts: [for (final p in split) (p.$1, p.$2)]),
          const SizedBox(height: 12),
          Row(children: [for (final p in split) legend(p)]),
        ]),
      ),
      if (f.isLibrary && f.portion != null && f.portionGrams > 0)
        fact(PhosphorIconsBold.forkKnife, t.typicalServing, [
          switch (FoodMeasure.counter(f.id)) {
            final c? => FoodMeasure.pieces(c, 1),
            null => portionName(f.portion!),
          },
          '${fmt((f.portionGrams * 10).round() / 10)} $unit',
          _energy(m.kcal * f.portionGrams / f.grams),
        ].join(' · ')),
      if (f.canCook) fact(PhosphorIconsBold.cookingPot, t.cookedLabel, t.cookedYieldLine(fmt(f.cookedYield))),
      const SizedBox(height: 12),
      _ValueRows(
        per: m,
        title: per100 ? t.per100(unit) : t.perServingShort,
        approx: f.approx || m.guess,
        onEdit: picking
            ? null
            : () {
                Navigator.of(context).pop();
                showFoodEditor(context, food: f.isLibrary ? null : f, from: f.isLibrary ? f : null, meal: meal);
              },
      ),
      if (m.fat >= 1 && m.hasFatTypes) ...[const SizedBox(height: 12), _FatTypesCard(of: m)],
      if (m.protein >= 5 && m.aminoScores.isNotEmpty) ...[const SizedBox(height: 12), _QualityCard(of: m)],
      if (fit.trackerOn(Tracker.vitamins) && _richIn(m).isNotEmpty) ...[const SizedBox(height: 12), _RichInCard(of: m)],
      const SizedBox(height: 18),
      PrimaryButton(
        label: look ? t.done : (picking ? t.prepAddIngredient : t.addToMeal(mealInSentence(meal))),
        onTap: () async {
          if (look) {
            Navigator.of(context).pop();
            return;
          }
          final done = await showLogFoodSheet(context, f, meal, onPick: onPick);
          if (done == true && context.mounted) Navigator.of(context).pop(true);
        },
      ),
      if (!picking && !f.isLibrary && fit.foods.any((x) => x.id == f.id)) ...[
        const SizedBox(height: 6),
        Center(
          child: LinkButton(fit.archivedFoods.contains(f.id) ? t.dishUnarchive : t.dishArchive, onTap: () {
              final on = !fit.archivedFoods.contains(f.id);
              fit.setFoodArchived(f.id, on);
              Navigator.of(context).pop();
              if (on) {
                showNotchToast(context, t.foodArchivedToast,
                    subtitle: f.name,
                    icon: PhosphorIconsFill.archive,
                    accent: gc.textSecondary,
                    action: t.undo,
                    onTap: () => fit.setFoodArchived(f.id, false));
              }
            }, color: gc.textSecondary),
        ),
      ],
    ]);
  }
}

Future<bool?> showLogFoodSheet(BuildContext context, FoodItem food, Meal meal,
        {ValueChanged<FoodEntry>? onPick, FoodEntry? initial}) =>
    _sheet<bool>(context, (_) => _LogFoodSheet(food: food, meal: meal, onPick: onPick, initial: initial));

FoodItem _foodOf(FoodEntry e) =>
    fit.foodById(e.foodId) ??
    FoodItem(
      id: e.foodId,
      name: e.name,
      grams: e.grams,
      liquid: e.liquid,
      cookedYield: e.cooked,
      macros: e.per,
      water: e.water,
    );

class _AmountDial extends StatelessWidget {
  const _AmountDial({
    required this.value,
    required this.unit,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
    this.decimals = false,
    this.liquid,
  });

  final double value;
  final String unit;
  final double min;
  final double max;
  final double step;
  final bool decimals;
  final bool? liquid;
  final ValueChanged<double> onChanged;

  double get _k => liquid != null && fit.isLb ? _ozOf(liquid!) : 1;

  bool get _oz => _k != 1;

  double get _step => !_oz
      ? step
      : step <= 1
          ? 0.1
          : liquid!
              ? 0.5
              : 0.25;

  String get _unit => liquid == null ? unit : _amtUnit(liquid!);

  Future<void> _type(BuildContext context) async {
    final k = _k;
    final v = await askNumber(context, title: t.amountIn(_unit), initial: fmt(_round(value / k)), decimal: true);
    if (v != null && v > 0) onChanged((v * k).clamp(math.max(min, liquid == null ? 0.01 : 0.1), max * 4).toDouble());
  }

  double _round(double v) {
    if (decimals && !_oz) return (v * 100).round() / 100;
    final tenth = (v * 10).round() / 10;
    return _oz || v < 1 || (v - tenth).abs() < 1e-6 ? tenth : v.roundToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final k = _k;
    final dec = decimals || _oz;
    final shown = fmt(_round(value / k));
    final lo = min / k, hi = max / k;
    return Column(children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _type(context),
        child: Ltr(child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            RollingText(shown, style: AppTheme.f(54, weight: FontWeight.w800, color: gc.text, height: 1.05)),
            const SizedBox(width: 8),
            Text(_unit, style: AppTheme.f(19, weight: FontWeight.w700, color: gc.textSecondary)),
            const SizedBox(width: 6),
            Icon(PhosphorIconsBold.pencilSimple, size: 13, color: gc.textTertiary),
          ],
        )),
      ),
      const SizedBox(height: 6),
      RulerPicker(
        value: (value / k).clamp(lo, hi).toDouble(),
        min: lo,
        max: hi,
        step: _step,
        majorEvery: 10,
        height: 72,
        label: (v) => dec ? fmt(_round(v)) : '${v.round()}',
        onChanged: (v) => onChanged(v * k),
      ),
    ]);
  }
}

class _CountDial extends StatelessWidget {
  const _CountDial({required this.food, required this.value, required this.onChanged});

  final LibraryFood food;
  final double value;
  final ValueChanged<double> onChanged;

  Future<void> _type(BuildContext context) async {
    final v = await askNumber(context,
        title: t.amountIn(food.many), initial: fmt((value * 100).round() / 100), decimal: true);
    if (v != null && v > 0) onChanged(v.clamp(0.01, FoodMeasure.pickMax(food.portionGrams) * 4).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final step = FoodMeasure.pickStep(food.portionGrams);
    final top = FoodMeasure.pickMax(food.portionGrams);
    return Column(children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _type(context),
        child: Ltr(child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            RollingText(FoodMeasure.number(value),
                style: AppTheme.f(54, weight: FontWeight.w800, color: gc.text, height: 1.05)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(value <= 1 ? food.one : food.many,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(19, weight: FontWeight.w700, color: gc.textSecondary)),
            ),
            const SizedBox(width: 6),
            Icon(PhosphorIconsBold.pencilSimple, size: 13, color: gc.textTertiary),
          ],
        )),
      ),
      const SizedBox(height: 6),
      RulerPicker(
        value: value.clamp(0, top).toDouble(),
        min: 0,
        max: top,
        step: step,
        majorEvery: step < 1 ? (2 / step).round() : 5,
        height: 72,
        label: (v) => '${v.round()}',
        onChanged: onChanged,
      ),
    ]);
  }
}

class _ExactRow extends StatelessWidget {
  const _ExactRow({required this.on, required this.onTap});

  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      button: true,
      toggled: on,
      child: Pressable(
        scale: 0.98,
        onTap: onTap,
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: _box(gc, 24),
          child: Row(children: [
            Icon(PhosphorIconsRegular.scales, size: 18, color: on ? gc.text : gc.textSecondary),
            const SizedBox(width: 12),
            Expanded(child: Text(t.exactGrams, style: AppTheme.f(14, weight: FontWeight.w600, color: gc.text))),
            TinySwitch(on: on),
          ]),
        ),
      ),
    );
  }
}

class _LeftAfter extends StatelessWidget {
  const _LeftAfter({required this.adding, this.replacing});

  final Macros adding;
  final Macros? replacing;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final left = fit.leftAfter(adding, replacing: replacing ?? Macros.zero);
    final kcal = fit.energyOf(left.kcal);
    final over = kcal < 0;
    final protein = fit.trackerOn(Tracker.protein) && left.protein > 0.5 ? left.protein : null;
    final text = over
        ? t.leftAfterOver(_energy(-left.kcal))
        : protein == null
            ? t.leftAfterKcal(_energy(left.kcal))
            : t.leftAfterBoth(_energy(left.kcal), '${protein.round()}');
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(over ? PhosphorIconsBold.warningCircle : PhosphorIconsBold.hourglassMedium,
            size: 12, color: over ? gc.warn : gc.textTertiary),
        const SizedBox(width: 5),
        Flexible(
          child: Text(text,
              textAlign: TextAlign.center,
              style: AppTheme.f(11.5, weight: FontWeight.w600, color: over ? gc.warn : gc.textTertiary)),
        ),
      ]),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.selected, required this.onTap, this.icon});

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      scale: 0.94,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? gc.accentSoft : gc.bgRaised2,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: selected ? gc.accent.withValues(alpha: 0.7) : Colors.transparent),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: gc.accent),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(12.5, weight: FontWeight.w700, color: selected || icon != null ? gc.accent : gc.textSecondary)),
          ),
        ]),
      ),
    );
  }
}

class _ValueRows extends StatelessWidget {
  const _ValueRows({required this.per, required this.title, this.onEdit, this.approx = false});

  final Macros per;
  final String title;
  final VoidCallback? onEdit;
  final bool approx;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    Widget row(String label, String value, Color dot) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.textSecondary))),
            Text(value, style: AppTheme.f(14, weight: FontWeight.w800, color: gc.text)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: _box(gc),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: _kicker(gc, title.toUpperCase())),
          if (approx) ...[
            Icon(PhosphorIconsBold.approximateEquals, size: 12, color: gc.warn),
            const SizedBox(width: 4),
            Text(t.approxValues, style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.warn)),
            const SizedBox(width: 10),
          ],
          if (onEdit != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onEdit,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Icon(PhosphorIconsBold.pencilSimple, size: 13, color: gc.accent),
                  const SizedBox(width: 5),
                  Text(t.editValues, style: AppTheme.f(12, weight: FontWeight.w800, color: gc.accent)),
                ]),
              ),
            ),
        ]),
        if (onEdit == null) const SizedBox(height: 4),
        row(sentenceCase(t.kcalLabel), _kcalOf(per), gc.text),
        row(sentenceCase(t.macroProtein), '${_g(per.protein)} g', gc.protein),
        row(sentenceCase(t.macroCarbs), '${_g(per.carbs)} g', gc.carbs),
        row(sentenceCase(t.macroFat), '${_g(per.fat)} g', gc.fat),
        if (per.fiber > 0) row(t.fiberLabel, '${_g(per.fiber)} g', gc.sage),
        if (per.sugar > 0) row(t.sugarLabel, '${_g(per.sugar)} g', gc.warn),
        if (per.sodium > 0) row(t.sodiumLabel, '${per.sodium.round()} mg', gc.info),
        if (per.chol > 0) row(t.cholesterolLabel, '${per.chol.round()} mg', gc.textSecondary),
        if (per.iron > 0) row(t.ironLabel, '${fmt((per.iron * 10).round() / 10)} mg', gc.danger),
        if (per.potassium > 0) row(t.potassiumLabel, '${per.potassium.round()} mg', gc.sage),
      ]),
    );
  }
}

class _FoodHero extends StatelessWidget {
  const _FoodHero({required this.photo, required this.name, this.size = 132, this.favId, this.onInfo});

  final String photo;
  final String name;
  final double size;
  final String? favId;
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return SizedBox(
      height: size + 20,
      child: Stack(alignment: Alignment.center, children: [
        Container(
          width: size * 1.7,
          height: size * 1.25,
          decoration: BoxDecoration(
            gradient: RadialGradient(colors: [gc.accent.withValues(alpha: 0.16), gc.accent.withValues(alpha: 0)]),
          ),
        ),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.82, end: 1),
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutBack,
          builder: (context, s, child) => Transform.scale(scale: s, child: child),
          child: FoodSticker(photo: photo, name: name, size: size),
        ),
        if (onInfo case final info?)
          PositionedDirectional(
            top: 0,
            start: 0,
            child: RoundAction(
              label: t.foodDetails,
              size: 42,
              onTap: info,
              child: Icon(PhosphorIconsBold.info, size: 19, color: gc.textSecondary),
            ),
          ),
        if (favId != null && favId!.isNotEmpty)
          Positioned(
            top: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: fit,
              builder: (context, _) {
                final on = fit.isFavoriteFood(favId!);
                return RoundAction(
                  label: t.favouritesOnly,
                  size: 42,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    fit.toggleFavoriteFood(favId!);
                  },
                  child: Icon(on ? PhosphorIconsFill.star : PhosphorIconsRegular.star,
                      size: 19, color: on ? gc.accent : gc.textSecondary),
                );
              },
            ),
          ),
      ]),
    );
  }
}

class _LogFoodSheet extends StatefulWidget {
  const _LogFoodSheet({required this.food, required this.meal, this.onPick, this.initial});

  final ValueChanged<FoodEntry>? onPick;
  final FoodEntry? initial;

  final FoodItem food;
  final Meal meal;

  @override
  State<_LogFoodSheet> createState() => _LogFoodSheetState();
}

List<double> _gramSteps(FoodItem f) => switch (f.cat) {
      FoodCat.spice => [1, 2, 5],
      FoodCat.oil || FoodCat.sauce => [5, 10, 15],
      FoodCat.nut => [15, 30, 50],
      FoodCat.grain || FoodCat.legume => [40, 60, 80],
      FoodCat.meat || FoodCat.fish => [100, 150, 200],
      _ when f.liquid => [200, 330, 500],
      _ => [50, 100, 200],
    };

bool _fineGrams(FoodItem f) => f.cat == FoodCat.spice || f.cat == FoodCat.oil || f.cat == FoodCat.sauce;

class _LogFoodSheetState extends State<_LogFoodSheet> {
  late Meal _meal = widget.meal;
  late final FoodItem _food = widget.food;
  late bool _cooked = widget.initial != null
      ? widget.initial!.cooked > 0 && _food.canCook
      : _food.canCook && (_food.cat == FoodCat.grain || _food.cat == FoodCat.legume);
  late bool _exact = _food.byWeight && !_food.liquid && fit.exactGrams(_food.id);
  late final LibraryFood? _pieces = _food.byWeight && !_food.canCook ? FoodMeasure.counter(_food.id) : null;
  late double _grams = _initialGrams;
  late double _count = widget.initial?.servings ?? 1;
  late final String _why = whyFood(_food);

  LibraryFood? get _counter => _exact ? null : _pieces;

  bool get _fine => _exact || _fineGrams(_food);

  double get _most => _fineGrams(_food) ? 200 : _food.liquid ? 2000 : 1000;

  double _round(double grams) => _fine ? grams.roundToDouble() : (grams / 5).round() * 5.0;

  void _setExact() {
    HapticFeedback.selectionClick();
    fit.setExactGrams(_food.id, !_exact);
    setState(() {
      _exact = !_exact;
      if (_counter case final c?) {
        final step = FoodMeasure.pickStep(c.portionGrams);
        _grams = math.max(step, (_grams / c.portionGrams / step).round() * step) * c.portionGrams;
      } else {
        _grams = _round(_grams);
      }
    });
  }

  double get _initialGrams {
    final f = _food;
    if (!f.byWeight) return 0;
    final e = widget.initial;
    if (_pieces case final c?) {
      return e != null
          ? e.totalGrams
          : _exact
              ? c.portionGrams.roundToDouble()
              : c.portionGrams;
    }
    final spoon = !_exact && f.isLibrary && f.portionGrams > 0 && FoodMeasure.spoonsOf(f.portion, f.portionGrams) != null;
    if (e != null) return _cooked ? e.shownGrams : e.totalGrams;
    if (f.isLibrary) {
      if (!_cooked && f.portion != null && f.portionGrams > 0) return spoon ? f.portionGrams : f.portionGrams.roundToDouble();
      final usual = _cooked ? 150.0 : _gramSteps(f)[1];
      return _exact ? usual : _snapAmt(usual, f.liquid);
    }
    return f.grams;
  }

  (double, double)? _swapped;

  void _setCooked(bool on) {
    if (on == _cooked) return;
    final back = _swapped;
    final to = back != null && back.$2 == _grams
        ? back.$1
        : _round(on ? _grams * _food.cookedYield : _grams / _food.cookedYield);
    setState(() {
      _swapped = (_grams, to);
      _grams = to;
      _cooked = on;
    });
  }

  double get _rawGrams => _cooked ? _grams / _food.cookedYield : _grams;

  double get _servings => _food.byWeight ? _rawGrams / _food.grams : _count;

  List<(String, double)> get _presets {
    final f = _food;
    final out = <(String, double)>[];
    if (_counter case final c?) {
      return [for (final n in FoodMeasure.picks(c.portionGrams)) (FoodMeasure.pieces(c, n), n * c.portionGrams)];
    }
    if (_exact) {
      final each = f.portionGrams.roundToDouble();
      final steps = _cooked
          ? const [100.0, 150.0, 200.0, 250.0, 300.0]
          : each > 0
              ? [each, each * 2, each * 3]
              : _gramSteps(f);
      return [for (final g in steps) ('${g.round()} g', g)];
    }
    if (_cooked) {
      return [
        for (final g in [100.0, 150.0, 200.0, 250.0, 300.0]) (_amount(_snapAmt(g, f.liquid), f.liquid), _snapAmt(g, f.liquid)),
      ];
    }
    final spoons = f.portionGrams > 0 ? FoodMeasure.spoonsOf(f.portion, f.portionGrams) : null;
    final lib = f.isLibrary ? FoodLibrary.byId(f.id) : null;
    if (spoons != null && lib != null) {
      return [
        for (final g in spoons)
          if (FoodMeasure.spoons(lib, g) case final label?) (label, g),
      ];
    }
    if (f.isLibrary && f.portion != null && f.portionGrams > 0) {
      for (final n in [1, 2]) {
        out.add(('${portionName(f.portion!, n)} · ${_amount(f.portionGrams * n, f.liquid)}', (f.portionGrams * n).roundToDouble()));
      }
    } else if (!f.isLibrary && f.grams > 0) {
      out.add(('${f.serving.isEmpty ? t.servingsLabel : f.serving} · ${_amount(f.grams, f.liquid)}', f.grams));
    }
    for (final raw in _gramSteps(f)) {
      final g = _fineGrams(f) ? raw : _snapAmt(raw, f.liquid);
      if (out.every((o) => o.$2 != g)) out.add((_amount(g, f.liquid), g));
    }
    return out;
  }

  double? get _fill {
    if (widget.onPick != null) return null;
    final raw = fit.fillGrams(_food, replacing: widget.initial?.total ?? Macros.zero);
    if (raw == null) return null;
    if (_counter case final c?) {
      final step = FoodMeasure.pickStep(c.portionGrams);
      final n = (raw / c.portionGrams / step).floor() * step;
      return n >= step && n <= FoodMeasure.pickMax(c.portionGrams) ? n * c.portionGrams : null;
    }
    final shown = _cooked ? raw * _food.cookedYield : raw;
    final g = _fine ? shown.floorToDouble() : math.max(5.0, (shown / 5).floor() * 5.0);
    return g > _most ? null : g;
  }

  void _editValues() {
    Navigator.of(context).pop();
    showFoodEditor(context, food: _food.isLibrary ? null : _food, from: _food.isLibrary ? _food : null, meal: _meal);
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final food = _food;
    final unit = _unitOf(food.liquid);
    final total = food.macros * _servings;
    final picking = widget.onPick != null;
    final per100 = food.byWeight ? food.macros * (100 / food.grams) : food.macros;
    final shownPer = _cooked ? per100 * (1 / food.cookedYield) : per100;
    final perTitle = _cooked ? '${t.per100(unit)} · ${t.cookedLabel.toLowerCase()}' : t.per100(unit);
    return _sheetFrame(context, [
      _FoodHero(
        photo: food.photo,
        name: food.name,
        favId: food.id,
        onInfo: () => showFoodInfoSheet(context, food, _meal, onPick: widget.onPick, look: true),
      ),
      const SizedBox(height: 6),
      SheetTitle(food.name,
          about: _why,
          ask: t.goodAsk,
          subtitle: food.isLibrary
              ? '${t.per100Line(_energy(shownPer.kcal), unit)}${_cooked ? ' · ${t.cookedLabel.toLowerCase()}' : ''}'
              : (food.serving.isEmpty ? null : food.serving)),
      const SizedBox(height: 16),
      if (food.canCook) ...[
        Center(
          child: SegToggle([
            SegOption(t.rawLabel, !_cooked, () => _setCooked(false)),
            SegOption(t.cookedLabel, _cooked, () => _setCooked(true)),
          ]),
        ),
        const SizedBox(height: 4),
        Text(
          _cooked ? t.cookedHint(fmt(food.cookedYield)) : t.rawHint,
          textAlign: TextAlign.center,
          style: AppTheme.s(11.5, color: gc.textTertiary),
        ),
        const SizedBox(height: 8),
      ],
      if (_counter case final c?)
        _CountDial(
          food: c,
          value: _grams / c.portionGrams,
          onChanged: (n) => setState(() => _grams = n * c.portionGrams),
        )
      else if (food.byWeight)
        _AmountDial(
          value: _grams,
          unit: unit,
          liquid: _exact ? null : food.liquid,
          min: 0,
          max: _most,
          step: _fine ? 1 : food.liquid ? 10 : 5,
          onChanged: (v) => setState(() => _grams = v),
        )
      else
        _AmountDial(
          value: _count,
          unit: t.servingsUnit,
          min: 0,
          max: 10,
          step: 0.5,
          decimals: true,
          onChanged: (v) => setState(() => _count = v),
        ),
      if (food.byWeight) ...[
        const SizedBox(height: 10),
        SingleChildScrollView(
          key: const PageStorageKey('h-food-1160'),
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            if (_fill case final fill?) ...[
              _QuickChip(
                label: t.fillDay(switch (_counter) {
                  final c? => FoodMeasure.pieces(c, fill / c.portionGrams),
                  null => _exact ? '${fill.round()} g' : _amount(fill, food.liquid),
                }),
                icon: PhosphorIconsBold.target,
                selected: (fill - _grams).abs() < 0.5,
                onTap: () => setState(() => _grams = fill),
              ),
              const SizedBox(width: 7),
            ],
            for (final p in _presets) ...[
              _QuickChip(label: p.$1, selected: (p.$2 - _grams).abs() < 0.5, onTap: () => setState(() => _grams = p.$2)),
              const SizedBox(width: 7),
            ],
          ]),
        ),
        if (!food.liquid) ...[
          const SizedBox(height: 10),
          _ExactRow(on: _exact, onTap: _setExact),
        ],
      ],
      const SizedBox(height: 16),
      _macroSummary(context, total),
      if (!picking && fit.trackerOn(Tracker.calories)) _LeftAfter(adding: total, replacing: widget.initial?.total),
      const SizedBox(height: 12),
      _ValueRows(
        per: shownPer,
        title: food.byWeight ? perTitle : t.perServingShort,
        approx: food.approx || food.macros.guess,
        onEdit: picking ? null : _editValues,
      ),
      if (!picking) ...[
        const SizedBox(height: 14),
        _MealPicker(value: _meal, onPick: (m) => setState(() => _meal = m)),
      ],
      const SizedBox(height: 18),
      PrimaryButton(
        label: widget.initial != null
            ? t.save
            : picking
                ? t.prepAddIngredient
                : t.logAmount(_kcalOf(total)),
        onTap: () {
          if (_servings <= 0) {
            HapticFeedback.heavyImpact();
            return;
          }
          final pick = widget.onPick;
          if (pick != null) {
            pick(fit.entryFor(food, servings: _servings, meal: _meal, cooked: _cooked));
            Navigator.of(context).pop(true);
            return;
          }
          final e = fit.logFood(food, servings: _servings, meal: _meal, cooked: _cooked);
          Navigator.of(context).pop(true);
          _loggedToast(context, e);
        },
      ),
      if (!picking && !food.isLibrary) ...[
        const SizedBox(height: 8),
        Center(
          child: LinkButton(t.editFood, onTap: () {
              Navigator.of(context).pop();
              showFoodEditor(context, food: food);
            }, color: gc.textSecondary),
        ),
      ],
    ]);
  }
}

Future<void> showEntrySheet(BuildContext context, FoodEntry entry) =>
    _sheet<void>(context, (_) => _EntrySheet(entry: entry));

class _EntrySheet extends StatefulWidget {
  const _EntrySheet({required this.entry});

  final FoodEntry entry;

  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  late double _servings = widget.entry.servings;
  late Meal _meal = widget.entry.meal;
  late DateTime _day = dayOf(widget.entry.at);

  String _dayName(DateTime d) {
    final today = todayDate();
    if (d == today) return t.nutritionToday;
    if (d == shiftDays(today, -1)) return t.nutritionYesterday;
    return t.longDate(d);
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(now.year - 5),
      lastDate: shiftDays(todayDate(), NutritionState.kNutritionDaysAhead),
    );
    if (picked != null && mounted) setState(() => _day = DateTime(picked.year, picked.month, picked.day));
  }

  FoodEntry get _live {
    for (final e in fit.foodLog) {
      if (e.id == widget.entry.id) return e;
    }
    return widget.entry;
  }

  double get _scale => _live.cooked > 0 ? _live.cooked : 1;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final e = _live;
    final name = e.name.isEmpty ? t.quickAdd : e.name;
    final unit = _unitOf(e.liquid);
    final exact = !e.liquid && fit.exactGrams(e.foodId);
    final guessed = e.per.guess && (fit.foodById(e.foodId)?.macros.guess ?? true);
    return _sheetFrame(context, [
      if (e.foodId.isNotEmpty)
        _FoodHero(
          photo: fit.photoForEntry(e),
          name: e.name,
          size: 112,
          favId: fit.foodById(e.foodId) == null ? null : e.foodId,
        )
      else
        Center(
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(color: gc.warn.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(26)),
            child: Icon(PhosphorIconsFill.lightning, size: 30, color: gc.warn),
          ),
        ),
      const SizedBox(height: 6),
      SheetTitle(name, subtitle: e.cooked > 0 ? t.cookedLabel : null),
      const SizedBox(height: 14),
      if (e.grams > 0)
        _AmountDial(
          value: _servings * e.grams * _scale,
          unit: unit,
          liquid: exact ? null : e.liquid,
          min: 0,
          max: e.liquid ? 2000 : 1000,
          step: exact ? 1 : e.liquid ? 10 : 5,
          onChanged: (v) => setState(() => _servings = v / _scale / e.grams),
        )
      else
        _AmountDial(
          value: _servings,
          unit: t.servingsUnit,
          min: 0,
          max: 10,
          step: 0.5,
          decimals: true,
          onChanged: (v) => setState(() => _servings = v),
        ),
      const SizedBox(height: 14),
      _macroSummary(context, fit.perAfter(e, _servings) * _servings),
      const SizedBox(height: 12),
      _ValueRows(
        per: (e.grams > 0 ? e.per * (100 / e.grams) : e.per).asGuess(guessed),
        title: e.grams > 0 ? t.per100(unit) : t.perServingShort,
        approx: guessed,
        onEdit: () => showEntryValuesSheet(context, e),
      ),
      const SizedBox(height: 14),
      _MealPicker(value: _meal, onPick: (m) => setState(() => _meal = m)),
      const SizedBox(height: 10),
      ToolRow(
        label: t.entryDay,
        control: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _pickDay,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(_dayName(_day), style: AppTheme.f(14, weight: FontWeight.w800, color: gc.accent)),
            const SizedBox(width: 6),
            Icon(PhosphorIconsBold.calendarBlank, size: 15, color: gc.accent),
          ]),
        ),
      ),
      const SizedBox(height: 18),
      PrimaryButton(
        label: t.save,
        onTap: () {
          if (_servings <= 0) {
            HapticFeedback.heavyImpact();
            return;
          }
          final was = dayOf(e.at);
          fit.updateEntry(e.id, servings: _servings, meal: _meal);
          if (_day != was) fit.moveEntryToDay(e.id, _day);
          Navigator.of(context).pop();
          if (_day != was) {
            showNotchToast(
              context,
              t.movedToDay,
              subtitle: _dayName(_day),
              icon: PhosphorIconsFill.calendarCheck,
              accent: gc.accent,
              action: t.undo,
              onTap: () => fit.moveEntryToDay(e.id, was),
            );
          }
        },
      ),
      const SizedBox(height: 8),
      Wrap(alignment: WrapAlignment.center, children: [
        LinkButton(t.repeatEntry, onTap: () {
            final copy = fit.repeatEntry(e.copyWith(servings: _servings));
            Navigator.of(context).pop();
            if (copy != null) _loggedToast(context, copy);
          }, color: gc.textSecondary),
        if (e.foodId.isEmpty && e.name.trim().isNotEmpty)
          LinkButton(t.saveToMyFoods, onTap: () {
              final food = fit.promoteEntry(e.id);
              Navigator.of(context).pop();
              if (food == null) return;
              HapticFeedback.lightImpact();
              showNotchToast(context, t.savedToMyFoods,
                  subtitle: food.name, icon: PhosphorIconsFill.bookmarkSimple, accent: gc.sage);
            }, color: gc.textSecondary),
        LinkButton(t.delete, onTap: () {
            final gone = fit.removeEntry(e.id);
            Navigator.of(context).pop();
            if (gone == null) return;
            showNotchToast(
              context,
              t.entryRemoved,
              subtitle: name,
              icon: PhosphorIconsRegular.trash,
              accent: gc.danger,
              action: t.undo,
              onTap: () => fit.restoreEntry(gone),
            );
          }, color: gc.danger),
      ]),
    ]);
  }
}

Future<void> showEntryValuesSheet(BuildContext context, FoodEntry entry) =>
    _sheet<void>(context, (_) => _EntryValuesSheet(entry: entry));

class _EntryValuesSheet extends StatefulWidget {
  const _EntryValuesSheet({required this.entry});

  final FoodEntry entry;

  @override
  State<_EntryValuesSheet> createState() => _EntryValuesSheetState();
}

class _EntryValuesSheetState extends State<_EntryValuesSheet> {
  late final double _k = widget.entry.grams > 0 ? 100 / widget.entry.grams : 1;
  late final _shown = widget.entry.per * _k;
  late final _name = TextEditingController(text: widget.entry.name);
  final _kept = _Kept();
  late final _kcal = _kept.energy(_shown.kcal);
  late final _p = _kept.field(_shown.protein);
  late final _c = _kept.field(_shown.carbs);
  late final _f = _kept.field(_shown.fat);

  @override
  void dispose() {
    for (final c in [_name, _kcal, _p, _c, _f]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final old = e.per;
    return _sheetFrame(context, [
      SheetTitle(t.editValues, subtitle: e.grams > 0 ? t.per100(_unitOf(e.liquid)) : t.perServingShort),
      const SizedBox(height: 16),
      _TextInput(controller: _name, hint: t.foodNameHint, label: t.nameLabel),
      const SizedBox(height: 10),
      _MacroInputs(kcal: _kcal, protein: _p, carbs: _c, fat: _f),
      const SizedBox(height: 10),
      Text(t.editValuesHint, textAlign: TextAlign.center, style: AppTheme.s(11.5, color: context.gc.textTertiary, height: 1.4)),
      const SizedBox(height: 18),
      PrimaryButton(
        label: t.save,
        onTap: () {
          final m = _macrosOf(_kcal, _p, _c, _f, read: _kept.read) * (1 / _k);
          final untouched = [_kcal, _p, _c, _f].every(_kept.same);
          final next = untouched && !old.isEmpty ? old : Macros(
            kcal: _kept.same(_kcal) && old.kcal > 0 ? old.kcal : m.kcal,
            protein: _kept.same(_p) ? old.protein : m.protein,
            carbs: _kept.same(_c) ? old.carbs : m.carbs,
            fat: _kept.same(_f) ? old.fat : m.fat,
            fiber: old.fiber,
            sugar: old.sugar,
            sodium: old.sodium,
            chol: old.chol,
            iron: old.iron,
            potassium: old.potassium,
            animal: old.protein <= 0 ? 0 : old.animal / old.protein * m.protein,
            sat: old.sat,
            trans: old.trans,
            mono: old.mono,
            poly: old.poly,
            aminoProtein: old.protein <= 0 ? 0 : old.aminoProtein / old.protein * m.protein,
            amino: old.protein <= 0 ? const [] : [for (final a in old.amino) a / old.protein * m.protein],
            micro: old.micro,
            microGaps: old.microGaps,
          );
          if (next.isEmpty) {
            HapticFeedback.heavyImpact();
            return;
          }
          fit.editEntryValues(e.id, name: _name.text, per: next);
          Navigator.of(context).pop();
        },
      ),
    ]);
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField(
      {required this.label, required this.controller, required this.color, this.suffix = 'g'});

  final String label;
  final TextEditingController controller;
  final Color color;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: _box(gc, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FitText(label, style: AppTheme.f(9.5, weight: FontWeight.w700, color: color, letterSpacing: 0.9)),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
              style: AppTheme.f(19, weight: FontWeight.w800, color: gc.text),
              cursorColor: color,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: '0',
                hintStyle: AppTheme.f(19, weight: FontWeight.w800, color: gc.textTertiary),
                contentPadding: const EdgeInsets.only(top: 4),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(suffix, style: AppTheme.f(11, weight: FontWeight.w700, color: gc.textSecondary)),
          ),
        ]),
      ]),
    );
  }
}

double _read(TextEditingController c) {
  var text = c.text.trim();
  final dot = text.lastIndexOf('.'), comma = text.lastIndexOf(',');
  if (dot >= 0 && comma >= 0) text = text.replaceAll(dot > comma ? ',' : '.', '');
  if (RegExp(r'^[1-9]\d{0,2}(,\d{3})+$').hasMatch(text)) text = text.replaceAll(',', '');
  return double.tryParse(text.replaceAll(',', '.')) ?? 0;
}

String _seed(double v) => v <= 0 ? '' : fmt((v * 10).round() / 10);

double _round6(double v) => (v * 1e6).round() / 1e6;

class _Kept {
  final _values = <TextEditingController, (String, double)>{};

  TextEditingController field(double v) {
    final c = TextEditingController();
    put(c, v);
    return c;
  }

  TextEditingController energy(double kcal) {
    final c = TextEditingController();
    putEnergy(c, kcal);
    return c;
  }

  void put(TextEditingController c, double v, [String? text]) {
    c.text = text ?? _seed(v);
    _values[c] = (c.text, v);
  }

  void putEnergy(TextEditingController c, double kcal) =>
      put(c, fit.useKj ? kcal * 4.184 : kcal, _seed(fit.energyOf(kcal).toDouble()));

  bool same(TextEditingController c) => _values[c]?.$1 == c.text;

  double read(TextEditingController c) => same(c) ? _values[c]!.$2 : _read(c);
}

class _MacroInputs extends StatelessWidget {
  const _MacroInputs({required this.kcal, required this.protein, required this.carbs, required this.fat});

  final TextEditingController kcal, protein, carbs, fat;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Column(children: [
      Row(children: [
        Expanded(
          child: _NumberField(
              label: fit.energyUnit.toUpperCase(), controller: kcal, color: gc.text, suffix: fit.energyUnit),
        ),
        const SizedBox(width: 8),
        Expanded(child: _NumberField(label: t.macroProtein, controller: protein, color: gc.protein)),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: _NumberField(label: t.macroCarbs, controller: carbs, color: gc.carbs)),
        const SizedBox(width: 8),
        Expanded(child: _NumberField(label: t.macroFat, controller: fat, color: gc.fat)),
      ]),
      ListenableBuilder(
        listenable: Listenable.merge([kcal, protein, carbs, fat]),
        builder: (context, _) {
          final est = fit.energyOf(_read(protein) * 4 + _read(carbs) * 4 + _read(fat) * 9);
          final typed = _read(kcal);
          final off = est > 0 && (typed <= 0 || ((est - typed).abs() > 40 && (est - typed).abs() / est > 0.25));
          return AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: !off
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(children: [
                      Icon(PhosphorIconsBold.calculator, size: 14, color: typed > 0 ? gc.warn : gc.textTertiary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(t.kcalFromMacros('$est ${fit.energyUnit}'),
                            style: AppTheme.f(12, weight: FontWeight.w600, color: typed > 0 ? gc.warn : gc.textSecondary)),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          kcal.text = '$est';
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: Text(t.useValue, style: AppTheme.f(12.5, weight: FontWeight.w800, color: gc.accent)),
                        ),
                      ),
                    ]),
                  ),
          );
        },
      ),
    ]);
  }
}

Macros _macrosOf(
  TextEditingController k,
  TextEditingController p,
  TextEditingController c,
  TextEditingController f, {
  TextEditingController? fiber,
  TextEditingController? sugar,
  TextEditingController? sodium,
  TextEditingController? chol,
  TextEditingController? sat,
  TextEditingController? trans,
  TextEditingController? mono,
  TextEditingController? poly,
  TextEditingController? iron,
  TextEditingController? potassium,
  double Function(TextEditingController c) read = _read,
}) {
  final protein = read(p), carbs = read(c), fat = read(f);
  var kcal = fit.kcalFromShown(read(k));
  if (kcal <= 0) kcal = protein * 4 + carbs * 4 + fat * 9;
  return Macros(
    kcal: kcal,
    protein: protein,
    carbs: carbs,
    fat: fat,
    fiber: fiber == null ? 0 : read(fiber),
    sugar: sugar == null ? 0 : read(sugar),
    sodium: sodium == null ? 0 : read(sodium),
    chol: chol == null ? 0 : read(chol),
    sat: sat == null ? 0 : read(sat),
    trans: trans == null ? 0 : read(trans),
    mono: mono == null ? 0 : read(mono),
    poly: poly == null ? 0 : read(poly),
    iron: iron == null ? 0 : read(iron),
    potassium: potassium == null ? 0 : read(potassium),
  );
}

double? _amountRatio(Macros from, double fromGrams, Macros to, double grams) {
  if (from.kcal > 0 && to.kcal > 0) return to.kcal / from.kcal;
  if (fromGrams > 0 && grams > 0) return grams / fromGrams;
  return grams == fromGrams ? 1 : null;
}

Macros _microsFrom(Macros to, Macros? from, double fromGrams, double grams) {
  if (from == null || !from.hasMicros) return to.withMicro(const []);
  final k = _amountRatio(from, fromGrams, to, grams);
  return k == null ? to.withMicro(const []) : to.withMicro([for (final v in from.micro) v * k], gaps: from.microGaps);
}

Future<void> showQuickAddSheet(BuildContext context, Meal meal, {AiFoodPick? pick}) =>
    _sheet<void>(context, (_) => _QuickAddSheet(meal: meal, pick: pick));

Future<void> showScannerInfo(BuildContext context) => _sheet<void>(context, (sheet) {
      final gc = sheet.gc;
      return _sheetFrame(sheet, [
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: gc.bgRaised2, shape: BoxShape.circle),
            child: Icon(PhosphorIconsRegular.barcode, size: 30, color: gc.text),
          ),
        ),
        const SizedBox(height: 14),
        SheetTitle(t.scannerTitle, subtitle: t.scannerKicker),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: _box(gc, 24),
          child: Column(children: [
            for (final (i, (icon, text)) in [
              (PhosphorIconsRegular.barcode, t.scannerBody),
              (PhosphorIconsRegular.globeSimple, t.scannerBody2),
            ].indexed) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: gc.border.withValues(alpha: 0.6)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(children: [
                  Icon(icon, size: 18, color: gc.textSecondary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(text, style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.text, height: 1.35)),
                  ),
                ]),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          label: t.scannerGet,
          onTap: () async {
            Navigator.of(sheet).pop();
            await launchUrl(Uri.parse(CommunityApps.scannerPage), mode: LaunchMode.externalApplication);
          },
        ),
        const SizedBox(height: 10),
        GhostButton(label: t.todayNotNow, icon: PhosphorIconsRegular.x, onTap: () => Navigator.of(sheet).pop()),
      ]);
    });

class _QuickAddSheet extends StatefulWidget {
  const _QuickAddSheet({required this.meal, this.pick});

  final Meal meal;
  final AiFoodPick? pick;

  @override
  State<_QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<_QuickAddSheet> {
  final _name = TextEditingController();
  final _kept = _Kept();
  final _kcal = TextEditingController();
  final _p = TextEditingController();
  final _c = TextEditingController();
  final _f = TextEditingController();
  final _amount = TextEditingController();
  late Meal _meal = widget.meal;
  bool _per100 = false;
  late final Macros? _ai = widget.pick == null ? null : aiFoodValues(widget.pick!.food);

  @override
  void initState() {
    super.initState();
    final f = widget.pick?.food;
    if (f == null) return;
    _name.text = f.name;
    final g = f.grams;
    _per100 = f.per100 || g == null;
    _kept.putEnergy(_kcal, f.kcal ?? 0);
    for (final (c, v) in [(_p, f.protein), (_c, f.carbs), (_f, f.fat)]) {
      _kept.put(c, v ?? 0);
    }
    if (_per100 && g != null && g > 0) _kept.put(_amount, g / (fit.isLb ? _ozOf(false) : 1));
  }

  @override
  void dispose() {
    for (final c in [_name, _kcal, _p, _c, _f, _amount]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setPer100(bool on) {
    if (on == _per100) return;
    HapticFeedback.selectionClick();
    setState(() => _per100 = on);
  }

  @override
  Widget build(BuildContext context) {
    return _sheetFrame(context, [
      SheetTitle(t.quickAdd, subtitle: t.quickAddHint),
      const SizedBox(height: 18),
      _TextInput(controller: _name, hint: t.quickAddName),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
          child: Text(_per100 ? t.per100(_unitOf(false)).toUpperCase() : t.perServing,
              style: AppTheme.f(10.5, weight: FontWeight.w700, color: context.gc.textTertiary, letterSpacing: 1.4)),
        ),
        SegToggle([
          SegOption(t.perServingShort, !_per100, () => _setPer100(false)),
          SegOption('100 ${_unitOf(false)}', _per100, () => _setPer100(true)),
        ], hPad: 11, vPad: 5, fontSize: 11.5),
      ]),
      const SizedBox(height: 8),
      _MacroInputs(kcal: _kcal, protein: _p, carbs: _c, fat: _f),
      AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: _per100
            ? Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _NumberField(
                    label: t.quickAddAmount.toUpperCase(),
                    controller: _amount,
                    color: context.gc.textTertiary,
                    suffix: _amtUnit(false)),
              )
            : const SizedBox(width: double.infinity),
      ),
      const SizedBox(height: 12),
      _MealPicker(value: _meal, onPick: (m) => setState(() => _meal = m)),
      const SizedBox(height: 18),
      PrimaryButton(
        label: t.logFood,
        onTap: () {
          var macros = _macrosOf(_kcal, _p, _c, _f, read: _kept.read);
          var grams = widget.pick?.food.grams ?? 0;
          if (_per100) {
            grams = _kept.read(_amount) * (fit.isLb ? _ozOf(false) : 1);
            macros = grams > 0 ? macros * (grams / 100) : Macros.zero;
          }
          final ai = _ai;
          if (ai != null && ai.hasMicros) {
            final k = _amountRatio(ai, aiFoodGrams(widget.pick!.food), macros, grams);
            if (k != null) macros = macros.fillFrom(ai * k);
          }
          final e = fit.logQuick(_name.text, macros, meal: _meal);
          if (e == null) {
            HapticFeedback.heavyImpact();
            return;
          }
          Navigator.of(context).pop();
          _loggedToast(context, e);
        },
      ),
    ]);
  }
}

class _TextInput extends StatelessWidget {
  const _TextInput({required this.controller, required this.hint, this.label});

  final TextEditingController controller;
  final String hint;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: _box(gc, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (label != null)
          Text(label!, style: AppTheme.f(9.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 0.9)),
        TextField(
          controller: controller,
          textCapitalization: TextCapitalization.sentences,
          style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text),
          cursorColor: gc.accent,
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            hintText: hint,
            hintStyle: AppTheme.f(15.5, weight: FontWeight.w600, color: gc.textTertiary),
            contentPadding: const EdgeInsets.only(top: 4),
          ),
        ),
      ]),
    );
  }
}

Future<FoodItem?> showFoodEditor(
  BuildContext context, {
  FoodItem? food,
  FoodItem? from,
  Meal? meal,
  bool asShake = false,
  String name = '',
  AiFoodPick? pick,
}) =>
    _sheet<FoodItem?>(
        context, (_) => _FoodEditor(food: food, from: from, meal: meal, asShake: asShake, name: name, pick: pick));

class _PhotoChoice extends StatelessWidget {
  const _PhotoChoice({
    required this.photo,
    required this.name,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String? photo;
  final String name;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final ready = photo != null;
    return Opacity(
      opacity: ready ? 1 : 0.4,
      child: Pressable(
        onTap: ready ? onTap : () {},
        child: Column(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 74,
            height: 74,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: gc.bgRaised2,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: selected ? gc.accent : gc.border, width: selected ? 2 : 1),
            ),
            child: ready
                ? FoodSticker(photo: photo!, name: name, size: 60, tilt: false, shadow: false)
                : Icon(PhosphorIconsRegular.scissors, size: 22, color: gc.textTertiary),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: AppTheme.f(12,
                  weight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? gc.text : gc.textSecondary)),
        ]),
      ),
    );
  }
}

class _FoodEditor extends StatefulWidget {
  const _FoodEditor({this.food, this.from, this.meal, this.asShake = false, this.name = '', this.pick});

  final FoodItem? food;
  final FoodItem? from;
  final Meal? meal;
  final bool asShake;
  final String name;
  final AiFoodPick? pick;

  @override
  State<_FoodEditor> createState() => _FoodEditorState();
}

mixin _StickerDrafts<T extends StatefulWidget> on State<T> {
  bool _working = false;
  String? _cutPhoto;
  String? _plainPhoto;
  CutoutDraft? _draft;

  String get _photoKind;
  String get _photo;
  set _photo(String v);
  bool _owned(String? p);

  void _dropDrafts({String? keep}) {
    for (final p in [_cutPhoto, _plainPhoto]) {
      if (p != null && p != keep && _owned(p)) MediaStore.delete(p);
    }
    _cutPhoto = null;
    _plainPhoto = null;
  }

  Future<void> _pick() async {
    final source = await pickPhotoSource(context);
    if (source == null) return;
    final shot = await ImagePicker().pickImage(source: source, maxWidth: 1400, maxHeight: 1400, imageQuality: 92);
    if (shot == null || !mounted) return;
    final bytes = await shot.readAsBytes();
    if (!mounted) return;
    setState(() => _working = true);
    final draftFuture = prepareCutout(bytes);
    final plain = await makeSticker(bytes, cutout: false);
    final draft = await draftFuture;
    final cut = draft != null && draft.found ? await renderSticker(draft, draft.mask) : null;
    final cutSaved = cut == null ? null : await MediaStore.saveBytes(_photoKind, 'png', cut);
    final plainSaved = plain == null ? null : await MediaStore.saveBytes(_photoKind, 'png', plain.png);
    if (!mounted) {
      for (final p in [cutSaved, plainSaved]) {
        if (p != null) MediaStore.delete(p);
      }
      return;
    }
    _dropDrafts();
    setState(() {
      _draft = draft;
      _cutPhoto = cutSaved;
      _plainPhoto = plainSaved;
      _photo = cutSaved ?? plainSaved ?? _photo;
      _working = false;
    });
  }

  Future<void> _retouch() async {
    final draft = _draft;
    if (draft == null || _working) return;
    final out = await showCutoutEditor(context, draft);
    if (out == null || !mounted) return;
    final saved = await MediaStore.saveBytes(_photoKind, 'png', out.png);
    if (saved == null) return;
    if (!mounted) {
      MediaStore.delete(saved);
      return;
    }
    final old = _cutPhoto;
    setState(() {
      _draft = draft.withMask(out.mask);
      _cutPhoto = saved;
      _photo = saved;
    });
    if (old != null && _owned(old)) MediaStore.delete(old);
  }

  void _choose(String? photo) {
    if (photo == null || photo == _photo) return;
    HapticFeedback.selectionClick();
    setState(() => _photo = photo);
  }

  Widget _photoChoices(String name) {
    final gc = context.gc;
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _PhotoChoice(
          photo: _cutPhoto,
          name: name,
          label: t.cutoutTry,
          selected: _cutPhoto != null && _photo == _cutPhoto,
          onTap: () => _choose(_cutPhoto),
        ),
        const SizedBox(width: 14),
        _PhotoChoice(
          photo: _plainPhoto,
          name: name,
          label: t.cutoutKeep,
          selected: _photo == _plainPhoto,
          onTap: () => _choose(_plainPhoto),
        ),
      ]),
      if (_draft != null) ...[
        const SizedBox(height: 12),
        Pressable(
          onTap: _retouch,
          scale: 0.95,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration:
                BoxDecoration(color: gc.accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(100)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(PhosphorIconsBold.paintBrush, size: 14, color: gc.accent),
              const SizedBox(width: 7),
              Text(_draft!.found ? t.cutoutEdit : t.cutoutByHand,
                  style: AppTheme.f(12.5, weight: FontWeight.w800, color: gc.accent)),
            ]),
          ),
        ),
      ],
    ]);
  }
}

class _FoodEditorState extends State<_FoodEditor> with _StickerDrafts {
  late final FoodItem? _base = widget.food ?? widget.from;
  late final _name = TextEditingController(text: _base?.name ?? widget.name.trim());
  late final _serving = TextEditingController(text: _base?.serving ?? '');
  final _kept = _Kept();
  late final _grams = _kept.field((_base?.grams ?? 0) / _k);
  late bool _liquid = _base?.liquid ?? false;

  double get _k => fit.isLb ? _ozOf(_liquid) : 1;
  late final _kcal = _kept.energy(_base?.macros.kcal ?? 0);
  late final _fi = _kept.field(_base?.macros.fiber ?? 0);
  late final _su = _kept.field(_base?.macros.sugar ?? 0);
  late final _na = _kept.field(_base?.macros.sodium ?? 0);
  late final _chol = _kept.field(_base?.macros.chol ?? 0);
  late final _sat = _kept.field(_base?.macros.sat ?? 0);
  late final _trans = _kept.field(_base?.macros.trans ?? 0);
  late final _mono = _kept.field(_base?.macros.mono ?? 0);
  late final _poly = _kept.field(_base?.macros.poly ?? 0);
  late final _fe = _kept.field(_base?.macros.iron ?? 0);
  late final _ka = _kept.field(_base?.macros.potassium ?? 0);
  Macros? _aiValues;
  double _aiGrams = 0;
  late final bool _minerals = fit.trackerOn(Tracker.vitamins) || (_base?.macros.hasMinerals ?? false);
  late bool _extras = (_base?.macros.hasExtras ?? false) ||
      (_base?.macros.hasFatTypes ?? false) ||
      (_base?.macros.hasMinerals ?? false);
  late bool _shake = widget.asShake || (widget.food != null && fit.isShakeFood(widget.food!.id));
  late int _water = _base?.water ?? 0;
  late double _animalShare = _shareOf(_base?.macros);
  late FoodCat? _cat = _base?.cat;
  late String _group = widget.food?.group ?? '';
  bool _per100 = false;
  late final _p = _kept.field(_base?.macros.protein ?? 0);
  late final _c = _kept.field(_base?.macros.carbs ?? 0);
  late final _f = _kept.field(_base?.macros.fat ?? 0);
  @override
  late String _photo = _base?.photo ?? '';

  @override
  String get _photoKind => 'food';

  @override
  bool _owned(String? photo) =>
      photo != null && photo.isNotEmpty && !isAssetPhoto(photo) && photo != widget.food?.photo;

  @override
  void initState() {
    super.initState();
    final pick = widget.pick;
    if (pick != null) _take(pick);
  }

  @override
  void dispose() {
    for (final c in [_name, _serving, _grams, _kcal, _p, _c, _f, _fi, _su, _na, _chol, _sat, _trans, _mono, _poly, _fe, _ka]) {
      c.dispose();
    }
    _dropDrafts();
    super.dispose();
  }

  List<TextEditingController> get _numbers =>
      [_kcal, _p, _c, _f, _fi, _su, _na, _chol, _sat, _trans, _mono, _poly, _fe, _ka];

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      HapticFeedback.heavyImpact();
      return;
    }
    var grams = _round6(_kept.read(_grams) * _k).clamp(0, 5000).toDouble();
    if (_per100 && grams <= 0) grams = 100;
    final typed = _macrosOf(_kcal, _p, _c, _f,
        fiber: _fi,
        sugar: _su,
        sodium: _na,
        chol: _chol,
        sat: _sat,
        trans: _trans,
        mono: _mono,
        poly: _poly,
        iron: _fe,
        potassium: _ka,
        read: _kept.read);
    final base = _base;
    final amount = _per100 ? typed * (grams / 100) : typed;
    final ai = _aiValues;
    final from = ai ?? base?.macros;
    final detail = _microsFrom(_keepDetail(amount), from, ai != null ? _aiGrams : base?.grams ?? 0, grams);
    final saved = fit.saveFood(
      id: widget.food?.id,
      name: name,
      photo: _photo,
      serving: _serving.text,
      grams: grams,
      liquid: _liquid,
      cookedYield: base?.cookedYield ?? 0,
      macros: _withSource(detail).asGuess(ai == null && (base?.macros.guess ?? false) && _numbers.every(_kept.same)),
      cat: _cat,
      water: _water,
      group: _group,
    );
    fit.setShakeTag(saved.id, _shake);
    if (widget.asShake) fit.setShakeFood(saved.id);
    _dropDrafts(keep: _photo);
    _photo = widget.food?.photo ?? '';
    final created = widget.food == null;
    Navigator.of(context).pop(saved);
    if (created) HapticFeedback.lightImpact();
    final meal = widget.meal;
    if (meal != null) showLogFoodSheet(context, saved, meal);
  }

  Future<void> _scan() async {
    HapticFeedback.selectionClick();
    final nav = Navigator.of(context);
    final outer = nav.context;
    if (await CommunityApps.openScanner()) {
      if (mounted) nav.pop();
      return;
    }
    if (outer.mounted) showScannerInfo(outer);
  }

  Future<void> _fromAi() async {
    final pick = await showFoodAiSheet(context);
    if (pick == null || !mounted) return;
    setState(() => _take(pick));
    showNotchToast(context, t.foodAiFilled,
        subtitle: t.foodAiFilledHint, icon: PhosphorIconsFill.checkCircle, accent: context.gc.sage);
  }

  void _take(AiFoodPick pick) {
    final f = pick.food;
    _aiValues = aiFoodValues(f);
    _aiGrams = aiFoodGrams(f);
    _liquid = pick.liquid;
    if (f.name.isNotEmpty) _name.text = f.name;
    if (pick.serving.isNotEmpty) _serving.text = pick.serving;
    final g = f.grams;
    _kept.put(_grams, (g ?? 0) / _k);
    _per100 = f.per100 || g == null;
    _kept.putEnergy(_kcal, f.kcal ?? 0);
    for (final (c, v) in [
      (_p, f.protein),
      (_c, f.carbs),
      (_f, f.fat),
      (_fi, f.fiber),
      (_su, f.sugar),
      (_na, f.sodium),
      (_chol, f.chol),
      (_sat, f.sat),
      (_trans, f.trans),
      (_mono, f.mono),
      (_poly, f.poly),
      (_fe, f.iron),
      (_ka, f.potassium),
    ]) {
      _kept.put(c, v ?? 0);
    }
    final extra = [f.fiber, f.sugar, f.sodium, f.chol, f.sat, f.trans, f.mono, f.poly, f.iron, f.potassium];
    if (extra.any((x) => (x ?? 0) > 0)) _extras = true;
  }

  void _setPer100(bool on) {
    if (on == _per100) return;
    HapticFeedback.selectionClick();
    final grams = _kept.read(_grams) * _k;
    if (grams > 0) {
      final k = on ? 100 / grams : grams / 100;
      for (final c in _numbers) {
        final v = _kept.read(c);
        if (v > 0) _kept.put(c, v * k);
      }
    }
    setState(() => _per100 = on);
  }

  Widget _catPicker(GymColors gc) => SizedBox(
        height: 40,
        child: ListView(
          key: const PageStorageKey('h-food-2035'),
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          children: [
            for (final c in FoodCat.values) ...[
              Pill(
                label: catName(c),
                bg: _cat == c ? gc.accentSoft : gc.bgRaised2,
                fg: _cat == c ? gc.accent : gc.textSecondary,
                fontSize: 12.5,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _cat = _cat == c ? null : c;
                    if (_cat != null) _group = '';
                  });
                },
              ),
              const SizedBox(width: 6),
            ],
            for (final g in fit.foodGroups) ...[
              Pill(
                label: g.name,
                bg: _group == g.id ? gc.accentSoft : gc.bgRaised2,
                fg: _group == g.id ? gc.accent : gc.textSecondary,
                fontSize: 12.5,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _group = _group == g.id ? '' : g.id;
                    if (_group.isNotEmpty) _cat = null;
                  });
                },
              ),
              const SizedBox(width: 6),
            ],
            Pill(
              label: '+ ${t.foodGroupNew}',
              bg: Colors.transparent,
              fg: gc.textSecondary,
              fontSize: 12.5,
              onTap: () async {
                final name = await askText(context, title: t.foodGroupNew, hint: t.foodGroupHint);
                if (name == null || name.trim().isEmpty || !mounted) return;
                final id = fit.addFoodGroup(name);
                setState(() {
                  _group = id;
                  _cat = null;
                });
              },
            ),
          ],
        ),
      );

  static double _shareOf(Macros? m) {
    if (m == null || m.protein <= 0) return 0;
    final r = m.animal / m.protein;
    return r >= 0.75 ? 1 : (r <= 0.25 ? 0 : 0.5);
  }

  Macros _withSource(Macros m) {
    if (!fit.trackerOn(Tracker.animal) || _shareOf(m) == _animalShare) return m;
    return Macros(
      kcal: m.kcal,
      protein: m.protein,
      carbs: m.carbs,
      fat: m.fat,
      fiber: m.fiber,
      sugar: m.sugar,
      sodium: m.sodium,
      chol: m.chol,
      iron: m.iron,
      potassium: m.potassium,
      animal: m.protein * _animalShare,
      sat: m.sat,
      trans: m.trans,
      mono: m.mono,
      poly: m.poly,
      aminoProtein: m.aminoProtein,
      amino: m.amino,
      micro: m.micro,
      microGaps: m.microGaps,
    );
  }

  Macros _keepDetail(Macros m) {
    final old = _base?.macros;
    if (old == null || old.protein <= 0) return m;
    final k = m.protein / old.protein;
    return Macros(
      kcal: m.kcal,
      protein: m.protein,
      carbs: m.carbs,
      fat: m.fat,
      fiber: m.fiber,
      sugar: m.sugar,
      sodium: m.sodium,
      chol: m.chol,
      iron: m.iron,
      potassium: m.potassium,
      animal: old.animal * k,
      sat: m.sat,
      trans: m.trans,
      mono: m.mono,
      poly: m.poly,
      aminoProtein: old.aminoProtein * k,
      amino: [for (final a in old.amino) a * k],
      micro: m.micro,
      microGaps: m.microGaps,
    );
  }

  void _archive() {
    final food = widget.food!;
    final on = !fit.archivedFoods.contains(food.id);
    fit.setFoodArchived(food.id, on);
    Navigator.of(context).pop();
    if (on) {
      showNotchToast(context, t.foodArchivedToast,
          subtitle: food.name,
          icon: PhosphorIconsFill.archive,
          accent: context.gc.textSecondary,
          action: t.undo,
          onTap: () => fit.setFoodArchived(food.id, false));
    }
  }

  Future<void> _delete() async {
    final food = widget.food!;
    final ok = await askConfirm(
      context,
      title: t.deleteFoodTitle(food.name),
      body: t.deleteFoodBody,
      confirmLabel: t.delete,
      danger: true,
    );
    if (!ok || !mounted) return;
    _dropDrafts();
    fit.deleteFood(food.id);
    _photo = '';
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return _sheetFrame(context, [
      SheetTitle(widget.food != null
          ? t.editFood
          : widget.from != null
              ? t.editValues
              : t.newFood,
          subtitle: widget.from != null ? t.editLibraryHint : null),
      const SizedBox(height: 16),
      if (widget.food == null && widget.from == null && (fit.aiOn || CommunityApps.canScan)) ...[
        if (fit.aiOn)
          _FoodRow(
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: gc.accent.withValues(alpha: 0.14), shape: BoxShape.circle),
              child: Icon(PhosphorIconsRegular.sparkle, size: 17, color: gc.accent),
            ),
            title: t.foodAiRow,
            detail: t.foodAiRowHint,
            onTap: _fromAi,
          ),
        if (CommunityApps.canScan) ...[
          if (fit.aiOn) const SizedBox(height: 8),
          _FoodRow(
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: gc.bgRaised, shape: BoxShape.circle),
              child: Icon(PhosphorIconsRegular.barcode, size: 18, color: gc.text),
            ),
            title: t.scanRow,
            detail: t.scanRowHint,
            onTap: _scan,
          ),
        ],
        const SizedBox(height: 12),
      ],
      Center(
        child: Pressable(
          onTap: _working ? () {} : _pick,
          child: SizedBox(
            width: 136,
            height: 136,
            child: _working
                ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: gc.accent),
                    ),
                    const SizedBox(height: 12),
                    Text(t.cutoutWorking, style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary)),
                  ])
                : _photo.isEmpty
                    ? Container(
                        decoration: BoxDecoration(
                          color: gc.bgRaised2,
                          borderRadius: BorderRadius.circular(34),
                          border: Border.all(color: gc.border),
                        ),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(PhosphorIconsRegular.camera, size: 30, color: gc.accent),
                          const SizedBox(height: 8),
                          Text(t.addPhoto, style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.text)),
                        ]),
                      )
                    : FoodSticker(photo: _photo, name: _name.text, size: 136, tilt: false),
          ),
        ),
      ),
      const SizedBox(height: 10),
      if (_plainPhoto != null && !_working)
        _photoChoices(_name.text),
      const SizedBox(height: 16),
      _TextInput(controller: _name, hint: t.foodNameHint, label: t.nameLabel),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(flex: 3, child: _TextInput(controller: _serving, hint: t.servingHint, label: t.servingLabel)),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: _NumberField(
              label: t.servingWeight, controller: _grams, color: gc.textTertiary, suffix: _amtUnit(_liquid)),
        ),
      ]),
      const SizedBox(height: 14),
      Text(t.foodCategory, style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
      const SizedBox(height: 8),
      _catPicker(gc),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
          child: Text(_per100 ? t.per100(_unitOf(_liquid)).toUpperCase() : t.perServing,
              style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
        ),
        SegToggle([
          SegOption(t.perServingShort, !_per100, () => _setPer100(false)),
          SegOption('100 ${_unitOf(_liquid)}', _per100, () => _setPer100(true)),
        ], hPad: 11, vPad: 5, fontSize: 11.5),
      ]),
      const SizedBox(height: 8),
      _MacroInputs(kcal: _kcal, protein: _p, carbs: _c, fat: _f),
      const SizedBox(height: 8),
      if (_extras) ...[
        Row(children: [
          Expanded(child: _NumberField(label: t.fiberLabel.toUpperCase(), controller: _fi, color: gc.sage)),
          const SizedBox(width: 8),
          Expanded(child: _NumberField(label: t.sugarLabel.toUpperCase(), controller: _su, color: gc.warn)),
          const SizedBox(width: 8),
          Expanded(
            child: _NumberField(
                label: t.sodiumLabel.toUpperCase(), controller: _na, color: gc.textSecondary, suffix: 'mg'),
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: _NumberField(
                label: t.cholesterolLabel.toUpperCase(), controller: _chol, color: gc.textSecondary, suffix: 'mg'),
          ),
          const SizedBox(width: 8),
          if (_minerals) ...[
            Expanded(
              child: _NumberField(label: t.ironLabel.toUpperCase(), controller: _fe, color: gc.danger, suffix: 'mg'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child:
                  _NumberField(label: t.potassiumLabel.toUpperCase(), controller: _ka, color: gc.sage, suffix: 'mg'),
            ),
          ] else
            const Spacer(flex: 2),
        ]),
        const SizedBox(height: 14),
        Text(t.fatTypes.toUpperCase(),
            style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _NumberField(label: t.fatSaturated.toUpperCase(), controller: _sat, color: gc.warn)),
          const SizedBox(width: 8),
          Expanded(child: _NumberField(label: t.fatTrans.toUpperCase(), controller: _trans, color: gc.danger)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _NumberField(label: t.fatMono.toUpperCase(), controller: _mono, color: gc.sage)),
          const SizedBox(width: 8),
          Expanded(child: _NumberField(label: t.fatPoly.toUpperCase(), controller: _poly, color: gc.info)),
        ]),
        const SizedBox(height: 6),
        Text(t.fatTypesHint, textAlign: TextAlign.center, style: AppTheme.s(11.5, color: gc.textTertiary, height: 1.4)),
      ] else
        Center(
          child: LinkButton(t.moreNutrients, onTap: () => setState(() => _extras = true), size: 12.5),
        ),
      if (fit.trackerOn(Tracker.animal)) ...[
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: Text(t.proteinSource, style: AppTheme.f(13, weight: FontWeight.w700, color: gc.textSecondary)),
          ),
          SegToggle([
            for (final (share, label) in [
              (1.0, t.proteinAnimalShort),
              (0.5, t.proteinMixedShort),
              (0.0, t.proteinPlantShort),
            ])
              SegOption(label, _animalShare == share, () {
                HapticFeedback.selectionClick();
                setState(() => _animalShare = share);
              }),
          ], hPad: 11),
        ]),
        const SizedBox(height: 4),
      ],
      const SizedBox(height: 10),
      _ShakeToggle(on: _shake, onTap: () => setState(() => _shake = !_shake)),
      if (fit.trackerOn(Tracker.water)) ...[
        const SizedBox(height: 10),
        _WaterToggle(
          ml: _water,
          onChanged: (v) => setState(() => _water = v),
          suggest: () {
            final g = _read(_grams);
            final ml = _liquid && g > 0 ? (g * _k).round() : 0;
            return ml > 0 ? ml : (_shake ? 400 : 250);
          },
        ),
      ],
      const SizedBox(height: 18),
      PrimaryButton(label: t.save, onTap: _working ? () {} : _save),
      if (widget.food != null) ...[
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          LinkButton(fit.archivedFoods.contains(widget.food!.id) ? t.dishUnarchive : t.dishArchive, onTap: _archive, color: gc.textSecondary),
          LinkButton(t.delete, onTap: _delete, color: gc.danger),
        ]),
      ],
    ]);
  }
}

class _WaterToggle extends StatelessWidget {
  const _WaterToggle({required this.ml, required this.onChanged, required this.suggest});

  final int ml;
  final ValueChanged<int> onChanged;
  final int Function() suggest;

  int get _step => fit.isLb ? 30 : 50;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final on = ml > 0;
    return Semantics(
      toggled: on,
      button: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
        decoration: BoxDecoration(
          color: on ? gc.water.withValues(alpha: 0.1) : gc.bgRaised2,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: on ? gc.water.withValues(alpha: 0.45) : gc.border),
        ),
        child: Column(children: [
          Pressable(
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(on ? 0 : suggest());
            },
            scale: 0.98,
            child: Row(children: [
              SizedBox(
                width: 30,
                height: 36,
                child: Icon(PhosphorIconsFill.drop, size: 22, color: on ? gc.water : gc.textTertiary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.countsAsWater, style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text)),
                  const SizedBox(height: 2),
                  Text(t.countsAsWaterHint, style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary)),
                ]),
              ),
              const SizedBox(width: 10),
              TinySwitch(on: on),
            ]),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: on
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ToolRow(
                      label: t.waterPerServing,
                      control: StepperControl(
                        value: fit.waterLabel(ml),
                        minWidth: 86,
                        onDec: () => onChanged((ml - _step).clamp(_step, 5000)),
                        onInc: () => onChanged((ml + _step).clamp(_step, 5000)),
                        onEdit: () async {
                          final k = fit.isLb ? 29.5735 : 1.0;
                          final v = await askNumber(context,
                              title: '${t.waterPerServing} (${fit.isLb ? 'fl oz' : 'ml'})',
                              initial: '${(ml / k).round()}', decimal: false);
                          if (v != null && v > 0) onChanged((v * k).round().clamp(1, 5000));
                        },
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ]),
      ),
    );
  }
}

class _ShakeToggle extends StatelessWidget {
  const _ShakeToggle({required this.on, required this.onTap});

  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      toggled: on,
      button: true,
      child: Pressable(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        scale: 0.98,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
          decoration: BoxDecoration(
            color: on ? gc.protein.withValues(alpha: 0.1) : gc.bgRaised2,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: on ? gc.protein.withValues(alpha: 0.45) : gc.border),
          ),
          child: Row(children: [
            Image.asset('assets/img/peek-shake.webp', width: 30, height: 36, fit: BoxFit.contain),
            const SizedBox(width: 12),
            Expanded(child: Text(t.shakeTag, style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text))),
            const SizedBox(width: 10),
            TinySwitch(on: on),
          ]),
        ),
      ),
    );
  }
}
