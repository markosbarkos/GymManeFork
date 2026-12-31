part of '../nutrition_screen.dart';

String nutrientName(Nutrient v) => switch (v) {
      Nutrient.vitA => t.vitaminA,
      Nutrient.vitC => t.vitaminC,
      Nutrient.vitD => t.vitaminD,
      Nutrient.vitE => t.vitaminE,
      Nutrient.vitK => t.vitaminK,
      Nutrient.thiamin => t.vitaminB1,
      Nutrient.riboflavin => t.vitaminB2,
      Nutrient.niacin => t.vitaminB3,
      Nutrient.b6 => t.vitaminB6,
      Nutrient.folate => t.folateLabel,
      Nutrient.b12 => t.vitaminB12,
      Nutrient.calcium => t.calciumLabel,
      Nutrient.iron => t.ironLabel,
      Nutrient.magnesium => t.magnesiumLabel,
      Nutrient.phosphorus => t.phosphorusLabel,
      Nutrient.potassium => t.potassiumLabel,
      Nutrient.zinc => t.zincLabel,
      Nutrient.selenium => t.seleniumLabel,
    };

String _goodDoes(Good g) => switch (g) {
      Good.protein => t.goodProtein,
      Good.fibre => t.goodFibre,
      Good.fats => t.goodFats,
      Good.vitA => t.goodVitA,
      Good.vitC => t.goodVitC,
      Good.vitD => t.goodVitD,
      Good.vitE || Good.selenium => t.goodCells,
      Good.vitK => t.goodVitK,
      Good.thiamin => t.goodB1,
      Good.riboflavin || Good.niacin || Good.b6 => t.goodEnergy,
      Good.folate || Good.b12 || Good.iron => t.goodBlood,
      Good.calcium || Good.phosphorus => t.goodBones,
      Good.magnesium => t.goodMagnesium,
      Good.potassium => t.goodPotassium,
      Good.zinc => t.goodZinc,
    };

String _whyText(List<GoodPart> parts) => [
      for (final (:good, :from) in goodThings(parts, need: fit.vitalGoal))
        if (switch (good) {
          Good.protein => sentenceCase(t.macroProtein),
          Good.fibre => t.fiberLabel,
          Good.fats => t.goodFatsName,
          _ => nutrientName(good.nutrient!),
        } case final what)
          from.isEmpty ? t.goodIts(_lowerFirst(what), _goodDoes(good)) : t.goodFrom(what, from, _goodDoes(good)),
    ].join(' ');

String whyFood(FoodItem f) {
  if (f.isLibrary) return FoodLibrary.byId(f.id)?.why ?? '';
  return _whyText([('', f.byWeight && f.portionGrams > 0 ? f.macros * (f.portionGrams / f.grams) : f.macros)]);
}

String whyRecipe(Recipe r, [List<FoodEntry>? eaten]) {
  final items = eaten ?? r.items;
  final dish = r.id.startsWith(kDishPrefix) ? FoodLibrary.dish(r.id.substring(kDishPrefix.length)) : null;
  if (dish != null && dish.why.isNotEmpty) {
    final own = fit.dishRecipe(dish).items;
    final same = own.length == items.length &&
        [for (final (i, e) in own.indexed) e.foodId == items[i].foodId && (e.totalGrams - items[i].totalGrams).abs() < 1]
            .every((x) => x);
    if (same) return dish.why;
  }
  return _whyText([
    for (final e in items) (eatenInText(e.name, food: FoodLibrary.byId(e.foodId), grams: e.totalGrams), e.total),
  ]);
}

String _lowerFirst(String s) => s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

String _vitalUnit(Nutrient v) => v.micrograms ? 'µg' : 'mg';

Color _shareColor(GymColors gc, double share) => share >= 2 / 3
    ? gc.sage
    : share >= 1 / 3
        ? gc.warn
        : gc.accent;

String _share(double share, {bool more = false}) => '${(share * 100).round()}%${more ? '\u2060+' : ''}';

List<(Nutrient, double)> _richIn(Macros m, {int count = 3}) {
  if (!m.hasMicros && !m.hasMinerals) return const [];
  final all = [
    for (final v in Nutrient.values)
      if (fit.vitalGoal(v) > 0) (v, vitalIn(m, v) / fit.vitalGoal(v)),
  ].where((x) => x.$2 >= 0.1).toList()
    ..sort((a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$1.index.compareTo(b.$1.index));
  return all.take(count).toList();
}

List<String> _lowToday() {
  final day = fit.nutritionDay;
  if (!fit.trackerOn(Tracker.vitamins) || fit.vitalsCoverage(day).known == 0) return const [];
  final gaps = fit.vitalGapsOn(day);
  return [
    for (final (v, share) in fit.lowVitals(day, count: Nutrient.values.length))
      if (share < 0.5 && !vitalGapIn(gaps, v)) _lowerFirst(nutrientName(v)).replaceAll('\u00a0', ' '),
  ].take(4).toList();
}

String _richLine(Macros m) =>
    [for (final (v, share) in _richIn(m)) '${nutrientName(v)} ${_share(share, more: vitalGap(m, v))}'].join('  ·  ');

class _VitalBar extends StatelessWidget {
  const _VitalBar({required this.share, required this.color});

  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: share.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: v, minHeight: 6, backgroundColor: _key(context.gc), color: color),
        ),
      );
}

class _VitalRow extends StatelessWidget {
  const _VitalRow({required this.nutrient, required this.share, this.amount, this.photo = true, this.more = false});

  final Nutrient nutrient;
  final double share;
  final String? amount;
  final bool photo;
  final bool more;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final name = nutrientName(nutrient);
    final color = _shareColor(gc, share);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [
        if (photo) ...[
          SizedBox(
            width: 40,
            height: 40,
            child: Center(child: FoodSticker(photo: nutrient.photo, name: name, size: 38, tilt: false, shadow: false)),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            LayoutBuilder(builder: (context, box) {
              final tight = box.maxWidth < 200 * MediaQuery.textScalerOf(context).scale(1);
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    flex: 3,
                    child: Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(tight ? 14 : 15, weight: FontWeight.w800, color: gc.text)),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 2,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: RollingText(amount ?? _share(share, more: more),
                          style: AppTheme.f(tight ? 11.5 : 13, weight: FontWeight.w600, color: gc.textSecondary)),
                    ),
                  ),
                ],
              );
            }),
            const SizedBox(height: 7),
            _VitalBar(share: share, color: color),
          ]),
        ),
      ]),
    );
  }
}

class _RichInCard extends StatelessWidget {
  const _RichInCard({required this.of});

  final Macros of;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final rich = _richIn(of, count: 6);
    if (rich.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: _box(gc),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.vitaminsTitle, style: AppTheme.f(16, weight: FontWeight.w800, color: gc.text)),
        const SizedBox(height: 6),
        for (final (v, share) in rich) _VitalRow(nutrient: v, share: share, photo: false, more: vitalGap(of, v)),
      ]),
    );
  }
}

Future<void> showVitaminsSheet(BuildContext context) => _sheet<void>(context, (context) {
      final gc = context.gc;
      return AnimatedBuilder(
        animation: fit,
        builder: (context, _) {
          final day = fit.nutritionDay;
          final total = fit.totalOn(day);
          final cover = fit.vitalsCoverage(day);
          final gaps = fit.vitalGapsOn(day);
          final pick = fit.nutritionOnToday ? fit.vitalHelp(day) : null;
          Widget group(String title, Iterable<Nutrient> list) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 8), child: _kicker(gc, title.toUpperCase())),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 8, 16, 8),
                    decoration: _box(gc),
                    child: Column(children: [
                      for (final v in list)
                        _VitalRow(
                          nutrient: v,
                          share: vitalIn(total, v) / fit.vitalGoal(v),
                          amount: '${vitalAmount(vitalIn(total, v))}${vitalGapIn(gaps, v) ? '+' : ''} / '
                              '${vitalAmount(fit.vitalGoal(v))} ${_vitalUnit(v)}',
                        ),
                    ]),
                  ),
                ],
              );
          return _sheetFrame(context, [
            SheetTitle(t.vitaminsTitle, subtitle: fit.nutritionOnToday ? t.nutritionToday : t.longDate(day)),
            const SizedBox(height: 18),
            if (pick != null) ...[
              _PickRow(
                recipe: pick.$2,
                title: t.vitaminsLow(_lowerFirst(nutrientName(pick.$1))),
                detail: t.vitaminsHelps(pick.$2.name),
              ),
              const SizedBox(height: 10),
            ],
            group(t.vitaminsGroup, Nutrient.values.where((v) => !v.mineral)),
            const SizedBox(height: 18),
            group(t.mineralsGroup, Nutrient.values.where((v) => v.mineral)),
            if (cover.known < cover.total) ...[
              const SizedBox(height: 12),
              Text(t.vitaminsCoverage(cover.known, cover.total),
                  textAlign: TextAlign.center,
                  style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textTertiary, height: 1.35)),
            ],
          ]);
        },
      );
    });
