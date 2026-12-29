import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../models/live_session.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/body_map.dart';
import '../widgets/exercise_media.dart';
import '../widgets/exercise_preview.dart';
import '../widgets/guide_kit.dart';
import '../widgets/svg_icon.dart';
import '../widgets/ui_kit.dart';
import 'exercise_picker.dart';

class TrainScreen extends StatefulWidget {
  const TrainScreen({super.key});

  @override
  State<TrainScreen> createState() => _TrainScreenState();
}

class _TrainScreenState extends State<TrainScreen> {
  bool _asked = false;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final review = fit.trainStep == 'review';
    if (!review) _asked = false;
    if (review && !_asked) {
      _asked = true;
      if (fit.sessionPicks.isEmpty && fit.trainKind == null && fit.selectedMuscles.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && fit.trainStep == 'review' && fit.route == 'train') showPicksSheet(context);
        });
      }
    }
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (review && _fromMuscles)
                  RoundBtn(icon: Ic.chevronLeft, onTap: fit.trainBack)
                else
                  RoundBtn(icon: Ic.closeThin, onTap: fit.closeTrain),
                if (!review) ...[
                  Text(titleCase(t.train), style: AppTheme.f(18, weight: FontWeight.w800, color: gc.text)),
                  const SizedBox(width: 36),
                ],
              ],
            ),
          ),
          Expanded(
            child: review
                ? _review(context, gc)
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: _select(context, gc),
                  ),
          ),
        ],
      ),
    );
  }

  bool get _fromMuscles => fit.trainKind != null || fit.selectedMuscles.isNotEmpty;

  Widget _select(BuildContext context, GymColors gc) {
    final hasSel = fit.selectedMuscles.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(t.step1.toUpperCase(),
            style: AppTheme.f(10.5,
                weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.5)),
        const SizedBox(height: 4),
        Text(t.chooseFocus, style: AppTheme.f(28, weight: FontWeight.w800, color: gc.text)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: gc.bgRaised,
            borderRadius: BorderRadius.circular(24),
          ),
          child: BodyMap(
            selected: fit.selectedMuscles.toSet(),
            onToggle: fit.toggleMuscle,
          ),
        ),
        const SizedBox(height: 6),
        Text(t.tapMuscles,
            textAlign: TextAlign.center, style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textTertiary)),
        const SizedBox(height: 14),
        Container(
          constraints: const BoxConstraints(minHeight: 38),
          alignment: Alignment.centerLeft,
          child: hasSel
              ? Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final id in fit.selectedMuscles) _chip(gc, id)],
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: t.continueBtn,
          bg: hasSel ? gc.ember : gc.bgRaised2,
          fg: hasSel ? gc.onEmber : gc.textTertiary,
          onTap: fit.trainContinue,
        ),
        const SizedBox(height: 26),
        Text(t.orStartWith.toUpperCase(),
            style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: _kindCard(gc, 'warmup', PhosphorIconsRegular.fire, t.warmupFocus, t.warmupFocusHint),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kindCard(gc, 'cardio', PhosphorIconsRegular.heartbeat, t.cardioFocus, t.cardioFocusHint),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _kindCard(GymColors gc, String kind, IconData icon, String title, String hint) => Pressable(
        onTap: () => fit.startKindWorkout(kind),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(20)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: gc.accentSoft, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 19, color: gc.accent),
            ),
            const SizedBox(height: 14),
            Text(title, style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text)),
            const SizedBox(height: 3),
            Text(hint, style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary, height: 1.3)),
          ]),
        ),
      );

  Widget _chip(GymColors gc, String id) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: gc.emberSoft, borderRadius: BorderRadius.circular(100)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(t.muscle(id), style: AppTheme.f(13, weight: FontWeight.w600, color: gc.ember)),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () => fit.toggleMuscle(id),
          child: SvgPathIcon(Ic.closeThin, size: 12, color: gc.ember),
        ),
      ]),
    );
  }

  String get _title {
    final kind = fit.trainKind;
    if (kind != null) return kind == 'cardio' ? t.cardioFocus : t.warmupFocus;
    final names = [for (final m in fit.selectedMuscles) t.muscle(m)];
    return switch (names.length) {
      0 => t.yourWorkout,
      1 => names.first,
      2 => t.twoMuscles(names.first, names.last.toLowerCase()),
      _ => names.length > 3 ? t.fullBody : t.twoMuscles('${names[0]}, ${names[1].toLowerCase()}', names[2].toLowerCase()),
    };
  }

  Widget _review(BuildContext context, GymColors gc) {
    final live = fit.logDay == null;
    final plan = live ? fit.pickPlan.exercises : const <SessionExercise>[];
    final n = fit.sessionPicks.length;
    final minutes = math.max(1, (fit.secondsFor(plan) / 60).round());
    final time = plan.any((e) => fit.goesBySets(e.id)) ? t.aboutMinutes(minutes) : t.doseMinutes(minutes);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: ScrollFade(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Semantics(
                    header: true,
                    child: Text(_title, style: AppTheme.f(30, weight: FontWeight.w800, color: gc.text, height: 38 / 30)),
                  ),
                  if (n > 0 && live) ...[
                    const SizedBox(height: 3),
                    Text('${t.exerciseCount(n)} · $time',
                        style: AppTheme.f(15, weight: FontWeight.w700, color: gc.textSecondary, height: 1.4)),
                  ],
                ]),
              ),
              if (live) ...[
                const SizedBox(height: 20),
                LevelPicker(fit.level),
              ],
              const SizedBox(height: 20),
              for (final (i, id) in fit.sessionPicks.toList().indexed)
                if (fit.exerciseById(id) case final ex?)
                  Padding(
                    key: ValueKey(id),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _row(context, gc, ex, live && i < plan.length ? doseOf(plan[i]) : muscleLabel(ex.primary)),
                  ),
              Semantics(
                button: true,
                child: Pressable(
                  onTap: () => showPicksSheet(context),
                  child: Container(
                    height: 52,
                    alignment: Alignment.center,
                    decoration: n > 0
                        ? null
                        : BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(PhosphorIconsRegular.plus, size: 17, color: gc.text.withValues(alpha: 0.77)),
                      const SizedBox(width: 9),
                      Text(sentenceCase(t.addExercise),
                          style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text.withValues(alpha: 0.77))),
                    ]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Semantics(
          button: true,
          enabled: n > 0,
          child: Pressable(
            onTap: n == 0 ? null : fit.startSession,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: n == 0 ? gc.bgRaised2 : gc.ember, borderRadius: BorderRadius.circular(100)),
              child: Text(live ? t.circuitStart : t.breathDone,
                  style: AppTheme.f(17, weight: FontWeight.w800, color: n == 0 ? gc.textTertiary : gc.onEmber)),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _row(BuildContext context, GymColors gc, Exercise ex, String dose) => Dismissible(
        key: ValueKey('pick-${ex.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          padding: const EdgeInsetsDirectional.only(end: 24),
          alignment: AlignmentDirectional.centerEnd,
          decoration: BoxDecoration(color: gc.danger.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(22)),
          child: Icon(PhosphorIconsRegular.trash, size: 21, color: gc.danger),
        ),
        onDismissed: (_) => fit.togglePick(ex.id),
        child: Semantics(
          button: true,
          child: Pressable(
            scale: 0.98,
            onTap: () => showPickSheet(context, ex.id),
            child: Container(
              padding: const EdgeInsets.fromLTRB(11, 11, 10, 11),
              decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
              child: Row(children: [
                Semantics(
                  button: true,
                  label: exerciseName(ex),
                  child: GestureDetector(
                    onTap: () => showExercisePreview(context, ex, suggestions: true),
                    child: SizedBox(width: 66, child: ExerciseMedia(ex: ex, height: 66, radius: 16, bordered: false)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(exerciseName(ex),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(16.5, weight: FontWeight.w700, color: gc.text, height: 22 / 16.5)),
                    const SizedBox(height: 2),
                    Text(dose, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.textSecondary, height: 20 / 14.5)),
                  ]),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: t.swapNamed(exerciseName(ex)),
                  child: Pressable(
                    scale: 0.88,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      fit.swapPick(ex.id);
                    },
                    child: SizedBox.square(
                      dimension: 46,
                      child: Icon(PhosphorIconsRegular.arrowsLeftRight, size: 21, color: gc.textSecondary),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
}
