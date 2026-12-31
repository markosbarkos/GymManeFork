import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/desktop.dart';
import '../l10n/l10n.dart';
import '../models/nutrition.dart';
import '../services/food_good.dart';
import '../services/food_library.dart';
import '../services/food_measure.dart';
import '../services/kitchen.dart';
import '../services/meal_ai.dart';
import '../services/report_content.dart' show dayHasMore, dayMarkdown;
import '../services/media_store.dart';
import '../services/shake_mix.dart';
import '../services/sticker_cutout.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/entrance.dart';
import '../widgets/charts.dart';
import '../widgets/dialogs.dart';
import '../widgets/glass.dart';
import '../widgets/home_folder.dart';
import '../widgets/keyboard_guard.dart';
import '../widgets/line_tile.dart';
import '../widgets/look_kit.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/nutrition_art.dart';
import '../widgets/paste_back.dart';
import '../widgets/photo_source_sheet.dart';
import '../widgets/rolling_text.dart';
import '../widgets/cutout_editor.dart';
import '../widgets/ruler_picker.dart';
import '../widgets/tones.dart';
import '../widgets/ui_kit.dart';
import '../widgets/when_row.dart';
import '../services/file_share.dart';
import '../services/health_steps.dart';
import '../services/community_apps.dart';
import 'plan_import_sheet.dart' show pickTextFile;
import 'progress_screen.dart' show showBodyweightSheet, showLogBodyweightSheet;

part 'nutrition/cards.dart';
part 'nutrition/day.dart';
part 'nutrition/prep.dart';
part 'nutrition/settings.dart';
part 'nutrition/meals.dart';
part 'nutrition/food.dart';
part 'nutrition/plans.dart';
part 'nutrition/ai.dart';
part 'nutrition/fasting.dart';
part 'nutrition/kitchen.dart';
part 'nutrition/vitamins.dart';

String mealInSentence(Meal m) {
  final name = mealName(m);
  if ((fit.slotOf(m)?.name ?? '').isNotEmpty) return name;
  return name.toLowerCase();
}

String mealName(Meal m) => fit.mealLabel(m);

IconData _mealIcon(Meal m) => switch (m) {
      Meal.breakfast => PhosphorIconsRegular.coffee,
      Meal.lunch => PhosphorIconsRegular.forkKnife,
      Meal.dinner => PhosphorIconsRegular.bowlFood,
      Meal.snacks => PhosphorIconsRegular.cookie,
      _ => PhosphorIconsRegular.bowlSteam,
    };

String _g(double v) => fmt((v * 10).round() / 10);

String _unitOf(bool liquid) => liquid ? 'ml' : 'g';

double _ozOf(bool liquid) => liquid ? 29.5735 : 28.3495;

double _snapAmt(double grams, bool liquid) =>
    fit.isLb ? (grams / _ozOf(liquid) * 2).round() / 2 * _ozOf(liquid) : grams;

String _amtUnit(bool liquid) => fit.isLb ? (liquid ? 'fl oz' : 'oz') : _unitOf(liquid);

String _amount(double grams, bool liquid) => fit.amountLabel(grams, liquid);

String _energy(num kcal) => '${fit.energyOf(kcal)} ${fit.energyUnit}';

String _kcalOf(Macros m) => fit.energyText(m);

Macros _sum(Iterable<FoodEntry> items) => items.fold(Macros.zero, (s, e) => s + e.total);

String portionName(PortionKind k, [int n = 1]) => switch (k) {
      PortionKind.unit => t.portionUnit(n),
      PortionKind.slice => t.portionSlice(n),
      PortionKind.scoop => t.portionScoop(n),
      PortionKind.tbsp => t.portionTbsp(n),
      PortionKind.tsp => t.portionTsp(n),
      PortionKind.cup => t.portionCup(n),
      PortionKind.glass => t.portionGlass(n),
    };

String _servingLine(FoodEntry e, FoodItem? food) => fit.servingLabel(e);

Future<void> _copyDay(BuildContext context) async {
  final gc = context.gc;
  final day = fit.nutritionDay;
  final food = fit.entriesOn(day).isNotEmpty || fit.waterOn(day) > 0;
  final more = dayHasMore(day);
  if (!food && !more) {
    showNotchToast(context, t.nothingLogged, icon: PhosphorIconsRegular.copy, accent: gc.textSecondary);
    return;
  }
  final full = food && more
      ? await _sheet<bool>(
          context,
          (sheet) => _sheetFrame(sheet, [
            SheetTitle(t.nutritionCopyDay),
            const SizedBox(height: 16),
            OptionGroup([
              OptionItem(t.nutritionCopyFood,
                  icon: PhosphorIconsRegular.forkKnife,
                  detail: t.nutritionCopyFoodHint,
                  onTap: () => Navigator.of(sheet).pop(false)),
              OptionItem(t.nutritionCopyAll,
                  icon: PhosphorIconsRegular.calendarDots,
                  detail: t.nutritionCopyAllHint,
                  onTap: () => Navigator.of(sheet).pop(true)),
            ]),
          ]))
      : more;
  if (full == null || !context.mounted) return;
  HapticFeedback.lightImpact();
  await Clipboard.setData(ClipboardData(text: dayMarkdown(day, full: full)));
  if (!context.mounted) return;
  showNotchToast(context, t.copiedDone, subtitle: _dayName(day), icon: PhosphorIconsRegular.copy, accent: gc.accent);
}

final _tapped = <String, DateTime>{};

bool _again(String what) {
  final now = DateTime.now(), last = _tapped[what];
  _tapped[what] = now;
  return last != null && now.difference(last).inMilliseconds.abs() < 600;
}

String _dayName(DateTime day) {
  final today = todayDate();
  if (day == today) return t.nutritionToday;
  if (day == shiftDays(today, -1)) return t.nutritionYesterday;
  return t.longDate(day);
}

class NutritionScreen extends StatefulWidget {
  const NutritionScreen({super.key});

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  @override
  void initState() {
    super.initState();
    FoodLibrary.load().then((_) {
      if (!mounted) return;
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) => _warm());
    });
  }

  void _warm() {
    if (!mounted) return;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final photos = <(String, double)>[
      for (final c in FoodCat.values) (catPhoto(c), 46),
      for (final f in fit.foodsByUse.take(8)) (f.photo, 62),
      for (final f in fit.recentLibraryFoods.take(8)) (f.photo, 62),
    ];
    for (final (photo, size) in photos) {
      if (!isAssetPhoto(photo)) continue;
      precacheImage(ResizeImage(AssetImage(assetOfPhoto(photo)), width: (size * dpr).round()), context);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool on(Tracker x) => fit.trackerOn(x);
    final planned = on(Tracker.plans) ? fit.planOn(fit.nutritionDay) : null;
    final header = TabHead(t.nutrition, note: fit.nutritionOnToday ? null : _dayName(fit.nutritionDay), keys: [
      TopKey(PhosphorIconsBold.dotsThree, label: t.moreOptions, onTap: () => showNutritionMore(context)),
    ]);
    final hero = on(Tracker.calories) || on(Tracker.protein) || on(Tracker.carbs) || on(Tracker.fat);
    final top = <Widget>[
      if (hero) _HeroCard(),
      const _SearchBar(),
    ];
    final food = <Widget>[
      if (planned != null && planned.items.isNotEmpty) _TodayPlanCard(plan: planned),
      _DayMeals(),
    ];
    Widget stack(List<Widget> cards) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, card) in cards.indexed) ...[if (i > 0) const SizedBox(height: 10), card],
        ]);
    if (DesktopScope.of(context)) {
      return RiseScope(
        id: 'nutrition',
        child: SingleChildScrollView(
          key: const PageStorageKey('nutrition'),
          clipBehavior: Clip.none,
          padding: const EdgeInsets.fromLTRB(32, 30, 32, 48),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Rise(index: 0, child: header),
            const SizedBox(height: 16),
            Rise(index: 1, child: _WeekStrip()),
            const SizedBox(height: 18),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Rise(index: 2, child: stack([...top, _DayTiles()]))),
              const SizedBox(width: 20),
              Expanded(child: Rise(index: 3, child: stack(food))),
            ]),
          ]),
        ),
      );
    }
    final cards = [header, _WeekStrip(), ...top, ...food, _DayTiles()];
    return RiseScope(
      id: 'nutrition',
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          key: const PageStorageKey('nutrition'),
          clipBehavior: Clip.none,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 112),
          child: stack([for (final (i, card) in cards.indexed) Rise(index: i, child: card)]),
        ),
      ),
    );
  }
}

List<(String, String)> _plateOf(Iterable<FoodEntry> items) => [
      for (final e in [...items]..sort((a, b) => b.shownGrams.compareTo(a.shownGrams))) (fit.photoForEntry(e), e.name),
    ];

Widget _kicker(GymColors gc, String text) =>
    Text(text, style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4));

class _WeekStrip extends StatefulWidget {
  const _WeekStrip();

  @override
  State<_WeekStrip> createState() => _WeekStripState();
}

class _WeekStripState extends State<_WeekStrip> {
  static const _back = 1040;

  late final PageController _pages = PageController(initialPage: _pageOf(fit.nutritionDay), keepPage: false);
  bool _moving = false;

  DateTime get _today => todayDate();

  DateTime _startOf(DateTime day) => shiftDays(day, -((day.weekday - fit.weekStartDay + 7) % 7));

  int _pageOf(DateTime day) => _back + daysBetween(_startOf(_today), _startOf(day)) ~/ 7;

  DateTime _weekAt(int page) => shiftDays(_startOf(_today), (page - _back) * 7);

  int get _lastPage => _pageOf(shiftDays(_today, NutritionState.kNutritionDaysAhead));

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  bool _settled(ScrollNotification n) {
    if (n is ScrollStartNotification && n.dragDetails != null) _moving = true;
    if (n is! ScrollEndNotification || !_moving) return false;
    _moving = false;
    final page = (_pages.page ?? _pages.initialPage.toDouble()).round();
    final shift = page - _pageOf(fit.nutritionDay);
    if (shift != 0) {
      HapticFeedback.selectionClick();
      fit.setNutritionDay(shiftDays(fit.nutritionDay, shift * 7));
    }
    return false;
  }

  void _follow() {
    if (_moving || !_pages.hasClients) return;
    final want = _pageOf(fit.nutritionDay);
    final at = _pages.page?.round() ?? want;
    if (at == want) return;
    if ((at - want).abs() > 1) {
      _pages.jumpToPage(want);
    } else {
      _pages.animateToPage(want, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _follow();
    });
    final last = shiftDays(_today, NutritionState.kNutritionDaysAhead);
    return SizedBox(
      height: 62,
      child: ClipRect(
        clipper: const _SidesOnly(),
        child: NotificationListener<ScrollNotification>(
          onNotification: _settled,
          child: PageView.builder(
            controller: _pages,
            itemCount: _lastPage + 1,
            clipBehavior: Clip.none,
            itemBuilder: (context, page) {
              final start = _weekAt(page);
              return _WeekRow(days: [for (var i = 0; i < 7; i++) shiftDays(start, i)], today: _today, last: last);
            },
          ),
        ),
      ),
    );
  }
}

class _SidesOnly extends CustomClipper<Rect> {
  const _SidesOnly();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, -40, size.width, size.height + 40);

  @override
  bool shouldReclip(_SidesOnly oldClipper) => false;
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({required this.days, required this.today, required this.last});

  final List<DateTime> days;
  final DateTime today;
  final DateTime last;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Row(
      children: [
        for (final d in days)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: d.isAfter(last) ? null : () => fit.setNutritionDay(d),
              child: Column(children: [
                SizedBox(
                  height: 17,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      d == today ? t.nutritionToday : t.weekdayInitial(d.weekday),
                      maxLines: 1,
                      style: d == today
                          ? AppTheme.f(12.5, weight: FontWeight.w800, color: gc.text)
                          : AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 0.6),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                _DayDot(day: d, selected: d == fit.nutritionDay, future: d.isAfter(today)),
              ]),
            ),
          ),
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.day, required this.selected, required this.future});

  final DateTime day;
  final bool selected;
  final bool future;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    const size = 38.0;
    final pct = fit.kcalPctOn(day);
    final ringColor = pct > 1.1
        ? gc.danger
        : pct >= 0.9
            ? gc.sage
            : gc.accent;
    final label = Text('${day.day}',
        style: AppTheme.f(13,
            weight: FontWeight.w800, color: selected ? gc.onEmber : (future ? gc.textTertiary : gc.text)));
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: selected ? gc.ember : Colors.transparent,
        shape: BoxShape.circle,
        boxShadow: selected ? [BoxShadow(color: gc.emberShadow, blurRadius: 10, offset: const Offset(0, 3))] : null,
      ),
      child: selected || future
          ? Center(child: label)
          : Stack(alignment: Alignment.center, children: [
              GoalRing(pct: (pct * 100).clamp(0, 100).toDouble(), size: size, color: ringColor),
              label,
            ]),
    );
  }
}

Widget _sheetBox(BuildContext context, Widget Function(EdgeInsets side) inside,
    {double heightFactor = 0, double most = 0.88}) {
  final pad = sheetPad(context, bottom: 18);
  return Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * most),
      height: heightFactor > 0 ? MediaQuery.of(context).size.height * heightFactor : null,
      padding: EdgeInsets.only(top: pad.top, bottom: pad.bottom),
      decoration: sheetDecoration(context.gc),
      child: ClipRect(
        clipper: const _SidesOnly(),
        child: inside(EdgeInsets.only(left: pad.left, right: pad.right)),
      ),
    ),
  );
}

Widget _sheetFrame(BuildContext context, List<Widget> children, {double heightFactor = 0, double most = 0.88}) =>
    _sheetBox(
      context,
      (side) => SheetScroll(
        padding: side,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [const SheetHandle(), const SizedBox(height: 16), ...children],
        ),
      ),
      heightFactor: heightFactor,
      most: most,
    );

Widget _sheetSlivers(BuildContext context, ScrollController scroll, List<Widget> slivers) => _sheetBox(
      context,
      (side) => ScrollFade(
        controller: scroll,
        child: CustomScrollView(
          controller: scroll,
          shrinkWrap: true,
          slivers: [
            const SliverToBoxAdapter(
              child: Column(mainAxisSize: MainAxisSize.min, children: [SheetHandle(), SizedBox(height: 16)]),
            ),
            for (final sliver in slivers) SliverPadding(padding: side, sliver: sliver),
          ],
        ),
      ),
    );

Future<T?> _sheet<T>(BuildContext context, WidgetBuilder builder, {Place place = Place.food}) => showAppSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      place: place,
      builder: (_) => _OneAway(child: _LiveSheet(builder: builder)),
    );

class _OneAway extends StatefulWidget {
  const _OneAway({required this.child});

  final Widget child;

  static void tap(BuildContext context, VoidCallback act) =>
      context.findAncestorStateOfType<_OneAwayState>()!._act(act);

  @override
  State<_OneAway> createState() => _OneAwayState();
}

class _OneAwayState extends State<_OneAway> {
  Timer? _still;

  void _act(VoidCallback act) {
    if (_still != null) return;
    act();
    if (!mounted) return;
    setState(() => _still = Timer(const Duration(milliseconds: 400), () => setState(() => _still = null)));
  }

  @override
  void dispose() {
    _still?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _still == null,
        child: AbsorbPointer(absorbing: _still != null, child: widget.child),
      );
}

BoxDecoration _box(GymColors gc, [double radius = 28]) =>
    BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(radius));

class _LiveSheet extends StatefulWidget {
  const _LiveSheet({required this.builder});

  final WidgetBuilder builder;

  @override
  State<_LiveSheet> createState() => _LiveSheetState();
}

class _LiveSheetState extends State<_LiveSheet> {
  @override
  void initState() {
    super.initState();
    fit.addListener(_changed);
  }

  @override
  void dispose() {
    fit.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    if (ModalRoute.isCurrentOf(context) ?? true) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    ModalRoute.isCurrentOf(context);
    return widget.builder(context);
  }
}

Widget _macroSummary(BuildContext context, Macros m) {
  final gc = context.gc;
  Widget cell(String label, String value, Color color) => Expanded(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: FitText(value, style: AppTheme.f(17, weight: FontWeight.w800, color: color)),
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: FitText(label, style: AppTheme.f(9.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 0.9)),
          ),
        ]),
      );
  return Container(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
    decoration: _box(gc, 24),
    child: Column(children: [
      Row(children: [
        cell(fit.energyUnit.toUpperCase(), '${fit.energyMark(m)}${fit.energyOf(m.kcal)}', gc.text),
        cell(t.macroProtein, '${_g(m.protein)} g', gc.protein),
        cell(t.macroCarbs, '${_g(m.carbs)} g', gc.carbs),
        cell(t.macroFat, '${_g(m.fat)} g', gc.fat),
      ]),
      if (m.hasExtras) ...[
        const SizedBox(height: 10),
        Text(_extrasLine(m),
            textAlign: TextAlign.center,
            style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textSecondary)),
      ],
      if (fit.trackerOn(Tracker.vitamins) && _richIn(m).isNotEmpty) ...[
        SizedBox(height: m.hasExtras ? 4 : 10),
        Text(_richLine(m),
            textAlign: TextAlign.center, style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.sage)),
      ],
    ]),
  );
}

void _loggedToast(BuildContext context, FoodEntry e) {
  HapticFeedback.lightImpact();
  final day = dayOf(e.at);
  final today = todayDate();
  final when = day == fit.nutritionDay
      ? null
      : day == shiftDays(today, 1)
          ? t.tomorrow
          : day == today
              ? t.nutritionToday
              : t.longDate(day);
  showNotchToast(
    context,
    t.loggedToast(mealInSentence(e.meal)),
    subtitle: e.name.isEmpty && when == null ? null : [if (e.name.isNotEmpty) e.name, ?when].join(' · '),
    icon: PhosphorIconsFill.forkKnife,
    accent: context.gc.accent,
    action: t.undo,
    onTap: () => fit.removeEntry(e.id),
  );
}
