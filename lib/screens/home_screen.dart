import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'history_screen.dart';
import '../widgets/body_map.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/desktop.dart';
import '../widgets/medal.dart' show Medal;
import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../models/workout.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/charts.dart';
import '../widgets/day_off_sheet.dart';
import '../widgets/entrance.dart';
import '../widgets/exercise_media.dart';
import '../widgets/glass.dart';
import '../widgets/home_folder.dart';
import '../widgets/recovery_art.dart';
import 'routes_screen.dart';
import '../widgets/routine_folder.dart';
import '../widgets/scroll_away.dart';
import '../widgets/sleep_sheet.dart' show sleepTime;
import '../widgets/steps_card.dart';
import '../services/health_metrics.dart';
import '../services/health_steps.dart';
import '../widgets/health_cards.dart';
import '../widgets/svg_icon.dart';
import '../widgets/ui_kit.dart';
import '../widgets/snow.dart';
import '../widgets/year_card.dart';
import 'progress_screen.dart';
import 'routines_screen.dart';
import 'start_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final recommended = fit.recommendedExercises(8);
    final routines = fit.routinesByLastDone;
    if (DesktopScope.of(context)) return _desktop(context, gc, routines, recommended);

    return RiseScope(
      id: 'home',
      child: SafeArea(
      bottom: false,
      child: ListView(
        key: const PageStorageKey('home'),
        clipBehavior: Clip.none,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 116),
        children: riseAll([
            _topBar(gc, size: 26),
            const SizedBox(height: 18),
            if (fit.showFocus || fit.todayRoutine?.exerciseIds.isNotEmpty == true) ...[
              ScrollAway(radius: 26, child: _cap(_hero(context, gc, plain: true), 9, radius: 26, from: 0.5, depth: 0.9)),
            ],
            if (fit.photoDue) ...[
              const SizedBox(height: 12),
              _away(_photoNudge(gc)),
            ],
            ..._phoneBlocks(context, gc, routines, recommended),
          ]),
      ),
      ),
    );
  }

  Widget _desktop(BuildContext context, GymColors gc, List<Routine> routines, List<Exercise> recommended) {
    Medal.warm(context);
    final blocks = _blockMap(context, gc, routines, recommended);
    Widget one(List<Widget> b) =>
        b.length == 1 ? b.single : Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: b);
    final year = fit.heatmapYear;
    const slots = {'weekdays': 1, 'routines': 1, 'folders': 0, 'week': 2, 'nutrition': 2, 'steps': 2, 'activity': 2, 'recovery': 2, 'routes': 2};
    final hero = fit.showFocus || fit.todayRoutine?.exerciseIds.isNotEmpty == true;
    bool shown(String id) => blocks[id]?.isNotEmpty ?? false;
    final fixed = hero &&
        listEquals(fit.homeOrderShown, kHomeBlocks) &&
        const ['weekdays', 'week', 'routines', 'folders', 'nutrition', 'activity'].every(shown);
    final tiles = <Widget>[];
    final wraps = <Widget Function(Widget)>[];
    void add(Widget w, Widget Function(Widget) wrap) {
      tiles.add(w);
      wraps.add(wrap);
    }
    if (hero) add(_cap(_hero(context, gc), 9, radius: 26, from: 0.5, depth: 0.9), (c) => FlowSlot(column: fixed ? 0 : null, child: c));
    if (fit.photoDue) add(_photoNudge(gc), (c) => FlowSlot(column: fixed ? 0 : null, child: c));
    final ids = fixed
        ? [
            for (final id in fit.homeOrderShown)
              if (id != 'recommended' && id != 'activity') id,
            if (!year) 'activity',
            'recommended',
            if (year) 'activity',
          ]
        : fit.homeOrderShown;
    for (final id in ids) {
      if (blocks[id] case final b? when b.isNotEmpty) {
        add(one(b), switch (id) {
          'recommended' => year ? (c) => FlowWide(child: c) : (c) => FlowSlot(span: 2, child: c),
          'activity' when year => (c) => FlowWide(child: c),
          _ => fixed
              ? (c) => FlowSlot(column: slots[id], lift: id == 'week' ? 44 : 0, child: c)
              : (c) => FlowSlot(child: c),
        });
      }
    }
    final risen = riseAll(tiles, from: 1);
    return RiseScope(
      id: 'home',
      child: SingleChildScrollView(
        key: const PageStorageKey('home'),
        clipBehavior: Clip.none,
        padding: const EdgeInsets.fromLTRB(32, 30, 32, 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Rise(index: 0, child: _topBar(gc)),
            const SizedBox(height: 26),
            CardFlow(minColumn: 340, gap: 22, children: [
              for (var i = 0; i < risen.length; i++) wraps[i](risen[i]),
            ]),
            if (fit.sessions.isNotEmpty) ...[
              const SizedBox(height: 30),
              Rise(index: risen.length + 1, child: _lastWorkouts(gc)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _lastWorkouts(GymColors gc) {
    final last = [...fit.sessions]..sort((a, b) => b.day.compareTo(a.day));
    final shown = last.take(3).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _heading(gc, t.historyTitle, onMore: fit.goHistory),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, box) {
        final n = CardFlow.columnsFor(box.maxWidth, minColumn: 340, gap: 22);
        final items = shown.take(n).toList();
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < n; i++) ...[
            if (i > 0) const SizedBox(width: 22),
            Expanded(child: i < items.length ? WorkoutHistoryCard(session: items[i]) : const SizedBox.shrink()),
          ],
        ]);
      }),
    ]);
  }

  Widget _pairedFolders() => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: HomeFolder(
              title: _tc(t.recoveryTitle),
              detail: t.recoveryHomeDetail(((fit.recoveryWeek.heat + fit.recoveryWeek.cold + fit.recoveryWeek.breath) / 60).round()),
              peek: const RecoveryPeek(compact: true),
              badge: BetaTag(t.sectionBeta, small: true),
              onTap: fit.goRecovery,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: HomeFolder(
              title: _tc(t.routesBeta),
              detail: routesHomeDetail(),
              peek: const RoutesPeek(compact: true),
              badge: BetaTag(t.sectionBeta, small: true),
              onTap: fit.goRoutes,
            ),
          ),
        ],
      );

  Map<String, List<Widget>> _blockMap(
      BuildContext context, GymColors gc, List<Routine> routines, List<Exercise> recommended) {
    final pair = fit.recoveryOn && fit.routesOn;
    final order = fit.homeOrderShown;
    final pairFirst = order.indexOf('recovery') <= order.indexOf('routes') ? 'recovery' : 'routes';
    return <String, List<Widget>>{
      'weekdays': [_away(_weekCard(context, gc))],
      'steps': [
            if (fit.stepsOn && fit.stepsAvailable) _away(StepsCard()),
      ],
      'week': [
            if (fit.showWeekStats) ...[
              _section(gc, t.thisWeek, null, _weekStats(context, gc)),
            ],
      ],
      'routines': [
            if (fit.showRoutineRow && routines.isNotEmpty) ...[
              _section(gc, t.routines, fit.goRoutines, LayoutBuilder(
                builder: (context, box) => SizedBox(
                  height: routineFolderHeight(context),
                  child: ListView.separated(
                    key: const PageStorageKey('home-routines'),
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    itemCount: routines.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => SizedBox(
                      width: (box.maxWidth - 12) / 2,
                      child: RoutineFolder(
                        routine: routines[i],
                        lastDone: true,
                        onMenu: () => showRoutineMenu(context, routines[i]),
                      ),
                    ),
                  ),
                ),
              )),
            ],
      ],
      'activity': [
            _section(gc, t.activityLabel, fit.goProgress, SoftCard(
              radius: 22,
              borderColor: Colors.transparent,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
              child: fit.heatmapYear
                  ? HeatmapYear(
                      levels: fit.heatmapShown,
                      firstDay: fit.heatmapShownDate(0),
                      weekdays: fit.heatmapLabels,
                      onTapDay: (i) => showDaySheet(context, fit.heatmapShownDate(i)),
                    )
                  : Heatmap(
                      levels: fit.heatmapWeeks,
                      firstDay: fit.heatmapWeekDate(0),
                      labels: fit.heatmapLabels,
                      onTapDay: (i) => showDaySheet(context, fit.heatmapWeekDate(i)),
                    ),
            )),
      ],
      'recommended': [
            if (fit.showRecommended && recommended.isNotEmpty) ...[
              _section(gc, t.recommended, fit.goExercises, SizedBox(
                height: 158,
                child: ListView.separated(
                  key: const PageStorageKey('home-recommended'),
                  scrollDirection: Axis.horizontal,
                  itemCount: recommended.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _recCard(gc, recommended[i]),
                ),
              )),
            ],
      ],
      'folders': [
            _away(Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: HomeFolder(
                    title: _tc(t.routines),
                    detail: t.routineCount(fit.activeRoutines.length),
                    peek: const RoutinesPeek(),
                    onTap: fit.goRoutines,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: HomeFolder(
                    title: _tc(t.tools),
                    detail: t.calculatorsInside,
                    peek: const ToolsPeek(),
                    onTap: fit.goTools,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: HomeFolder(
                    title: _tc(t.journal),
                    detail: t.noteCount(fit.notes.length),
                    peek: const NotesPeek(),
                    onTap: fit.goNotes,
                  ),
                ),
              ],
            ), dim: 0),
      ],
      'nutrition': [
            if (fit.nutritionBeta) ...[
              HomeFolder(
                title: _tc(t.nutrition),
                detail: _nutritionDetail,
                peek: const NutritionPeek(),
                onTap: fit.goNutrition,
              ),
            ],
      ],
      'recovery': [
            if (pair && pairFirst == 'recovery') _pairedFolders()
            else if (fit.recoveryOn && !pair)
              HomeFolder(
                title: _tc(t.recoveryTitle),
                detail: fit.recoveryWeek.sessions == 0
                    ? t.recoverySettingHint
                    : t.recoveryHomeDetail(((fit.recoveryWeek.heat + fit.recoveryWeek.cold + fit.recoveryWeek.breath) / 60).round()),
                peek: const RecoveryPeek(),
                badge: BetaTag(t.sectionBeta, small: true),
                onTap: fit.goRecovery,
              ),
      ],
      'routes': [
            if (pair && pairFirst == 'routes') _pairedFolders()
            else if (fit.routesOn && !pair)
              HomeFolder(
                title: _tc(t.routesBeta),
                detail: routesHomeDetail(),
                peek: const RoutesPeek(),
                badge: BetaTag(t.sectionBeta, small: true),
                onTap: fit.goRoutes,
              ),
      ],
    };
  }

  Widget _away(Widget child, {double dim = 0.45}) => ScrollAway(radius: 22, dim: dim, child: child);

  Widget _section(GymColors gc, String title, VoidCallback? onMore, Widget child) => _away(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading(gc, title, onMore: onMore),
            const SizedBox(height: 14),
            child,
          ],
        ),
        dim: 0,
      );

  Widget _topBar(GymColors gc, {double size = 30}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_todayLabel().toUpperCase(),
                  style: AppTheme.f(10.5,
                      weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(t.longDate(todayDate()),
                    maxLines: 1,
                    style: AppTheme.f(size, weight: FontWeight.w800, color: gc.text, letterSpacing: -0.8, height: 1.1)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (yearPillYear() case final year?) ...[
          YearPill(year: year),
          const SizedBox(width: 12),
        ],
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: fit.goProgress,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(100)),
            child: Row(
              children: [
                SvgPathIcon(Ic.flame, size: 15, color: gc.accent),
                const SizedBox(width: 6),
                Text('${fit.currentStreak}',
                    style: AppTheme.f(14, weight: FontWeight.w800, color: gc.text)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _todayLabel() {
    if (!fit.festive) return t.today;
    final d = seasonNow();
    return switch ((d.month, d.day)) {
      (12, 24) => t.festiveEve,
      (12, 25) => t.festiveChristmas,
      (12, 31) => t.festiveNewYearsEve,
      (1, 1) => t.festiveNewYear,
      (1, 6) => t.festiveKings,
      _ => t.today,
    };
  }

  String _tc(String s) => titleCase(s);

  String get _nutritionDetail {
    final now = todayDate();
    final total = fit.totalOn(now);
    final water = fit.waterOn(now);
    if (total.isEmpty && water == 0) return t.nutritionHomeEmpty;
    return t.nutritionHomeDetail('${fit.energyOf(total.kcal)} ${fit.energyUnit}', total.protein.round());
  }

  Widget _heading(GymColors gc, String title, {VoidCallback? onMore}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onMore,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 4),
        child: SizedBox(
          height: 30,
          child: Row(
            children: [
              Text(titleCase(title),
                  style: AppTheme.f(13, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 0)),
              const Spacer(),
              if (onMore != null)
                Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(14)),
                  child: Text(t.healthSeeAll, style: AppTheme.f(12, weight: FontWeight.w700, color: gc.text)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, GymColors gc, {bool plain = false}) {
    final resting = fit.restingToday;
    final next = resting && !fit.rotating ? fit.nextPlannedAfter(todayDate()) : null;
    final rest = !resting ? null : next?.routine ?? fit.rotationUpcoming;
    final routine = fit.rotating ? rest ?? fit.todayRoutine : fit.todayRoutine;
    final focus = fit.suggestedFocus;
    final isRoutine = routine != null && routine.exerciseIds.isNotEmpty;
    final label = rest != null
        ? (fit.rotating ? t.rotationTitle : t.weeklyPlan)
        : isRoutine
            ? t.todaysRoutine
            : t.todaysFocus;
    final title = rest != null
        ? t.restDayShort
        : isRoutine
            ? fit.routineTitle(routine)
            : focus.title;
    final today = fit.routinesOn(todayDate());
    final done = rest == null && isRoutine && fit.pendingRoutinesOn(todayDate()).isEmpty;
    final logged = done ? fit.sessionsOn(todayDate()) : const <LoggedSession>[];
    final doneSession = logged.where((s) => s.routineId == routine!.id).firstOrNull ?? logged.firstOrNull;
    final subtitle = rest != null
        ? [
            t.rotationRestUpNext(fit.routineTitle(rest)),
            if (next != null)
              t.weekdayShort(next.day.weekday)
            else
              t.rotationPlace(fit.rotationStep + 1, fit.rotationSteps.length),
          ].join(' · ')
        : done
        ? t.routineDoneToday
        : isRoutine
        ? [
            t.exerciseCount(routine.exerciseIds.length),
            if (fit.rotating)
              t.rotationPlace(fit.rotationStep + 1, fit.rotationSteps.length)
            else if (today.length > 1)
              t.routineOfDay(today.indexOf(routine) + 1, today.length),
          ].join(' · ')
        : (fit.hasData
            ? '${focus.subtitle} · ${t.exerciseCount(fit.getFilteredExercises(focus.muscles).length)}'
            : t.firstSessionHint);

    final card = ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Container(
        decoration: BoxDecoration(
          color: gc.bgRaised,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Stack(
          children: [
            if (!plain) ...[
            Positioned(
              left: -52,
              top: 34,
              child: Container(
                width: 176,
                height: 176,
                decoration: BoxDecoration(color: gc.accentSoft, shape: BoxShape.circle),
              ),
            ),
            Positioned(
              left: 150,
              top: -44,
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(color: gc.emberSoft, shape: BoxShape.circle),
              ),
            ),
            Positioned(
              right: 4,
              top: 12,
              bottom: 76,
              child: Opacity(
                opacity: 0.6,
                child: Image.asset('assets/img/runner.png', fit: BoxFit.fitHeight),
              ),
            ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    if (done) ...[
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(color: gc.ember, shape: BoxShape.circle),
                        child: Center(child: SvgPathIcon(Ic.checkBold, size: 8, color: gc.onEmber)),
                      ),
                      const SizedBox(width: 7),
                    ],
                    if (rest != null) ...[
                      Icon(PhosphorIconsFill.bed, size: 14, color: gc.sage),
                      const SizedBox(width: 7),
                    ],
                    Text(label.toUpperCase(),
                        style: AppTheme.f(10.5,
                            weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
                  ]),
                  const SizedBox(height: 9),
                  Padding(
                    padding: EdgeInsets.only(right: plain ? 0 : 96),
                    child: Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(plain ? 27 : 30,
                            weight: FontWeight.w800, color: gc.text, height: 1.1)),
                  ),
                  const SizedBox(height: 7),
                  Row(children: [
                    if (isRoutine && rest == null && fit.showMiniBody) ...[
                      MiniBody(sets: fit.routineMuscleSets(routine), height: 38),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: Text(subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary)),
                    ),
                    if (doneSession != null) ...[
                      const SizedBox(width: 4),
                      Icon(PhosphorIconsBold.caretRight, size: 12, color: gc.textTertiary),
                    ],
                  ]),
                  const SizedBox(height: 18),
                  Row(children: [
                    Expanded(
                      child: PrimaryButton(
                        label: rest != null
                            ? t.trainAnyway
                            : done
                                ? t.trainAgain
                                : t.startWorkout,
                        icon: Ic.play,
                        height: 52,
                        bg: done || rest != null ? gc.bgRaised2 : null,
                        fg: done || rest != null ? gc.text : null,
                        onTap: next != null
                            ? () => showStartSheet(context)
                            : isRoutine
                                ? () => fit.startRoutine(routine)
                                : fit.startFocusWorkout,
                      ),
                    ),
                    if (isRoutine && !done && rest == null) ...[
                      const SizedBox(width: 10),
                      RoundAction(
                        label: t.moreOptions,
                        size: 52,
                        onTap: () => showTodayPlanMenu(context, routine),
                        child: Icon(PhosphorIconsBold.dotsThree, size: 22, color: gc.textSecondary),
                      ),
                    ],
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (doneSession == null) return card;
    return Pressable(scale: 0.98, onTap: () => fit.openWorkout(doneSession), child: card);
  }

  List<Widget> _phoneBlocks(BuildContext context, GymColors gc, List<Routine> routines, List<Exercise> recommended) {
    final old = _blockMap(context, gc, routines, recommended);
    final blocks = <String, List<Widget>>{
      'weekdays': [_away(_weekGoal(context, gc))],
      'steps': _glance(context, gc),
      'week': old['week']!,
      'routines': [if (fit.showRoutineRow && routines.isNotEmpty) _away(_routineList(context, gc, routines))],
      'activity': fit.showHomeActivity ? old['activity']! : const [],
      'recommended': old['recommended']!,
      'folders': [_away(_shortcuts(gc))],
    };
    const titled = {'week', 'activity', 'recommended'};
    final out = <Widget>[];
    for (final id in fit.homeOrderShown) {
      final b = blocks[id];
      if (b == null || b.isEmpty) continue;
      out
        ..add(SizedBox(height: titled.contains(id) ? 22 : 12))
        ..addAll(b);
    }
    return out;
  }

  Widget _weekGoal(BuildContext context, GymColors gc) => _cap(
        SoftCard(
          radius: 22,
          borderColor: Colors.transparent,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
          child: Column(children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showWeeklyGoalSheet(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 2, 6, 14),
                child: Row(children: [
                  Expanded(
                    child: Text(titleCase(t.thisWeek), style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text)),
                  ),
                  Text(t.goalDaysShort(fit.daysDoneThisWeek, fit.weeklyTarget),
                      style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.textSecondary)),
                ]),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [for (int i = 0; i < 7; i++) _weekDay(context, gc, i)],
            ),
          ]),
        ),
        3,
      );

  List<Widget> _glance(BuildContext context, GymColors gc) {
    final now = todayDate();
    final tiles = <Widget>[];
    if (fit.nutritionBeta) {
      final eaten = fit.totalOn(now).kcal;
      final goal = fit.kcalBudgetOn(now);
      tiles.add(_glanceTile(
        gc,
        icon: PhosphorIconsRegular.forkKnife,
        label: t.nutrition,
        value: '${fit.energyOf(eaten)}',
        unit: fit.energyUnit,
        note: t.homeGlanceOf(stepCount(fit.energyOf(goal))),
        progress: goal <= 0 ? null : eaten / goal,
        onTap: fit.goNutrition,
      ));
    }
    if (fit.stepsOn && fit.stepsAvailable) {
      final granted = fit.stepsAccess == HealthAccess.granted;
      tiles.add(_glanceTile(
        gc,
        icon: PhosphorIconsRegular.footprints,
        label: t.homeCardSteps,
        value: granted ? stepCount(fit.stepsToday) : '—',
        note: granted ? '${t.homeGlanceOf(stepCount(fit.stepsGoal))} · ${stepsSource()}' : t.healthAllow,
        progress: granted ? fit.stepsToday / fit.stepsGoal : null,
        onTap: granted ? () => showStepsSheet(context) : fit.askStepsAccess,
      ));
    }
    final heart = fit.healthWaiting(HealthMetric.restingHr) ? HealthMetric.heartRate : HealthMetric.restingHr;
    for (final m in [HealthMetric.sleep, heart]) {
      if (!fit.healthShown.contains(m)) continue;
      final latest = fit.healthLatest(m);
      tiles.add(_glanceTile(
        gc,
        icon: healthIcon(m),
        label: healthName(m),
        value: latest == null ? '—' : healthValue(m, latest.values),
        unit: latest == null ? '' : healthUnit(m),
        note: latest == null
            ? t.healthNoData
            : m == HealthMetric.sleep
                ? '${t.homeGlanceOf(sleepTime(fit.sleepGoal))} · ${healthWhen(latest.day)}'
                : healthWhen(latest.day),
        progress: latest == null || m != HealthMetric.sleep ? null : latest.values.first / fit.sleepGoal,
        onTap: () => latest == null ? fit.pushRoute('health') : showHealthDetail(context, m),
      ));
    }
    return [
      for (var i = 0; i < tiles.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 12),
        _away(IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: tiles[i]),
            if (i + 1 < tiles.length) ...[
              const SizedBox(width: 12),
              Expanded(child: tiles[i + 1]),
            ],
          ]),
        )),
      ],
    ];
  }

  Widget _glanceTile(
    GymColors gc, {
    required IconData icon,
    required String label,
    required String value,
    String unit = '',
    required String note,
    double? progress,
    required VoidCallback onTap,
  }) =>
      Pressable(
        scale: 0.97,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, size: 15, color: gc.textTertiary),
              const SizedBox(width: 7),
              Expanded(child: FitText(label, style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.textSecondary))),
            ]),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Ltr(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    RollIn(value, style: AppTheme.f(24, weight: FontWeight.w800, color: gc.text, height: 1.15)),
                    if (unit.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Text(unit, style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(note,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary)),
            if (progress != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 4,
                  width: double.infinity,
                  child: ColoredBox(
                    color: gc.bgRaised2,
                    child: FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: progress.clamp(0.0, 1.0),
                      child: ColoredBox(color: gc.ember),
                    ),
                  ),
                ),
              ),
            ],
          ]),
        ),
      );

  Widget _routineList(BuildContext context, GymColors gc, List<Routine> routines) {
    final shown = routines.take(3).toList();
    return SoftCard(
      radius: 22,
      borderColor: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(20, 14, 10, 8),
      child: Column(children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: fit.goRoutines,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(top: 2, bottom: 6, end: 10),
            child: Row(children: [
              Expanded(child: Text(_tc(t.routines), style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text))),
              Text(t.healthSeeAll, style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.textSecondary)),
              const SizedBox(width: 4),
              Icon(PhosphorIconsBold.caretRight, size: 11, color: gc.textSecondary),
            ]),
          ),
        ),
        for (final (i, r) in shown.indexed) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 10),
              child: Container(height: 1, color: gc.border.withValues(alpha: 0.5)),
            ),
          _routineRow(context, gc, r),
        ],
      ]),
    );
  }

  Widget _routineRow(BuildContext context, GymColors gc, Routine r) {
    final ago = fit.daysSinceDone(r.id);
    final ready = r.exerciseIds.isNotEmpty;
    return Pressable(
      scale: 0.985,
      onTap: () => fit.openRoutine(r.id),
      onLongPress: () => showRoutineMenu(context, r),
      child: SizedBox(
        height: 60,
        child: Row(children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fit.routineTitle(r),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text)),
                const SizedBox(height: 2),
                Text([t.exerciseCount(r.exerciseIds.length), if (ago != null) t.lastDoneAgo(ago)].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textTertiary)),
              ],
            ),
          ),
          if (ready)
            RoundAction(
              label: '${t.startWorkout} · ${fit.routineTitle(r)}',
              size: 40,
              onTap: () => fit.startRoutine(r),
              child: Icon(PhosphorIconsFill.play, size: 15, color: gc.text),
            ),
        ]),
      ),
    );
  }

  Widget _shortcuts(GymColors gc) {
    final items = <(IconData, String, VoidCallback)>[
      if (!fit.showRoutineRow || fit.activeRoutines.isEmpty) (PhosphorIconsRegular.listChecks, t.routines, fit.goRoutines),
      (PhosphorIconsRegular.heartbeat, t.healthTitle, _openHealth),
      (PhosphorIconsRegular.notebook, t.journal, fit.goNotes),
      (PhosphorIconsRegular.calculator, t.tools, fit.goTools),
      if (fit.recoveryOn) (PhosphorIconsRegular.snowflake, t.recoveryTitle, fit.goRecovery),
      if (fit.routesOn) (PhosphorIconsRegular.path, t.routesBeta, fit.goRoutes),
    ];
    final perRow = items.length <= 5 ? items.length : 3;
    return SoftCard(
      radius: 22,
      borderColor: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
      child: Column(children: [
        for (var i = 0; i < items.length; i += perRow) ...[
          if (i > 0) const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var k = i; k < i + perRow; k++)
              Expanded(child: k < items.length ? _shortcut(gc, items[k]) : const SizedBox.shrink()),
          ]),
        ],
      ]),
    );
  }

  static void _openHealth() {
    fit.pushRoute('health');
    fit.refreshHealth();
  }

  Widget _shortcut(GymColors gc, (IconData, String, VoidCallback) item) => Pressable(
        scale: 0.93,
        onTap: item.$3,
        child: Column(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
            child: Icon(item.$1, size: 20, color: gc.text),
          ),
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(_tc(item.$2), style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textSecondary)),
            ),
          ),
        ]),
      );

  Widget _weekCard(BuildContext context, GymColors gc) {
    final card = SoftCard(
      radius: 22,
      borderColor: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [for (int i = 0; i < 7; i++) _weekDay(context, gc, i)],
      ),
    );
    return _cap(card, 3);
  }

  Widget _cap(Widget child, int seed, {double radius = 22, double from = 0, double to = 1, double depth = 1}) =>
      fit.festive ? SnowCap(seed: seed, radius: radius, from: from, to: to, depth: depth, child: child) : child;

  Widget _weekDay(BuildContext context, GymColors gc, int i) {
    final done = fit.isDayDone(i) && !fit.isDayPartial(i);
    final isToday = i == fit.todayIndex;
    final isFuture = i > fit.todayIndex;
    final date = fit.dateForWeekday(i);
    final off = fit.dayOffOn(date);
    final session = fit.isSessionDay(i);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: session
          ? () => showDaySheet(context, date)
          : isToday && off == null
              ? () => fit.toggleCheckin(i)
              : fit.isCheckedIn(date)
                  ? () => fit.toggleCheckin(i)
                  : () => showDayOffSheet(context, date),
      onLongPress: session ? null : () => showDayOffSheet(context, date),
      child: Opacity(
        opacity: isFuture ? 0.5 : 1,
        child: Column(
          children: [
            Text(t.weekdayInitial(fit.weekdayAt(i)),
                style: AppTheme.f(10,
                    weight: FontWeight.w700,
                    color: isToday ? gc.text : gc.textTertiary,
                    letterSpacing: 0.5)),
            const SizedBox(height: 9),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: done ? gc.ember : gc.bgRaised2,
                shape: BoxShape.circle,
                border: isToday && !done ? Border.all(color: gc.ember, width: 2) : null,
              ),
              child: done
                  ? Center(child: SvgPathIcon(Ic.checkBold, size: 13, color: gc.onEmber))
                  : off != null
                      ? Icon(dayOffIcon(off), size: 15, color: gc.textSecondary)
                      : fit.restOn(date)
                          ? Icon(PhosphorIconsFill.bed, size: 14, color: gc.sage)
                          : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _weekStats(BuildContext context, GymColors gc) {
    return _cap(_weekStatsCard(context, gc), 5, to: 0.42, depth: 0.85);
  }

  Widget _weekStatsCard(BuildContext context, GymColors gc) {
    return SoftCard(
      radius: 22,
      borderColor: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: _stat(gc, t.volume, fit.volumeValue(fit.volumeThisWeekKg),
                      unit: fit.volumeUnit),
                ),
                Expanded(child: _stat(gc, t.statSets, '${fit.weekSetCount}')),
                Expanded(child: _stat(gc, t.prs, '${fit.prsThisWeek}')),
              ],
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => showWeeklyGoalSheet(context),
            child: Column(
              children: [
                GoalRing(pct: fit.goalPct.toDouble(), size: 44),
                const SizedBox(height: 7),
                Text(t.goalDaysShort(fit.daysDoneThisWeek, fit.weeklyTarget),
                    style: AppTheme.f(11, weight: FontWeight.w700, color: gc.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(GymColors gc, String label, String value, {String unit = ''}) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FitText(label.toUpperCase(),
            style: AppTheme.f(9.5,
                weight: FontWeight.w600, color: gc.textTertiary, letterSpacing: 0.9)),
        const SizedBox(height: 6),
        Ltr(child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: RollIn(value, style: AppTheme.f(23, weight: FontWeight.w800, color: gc.text)),
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 3),
              Text(unit,
                  style: AppTheme.f(11, weight: FontWeight.w600, color: gc.textSecondary)),
            ],
          ],
        )),
      ],
      ),
    );
  }

  Widget _photoNudge(GymColors gc) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: fit.goMoments,
      child: SoftCard(
        radius: 22,
        borderColor: Colors.transparent,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Row(
          children: [
            Icon(PhosphorIconsRegular.camera, size: 19, color: gc.accent),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.photoDueNow, style: AppTheme.f(14.5, color: gc.text)),
                  const SizedBox(height: 2),
                  Text(t.photoInterval(fit.photoIntervalDays),
                      style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary)),
                ],
              ),
            ),
            Icon(PhosphorIconsBold.caretRight, size: 14, color: gc.textTertiary),
          ],
        ),
      ),
    );
  }

  Widget _recCard(GymColors gc, Exercise ex) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => fit.openExercise(ex.id),
      child: Container(
        width: 132,
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: gc.bgRaised,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExerciseMedia(ex: ex, height: 88, radius: 12),
            const SizedBox(height: 9),
            Expanded(
              child: Text(exerciseName(ex),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(12, weight: FontWeight.w600, color: gc.text, height: 1.25)),
            ),
          ],
        ),
      ),
    );
  }
}

void showWeeklyGoalSheet(BuildContext context) {
  final gc = context.gc;
  showAppSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setSheet) => Container(
        padding: sheetPad(sheet),
        decoration: sheetDecoration(gc),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SizedBox(height: 20),
            Text(t.weeklyGoal,
                textAlign: TextAlign.center,
                style: AppTheme.f(19, color: gc.text)),
            const SizedBox(height: 6),
            Text(t.sessionsLogged(fit.sessionsThisWeek),
                textAlign: TextAlign.center,
                style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary)),
            const SizedBox(height: 20),
            Center(
              child: StepperControl(
                value: t.perWeek(fit.profile.weeklyGoal),
                minWidth: 148,
                onDec: () => setSheet(() => fit.updateProfile(weeklyGoalDelta: -1)),
                onInc: () => setSheet(() => fit.updateProfile(weeklyGoalDelta: 1)),
              ),
            ),
            const SizedBox(height: 16),
            Text(t.onbGoalWhy,
                textAlign: TextAlign.center,
                style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary, height: 1.45)),
            const SizedBox(height: 22),
            PrimaryButton(label: t.done, onTap: () => Navigator.of(sheet).pop()),
          ],
        ),
      ),
    ),
  );
}

