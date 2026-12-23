import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../models/live_session.dart';
import '../models/workout.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/celebration.dart';
import '../widgets/dialogs.dart';
import '../widgets/entrance.dart';
import '../widgets/exercise_media.dart';
import '../widgets/exercise_preview.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/share_cards.dart';
import '../widgets/svg_icon.dart';
import '../widgets/ui_kit.dart';
import '../widgets/workout_heart.dart';
import 'exercise_picker.dart';
import 'guide_screen.dart';
import 'log_screen.dart';
import 'session_photos.dart';
import 'share_sheet.dart';
import 'sticker_screen.dart';

class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = fit.session;
    if (s == null) return const SizedBox.shrink();
    if (!s.complete) return s.manual ? const LogScreen() : const GuideScreen();
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        clipBehavior: Clip.none,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: _complete(context, context.gc),
      ),
    );
  }

  Widget _complete(BuildContext context, GymColors gc) {
    final prs = fit.gamification ? fit.summaryPrs : 0;
    final streak = fit.currentStreak;
    final goalHit = fit.goalPct >= 100;
    final vsLast = fit.summaryVsLast;
    final vol = fit.summaryVolumeKg;
    final sets = fit.session?.summarySets ?? 0;
    final next = fit.nextRoutineToday;

    return _Celebrate(
      active: sets > 0 && fit.gamification,
      child: Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Rise(index: 0, child: _finishHero(context, gc, prs: prs, streak: streak, goalHit: goalHit)),
            const SizedBox(height: 18),
            Rise(
              index: 1,
              child: Row(children: [
                Expanded(child: _sumCard(gc, t.duration, fit.summaryDurationLabel)),
                const SizedBox(width: 10),
                Expanded(child: _countUp(sets.toDouble(), (v) => _sumCard(gc, t.setsCaps, '${v.round()}'))),
                const SizedBox(width: 10),
                Expanded(child: _countUp(vol, (v) => _sumCard(gc, t.volume, fit.volumeLabel(v)))),
              ]),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: fit.forgotEndAt == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Rise(index: 2, child: _forgotCard(gc, fit.forgotEndAt!)),
                    ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: switch (fit.filedSession) {
                final filed? when WorkoutHeart.has(filed) =>
                  Padding(padding: const EdgeInsets.only(top: 10), child: WorkoutHeart(filed)),
                final filed? when fit.bandBringing(filed) =>
                  const Padding(padding: EdgeInsets.only(top: 10), child: HeartComing()),
                _ => const SizedBox(width: double.infinity),
              },
            ),
            if (vsLast != null || fit.summaryFirstTime) ...[
              const SizedBox(height: 10),
              Rise(
                index: 2,
                child: vsLast != null ? _vsLastCard(gc, vsLast) : _firstTimeCard(gc),
              ),
            ],
            if (prs > 0 && fit.summaryRecords.isNotEmpty) ...[
              const SizedBox(height: 10),
              Rise(index: 2, child: _recordsCard(context, gc, fit.summaryRecords)),
            ],
            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: fit.summaryLevelUp == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Rise(index: 3, child: _levelUpCard(context, gc, fit.summaryLevelUp!)),
                    ),
            ),
            if (fit.tuneTargets.isNotEmpty) ...[
              const SizedBox(height: 10),
              Rise(index: 3, child: _TuneCard(fit.tuneTargets)),
            ],
            if (fit.sessionExtras.isNotEmpty || identical(_extrasFor, fit.session)) ...[
              const SizedBox(height: 10),
              const Rise(index: 3, child: _ExtrasCard()),
            ],
            if (fit.filedSession case final filed?) ...[
              const SizedBox(height: 10),
              Rise(index: 3, child: SessionPhotos(filed)),
            ],
            if (next != null) ...[
              const SizedBox(height: 18),
              Rise(index: 3, child: _nextRoutineCard(gc, next)),
            ],
            const SizedBox(height: 18),
            Rise(
              index: 3,
              child: Row(children: [
                Expanded(
                  child: next == null
                      ? PrimaryButton(label: t.done, onTap: fit.saveAndExit)
                      : PrimaryButton(label: t.done, bg: gc.bgRaised, fg: gc.text, onTap: fit.saveAndExit),
                ),
                const SizedBox(width: 10),
                Semantics(
                  button: true,
                  label: t.share,
                  child: GestureDetector(
                    onTap: () => showShareSheet(context, initial: ShareKind.streak),
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(color: gc.bgRaised, shape: BoxShape.circle),
                      child: Icon(PhosphorIconsRegular.shareNetwork, size: 20, color: gc.text),
                    ),
                  ),
                ),
              ]),
            ),
            if (fit.sessionRoutine != null && fit.sessionEditedRoutine) ...[
              const SizedBox(height: 10),
              Rise(
                index: 4,
                child: GhostButton(
                  label: t.saveToRoutine,
                  icon: PhosphorIconsRegular.listChecks,
                  highlight: true,
                  onTap: () => _saveRoutine(context),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Rise(
              index: 4,
              child: GhostButton(
                label: t.keepTraining,
                icon: PhosphorIconsRegular.arrowCounterClockwise,
                onTap: () => _goOn(context),
              ),
            ),
            if (sets > 0 && fit.sessions.isNotEmpty) ...[
              const SizedBox(height: 10),
              Rise(
                index: 5,
                child: GhostButton(
                  label: t.stickerOpen,
                  icon: PhosphorIconsRegular.imageSquare,
                  onTap: () => showStickerEditor(context, fit.sessions.last, prs: prs),
                ),
              ),
            ],
            if (fit.sessionRoutine == null) ...[
              const SizedBox(height: 10),
              Rise(
                index: 6,
                child: GhostButton(
                  label: t.saveAsRoutine,
                  icon: PhosphorIconsRegular.listChecks,
                  onTap: () => _saveRoutine(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _goOn(BuildContext context) {
    final s = fit.session!;
    if (s.manual || s.exercises.any((e) => e.sets.any((st) => st.open))) {
      fit.continueSession();
    } else {
      showAddToSessionSheet(context, before: fit.continueSession);
    }
  }

  Widget _nextRoutineCard(GymColors gc, Routine next) {
    final today = fit.routinesOn(todayDate());
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: gc.bgRaised,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: gc.accent.withValues(alpha: 0.35), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.nextToday.toUpperCase(),
              style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.accent, letterSpacing: 1.4)),
          const SizedBox(height: 7),
          Text(fit.routineTitle(next),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.f(22, weight: FontWeight.w800, color: gc.text, height: 1.15)),
          const SizedBox(height: 5),
          Text(
              [
                t.exerciseCount(next.exerciseIds.length),
                if (today.length > 1) t.routineOfDay(today.indexOf(next) + 1, today.length),
              ].join(' · '),
              style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary)),
          const SizedBox(height: 16),
          PrimaryButton(label: t.startWorkout, icon: Ic.play, height: 52, onTap: fit.startNextRoutine),
        ],
      ),
    );
  }

  Future<void> _saveRoutine(BuildContext context) async {
    final accent = context.gc.sage;
    final routine = fit.sessionRoutine;
    if (routine != null) {
      final skip = await _confirmRoutineChanges(context, routine);
      if (skip == null || !context.mounted) return;
      fit.saveSessionIntoRoutine(skip: skip);
      showNotchToast(context, t.routineUpdated, icon: PhosphorIconsFill.listChecks, accent: accent);
      return;
    }
    final name = await askText(context, title: t.routineName, initial: fit.filedSession?.name ?? t.newRoutineName);
    if (name == null || !context.mounted || fit.saveSessionAsRoutine(name).isEmpty) return;
    showNotchToast(context, t.savedAsRoutine, icon: PhosphorIconsFill.listChecks, accent: accent);
  }

  Future<Set<String>?> _confirmRoutineChanges(BuildContext context, Routine routine) async {
    final gc = context.gc;
    final edits = fit.sessionRoutineEdits;
    final skip = {for (final e in edits) if (e.down) e.key};
    String named(Exercise ex, String? slot) {
      if (slot == null) return exerciseName(ex);
      final repeat = fit.routineRepeat(routine, slot);
      return repeat.of > 1
          ? '${exerciseName(ex)} (${t.routineRepeatTag(repeat.n, repeat.of).toLowerCase()})'
          : exerciseName(ex);
    }

    (IconData, Color, String) look(({String key, String kind, Exercise ex, Exercise? was, String? slot, String detail, bool down}) e) =>
        switch (e.kind) {
          'add' => (PhosphorIconsBold.plus, gc.sage, exerciseName(e.ex)),
          'remove' => (PhosphorIconsBold.minus, gc.danger, exerciseName(e.ex)),
          'swap' => (
              PhosphorIconsBold.arrowsLeftRight,
              gc.brass,
              e.was == null ? exerciseName(e.ex) : '${exerciseName(e.was!)} → ${exerciseName(e.ex)}'
            ),
          'order' => (PhosphorIconsBold.arrowsDownUp, gc.brass, t.routineOrderChanged),
          'sets' => (
              PhosphorIconsBold.stack,
              gc.brass,
              '${named(e.ex, e.slot)} · ${e.detail} ${t.statSets.toLowerCase()}'
            ),
          'reps' => (
              PhosphorIconsBold.repeat,
              gc.brass,
              '${named(e.ex, e.slot)} · ${t.repsTitle.toLowerCase()} ${e.detail}'
            ),
          _ => (
              PhosphorIconsBold.barbell,
              gc.brass,
              '${named(e.ex, e.slot)} · ${t.weightLabel.toLowerCase()} ${e.detail}'
            ),
        };

    final ok = await showAppDialog<bool>(
      context: context,
      builder: (dctx) => StatefulBuilder(
        builder: (dctx, setDialog) {
          Widget row(({String key, String kind, Exercise ex, Exercise? was, String? slot, String detail, bool down}) e) {
            final (icon, color, text) = look(e);
            final on = !skip.contains(e.key);
            return Semantics(
              checked: on,
              label: text,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setDialog(() => on ? skip.add(e.key) : skip.remove(e.key));
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: on ? 1 : 0.4,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(color: color.withValues(alpha: 0.16), shape: BoxShape.circle),
                        child: Icon(icon, size: 13, color: color),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 180),
                        style: AppTheme.f(14, weight: FontWeight.w600, color: on ? gc.text : gc.textTertiary),
                        child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                    const SizedBox(width: 10),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: on ? gc.accent : Colors.transparent,
                        border: Border.all(color: on ? gc.accent : gc.textTertiary, width: 1.5),
                      ),
                      child: on ? Icon(PhosphorIconsBold.check, size: 12, color: gc.onEmber) : null,
                    ),
                  ]),
                ),
              ),
            );
          }

          final any = edits.any((e) => !skip.contains(e.key));
          return appDialog(
            gc,
            title: Text(t.saveChangesTitle(fit.routineTitle(routine)),
                style: AppTheme.f(19, weight: FontWeight.w800, color: gc.text)),
            content: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(dctx).height * 0.45),
              child: SheetScroll(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(edits.length > 1 ? t.saveChangesPickBody : t.saveChangesBody,
                        style: AppTheme.f(13.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.45)),
                    const SizedBox(height: 12),
                    for (final e in edits) row(e),
                  ],
                ),
              ),
            ),
            actions: [
              dialogAction(t.cancel, gc.textSecondary, () => Navigator.of(dctx).pop(false), strong: false),
              dialogAction(t.save, any ? gc.accent : gc.textTertiary, () {
                if (any) Navigator.of(dctx).pop(true);
              }),
            ],
          );
        },
      ),
    );
    return ok == true ? skip : null;
  }

  Widget _countUp(double to, Widget Function(double v) builder) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: to),
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => builder(v),
      );

  Widget _finishHero(BuildContext context, GymColors gc,
      {required int prs, required int streak, required bool goalHit}) {
    final filed = fit.sessionRoutine == null ? fit.filedSession : null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          color: gc.bgRaised,

          borderRadius: BorderRadius.circular(24),
        ),
        child: Stack(
          children: [
            Positioned(
              left: -45,
              bottom: -45,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(color: gc.accentSoft, shape: BoxShape.circle),
              ),
            ),
            Positioned(
              right: -14,
              top: -6,
              bottom: -6,
              child: Opacity(
                opacity: 0.45,
                child: Image.asset('assets/img/runner.png', fit: BoxFit.fitHeight),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text(t.sessionComplete.toUpperCase(),
                        style: AppTheme.f(11, weight: FontWeight.w600, color: gc.brass, letterSpacing: 1.4)),
                    if (prs > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration:
                            BoxDecoration(color: gc.accentSoft, borderRadius: BorderRadius.circular(100)),
                        child: Text(t.prCount(prs),
                            style: AppTheme.f(10, weight: FontWeight.w700, color: gc.accent)),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 210),
                    child: Text(t.finishHeadline(prs: prs, streak: streak, goalHit: goalHit),
                        style: AppTheme.f(28, weight: FontWeight.w700, color: gc.text, height: 1.05)),
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 230),
                    child: Text(t.finishBody(prs: prs, streak: streak, goalHit: goalHit),
                        style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary, height: 1.35)),
                  ),
                  if (filed != null) ...[
                    const SizedBox(height: 14),
                    _namePill(context, gc, filed),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _namePill(BuildContext context, GymColors gc, LoggedSession filed) {
    final name = filed.name;
    return Semantics(
      button: true,
      label: t.sessionName,
      child: GestureDetector(
        onTap: () async {
          final v = await askText(context, title: t.sessionName, initial: name ?? '', hint: t.sessionNameHint);
          if (v != null) fit.renameSession(filed, v);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 230),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: name == null ? gc.bgRaised2 : gc.accentSoft,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(PhosphorIconsRegular.pencilSimple, size: 13, color: name == null ? gc.textSecondary : gc.accent),
              const SizedBox(width: 6),
              Flexible(
                child: Text(name ?? t.nameWorkout,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(12.5,
                        weight: FontWeight.w700, color: name == null ? gc.textSecondary : gc.accent)),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _vsLastCard(GymColors gc, int pct) {
    final up = pct >= 0;
    return SoftCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(children: [
        SvgPathIcon(Ic.trendUp, size: 16, color: up ? gc.sage : gc.textTertiary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(t.vsLastTime,
              style: AppTheme.f(11, weight: FontWeight.w600, color: gc.textSecondary, letterSpacing: 0.4)),
        ),
        Text('${up ? '+' : ''}$pct%',
            style: AppTheme.f(16, weight: FontWeight.w700, color: up ? gc.sage : gc.textSecondary)),
      ]),
    );
  }

  Widget _forgotCard(GymColors gc, DateTime at) {
    final time = t.clockTime(at);
    return SoftCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(PhosphorIconsRegular.clockCounterClockwise, size: 18, color: gc.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.forgotEndTitle, style: AppTheme.f(15, weight: FontWeight.w800, color: gc.text)),
              const SizedBox(height: 3),
              Text(t.forgotEndBody(time),
                  style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.35)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        PrimaryButton(
          label: t.forgotEndAction(time),
          height: 44,
          onTap: () {
            HapticFeedback.selectionClick();
            fit.endAtLastSet();
          },
        ),
      ]),
    );
  }

  Widget _levelUpCard(BuildContext context, GymColors gc, ({Exercise from, Exercise to, int reps}) level) {
    final inRoutine = fit.levelUpInRoutine;
    Widget link(String label, VoidCallback onTap) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Text(label, style: AppTheme.f(13, weight: FontWeight.w600, color: gc.textSecondary)),
          ),
        );
    return SoftCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Semantics(
              button: true,
              label: t.levelUpSee,
              child: GestureDetector(
                onTap: () => showExercisePreview(context, level.to),
                child: SizedBox(width: 64, child: ExerciseMedia(ex: level.to, height: 64, radius: 14)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(PhosphorIconsBold.trendUp, size: 13, color: gc.sage),
                  const SizedBox(width: 6),
                  Text(t.levelUpKicker,
                      style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.sage, letterSpacing: 1.4)),
                ]),
                const SizedBox(height: 4),
                Text(exerciseName(level.to),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(17, weight: FontWeight.w800, color: gc.text)),
                const SizedBox(height: 3),
                Text(t.levelUpBody(level.reps, exerciseName(level.from)),
                    style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.35)),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          Pressable(
            onTap: () {
              if (!inRoutine) {
                showExercisePreview(context, level.to);
                return;
              }
              final name = exerciseName(level.to);
              final routine = fit.levelUpSwap();
              if (routine == null) return;
              HapticFeedback.lightImpact();
              showNotchToast(context, t.levelUpSwapped(name, routine),
                  icon: PhosphorIconsFill.checkCircle, accent: gc.sage);
            },
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: gc.sageSoft, borderRadius: BorderRadius.circular(100)),
              child: Text(inRoutine ? t.levelUpSwap(fit.routineTitle(fit.sessionRoutine!)) : t.levelUpSee,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(14, weight: FontWeight.w700, color: gc.sage)),
            ),
          ),
          const SizedBox(height: 2),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            link(t.levelUpLater, fit.levelUpLater),
            Text('·', style: AppTheme.f(13, color: gc.textTertiary)),
            link(t.levelUpStay, () {
              final undo = fit.levelUpStay();
              if (undo == null) return;
              showNotchToast(context, t.levelUpStayed,
                  icon: PhosphorIconsRegular.bellSlash,
                  accent: gc.accent,
                  action: t.undo,
                  onTap: undo,
                  duration: const Duration(milliseconds: 3600));
            }),
          ]),
        ],
      ),
    );
  }

  Widget _recordsCard(BuildContext context, GymColors gc, List<(LoggedExercise, LoggedSet)> records) {
    const shown = 5;
    Widget row((LoggedExercise, LoggedSet) r) {
      final (e, st) = r;
      final ex = fit.exerciseById(e.id);
      return Semantics(
        button: ex != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: ex == null ? null : () => showExercisePreview(context, ex),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Expanded(
                child: Text(e.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.text)),
              ),
              const SizedBox(width: 12),
              Ltr(
                child: Text(fit.loggedSetLabel(st, id: e.id),
                    style: AppTheme.f(13, weight: FontWeight.w700, color: gc.accent)),
              ),
            ]),
          ),
        ),
      );
    }

    return SoftCard(
      radius: 16,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(PhosphorIconsRegular.trophy, size: 16, color: gc.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(t.reportRecords.toUpperCase(),
                style: AppTheme.f(11, weight: FontWeight.w600, color: gc.textSecondary, letterSpacing: 0.4)),
          ),
          if (records.length > shown)
            Text('+${records.length - shown}',
                style: AppTheme.f(12, weight: FontWeight.w700, color: gc.textSecondary)),
        ]),
        const SizedBox(height: 6),
        for (final r in records.take(shown)) row(r),
      ]),
    );
  }

  Widget _firstTimeCard(GymColors gc) {
    return SoftCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(children: [
        SvgPathIcon(Ic.flame, size: 16, color: gc.accent),
        const SizedBox(width: 12),
        Expanded(child: Text(t.firstTime, style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary))),
      ]),
    );
  }

  Widget _sumCard(GymColors gc, String label, String value) {
    return SoftCard(
      radius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FitText(label,
              style: AppTheme.f(10, weight: FontWeight.w600, color: gc.textSecondary, letterSpacing: 0.4)),
          const SizedBox(height: 4),
          FitText(value, style: AppTheme.f(18, weight: FontWeight.w700, color: gc.text)),
        ],
      ),
    );
  }
}

class _Celebrate extends StatefulWidget {
  const _Celebrate({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_Celebrate> createState() => _CelebrateState();
}

class _CelebrateState extends State<_Celebrate> {
  static Object? _shownFor;

  @override
  void initState() {
    super.initState();
    final s = fit.session;
    if (!widget.active || s == null || identical(_shownFor, s)) return;
    _shownFor = s;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final gc = context.gc;
      celebrate(context, colors: [gc.accent, gc.brass, gc.sage, gc.text]);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Object? _extrasFor;

class _TuneCard extends StatelessWidget {
  const _TuneCard(this.targets);

  final List<({String muscle, String exId})> targets;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final routine = fit.sessionRoutine;
    if (routine == null) return const SizedBox.shrink();
    return SoftCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.tuneTitle.toUpperCase(),
            style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
        const SizedBox(height: 4),
        Text(t.tuneHint,
            style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.35)),
        const SizedBox(height: 6),
        for (final m in targets) _row(gc, routine, m),
      ]),
    );
  }

  Widget _row(GymColors gc, Routine routine, ({String muscle, String exId}) m) {
    final vote = fit.muscleVote(m.muscle);
    final ex = fit.exerciseById(slotExercise(m.exId));
    final sets = fit.routineSets(routine, m.exId);
    void pick(int v) => fit.voteMuscle(m.muscle, vote == v ? null : v);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(muscleLabel(m.muscle),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text)),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topLeft,
          child: vote == null || ex == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(vote == 0 ? t.tuneSame : t.tuneNext(t.setCount(sets), exerciseName(ex)),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(11.5,
                          weight: FontWeight.w600, color: vote == 0 ? gc.textSecondary : gc.sage, height: 1.3)),
                ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: SegToggle([
              SegOption(t.tuneLess, vote == 1, () => pick(1)),
              SegOption(t.tuneRight, vote == 0, () => pick(0)),
              SegOption(t.tuneMore, vote == -1, () => pick(-1)),
            ], hPad: 16),
          ),
        ),
      ]),
    );
  }
}

class _ExtrasCard extends StatefulWidget {
  const _ExtrasCard();

  @override
  State<_ExtrasCard> createState() => _ExtrasCardState();
}

class _ExtrasCardState extends State<_ExtrasCard> {
  late final List<SessionExercise> _extras = fit.sessionExtras;
  final Set<String> _added = {};

  @override
  void initState() {
    super.initState();
    _extrasFor = fit.session;
  }

  String _summary(SessionExercise e) {
    final working = e.sets.where((st) => st.done && st.counts).toList();
    final done = working.isEmpty ? e.sets.where((st) => st.done).toList() : working;
    return fit.setsSummary([for (final st in done) st.logged]);
  }

  String _name(SessionExercise e) {
    final ex = fit.exerciseById(e.id);
    return ex == null ? e.name : exerciseName(ex);
  }

  void _add(SessionExercise e) {
    if (!fit.addExtraToRoutine(e.id)) return;
    HapticFeedback.mediumImpact();
    setState(() => _added.add(e.id));
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final routine = fit.sessionRoutine;
    if (_extras.isEmpty || routine == null) return const SizedBox.shrink();
    return SoftCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.newInWorkout.toUpperCase(),
            style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.brass, letterSpacing: 1.4)),
        const SizedBox(height: 4),
        Text(t.newInWorkoutHint(fit.routineTitle(routine)),
            style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.35)),
        const SizedBox(height: 8),
        for (final e in _extras)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              if (fit.exerciseById(e.id) case final ex?)
                SizedBox(width: 44, child: ExerciseMedia(ex: ex, height: 44, radius: 12)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_name(e),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text)),
                  const SizedBox(height: 2),
                  Text(_summary(e),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary)),
                ]),
              ),
              const SizedBox(width: 10),
              Pressable(
                scale: 0.94,
                onTap: _added.contains(e.id) ? null : () => _add(e),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _added.contains(e.id) ? gc.sageSoft : gc.bgRaised2,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _added.contains(e.id)
                        ? Row(key: const ValueKey('done'), mainAxisSize: MainAxisSize.min, children: [
                            Icon(PhosphorIconsBold.check, size: 13, color: gc.sage),
                            const SizedBox(width: 5),
                            Text(t.addedToRoutine, style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.sage)),
                          ])
                        : Row(key: const ValueKey('add'), mainAxisSize: MainAxisSize.min, children: [
                            Icon(PhosphorIconsBold.plus, size: 13, color: gc.text),
                            const SizedBox(width: 5),
                            Text(t.addShort, style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.text)),
                          ]),
                  ),
                ),
              ),
            ]),
          ),
      ]),
    );
  }
}

