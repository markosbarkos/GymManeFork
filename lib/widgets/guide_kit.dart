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
import 'set_kind.dart';
import 'timer_panel.dart' show clockLabel;
import 'ui_kit.dart';

typedef PhaseLook = ({Color ring, Color ink, Color back});

Color phaseTone(Phase phase) => switch (phase) {
      Phase.work => const Color(0xFF3DDC84),
      Phase.rest => const Color(0xFF61C7FF),
      _ => const Color(0xFFFFD24A),
    };

PhaseLook phaseLook(Phase phase) => switch ((phase, fit.dark)) {
      (Phase.work, true) => (ring: const Color(0xFF3DDC84), ink: const Color(0xFF3DDC84), back: const Color(0xFF1A211D)),
      (Phase.rest, true) => (ring: const Color(0xFF61C7FF), ink: const Color(0xFF61C7FF), back: const Color(0xFF192129)),
      (_, true) => (ring: const Color(0xFFFFD24A), ink: const Color(0xFFFFD24A), back: const Color(0xFF23211A)),
      (Phase.work, false) => (ring: const Color(0xFF22B866), ink: const Color(0xFF14804A), back: const Color(0xFFE2F3E9)),
      (Phase.rest, false) => (ring: const Color(0xFF35A8E8), ink: const Color(0xFF15699A), back: const Color(0xFFE0EEF7)),
      (_, false) => (ring: const Color(0xFFF0B400), ink: const Color(0xFF8A6100), back: const Color(0xFFFAF0D4)),
    };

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
      _ => e.name,
    };

String guideLine(GuideClock g, SessionExercise e, int at) {
  final seat = setSeat(e, g.set);
  switch (g.phase) {
    case Phase.ready:
      return t.getReady;
    case Phase.turn:
      return t.rightSideNext;
    case Phase.rest:
      if (g.own != at) return t.nextMove(e.name);
      return seat.warm ? t.nextWarmup(seat.n, seat.of) : t.nextSet(seat.n, seat.of);
    case Phase.work:
      if (seat.of == 1 && fit.isCardio(e.id)) return t.cardioFocus;
      if (seat.of == 1 && kWarmupIds.contains(e.id) && fit.sidesOf(e) == 1) return t.warmupFocus;
      final kind = e.sets[g.set].kind;
      return [
        seat.warm ? t.warmupNow(seat.n, seat.of) : t.setNow(seat.n, seat.of),
        if (fit.sidesOf(e) > 1) g.side > 0 ? t.rightSide : t.leftSide,
        if (kind != SetKind.normal && kind != SetKind.warmup) setKindLabel(kind),
      ].join(' · ');
  }
}

String doseOf(SessionExercise e, {bool weight = true}) {
  final sets = e.sets.where((st) => st.counts).toList();
  if (sets.isEmpty) return '';
  final seconds = fit.setSeconds(e.id, sets.first), many = sets.length;
  final one = seconds >= 300 ? t.doseMinutes((seconds / 60).round()) : t.doseOnce(seconds);
  final time = many == 1 ? one : '$many × $one';
  return [
    fit.sidesOf(e) > 1 ? t.doseSides(time) : time,
    if (weight && fit.takesWeight(e.id)) fit.weightLabelFor(e.id, sets.first.weight),
  ].join(' · ');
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
