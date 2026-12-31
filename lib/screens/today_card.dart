import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../models/live_session.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/body_map.dart';
import '../widgets/course_sheets.dart';
import '../widgets/do_row.dart';
import '../widgets/exercise_media.dart';
import '../widgets/exercise_preview.dart';
import '../widgets/glass.dart';
import '../widgets/guide_kit.dart';
import '../widgets/look_kit.dart';
import '../widgets/muscle_rest_card.dart';
import '../widgets/nutrition_art.dart' show CalorieRing;
import '../widgets/ui_kit.dart';
import 'routines_screen.dart' show showRoutineMenu, showTodayPlanMenu;
import 'start_sheet.dart';

class FigureCard extends StatelessWidget {
  const FigureCard({
    super.key,
    required this.title,
    this.line,
    this.muscles,
    this.onMuscles,
    this.ring,
    required this.middle,
    required this.keys,
  });

  final String title;
  final String? line;
  final Map<String, double>? muscles;
  final VoidCallback? onMuscles;
  final Widget Function(double size)? ring;
  final Widget middle;
  final List<Widget> keys;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context).width < 350 ? 96.0 : 112.0;
    final body = muscles != null && fit.showMiniBody;
    return LookCard(
      child: Column(children: [
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: ring != null || body ? size : 0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: CardHead(title, line: line)),
            if (ring != null)
              Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: ring!(size))
            else if (body)
              Semantics(
                button: true,
                label: t.whatsInIt,
                child: Pressable(
                  scale: 0.95,
                  onTap: onMuscles,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    child: MiniBody(sets: muscles!, height: size - 12),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        Expanded(child: SizedBox(width: double.infinity, child: middle)),
        const SizedBox(height: 14),
        Dock(keys),
      ]),
    );
  }
}

class TodayCard extends StatelessWidget {
  const TodayCard({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final today = fit.today;
    return FigureCard(
      title: today.kind == TodayKind.free ? sentenceCase(today.title) : today.title,
      line: today.line,
      muscles: switch (today) {
        Today(plan: null) => null,
        Today(kind: TodayKind.course, :final plan?) => fit.planMuscles(plan),
        _ => fit.routineMuscleSets(today.routine!),
      },
      onMuscles: () => _inside(context, today),
      ring: switch (today.left) { final left? => (size) => _ring(gc, left, size), _ => null },
      middle: _middle(context, today),
      keys: _keys(context, today),
    );
  }

  void _inside(BuildContext context, Today today) => today.kind == TodayKind.course
      ? showCourseList(context)
      : showWhatsInIt(context, today.plan!,
          title: t.todayYouDo, line: _place(today), edit: () => fit.openRoutine(today.routine!.id));

  static String? _place(Today today) {
    if (fit.rotating) return t.rotationPlace(fit.rotationStep + 1, fit.rotationSteps.length);
    final day = fit.routinesOn(todayDate());
    return day.length > 1 ? t.routineOfDay(day.indexOf(today.routine!) + 1, day.length) : null;
  }

  Widget _ring(GymColors gc, ({double done, int n, bool minutes}) left, double size) => Semantics(
        label: left.minutes ? t.minutesLeft(left.n) : t.exerciseCount(left.n),
        excludeSemantics: true,
        child: CalorieRing(
          pct: left.done,
          size: size,
          stroke: size * 0.085,
          color: Place.train.tone,
          solid: true,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${left.n}', style: AppTheme.f(size * 0.36, weight: FontWeight.w900, color: gc.text, height: 1.05)),
            Text(left.minutes ? t.minLeft : t.leftWord,
                style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.textSecondary, height: 1.2)),
          ]),
        ),
      );

  Widget _middle(BuildContext context, Today today) {
    if (today.exercise == null) {
      final logged = today.logged;
      final open = logged == null ? fit.goRecovery : () => fit.openWorkout(logged);
      return Semantics(
        button: true,
        label: '${t.bodyMap}, ${logged == null ? t.recoveryTitle : t.healthWorkoutTitle}',
        onTap: open,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: open,
          child: Center(child: IgnorePointer(child: BodyTintMap(tints: restTints()))),
        ),
      );
    }
    final ex = today.exercise!;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: () => switch (today.kind) {
        TodayKind.plan || TodayKind.course => _inside(context, today),
        TodayKind.parked => fit.stepBackIntoSession(),
        _ => showExercisePreview(context, ex),
      },
      child: MovingFigure(ex),
    );
  }

  List<Widget> _keys(BuildContext context, Today today) {
    switch (today.kind) {
      case TodayKind.parked:
        return [DockKey(label: t.carryOn, main: true, onTap: fit.stepBackIntoSession)];
      case TodayKind.plan:
        return [
          DockKey(icon: PhosphorIconsRegular.listBullets, label: t.whatsInIt, onTap: () => _inside(context, today)),
          DockKey(
              icon: PhosphorIconsFill.play,
              size: 30,
              main: true,
              label: t.startWorkout,
              onTap: () => fit.startRoutine(today.routine!)),
          DockKey(
              icon: PhosphorIconsRegular.calendarBlank,
              label: t.notToday,
              onTap: () => showTodayPlanMenu(context, today.routine!)),
        ];
      case TodayKind.course:
        return [
          DockKey(icon: PhosphorIconsRegular.listBullets, label: t.whatsInIt, onTap: () => _inside(context, today)),
          DockKey(
              icon: PhosphorIconsFill.play, size: 30, main: true, label: t.startWorkout, onTap: fit.startCourse),
          DockKey(
              icon: PhosphorIconsRegular.calendarBlank, label: t.notToday, onTap: () => showCourseNo(context)),
        ];
      case TodayKind.ask:
        return [
          DockKey(label: t.notYet, flex: 15, onTap: () => showCourseNo(context)),
          DockKey(label: t.yes, main: true, onTap: () => showCourseYes(context)),
        ];
      case TodayKind.wait:
        return [DockKey(label: t.readyNow, flex: 19, onTap: fit.trainAnyway), _howKey(context)];
      case TodayKind.sick:
        return [DockKey(label: t.imBetter, main: true, onTap: fit.courseBetter)];
      case TodayKind.free:
        return [
          DockKey(
              icon: PhosphorIconsFill.play,
              size: 30,
              main: true,
              label: t.startWorkout,
              onTap: () => today.exercise == null ? showStartSheet(context) : fit.startFocusWorkout()),
        ];
      case TodayKind.rest when fit.courseStarts:
        return [
          _stretchKey(),
          DockKey(label: t.trainAnyway, flex: 19, onTap: fit.trainAnyway),
          _howKey(context),
        ];
      case TodayKind.rest when today.routine != null && fit.routineSlots(today.routine!).isNotEmpty:
        return [
          _stretchKey(),
          DockKey(label: t.trainAnyway, flex: 19, onTap: () => fit.startRoutine(today.routine!)),
          DockKey(icon: PhosphorIconsBold.dotsThree, label: t.startTitle, onTap: () => showStartSheet(context)),
        ];
      case TodayKind.rest || TodayKind.done:
        return [
          DockKey(
              icon: PhosphorIconsFill.play,
              size: 19,
              flex: 24,
              label: t.easyStretch,
              text: '${t.easyStretch}, ${t.doseMinutes(fit.minutesOf(fit.stretchPlan))}',
              onTap: fit.startStretch),
          DockKey(
              icon: PhosphorIconsRegular.barbell,
              label: today.kind == TodayKind.rest ? t.trainAnyway : t.trainAgain,
              onTap: () => showStartSheet(context)),
        ];
    }
  }

  Widget _stretchKey() => DockKey(
      icon: PhosphorIconsRegular.personSimpleTaiChi,
      label: '${t.easyStretch}, ${t.doseMinutes(fit.minutesOf(fit.stretchPlan))}',
      onTap: fit.startStretch);

  Widget _howKey(BuildContext context) =>
      DockKey(icon: PhosphorIconsBold.dotsThree, label: t.howToGo, onTap: () => showCourseYes(context));
}

class MyWorkoutScreen extends StatelessWidget {
  const MyWorkoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final r = fit.activeRoutine;
    final plan = r == null ? null : fit.routinePlan(r);
    if (r == null || plan!.exercises.isEmpty) return const SizedBox.shrink();
    final first = fit.exerciseById(plan.exercises.first.id);
    void inside() => showWhatsInIt(context, plan, title: fit.routineTitle(r));
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 940),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
            child: Column(children: [
              Row(children: [
                TopKey(PhosphorIconsRegular.caretLeft, size: 22, label: t.back, onTap: fit.popRoute),
                const Spacer(),
                TopKey(PhosphorIconsBold.dotsThree, label: t.moreOptions, onTap: () => showRoutineMenu(context, r)),
              ]),
              const SizedBox(height: 10),
              Expanded(
                child: TallEnough(
                  height: 330,
                  child: FigureCard(
                    title: fit.routineTitle(r),
                    line: '${t.exerciseCount(plan.exercises.length)} · ${fit.minutesLabel(plan)}',
                    muscles: fit.routineMuscleSets(r),
                    onMuscles: inside,
                    middle: first == null
                        ? const SizedBox.expand()
                        : GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            excludeFromSemantics: true,
                            onTap: inside,
                            child: MovingFigure(first)),
                    keys: [
                      DockKey(icon: PhosphorIconsRegular.listBullets, label: t.whatsInIt, onTap: inside),
                      DockKey(
                          icon: PhosphorIconsFill.play,
                          size: 30,
                          main: true,
                          label: t.startWorkout,
                          onTap: () => fit.startRoutine(r)),
                      DockKey(
                          icon: PhosphorIconsRegular.pencilSimple,
                          label: t.editEntry,
                          onTap: () => fit.openRoutine(r.id)),
                    ],
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class MovingFigure extends StatelessWidget {
  const MovingFigure(this.ex, {super.key});

  final Exercise ex;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => ExerciseMedia(
          ex: ex,
          height: box.maxHeight,
          radius: 28,
          live: !fit.calmMotion,
          bordered: false,
          plain: true,
          loops: 12,
        ),
      );
}

Future<void> showWhatsInIt(BuildContext context, WorkoutSession plan,
        {required String title, String? line, VoidCallback? edit}) =>
    showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) => AppSheet(children: [
        SheetTitle(title, subtitle: line),
        const SizedBox(height: 10),
        for (final e in plan.exercises)
          if (fit.exerciseById(e.id) case final ex?)
            DoRow(ex, doseOf(e), onTap: () => showExercisePreview(sheet, ex)),
        if (edit != null) ...[
          const SizedBox(height: 12),
          BigChoice(t.editEntry, icon: PhosphorIconsRegular.pencilSimple, onTap: () {
            Navigator.of(sheet).pop();
            edit();
          }),
        ],
      ]),
    );
