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

const _stillBytes = 28 << 20;
final _stills = <(String, int, int, Color), ui.Image>{};
int _held = 0;
FigureView? _pen;

ui.Image _still(Figures figures, String slug, FigureMotion motion, Size size, double dpr, Color color, double pad) {
  final w = (size.width * dpr).round();
  final h = (size.height * dpr).round();
  final key = (slug, w, h, color);
  final hit = _stills.remove(key);
  if (hit != null) return _stills[key] = hit;
  _watch
    ..reset()
    ..start();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(dpr);
  (_pen ??= FigureView(figures)).paint(canvas, size, motion, motion.still, color, dpr: dpr, pad: pad, still: true);
  final picture = recorder.endRecording();
  final image = picture.toImageSync(w, h);
  picture.dispose();
  _stills[key] = image;
  _held += w * h * 4;
  while (_held > _stillBytes && _stills.length > 1) {
    final old = _stills.remove(_stills.keys.first)!;
    _held -= old.width * old.height * 4;
    old.dispose();
  }
  _spent += _watch.elapsedMicroseconds;
  return image;
}

const _frameBudget = 6000;
final _watch = Stopwatch();
Duration? _frame;
int _spent = 0;

bool _frameFull() {
  final now = SchedulerBinding.instance.currentSystemFrameTimeStamp;
  if (now != _frame) {
    _frame = now;
    _spent = 0;
  }
  return _spent > _frameBudget;
}

bool _drawn(String slug, Size size, double dpr, Color color) =>
    _stills.containsKey((slug, (size.width * dpr).round(), (size.height * dpr).round(), color));

class ExerciseArt extends StatefulWidget {
  const ExerciseArt({
    super.key,
    required this.slug,
    this.height = 210,
    this.radius = 20,
    this.live = false,
    this.bordered = true,
    this.plain = false,
    this.loops,
    this.icon,
  });

  final String slug;
  final IconData? icon;
  final double height;
  final double radius;
  final bool live;
  final bool bordered;
  final bool plain;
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
  bool _shown = true;
  bool _fast = false;
  bool? _calm;

  FigureMotion? get _motion => _figures?.motion(widget.slug);

  @override
  void initState() {
    super.initState();
    _figures = Figures.ready;
    if (_figures == null) _fetch();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shown = TickerMode.valuesOf(context).enabled;
    final calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (calm != _calm) {
      _calm = calm;
      _sync();
    }
    _pace();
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
    final motion = widget.live && _calm == false ? _motion : null;
    if (motion == null) {
      _stop();
      return;
    }
    _view ??= FigureView(_figures!);
    final ticker = _ticker ??= createTicker(_tick);
    if (ticker.isActive) return;
    ticker.start();
    _pace();
  }

  void _stop() {
    _ticker?.stop();
    _pace();
  }

  void _pace() {
    final fast = _shown && (_ticker?.isActive ?? false);
    if (fast == _fast) return;
    _fast = fast;
    ScreenAwake.smooth(fast);
  }

  void _tick(Duration gone) {
    final loops = widget.loops, cycle = _motion?.seconds ?? 1;
    var now = gone.inMicroseconds / Duration.microsecondsPerSecond;
    if (loops != null && now >= loops * cycle) {
      now = loops * cycle;
      _stop();
    } else if (!_view!.turn(View.of(context).display.refreshRate, slow: _motion?.mode == FigureMode.hold)) {
      return;
    }
    _seconds.value = now;
  }

  void _later() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });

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
      child = widget.plain ? const SizedBox.expand() : Shimmer(radius: widget.radius);
    } else if (widget.live && _calm == false && view != null) {
      child = RepaintBoundary(
        child: CustomPaint(painter: _LivePainter(view, motion, gc.text, dpr, _seconds), size: Size.infinite),
      );
    } else {
      child = LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          if (!size.isFinite || size.isEmpty) return const SizedBox.shrink();
          if (widget.plain &&
              !_drawn(widget.slug, size, dpr, gc.text) &&
              (_frameFull() || Scrollable.recommendDeferredLoadingForContext(context))) {
            _later();
            return const SizedBox.shrink();
          }
          return RawImage(
            image: _still(figures, widget.slug, motion, size, dpr, gc.text, widget.plain ? 0.01 : 0.07),
            width: size.width,
            height: size.height,
          );
        },
      );
    }

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: widget.plain ? null : gc.bgRaised2,
        borderRadius: BorderRadius.circular(widget.radius),
        border: widget.bordered ? Border.all(color: gc.border) : null,
      ),
      clipBehavior: widget.plain ? Clip.none : Clip.antiAlias,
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
