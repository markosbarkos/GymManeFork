import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/course_sheets.dart';
import '../widgets/dialogs.dart';
import '../widgets/exercise_media.dart';
import '../widgets/glass.dart';
import '../widgets/look_kit.dart';
import '../widgets/nutrition_art.dart' show CalorieRing;
import '../widgets/ui_kit.dart';
import 'settings_screen.dart' show showYourTraining;

class CourseScreen extends StatefulWidget {
  const CourseScreen({super.key});

  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  static const _here = ValueKey('now');

  final _scroll = ScrollController(initialScrollOffset: (fit.course?.step ?? 1) > 1 ? -96 : 0);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final course = fit.course;
    if (course == null) return const SizedBox.shrink();
    final gc = context.gc;
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(children: [
                TopKey(PhosphorIconsRegular.caretLeft, size: 22, label: t.back, onTap: fit.popRoute),
                const Spacer(),
                TopKey(PhosphorIconsBold.dotsThree, label: t.moreOptions, onTap: () => _more(context)),
              ]),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(22, 6, 22, 12), child: _head(gc, course)),
            Expanded(
              child: ScrollFade(
                child: CustomScrollView(
                  controller: _scroll,
                  center: _here,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      sliver: SliverList.builder(
                        itemCount: course.step - 1,
                        itemBuilder: (_, i) => _Step(course.step - 1 - i),
                      ),
                    ),
                    SliverPadding(
                      key: _here,
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 40),
                      sliver: SliverList.builder(itemBuilder: (_, i) => _Step(course.step + i)),
                    ),
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _head(GymColors gc, Course course) {
    final part = course.now.part;
    final from = course.partStart(part), to = course.partStart(part + 1);
    final done = (course.step - from + course.good / course.needed(fit.level)) / (to - from);
    final small = AppTheme.f(13.5, weight: FontWeight.w700, color: gc.textSecondary);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      BigTitle(t.yourCourse),
      const SizedBox(height: 2),
      Text(course.off ? t.coursePaused : t.stepNo(course.step),
          style: AppTheme.f(16.5, weight: FontWeight.w800, color: Place.train.ink)),
      const SizedBox(height: 14),
      ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: SizedBox(
          height: 9,
          child: ColoredBox(
            color: gc.bgRaised2,
            child: AnimatedFractionallySizedBox(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              alignment: AlignmentDirectional.centerStart,
              widthFactor: done.clamp(0.03, 1.0).toDouble(),
              child: DecoratedBox(
                decoration: BoxDecoration(color: Place.train.tone, borderRadius: BorderRadius.circular(5)),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 7),
      Row(children: [
        Text(partName(part), style: small),
        const SizedBox(width: 12),
        Expanded(child: Text(t.partFrom(partName(part + 1), to), textAlign: TextAlign.end, style: small)),
      ]),
      if (course.off) ...[
        const SizedBox(height: 14),
        BigChoice(t.courseCarryOn, main: true, onTap: () => fit.setCourseOff(false)),
      ],
    ]);
  }

  Future<void> _more(BuildContext context) async {
    final pick = await showAppSheet<void Function(BuildContext)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        OptionItem row(IconData icon, String label, void Function(BuildContext) act) =>
            OptionItem(label, icon: icon, onTap: () => Navigator.of(sheet).pop(act));
        return AppSheet(children: [
          OptionGroup([
            row(PhosphorIconsRegular.slidersHorizontal, t.yourTraining, showYourTraining),
            if (fit.courseOn) row(PhosphorIconsRegular.pause, t.coursePause, (_) => fit.setCourseOff(true)),
            row(PhosphorIconsRegular.arrowCounterClockwise, t.courseOver, _over),
          ]),
        ]);
      },
    );
    if (pick != null && context.mounted) pick(context);
  }

  Future<void> _over(BuildContext context) async {
    if (!await askConfirm(context, title: t.courseOverSure, body: t.courseOverWhy, confirmLabel: t.courseOver)) return;
    fit.restartCourse();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }
}

class _Step extends StatelessWidget {
  const _Step(this.n);

  static const _rail = 62.0;

  final int n;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc, course = fit.course!;
    final step = course.stepAt(n), now = course.step;
    final fresh = fit.courseNewMove(n);
    final past = n < now, here = n == now, before = n > now && n <= course.best;
    final opens = n == 1 || course.stepAt(n - 1).part != step.part;
    final line = past
        ? sentenceCase(t.done)
        : here
            ? t.workoutsOf(course.good, course.needed(fit.level))
            : before
                ? t.swapDoneBefore
                : newMoveIn(n, fresh)
                    ? t.newMoveWith(setsLine(n))
                    : setsLine(n);
    return Column(children: [
      if (opens) _part(gc, step, past || here),
      Semantics(
        button: true,
        child: Pressable(
          scale: 0.98,
          onTap: () {
            HapticFeedback.selectionClick();
            showCourseStep(context, n);
          },
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _side(gc, past: past, here: here, first: false, child: _mark(gc, course, past, here, before)),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  constraints: const BoxConstraints(minHeight: 72),
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
                  decoration: BoxDecoration(
                    color: here ? Place.train.card : Colors.transparent,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(stepName(step, fresh),
                              style: AppTheme.f(18, weight: FontWeight.w800, color: gc.text, height: 1.2)),
                          const SizedBox(height: 2),
                          Text(line,
                              style: AppTheme.f(14,
                                  weight: FontWeight.w700,
                                  color: here ? Place.train.ink : gc.textSecondary,
                                  height: 1.3)),
                        ],
                      ),
                    ),
                    if (fresh != null) _figure(fresh, 62, 54),
                    const SizedBox(width: 6),
                    Icon(PhosphorIconsBold.caretRight, size: 14, color: gc.textTertiary),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    ]);
  }

  Widget _figure(Exercise ex, double width, double height) => ExcludeSemantics(
        child: SizedBox(
          width: width,
          child: ExerciseMedia(ex: ex, height: height, radius: 14, bordered: false, plain: true),
        ),
      );

  Widget _side(GymColors gc, {required bool past, required bool here, required bool first, required Widget child}) {
    final done = Place.train.tone, ahead = gc.bgRaised2;
    Widget bar(bool on, bool show) =>
        Expanded(child: Container(width: 4, color: show ? (on ? done : ahead) : Colors.transparent));
    return SizedBox(
      width: _rail,
      child: Stack(alignment: Alignment.center, children: [
        Column(children: [bar(past || here, !first), bar(past, true)]),
        child,
      ]),
    );
  }

  Widget _mark(GymColors gc, Course course, bool past, bool here, bool before) {
    if (here) {
      return Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(color: gc.bg, shape: BoxShape.circle),
        child: CalorieRing(
          pct: course.good / course.needed(fit.level),
          size: 58,
          stroke: 5,
          color: Place.train.tone,
          solid: true,
          child: Text('$n', style: AppTheme.f(n > 999 ? 14 : 18, weight: FontWeight.w900, color: gc.text)),
        ),
      );
    }
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: past ? Place.train.tone : gc.bgRaised2, shape: BoxShape.circle),
      child: past || before
          ? Icon(PhosphorIconsBold.check,
              size: 20, color: past ? kOnTone : gc.textSecondary, semanticLabel: t.stepNo(n))
          : Text('$n',
              style: AppTheme.f(n > 999 ? 13 : 16, weight: FontWeight.w800, color: gc.textSecondary)),
    );
  }

  Widget _part(GymColors gc, CourseStep step, bool reached) {
    final face = fit.courseMoveOf(step, CourseSlot.values[step.part % CourseSlot.values.length]);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _side(gc,
            past: reached,
            here: false,
            first: n == 1,
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(color: reached ? Place.train.tone : gc.bgRaised2, shape: BoxShape.circle),
              child: Icon(PhosphorIconsBold.flag, size: 24, color: reached ? kOnTone : gc.textSecondary),
            )),
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
            decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(32)),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(partName(step.part),
                      style: AppTheme.f(24, weight: FontWeight.w800, color: gc.text, height: 1.2)),
                  const SizedBox(height: 2),
                  Text(t.fromStep(n), style: AppTheme.f(14.5, weight: FontWeight.w800, color: Place.train.ink)),
                  Text(t.daysAWeek(fit.courseDaysIn(step.part == fit.course!.now.part ? fit.course!.now : step)),
                      style: AppTheme.f(14, weight: FontWeight.w700, color: gc.textSecondary)),
                ]),
              ),
              if (face != null) _figure(face, 92, 88),
            ]),
          ),
        ),
      ]),
    );
  }
}
