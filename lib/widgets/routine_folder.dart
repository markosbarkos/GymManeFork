import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/workout.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'exercise_media.dart';
import 'ui_kit.dart';

const kFolderHues = [
  Color(0xFFF3C7B1),
  Color(0xFFA78BDA),
  Color(0xFFA8C99E),
  Color(0xFF9CC2E8),
  Color(0xFFE8CF98),
  Color(0xFFE6A4B9),
];

Color folderHue(Routine r) =>
    kFolderHues[(r.color >= 0 ? r.color : r.id.codeUnits.fold<int>(0, (a, c) => a + c)) % kFolderHues.length];

class WorkoutTile extends StatelessWidget {
  const WorkoutTile({super.key, required this.routine, required this.onMenu});

  final Routine routine;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final r = routine;
    final n = r.exerciseIds.length, ago = fit.daysSinceDone(r.id);
    final first = fit.routineSlots(r).firstOrNull?.ex;
    final hue = folderHue(r);
    return Semantics(
      button: true,
      child: Pressable(
        scale: 0.975,
        onTap: () => first == null ? fit.openRoutine(r.id) : fit.openMyWorkout(r.id),
        onLongPress: onMenu,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 12),
          decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(32)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 10, end: 6),
                child: SizedBox(
                  height: 104,
                  width: double.infinity,
                  child: first == null
                      ? Icon(PhosphorIconsRegular.barbell, size: 44, color: gc.textTertiary)
                      : ExerciseMedia(ex: first, height: 104, radius: 18, bordered: false, plain: true),
                ),
              ),
              PositionedDirectional(
                top: 0,
                end: 0,
                child: Semantics(
                  button: true,
                  label: t.moreOptions,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onMenu,
                    child: SizedBox.square(
                      dimension: 38,
                      child: Icon(PhosphorIconsBold.dotsThree, size: 21, color: gc.textSecondary),
                    ),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(fit.routineTitle(r),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(16.5, weight: FontWeight.w800, color: gc.text, height: 1.2)),
                  const SizedBox(height: 2),
                  FitText(ago == null ? t.exerciseCount(n) : t.lastDoneAgo(ago),
                      style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.textSecondary)),
                ]),
              ),
              const SizedBox(width: 6),
              Semantics(
                button: true,
                label: '${n > 0 ? t.startWorkout : t.addExercises} · ${fit.routineTitle(r)}',
                child: Pressable(
                  scale: 0.9,
                  onTap: n > 0 ? () => fit.startRoutine(r) : () => fit.openRoutine(r.id),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: hue, shape: BoxShape.circle),
                    child: Icon(n > 0 ? PhosphorIconsFill.play : PhosphorIconsBold.plus,
                        size: 17, color: const Color(0xFF1A1512)),
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
