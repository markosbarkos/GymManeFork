import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../app/desktop.dart';
import '../theme/app_colors.dart';
import 'look_kit.dart' show Place, PlaceTheme;

bool blurEffects = true;
bool fineEffects = false;

final sheetRecede = ValueNotifier<double>(0);

final glassOpen = ValueNotifier<int>(0);
final glassShown = ValueNotifier<int>(0);

class SecondTap extends SingleChildRenderObjectWidget {
  const SecondTap({super.key, required this.stops, this.anywhere = false, super.child});

  final bool Function() stops;
  final bool anywhere;

  @override
  RenderObject createRenderObject(BuildContext context) => _SecondTapBox(stops, anywhere);

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) =>
      (renderObject as _SecondTapBox)
        ..stops = stops
        ..anywhere = anywhere;
}

class _SecondTapBox extends RenderProxyBox {
  _SecondTapBox(this.stops, this.anywhere) {
    _listening;
  }

  bool Function() stops;
  bool anywhere;
  final _tap = TapGestureRecognizer()..onTap = () {};

  static const _near = 48.0;
  static Offset? _last;
  static final bool _listening = () {
    GestureBinding.instance.pointerRouter.addGlobalRoute((e) {
      if (e is PointerDownEvent) _last = e.position;
    });
    return true;
  }();

  bool _again(Offset at) => _last != null && (at - _last!).distance < _near;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    if (stops() && (anywhere || _again(localToGlobal(position)))) result.add(BoxHitTestEntry(this, position));
    return hitTestChildren(result, position: position);
  }

  @override
  void handleEvent(PointerEvent event, HitTestEntry entry) {
    if (event is PointerDownEvent) _tap.addPointer(event);
  }

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }
}

mixin _StillRoute<T> on ModalRoute<T> {
  Widget _still(Widget child) => SecondTap(stops: () => !animation!.isCompleted, child: child);

  @override
  Iterable<OverlayEntry> createOverlayEntries() => [
        OverlayEntry(
          builder: (_) => SecondTap(stops: () => animation!.isAnimating, child: const SizedBox.expand()),
        ),
        ...super.createOverlayEntries(),
      ];

  @override
  Widget buildModalBarrier() => _still(super.buildModalBarrier());

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      _still(super.buildPage(context, animation, secondaryAnimation));
}

class StillPageRoute<T> extends PageRouteBuilder<T> with _StillRoute<T> {
  StillPageRoute({
    required super.pageBuilder,
    super.transitionsBuilder,
    super.transitionDuration,
    super.reverseTransitionDuration,
    super.opaque,
    super.barrierDismissible,
    super.barrierColor,
    super.barrierLabel,
  });
}

mixin _GlassCount<T> on ModalRoute<T> {
  static final _live = <_GlassCount>{};

  bool _open = false;

  static void _recede() {
    var v = 0.0;
    for (final r in _live) {
      final a = r.animation?.value ?? 0;
      if (a > v) v = a;
    }
    sheetRecede.value = Curves.easeOutCubic.transform(v.clamp(0.0, 1.0));
  }

  @override
  void install() {
    super.install();
    _open = true;
    _live.add(this);
    animation?.addListener(_recede);
    glassOpen.value++;
    glassShown.value++;
  }

  void _close() {
    if (!_open) return;
    _open = false;
    glassOpen.value--;
  }

  @override
  bool didPop(T? result) {
    _close();
    return super.didPop(result);
  }

  @override
  void dispose() {
    _close();
    animation?.removeListener(_recede);
    if (_live.remove(this)) glassShown.value--;
    _recede();
    super.dispose();
  }
}

Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  Color backgroundColor = Colors.transparent,
  ShapeBorder? shape,
  bool isDismissible = true,
  bool enableDrag = true,
  bool useSafeArea = false,
  double maxWidth = 600,
  Place? place,
}) {
  final nav = Navigator.of(context);
  final at = place ?? PlaceTheme.of(context) ?? Place.train;
  final desk = DesktopScope.wideFor(MediaQuery.sizeOf(context).width);
  final cap = isScrollControlled ? null : 9 / 16;
  final body = PlaceTheme(at, child: Builder(builder: builder));
  Widget lifted(BuildContext c) => desk ? body : _KeyboardLift(capRatio: cap, gap: 8, child: body);
  final WidgetBuilder inner = enableDrag && isDismissible ? (c) => _PullToClose(child: lifted(c)) : lifted;
  return nav.push(_GlassSheetRoute<T>(
    builder: desk ? (c) => ClipRRect(borderRadius: BorderRadius.circular(28), child: inner(c)) : inner,
    isScrollControlled: desk ? isScrollControlled : true,
    backgroundColor: backgroundColor,
    shape: desk ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)) : shape,
    floating: desk,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    useSafeArea: useSafeArea,
    constraints: desk ? BoxConstraints(maxWidth: maxWidth) : null,
    modalBarrierColor: Colors.black.withValues(alpha: 0.38),
    capturedThemes: InheritedTheme.capture(from: context, to: nav.context),
    barrierLabel: MaterialLocalizations.of(context).scrimLabel,
  ));
}

class _GlassSheetRoute<T> extends ModalBottomSheetRoute<T> with _StillRoute<T>, _GlassCount<T> {
  _GlassSheetRoute({
    this.floating = false,
    required super.builder,
    required super.isScrollControlled,
    super.backgroundColor,
    super.shape,
    super.isDismissible,
    super.enableDrag,
    super.useSafeArea,
    super.constraints,
    super.modalBarrierColor,
    super.capturedThemes,
    super.barrierLabel,
  });

  final bool floating;
  CurvedAnimation? _under;

  @override
  void dispose() {
    _under?.dispose();
    super.dispose();
  }

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final page = super.buildPage(context, animation, secondaryAnimation);
    return floating
        ? _KeyboardLift(child: Padding(padding: const EdgeInsets.only(top: 28, bottom: 28), child: page))
        : page;
  }

  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) => nextRoute is _GlassSheetRoute;

  @override
  Widget buildTransitions(
      BuildContext context, Animation<double> animation, Animation<double> secondary, Widget child) {
    final under = _under ??=
        CurvedAnimation(parent: secondary, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return AnimatedBuilder(
      animation: under,
      child: child,
      builder: (_, child) {
        final v = under.value;
        return IgnorePointer(
          ignoring: v > 0.5,
          child: Opacity(
            opacity: 1 - v,
            child: Transform.translate(offset: Offset(0, 36 * v), child: child),
          ),
        );
      },
    );
  }
}

class _KeyboardLift extends StatelessWidget {
  const _KeyboardLift({required this.child, this.capRatio, this.gap = 0});

  final Widget child;
  final double? capRatio;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final ratio = capRatio;
    final view = View.of(context);
    final statusBar = view.padding.top / view.devicePixelRatio;
    final under = media.viewInsets.bottom + gap + (gap > 0 ? media.padding.bottom : 0);
    final inside = media.copyWith(viewInsets: media.viewInsets.copyWith(bottom: 0));
    return LayoutBuilder(builder: (context, box) {
      final room = box.maxHeight - under - statusBar - 8;
      return Padding(
        padding: EdgeInsets.fromLTRB(gap, 0, gap, under),
        child: MediaQuery(
          data: gap > 0 ? inside.removePadding(removeBottom: true) : inside,
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: math.max(0, ratio == null ? room : math.min(box.maxHeight * ratio, room))),
            child: child,
          ),
        ),
      );
    });
  }
}

class _PullToClose extends StatefulWidget {
  const _PullToClose({required this.child});

  final Widget child;

  @override
  State<_PullToClose> createState() => _PullToCloseState();
}

class _PullToCloseState extends State<_PullToClose> {
  static const _limit = 72.0;
  double _pull = 0;
  bool _closing = false;
  bool _refused = false;

  void _set(double v) {
    if (v == _pull || _closing) return;
    setState(() => _pull = v);
  }

  Future<void> _close({bool pulled = false}) async {
    if (_closing) return;
    _closing = true;
    final route = ModalRoute.of(context);
    await Navigator.of(context).maybePop();
    if (!mounted || route == null || !route.isActive) return;
    setState(() {
      _pull = 0;
      _closing = _refused = pulled;
    });
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n is OverscrollNotification && n.dragDetails != null && n.overscroll < 0 && n.metrics.extentBefore == 0) {
      final next = _pull - n.overscroll;
      if (next > _limit) {
        _close(pulled: true);
      } else {
        _set(next);
      }
    } else if (n is ScrollUpdateNotification && n.dragDetails != null) {
      if (n.metrics.pixels < -_limit) {
        _close(pulled: true);
      } else if ((n.scrollDelta ?? 0) > 0) {
        _set(0);
      }
    } else if (n is ScrollEndNotification) {
      if (_refused) _closing = _refused = false;
      _set(0);
    }
    return false;
  }

  bool _stays() => ModalRoute.of(context)?.popDisposition == RoutePopDisposition.doNotPop;

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: RawGestureDetector(
          gestures: {
            _StayRecognizer: GestureRecognizerFactoryWithHandlers<_StayRecognizer>(
                () => _StayRecognizer(_stays), (r) => r.onStart = (_) {}),
          },
          child: Transform.translate(
            offset: Offset(0, _pull * 0.5),
            child: Stack(children: [
              widget.child,
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: Semantics(
                    button: true,
                    label: MaterialLocalizations.of(context).closeButtonLabel,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _close,
                      child: const SizedBox(width: 120, height: 28),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}

class _StayRecognizer extends VerticalDragGestureRecognizer {
  _StayRecognizer(this.stays);

  final bool Function() stays;

  @override
  bool isPointerAllowed(PointerEvent event) => stays() && super.isPointerAllowed(event);
}

Future<T?> showAppDialog<T>({required BuildContext context, required WidgetBuilder builder}) {
  final nav = Navigator.of(context);
  return nav.push(_GlassDialogRoute<T>(
    context: context,
    builder: builder,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    themes: InheritedTheme.capture(from: context, to: nav.context),
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  ));
}

class _GlassDialogRoute<T> extends DialogRoute<T> with _StillRoute<T>, _GlassCount<T> {
  _GlassDialogRoute({
    required super.context,
    required super.builder,
    super.barrierColor,
    super.themes,
    super.barrierLabel,
  });

  CurvedAnimation? _pop;

  @override
  void dispose() {
    _pop?.dispose();
    super.dispose();
  }

  @override
  Widget buildTransitions(
      BuildContext context, Animation<double> animation, Animation<double> secondary, Widget child) {
    final curved = _pop ??=
        CurvedAnimation(parent: animation, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic);
    return FadeTransition(
      opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
      child: ScaleTransition(scale: Tween<double>(begin: 0.92, end: 1).animate(curved), child: child),
    );
  }
}


final ValueNotifier<double?> edgeBlurRaster = ValueNotifier(null);

class EdgeBlur extends StatefulWidget {
  const EdgeBlur({super.key, required this.height, this.top = true, this.sigma = 16, this.shade = 1});

  final double height;
  final bool top;
  final double sigma;
  final double shade;

  @override
  State<EdgeBlur> createState() => _EdgeBlurState();
}

class _EdgeBlurState extends State<EdgeBlur> {
  static Future<ui.FragmentProgram>? _loading;
  static ui.FragmentProgram? _program;

  final _shaders = <ui.FragmentShader>[];
  List<ui.ImageFilter>? _filters;
  Object? _filtersFor;

  @override
  void initState() {
    super.initState();
    edgeBlurRaster.addListener(_rerender);
    if (_program != null || !ui.ImageFilter.isShaderFilterSupported) return;
    (_loading ??= ui.FragmentProgram.fromAsset('assets/shaders/edge_fade.frag')).then((p) {
      _program = p;
      if (mounted) setState(() {});
    }, onError: (_) {});
  }

  void _rerender() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    edgeBlurRaster.removeListener(_rerender);
    _dropShaders();
    super.dispose();
  }

  void _dropShaders() {
    for (final s in _shaders) {
      s.dispose();
    }
    _shaders.clear();
  }

  List<ui.ImageFilter> _layers(ui.FragmentProgram program, double dpr) {
    final key = (widget.height, widget.top, widget.sigma, dpr, fineEffects);
    if (_filters != null && _filtersFor == key) return _filters!;
    _dropShaders();
    ui.ImageFilter layer(double sigma, double from, double to) {
      final shader = program.fragmentShader()
        ..setFloat(2, widget.height * dpr)
        ..setFloat(3, from)
        ..setFloat(4, to)
        ..setFloat(5, widget.top ? 1 : 0);
      _shaders.add(shader);
      return ui.ImageFilter.compose(
        outer: ui.ImageFilter.shader(shader),
        inner: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.clamp),
      );
    }

    _filtersFor = key;
    return _filters = fineEffects
        ? [layer(widget.sigma * 0.35, 0.2, 1), layer(widget.sigma, 0.08, 0.66)]
        : [layer(widget.sigma * 0.8, 0.06, 0.82)];
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final program = _program;
    return IgnorePointer(
      child: SizedBox(
        height: widget.height,
        child: Stack(
          children: [
            if (!blurEffects)
              const SizedBox.shrink()
            else if (program != null)
              for (final f in _layers(program, edgeBlurRaster.value ?? MediaQuery.devicePixelRatioOf(context)))
                Positioned.fill(
                  child: ClipRect(child: BackdropFilter(filter: f, child: const SizedBox.expand())),
                )
            else
              ..._strips(),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: widget.top ? Alignment.topCenter : Alignment.bottomCenter,
                    end: widget.top ? Alignment.bottomCenter : Alignment.topCenter,
                    colors: [
                      for (final a in const [0.82, 0.62, 0.38, 0.17, 0.05, 0.0]) gc.bg.withValues(alpha: a * widget.shade),
                    ],
                    stops: const [0, 0.2, 0.42, 0.64, 0.84, 1],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _strips() {
    const n = 6;
    final strip = widget.height * 0.8 / n;
    return [
      for (var i = 0; i < n; i++)
        Positioned(
          left: 0,
          right: 0,
          top: widget.top ? strip * i : widget.height - strip * (i + 1),
          height: strip + 0.5,
          child: ClipRect(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(
                sigmaX: widget.sigma * (1 - i / n) * 0.7,
                sigmaY: widget.sigma * (1 - i / n) * 0.7,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
    ];
  }
}

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = 28,
    this.blur = 22,
    this.tint,
    this.padding,
  });

  final Widget child;
  final double radius;
  final double blur;
  final Color? tint;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final dark = gc.bg.computeLuminance() < 0.5;
    final shape = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: shape,
      child: BackdropFilter.grouped(
        enabled: blurEffects,
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            color: blurEffects ? tint ?? gc.bgRaised.withValues(alpha: dark ? 0.66 : 0.74) : gc.bgRaised,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: shape,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: dark ? 0.07 : 0.3),
                  Colors.white.withValues(alpha: 0),
                ],
                stops: const [0, 0.6],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: dark ? 0.08 : 0.5), width: 0.8),
            ),
            child: padding == null ? child : Padding(padding: padding!, child: child),
          ),
        ),
      ),
    );
  }
}
