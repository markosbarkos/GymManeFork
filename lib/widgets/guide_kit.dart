import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../catalog/exercise_catalog.dart' show kWarmupIds;
import '../l10n/l10n.dart';
import '../models/guide.dart';
import '../models/live_session.dart';
import '../models/workout.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'look_kit.dart' show Place;
import 'set_kind.dart';
import 'timer_panel.dart' show clockLabel;
import 'ui_kit.dart';

typedef PhaseLook = ({Color ring, Color ink, Color back});

Color phaseTone(Phase phase) => switch (phase) {
      Phase.work => const Color(0xFF3DDC84),
      Phase.rest => const Color(0xFF61C7FF),
      _ => const Color(0xFFFFD24A),
    };

PhaseLook phaseLook(Phase phase) {
  final place = switch (phase) {
    Phase.work => Place.train,
    Phase.rest => Place.calm,
    _ => Place.sleep,
  };
  return (ring: place.tone, ink: place.ink, back: place.card);
}

const levelIcons = [PhosphorIconsFill.leaf, PhosphorIconsFill.fire, PhosphorIconsFill.lightning];
const _levelBright = [Color(0xFF3DDC84), Color(0xFFFF763B), Color(0xFFFFD24A)];
const _levelDeep = [Color(0xFF1FA35C), Color(0xFFF0602A), Color(0xFFE5A400)];

String levelName(int level) => [t.levelEasy, t.levelMedium, t.levelHard][level];

Color levelColor(int level, {required bool onLight}) => (onLight ? _levelDeep : _levelBright)[level];

Color get weightColor => fit.dark ? const Color(0xFFFF763B) : const Color(0xFFE2571E);

({int n, int of, bool warm}) setSeat(SessionExercise e, int set) {
  final warm = !e.sets[set].counts;
  var n = 0, of = 0;
  for (var i = 0; i < e.sets.length; i++) {
    if (e.sets[i].counts == warm) continue;
    of++;
    if (i <= set) n++;
  }
  return (n: n, of: of, warm: warm);
}

String guideTitle(GuideClock g, SessionExercise e) => switch (g.phase) {
      Phase.rest => t.circuitRest,
      Phase.turn => t.switchSides,
      Phase.again => t.readyAsk,
      _ => e.name,
    };

String guideLine(GuideClock g, SessionExercise e, int at) {
  final seat = setSeat(e, g.set);
  switch (g.phase) {
    case Phase.ready:
      return t.getReady;
    case Phase.learn:
      return t.newMove;
    case Phase.again:
      return t.nextMove(e.name);
    case Phase.turn:
      return t.rightSideNext;
    case Phase.rest:
      if (g.own != at) return t.nextMove(e.name);
      return seat.warm ? t.nextWarmup(seat.n, seat.of) : t.nextSet(seat.n, seat.of);
    case Phase.work:
      if (seat.of == 1 && fit.isCardio(e.id)) return t.cardioFocus;
      final sides = fit.sidesOf(e), kind = e.sets[g.set].kind;
      final warms = seat.warm || sides == 1 && fit.session?.course == null && kWarmupIds.contains(e.id);
      return [
        warms && seat.of == 1
            ? t.warmupFocus
            : seat.warm
                ? t.warmupNow(seat.n, seat.of)
                : t.setNow(seat.n, seat.of),
        if (sides > 1) g.side > 0 ? t.rightSide : t.leftSide,
        if (kind != SetKind.normal && kind != SetKind.warmup) setKindLabel(kind),
      ].join(' · ');
  }
}

String doseOf(SessionExercise e, {bool weight = true}) {
  final sets = e.sets.where((st) => st.counts).toList();
  if (sets.isEmpty) return '';
  final st = sets.first, many = sets.length;
  final seconds = fit.setSeconds(e.id, st);
  final one = fit.goesBySets(e.id)
      ? st.goal == null
          ? t.repCount(st.aim ?? st.weakReps)
          : '${st.goal} ${t.repsUnit(2)}'
      : seconds >= 300
          ? t.doseMinutes((seconds / 60).round())
          : t.doseOnce(seconds);
  final time = many == 1 ? one : '$many × $one';
  return [
    fit.sidesOf(e) > 1 ? t.doseSides(time) : time,
    if (weight && fit.takesWeight(e.id)) fit.weightLabelFor(e.id, sets.first.weight),
  ].join(' · ');
}

class RepRing extends StatelessWidget {
  const RepRing({
    super.key,
    required this.reps,
    required this.n,
    required this.of,
    required this.look,
    this.goal,
    this.live = true,
    this.size = 122,
    this.onTap,
  });

  final int reps;
  final int n;
  final int of;
  final PhaseLook look;
  final String? goal;
  final bool live;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final text = goal ?? '$reps', unit = t.repsUnit(goal == null ? reps : 2);
    final style = AppTheme.f((text.length < 3 ? 46 : 34) * size / 122, weight: FontWeight.w900, color: gc.text, height: 1)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Semantics(
      button: onTap != null,
      label: '$text $unit',
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        scale: 0.96,
        onTap: onTap,
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _SetsPainter(n, of, look.ring, gc.text.withValues(alpha: 0.1)),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: live ? 1 : 0.45,
              child: Center(
                child: MediaQuery.withNoTextScaling(
                  child: SizedBox(
                    width: size * 0.68,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(text, maxLines: 1, style: style),
                        SizedBox(height: size * 0.02),
                        Text(unit,
                            style: AppTheme.f(14 * size / 122,
                                weight: FontWeight.w800, color: gc.textSecondary, height: 1.1)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SetsPainter extends CustomPainter {
  _SetsPainter(this.n, this.of, this.tone, this.track);

  final int n, of;
  final Color tone, track;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * 10 / 122, radius = size.width / 2 - width * 0.6;
    final box = Rect.fromCircle(center: size.center(Offset.zero), radius: radius);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    final part = math.pi * 2 / math.max(1, of);
    final gap = of < 2 ? 0.0 : math.min(part * 0.5, width * 1.7 / radius);
    for (var i = 0; i < math.max(1, of); i++) {
      canvas.drawArc(
          box, -math.pi / 2 + part * i + gap / 2, part - gap, false, pen..color = i < n ? tone : track);
    }
  }

  @override
  bool shouldRepaint(_SetsPainter old) => old.n != n || old.of != of || old.tone != tone || old.track != track;
}

class GuideRing extends StatelessWidget {
  const GuideRing({super.key, required this.clock, required this.look, required this.beat, this.size = 122});

  final GuideClock clock;
  final PhaseLook look;
  final Listenable beat;
  final double size;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(clock, look.ring, gc.text.withValues(alpha: 0.1), beat),
        child: ValueListenableBuilder<int>(
          valueListenable: fit.clock,
          builder: (context, _, _) {
            final over = fit.guideOver;
            final left = clock.left;
            final short = !over && left < 100;
            final text = over ? '+${clockLabel(fit.guideExtra)}' : (short ? '$left' : clockLabel(left));
            final style = AppTheme.f((short ? 50 : 34) * size / 122, weight: FontWeight.w900, color: gc.text, height: 1)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
            return Semantics(
              liveRegion: false,
              label: text,
              excludeSemantics: true,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: clock.running ? 1 : 0.45,
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(left <= 3 && clock.running && !over ? left : 0),
                    tween: Tween(begin: left <= 3 && clock.running && !over && !fit.calmMotion ? 1.16 : 1, end: 1),
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOut,
                    builder: (_, k, child) => Transform.scale(scale: k, child: child),
                    child: MediaQuery.withNoTextScaling(
                      child: FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, style: style)),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.clock, this.tone, this.track, Listenable beat) : super(repaint: beat);

  final GuideClock clock;
  final Color tone;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * 10 / 122;
    final box = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - width * 0.6);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(box, 0, math.pi * 2, false, pen..color = track);
    final gone = (clock.goneMs / (clock.seconds * 1000)).clamp(0.0, 0.999);
    canvas.drawArc(box, -math.pi / 2 + math.pi * 2 * gone, math.pi * 2 * (1 - gone), false, pen..color = tone);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.clock != clock || old.tone != tone || old.track != track;
}

String? guideWhere({bool set = false}) {
  final s = fit.session, g = fit.guide;
  if (s == null || g == null) return null;
  if (!fit.guideCounts) return t.minutesLeft(math.max(1, (fit.guideProgress.left / 60).ceil()));
  if (s.exercises.length > 1) {
    bool works(SessionExercise e) => e.sets.any((st) => st.counts);
    final all = s.exercises, mixed = all.any(works), warm = mixed && !works(all[s.currentIndex]);
    bool same(SessionExercise e) => !mixed || works(e) != warm;
    final n = all.take(s.currentIndex + 1).where(same).length, of = all.where(same).length;
    return warm ? t.warmupNow(n, of) : t.exerciseOf(n, of);
  }
  return set ? t.setNow(g.set + 1, s.exercises[s.currentIndex].sets.length) : null;
}

class LevelPicker extends StatelessWidget {
  const LevelPicker(this.level, {super.key});

  final int level;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      container: true,
      label: t.levelTitle,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(child: _button(gc, i)),
          ],
        ]),
      ),
    );
  }

  Widget _button(GymColors gc, int i) {
    final on = level == i;
    return Semantics(
      button: true,
      selected: on,
      child: Pressable(
        scale: 0.96,
        onTap: () => fit.setLevel(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? gc.ember : gc.ember.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(16),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(levelIcons[i], size: 18, color: levelColor(i, onLight: on == fit.dark)),
              const SizedBox(width: 7),
              Text(levelName(i),
                  style: AppTheme.f(15, weight: FontWeight.w800, color: on ? gc.onEmber : gc.text.withValues(alpha: 0.77))),
            ]),
          ),
        ),
      ),
    );
  }
}

class FirstLook extends StatefulWidget {
  const FirstLook({super.key, required this.child, this.wait = const Duration(milliseconds: 350)});

  final Widget child;
  final Duration wait;

  @override
  State<FirstLook> createState() => _FirstLookState();
}

class _FirstLookState extends State<FirstLook> {
  late final Timer _wait;
  bool _seen = false;

  @override
  void initState() {
    super.initState();
    _wait = Timer(widget.wait, () => setState(() => _seen = true));
  }

  @override
  void dispose() {
    _wait.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AbsorbPointer(absorbing: !_seen, child: widget.child);
}
