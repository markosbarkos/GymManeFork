import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/exercise.dart';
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
      CourseKind.move => fresh == null ? t.newMove : exerciseName(fresh),
      CourseKind.again => t.stepAgain,
      CourseKind.fresh => t.stepFresh,
      CourseKind.all => t.stepAll,
    };

String courseDose(CourseMove m) => doseOf(fit.courseExercise(m));

Widget _choices(List<(String, String?, VoidCallback)> all) => Column(children: [
      for (final (i, (label, detail, onTap)) in all.indexed) ...[
        if (i > 0) const SizedBox(height: 8),
        BigChoice(label, detail: detail, onTap: onTap),
      ],
    ]);

Future<void> showCourseYes(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        void go(CourseSay how) {
          Navigator.of(sheet).pop();
          fit.courseYes(how);
          if (fit.route != 'home') fit.goHome();
        }

        String detail(CourseSay how, String what) {
          final plan = fit.coursePlan(say: how);
          return plan.exercises.any((e) => fit.goesBySets(e.id)) ? what : '$what, ${fit.minutesLabel(plan)}';
        }

        return AppSheet(children: [
          SheetTitle(t.howToGo),
          const SizedBox(height: 18),
          _choices([
            (t.goEasy, detail(CourseSay.easy, t.goEasyWhat), () => go(CourseSay.easy)),
            (t.goNormal, detail(CourseSay.normal, t.goNormalWhat), () => go(CourseSay.normal)),
            (t.goHarder, detail(CourseSay.hard, t.goHarderWhat), () => go(CourseSay.hard)),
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
        final when = daysBetween(todayDate(), day) == 1 ? t.tomorrow.toLowerCase() : t.weekday(day.weekday);
        return AppSheet(children: [
          SheetTitle(t.waitAsk),
          const SizedBox(height: 18),
          _choices([
            (t.noHours, null, () => go(() => fit.courseWait(CourseWait.later))),
            (t.noTired, null, () => go(() => fit.courseWait(CourseWait.tired))),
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
              duration: Duration(milliseconds: fit.calmMotion ? 0 : 240),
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
        Text(t.breakAfter(moves.first.rest),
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

String _listed(Iterable<String> ids) {
  final names = [for (final (i, id) in ids.indexed) i == 0 ? t.muscle(id) : t.muscle(id).toLowerCase()];
  if (names.length < 2) return names.join();
  return t.andLast(names.take(names.length - 1).join(', '), names.last);
}

Future<void> showCourseStep(BuildContext context, int n) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final gc = sheet.gc, course = fit.course;
        if (course == null) return const SizedBox.shrink();
        final step = course.stepAt(n), moves = fit.courseStepMoves(n), more = fit.courseExtras(n);
        final fresh = step.fresh == null ? null : moves.where((m) => m.slot == step.fresh).firstOrNull?.ex;
        final ramp = heatRamp(gc, fit.heatTone);
        final main = {for (final m in moves) m.ex.primary};
        final also = {for (final m in moves) ...m.ex.secondary}.difference(main);
        final pace = course.needed(fit.level);
        final line = n < course.step
            ? sentenceCase(t.done)
            : n == course.step
                ? t.workoutsOf(course.good, pace)
                : t.workoutsN(kCourseGoodWorkouts[fit.level]);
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
          Text(_listed(main), style: AppTheme.f(16.5, weight: FontWeight.w800, color: gc.text, height: 1.3)),
          if (also.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(t.alsoMuscles(_listed(also).toLowerCase()),
                style: AppTheme.f(14, weight: FontWeight.w600, color: gc.textSecondary, height: 1.4)),
          ],
          const SizedBox(height: 10),
          for (final m in moves)
            DoRow(
              m.ex,
              m.slot == step.first ? t.newMoveWith(courseDose(m)) : courseDose(m),
              onTap: () => showExercisePreview(sheet, m.ex),
            ),
          const SizedBox(height: 10),
          Text(
              [
                if (more > 0) '${t.andMore(more)}.',
                '${t.breakAfter(course.restAt(n))}.',
                if (n >= course.step) t.canChange,
              ].join(' '),
              style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.textSecondary, height: 1.4)),
        ]);
      },
    );
