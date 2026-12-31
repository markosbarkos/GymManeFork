import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../models/live_session.dart';
import '../screens/start_sheet.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'body_map.dart';
import 'do_row.dart';
import 'exercise_preview.dart';
import 'glass.dart';
import 'guide_kit.dart';
import 'look_kit.dart';
import 'ui_kit.dart';

String partName(int part) => switch (part) {
      0 => t.partStart,
      1 => t.partBase,
      2 => t.partBuild,
      3 => t.partGrow,
      4 => t.partAdvanced,
      _ => t.partMore(part - 3),
    };

String stepName(CourseStep step, Exercise? fresh) => switch (step.kind) {
      CourseKind.learn => t.stepLearn,
      CourseKind.second => t.stepSecond,
      CourseKind.longer => t.stepLonger,
      CourseKind.shorter => t.stepShorter,
      CourseKind.sets => t.stepSets,
      CourseKind.move => fresh == null ? t.stepLonger : exerciseName(fresh),
      CourseKind.again => t.stepAgain,
      CourseKind.fresh => t.stepFresh,
      CourseKind.all => t.stepAll,
    };

String setsLine(int n) {
  final sets = fit.courseStepSets(n);
  if (sets.isEmpty) return t.setsEach(fit.courseSetsIn(fit.course!.stepAt(n)));
  final least = sets.reduce(math.min), most = sets.reduce(math.max);
  return least == most ? t.setsEach(least) : t.setsEachTo(least, most);
}

bool newMoveIn(int n, Exercise? ex) =>
    ex != null && fit.course!.stepAt(n).first != null && !fit.course!.learned.contains(ex.id);

String courseDose(CourseMove m) => doseOf(fit.courseExercise(m));

Widget _choices(List<(String, String?, VoidCallback)> all) => Column(children: [
      for (final (i, (label, detail, onTap)) in all.indexed) ...[
        if (i > 0) const SizedBox(height: 8),
        BigChoice(label, detail: detail, onTap: onTap),
      ],
    ]);

bool _alike(WorkoutSession a, WorkoutSession b) =>
    listEquals([for (final e in a.exercises) (e.id, doseOf(e))], [for (final e in b.exercises) (e.id, doseOf(e))]);

String _saysWhat(CourseSay how, WorkoutSession plan, WorkoutSession normal) {
  List<int> sets(WorkoutSession s) => [
        for (final e in s.exercises)
          if (e.sets.any((st) => st.counts)) e.sets.where((st) => st.counts).length,
      ];
  final mine = sets(plan), usual = sets(normal);
  int all(List<int> of) => of.fold(0, (a, b) => a + b);
  switch (how) {
    case CourseSay.normal:
      return t.goNormalWhat;
    case CourseSay.easy:
      return all(mine) < all(usual) && mine.every((n) => n == 1) ? t.goEasyWhat : t.goEasyLess;
    case CourseSay.hard:
      if (all(mine) <= all(usual)) return t.goHarderMore;
      final each = mine.length == usual.length && mine.indexed.every((x) => x.$2 == usual[x.$1] + 1);
      return each ? t.goHarderWhat : t.goHarderSets;
  }
}

String breakLine(Iterable<int> rests) {
  final least = rests.reduce(math.min), most = rests.reduce(math.max);
  return least == most ? t.breakAfter(least) : t.breakAfterTo(least, most);
}

Future<void> showCourseYes(BuildContext context) async {
  if (fit.coursePlan().exercises.isEmpty) return showStartSheet(context);
  return _askHow(context);
}

Future<void> _askHow(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        void go(CourseSay how) {
          Navigator.of(sheet).pop();
          fit.courseYes(how);
          if (fit.route != 'home') fit.goHome();
        }

        final plans = {for (final how in CourseSay.values) how: fit.coursePlan(say: how)};
        String detail(CourseSay how) {
          final plan = plans[how]!, what = _saysWhat(how, plan, plans[CourseSay.normal]!);
          return plan.exercises.any((e) => fit.goesBySets(e.id)) ? what : '$what, ${fit.minutesLabel(plan)}';
        }

        return AppSheet(children: [
          SheetTitle(t.howToGo, subtitle: fit.courseLightWeek ? t.lightWeek : null),
          const SizedBox(height: 18),
          _choices([
            for (final (how, label) in [
              (CourseSay.easy, t.goEasy),
              (CourseSay.normal, t.goNormal),
              (CourseSay.hard, t.goHarder),
            ])
              if (how == CourseSay.normal || !_alike(plans[how]!, plans[CourseSay.normal]!))
                (label, detail(how), () => go(how)),
          ]),
        ]);
      },
    );

Future<void> showCourseNo(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        void go(VoidCallback act) {
          Navigator.of(sheet).pop();
          act();
          if (fit.route != 'home') fit.goHome();
        }

        final day = fit.courseFree;
        final days = daysBetween(todayDate(), day), when = t.dayAheadInline(day, days);
        return AppSheet(children: [
          SheetTitle(t.waitAsk),
          const SizedBox(height: 18),
          _choices([
            (t.noHours, null, () => go(() => fit.courseWait(CourseWait.later))),
            (days < 2 ? t.noTired : t.noTiredUntil(when), null, () => go(() => fit.courseWait(CourseWait.tired))),
            (t.noBusy(when), null, () => go(() => fit.courseWait(CourseWait.busy))),
            (t.noSick, null, () => go(fit.courseSick)),
          ]),
        ]);
      },
    );

Future<void> showCourseList(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CourseList(),
    );

class _CourseList extends StatefulWidget {
  const _CourseList();

  @override
  State<_CourseList> createState() => _CourseListState();
}

class _CourseListState extends State<_CourseList> {
  CourseMove? _swap;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: fit,
        builder: (context, _) {
          if (!fit.courseOn) return const SizedBox.shrink();
          final swap = _swap;
          return AppSheet(children: [
            AnimatedSize(
              duration: Duration(milliseconds: fit.calmMotion ? 1 : 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: swap == null ? _list(context) : _options(context, swap),
            ),
          ]);
        },
      );

  Widget _list(BuildContext context) {
    final gc = context.gc;
    final moves = fit.courseToday(), plan = fit.coursePlan();
    final spots = fit.spots;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetTitle(t.todayYouDo, subtitle: '${t.exerciseCount(moves.length)} · ${fit.minutesLabel(plan)}'),
      if (spots.length > 1) ...[
        const SizedBox(height: 14),
        LookSeg<String>(
          [for (final s in spots) (s, t.placePresetName(s))],
          value: fit.courseSpot,
          height: 48,
          size: 15,
          onPick: fit.setCourseSpot,
        ),
      ],
      const SizedBox(height: 10),
      for (final m in moves)
        DoRow(
          m.ex,
          courseDose(m),
          onTap: () => showExercisePreview(context, m.ex),
          trailing: _chip(gc, m),
        ),
      if (moves.isNotEmpty) ...[
        const SizedBox(height: 10),
        Text(breakLine([for (final m in moves) m.rest]),
            style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.textSecondary)),
      ],
    ]);
  }

  bool _tight(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) * 210 > MediaQuery.sizeOf(context).width - 134;

  void _open(CourseMove m) {
    HapticFeedback.selectionClick();
    setState(() => _swap = m);
  }

  Widget _chip(GymColors gc, CourseMove m) => Semantics(
        container: true,
        button: true,
        label: t.swapNamed(exerciseName(m.ex)),
        excludeSemantics: true,
        onTap: () => _open(m),
        child: Pressable(
          scale: 0.94,
          onTap: () => _open(m),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: softFill(gc), borderRadius: BorderRadius.circular(22)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(PhosphorIconsRegular.arrowsLeftRight, size: 17, color: gc.text),
              if (!_tight(context)) ...[
                const SizedBox(width: 6),
                Text(t.swapShort, style: AppTheme.f(14, weight: FontWeight.w800, color: gc.text)),
              ],
            ]),
          ),
        ),
      );

  Widget _options(BuildContext context, CourseMove m) {
    final gc = context.gc;
    final base = fit.exerciseById(m.base);
    final options = {
      if (base != null && base.id != m.ex.id) base,
      ...fit.courseSwaps(m.ex),
    }.toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        TopKey(PhosphorIconsRegular.caretLeft,
            size: 22, label: t.back, onTap: () => setState(() => _swap = null)),
        const SizedBox(width: 2),
        Expanded(child: SheetTitle(t.swapNamed(exerciseName(m.ex)))),
      ]),
      const SizedBox(height: 10),
      if (options.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Text(t.nothingFits, style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.textSecondary)),
        ),
      for (final e in options)
        DoRow(
          e,
          t.muscle(e.primary),
          onTap: () {
            HapticFeedback.selectionClick();
            fit.swapCourse(m, e.id);
            setState(() => _swap = null);
          },
        ),
      const SizedBox(height: 10),
      Text(t.sameMuscles, style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.textSecondary, height: 1.4)),
    ]);
  }
}

Future<void> showCourseStep(BuildContext context, int n) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final gc = sheet.gc, course = fit.course;
        if (course == null) return const SizedBox.shrink();
        final step = course.stepAt(n), moves = fit.courseStepMoves(n), more = fit.courseExtras(n);
        final fresh = fit.courseNewMove(n);
        final ramp = heatRamp(gc, fit.heatTone);
        final main = {for (final m in moves) m.ex.primary};
        final also = {for (final m in moves) ...m.ex.secondary}.difference(main);
        final pace = course.needed(fit.level);
        final line = n < course.step
            ? sentenceCase(t.done)
            : n == course.step
                ? t.workoutsOf(course.good, pace)
                : n <= course.best
                    ? t.swapDoneBefore
                    : t.workoutsN(course.neededAt(n, fit.level));
        return AppSheet(children: [
          SheetTitle('$n. ${stepName(step, fresh)}', subtitle: line),
          const SizedBox(height: 14),
          Center(
            child: SizedBox(
              width: 200,
              child: BodyTintMap(tints: {for (final m in also) m: ramp[2], for (final m in main) m: ramp[3]}),
            ),
          ),
          const SizedBox(height: 14),
          Text(listOfMuscles(main), style: AppTheme.f(16.5, weight: FontWeight.w800, color: gc.text, height: 1.3)),
          if (also.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(t.alsoMuscles(listOfMuscles(also).toLowerCase()),
                style: AppTheme.f(14, weight: FontWeight.w600, color: gc.textSecondary, height: 1.4)),
          ],
          const SizedBox(height: 10),
          for (final m in moves)
            DoRow(
              m.ex,
              m.ex.id == fresh?.id && newMoveIn(n, fresh) ? t.newMoveWith(courseDose(m)) : courseDose(m),
              onTap: () => showExercisePreview(sheet, m.ex),
            ),
          const SizedBox(height: 10),
          Text(
              [
                if (more > 0) '${t.andMore(more)}.',
                if (fit.courseSplits(step)) t.takeTurns,
                '${breakLine(fit.courseRests(n))}.',
                if (n >= course.step) t.canChange,
              ].join(' '),
              style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.textSecondary, height: 1.4)),
        ]);
      },
    );
