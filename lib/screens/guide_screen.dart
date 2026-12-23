import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/guide.dart';
import '../models/live_session.dart';
import '../services/heart_rate.dart';
import '../services/librepods_hrm.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/exercise_media.dart';
import '../widgets/glass.dart';
import '../widgets/guide_art.dart';
import '../widgets/guide_kit.dart';
import '../widgets/ui_kit.dart';
import '../widgets/workout_notes.dart';

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _beat.value++);
  final _beat = ValueNotifier(0);
  GuideClock? _weighing;

  @override
  void initState() {
    super.initState();
    fit.addListener(_follow);
    if (fit.guide?.running ?? false) _ticker.start();
  }

  @override
  void dispose() {
    fit.removeListener(_follow);
    _ticker.dispose();
    _beat.dispose();
    super.dispose();
  }

  void _follow() {
    if (!mounted) return;
    setState(() {});
    final run = fit.guide?.running ?? false;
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
          return ConstrainedBox(
            constraints: BoxConstraints(maxWidth: flat ? 900 : 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
              child: Column(children: [
                _top(context.gc),
                const SizedBox(height: 10),
                Expanded(child: _box(context, s, e, g, flat: flat)),
              ]),
            ),
          );
        }),
      ),
    );
  }

  Widget _top(GymColors gc) => Row(children: [
        _tap(gc, PhosphorIconsRegular.caretDown, 23, t.stepOutOfWorkout, fit.parkSession),
        const SizedBox(width: 8),
        Expanded(
          child: ValueListenableBuilder<int>(
            valueListenable: fit.clock,
            builder: (_, _, _) {
              final (:left, :bars) = fit.guideProgress;
              return Column(mainAxisSize: MainAxisSize.min, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Flexible(
                    child: Text(t.minutesLeft(math.max(1, (left / 60).ceil())),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(14, weight: FontWeight.w700, color: gc.textSecondary, height: 17 / 14)),
                  ),
                  _heart(gc),
                ]),
                const SizedBox(height: 7),
                ExcludeSemantics(
                  child: Row(children: [
                    for (final (i, full) in bars.indexed) ...[
                      if (i > 0) SizedBox(width: bars.length > 9 ? 3 : 5),
                      Expanded(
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
                    ],
                  ]),
                ),
              ]);
            },
          ),
        ),
        const SizedBox(width: 8),
        _tap(gc, PhosphorIconsBold.dotsThree, 25, t.moreOptions, _more),
      ]);

  Widget _tap(GymColors gc, IconData icon, double size, String label, VoidCallback onTap) => Semantics(
        button: true,
        label: label,
        child: Pressable(
          scale: 0.9,
          onTap: onTap,
          child: SizedBox.square(dimension: 46, child: Icon(icon, size: size, color: gc.text)),
        ),
      );

  Widget _heart(GymColors gc) => ListenableBuilder(
        listenable: Listenable.merge([HeartRate.strap.bpm, LiveHeartRate.bpm]),
        builder: (_, _) {
          final bpm = HeartRate.strap.bpm.value ?? LiveHeartRate.bpm.value;
          if (bpm == null) return const SizedBox.shrink();
          return Semantics(
            label: '$bpm ${t.healthBpm}',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 12),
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
                    child: SingleChildScrollView(child: Column(children: [_head(context, s, e, g, look), note])),
                  ),
                  const SizedBox(height: 8),
                  _dock(gc),
                ]),
              ),
            ])
          : Column(children: [
              _head(context, s, e, g, look),
              note,
              const SizedBox(height: 8),
              Expanded(child: SizedBox(width: double.infinity, child: art)),
              const SizedBox(height: 14),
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
                _Title(guideTitle(g, e)),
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
          GuideRing(clock: g, look: look, beat: _beat, size: ring),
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
          duration: Duration(milliseconds: fit.calmMotion ? 0 : 180),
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

  Widget _dock(GymColors gc) {
    final soft = gc.text.withValues(alpha: fit.dark ? 0.09 : 0.07);
    final paused = fit.sessionPaused;
    Widget button(IconData icon, double size, String label, int flex, Color back, Color ink, VoidCallback onTap) =>
        Expanded(
          flex: flex,
          child: Semantics(
            button: true,
            label: label,
            child: Pressable(
              scale: 0.94,
              onTap: () {
                HapticFeedback.mediumImpact();
                onTap();
              },
              child: Container(
                height: 70,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: back, borderRadius: BorderRadius.circular(28)),
                child: Icon(icon, size: size, color: ink),
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(children: [
        button(PhosphorIconsFill.skipBack, 24, t.backOneSet, 10, soft, gc.text, fit.guideBack),
        const SizedBox(width: 8),
        button(paused ? PhosphorIconsFill.play : PhosphorIconsFill.pause, 31, paused ? t.liveResume : t.livePause, 19,
            gc.ember, gc.onEmber, fit.toggleSessionPause),
        const SizedBox(width: 8),
        button(PhosphorIconsFill.skipForward, 24, t.skipAhead, 10, soft, gc.text, fit.guideSkip),
      ]),
    );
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
    } else if (pick == _full) {
      fit.skipDeload();
    } else if (pick is int && pick != fit.session!.currentIndex) {
      fit.guideJump(pick);
    } else if (pick == _end) {
      if (!mounted || !await _finish(context)) return;
    }
    if (went && fit.guiding && fit.sessionPaused) fit.toggleSessionPause();
  }

  Future<bool> _finish(BuildContext context) async {
    if (fit.guideDidWork) {
      fit.finishSession();
      return true;
    }
    final ok = await askConfirm(context,
        title: t.discardTitle, body: t.discardBody, cancelLabel: t.keepTraining, confirmLabel: t.discard);
    if (ok) fit.discardSession();
    return !ok;
  }
}

const _swap = 'swap', _end = 'end', _full = 'full';

class _Title extends StatelessWidget {
  const _Title(this.text);

  static const _sizes = [(27.0, 2), (23.0, 3), (19.0, 3), (17.0, 4), (15.0, 5)];

  final String text;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final base = DefaultTextStyle.of(context).style;
    TextStyle style(double size) =>
        base.merge(AppTheme.f(size, weight: FontWeight.w800, color: gc.text, height: 32 / 27));
    return LayoutBuilder(builder: (context, room) {
      final scaler = MediaQuery.textScalerOf(context);
      bool fits(double size, int lines) {
        final p = TextPainter(
          text: TextSpan(text: text, style: style(size)),
          textDirection: Directionality.of(context),
          textScaler: scaler,
          maxLines: lines,
        )..layout(maxWidth: room.maxWidth);
        final longest = text.split(' ').fold(0.0, (w, word) {
          final one = TextPainter(
            text: TextSpan(text: word, style: style(size)),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
          )..layout();
          return math.max(w, one.width);
        });
        return !p.didExceedMaxLines && longest <= room.maxWidth;
      }

      final (size, lines) = _sizes.firstWhere((s) => fits(s.$1, s.$2), orElse: () => _sizes.last);
      return Semantics(
        header: true,
        child: Text(text, maxLines: lines, overflow: TextOverflow.ellipsis, style: style(size)),
      );
    });
  }
}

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
          Expanded(child: _button(context, gc, PhosphorIconsRegular.flag, t.endWorkout, _end)),
        ]),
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
    final finished = !open && done > 0;
    final (state, ink) = finished
        ? (t.breathDone, phaseLook(Phase.work).ink)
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
              constraints: const BoxConstraints(maxWidth: 96),
              child: Text(state,
                  maxLines: 2,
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
