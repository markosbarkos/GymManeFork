part of '../nutrition_screen.dart';

void _recipeToast(BuildContext context, Recipe r, Meal meal, List<FoodEntry> added) {
  if (added.isEmpty) return;
  HapticFeedback.lightImpact();
  showNotchToast(
    context,
    t.loggedToast(mealInSentence(meal)),
    subtitle: r.name,
    icon: PhosphorIconsFill.forkKnife,
    accent: context.gc.accent,
    action: t.undo,
    onTap: () => fit.undoLogged(added, guide: r.name),
  );
}

void _whenLoaded(State state, VoidCallback then) {
  if (FoodLibrary.ready) return;
  FoodLibrary.load().then((_) {
    if (!state.mounted) return;
    then();
    (state.context as Element).markNeedsBuild();
  });
}

class _PickRow extends StatelessWidget {
  const _PickRow({required this.recipe, required this.detail, this.title, this.meal, this.onLogged});

  final Recipe recipe;
  final String detail;
  final String? title;
  final Meal? meal;
  final VoidCallback? onLogged;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final r = recipe;
    return Pressable(
      onTap: () async {
        final done = await showRecipeSheet(context, r, meal ?? fit.openMeal);
        if (done == true && context.mounted) onLogged?.call();
      },
      scale: 0.98,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(9, 8, 4, 8),
        decoration: _box(gc, 24),
        child: Row(children: [
          FoodPlate(items: _plateOf(r.items), size: 58, photo: r.photo),
          const SizedBox(width: 13),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title ?? r.name,
                  maxLines: title == null ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text)),
              const SizedBox(height: 1),
              Text(detail,
                  maxLines: title == null ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(13.5, weight: FontWeight.w600, color: Color.lerp(gc.textSecondary, gc.text, 0.22))),
            ]),
          ),
          Semantics(
            button: true,
            label: '${t.addShort} ${r.name}',
            child: Pressable(
              onTap: () {
                if (_again('dish')) return;
                final to = meal ?? fit.openMeal;
                _recipeToast(context, r, to, fit.logRecipe(r, meal: to));
                onLogged?.call();
              },
              scale: 0.85,
              child: SizedBox(width: 46, height: 46, child: Icon(PhosphorIconsBold.plus, size: 18, color: Tone.peach.color)),
            ),
          ),
        ]),
      ),
    );
  }
}

Future<void> showCanMakeSheet(BuildContext context) => _sheet<void>(context, (_) => _CanMakeSheet());

class _CanMakeSheet extends StatefulWidget {
  const _CanMakeSheet();

  @override
  State<_CanMakeSheet> createState() => _CanMakeSheetState();
}

class _CanMakeSheetState extends State<_CanMakeSheet> {
  bool _shakes = false;

  @override
  Widget build(BuildContext sheet) {
    const slots = 5;
    final gc = sheet.gc;
    final home = fit.kitchen;
    final foods = [for (final id in home) ?fit.foodById(id)];
    final meals = fit.canMake(home, shakes: _shakes);
    final shown = math.min(foods.length, slots - 1);
    final hint = AppTheme.f(14, weight: FontWeight.w600, color: gc.textSecondary);
    void open() => showKitchenSheet(sheet);
    return _sheetFrame(sheet, [
      SheetTitle(t.kitchenTitle, subtitle: t.recipeItems(foods.length)),
      const SizedBox(height: 16),
      LookSeg([(false, t.mealsWord), (true, t.shakesWord)],
          value: _shakes, height: 54, onPick: (v) => setState(() => _shakes = v)),
      const SizedBox(height: 14),
      Semantics(
        button: true,
        label: t.kitchenPick,
        child: Pressable(
          onTap: open,
          scale: 0.98,
          child: Row(children: [
            for (final f in foods.take(shown)) ...[
              Expanded(child: _FoodSquare(photo: f.photo, name: f.name)),
              const SizedBox(width: 8),
            ],
            Expanded(child: _FoodSquare(child: Icon(PhosphorIconsBold.plus, size: 20, color: Tone.peach.color))),
            if (foods.isEmpty)
              Expanded(
                flex: slots - 1,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 14),
                  child: ExcludeSemantics(child: Text(t.kitchenPick, style: hint)),
                ),
              )
            else
              for (var i = shown + 1; i < slots; i++) ...[
                const SizedBox(width: 8),
                const Expanded(child: SizedBox()),
              ],
          ]),
        ),
      ),
      const SizedBox(height: 14),
      if (foods.isNotEmpty && meals.isEmpty)
        Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 10), child: Text(t.kitchenFew, style: hint))
      else
        for (final m in meals)
          _PickRow(
            recipe: m.recipe,
            detail: m.missing.isEmpty ? t.kitchenAll : t.kitchenMissing(foodInText(m.missing.first)),
            onLogged: () => Navigator.of(sheet).pop(),
          ),
      if (fit.aiOn && foods.isNotEmpty)
        LineTile(
          icon: PhosphorIconsFill.sparkle,
          color: Tone.yellow.color,
          label: t.kitchenAsk,
          onTap: () => showMealAiSheet(sheet, fit.openMeal, foods: foods),
        ),
    ]);
  }
}

class _FoodSquare extends StatelessWidget {
  const _FoodSquare({this.photo = '', this.name = '', this.on = false, this.child});

  final String photo;
  final String name;
  final bool on;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, box) {
          final side = box.maxWidth;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: on ? gc.accentSoft : gc.bgRaised2,
              borderRadius: BorderRadius.circular(side * 0.29),
              border: Border.all(color: on ? gc.accent.withValues(alpha: 0.75) : Colors.transparent, width: 1.5),
            ),
            alignment: Alignment.center,
            child: child ?? FoodSticker(photo: photo, name: name, size: side * 0.72, tilt: false, shadow: false),
          );
        },
      ),
    );
  }
}

Future<void> showKitchenSheet(BuildContext context) => _sheet<void>(context, (_) => _KitchenSheet());

class _KitchenSheet extends StatefulWidget {
  const _KitchenSheet();

  @override
  State<_KitchenSheet> createState() => _KitchenSheetState();
}

class _KitchenSheetState extends State<_KitchenSheet> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  late List<String> _first = fit.kitchen;

  @override
  void initState() {
    super.initState();
    _whenLoaded(this, () => _first = fit.kitchen);
  }

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  Widget _grid(List<FoodItem> foods, Set<String> home) => SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 98,
          mainAxisSpacing: 4,
          crossAxisSpacing: 10,
          mainAxisExtent: 82 + MediaQuery.textScalerOf(context).scale(30),
        ),
        itemCount: foods.length,
        itemBuilder: (context, i) => _tile(foods[i], home.contains(foods[i].id)),
      );

  Widget _tile(FoodItem f, bool on) {
    final gc = context.gc;
    return Semantics(
      button: true,
      selected: on,
      child: Pressable(
        onTap: () {
          HapticFeedback.selectionClick();
          fit.setAtHome(f.id, !on);
        },
        scale: 0.93,
        child: Column(children: [
          SizedBox(
            width: 76,
            height: 76,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(child: _FoodSquare(photo: f.photo, name: f.name, on: on)),
              if (on)
                Positioned(
                  top: -3,
                  right: -3,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: gc.bgRaised, shape: BoxShape.circle),
                    child: Icon(PhosphorIconsFill.checkCircle, size: 21, color: gc.accent),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 6),
          Text(f.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.f(11, weight: FontWeight.w700, color: on ? gc.accent : gc.textSecondary, height: 1.15)),
        ]),
      ),
    );
  }

  Widget _label(String text, {double top = 22}) => SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(left: 2, top: top, bottom: 12),
          child: _kicker(context.gc, text.toUpperCase()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tight = KeyboardSpace.of(context) > 60 && MediaQuery.sizeOf(context).height < 500;
    final home = fit.kitchen.toSet();
    final q = _query.text.trim();
    final groups = <(String, List<FoodItem>)>[];
    if (q.isEmpty) {
      final first = [for (final id in _first) ?fit.foodById(id)];
      if (first.isNotEmpty) groups.add((t.kitchenHave, first));
      for (final e in Kitchen.common(FoodLibrary.dishes).entries) {
        final foods = [
          for (final slug in e.value)
            if (!_first.contains('$kLibraryPrefix$slug')) ?fit.foodById('$kLibraryPrefix$slug'),
        ];
        if (foods.isNotEmpty) groups.add((catName(e.key), foods));
      }
    } else {
      final found = [
        for (final f in FoodLibrary.search(q, limit: 40))
          if (!Kitchen.staple(f.slug)) f.item,
      ];
      if (found.isNotEmpty) groups.add((t.foodDatabase, found));
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.92,
        padding: sheetPad(context, bottom: 18),
        decoration: sheetDecoration(gc),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          if (tight) const SizedBox.shrink() else SheetTitle(t.kitchenPick),
          SizedBox(height: tight ? 0 : 14),
          _SearchInput(
            controller: _query,
            focus: _focus,
            hint: t.searchFoodsHint,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: FloatingActions(
              actions: PrimaryButton(label: t.done, onTap: () => Navigator.of(context).pop()),
              child: ScrollFade(
                child: CustomScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    for (final (i, (title, foods)) in groups.indexed) ...[
                      _label(title, top: i == 0 ? 14 : 22),
                      _grid(foods, home),
                    ],
                    if (groups.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 30),
                          child: Icon(PhosphorIconsRegular.magnifyingGlass, size: 30, color: gc.textTertiary),
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 96)),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

Future<void> showShakeBuilder(BuildContext context) => _sheet<void>(context, (_) => _ShakeBuilder());

class _Drop {
  const _Drop(this.id, this.photo, this.name, this.from, this.to, this.size);

  final int id;
  final String photo;
  final String name;
  final Offset from;
  final Offset to;
  final double size;
}

class _ShakeCard {
  _ShakeCard(this.recipe)
      : total = recipe.total,
        level = ShakeMix.level(recipe.items),
        color = ShakeMix.color(recipe.items, milky: 0.2);

  final Recipe recipe;
  final Macros total;
  final double level;
  final Color color;
}

class _ShakeBuilder extends StatefulWidget {
  const _ShakeBuilder();

  @override
  State<_ShakeBuilder> createState() => _ShakeBuilderState();
}

class _ShakeBuilderState extends State<_ShakeBuilder> with SingleTickerProviderStateMixin {
  static const _glassRatio = 241 / 640;

  late final AnimationController _blend =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
  final _board = GlobalKey();
  final _glass = GlobalKey();
  final _tiles = <String, GlobalKey>{};
  final _drops = <_Drop>[];
  final _chips = ScrollController();
  final _page = ScrollController();
  final _shakes = <String, _ShakeCard>{};
  int _seq = 0;
  bool _recipes = false;
  Recipe? _from;
  late double _level = ShakeMix.level(fit.shakeMix);
  late Color _color = ShakeMix.color(fit.shakeMix);

  bool get _calm => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _whenLoaded(this, _shakes.clear);
  }

  @override
  void dispose() {
    _blend.dispose();
    _chips.dispose();
    _page.dispose();
    super.dispose();
  }

  void _settle() {
    _level = ShakeMix.level(fit.shakeMix);
    _color = ShakeMix.color(fit.shakeMix);
  }

  void _land(_Drop d) {
    if (!mounted) return;
    setState(() {
      _drops.remove(d);
      if (_drops.isEmpty) _settle();
    });
  }

  void _pour(FoodEntry e, {String? tile}) {
    if (_blend.isAnimating) return;
    if (!fit.pourShake(e)) {
      HapticFeedback.heavyImpact();
      showNotchToast(context, t.shakeFull, icon: PhosphorIconsFill.warningCircle, accent: context.gc.warn);
      return;
    }
    HapticFeedback.selectionClick();
    final last = fit.shakeMix.last.foodId == e.foodId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!last || !mounted || !_chips.hasClients) return;
      _chips.animateTo(_chips.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
    });
    final board = _board.currentContext?.findRenderObject() as RenderBox?;
    final glass = _glass.currentContext?.findRenderObject() as RenderBox?;
    final from = _tiles[tile]?.currentContext?.findRenderObject() as RenderBox?;
    if (_calm || board == null || glass == null || from == null) {
      setState(_settle);
      return;
    }
    final size = from.size.width * 0.72;
    setState(() => _drops.add(_Drop(
          _seq++,
          fit.photoForEntry(e),
          e.name,
          from.localToGlobal(from.size.center(Offset.zero), ancestor: board),
          glass.localToGlobal(Offset(glass.size.width * 0.5, glass.size.height * 0.4), ancestor: board),
          size,
        )));
  }

  void _pourPart(ShakePart p) {
    final f = fit.foodById(p.id);
    if (f == null) return;
    _pour(fit.entryFor(f, servings: p.grams / f.grams, meal: fit.openMeal), tile: p.id);
  }

  void _take(FoodEntry e) {
    if (_blend.isAnimating) return;
    _OneAway.tap(context, () {
      HapticFeedback.selectionClick();
      fit.takeFromShake(e);
      setState(_settle);
    });
  }

  bool _same(Recipe r) {
    final mix = {for (final e in fit.shakeMix) e.foodId: e.totalGrams};
    return mix.length == r.items.length &&
        r.items.every((e) => ((mix[e.foodId] ?? -99) - e.totalGrams).abs() < 0.5);
  }

  void _load(Recipe r) {
    HapticFeedback.selectionClick();
    fit.fillShake(r.items);
    if (_page.hasClients) _page.jumpTo(0);
    setState(() {
      _from = r;
      _recipes = false;
      _settle();
    });
  }

  void _drink(FoodItem shake) {
    final e = fit.logFood(shake, meal: fit.openMeal);
    Navigator.of(context).pop();
    _loggedToast(context, e);
  }

  Future<void> _mix() async {
    if (_blend.isAnimating) return;
    if (fit.shakeMix.isEmpty) {
      HapticFeedback.heavyImpact();
      return;
    }
    if (!_calm) {
      HapticFeedback.mediumImpact();
      final beat = Timer.periodic(const Duration(milliseconds: 160), (_) => HapticFeedback.selectionClick());
      try {
        await _blend.forward(from: 0).orCancel;
      } on TickerCanceled {
        return;
      } finally {
        beat.cancel();
      }
      if (!mounted) return;
    }
    final from = _from;
    final food = fit.blendShake(from != null && _same(from) ? from.name : t.shakeNamed(ShakeMix.flavor(fit.shakeMix)));
    if (food != null) _drink(food);
  }

  Widget _shaker(double width) => AnimatedBuilder(
        animation: _blend,
        builder: (context, child) {
          final v = _blend.value;
          final swing = math.sin(v * math.pi);
          return Transform.translate(
            offset: Offset(0, math.sin(v * math.pi * 12) * 7 * swing),
            child: Transform.rotate(angle: math.sin(v * math.pi * 10) * 0.09 * swing, child: child),
          );
        },
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: _color),
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeOutCubic,
          builder: (context, color, _) => PhotoVessel(
            key: _glass,
            animate: fit.vesselMotion,
            asset: 'assets/img/vessel-shake.webp',
            level: _level,
            height: width / _glassRatio,
            top: 0.407,
            bottom: 0.975,
            curve: 0.066,
            liquid: color ?? _color,
            texture: 'assets/img/shake-texture.webp',
          ),
        ),
      );

  Widget _tile(GymColors gc, double side, String name, Widget square, VoidCallback onTap,
      {String? label, bool on = false}) {
    final style = AppTheme.f(11, weight: FontWeight.w700, color: on ? gc.accent : gc.textSecondary, height: 1.15);
    return Semantics(
      button: true,
      label: label ?? name,
      child: Pressable(
        onTap: onTap,
        scale: 0.9,
        child: SizedBox(
          width: side,
          child: Column(children: [
            SizedBox.square(dimension: side, child: square),
            const SizedBox(height: 5),
            ExcludeSemantics(
              child: SizedBox(
                height: MediaQuery.textScalerOf(context).scale(11) * 1.2,
                child: OverflowBox(
                  maxWidth: side + 8,
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(name, maxLines: 1, style: style)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _partTile(GymColors gc, ShakePart p, double side, int count) {
    final f = fit.foodById(p.id);
    final square = Stack(clipBehavior: Clip.none, children: [
      KeyedSubtree(
        key: _tiles.putIfAbsent(p.id, GlobalKey.new),
        child: _FoodSquare(photo: f?.photo ?? '', name: f?.name ?? '', on: count > 0),
      ),
      if (count > 0)
        Positioned(
          top: -4,
          right: -4,
          child: Container(
            constraints: const BoxConstraints(minWidth: 20),
            height: 20,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: gc.accent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: gc.bgRaised, width: 2),
            ),
            child: Text('$count',
                textScaler: TextScaler.noScaling,
                style: AppTheme.f(10, weight: FontWeight.w900, color: gc.onEmber, height: 1)),
          ),
        ),
    ]);
    return _tile(gc, side, p.name, square, () => _pourPart(p), label: f?.name, on: count > 0);
  }

  Widget _numbers(GymColors gc, Macros total) => Ltr(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
              RollingText('${fit.energyOf(total.kcal)}',
                  style: AppTheme.f(34, weight: FontWeight.w800, color: gc.text, height: 1.15)),
              const SizedBox(width: 5),
              Text(fit.energyUnit, style: AppTheme.f(14, weight: FontWeight.w700, color: gc.textSecondary)),
            ]),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
              RollingText('${total.protein.round()} g',
                  style: AppTheme.f(16, weight: FontWeight.w800, color: gc.protein, height: 1.2)),
              const SizedBox(width: 5),
              Text(t.macroProtein.toLowerCase(),
                  style: AppTheme.f(14, weight: FontWeight.w700, color: gc.textSecondary)),
            ]),
          ),
        ]),
      );

  static bool _says(String amount, String name) => name.toLowerCase().split(' ').any((word) {
        if (word.length < 3) return false;
        final stem = word.length > 5 ? word.substring(0, word.length - 2) : word;
        return RegExp('\\b${RegExp.escape(stem)}').hasMatch(amount.toLowerCase());
      });

  Widget _inside(GymColors gc, FoodEntry e) {
    final amount = fit.servingLabel(e);
    final named = ShakeMix.partOf(e.foodId) == null && !_says(amount, e.name);
    TextStyle style(Color color) => AppTheme.f(12.5, weight: FontWeight.w700, color: color);
    return Semantics(
      button: true,
      label: '${t.delete} ${e.name}',
      child: Pressable(
        onTap: () => _take(e),
        scale: 0.93,
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 11, 6),
          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(100)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            FoodSticker(photo: fit.photoForEntry(e), name: e.name, size: 26, tilt: false, shadow: false),
            const SizedBox(width: 6),
            if (named) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: style(gc.text)),
              ),
              const SizedBox(width: 6),
            ],
            Text(amount, style: style(named ? gc.textSecondary : gc.text)),
            const SizedBox(width: 7),
            Icon(PhosphorIconsBold.x, size: 11, color: gc.textTertiary),
          ]),
        ),
      ),
    );
  }

  Widget _bottle(double width, double level, Color color) => PhotoVessel(
        animate: false,
        asset: 'assets/img/vessel-shake.webp',
        level: level,
        height: width / _glassRatio,
        top: 0.407,
        bottom: 0.975,
        curve: 0.066,
        texture: 'assets/img/shake-texture.webp',
        liquid: color,
      );

  Widget _shakeRow(GymColors gc,
          {required Key key,
          required String name,
          required String detail,
          required double level,
          required Color color,
          required VoidCallback onTap,
          Widget? end}) =>
      Padding(
        key: key,
        padding: const EdgeInsets.only(bottom: 8),
        child: Pressable(
          scale: 0.97,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 6, 8),
            decoration: _box(gc, 26),
            child: Row(children: [
              _bottle(21, level, color),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(16, weight: FontWeight.w800, color: gc.text, height: 1.25)),
                  const SizedBox(height: 1),
                  Text(detail, style: AppTheme.f(13.5, weight: FontWeight.w700, color: Place.food.ink, height: 1.3)),
                ]),
              ),
              end ?? Padding(
                padding: const EdgeInsetsDirectional.only(start: 8, end: 12),
                child: Icon(PhosphorIconsBold.caretRight, size: 15, color: gc.textTertiary),
              ),
            ]),
          ),
        ),
      );

  Widget _saved(GymColors gc, FoodItem f) => _shakeRow(
        gc,
        key: ValueKey(f.id),
        name: f.name,
        detail: '${f.macros.protein.round()} g ${t.macroProtein.toLowerCase()}',
        level: 0.75,
        color: shakeColor(f),
        onTap: () {
          HapticFeedback.selectionClick();
          fit.setShakeFood(f.id);
          _drink(f);
        },
        end: Semantics(
          button: true,
          label: t.shakeUntag,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _OneAway.tap(context, () {
              HapticFeedback.selectionClick();
              fit.setShakeTag(f.id, false);
            }),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(PhosphorIconsBold.x, size: 15, color: gc.textTertiary),
            ),
          ),
        ),
      );

  Widget _recipeList(GymColors gc) {
    final dishes = [for (final d in FoodLibrary.dishes) if (d.shaken) d];
    return SliverList.builder(
      itemCount: dishes.length,
      itemBuilder: (context, i) {
        final card = _shakes[dishes[i].id] ??= _ShakeCard(fit.dishRecipe(dishes[i]));
        return _shakeRow(
          gc,
          key: ValueKey(card.recipe.id),
          name: card.recipe.name,
          detail: t.nutritionHomeDetail(_kcalOf(card.total), card.total.protein.round()),
          level: card.level,
          color: card.color,
          onTap: () => _load(card.recipe),
        );
      },
    );
  }

  Widget _flying(_Drop d) => Positioned(
        left: 0,
        top: 0,
        child: IgnorePointer(
          child: TweenAnimationBuilder<double>(
            key: ValueKey(d.id),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 560),
            onEnd: () => _land(d),
            builder: (context, v, child) {
              final across = Curves.easeOutCubic.transform(v);
              final at = Offset(
                d.from.dx + (d.to.dx - d.from.dx) * across,
                d.from.dy + (d.to.dy - d.from.dy) * v * v - math.sin(v * math.pi) * 46,
              );
              return Transform.translate(
                offset: at - Offset(d.size / 2, d.size / 2),
                child: Opacity(
                  opacity: v < 0.8 ? 1 : ((1 - v) / 0.2).clamp(0.0, 1.0),
                  child: Transform.rotate(angle: v * 0.9, child: Transform.scale(scale: 1 - v * 0.45, child: child)),
                ),
              );
            },
            child: FoodSticker(photo: d.photo, name: d.name, size: d.size, tilt: false, shadow: false),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final mix = fit.shakeMix;
    final total = ShakeMix.total(mix);
    final counts = {for (final e in mix) e.foodId: ShakeMix.portions(e)};
    final saved = [for (final f in fit.shakeFoodItems) if (!fit.archivedFoods.contains(f.id)) f];
    if (_drops.isEmpty && !_blend.isAnimating) _settle();
    final from = _from != null && _same(_from!) ? _from : null;
    final head = [
      SheetTitle(t.shakeTitle),
      const SizedBox(height: 14),
      LookSeg([(false, t.shakeBuild), (true, t.shakeRecipes)],
          value: _recipes, height: 54, onPick: (v) => setState(() => _recipes = v)),
      const SizedBox(height: 16),
    ];
    Widget part(List<Widget> children) =>
        SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children));
    if (_recipes) return _sheetSlivers(context, _page, [part(head), _recipeList(gc)]);
    return _sheetSlivers(context, _page, [
      part(head),
      part([
        LayoutBuilder(builder: (context, box) {
          final glass = (box.maxWidth * 0.34).clamp(96.0, 150.0);
          final rest = box.maxWidth - glass - 16;
          final columns = rest >= 330 ? 4 : 3;
          final side = (rest - 9 * (columns - 1)) / columns;
          return Stack(key: _board, clipBehavior: Clip.none, children: [
            Row(children: [
              _shaker(glass),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: 9, runSpacing: 9, children: [
                    for (final p in kShakeParts) _partTile(gc, p, side, counts[p.id] ?? 0),
                    _tile(
                      gc,
                      side,
                      t.addShort,
                      _FoodSquare(child: Icon(PhosphorIconsBold.plus, size: 19, color: gc.accent)),
                      () => showAddFoodSheet(context, fit.openMeal, onPick: (e) {
                        if (mounted) _pour(e);
                      }),
                      label: t.prepAddIngredient,
                    ),
                  ]),
                  const SizedBox(height: 14),
                  _numbers(gc, total),
                ]),
              ),
            ]),
            for (final d in _drops) _flying(d),
          ]);
        }),
        const SizedBox(height: 14),
        SizedBox(
          height: 12 + MediaQuery.textScalerOf(context).scale(14).clamp(26, 60),
          child: SingleChildScrollView(
            controller: _chips,
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(children: [
              for (final (i, e) in mix.indexed) ...[if (i > 0) const SizedBox(width: 7), _inside(gc, e)],
            ]),
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: t.shakeBlend,
          bg: mix.isEmpty ? gc.bgRaised2 : null,
          fg: mix.isEmpty ? gc.textTertiary : null,
          onTap: _mix,
        ),
        if (from != null) ...[
          const SizedBox(height: 10),
          _StepsCard(steps: from.steps, minutes: from.minutes, title: from.name, about: whyRecipe(from)),
        ],
        if (saved.isNotEmpty) ...[
          const SizedBox(height: 20),
          _kicker(gc, t.shakeSaved.toUpperCase()),
          const SizedBox(height: 10),
        ],
      ]),
      SliverList.builder(itemCount: saved.length, itemBuilder: (context, i) => _saved(gc, saved[i])),
    ]);
  }
}
