part of '../nutrition_screen.dart';

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    void add() => showAddFoodSheet(context, fit.openMeal);
    return Row(children: [
      Expanded(
        child: Semantics(
          button: true,
          child: Pressable(
            onTap: add,
            scale: 0.98,
            child: Container(
              constraints: const BoxConstraints(minHeight: 60),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(100)),
              child: Row(children: [
                Icon(PhosphorIconsBold.magnifyingGlass, size: 20, color: softInk(gc)),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(t.searchFoodsPrompt,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(16.5, weight: FontWeight.w600, color: gc.textSecondary)),
                ),
              ]),
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      _RoundKey(PhosphorIconsBold.plus, label: t.addFood, onTap: add, size: 60, fill: gc.bgRaised),
    ]);
  }
}

class _RoundKey extends StatelessWidget {
  const _RoundKey(this.icon, {required this.label, required this.onTap, this.size = 52, this.color, this.fill});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double size;
  final Color? color;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        scale: 0.92,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: fill ?? gc.bgRaised2, shape: BoxShape.circle),
          child: Icon(icon, size: size * 0.4, color: color ?? gc.text),
        ),
      ),
    );
  }
}

Future<void> showSavedMealsSheet(BuildContext context, {Meal? into}) => _sheet<void>(context, (sheet) {
      final meal = into ?? fit.openMeal;
      void close() => Navigator.of(sheet).pop();
      Widget saved(Recipe r) => _PickRow(
            recipe: r,
            detail: '${_kcalOf(r.total)} · ${t.recipeItems(r.items.length)}',
            meal: meal,
            onLogged: close,
          );
      Widget again(DateTime day) {
        final had = [for (final e in fit.entriesOn(day)) if (e.meal == meal) e];
        return LineTile(
          icon: PhosphorIconsBold.clockCounterClockwise,
          color: Tone.green.color,
          label: '${_dayName(day)} · ${mealName(meal)}',
          note: _kcalOf(_sum(had)),
          onTap: () {
            final added = fit.copyMeal(day, meal);
            close();
            if (added.isEmpty) return;
            HapticFeedback.lightImpact();
            showNotchToast(
              context,
              t.copiedMealToast(added.length),
              subtitle: mealName(meal),
              icon: PhosphorIconsFill.copy,
              accent: context.gc.accent,
              action: t.undo,
              onTap: () => fit.undoLogged(added),
            );
          },
        );
      }

      const gap = SizedBox(height: 8);
      return _sheetFrame(sheet, [
        SheetTitle(t.savedMeals),
        const SizedBox(height: 16),
        for (final r in fit.activeRecipes) saved(r),
        for (final day in fit.daysWithMeal(meal, max: 2)) ...[again(day), gap],
        if (FoodLibrary.dishes.isNotEmpty) ...[
          LineTile(
            icon: PhosphorIconsFill.bowlFood,
            color: Tone.orange.color,
            label: t.readyMeals,
            note: '${FoodLibrary.dishes.length}',
            onTap: () {
              close();
              showAddFoodSheet(context, meal, dishes: true);
            },
          ),
          gap,
        ],
        LineTile(
          icon: PhosphorIconsBold.plus,
          color: Tone.peach.color,
          label: t.dishNew,
          onTap: () {
            close();
            showDishEditor(context, meal: meal);
          },
        ),
        if (fit.archivedRecipes.isNotEmpty)
          _ArchivedFold(
            count: fit.archivedRecipes.length,
            open: fit.showArchivedRecipes,
            onToggle: fit.toggleArchivedRecipes,
            child: Column(children: [for (final r in fit.archivedRecipeList) saved(r)]),
          ),
      ]);
    });

Future<void> showMealMenu(BuildContext context, Meal meal, List<FoodEntry> shown) => _sheet<void>(context, (context) {
      final gc = context.gc;
      final days = fit.daysWithMeal(meal);
      final dayList = fit.entriesOn(fit.nutritionDay).isEmpty ? fit.daysWithMeal(null, max: 3) : const <DateTime>[];
      final today = todayDate();
      final yesterday = shiftDays(today, -1);
      String dayName(DateTime d) => d == today
          ? t.nutritionToday
          : d == yesterday
              ? t.nutritionYesterday
              : t.longDate(d);
      return _sheetFrame(context, [
        SheetTitle(mealName(meal)),
        const SizedBox(height: 16),
        if (shown.isNotEmpty) ...[
          GhostButton(
            label: t.saveAsMeal,
            icon: PhosphorIconsBold.bookmarkSimple,
            onTap: () async {
              final name = await askText(context, title: t.saveAsMeal, hint: t.savedMealNameHint);
              if (name == null || !context.mounted) return;
              final r = fit.saveRecipe(name, shown);
              if (r == null) return;
              Navigator.of(context).pop();
              showNotchToast(context, t.savedMealToast,
                  subtitle: r.name, icon: PhosphorIconsFill.cookingPot, accent: gc.warn);
            },
          ),
          const SizedBox(height: 18),
          _kicker(gc, t.mealMoveTo.toUpperCase()),
          const SizedBox(height: 8),
          _MealPicker(
            value: meal,
            onPick: (to) {
              final moved = fit.moveMeal(meal, to);
              Navigator.of(context).pop();
              if (moved.isEmpty) return;
              HapticFeedback.lightImpact();
              showNotchToast(
                context,
                t.movedMealToast(moved.length),
                subtitle: mealName(to),
                icon: PhosphorIconsFill.arrowsLeftRight,
                accent: gc.accent,
                action: t.undo,
                onTap: () => fit.moveEntries(moved, meal),
              );
            },
          ),
          const SizedBox(height: 18),
        ],
        _kicker(gc, t.repeatFrom.toUpperCase()),
        const SizedBox(height: 8),
        if (days.isEmpty)
          Text(t.repeatNone, style: AppTheme.s(13, color: gc.textTertiary))
        else
          OptionGroup([
            for (final d in days)
              OptionItem(
                dayName(d),
                icon: PhosphorIconsRegular.copy,
                detail: _kcalOf(_sum(fit.entriesOn(d).where((e) => e.meal == meal))),
                onTap: () {
                  final added = fit.copyMeal(d, meal);
                  Navigator.of(context).pop();
                  if (added.isEmpty) return;
                  HapticFeedback.lightImpact();
                  showNotchToast(
                    context,
                    t.copiedMealToast(added.length),
                    subtitle: mealName(meal),
                    icon: PhosphorIconsFill.copy,
                    accent: gc.accent,
                    action: t.undo,
                    onTap: () {
                      for (final e in added) {
                        fit.removeEntry(e.id);
                      }
                    },
                  );
                },
              ),
          ]),
        if (dayList.isNotEmpty) ...[
          const SizedBox(height: 18),
          _kicker(gc, t.repeatWholeDay.toUpperCase()),
          const SizedBox(height: 8),
          OptionGroup([
            for (final d in dayList)
              OptionItem(
                dayName(d),
                icon: PhosphorIconsRegular.calendarDots,
                detail: _kcalOf(fit.totalOn(d)),
                onTap: () {
                  final added = fit.copyDay(d);
                  Navigator.of(context).pop();
                  if (added.isEmpty) return;
                  HapticFeedback.lightImpact();
                  showNotchToast(
                    context,
                    t.copiedMealToast(added.length),
                    subtitle: dayName(d),
                    icon: PhosphorIconsFill.copy,
                    accent: gc.accent,
                    action: t.undo,
                    onTap: () {
                      for (final e in added) {
                        fit.removeEntry(e.id);
                      }
                    },
                  );
                },
              ),
          ]),
        ],
        if (shown.isNotEmpty) ...[
          const SizedBox(height: 14),
          Center(
            child: LinkButton(t.mealClear, onTap: () {
                final gone = fit.clearMeal(meal);
                Navigator.of(context).pop();
                if (gone.isEmpty) return;
                showNotchToast(
                  context,
                  t.mealCleared,
                  subtitle: mealName(meal),
                  icon: PhosphorIconsRegular.trash,
                  accent: gc.danger,
                  action: t.undo,
                  onTap: () => fit.restoreEntries(gone),
                );
              }, color: gc.danger),
          ),
        ],
      ]);
    });

Future<bool?> showRecipeSheet(BuildContext context, Recipe recipe, Meal meal) =>
    _sheet<bool>(context, (_) => _RecipeSheet(recipe: recipe, meal: meal));

class _RecipeSheet extends StatefulWidget {
  const _RecipeSheet({required this.recipe, required this.meal});

  final Recipe recipe;
  final Meal meal;

  @override
  State<_RecipeSheet> createState() => _RecipeSheetState();
}

class _RecipeSheetState extends State<_RecipeSheet> {
  late Meal _meal = widget.meal;
  double _factor = 1;
  late final bool _own = fit.isOwnRecipe(widget.recipe.id);
  late List<FoodEntry> _items = [...widget.recipe.items];

  Recipe get _recipe => fit.recipes.firstWhere((x) => x.id == widget.recipe.id, orElse: () => widget.recipe);

  void _set(List<FoodEntry> items) {
    setState(() => _items = items);
    if (_own) fit.updateRecipe(widget.recipe.id, items);
  }

  void _edit(int i) {
    final e = _items[i];
    showLogFoodSheet(context, _foodOf(e), _meal, initial: e, onPick: (n) {
      if (!mounted) return;
      _set([..._items]..[i] = n.copyWith(id: e.id));
    });
  }

  void _add() => showAddFoodSheet(context, _meal, onPick: (n) {
        if (mounted) _set([..._items, n]);
      });

  Future<void> _saveCopy() async {
    final name = await askText(context, title: t.saveAsMeal, hint: t.savedMealNameHint, initial: _recipe.name);
    if (name == null || !mounted) return;
    final r = fit.saveRecipe(name, _items, steps: _recipe.steps, minutes: _recipe.minutes);
    if (r == null) return;
    Navigator.of(context).pop();
    showNotchToast(context, t.savedMealToast, subtitle: r.name, icon: PhosphorIconsFill.cookingPot, accent: context.gc.warn);
  }

  Future<void> _pickPhoto() async {
    final id = widget.recipe.id;
    final saved = await _pickRecipePhoto(context, _recipe.photo.isEmpty
            ? null
            : () {
                fit.setRecipePhoto(id, '');
                if (mounted) setState(() {});
              });
    if (saved == null) return;
    if (!mounted || !fit.isOwnRecipe(id)) {
      MediaStore.delete(saved);
      return;
    }
    fit.setRecipePhoto(id, saved);
    setState(() {});
  }

  Future<void> _delete() async {
    final r = _recipe;
    final ok = await askConfirm(context,
        title: t.deleteFoodTitle(r.name), body: t.deleteSavedMealBody, confirmLabel: t.delete, danger: true);
    if (!ok || !mounted) return;
    fit.deleteRecipe(r.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final r = _recipe;
    final items = _items;
    final total = items.fold(Macros.zero, (s, e) => s + e.total);
    return _sheetFrame(context, [
      Center(
        child: _own
            ? _PhotoPlate(items: items, photo: r.photo, size: 128, onTap: _pickPhoto)
            : FoodPlate(items: _plateOf(items), size: 128, photo: r.photo),
      ),
      const SizedBox(height: 14),
      SheetTitle(r.name, subtitle: t.recipeItems(items.length), about: whyRecipe(r, items), ask: t.goodAsk),
      const SizedBox(height: 18),
      _macroSummary(context, total * _factor),
      const SizedBox(height: 18),
      _kicker(gc, t.dishIngredients.toUpperCase()),
      const SizedBox(height: 8),
      for (var i = 0; i < items.length; i++)
        Pressable(
          onTap: () => _edit(i),
          scale: 0.98,
          child: Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            decoration: _box(gc, 24),
            child: Row(children: [
              FoodSticker(photo: fit.photoForEntry(items[i]), name: items[i].name, size: 36, tilt: false, shadow: false),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(items[i].name.isEmpty ? t.quickAdd : items[i].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.text)),
                  Text(
                    [
                      _servingLine(items[i].copyWith(servings: items[i].servings * _factor), fit.foodById(items[i].foodId)),
                      _kcalOf(items[i].total * _factor),
                    ].where((x) => x.isNotEmpty).join(' · '),
                    style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textSecondary),
                  ),
                ]),
              ),
              if (items.length > 1)
                IconButton(
                  onPressed: () => _OneAway.tap(context, () => _set([...items]..removeAt(i))),
                  icon: Icon(PhosphorIconsBold.x,
                      size: 15, color: gc.textTertiary, semanticLabel: '${t.delete} ${items[i].name}'),
                )
              else
                const SizedBox(width: 12),
            ]),
          ),
        ),
      GhostButton(label: t.prepAddIngredient, icon: PhosphorIconsBold.plus, onTap: _add),
      const SizedBox(height: 12),
      if (r.steps.isNotEmpty) ...[
        _StepsCard(steps: r.steps, minutes: r.minutes),
        const SizedBox(height: 12),
      ],
      ToolRow(
        label: t.servingsLabel,
        control: StepperControl(
          value: fmt(_factor),
          onDec: () => setState(() => _factor = math.max(0.25, ((_factor * 2).ceil() - 1) / 2)),
          onInc: () => setState(() => _factor = math.min(20, ((_factor * 2).floor() + 1) / 2)),
          onEdit: () async {
            final v = await askNumber(context, title: t.servingsLabel, initial: fmt(_factor), decimal: true);
            if (v != null && v > 0 && mounted) setState(() => _factor = v.clamp(0.1, 20).toDouble());
          },
        ),
      ),
      const SizedBox(height: 12),
      _MealPicker(value: _meal, onPick: (m) => setState(() => _meal = m)),
      const SizedBox(height: 18),
      PrimaryButton(
        label: t.logFood,
        onTap: () {
          final added = fit.logRecipe(r.copyWith(items: items), meal: _meal, factor: _factor);
          Navigator.of(context).pop(true);
          _recipeToast(context, r, _meal, added);
        },
      ),
      const SizedBox(height: 8),
      if (!_own)
        Center(
          child: LinkButton(t.saveAsMeal, onTap: _saveCopy, color: gc.textSecondary),
        )
      else
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          LinkButton(t.dishEdit, onTap: () {
              Navigator.of(context).pop();
              showDishEditor(context, recipe: _recipe, meal: _meal);
            }, color: gc.textSecondary),
          LinkButton(fit.isRecipeArchived(r.id) ? t.dishUnarchive : t.dishArchive, onTap: () {
              final on = !fit.isRecipeArchived(r.id);
              fit.setRecipeArchived(r.id, on);
              Navigator.of(context).pop();
              if (on) {
                showNotchToast(context, t.dishArchivedToast,
                    subtitle: r.name,
                    icon: PhosphorIconsFill.archive,
                    accent: gc.textSecondary,
                    action: t.undo,
                    onTap: () => fit.setRecipeArchived(r.id, false));
              }
            }, color: gc.textSecondary),
          LinkButton(t.delete, onTap: _delete, color: gc.danger),
        ]),
    ]);
  }
}

class _StepsCard extends StatelessWidget {
  const _StepsCard({required this.steps, this.minutes = 0, this.title, this.about = ''});

  final List<String> steps;
  final int minutes;
  final String? title;
  final String about;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
      decoration: _box(gc, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (about.isNotEmpty) ...[
          AskMark(
            about: about,
            label: t.goodAsk,
            child: Text(title ?? '', style: AppTheme.f(17, weight: FontWeight.w800, color: gc.text, height: 1.25)),
          ),
          const SizedBox(height: 12),
        ],
        Row(children: [
          Expanded(child: _kicker(gc, ((about.isEmpty ? title : null) ?? t.recipeHowTo).toUpperCase())),
          if (minutes > 0) ...[
            Icon(PhosphorIconsRegular.clock, size: 13, color: gc.textTertiary),
            const SizedBox(width: 4),
            Text(t.recipeMinutes(minutes), style: AppTheme.f(12, weight: FontWeight.w700, color: gc.textSecondary)),
          ],
        ]),
        const SizedBox(height: 14),
        for (final (i, step) in steps.indexed) _StepRow(n: i + 1, text: step),
      ]),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.n, required this.text});

  final int n;
  final String text;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final (lead, rest) = stepParts(text);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: gc.accent.withValues(alpha: 0.16), shape: BoxShape.circle),
          child: Text('$n', style: AppTheme.f(12, weight: FontWeight.w800, color: gc.accent, height: 1)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: rest.isEmpty
                ? Text(lead, style: AppTheme.f(13.5, weight: FontWeight.w500, color: gc.text, height: 1.4))
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(lead, style: AppTheme.f(14, weight: FontWeight.w800, color: gc.text, height: 1.3)),
                    const SizedBox(height: 3),
                    Text(rest, style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
                  ]),
          ),
        ),
      ]),
    );
  }
}

class _MealPicker extends StatelessWidget {
  const _MealPicker({required this.value, required this.onPick});

  final Meal value;
  final ValueChanged<Meal> onPick;

  @override
  Widget build(BuildContext context) {
    final meals = fit.mealsShown;
    if (!meals.contains(value)) meals.add(value);
    if (meals.length <= 4) {
      return Row(children: [
        for (final m in meals) Expanded(child: _chip(context, m)),
      ]);
    }
    return SingleChildScrollView(
      key: const PageStorageKey('h-meals-1000'),
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(children: [
        for (final m in meals) SizedBox(width: 82, child: _chip(context, m)),
      ]),
    );
  }

  Widget _chip(BuildContext context, Meal m) {
    final gc = context.gc;
    return Pressable(
      onTap: () => onPick(m),
      scale: 0.94,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: m == value ? gc.accentSoft : gc.bgRaised2,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: m == value ? gc.accent.withValues(alpha: 0.6) : Colors.transparent),
        ),
        child: Column(children: [
          Icon(_mealIcon(m), size: 16, color: m == value ? gc.accent : gc.textSecondary),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(mealName(m),
                style: AppTheme.f(11, weight: FontWeight.w700, color: m == value ? gc.accent : gc.textSecondary)),
          ),
        ]),
      ),
    );
  }
}

Future<void> showDishEditor(BuildContext context, {Recipe? recipe, Meal? meal}) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      place: Place.food,
      builder: (_) => _OneAway(child: _DishEditor(recipe: recipe, meal: meal ?? fit.defaultMeal)),
    );

Future<String?> _pickRecipePhoto(BuildContext context, VoidCallback? onRemove) async {
  final source = await pickPhotoSource(context, onRemove: onRemove);
  if (source == null || !context.mounted) return null;
  final shot = await ImagePicker().pickImage(source: source, maxWidth: 1200, maxHeight: 1200, imageQuality: 86);
  if (shot == null) return null;
  return MediaStore.importFor('recipe', shot.path);
}

class _PhotoPlate extends StatelessWidget {
  const _PhotoPlate({required this.items, required this.photo, required this.size, required this.onTap, this.empty});

  final List<FoodEntry> items;
  final String photo;
  final double size;
  final VoidCallback onTap;
  final IconData? empty;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      button: true,
      label: t.addPhoto,
      child: Pressable(
        onTap: onTap,
        scale: 0.96,
        child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
          FoodPlate(items: _plateOf(items), size: size, photo: photo),
          if (empty != null && photo.isEmpty) Icon(empty, size: 26, color: gc.textTertiary),
          PositionedDirectional(
            end: -4,
            bottom: 2,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: gc.bgRaised,
                shape: BoxShape.circle,
                border: Border.all(color: gc.border),
              ),
              child: Icon(PhosphorIconsRegular.camera, size: 16, color: gc.text),
            ),
          ),
        ]),
      ),
    );
  }
}

class _DishEditor extends StatefulWidget {
  const _DishEditor({this.recipe, required this.meal});

  final Recipe? recipe;
  final Meal meal;

  @override
  State<_DishEditor> createState() => _DishEditorState();
}

class _DishEditorState extends State<_DishEditor> {
  late final _name = TextEditingController(text: widget.recipe?.name ?? '');
  late final _steps = TextEditingController(text: widget.recipe?.steps.join('\n') ?? '');
  late List<FoodEntry> _items = [...?widget.recipe?.items];
  late String _photo = widget.recipe?.photo ?? '';
  late String _kept = _photo;
  final _fresh = <String>{};
  bool _dirty = false;

  bool get _own => widget.recipe != null && fit.isOwnRecipe(widget.recipe!.id);

  @override
  void initState() {
    super.initState();
    _name.addListener(() {
      if (!_dirty && _name.text != (widget.recipe?.name ?? '')) setState(() => _dirty = true);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _steps.dispose();
    for (final p in _fresh) {
      if (p != _kept) MediaStore.delete(p);
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final saved = await _pickRecipePhoto(
        context,
        _photo.isEmpty
            ? null
            : () => setState(() {
                  _photo = '';
                  _dirty = true;
                }));
    if (saved == null) return;
    if (!mounted) {
      MediaStore.delete(saved);
      return;
    }
    setState(() {
      _photo = saved;
      _fresh.add(saved);
      _dirty = true;
    });
  }

  void _set(List<FoodEntry> items) => setState(() {
        _items = items;
        _dirty = true;
      });

  void _add() => showAddFoodSheet(context, widget.meal, onPick: (n) {
        if (mounted) _set([..._items, n.copyWith(id: fit.newPlanItemId())]);
      });

  void _edit(int i) {
    final e = _items[i];
    showLogFoodSheet(context, _foodOf(e), widget.meal, initial: e, onPick: (n) {
      if (mounted) _set([..._items]..[i] = n.copyWith(id: e.id));
    });
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty || _items.isEmpty) {
      HapticFeedback.heavyImpact();
      showNotchToast(context, name.isEmpty ? t.dishNeedsName : t.dishNeedsItems,
          icon: PhosphorIconsFill.warningCircle, accent: context.gc.warn);
      return;
    }
    final r = widget.recipe;
    if (_own) {
      fit.updateRecipe(r!.id, _items, steps: _steps.text.split('\n'));
      fit.renameRecipe(r.id, name);
      fit.setRecipePhoto(r.id, _photo);
    } else {
      fit.saveRecipe(name, _items, photo: _photo, steps: _steps.text.split('\n'), minutes: r?.minutes ?? 0);
    }
    _kept = _photo;
    _dirty = false;
    HapticFeedback.lightImpact();
    Navigator.of(context).pop();
    showNotchToast(context, t.savedMealToast, subtitle: name, icon: PhosphorIconsFill.cookingPot, accent: context.gc.warn);
  }

  Future<void> _close() async {
    if (!_dirty) {
      Navigator.of(context).pop();
      return;
    }
    final ok = await askConfirm(context,
        title: t.planDiscardTitle, body: t.planDiscardBody, confirmLabel: t.planDiscard, danger: true);
    if (ok && mounted) {
      _dirty = false;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final media = MediaQuery.of(context);
    final total = _items.fold(Macros.zero, (s, e) => s + e.total);
    final tight = KeyboardSpace.of(context) > 60 && media.size.height < 500;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: Container(
          height: media.size.height * 0.88,
          padding: EdgeInsets.fromLTRB(20, 12, 20, 14 + media.padding.bottom),
          decoration: sheetDecoration(gc),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SheetHandle(),
            const SizedBox(height: 10),
            if (!tight) ...[Row(children: [
              RoundAction(
                label: t.cancel,
                onTap: _close,
                child: Icon(PhosphorIconsBold.x, size: 15, color: gc.textSecondary),
              ),
              Expanded(
                child: Text(_own ? t.dishEdit : t.dishNew,
                    textAlign: TextAlign.center, style: AppTheme.f(16, weight: FontWeight.w700, color: gc.text)),
              ),
              const SizedBox(width: 36),
            ]),
            const SizedBox(height: 12)],
            Expanded(
              key: const ValueKey('list'),
              child: ScrollFade(child: ListView(padding: EdgeInsets.zero, children: [
                Center(
                  child: _PhotoPlate(
                    items: _items,
                    photo: _photo,
                    size: 120,
                    onTap: _pickPhoto,
                    empty: _items.isEmpty ? PhosphorIconsBold.cookingPot : null,
                  ),
                ),
                const SizedBox(height: 14),
                _TextInput(controller: _name, hint: t.dishNameHint, label: t.nameLabel),
                const SizedBox(height: 12),
                _macroSummary(context, total),
                const SizedBox(height: 16),
                _kicker(gc, t.dishIngredients.toUpperCase()),
                const SizedBox(height: 8),
                for (var i = 0; i < _items.length; i++)
                  Pressable(
                    onTap: () => _edit(i),
                    scale: 0.98,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
                      decoration: _box(gc, 24),
                      child: Row(children: [
                        FoodSticker(
                            photo: fit.photoForEntry(_items[i]), name: _items[i].name, size: 36, tilt: false, shadow: false),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(_items[i].name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.text)),
                            Text(
                              [_servingLine(_items[i], fit.foodById(_items[i].foodId)), _kcalOf(_items[i].total)]
                                  .where((x) => x.isNotEmpty)
                                  .join(' · '),
                              style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textSecondary),
                            ),
                          ]),
                        ),
                        IconButton(
                          onPressed: () => _OneAway.tap(context, () {
                            HapticFeedback.selectionClick();
                            _set([..._items]..removeAt(i));
                          }),
                          icon: Icon(PhosphorIconsBold.x, size: 15, color: gc.textTertiary),
                        ),
                      ]),
                    ),
                  ),
                Pressable(
                  scale: 0.98,
                  onTap: _add,
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: gc.border),
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(PhosphorIconsBold.plus, size: 13, color: gc.accent),
                      const SizedBox(width: 6),
                      Text(t.prepAddIngredient, style: AppTheme.f(12.5, weight: FontWeight.w800, color: gc.accent)),
                    ]),
                  ),
                ),
                const SizedBox(height: 16),
                _kicker(gc, t.recipeStepsLabel.toUpperCase()),
                const SizedBox(height: 8),
                TextField(
                  controller: _steps,
                  minLines: 3,
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  onChanged: (_) {
                    if (!_dirty) setState(() => _dirty = true);
                  },
                  style: AppTheme.f(14, weight: FontWeight.w500, color: gc.text, height: 1.45),
                  cursorColor: gc.accent,
                  decoration: InputDecoration(
                    hintText: t.recipeStepsHint,
                    hintStyle: AppTheme.f(14, weight: FontWeight.w500, color: gc.textTertiary),
                    filled: true,
                    fillColor: gc.bgRaised2,
                    contentPadding: const EdgeInsets.all(16),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),
              ])),
            ),
            if (!tight) ...[
              const SizedBox(height: 10),
              PrimaryButton(label: t.dishSave, onTap: _save),
            ],
          ]),
        ),
      ),
    );
  }
}

class _ArchivedFold extends StatelessWidget {
  const _ArchivedFold({required this.count, required this.open, required this.onToggle, required this.child});

  final int count;
  final bool open;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onToggle();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 10),
          child: Row(children: [
            Expanded(child: SectionLabel('${t.archivedFilter} · $count')),
            AnimatedRotation(
              turns: open ? 0.5 : 0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: Icon(PhosphorIconsBold.caretDown, size: 13, color: gc.textTertiary),
            ),
          ]),
        ),
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: open ? Opacity(opacity: 0.6, child: child) : const SizedBox(width: double.infinity),
      ),
    ]);
  }
}
