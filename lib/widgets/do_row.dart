import 'package:flutter/material.dart';

import '../models/exercise.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'exercise_media.dart';
import 'ui_kit.dart';

class DoRow extends StatelessWidget {
  const DoRow(this.ex, this.line, {super.key, required this.onTap, this.trailing});

  final Exercise ex;
  final String line;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      button: true,
      child: Pressable(
        scale: 0.98,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            SizedBox(width: 72, child: ExerciseMedia(ex: ex, height: 64, radius: 16, bordered: false, plain: true)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                WholeWords(exerciseName(ex), maxLines: 4,
                    style: AppTheme.f(17, weight: FontWeight.w700, color: gc.text, height: 1.25)),
                const SizedBox(height: 1),
                Text(line, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.textSecondary, height: 1.35)),
              ]),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ]),
        ),
      ),
    );
  }
}
