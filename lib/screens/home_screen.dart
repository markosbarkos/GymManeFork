import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'history_screen.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/desktop.dart';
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
import '../widgets/look_kit.dart';
import '../widgets/ready_card.dart';
import '../widgets/scroll_away.dart';
import '../widgets/sleep_sheet.dart' show sleepTime;
import '../widgets/steps_card.dart';
import '../services/health_metrics.dart';
import '../widgets/health_cards.dart';
import '../widgets/tones.dart';
import '../widgets/vital_sheet.dart' show vitalEmpty, vitalWhen;
import '../widgets/svg_icon.dart';
import '../widgets/ui_kit.dart';
import '../widgets/snow.dart';
import '../widgets/year_card.dart';
import 'progress_screen.dart';
import 'routines_screen.dart';
import 'today_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _side = 12.0;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    if (DesktopScope.of(context)) return _desktop(context, gc);
    return RiseScope(
      id: 'home',
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(builder: (context, room) {
          const above = 12.0 + 46 + 10, below = 10.0 + _doorHeight + 100;
          final minCardHeight = math.max(330.0, MediaQuery.textScalerOf(context).scale(300));
          final blocks = _blocks(context, gc);
          return ListView(
            key: const PageStorageKey('home'),
            clipBehavior: Clip.none,
            physics: blocks.isEmpty ? const ClampingScrollPhysics() : null,
            padding: const EdgeInsets.fromLTRB(_side, 12, _side, 100),
            children: riseAll([
              _topBar(gc),
              const SizedBox(height: 10),
              _middle(SizedBox(height: math.max(minCardHeight, room.maxHeight - above - below), child: _main())),
              const SizedBox(height: 10),
              _middle(_doors(gc)),
              for (final b in blocks) ...[const SizedBox(height: 12), b],
            ]),
          );
        }),
      ),
    );
  }

  Widget _middle(Widget child) =>
      Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child));

  Widget _main() => ScrollAway(radius: 42, child: _cap(TodayCard(), 9, radius: 42, from: 0.5, depth: 0.9));

  static const _doorHeight = 62.0;

  Widget _doors(GymColors gc) => Row(children: [
        Expanded(
            child: _door(gc, PhosphorIconsRegular.path, t.yourCourse, fit.openCourse)),
        const SizedBox(width: 10),
        Expanded(child: _door(gc, PhosphorIconsRegular.listBullets, t.myWorkouts, fit.goRoutines)),
      ]);

  Widget _door(GymColors gc, IconData icon, String label, VoidCallback onTap) => Semantics(
        button: true,
        child: Pressable(
          scale: 0.96,
          onTap: onTap,
          child: Container(
            height: _doorHeight,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(28)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 22, color: gc.text),
                const SizedBox(width: 10),
                Text(label, maxLines: 1, style: AppTheme.f(16, weight: FontWeight.w700, color: gc.text)),
              ]),
            ),
          ),
        ),
      );

  Widget _desktop(BuildContext context, GymColors gc) {
    final blocks = _blocks(context, gc);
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
            const SizedBox(height: 18),
            CardFlow(minColumn: 340, gap: 22, children: [
              for (final (i, w) in [
                Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(height: 520, child: _main()),
                  const SizedBox(height: 10),
                  _doors(gc),
                ]),
                if (!fit.homeCards.contains('weekdays')) _weekGoal(context, gc),
                ...blocks,
              ].indexed)
                FlowSlot(column: i == 0 ? 0 : null, child: Rise(index: i + 1, child: w)),
            ]),
            if (fit.sessions.isNotEmpty) ...[
              const SizedBox(height: 30),
              Rise(index: blocks.length + 2, child: _lastWorkouts(gc)),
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

  List<Widget> _blocks(BuildContext context, GymColors gc) => [
        if (fit.photoDue) _away(_photoNudge(gc)),
        for (final id in fit.homeOrderShown)
          if (fit.homeCards.contains(id)) ..._block(context, gc, id),
      ];

  List<Widget> _block(BuildContext context, GymColors gc, String id) {
    switch (id) {
      case 'weekdays':
        return [_away(_weekGoal(context, gc))];
      case 'ready':
        final today = fit.readyToday;
        return [if (today != null) _away(ReadyCard(today: today))];
      case 'steps':
        return _glance(context, gc);
      case 'week':
        return [_section(gc, t.thisWeek, null, _weekStats(context, gc))];
      case 'routines':
        final routines = fit.routinesByLastDone;
        return [if (routines.isNotEmpty) _away(_routineList(context, gc, routines))];
      case 'activity':
        return [
          _section(
            gc,
            t.activityLabel,
            fit.goProgress,
            SoftCard(
              radius: 28,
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
            ),
          ),
        ];
      default:
        final moves = fit.recommendedExercises(8);
        return [
          if (moves.isNotEmpty)
            _section(
              gc,
              t.recommended,
              fit.goExercises,
              SizedBox(
                height: 158,
                child: ListView.separated(
                  key: const PageStorageKey('home-recommended'),
                  scrollDirection: Axis.horizontal,
                  itemCount: moves.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _recCard(gc, moves[i]),
                ),
              ),
            ),
        ];
    }
  }

  Widget _away(Widget child, {double dim = 0.45}) => ScrollAway(radius: 28, dim: dim, child: child);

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

  Widget _topBar(GymColors gc) => TabHead(_todayLabel(), busy: fit.healthBusy, keys: [
        if (yearPillYear() case final year?) ...[YearPill(year: year), const SizedBox(width: 10)],
        Semantics(
          button: true,
          label: t.progressTitle,
          child: Pressable(
            scale: 0.94,
            onTap: fit.goProgress,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                Icon(PhosphorIconsRegular.chartLineUp, size: 20, color: gc.text),
                if (fit.currentStreak > 0) ...[
                  const SizedBox(width: 8),
                  SvgPathIcon(Ic.flame, size: 15, color: Tone.orange.color),
                  const SizedBox(width: 4),
                  Text('${fit.currentStreak}', style: AppTheme.f(14.5, weight: FontWeight.w800, color: gc.text)),
                ],
              ]),
            ),
          ),
        ),
        const SizedBox(width: 2),
        TopKey(PhosphorIconsRegular.gearSix, label: titleCase(t.settings), onTap: fit.goPreferences),
      ]);

  String _todayLabel() {
    if (!fit.festive) return sentenceCase(t.today);
    final d = seasonNow();
    return switch ((d.month, d.day)) {
      (12, 24) => t.festiveEve,
      (12, 25) => t.festiveChristmas,
      (12, 31) => t.festiveNewYearsEve,
      (1, 1) => t.festiveNewYear,
      (1, 6) => t.festiveKings,
      _ => sentenceCase(t.today),
    };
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

  Widget _weekGoal(BuildContext context, GymColors gc) => _cap(
        SoftCard(
          radius: 28,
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
      final had = fit.totalOn(now);
      final eaten = had.kcal;
      final goal = fit.kcalBudgetOn(now);
      tiles.add(_glanceTile(
        gc,
        icon: PhosphorIconsRegular.forkKnife,
        label: t.nutrition,
        value: '${fit.energyMark(had)}${fit.energyOf(eaten)}',
        unit: fit.energyUnit,
        note: t.homeGlanceOf(stepCount(fit.energyOf(goal))),
        progress: goal <= 0 ? null : eaten / goal,
        onTap: fit.goNutrition,
      ));
    }
    if (fit.stepsOn && fit.stepsAvailable) {
      final granted = fit.stepsReady;
      tiles.add(_glanceTile(
        gc,
        icon: PhosphorIconsRegular.footprints,
        label: t.homeCardSteps,
        value: granted ? stepCount(fit.stepsToday) : '—',
        note: granted ? t.homeGlanceOf(stepCount(fit.stepsGoal)) : t.healthAllow,
        progress: granted ? fit.stepsToday / fit.stepsGoal : null,
        onTap: granted ? () => showStepsSheet(context) : fit.askStepsAccess,
      ));
    }
    final heart = fit.healthWaiting(HealthMetric.restingHr) ? HealthMetric.heartRate : HealthMetric.restingHr;
    for (final m in [HealthMetric.sleep, heart]) {
      if (!fit.healthShown.contains(m) || fit.homeCards.contains('ready') && fit.readyToday != null) continue;
      final latest = fit.vital(m);
      tiles.add(_glanceTile(
        gc,
        icon: healthIcon(m),
        label: healthName(m),
        value: latest == null ? '—' : healthValue(m, latest.values),
        unit: latest == null ? '' : healthUnit(m),
        note: latest == null
            ? vitalEmpty(m)
            : m == HealthMetric.sleep
                ? '${t.homeGlanceOf(sleepTime(fit.sleepGoal))} · ${healthWhen(latest.at)}'
                : vitalWhen(m, latest),
        progress: latest == null || m != HealthMetric.sleep ? null : latest.values.first / fit.sleepGoal,
        onTap: () => latest == null ? fit.goHealth() : showHealthDetail(context, m),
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
          decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(28)),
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
      radius: 28,
      borderColor: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(20, 14, 10, 8),
      child: Column(children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: fit.goRoutines,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(top: 2, bottom: 6, end: 10),
            child: Row(children: [
              Expanded(child: Text(t.myWorkouts, style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text))),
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

  Widget _cap(Widget child, int seed, {double radius = 28, double from = 0, double to = 1, double depth = 1}) =>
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
      radius: 28,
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
        radius: 28,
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
  showAppSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final gc = sheet.gc;
      return StatefulBuilder(
        builder: (sheet, setSheet) => Container(
          decoration: sheetDecoration(gc),
          clipBehavior: Clip.antiAlias,
          child: SheetScroll(padding: sheetPad(sheet), child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              const SizedBox(height: 20),
              SheetTitle(titleCase(t.weeklyGoal), subtitle: t.sessionsLogged(fit.sessionsThisWeek)),
              const SizedBox(height: 20),
              Center(
                child: StepperControl(
                  value: t.perWeek(fit.profile.weeklyGoal),
                  minWidth: 148,
                  onDec: () => setSheet(() => fit.updateProfile(weeklyGoalDelta: -1)),
                  onInc: () => setSheet(() => fit.updateProfile(weeklyGoalDelta: 1)),
                ),
              ),
              const SizedBox(height: 22),
              PrimaryButton(label: t.done, onTap: () => Navigator.of(sheet).pop()),
            ],
          )),
        ),
      );
    },
  );
}

