import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../catalog/guide_moves.dart';
import '../figure/figure_data.dart';
import '../models/exercise.dart';
import '../models/guide.dart';
import '../services/media_store.dart';
import '../services/screen_awake.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import 'exercise_art.dart';
import 'exercise_media.dart';
import 'figure_view.dart';

const double _settleSeconds = 2.4;
const double _breathSeconds = 4.2;
const double _breathDepth = 0.035;
const double _longestGap = 0.25;
const double _steady = 1000;

double cycleToEnd(double left, double turns, double own) {
  final done = turns - turns.floorToDouble();
  final rest = math.max(1, (left / own + done).round()) - done;
  return rest <= 0.01 ? own : (left / rest).clamp(own * 0.7, own * 1.4);
}

class FigureBeat {
  double turns = 0, settled = 0;

  void move(double by, {required double left, required double own, required bool holds}) {
    settled = math.min(1, settled + by / _settleSeconds);
    turns += by / (holds ? _breathSeconds : cycleToEnd(left, turns, own));
  }

  double phase(FigureMode mode, {required bool holds, double lift = 0}) {
    if (!holds || mode != FigureMode.rep) return cyclePhase(mode, turns, lift);
    final ease = settled * settled * (3 - 2 * settled);
    return ease * (1 - _breathDepth * cyclePhase(FigureMode.rep, turns));
  }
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
  final _phase = ValueNotifier<double>(0);
  FigureBeat _beat = FigureBeat();
  Figures? _figures;
  FigureView? _view;
  Duration? _stamp;
  double _seconds = 0;
  bool _fast = false;

  FigureMotion? get _motion => _figures?.motion(widget.ex.art);

  bool get _still => fit.calmMotion || MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    widget.beat.addListener(_move);
    _figures = Figures.ready;
    if (_figures == null) _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _still) _move();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pace();
  }

  void _pace({bool gone = false}) {
    final fast = !gone && widget.clock.running && !_still && _motion != null && !fit.hasCustomMedia(widget.ex.id);
    if (fast == _fast) return;
    _fast = fast;
    ScreenAwake.smooth(fast);
  }

  @override
  void didUpdateWidget(GuideArt old) {
    super.didUpdateWidget(old);
    _pace();
    if (old.beat != widget.beat) {
      old.beat.removeListener(_move);
      widget.beat.addListener(_move);
    }
    if (old.ex.id != widget.ex.id) {
      _beat = FigureBeat();
      _stamp = null;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _move());
  }

  @override
  void dispose() {
    _pace(gone: true);
    widget.beat.removeListener(_move);
    _phase.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final figures = await Figures.load();
      if (!mounted) return;
      setState(() => _figures = figures);
      _pace();
      _move();
    } catch (_) {}
  }

  void _move() {
    final motion = _motion;
    if (!mounted || motion == null) return;
    final id = widget.ex.id, clock = widget.clock;
    if (_still) {
      _phase.value = motion.still;
      return;
    }
    final stamp = SchedulerBinding.instance.currentSystemFrameTimeStamp, was = _stamp;
    _stamp = clock.running ? stamp : null;
    final gone = was == null ? 0.0 : (stamp - was).inMicroseconds / Duration.microsecondsPerSecond;
    final holds =
        motion.mode == FigureMode.hold || fit.moveKind(id) == MoveKind.hold && !kSlowFlows.contains(id);
    if (gone > 0 && gone < _longestGap) {
      final counted = motion.mode == FigureMode.rep && fit.moveKind(id) == MoveKind.reps;
      final own = counted ? fit.paceOf(id) : motion.seconds;
      _beat.move(gone, left: clock.counted ? own * _steady : clock.leftMs / 1000, own: own, holds: holds && motion.mode != FigureMode.loop);
      _seconds += gone;
    }
    if (_view?.turn(View.of(context).display.refreshRate, slow: motion.mode == FigureMode.hold || holds && _beat.settled >= 1) != false) {
      _phase.value = _beat.phase(motion.mode, holds: holds, lift: motion.lift);
    }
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
    final figures = _figures, motion = _motion;
    if (ex.art.isEmpty || figures != null && motion == null) {
      return LayoutBuilder(
        builder: (_, box) => Center(
          child: Icon(
            sportIcon(ex.id) ?? PhosphorIconsRegular.barbell,
            size: box.biggest.shortestSide * 0.62,
            color: gc.text,
          ),
        ),
      );
    }
    return Semantics(
      image: true,
      label: exerciseName(ex),
      child: figures == null || motion == null
          ? const SizedBox.expand()
          : RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: _GuidePainter(
                  this,
                  _view ??= FigureView(figures),
                  motion,
                  gc.text,
                  MediaQuery.devicePixelRatioOf(context),
                  _still,
                  widget.clock.side.isOdd,
                ),
              ),
            ),
    );
  }
}

class _GuidePainter extends CustomPainter {
  _GuidePainter(this.owner, this.view, this.motion, this.color, this.dpr, this.still, this.mirrored)
    : super(repaint: owner._phase);

  final _GuideArtState owner;
  final FigureView view;
  final FigureMotion motion;
  final Color color;
  final double dpr;
  final bool still, mirrored;

  @override
  void paint(Canvas canvas, Size size) => view.paint(
    canvas,
    size,
    motion,
    owner._phase.value,
    color,
    pad: 0.02,
    dpr: dpr,
    at: owner._seconds,
    still: still,
    mirrored: mirrored,
  );

  @override
  bool shouldRepaint(_GuidePainter old) =>
      old.view != view ||
      old.motion != motion ||
      old.color != color ||
      old.dpr != dpr ||
      old.still != still ||
      old.mirrored != mirrored;
}
