import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../catalog/guide_moves.dart';
import '../models/exercise.dart';
import '../models/guide.dart';
import '../services/media_store.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import 'exercise_art.dart';
import 'exercise_media.dart';

typedef Pose = ({int from, int to, double blend, double size});

const int _settleMs = 2600;
const double _hold = 0.62;

double _soft(double t) => t < 0.5 ? 2 * t * t : 1 - math.pow(-2 * t + 2, 2) / 2;

Pose poseAt(GuideClock g, int frames, {required bool holds, required bool backwards, required double pace, bool still = false}) {
  final last = frames - 1;
  if (last < 1) return (from: 0, to: 0, blend: 0, size: 1);
  if (holds) {
    int seat(int i) => backwards ? last - i : i;
    final set = still || g.phase == Phase.work || g.phase == Phase.turn ? 1.0 : math.min(1.0, g.goneMs / _settleMs);
    final pos = set * last;
    final i = math.min(last, pos.floor());
    final size = g.phase == Phase.work && !still ? 1 + (14 * math.sin(g.goneMs / 640)).round() / 1000 : 1.0;
    return (from: seat(i), to: seat(math.min(last, i + 1)), blend: _soft(math.max(0, (pos - i - 0.5) * 2)), size: size);
  }
  if (still) return (from: 0, to: 0, blend: 0, size: 1);
  final loop = 1000 * (g.phase == Phase.work ? g.seconds / math.max(1, (g.seconds / pace).round()) : pace);
  final steps = 2 * last;
  final pos = (g.goneMs % loop) / loop * steps;
  final i = pos.floor() % steps, into = pos - pos.floor();
  final from = i < last ? i : steps - i;
  final blend = into < _hold ? 0.0 : _soft((into - _hold) / (1 - _hold));
  return (from: from, to: i < last ? from + 1 : from - 1, blend: blend, size: 1);
}

class GuideArt extends StatefulWidget {
  const GuideArt({super.key, required this.ex, required this.clock, required this.beat});

  final Exercise ex;
  final GuideClock clock;
  final Listenable beat;

  @override
  State<GuideArt> createState() => _GuideArtState();
}

class _GuideArtState extends State<GuideArt> {
  ExerciseArtData? _art;
  final _pose = ValueNotifier<Pose>((from: 0, to: 0, blend: 0, size: 1));

  @override
  void initState() {
    super.initState();
    widget.beat.addListener(_move);
    _load();
  }

  @override
  void didUpdateWidget(GuideArt old) {
    super.didUpdateWidget(old);
    if (old.beat != widget.beat) {
      old.beat.removeListener(_move);
      widget.beat.addListener(_move);
    }
    if (old.ex.art != widget.ex.art) {
      _art = null;
      _load();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _move());
  }

  @override
  void dispose() {
    widget.beat.removeListener(_move);
    _pose.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final slug = widget.ex.art;
    if (slug.isEmpty) return;
    try {
      final art = await loadExerciseArt(slug);
      if (!mounted || slug != widget.ex.art) return;
      setState(() => _art = art);
      _move();
    } catch (_) {}
  }

  void _move() {
    final art = _art;
    if (!mounted || art == null) return;
    final id = widget.ex.id;
    _pose.value = poseAt(
      widget.clock,
      art.frames.length,
      holds: fit.moveKind(id) == MoveKind.hold && !kSlowFlows.contains(id),
      backwards: kHoldDrawnFirst.contains(id),
      pace: fit.paceOf(id),
      still: fit.calmMotion || MediaQuery.disableAnimationsOf(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final ex = widget.ex;
    final media = fit.mediaFor(ex.id);
    if (media.isNotEmpty && MediaStore.pathFor(media) != null) {
      return LayoutBuilder(
        builder: (_, box) => ExerciseMedia(
          ex: ex,
          height: box.maxHeight,
          radius: 26,
          live: widget.clock.running,
          bordered: false,
        ),
      );
    }
    final art = _art;
    if (ex.art.isEmpty) {
      return LayoutBuilder(
        builder: (_, box) => Center(
          child: Icon(sportIcon(ex.id) ?? PhosphorIconsRegular.barbell, size: box.biggest.shortestSide * 0.62, color: gc.text),
        ),
      );
    }
    return Semantics(
      image: true,
      label: exerciseName(ex),
      child: art == null
          ? const SizedBox.expand()
          : RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _PosePainter(art, gc.text, _pose))),
    );
  }
}

class _PosePainter extends CustomPainter {
  _PosePainter(this.art, this.color, this.pose) : super(repaint: pose);

  final ExerciseArtData art;
  final Color color;
  final ValueNotifier<Pose> pose;

  @override
  void paint(Canvas canvas, Size size) {
    final b = art.bounds;
    if (b.isEmpty || size.isEmpty) return;
    final p = pose.value;
    final scale = math.min(size.width / b.width, size.height / b.height) * p.size;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(-b.center.dx, -b.center.dy);
    _draw(canvas, p.from, 1 - p.blend);
    _draw(canvas, p.to, p.blend);
    canvas.restore();
  }

  void _draw(Canvas canvas, int frame, double shade) {
    if (shade <= 0.01 || frame < 0 || frame >= art.frames.length) return;
    canvas.drawPath(art.frames[frame], Paint()..color = color.withValues(alpha: shade));
  }

  @override
  bool shouldRepaint(_PosePainter old) => old.art != art || old.color != color || old.pose != pose;
}
