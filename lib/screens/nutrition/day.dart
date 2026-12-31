part of '../nutrition_screen.dart';

Color _key(GymColors gc) => Color.lerp(gc.bgRaised2, gc.text, 0.075)!;

String _foodName(FoodEntry e) => e.name.isEmpty ? t.quickAdd : e.name;

final _keepsCapital = ('Alaska American Bartlett Belgian Brussels Caesar Delicious Dijon Dover European Florida Granny Greek Himalayan '
        'Ibérico Island Italian Jamón Japanese Kalamata MCT Napa Padrón Provence Smith Swiss Thousand Worcestershire')
    .split(' ')
    .toSet();

String _inLine(String name, {required bool first}) {
  final line = [for (final w in name.split(' ')) _keepsCapital.contains(w) ? w : w.toLowerCase()].join(' ');
  return first ? line[0].toUpperCase() + line.substring(1) : line;
}

String _foodsLine(Iterable<FoodEntry> entries) => [
      for (final (i, e) in entries.indexed)
        if (e.foodId.startsWith(kLibraryPrefix))
          _inLine(_foodName(e), first: i == 0)
        else if (i > 0 && e.foodId.isEmpty)
          _lowerFirst(_foodName(e))
        else
          _foodName(e),
    ].join(', ');

class _DayMeals extends StatefulWidget {
  const _DayMeals();

  @override
  State<_DayMeals> createState() => _DayMealsState();
}

class _DayMealsState extends State<_DayMeals> {
  Meal? _open;
  DateTime? _day;

  @override
  void dispose() {
    fit.pickedMeal = null;
    super.dispose();
  }

  void _toggle(Meal meal) {
    HapticFeedback.selectionClick();
    final close = _open == meal;
    setState(() => _open = close ? null : meal);
    if (!close) fit.pickMeal(meal);
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final day = fit.nutritionDay;
    if (day != _day) {
      _day = day;
      _open = null;
    }
    final entries = fit.entriesOn(day);
    final plan = fit.trackerOn(Tracker.plans) ? fit.planOn(day) : null;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(36)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, meal) in fit.mealsShown.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          _MealRow(
            meal: meal,
            entries: [for (final e in entries) if (e.meal == meal) e],
            plan: plan != null && plan.itemsOf(meal).isNotEmpty ? plan : null,
            open: _open == meal,
            onToggle: () => _toggle(meal),
          ),
        ],
      ]),
    );
  }
}

class _MealRow extends StatelessWidget {
  const _MealRow({
    required this.meal,
    required this.entries,
    required this.plan,
    required this.open,
    required this.onToggle,
  });

  final Meal meal;
  final List<FoodEntry> entries;
  final MealPlan? plan;
  final bool open;
  final VoidCallback onToggle;

  Widget _action(GymColors gc, IconData icon, Color color, String label, VoidCallback onTap) => Expanded(
        child: Semantics(
          button: true,
          child: Pressable(
            scale: 0.96,
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(color: _key(gc), borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
                ),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final has = entries.isNotEmpty;
    final planned = has ? null : plan;
    final folds = has || planned != null;
    final guides = fit.guidesFor(meal);
    void add() => showAddFoodSheet(context, meal);
    void menu() => showMealMenu(context, meal, entries);
    final total = entries.fold(Macros.zero, (s, e) => s + e.total);
    final small = AppTheme.f(13.5, weight: FontWeight.w600, color: Color.lerp(gc.textSecondary, gc.text, 0.22));
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _box(gc),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          button: true,
          expanded: folds ? open : null,
          child: Pressable(
            scale: 0.98,
            onTap: folds ? onToggle : add,
            onLongPress: menu,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 9, 18, 9),
              child: Row(children: [
                SizedBox.square(
                  dimension: 62,
                  child: Stack(alignment: Alignment.center, children: [
                    FoodPlate(items: has ? _plateOf(entries) : _plateOf(planned?.itemsOf(meal) ?? const []), size: 62),
                    if (!folds) Icon(PhosphorIconsFill.forkKnife, size: 21, color: gc.textTertiary),
                  ]),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(mealName(meal),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(18.5, weight: FontWeight.w800, color: gc.text, height: 1.3)),
                    if (folds)
                      Text(has ? _foodsLine(entries) : t.fromPlan(planned!.name),
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: small.copyWith(height: 1.35)),
                  ]),
                ),
                const SizedBox(width: 10),
                if (has)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: math.max(96, MediaQuery.sizeOf(context).width * 0.32)),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text.rich(
                        TextSpan(text: '${fit.energyMark(total)}${fit.energyOf(total.kcal)}', children: [
                          TextSpan(text: ' ${fit.energyUnit}', style: small.copyWith(fontSize: 13)),
                        ]),
                        style: AppTheme.f(18, weight: FontWeight.w800, color: gc.text)
                            .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ),
                  )
                else
                  Icon(PhosphorIconsBold.plus, size: 21, color: Place.food.ink),
              ]),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !open || !folds
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(9, 2, 9, 11),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final e in entries) _FoodLine(entry: e),
                    if (planned != null) _PlannedMeal(plan: planned, meal: meal),
                    const SizedBox(height: 7),
                    Row(children: [
                      if (guides.isNotEmpty) ...[
                        _action(gc, PhosphorIconsFill.cookingPot, Tone.gold.color, t.mealRecipe,
                            () => showMealGuides(context, meal)),
                        const SizedBox(width: 8),
                      ],
                      _action(gc, PhosphorIconsBold.plus, Tone.peach.color, t.addShort, add),
                      const SizedBox(width: 8),
                      Semantics(
                        button: true,
                        label: t.mealOptions,
                        child: Pressable(
                          scale: 0.94,
                          onTap: menu,
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(color: _key(gc), borderRadius: BorderRadius.circular(20)),
                            child: Icon(PhosphorIconsBold.dotsThree, size: 20, color: gc.text),
                          ),
                        ),
                      ),
                    ]),
                  ]),
                ),
        ),
      ]),
    );
  }
}

class _FoodLine extends StatelessWidget {
  const _FoodLine({required this.entry});

  final FoodEntry entry;

  void _gone(BuildContext context) {
    HapticFeedback.mediumImpact();
    final gone = fit.removeEntry(entry.id);
    if (gone == null) return;
    showNotchToast(
      context,
      t.entryRemoved,
      subtitle: _foodName(entry),
      icon: PhosphorIconsRegular.trash,
      accent: context.gc.danger,
      action: t.undo,
      onTap: () => fit.restoreEntry(gone),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final batch = fit.batchOfEntry(entry);
    final amount = fit.servingLabel(entry);
    return Dismissible(
      key: ValueKey('entry-${entry.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 18),
        decoration: BoxDecoration(color: gc.danger.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(14)),
        child: Icon(PhosphorIconsBold.trash, size: 18, color: gc.danger),
      ),
      onDismissed: (_) => _gone(context),
      child: Semantics(
        button: true,
        child: Pressable(
          onTap: () => showEntrySheet(context, entry),
          scale: 0.98,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 46),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 7),
              child: Row(children: [
                SizedBox(
                  width: 62,
                  child: Center(
                    child: entry.foodId.isEmpty
                        ? Icon(PhosphorIconsFill.lightning, size: 20, color: Tone.gold.color)
                        : batch != null
                            ? FoodPlate(items: _plateOf(batch.items), size: 36)
                            : FoodSticker(
                                photo: fit.photoForEntry(entry), name: entry.name, size: 36, tilt: false, shadow: false),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text.rich(
                    TextSpan(text: _foodName(entry), children: [
                      if (amount.isNotEmpty)
                        TextSpan(
                            text: '  $amount',
                            style: AppTheme.f(13.5,
                                weight: FontWeight.w600, color: Color.lerp(gc.textSecondary, gc.text, 0.22))),
                    ]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text, height: 1.3),
                  ),
                ),
                const SizedBox(width: 10),
                Text('${fit.energyMark(entry.total)}${fit.energyOf(entry.total.kcal)}',
                    style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)
                        .copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showMealGuides(BuildContext context, Meal meal) => _sheet<void>(context, (context) {
      final guides = fit.guidesFor(meal);
      final single = guides.length == 1 ? guides.single : null;
      return _sheetFrame(context, [
        SheetTitle(single == null || single.name.isEmpty ? mealName(meal) : single.name),
        const SizedBox(height: 16),
        for (final (i, g) in guides.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          _StepsCard(steps: g.steps, minutes: g.minutes, title: single == null && g.name.isNotEmpty ? g.name : null),
        ],
        const SizedBox(height: 16),
        PrimaryButton(label: t.done, onTap: () => Navigator.of(context).pop()),
      ]);
    });

class _DayTiles extends StatelessWidget {
  const _DayTiles();

  @override
  Widget build(BuildContext context) {
    bool on(Tracker x) => fit.trackerOn(x);
    return LayoutBuilder(builder: (context, box) {
      final width = (box.maxWidth - 10) / 2;
      final tiles = [
        if (on(Tracker.water)) _WaterTile(),
        if (on(Tracker.shake)) _ShakeTile(),
        if (on(Tracker.fits) || on(Tracker.kitchen) || on(Tracker.prep) || on(Tracker.plans)) _IdeasTile(slim: width < 168),
        if (_weekRowsOn) _WeekTile(slim: width < 150),
        if (on(Tracker.fasting) && fit.nutritionOnToday) const _FastingTile(),
        if (on(Tracker.vitamins)) _VitaminsTile(),
      ];
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < tiles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: tiles[i]),
              if (i + 1 < tiles.length) ...[const SizedBox(width: 10), Expanded(child: tiles[i + 1])],
            ]),
          ),
        ],
      ]);
    });
  }
}

const _detailTrackers = {Tracker.fiber, Tracker.animal, Tracker.quality, Tracker.fats, Tracker.sugarSodium};

bool get _weekRowsOn =>
    fit.trackerOn(Tracker.week) ||
    fit.trackerOn(Tracker.weight) ||
    fit.trackerOn(Tracker.vitamins) ||
    _detailTrackers.any(fit.trackerOn);

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.title,
    required this.height,
    required this.art,
    required this.foot,
    required this.onTap,
    this.onLongPress,
    this.label,
    this.place = Place.food,
  });

  final Place place;
  final String title;
  final double height;
  final Widget art;
  final List<Widget> foot;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        scale: 0.96,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          constraints: BoxConstraints(minHeight: height * math.max(1, scale)),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: place.card, borderRadius: BorderRadius.circular(32)),
          child: Stack(children: [
            Positioned.fill(child: art),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 16, 15),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(17, weight: FontWeight.w800, color: gc.text, height: 1.3)),
                const Spacer(),
                const SizedBox(height: 6),
                ...foot,
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

TextStyle _noteStyle(Color color) => AppTheme.f(14, weight: FontWeight.w800, color: color, height: 1.3);

class _WaterTile extends StatelessWidget {
  const _WaterTile();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final ml = fit.waterOn(fit.nutritionDay);
    final goals = fit.activeGoals;
    final glass = '+ ${fit.waterLabel(goals.glassMl)}';
    final title = sentenceCase(t.waterLabel);
    return _DayTile(
      title: title,
      label: '$title, $glass',
      place: Place.calm,
      height: 138,
      onTap: () {
        HapticFeedback.lightImpact();
        fit.addWater();
      },
      onLongPress: () => showWaterSheet(context),
      art: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: PhotoVessel(
            animate: fit.vesselMotion,
            asset: 'assets/img/vessel-water.webp',
            level: goals.waterMl <= 0 ? 0 : ml / goals.waterMl,
            height: 106,
            top: 0.269,
            bottom: 0.989,
            curve: 0.08,
            liquid: const Color(0xFF2F9BFF),
          ),
        ),
      ),
      foot: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 38),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Ltr(
              child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                RollingText(fit.waterValue(ml), style: AppTheme.f(23, weight: FontWeight.w800, color: gc.text, height: 1.2)),
                Text(' / ${fit.waterLabel(goals.waterMl)}',
                    style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.textSecondary)),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 38),
          child: FitText(glass, style: _noteStyle(Place.calm.ink)),
        ),
      ],
    );
  }
}

String _shakeShort(String name) {
  final short = name.replaceFirst(RegExp(r'\s+shake$', caseSensitive: false), '').trim();
  return short.isEmpty ? name : short;
}

class _ShakeTile extends StatelessWidget {
  const _ShakeTile();

  @override
  Widget build(BuildContext context) {
    final protein = fit.totalOn(fit.nutritionDay).protein;
    final goal = fit.goalsFor(fit.nutritionDay).protein;
    final shake = fit.shakeFood;
    return _DayTile(
      title: t.shakeTile,
      height: 138,
      onTap: () {
        if (shake == null) {
          showShakeBuilder(context);
        } else if (!_again('shake')) {
          _loggedToast(context, fit.logFood(shake, meal: fit.openMeal));
        }
      },
      onLongPress: () => showShakeBuilder(context),
      art: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: PhotoVessel(
            animate: fit.vesselMotion,
            asset: 'assets/img/vessel-shake.webp',
            level: goal <= 0 ? 0 : protein / goal,
            height: 106,
            top: 0.407,
            bottom: 0.975,
            curve: 0.066,
            liquid: shakeColor(shake),
            texture: 'assets/img/shake-texture.webp',
          ),
        ),
      ),
      foot: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 46),
          child: shake == null
              ? FitText(t.shakeBuildOne, style: _noteStyle(Place.food.ink))
              : Text('+ ${_shakeShort(shake.name)}',
                  maxLines: 3, overflow: TextOverflow.ellipsis, style: _noteStyle(Place.food.ink)),
        ),
      ],
    );
  }
}

class _IdeasTile extends StatelessWidget {
  const _IdeasTile({required this.slim});

  final bool slim;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final today = fit.trackerOn(Tracker.fits) && fit.nutritionOnToday && FoodLibrary.ready;
    final n = today ? fit.mealsThatFit(fit.openMeal).length : 0;
    return _DayTile(
      title: t.ideasTitle,
      height: 122,
      onTap: () => showIdeasSheet(context),
      art: Align(
        alignment: AlignmentDirectional.bottomEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 8, bottom: 10),
          child: Image.asset('assets/img/peek-pan.webp', width: 72, height: 62, fit: BoxFit.contain),
        ),
      ),
      foot: [
        if (n > 0)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 60),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(slim ? t.ideasFit(n).replaceFirst(RegExp(r' (?=\S+$)'), '\n') : t.ideasFit(n),
                  softWrap: false, style: _noteStyle(gc.textSecondary)),
            ),
          ),
      ],
    );
  }
}

class _WeekTile extends StatelessWidget {
  const _WeekTile({required this.slim});

  final bool slim;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final mean = fit.weekMean();
    final today = todayDate();
    final values = [for (final d in fit.nutritionWeek) d.isAfter(today) ? 0.0 : fit.totalOn(d).kcal];
    final top = math.max(fit.kcalBudgetOn(fit.nutritionDay).toDouble(), values.fold(0.0, math.max));
    return _DayTile(
      title: t.weekAverage,
      height: 122,
      onTap: () => showWeekSheet(context),
      art: Align(
        alignment: AlignmentDirectional.bottomEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 16, bottom: 16),
          child: SizedBox(
            height: 50,
            child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final (i, d) in fit.nutritionWeek.indexed)
                Container(
                  width: slim ? 5 : 8,
                  height: values[i] <= 0 || top <= 0 ? 4 : math.max(6, values[i] / top * 50),
                  margin: EdgeInsetsDirectional.only(start: i == 0 ? 0 : (slim ? 3 : 4)),
                  decoration: BoxDecoration(
                    color: values[i] <= 0 || d != fit.nutritionDay ? softFill(gc) : Place.food.tone,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ]),
          ),
        ),
      ),
      foot: [
        if (mean != null)
          Padding(
            padding: EdgeInsetsDirectional.only(end: slim ? 57 : 84),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${mean.guess ? '≈ ' : ''}${groupedInt(fit.energyOf(mean.kcal))}',
                    softWrap: false,
                    style: AppTheme.f(20, weight: FontWeight.w800, color: gc.text, height: 1.2)
                        .copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                Text(t.aDay,
                    softWrap: false,
                    style: AppTheme.f(14, weight: FontWeight.w700, color: gc.textSecondary, height: 1.3)),
              ]),
            ),
          ),
      ],
    );
  }
}

class _VitaminsTile extends StatelessWidget {
  const _VitaminsTile();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final day = fit.nutritionDay;
    final total = fit.totalOn(day);
    final done = Nutrient.values.where((v) => vitalIn(total, v) >= fit.vitalGoal(v)).length;
    final low = total.kcal * 2 >= fit.kcalBudgetOn(day) ? _lowToday().firstOrNull : null;
    return _DayTile(
      title: t.vitaminsTitle,
      height: 98,
      onTap: () => showVitaminsSheet(context),
      art: Align(
        alignment: AlignmentDirectional.topEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(top: 16, end: 16),
          child: Icon(PhosphorIconsFill.orangeSlice, size: 22, color: Place.food.ink),
        ),
      ),
      foot: [
        FitText(low == null ? t.doneOf(done, Nutrient.values.length) : t.vitaminsLow(low),
            style: AppTheme.f(16, weight: FontWeight.w800, color: low == null ? gc.text : Place.food.ink, height: 1.25)),
      ],
    );
  }
}

Future<void> showNutritionMore(BuildContext context) => _sheet<void>(context, (sheet) {
      Widget row(IconData icon, Tone tone, String label, VoidCallback go, {String? note}) => Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: LineTile(
              icon: icon,
              color: tone.color,
              label: label,
              note: note,
              onTap: () {
                Navigator.of(sheet).pop();
                go();
              },
            ),
          );
      return _sheetFrame(sheet, [
        row(PhosphorIconsBold.target, Tone.orange, t.nutritionGoals, () => showGoalsSheet(context),
            note: _energy(fit.activeGoals.kcal)),
        if (fit.trackerOn(Tracker.water))
          row(PhosphorIconsFill.drop, Tone.blue, sentenceCase(t.waterLabel), () => showWaterSheet(context),
              note: fit.waterLabel(fit.waterOn(fit.nutritionDay))),
        if (fit.trackerOn(Tracker.shake))
          row(PhosphorIconsFill.pintGlass, Tone.peach, t.shakeTitle, () => showShakeBuilder(context)),
        row(PhosphorIconsFill.copy, Tone.gold, t.nutritionCopyDay, () => _copyDay(context)),
        row(PhosphorIconsBold.slidersHorizontal, Tone.green, t.pageSettings, () => showTrackersSheet(context)),
      ]);
    });

Future<void> showIdeasSheet(BuildContext context) => _sheet<void>(context, (sheet) {
      final gc = sheet.gc;
      bool on(Tracker x) => fit.trackerOn(x);
      final fits = on(Tracker.fits) && fit.nutritionOnToday ? fit.mealsThatFit(fit.openMeal) : const <Recipe>[];
      Widget button(IconData icon, Tone tone, String label, VoidCallback onTap) => Expanded(
            child: Semantics(
              button: true,
              child: Pressable(
                scale: 0.95,
                onTap: onTap,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 84),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                  decoration: _box(gc, 24),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(icon, size: 25, color: tone.color),
                    const SizedBox(height: 7),
                    Text(label,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text, height: 1.25)),
                  ]),
                ),
              ),
            ),
          );
      final buttons = [
        if (on(Tracker.kitchen))
          button(PhosphorIconsFill.listChecks, Tone.green, t.ideasHave, () => showCanMakeSheet(sheet)),
        if (on(Tracker.prep))
          button(PhosphorIconsFill.cookingPot, Tone.gold, t.prepTitle,
              () => fit.activeBatches.isEmpty ? showBatchEditor(sheet) : showPrepSheet(sheet)),
        if (on(Tracker.plans))
          button(
              PhosphorIconsFill.calendarCheck,
              Tone.blue,
              t.mealPlansTitle,
              () => fit.activeMealPlans.isEmpty && fit.archivedPlanList.isEmpty
                  ? showNewPlanSheet(sheet)
                  : showPlansSheet(sheet)),
      ];
      return _sheetFrame(sheet, [
        SheetTitle(fits.isEmpty ? t.ideasTitle : t.fitsTitle),
        const SizedBox(height: 14),
        for (final r in fits)
          _PickRow(
            recipe: r,
            detail: t.nutritionHomeDetail(_kcalOf(r.total), r.total.protein.round()),
            onLogged: () => Navigator.of(sheet).pop(),
          ),
        if (on(Tracker.fits) && fit.nutritionOnToday && fits.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 16),
            child: Text(t.ideasNone,
                textAlign: TextAlign.center, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.textSecondary)),
          ),
        if (buttons.isNotEmpty) ...[
          const SizedBox(height: 4),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (i, b) in buttons.indexed) ...[if (i > 0) const SizedBox(width: 8), b],
            ]),
          ),
        ],
      ]);
    });

Widget _sheetAdd(BuildContext context, String label, VoidCallback onTap) => LineTile(
      icon: PhosphorIconsBold.plus,
      color: Tone.peach.color,
      label: label,
      onTap: onTap,
    );

Future<void> showPrepSheet(BuildContext context) => _sheet<void>(
      context,
      (sheet) => _sheetFrame(sheet, [
        SheetTitle(t.prepTitle),
        const SizedBox(height: 14),
        for (final b in fit.activeBatches) ...[
          SizedBox(height: 150, child: _BatchCard(batch: b)),
          const SizedBox(height: 10),
        ],
        _sheetAdd(sheet, t.prepNewShort, () => showBatchEditor(sheet)),
      ]),
    );

Future<void> showPlansSheet(BuildContext context) => _sheet<void>(
      context,
      (sheet) => _sheetFrame(sheet, [
        SheetTitle(t.mealPlansTitle),
        const SizedBox(height: 14),
        _PlansSection(),
        const SizedBox(height: 14),
        _sheetAdd(sheet, t.mealPlanNew, () => showNewPlanSheet(sheet)),
      ]),
    );

Future<void> showWeekSheet(BuildContext context) => _sheet<void>(context, (sheet) {
      final gc = sheet.gc;
      final mean = fit.weekMean();
      final weight = fit.latestBodyweight;
      final cover = fit.vitalsCoverage(fit.nutritionDay);
      final total = fit.totalOn(fit.nutritionDay);
      Widget gap(Widget child) => Padding(padding: const EdgeInsets.only(top: 7), child: child);
      return _sheetFrame(sheet, [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Text(t.weekAverage,
                style: AppTheme.f(20, weight: FontWeight.w800, color: gc.text, height: 1.25)),
          ),
          if (mean != null)
            Text('${mean.guess ? '≈ ' : ''}${_energy(mean.kcal)} ${t.aDay}',
                style: AppTheme.f(15, weight: FontWeight.w700, color: softInk(gc))),
        ]),
        const SizedBox(height: 18),
        _WeekBars(),
        const SizedBox(height: 9),
        if (mean != null)
          gap(LineTile(
            icon: PhosphorIconsFill.egg,
            color: Tone.rose.color,
            label: sentenceCase(t.macroProtein),
            value: '${mean.protein} g ${t.aDay}',
          )),
        if (fit.trackerOn(Tracker.weight))
          gap(LineTile(
            icon: PhosphorIconsFill.scales,
            color: Tone.blue.color,
            label: sentenceCase(t.weightLabel),
            value: weight == null ? null : fit.weightLabel(weight.kg),
            onTap: () => weight == null ? showLogBodyweightSheet(sheet) : showBodyweightSheet(sheet),
          )),
        if (fit.trackerOn(Tracker.vitamins) && cover.known > 0)
          gap(LineTile(
            icon: PhosphorIconsFill.orangeSlice,
            color: Tone.orange.color,
            label: t.vitaminsTitle,
            note: t.doneOf(
              Nutrient.values.where((v) => vitalIn(total, v) >= fit.vitalGoal(v)).length,
              Nutrient.values.length,
            ),
            onTap: () => showVitaminsSheet(sheet),
          )),
        if (_detailTrackers.any(fit.trackerOn))
          gap(LineTile(
            icon: PhosphorIconsFill.chartDonut,
            color: Tone.green.color,
            label: t.trackersDetail,
            onTap: () => showDayDetails(sheet),
          )),
      ]);
    });

Future<void> showDayDetails(BuildContext context) => _sheet<void>(context, (sheet) {
      final all = !_detailTrackers.any(fit.trackerOn);
      bool on(Tracker x) => all || fit.trackerOn(x);
      final cards = <Widget>[
        if (on(Tracker.animal) || on(Tracker.fiber) || on(Tracker.sugarSodium)) _DetailGrid(all: all),
        if (on(Tracker.quality)) _QualityCard(),
        if (on(Tracker.fats)) _FatTypesCard(),
      ];
      return _sheetFrame(sheet, [
        SheetTitle(t.trackersDetail, subtitle: _dayName(fit.nutritionDay)),
        const SizedBox(height: 16),
        for (final (i, card) in cards.indexed) ...[if (i > 0) const SizedBox(height: 10), card],
      ]);
    });

class _WeekBars extends StatelessWidget {
  const _WeekBars();

  static const _room = 132.0;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final days = fit.nutritionWeek;
    final today = todayDate();
    final goal = fit.kcalBudgetOn(fit.nutritionDay).toDouble();
    final values = [for (final d in days) d.isAfter(today) ? 0.0 : fit.totalOn(d).kcal];
    final top = math.max(goal * 1.1, values.fold(0.0, math.max));
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final line = 18.0 * math.max(1, scale);
    final text = AppTheme.f(13, weight: FontWeight.w800, color: gc.text, height: 1.3)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return SizedBox(
      height: _room + line * 2 + 12,
      child: Stack(children: [
        if (goal > 0 && top > 0) ...[
          Positioned(
            left: 0,
            right: 0,
            bottom: line + 6 + goal / top * _room,
            height: 2,
            child: CustomPaint(painter: _DashPainter(gc.textTertiary.withValues(alpha: 0.7))),
          ),
          PositionedDirectional(
            end: 0,
            bottom: line + 11 + goal / top * _room,
            child: Text('${fit.energyOf(goal)}', style: text.copyWith(color: softInk(gc), fontWeight: FontWeight.w700)),
          ),
        ],
        Positioned.fill(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, d) in days.indexed) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  label: '${t.weekday(d.weekday)}, ${_energy(values[i])}',
                  excludeSemantics: true,
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    if (values[i] > 0)
                      Container(
                        height: line,
                        color: gc.bgRaised,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: FittedBox(
                            fit: BoxFit.scaleDown, child: Text('${fit.energyOf(values[i])}', style: text)),
                      ),
                    const SizedBox(height: 6),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 34),
                      height: values[i] <= 0 || top <= 0 ? 4 : math.max(8, values[i] / top * _room),
                      decoration: BoxDecoration(
                        color: values[i] <= 0
                            ? _key(gc)
                            : (d == fit.nutritionDay ? Place.food.tone : Place.food.tone.withValues(alpha: 0.45)),
                        borderRadius: BorderRadius.circular(values[i] <= 0 ? 2 : 8),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: line,
                      child: Text(t.weekdayInitial(d.weekday),
                          style: AppTheme.f(12.5,
                              weight: FontWeight.w700, color: d == today ? gc.text : gc.textSecondary, height: 1.3)),
                    ),
                  ]),
                ),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var x = 1.0; x < size.width - 4; x += 10) {
      canvas.drawLine(Offset(x, 1), Offset(x + 4, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
