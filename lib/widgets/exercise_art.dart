import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../catalog/exercise_catalog.dart' show kSportIcons;
import '../figure/figure_data.dart';
import '../services/screen_awake.dart';
import '../theme/app_colors.dart';
import 'figure_view.dart';
import 'shimmer.dart';

IconData? sportIcon(String id) => switch (kSportIcons[id]) {
  'soccerBall' => PhosphorIconsRegular.soccerBall,
  'basketball' => PhosphorIconsRegular.basketball,
  'volleyball' => PhosphorIconsRegular.volleyball,
  'tennisBall' => PhosphorIconsRegular.tennisBall,
  'racquet' => PhosphorIconsRegular.racquet,
  'pingPong' => PhosphorIconsRegular.pingPong,
  'personSimpleThrow' => PhosphorIconsRegular.personSimpleThrow,
  'football' => PhosphorIconsRegular.football,
  'boxingGlove' => PhosphorIconsRegular.boxingGlove,
  'handFist' => PhosphorIconsRegular.handFist,
  'mountains' => PhosphorIconsRegular.mountains,
  'personSimpleSki' => PhosphorIconsRegular.personSimpleSki,
  'waves' => PhosphorIconsRegular.waves,
  'musicNotes' => PhosphorIconsRegular.musicNotes,
  'golf' => PhosphorIconsRegular.golf,
  _ => null,
};

const _stillLimit = 160;
final _stills = <(String, int, int, Color), ui.Image>{};
FigureView? _pen;

ui.Image _still(Figures figures, String slug, FigureMotion motion, Size size, double dpr, Color color) {
  final w = (size.width * dpr).round();
  final h = (size.height * dpr).round();
  final key = (slug, w, h, color);
  final hit = _stills.remove(key);
  if (hit != null) return _stills[key] = hit;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(dpr);
  (_pen ??= FigureView(figures)).paint(canvas, size, motion, motion.still, color, dpr: dpr, still: true);
  final picture = recorder.endRecording();
  final image = picture.toImageSync(w, h);
  picture.dispose();
  _stills[key] = image;
  if (_stills.length > _stillLimit) _stills.remove(_stills.keys.first)?.dispose();
  return image;
}

class ExerciseArt extends StatefulWidget {
  const ExerciseArt({
    super.key,
    required this.slug,
    this.height = 210,
    this.radius = 20,
    this.live = false,
    this.bordered = true,
    this.loops,
    this.icon,
  });

  final String slug;
  final IconData? icon;
  final double height;
  final double radius;
  final bool live;
  final bool bordered;
  final int? loops;

  @override
  State<ExerciseArt> createState() => _ExerciseArtState();
}

class _ExerciseArtState extends State<ExerciseArt> with SingleTickerProviderStateMixin {
  final _seconds = ValueNotifier<double>(0);
  Ticker? _ticker;
  Figures? _figures;
  FigureView? _view;
  bool _failed = false;

  FigureMotion? get _motion => _figures?.motion(widget.slug);

  @override
  void initState() {
    super.initState();
    _figures = Figures.ready;
    if (_figures == null) {
      _fetch();
    } else {
      _sync();
    }
  }

  @override
  void didUpdateWidget(ExerciseArt old) {
    super.didUpdateWidget(old);
    if (old.slug == widget.slug && old.loops == widget.loops && old.live == widget.live) return;
    if (old.slug != widget.slug || old.loops != widget.loops) {
      _stop();
      _seconds.value = 0;
    }
    _sync();
  }

  Future<void> _fetch() async {
    try {
      final figures = await Figures.load();
      if (!mounted) return;
      setState(() => _figures = figures);
      _sync();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _sync() {
    final motion = widget.live ? _motion : null;
    if (motion == null) {
      _stop();
      return;
    }
    _view ??= FigureView(_figures!);
    final ticker = _ticker ??= createTicker(_tick);
    if (ticker.isActive) return;
    ticker.start();
    ScreenAwake.smooth(true);
  }

  void _stop() {
    if (_ticker?.isActive != true) return;
    _ticker!.stop();
    ScreenAwake.smooth(false);
  }

  void _tick(Duration gone) {
    final loops = widget.loops, cycle = _motion?.seconds ?? 1;
    var now = gone.inMicroseconds / Duration.microsecondsPerSecond;
    if (loops != null && now >= loops * cycle) {
      now = loops * cycle;
      _stop();
    } else if (!_view!.turn(View.of(context).display.refreshRate)) {
      return;
    }
    _seconds.value = now;
  }

  @override
  void dispose() {
    _stop();
    _ticker?.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final figures = _figures, motion = _motion, view = _view;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    Widget child;
    if (widget.slug.isEmpty || _failed || figures != null && motion == null) {
      child = _fallback(gc, widget.height);
    } else if (figures == null || motion == null) {
      child = Shimmer(radius: widget.radius);
    } else if (widget.live && view != null) {
      child = RepaintBoundary(
        child: CustomPaint(painter: _LivePainter(view, motion, gc.text, dpr, _seconds), size: Size.infinite),
      );
    } else {
      child = LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          if (!size.isFinite || size.isEmpty) return const SizedBox.shrink();
          return RawImage(
            image: _still(figures, widget.slug, motion, size, dpr, gc.text),
            width: size.width,
            height: size.height,
          );
        },
      );
    }

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: gc.bgRaised2,
        borderRadius: BorderRadius.circular(widget.radius),
        border: widget.bordered ? Border.all(color: gc.border) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _fallback(GymColors gc, double height) => Center(
    child: Icon(
      widget.icon ?? PhosphorIconsRegular.barbell,
      size: height * (widget.icon == null ? 0.32 : 0.4),
      color: widget.icon == null ? gc.textTertiary : gc.textSecondary,
    ),
  );
}

class _LivePainter extends CustomPainter {
  _LivePainter(this.view, this.motion, this.color, this.dpr, this.seconds) : super(repaint: seconds);

  final FigureView view;
  final FigureMotion motion;
  final Color color;
  final double dpr;
  final ValueNotifier<double> seconds;

  @override
  void paint(Canvas canvas, Size size) {
    final now = seconds.value;
    view.paint(canvas, size, motion, cyclePhase(motion.mode, now / motion.seconds, motion.lift), color, dpr: dpr, at: now);
  }

  @override
  bool shouldRepaint(_LivePainter old) =>
      old.view != view ||
      old.motion != motion ||
      old.color != color ||
      old.dpr != dpr ||
      old.seconds != seconds;
}
