import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../catalog/short_steps.dart';
import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../models/guide.dart';
import '../models/live_session.dart';
import '../models/workout.dart';
import '../services/heart_rate.dart';
import '../services/librepods_hrm.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/exercise_media.dart';
import '../widgets/glass.dart';
import '../widgets/guide_art.dart';
import '../widgets/guide_kit.dart';
import '../widgets/guide_sheets.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/look_kit.dart';
import '../widgets/ui_kit.dart';
import '../widgets/workout_notes.dart';

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _beat = ValueNotifier(0);
  GuideClock? _weighing;
  GuideClock? _seen = fit.guide;
  Timer? _fresh, _skipped, _wentBack;
  bool _calm = false;

  @override
  void initState() {
    super.initState();
    _fresh = Timer(_doubleTap, () {});
    _ticker = createTicker((_) => _beat.value++);
    fit.addListener(_follow);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm = MediaQuery.disableAnimationsOf(context);
    _run();
  }

  bool get _moves {
    final g = fit.guide, e = fit.currentExercise;
    if (g == null || !g.running) return false;
    if (!g.counted) return true;
    final ex = e == null ? null : fit.exerciseById(e.id);
    return ex != null && ex.art.isNotEmpty && !fit.calmMotion && !_calm && !fit.hasCustomMedia(ex.id);
  }

  @override
  void dispose() {
    fit.removeListener(_follow);
    _fresh?.cancel();
    _skipped?.cancel();
    _wentBack?.cancel();
    _ticker.dispose();
    _beat.dispose();
    super.dispose();
  }

  void _follow() {
    if (!mounted) return;
    setState(() {});
    if (!identical(fit.guide, _seen)) {
      _seen = fit.guide;
      _fresh?.cancel();
      _fresh = Timer(_doubleTap, () {});
      _skipped?.cancel();
      _skipped = Timer(_quickTap, () {});
    }
    _run();
  }

  void _run() {
    final run = _moves;
    if (run == _ticker.isActive) return;
    if (run) {
      _ticker.start();
    } else {
      _ticker.stop();
      _beat.value++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = fit.session, g = fit.guide, e = fit.currentExercise;
    if (s == null || g == null || e == null || g.set >= e.sets.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && fit.guiding && fit.guide == null) fit.guideEnd();
      });
      return const SizedBox.expand();
    }
    return SafeArea(
      bottom: false,
      child: Center(
        child: LayoutBuilder(builder: (context, room) {
          final flat = room.maxHeight < 520 && room.maxWidth > room.maxHeight * 1.2;
          return RepaintBoundary(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: flat ? 900 : 560),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                child: Column(children: [
                  _top(context.gc),
                  const SizedBox(height: 10),
                  Expanded(child: _box(context, s, e, g, flat: flat)),
                ]),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _top(GymColors gc) => Row(children: [
        TopKey(PhosphorIconsRegular.caretDown, size: 23, label: t.stepOutOfWorkout, onTap: fit.parkSession),
        const SizedBox(width: 8),
        Expanded(
          child: ValueListenableBuilder<int>(
            valueListenable: fit.clock,
            builder: (_, _, _) {
              final bars = fit.guideCounts ? fit.guideSetBars : fit.guideProgress.bars;
              final where = guideWhere();
              return Column(mainAxisSize: MainAxisSize.min, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (where != null)
                    Flexible(
                      child: Text(where,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.f(14, weight: FontWeight.w700, color: gc.textSecondary, height: 17 / 14)),
                    ),
                  _heart(gc, apart: where != null),
                ]),
                const SizedBox(height: 7),
                ExcludeSemantics(
                  child: Row(children: [
                    for (final (i, full) in bars.indexed) ...[
                      if (i > 0) SizedBox(width: bars.length > 9 ? 3 : 5),
                      Expanded(
                        child: RepaintBoundary(
                          child: Container(
                            height: 5,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(3)),
                            child: AnimatedFractionallySizedBox(
                              duration: const Duration(milliseconds: 500),
                              alignment: AlignmentDirectional.centerStart,
                              widthFactor: full,
                              heightFactor: 1,
                              child: DecoratedBox(
                                  decoration: BoxDecoration(color: gc.ember, borderRadius: BorderRadius.circular(3))),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ]),
                ),
              ]);
            },
          ),
        ),
        const SizedBox(width: 8),
        TopKey(PhosphorIconsBold.dotsThree, size: 25, label: t.moreOptions, onTap: _more),
      ]);

  Widget _heart(GymColors gc, {required bool apart}) => ListenableBuilder(
        listenable: Listenable.merge([HeartRate.strap.bpm, LiveHeartRate.bpm]),
        builder: (_, _) {
          final bpm = HeartRate.strap.bpm.value ?? LiveHeartRate.bpm.value;
          if (bpm == null) return const SizedBox.shrink();
          return Semantics(
            label: '$bpm ${t.healthBpm}',
            excludeSemantics: true,
            child: Padding(
              padding: EdgeInsetsDirectional.only(start: apart ? 12 : 0),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(PhosphorIconsFill.heart, size: 15, color: Color(0xFFFF4D6D)),
                const SizedBox(width: 5),
                Text('$bpm', style: AppTheme.f(14, weight: FontWeight.w800, color: gc.text, height: 17 / 14)),
              ]),
            ),
          );
        },
      );

  Widget _box(BuildContext context, WorkoutSession s, SessionExercise e, GuideClock g, {required bool flat}) {
    final gc = context.gc;
    final look = phaseLook(g.phase);
    final ex = fit.exerciseById(e.id);
    final art = AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: g.phase == Phase.rest ? 0.45 : 1,
      child: ex == null ? const SizedBox.expand() : GuideArt(ex: ex, clock: g, beat: _beat),
    );
    final note = WorkoutNoteStrip.offers(e.id, slot: e.routineSlot)
        ? Padding(
            padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
            child: WorkoutNoteStrip(
              exerciseId: e.id,
              slot: e.routineSlot,
              max: 2,
              fill: gc.text.withValues(alpha: fit.dark ? 0.09 : 0.07),
            ),
          )
        : const SizedBox.shrink();
    return AnimatedContainer(
      duration: Duration(milliseconds: fit.calmMotion ? 0 : 500),
      padding: const EdgeInsets.fromLTRB(10, 18, 10, 16),
      decoration: BoxDecoration(color: look.back, borderRadius: BorderRadius.circular(42)),
      child: flat
          ? Row(children: [
              Expanded(child: art),
              const SizedBox(width: 10),
              Expanded(
                child: Column(children: [
                  Expanded(
                    child: ScrollFade(
                      child: SingleChildScrollView(
                        child: Column(children: [
                          _head(context, s, e, g, look),
                          note,
                          if (g.phase == Phase.learn && ex != null) ...[const SizedBox(height: 12), _steps(gc, ex)],
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _fewer(gc, e, g),
                  _dock(gc),
                ]),
              ),
            ])
          : Column(children: [
              _head(context, s, e, g, look),
              note,
              const SizedBox(height: 8),
              Expanded(
                child: g.phase == Phase.learn && ex != null
                    ? _learning(gc, ex, art)
                    : SizedBox(width: double.infinity, child: art),
              ),
              const SizedBox(height: 14),
              _fewer(gc, e, g),
              _dock(gc),
            ]),
    );
  }

  Widget _head(BuildContext context, WorkoutSession s, SessionExercise e, GuideClock g, PhaseLook look) {
    final gc = context.gc;
    final ex = fit.exerciseById(e.id);
    final ring = MediaQuery.sizeOf(context).width < 350 ? 104.0 : 122.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: ring),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 8, top: 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                LookTitle(guideTitle(g, e)),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 300),
                  style: AppTheme.f(16.5, weight: FontWeight.w800, color: look.ink, height: 23 / 16.5),
                  child: Text(guideLine(g, e, s.currentIndex), maxLines: 3, overflow: TextOverflow.ellipsis),
                ),
                if (fit.takesWeight(e.id) || fit.isCardio(e.id)) ...[
                  const SizedBox(height: 9),
                  _load(gc, e, g),
                  if (identical(_weighing, g) && ex != null)
                    if (fit.plateHint(ex.equipment, e.sets[g.set].weight, id: e.id) case final plates?)
                      Padding(
                        padding: const EdgeInsets.only(top: 7, left: 4),
                        child: Text(t.platesPerSide(plates),
                            style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.textSecondary)),
                      ),
                ],
              ]),
            ),
          ),
          const SizedBox(width: 12),
          if (g.reps case final reps?)
            RepRing(
              reps: reps,
              goal: e.sets[g.set].goal,
              n: setSeat(e, g.set).n,
              of: setSeat(e, g.set).of,
              look: look,
              live: g.running,
              size: ring,
              onTap: () => _count(e.sets[g.set].aim ?? reps),
            )
          else
            RepaintBoundary(child: GuideRing(clock: g, look: look, beat: _beat, size: ring)),
        ]),
      ),
    );
  }

  Widget _load(GymColors gc, SessionExercise e, GuideClock g) {
    final cardio = fit.isCardio(e.id);
    final st = e.sets[g.set];
    final open = identical(_weighing, g);
    Widget step(IconData icon, String label, int dir) => Semantics(
          button: true,
          label: label,
          child: Pressable(
            scale: 0.9,
            onTap: () {
              HapticFeedback.selectionClick();
              fit.guideWeigh(dir);
            },
            child: SizedBox(width: 46, height: 44, child: Icon(icon, size: 17, color: gc.text)),
          ),
        );
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: DecoratedBox(
        decoration: BoxDecoration(color: gc.text.withValues(alpha: fit.dark ? 0.09 : 0.07), borderRadius: BorderRadius.circular(22)),
        child: AnimatedSize(
          duration: Duration(milliseconds: fit.calmMotion ? 1 : 180),
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.centerStart,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (open) step(PhosphorIconsRegular.minus, t.decrease, -1),
            Semantics(
              button: true,
              expanded: open,
              label: cardio ? t.changeTime : t.changeWeight,
              child: Pressable(
                scale: 0.94,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _weighing = open ? null : g);
                },
                child: Container(
                  height: 44,
                  padding: EdgeInsets.symmetric(horizontal: open ? 2 : 16),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(cardio ? PhosphorIconsFill.timer : PhosphorIconsFill.barbell, size: 21, color: weightColor),
                    const SizedBox(width: 7),
                    Text(
                        cardio
                            ? t.doseMinutes((fit.setSeconds(e.id, st) / 60).round())
                            : fit.weightLabelFor(e.id, st.weight),
                        maxLines: 1,
                        style: AppTheme.f(16.5, weight: FontWeight.w800, color: gc.text)
                            .copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                  ]),
                ),
              ),
            ),
            if (open) step(PhosphorIconsRegular.plus, t.increase, 1),
          ]),
        ),
      ),
    );
  }

  Widget _fewer(GymColors gc, SessionExercise e, GuideClock g) {
    final reps = g.reps;
    final st = e.sets[g.set];
    final offers = fit.takesWeight(e.id) || fit.session?.course != null && st.counts;
    if (reps == null || reps < 2 || _asks(st) || !offers) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        child: Pressable(
          scale: 0.95,
          onTap: () => _count(reps - 1),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(color: softFill(gc), borderRadius: BorderRadius.circular(22)),
            child: Align(
              widthFactor: 1,
              child: Text(t.didFewer, style: AppTheme.f(15.5, weight: FontWeight.w800, color: gc.text)),
            ),
          ),
        ),
      ),
    );
  }

  bool _asks(SessionSet st) => st.goal != null || st.kind == SetKind.failure;

  static const _doubleTap = Duration(milliseconds: 350);
  static const _quickTap = Duration(milliseconds: 200);

  void _once(VoidCallback act) {
    if (!(_fresh?.isActive ?? false)) act();
  }

  void _skip() {
    if (!(_skipped?.isActive ?? false)) fit.guideSkip();
  }

  void _back() {
    if (_wentBack?.isActive ?? false) return;
    _wentBack = Timer(_doubleTap, () {});
    fit.guideBack();
    _fresh?.cancel();
    _skipped?.cancel();
  }

  void _go() {
    final g = fit.guide, st = fit.guideSet;
    if (g != null && st != null && g.counted && _asks(st)) {
      _count(st.aim ?? st.reps);
    } else {
      fit.guideSkip();
    }
  }

  Future<void> _count(int start) async {
    final g = fit.guide;
    HapticFeedback.selectionClick();
    final did = await askReps(context, start);
    if (did != null && identical(fit.guide, g)) fit.guideFewer(did);
  }

  Widget _learning(GymColors gc, Exercise ex, Widget art) => LayoutBuilder(builder: (context, room) {
        final line = MediaQuery.textScalerOf(context).scale(17) * 1.35;
        final words = shortSteps(ex).length * (line * 2 + 10) + 12;
        return SingleChildScrollView(
          child: Column(children: [
            SizedBox(height: math.max(140, room.maxHeight - words), width: double.infinity, child: art),
            const SizedBox(height: 12),
            _steps(gc, ex),
          ]),
        );
      });

  Widget _steps(GymColors gc, Exercise ex) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(children: [
          for (final (i, step) in shortSteps(ex).indexed) ...[
            if (i > 0) const SizedBox(height: 10),
            StepLine(i + 1, step),
          ],
        ]),
      );

  Future<void> _wait() async {
    final went = !fit.sessionPaused;
    if (went) fit.toggleSessionPause();
    final pick = await askWait(context);
    if (!fit.guiding) return;
    switch (pick) {
      case GuideWait.short:
        fit.guideWait(30);
      case GuideWait.long:
        fit.guideWait(60);
      case GuideWait.easier:
        fit.courseEasier();
      case GuideWait.stop:
        if (mounted) await _end();
        if (went && fit.guiding && fit.sessionPaused) fit.toggleSessionPause();
      case null:
        if (went && fit.sessionPaused) fit.toggleSessionPause();
    }
  }

  Widget _dock(GymColors gc) {
    if (fit.guide?.phase == Phase.again) {
      return Dock([
        DockKey(label: t.notYet, flex: 15, onTap: _wait),
        DockKey(label: t.yes, main: true, onTap: () => _once(fit.guideSkip)),
      ]);
    }
    final paused = fit.sessionPaused;
    final hold = paused ? PhosphorIconsFill.play : PhosphorIconsFill.pause;
    final holdLabel = paused ? t.liveResume : t.livePause;
    return Dock([
      DockKey(icon: PhosphorIconsFill.skipBack, size: 24, label: t.backOneSet, onTap: _back),
      if (fit.guideByHand) ...[
        DockKey(label: titleCase(t.continueBtn), main: true, onTap: () => _once(_go)),
        DockKey(icon: hold, label: holdLabel, onTap: fit.toggleSessionPause),
      ] else ...[
        DockKey(icon: hold, size: 31, label: holdLabel, main: true, onTap: fit.toggleSessionPause),
        DockKey(icon: PhosphorIconsFill.skipForward, size: 24, label: t.skipAhead, onTap: _skip),
      ],
    ]);
  }

  Future<void> _more() async {
    final went = !fit.sessionPaused;
    if (went) fit.toggleSessionPause();
    final pick = await showAppSheet<Object>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _MoreSheet(),
    );
    if (!fit.guiding) return;
    if (pick == _swap) {
      fit.guideSwap();
    } else if (pick == _pass) {
      fit.guidePass();
    } else if (pick == _full) {
      fit.skipDeload();
    } else if (pick is int && pick != fit.session!.currentIndex) {
      fit.guideJump(pick);
    } else if (pick == _finish) {
      if (!mounted || await _end()) return;
    }
    if (went && fit.guiding && fit.sessionPaused) fit.toggleSessionPause();
  }

  Future<bool> _end() async {
    final why = await askEnd(context);
    if (!fit.guiding) return true;
    if (why == null) return false;
    if (why == EndWhy.time) {
      fit.parkSession();
      if (mounted) showNotchToast(context, t.endLater, icon: PhosphorIconsFill.checkCircle, accent: phaseTone(Phase.work));
    } else {
      fit.endGuide(why);
    }
    return true;
  }
}

const _swap = 'swap', _finish = 'end', _full = 'full', _pass = 'pass';

class _MoreSheet extends StatelessWidget {
  const _MoreSheet();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final s = fit.session;
    if (s == null || s.complete) return const SizedBox.shrink();
    return Container(
      padding: sheetPad(context, side: 16, bottom: 26),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
      decoration: sheetDecoration(gc),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetHandle(),
        const SizedBox(height: 14),
        Flexible(
          child: SheetScroll(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final (i, e) in s.exercises.indexed) ...[
                if (i > 0) const SizedBox(height: 8),
                _stop(context, gc, s, i, e),
              ],
            ]),
          ),
        ),
        if (s.lightened && fit.canSkipDeload) ...[
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              Icon(PhosphorIconsFill.feather, size: 18, color: gc.sage),
              const SizedBox(width: 10),
              Expanded(child: Text(t.deloadNow, style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text))),
              LinkButton(t.deloadSkip, onTap: () => Navigator.of(context).pop(_full), size: 14),
            ]),
          ),
        ],
        const SizedBox(height: 16),
        Row(children: [
          if (fit.guideSwapTo != null) ...[
            Expanded(child: _button(context, gc, PhosphorIconsRegular.arrowsLeftRight, t.swapShort, _swap)),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: fit.guideCounts
                ? _button(context, gc, PhosphorIconsRegular.skipForward, t.skipSet, _pass)
                : _button(context, gc, PhosphorIconsRegular.flag, t.endWorkout, _finish),
          ),
        ]),
        if (fit.guideCounts) ...[
          const SizedBox(height: 8),
          _button(context, gc, PhosphorIconsRegular.flag, t.endWorkout, _finish),
        ],
      ]),
    );
  }

  Widget _stop(BuildContext context, GymColors gc, WorkoutSession s, int i, SessionExercise e) {
    final here = i == s.currentIndex;
    final ex = fit.exerciseById(e.id);
    final main = e.sets.where((st) => st.counts).toList();
    final done = main.where((st) => st.done).length;
    final open = e.sets.any((st) => st.open);
    final g = fit.guide;
    final seat = here && g != null && g.set < e.sets.length ? setSeat(e, g.set) : (n: done, of: main.length, warm: false);
    final finished = !open && (main.isEmpty ? e.sets : main).any((st) => st.done);
    final (state, ink) = finished
        ? (t.breathDone, phaseLook(Phase.work).ink)
        : main.isEmpty
            ? (t.warmupFocus, here ? gc.text : gc.textSecondary)
            : here
                ? (t.doneOf(seat.n, seat.of), gc.text)
                : done > 0 || !open
                    ? (t.doneOf(done, main.length), gc.textSecondary)
                    : (doseOf(e, weight: false), gc.textSecondary);
    return Semantics(
      button: true,
      selected: here,
      child: Pressable(
        scale: 0.98,
        onTap: () => Navigator.of(context).pop(i),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
          decoration: BoxDecoration(
            color: here ? gc.bgRaised2 : gc.bgRaised2.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(children: [
            SizedBox(
              width: 52,
              child: ex == null ? const SizedBox(height: 52) : ExerciseMedia(ex: ex, height: 52, radius: 14, bordered: false),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Text(e.name,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(16, weight: FontWeight.w700, color: gc.text, height: 22 / 16)),
            ),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.textScalerOf(context).scale(96)),
              child: Text(state,
                  maxLines: 3,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(14.5, weight: FontWeight.w800, color: ink, height: 19 / 14.5)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _button(BuildContext context, GymColors gc, IconData icon, String label, String what) => Semantics(
        button: true,
        child: Pressable(
          onTap: () => Navigator.of(context).pop(what),
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 20, color: gc.text),
                const SizedBox(width: 9),
                Text(label, style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text)),
              ]),
            ),
          ),
        ),
      );
}
