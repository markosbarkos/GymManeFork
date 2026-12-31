import 'dart:math' as math;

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
import '../widgets/body_map.dart';
import '../widgets/celebration.dart';
import '../widgets/dialogs.dart';
import '../widgets/exercise_media.dart';
import '../widgets/exercise_preview.dart';
import '../widgets/feats_sheet.dart';
import '../widgets/glass.dart';
import '../widgets/guide_kit.dart' show FirstLook;
import '../widgets/liquid_notch.dart';
import '../widgets/look_kit.dart';
import '../widgets/share_cards.dart';
import '../widgets/svg_icon.dart';
import '../widgets/tones.dart';
import '../widgets/ui_kit.dart';
import '../widgets/workout_heart.dart';
import 'exercise_picker.dart';
import 'guide_screen.dart';
import 'log_screen.dart';
import 'share_sheet.dart';

class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = fit.session;
    if (s == null) return const SizedBox.shrink();
    if (!s.complete) return s.manual ? const LogScreen() : const GuideScreen();
    final asks = s.course != null && s.ended == null && (s.summarySets ?? 0) > 0;
    return _Celebrate(
      active: (s.summarySets ?? 0) > 0 && s.ended == null,
      child: FirstLook(wait: const Duration(milliseconds: 500), child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  TopKey(PhosphorIconsRegular.caretDown, size: 23, label: t.done, onTap: fit.saveAndExit),
                  TopKey(PhosphorIconsBold.dotsThree, size: 25, label: t.moreOptions, onTap: () => _more(context)),
                ]),
                const SizedBox(height: 10),
                Expanded(
                  child: asks ? _howWasIt(context, context.gc, s) : _card(context, context.gc, s),
                ),
              ]),
            ),
          ),
        ),
      )),
    );
  }

  bool _didAll(WorkoutSession s) => s.exercises.every((e) => e.sets.every((st) => st.done || !st.counts));

  Widget _howWasIt(BuildContext context, GymColors gc, WorkoutSession s) => LookCard(
        child: ScrollFade(
          child: CustomScrollView(physics: const ClampingScrollPhysics(), slivers: [
            SliverToBoxAdapter(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                CardHead(t.courseWorkout, line: _didAll(s) ? t.allMovesDone : t.endCounts),
                if (_feats(context) case final feats when feats.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                    child: Wrap(spacing: 8, runSpacing: 8, children: [for (final chip in feats) _chip(gc, chip)]),
                  ),
              ]),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(t.howWasIt, style: AppTheme.f(40, weight: FontWeight.w900, color: gc.text, height: 1.1)),
                      ),
                    ),
                  ),
                ),
                for (final (i, (label, felt)) in [(t.wasEasy, 1), (t.wasRight, 0), (t.wasHard, -1)].indexed) ...[
                  if (i > 0) const SizedBox(height: 8),
                  BigChoice(label, onTap: () => fit.courseAnswer(felt)),
                ],
              ]),
            ),
          ]),
        ),
      );

  Widget _card(BuildContext context, GymColors gc, WorkoutSession s) {
    final filed = fit.filedSession;
    final all = filed?.exercises ?? const <LoggedExercise>[], worked = all.where((e) => e.workingSets.isNotEmpty).length;
    final sets = s.summarySets ?? 0, moves = worked > 0 ? worked : all.length;
    final minutes = math.max(sets > 0 ? 1 : 0, ((s.summaryDuration ?? 0) / 60).round());
    final lone = s.lone && sets > 0;
    final title = lone
        ? s.exercises.first.name
        : filed == null
            ? titleCase(t.sessionComplete)
            : fit.sessionHeading(filed);
    final line = lone ? t.setsDone(sets) : (s.ended == null ? t.loggedLine : t.endCounts);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      decoration: BoxDecoration(color: Place.train.card, borderRadius: BorderRadius.circular(42)),
      child: CustomScrollView(physics: const ClampingScrollPhysics(), slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              LookTitle(title),
              const SizedBox(height: 2),
              Text(line, style: AppTheme.f(16.5, weight: FontWeight.w800, color: Place.train.ink, height: 23 / 16.5)),
            ]),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: lone
                    ? _allDone(gc, s)
                    : ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 330),
                        child: FittedBox(
                          child: MiniBody(sets: filed == null ? const {} : fit.musclesTrained(filed), height: 120),
                        ),
                      ),
              ),
            ),
            if (!lone) ...[
              Row(children: [
                for (final (n, unit) in [
                  (minutes, t.minutesUnit),
                  (sets, t.setsUnit(sets)),
                  (moves, t.movesUnit(moves)),
                ])
                  Expanded(child: _number(gc, n, unit)),
              ]),
              const SizedBox(height: 16),
            ],
            _chips(context, gc),
            Dock([DockKey(label: titleCase(t.done), main: true, onTap: fit.saveAndExit)]),
          ]),
        ),
      ]),
    );
  }

  Widget _allDone(GymColors gc, WorkoutSession s) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        DoneCheck(color: Place.train.tone, size: 160),
        const SizedBox(height: 26),
        Text(s.ended == null ? t.allDone : t.endCounts,
            textAlign: TextAlign.center,
            style: AppTheme.f(s.ended == null ? 40 : 30, weight: FontWeight.w900, color: gc.text, height: 1.1)),
      ]);

  Widget _number(GymColors gc, int n, String unit) => Column(children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: _countUp(
              n.toDouble(),
              (v) => Text('${v.round()}',
                  style: AppTheme.f(36, weight: FontWeight.w900, color: gc.text, height: 1.1)
                      .copyWith(fontFeatures: const [FontFeature.tabularFigures()]))),
        ),
        Text(unit, style: AppTheme.f(15, weight: FontWeight.w700, color: gc.textSecondary)),
      ]);

  Widget _chips(BuildContext context, GymColors gc) {
    final forgot = fit.forgotEndAt, next = fit.nextRoutineToday, level = fit.summaryLevelUp;
    final chips = [
      if (forgot != null)
        (PhosphorIconsBold.clockCounterClockwise, t.forgotEndAction(t.clockTime(forgot)), fit.endAtLastSet),
      ..._feats(context),
      if (next != null) (PhosphorIconsFill.play, t.nextNamed(fit.routineTitle(next)), fit.startNextRoutine),
      if (fit.couldCount) (PhosphorIconsBold.path, t.countForCourse, fit.countForCourse),
      if (fit.sessionRoutine != null && fit.sessionEditedRoutine)
        (PhosphorIconsBold.listChecks, t.saveChangesShort, () => _saveRoutine(context)),
      if (fit.summaryPrs > 0) (PhosphorIconsFill.trophy, t.prCount(fit.summaryPrs), () => _details(context)),
      if (level != null) (PhosphorIconsBold.trendUp, t.tryNamed(exerciseName(level.to)), () => _details(context)),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
        for (final chip in chips.take(3)) _chip(gc, chip),
      ]),
    );
  }

  List<(IconData, String, VoidCallback)> _feats(BuildContext context) => [
        for (final key in fit.featsJustNow.take(2)) (kFeatIcon, featName(key), () => showFeats(context)),
      ];

  Widget _chip(GymColors gc, (IconData, String, VoidCallback) chip) {
    final (icon, label, onTap) = chip;
    return Semantics(
      button: true,
      child: Pressable(
        scale: 0.95,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(color: softFill(gc), borderRadius: BorderRadius.circular(22)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 17, color: Place.train.ink),
            const SizedBox(width: 8),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(15, weight: FontWeight.w800, color: gc.text)),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _more(BuildContext context) async {
    final filed = fit.filedSession, routine = fit.sessionRoutine;
    final pick = await showAppSheet<void Function(BuildContext)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        OptionItem row(IconData icon, String label, void Function(BuildContext) act) =>
            OptionItem(label, icon: icon, onTap: () => Navigator.of(sheet).pop(act));
        return AppSheet(children: [
          OptionGroup([
            if (filed != null) row(PhosphorIconsRegular.chartBar, t.foodDetails, _details),
            if (filed != null && routine == null) row(PhosphorIconsRegular.pencilSimple, t.nameWorkout, _name),
            row(PhosphorIconsRegular.shareNetwork, t.shareIt, (c) => showShareSheet(c, initial: ShareKind.streak)),
            if (routine != null && fit.sessionEditedRoutine)
              row(PhosphorIconsRegular.listChecks, titleCase(t.saveToRoutine), _saveRoutine)
            else if (routine == null)
              row(PhosphorIconsRegular.listChecks, titleCase(t.saveAsRoutine), _saveRoutine),
            row(PhosphorIconsRegular.arrowCounterClockwise, t.keepTraining, _goOn),
          ]),
        ]);
      },
    );
    if (pick != null && context.mounted && fit.isSessionComplete) pick(context);
  }

  Future<void> _name(BuildContext context) async {
    final filed = fit.filedSession;
    if (filed == null) return;
    final v = await askText(context, title: t.sessionName, initial: filed.name ?? '', hint: t.sessionNameHint);
    if (v != null) fit.renameSession(filed, v);
  }

  void _details(BuildContext context) => showAppSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheet) => AnimatedBuilder(
          animation: fit,
          builder: (sheet, _) {
            final gc = sheet.gc, s = fit.session;
            if (s == null || !s.complete) return const SizedBox.shrink();
            final filed = fit.filedSession, vsLast = fit.summaryVsLast, level = fit.summaryLevelUp;
            final cards = [
              Row(children: [
                Expanded(child: _sumCard(gc, t.duration, fit.summaryDurationLabel)),
                const SizedBox(width: 10),
                Expanded(child: _sumCard(gc, t.setsCaps, '${s.summarySets ?? 0}')),
                const SizedBox(width: 10),
                Expanded(child: _sumCard(gc, t.volume, fit.volumeLabel(fit.summaryVolumeKg))),
              ]),
              if (fit.forgotEndAt case final at?) _forgotCard(gc, at),
              if (filed != null && WorkoutHeart.has(filed))
                WorkoutHeart(filed)
              else if (filed != null && fit.bandBringing(filed))
                const HeartComing(),
              if (vsLast != null) _vsLastCard(gc, vsLast) else if (fit.summaryFirstTime) _firstTimeCard(gc),
              if (fit.summaryPrs > 0 && fit.summaryRecords.isNotEmpty) _recordsCard(sheet, gc, fit.summaryRecords),
              if (level != null) _levelUpCard(sheet, gc, level),
              if (fit.tuneTargets.isNotEmpty) _TuneCard(fit.tuneTargets),
              if (fit.sessionExtras.isNotEmpty || identical(_extrasFor, s)) const _ExtrasCard(),
            ];
            return AppSheet(children: [
              SheetTitle(filed == null ? titleCase(t.sessionComplete) : fit.sessionHeading(filed)),
              const SizedBox(height: 16),
              for (final (i, card) in cards.indexed) ...[if (i > 0) const SizedBox(height: 10), card],
            ]);
          },
        ),
      );

  void _goOn(BuildContext context) {
    final s = fit.session!;
    if (s.manual || s.exercises.any((e) => e.sets.any((st) => st.open))) {
      fit.continueSession();
    } else {
      showAddToSessionSheet(context, before: fit.continueSession);
    }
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
          Icon(PhosphorIconsFill.trophy, size: 16, color: Tone.yellow.color),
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
        SvgPathIcon(Ic.flame, size: 16, color: Tone.orange.color),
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
  VoidCallback? _stop;

  @override
  void initState() {
    super.initState();
    final s = fit.session;
    if (!widget.active || s == null || identical(_shownFor, s)) return;
    _shownFor = s;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final gc = context.gc;
      _stop = celebrate(context, colors: [gc.accent, gc.brass, gc.sage, gc.text]);
    });
  }

  @override
  void dispose() {
    _stop?.call();
    super.dispose();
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
    return fit.setsSummary([for (final st in done) st.logged], id: e.id);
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

