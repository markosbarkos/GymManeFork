import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/workout.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'exercise_media.dart';
import 'look_kit.dart';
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

class WorkoutRow extends StatelessWidget {
  const WorkoutRow({super.key, required this.routine, required this.onMenu});

  final Routine routine;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final r = routine;
    final n = r.exerciseIds.length, ago = fit.daysSinceDone(r.id);
    final first = fit.routineSlots(r).firstOrNull?.ex;
    final today = !r.archived && fit.pendingRoutinesOn(todayDate()).contains(r);
    final line = ago == null ? t.exerciseCount(n) : t.lastDoneAgo(ago);
    return Semantics(
      button: true,
      onLongPressHint: t.moreOptions,
      child: Pressable(
        scale: 0.98,
        onTap: () => first == null ? fit.openRoutine(r.id) : fit.openMyWorkout(r.id),
        onLongPress: onMenu,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 14, 6),
          child: Row(children: [
            SizedBox.square(
              dimension: 58,
              child: first == null
                  ? Icon(PhosphorIconsRegular.barbell, size: 30, color: gc.textTertiary)
                  : ExerciseMedia(ex: first, height: 58, radius: 14, bordered: false, plain: true),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(fit.routineTitle(r),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(16.5, weight: FontWeight.w800, color: gc.text, height: 1.2)),
                const SizedBox(height: 2),
                Text(today ? '${t.rotationRestToday} · $line' : line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(13.5,
                        weight: FontWeight.w700, color: today ? Place.train.ink : gc.textSecondary)),
              ]),
            ),
            const SizedBox(width: 10),
            Semantics(
              button: true,
              label: '${n > 0 ? t.startWorkout : t.addExercises} · ${fit.routineTitle(r)}',
              child: Pressable(
                scale: 0.9,
                onTap: n > 0 ? () => fit.startRoutine(r) : () => fit.openRoutine(r.id),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: folderHue(r), shape: BoxShape.circle),
                  child: Icon(n > 0 ? PhosphorIconsFill.play : PhosphorIconsBold.plus,
                      size: 18, color: const Color(0xFF1A1512)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
