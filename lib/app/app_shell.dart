import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbsorbPointer, RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../screens/about_screen.dart';
import '../screens/ai_plan_screen.dart';
import '../screens/compare_screen.dart';
import '../screens/course_screen.dart';
import '../screens/exercise_detail_screen.dart';
import '../screens/exercises_screen.dart';
import '../screens/gym_pass_screen.dart';
import '../screens/health_screen.dart';
import '../screens/history_screen.dart';
import '../screens/home_screen.dart';
import '../screens/nutrition_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/setup_panes.dart';
import '../screens/places_screen.dart';
import '../screens/plan_import_sheet.dart';
import '../screens/progress_screen.dart';
import '../screens/ready_screen.dart';
import '../screens/recovery_screen.dart';
import '../screens/routine_edit_screen.dart';
import '../screens/routines_screen.dart';
import '../screens/session_screen.dart';
import '../screens/start_sheet.dart';
import '../screens/moments_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/timeline_screen.dart';
import '../screens/today_card.dart' show MyWorkoutScreen;
import '../screens/train_screen.dart';
import '../screens/workout_view_screen.dart';
import '../services/auto_backup.dart';
import '../services/device_kind.dart';
import '../services/health_steps.dart';
import '../services/host.dart';
import '../services/incoming_share.dart';
import '../services/meal_ai.dart';
import '../services/open_requests.dart';
import '../services/local_store.dart';
import '../services/server/server_link.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/nfc_sheet.dart';
import '../widgets/app_background.dart';
import '../widgets/band_sheet.dart' show showXiaomiArrived;
import '../widgets/snow.dart';
import '../widgets/dialogs.dart';
import '../widgets/rest_glow.dart';
import '../widgets/steps_card.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/guide_kit.dart';
import '../widgets/ui_kit.dart';
import 'desktop.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const _blurTop = {
    'home',
    'progress',
    'session',
    'about',
    'ai-plan',
    'exercise-detail',
    'routines',
    'tools-detail',
    'health',
    'nutrition',
  };

  static const _navSide = 12.0;
  static const _navGap = 12.0;
  static const _pillSpace = 68.0;
  static const _pillAlone = 86.0;

  String _lastRoute = fit.route;
  int _lastDepth = fit.routeDepth;
  bool _sideways = false;
  bool _forward = true;
  bool _inPlace = false;
  String? _incoming;
  late final AnimationController _collapse;
  bool _collapsed = false;
  final _snap = SnapshotController();
  final _appKey = GlobalKey();
  final _pageKey = GlobalKey();
  final _soft = ValueNotifier<ui.Image?>(null);
  ui.Image? get _blurred => _soft.value;
  bool _blurQueued = false;
  bool _changedUnder = false;
  Timer? _bandPoll;
  Timer? _nextDay;
  Duration _zone = DateTime.now().timeZoneOffset;

  @override
  void initState() {
    super.initState();
    _collapse = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
    WidgetsBinding.instance.addObserver(this);
    glassOpen.addListener(_syncSnap);
    glassShown.addListener(_syncSnap);
    sheetRecede.addListener(_syncBlurSnap);
    fit.addListener(_fitChanged);
    fit.refreshAlarmPermission();
    fit.addListener(_offerIncoming);
    fit.addListener(_xiaomiDone);
    Store.instance.troubled.addListener(_tellTrouble);
    IncomingShare.listen(_receive);
    OpenRequests.listen(_open);
    if (kIsWeb) {
      ServerLink.instance.onRemote = _remoteChanged;
      ServerLink.instance.start();
    }
    HealthSteps.listen(_showStepsInfo);
    fit.freshen(start: true);
    _watchBand();
    _watchDay();
    _watchAsk();
    fit.addListener(_watchAsk);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _resumeRecovery();
      final text = await IncomingShare.take();
      if (text != null) _receive(text);
      final open = await OpenRequests.take();
      if (open != null) _open(open);
      if (await HealthSteps.takeUsage()) _showStepsInfo();
      _tellLost();
      await fit.readDisplay();
      await _offerLiteMode();
    });
  }

  void _tellTrouble() {
    if (!Store.instance.troubled.value || !mounted) return;
    showNotchToast(context, t.saveTrouble, icon: PhosphorIconsFill.warningCircle, accent: context.gc.warn);
  }

  void _tellLost() {
    if (!fit.dataLost || !mounted) return;
    fit.dataLost = false;
    showNotchToast(context, t.dataPartLost, icon: PhosphorIconsFill.warningCircle, accent: context.gc.warn);
  }

  void _open(String route) {
    if (route == 'nfc/today' || route == 'today') {
      if (mounted) openTodayFromTag(context, tag: route != 'today');
      return;
    }
    if (route == 'pass') {
      if (!mounted || !fit.onboarded) return;
      final pass = fit.quickPass;
      if (pass == null) {
        if (!fit.isSessionActive) fit.goGymPasses();
      } else {
        showGymPass(context, pass);
      }
      return;
    }
    if (route != 'play' || !mounted || !fit.onboarded || fit.isSessionActive) return;
    playWorkout(context);
  }

  void _remoteChanged(String text, {required bool conflict, required bool fromPhone}) {
    final data = Store.decodeState(text);
    if (data.isEmpty || fit.isSessionActive) return;
    if (!fit.tryApplyBackup(data)) return;
    if (!mounted) return;
    showNotchToast(context, fromPhone ? t.webSyncedPhone : t.webSynced, icon: PhosphorIconsFill.arrowsClockwise, accent: context.gc.sage);
  }

  void _resumeRecovery() {
    final live = fit.recoveryLive;
    if (live == null || !mounted || !fit.onboarded || fit.isSessionActive) return;
    fit.goRecovery();
    showRecoverySheet(context, live.kind);
  }

  void _showStepsInfo() {
    if (!mounted || !fit.onboarded) return;
    showStepsSheet(context);
  }

  void _receive(String text) {
    _incoming = text;
    _offerIncoming();
  }

  void _offerIncoming() {
    final text = _incoming;
    if (text == null || !mounted || !fit.onboarded || fit.isSessionActive) return;
    _incoming = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final food = text.contains(kFoodAiTag) ? parseFoodAi(text) : null;
      if (food != null) {
        fit.setNutritionBeta(true);
        if (fit.route != 'nutrition') fit.goNutrition();
        if (isQuickFood(text)) {
          showQuickAddSheet(context, fit.openMeal, pick: food);
        } else {
          showFoodEditor(context, pick: food);
        }
        return;
      }
      if (fit.isMealPlanText(text)) {
        final n = fit.importMealPlans(text);
        if (n > 0) {
          fit.setNutritionBeta(true);
          fit.goNutrition();
        }
        showMealPlanImportResult(context, n);
        return;
      }
      showPlanImportSheet(context, text: text);
    });
  }

  late int _xiaomiTick = fit.xiaomiArrived;

  void _xiaomiDone() {
    if (fit.xiaomiArrived == _xiaomiTick) return;
    _xiaomiTick = fit.xiaomiArrived;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showXiaomiArrived(context);
    });
  }

  Future<void> _offerLiteMode() async {
    if (fit.lowEndAsked || !fit.blurOn || !fit.onboarded) return;
    if (!await DeviceKind.isLowEnd() || !mounted) return;
    fit.markLowEndAsked();
    final off = await askConfirm(
      context,
      title: t.lowEndTitle,
      body: t.lowEndLiteBody,
      cancelLabel: t.lowEndKeep,
      confirmLabel: t.lowEndLiteOn,
    );
    if (off) fit.setPerfLevel('lite');
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final y = n.metrics.pixels;
    final next = y > 44 ? true : (y < 16 ? false : _collapsed);
    if (next != _collapsed) {
      _collapsed = next;
      next ? _collapse.forward() : _collapse.reverse();
    }
    return false;
  }

  bool _onMetrics(ScrollMetricsNotification n) =>
      identical(PageStorage.maybeOf(n.context), fit.pagePlaces) && _onScroll(n.asScrollUpdate());

  void _fitChanged() {
    final page = _pageKey.currentContext?.findRenderObject();
    if (page is RenderAbsorbPointer && (fit.route != _lastRoute || fit.routeDepth != _lastDepth)) page.absorbing = true;
    if (_snap.allowSnapshotting) _changedUnder = true;
    _syncSnap();
    if (_blurred != null) {
      _blurAgain?.cancel();
      _blurAgain = Timer(Duration(milliseconds: fineEffects ? 160 : 350), _queueBlur);
    }
  }

  Timer? _blurAgain;

  Timer? _snapLater;

  void _syncSnap() => scheduleMicrotask(() {
        if (!mounted) return;
        final on = fit.route == 'nutrition' && (glassOpen.value > 0 || (glassShown.value > 0 && !_changedUnder));
        if (on == _snap.allowSnapshotting) {
          if (!on) _snapLater?.cancel();
          return;
        }
        if (on) {
          if (_snapLater?.isActive ?? false) return;
          _snapLater = Timer(const Duration(milliseconds: 420), () {
            if (!mounted) return;
            final still = fit.route == 'nutrition' && glassOpen.value > 0;
            if (!still || _snap.allowSnapshotting) return;
            _changedUnder = false;
            _snap.allowSnapshotting = true;
          });
          return;
        }
        _snapLater?.cancel();
        _changedUnder = false;
        _snap.allowSnapshotting = false;
      });

  void _syncBlurSnap() {
    final p = sheetRecede.value;
    if (p <= 0.001 || !blurEffects) {
      if (_blurred != null) {
        final old = _blurred;
        _soft.value = null;
        WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
      }
      return;
    }
    if (_blurred == null) _queueBlur();
  }

  void _queueBlur() {
    if (_blurQueued) return;
    _blurQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _blurQueued = false;
      final box = _appKey.currentContext?.findRenderObject();
      if (!mounted || sheetRecede.value <= 0.001 || !blurEffects || box is! RenderRepaintBoundary || !box.hasSize) {
        edgeBlurRaster.value = null;
        return;
      }
      final scale = fineEffects ? 0.5 : 0.3;
      final ratio = MediaQuery.devicePixelRatioOf(context) * scale;
      if (edgeBlurRaster.value != ratio) {
        edgeBlurRaster.value = ratio;
        _blurQueued = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _blurQueued = false;
          _queueBlur();
        });
        WidgetsBinding.instance.scheduleFrame();
        return;
      }
      try {
        final small = box.toImageSync(pixelRatio: ratio);
        final sigma = 2 * ratio;
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawImage(small, Offset.zero,
            Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.mirror));
        final drawn = recorder.endRecording();
        final soft = drawn.toImageSync(small.width, small.height);
        drawn.dispose();
        small.dispose();
        final old = _blurred;
        _soft.value = soft;
        old?.dispose();
      } catch (_) {
      } finally {
        edgeBlurRaster.value = null;
      }
    });
  }

  @override
  void dispose() {
    sheetRecede.removeListener(_syncBlurSnap);
    _blurAgain?.cancel();
    _snapLater?.cancel();
    _blurred?.dispose();
    _soft.dispose();
    glassOpen.removeListener(_syncSnap);
    glassShown.removeListener(_syncSnap);
    fit.removeListener(_fitChanged);
    _snap.dispose();
    _collapse.dispose();
    fit.removeListener(_xiaomiDone);
    Store.instance.troubled.removeListener(_tellTrouble);
    fit.removeListener(_offerIncoming);
    WidgetsBinding.instance.removeObserver(this);
    _bandPoll?.cancel();
    _nextDay?.cancel();
    _nextAsk?.cancel();
    fit.removeListener(_watchAsk);
    super.dispose();
  }

  bool _snowing(BuildContext context) => fit.festive && fit.showNav && MediaQuery.viewInsetsOf(context).bottom < 60;

  bool _still(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  Rect _snowBar(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bottom = size.height - _navGap - MediaQuery.viewPaddingOf(context).bottom;
    return Rect.fromLTRB(_navSide, bottom - _NavBarState.height, size.width - _navSide, bottom);
  }

  @override
  void didChangePlatformBrightness() => fit.systemBrightnessChanged();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      fit.saveChanges();
      _bandPoll?.cancel();
      _nextDay?.cancel();
      _nextAsk?.cancel();
      _asksAt = null;
    }
    if (state == AppLifecycleState.paused) AutoBackup.instance.onLeave();
    if (state == AppLifecycleState.resumed) {
      AutoBackup.instance.onBack();
      fit.rollNutritionDay();
      fit.refreshAlarmPermission();
      fit.syncRest();
      fit.syncGuide();
      fit.freshen();
      _planReminders();
      _watchBand();
      _watchDay();
      _watchAsk();
    }
  }

  void _watchDay() {
    _nextDay?.cancel();
    final next = atClock(shiftDays(todayDate(), 1), dayCutoffHour, 0);
    _nextDay = Timer(next.difference(DateTime.now()) + const Duration(seconds: 1), () {
      fit.rollNutritionDay();
      fit.freshen();
      _planReminders();
      _watchDay();
    });
  }

  Timer? _nextAsk;
  DateTime? _asksAt;

  void _watchAsk() {
    final at = fit.courseTurns;
    if (at == _asksAt) return;
    _nextAsk?.cancel();
    _asksAt = at;
    if (at == null) return;
    _nextAsk = Timer(at.difference(DateTime.now()) + const Duration(seconds: 1), () {
      _asksAt = null;
      fit.rollNutritionDay();
      _watchAsk();
    });
  }

  void _planReminders() {
    fit.syncTrainReminder();
    final zone = DateTime.now().timeZoneOffset;
    if (zone != _zone) fit.syncPhotoReminder();
    _zone = zone;
  }

  void _watchBand() {
    _bandPoll?.cancel();
    if (!onAndroid) return;
    _bandPoll = Timer.periodic(const Duration(seconds: 10), (poll) async {
      final hurry = fit.bandHurry;
      if ((poll.tick < 12 || hurry) && poll.tick.isEven || poll.tick % 12 == 0) fit.freshenAgain();
      if (hurry && poll.tick % 6 == 0) fit.wakeBand(asked: true);
      if (poll.tick % 12 == 0) {
        fit.refreshXiaomi();
        fit.wakeBand();
      }
      final fresh = await fit.checkBand();
      if (!mounted) return;
      if (fresh == true) {
        fit.refreshSteps();
        fit.refreshHealth(quick: true);
        fit.refreshXiaomiSoon();
      } else if (fresh == null) {
        if (poll.tick % 3 == 0 && fit.stepsOn) fit.pollSteps();
        if (poll.tick % 18 == 0) fit.refreshHealth(quick: true);
      } else if (poll.tick % 6 == 0) {
        fit.tickHealth();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: fit,
      builder: (context, _) {
        if (!fit.onboarded) {
          return const OnboardingScreen();
        }
        final wide = DesktopScope.wideFor(MediaQuery.sizeOf(context).width);
        final cramped = MediaQuery.sizeOf(context).height < 480 &&
            (fit.route == 'make-course' || fit.route.startsWith('setup/'));
        final parked = fit.sessionParked && !wide && fit.route != 'home' && !cramped;
        final typing = MediaQuery.viewInsetsOf(context).bottom >= 60;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            if (fit.isSessionActive) {
              if (fit.guiding) {
                fit.parkSession();
              } else if (await _confirmDiscard(context)) {
                fit.discardSession();
              }
              return;
            }
            if (fit.isSessionComplete) {
              fit.saveAndExit();
              return;
            }
            if (setupBack?.call() ?? false) return;
            if (!fit.handleBack()) await SystemNavigator.pop();
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: fit.dark ? _overlayDark : _overlayLight,
            child: ColoredBox(
              color: fit.dark ? const Color(0xFF16161A) : const Color(0xFF3A3A3E),
              child: ValueListenableBuilder<double>(
              valueListenable: sheetRecede,
              child: RepaintBoundary(
              key: _appKey,
              child: BackdropGroup(
              child: Stack(
              children: [
                Positioned.fill(
                  child: SnapshotWidget(
                    controller: _snap,
                    mode: SnapshotMode.permissive,
                    autoresize: true,
                    child: Stack(children: [
                      Positioned.fill(child: ColoredBox(color: context.gc.bg)),
                      Positioned.fill(
                        child: AppBackground(
                          pattern: fit.bgPattern,
                          photo: fit.bgPhotoPath,
                          dim: fit.bgDim,
                        ),
                      ),
                      Scaffold(
                        backgroundColor: Colors.transparent,
                        body: Padding(
                          padding: EdgeInsetsDirectional.only(
                              start: wide ? DesktopScope.sidebarWidth : 0,
                              bottom: (MediaQuery.viewInsetsOf(context).bottom > 0
                                      ? 0
                                      : MediaQuery.viewPaddingOf(context).bottom) +
                                  (!parked || typing ? 0 : fit.showNav ? _pillSpace : _pillAlone)),
                          child: DesktopScope(
                            wide: wide,
                            child: NotificationListener<ScrollMetricsNotification>(
                              onNotification: _onMetrics,
                              child: NotificationListener<ScrollNotification>(
                                onNotification: _onScroll,
                                child: RepaintBoundary(
                                  child: AbsorbPointer(key: _pageKey, absorbing: false, child: _animatedScreen()),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
                if (wide)
                  const PositionedDirectional(
                    start: 16,
                    top: 16,
                    bottom: 16,
                    width: DesktopScope.sidebarWidth - 32,
                    child: Material(type: MaterialType.transparency, child: _Sidebar()),
                  ),
                PositionedDirectional(
                  start: wide ? DesktopScope.sidebarWidth : 0,
                  end: 0,
                  top: 0,
                  child: _blurTop.contains(fit.route)
                      ? _CollapsedBar(progress: _collapse, title: _compactTitle())
                      : const SizedBox.shrink(),
                ),
                if (fit.showNav && !wide || parked && !typing)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: EdgeBlur(
                        top: false, height: 128 + MediaQuery.viewPaddingOf(context).bottom + (parked && fit.showNav ? _pillSpace : 0)),
                  ),
                if (!wide) Positioned.fill(child: IgnorePointer(child: SnowLayer(active: _snowing(context), still: _still(context), bar: _snowBar(context), front: false))),
                if (fit.showNav && !wide && !typing) ...[
                  Positioned(
                    left: _navSide,
                    right: _navSide,
                    bottom: _navGap + MediaQuery.viewPaddingOf(context).bottom,
                    child: RepaintBoundary(
                      child: Material(
                        type: MaterialType.transparency,
                        child: ListenableBuilder(listenable: fit, builder: (_, _) => _NavBar()),
                      ),
                    ),
                  ),
                  Positioned.fill(child: SnowSweeper(child: IgnorePointer(child: SnowLayer(active: _snowing(context), still: _still(context), bar: _snowBar(context), front: true)))),
                ],
                if (!wide && !typing)
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    left: _navSide,
                    right: _navSide,
                    bottom: _navGap + (fit.showNav ? _NavBarState.height + 8 : 0) + MediaQuery.viewPaddingOf(context).bottom,
                    child: IgnorePointer(
                      ignoring: !parked,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 320),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a),
                            child: child,
                          ),
                        ),
                        child: parked ? const _ParkedPill() : const SizedBox(width: double.infinity),
                      ),
                    ),
                  ),
              ],
              ),
            ),
            ),
              builder: (context, p, app) => Stack(fit: StackFit.expand, children: [
                Transform.scale(
                scale: 1 - 0.08 * p,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(32 * p),
                  clipBehavior: p > 0.001 ? Clip.antiAlias : Clip.none,
                  child: Stack(children: [
                    app!,
                    if (blurEffects && p > 0.01)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: ValueListenableBuilder<ui.Image?>(
                            valueListenable: _soft,
                            builder: (_, soft, _) =>
                                soft == null ? const SizedBox.shrink() : CustomPaint(painter: _SoftCopy(soft, p)),
                          ),
                        ),
                      ),
                    if (p > 0.01)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(32 * p),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.10 * p), width: 1.2),
                            ),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
                if (p > 0.001)
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _Corners(
                        scale: 1 - 0.08 * p,
                        radius: 32 * p,
                        color: fit.dark ? const Color(0xFF16161A) : const Color(0xFF3A3A3E),
                      ),
                    ),
                  ),
                if (fit.restGlow) Positioned.fill(child: RestGlow(tick: fit.restDoneTick)),
              ]),
            ),
            ),
          ),
        );
      },
    );
  }

  Future<bool> _confirmDiscard(BuildContext context) => askConfirm(
        context,
        title: t.discardTitle,
        body: t.discardBody,
        cancelLabel: t.keepTraining,
        confirmLabel: t.discard,
      );

  Widget _settled(Animation<double> animation, Widget page) {
    final run = animation is CurvedAnimation ? animation.parent : animation;
    return SecondTap(
      anywhere: true,
      stops: () => run.value < 0.3 || run.status == AnimationStatus.reverse,
      child: page,
    );
  }

  Widget _moved(Widget child, Animation<double> animation, bool sideways, double dir) {
    final incoming = (child.key as ValueKey?)?.value == fit.route;
    if (_inPlace) {
      if (!incoming) return child;
      return FadeTransition(
        opacity: CurveTween(curve: Curves.easeInOut)
            .animate(animation is CurvedAnimation ? animation.parent : animation),
        child: child,
      );
    }
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (_, inner) {
        final v = animation.value.clamp(0.0, 1.0);
        final away = 1 - v;
        final shift = sideways
            ? Offset((incoming ? 26 : -18) * dir * away, 0)
            : Offset(0, incoming ? 22 * dir * away : -8 * dir * away);
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: shift,
            child: Transform.scale(
              scale: incoming ? 1 + 0.03 * away : 1 - 0.04 * away,
              child: RepaintBoundary(child: inner),
            ),
          ),
        );
      },
    );
  }

  Widget _animatedScreen() {
    final route = fit.route;
    if (route != _lastRoute) {
      _collapsed = false;
      _collapse.value = 0;
      final from = FitCore.tabs.indexOf(_lastRoute);
      final to = FitCore.tabs.indexOf(route);
      _sideways = from >= 0 && to >= 0;
      _forward = _sideways ? to > from : fit.routeDepth >= _lastDepth;
      _inPlace = const {'exercise-detail', 'session'}.containsAll({_lastRoute, route});
      _lastRoute = route;
    }
    _lastDepth = fit.routeDepth;
    final sideways = _sideways;
    final dir = _forward ? 1.0 : -1.0;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: const Interval(0.3, 1, curve: Curves.easeOutCubic),
      switchOutCurve: const Interval(0.7, 1, curve: Curves.easeInCubic),
      transitionBuilder: (child, animation) => _settled(animation, _moved(child, animation, sideways, dir)),
      layoutBuilder: (currentChild, previousChildren) => Stack(
        children: <Widget>[
          for (final c in previousChildren) Positioned.fill(key: c.key, child: c),
          if (currentChild != null) Positioned.fill(key: currentChild.key, child: currentChild),
        ],
      ),
      child: KeyedSubtree(
        key: ValueKey(fit.route),
        child: PageStorage(bucket: fit.pagePlaces, child: _DesktopPage(route: fit.route, child: _screen())),
      ),
    );
  }

  String? _compactTitle() => switch (fit.route) {
        'home' => t.today,
        'progress' => t.progressTitle,
        'settings' => t.profile,
        'exercises' => t.exercises,
        'preferences' => t.settings,
        'routines' => t.routines,
        'about' => t.about,
        'health' => t.healthTitle,
        'nutrition' => t.nutrition,
        'recovery' => t.recoveryTitle,
        _ when fit.route.startsWith('preferences/') => SettingsScreen.sectionTitleOf(fit.route.substring(12)),
        _ => null,
      };

  Widget _screen() {
    switch (fit.route) {
      case 'progress':
        return ProgressScreen();
      case 'train':
        return TrainScreen();
      case 'session':
        return SessionScreen();
      case 'exercises':
        return ExercisesScreen();
      case 'exercise-detail':
        return ExerciseDetailScreen();
      case 'settings':
        return ProfileScreen();
      case 'preferences':
        return SettingsScreen();
      case 'moments':
        return MomentsScreen();
      case 'passes':
        return GymPassScreen();
      case 'about':
        return AboutScreen();
      case 'routines':
        return RoutinesScreen();
      case 'ai-plan':
        return AiPlanScreen();
      case 'routine-edit':
        return RoutineEditScreen(key: ValueKey(fit.activeRoutineId));
      case 'my-workout':
        return MyWorkoutScreen();
      case 'places':
        return PlacesScreen();
      case 'timeline':
        return TimelineScreen();
      case 'compare':
        return CompareScreen();
      case 'history':
        return HistoryScreen();
      case 'workout':
        return WorkoutViewScreen();
      case 'nutrition':
        return NutritionScreen();
      case 'recovery':
        return RecoveryScreen();
      case 'health':
        return HealthScreen();
      case 'ready':
        return ReadyScreen();
      case 'course':
        return CourseScreen();
      case 'make-course':
        return OnboardingScreen(onClose: fit.popRoute);
      case 'home':
      default:
        if (fit.route.startsWith('setup/')) return SetupScreen(Setup.values.byName(fit.route.substring(6)));
        if (fit.route.startsWith('preferences/')) {
          return SettingsScreen(key: ValueKey(fit.route), section: fit.route.substring(12));
        }
        return HomeScreen();
    }
  }
}

const _overlayBase = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarContrastEnforced: false,
  systemStatusBarContrastEnforced: false,
);

final _overlayDark = _overlayBase.copyWith(
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarIconBrightness: Brightness.light,
);

final _overlayLight = _overlayBase.copyWith(
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.dark,
);

class _CollapsedBar extends StatelessWidget {
  const _CollapsedBar({required this.progress, required this.title});

  final Animation<double> progress;
  final String? title;

  static const _ease = Cubic(0.22, 1, 0.36, 1);

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    final height = top + 88;
    final bg = context.gc.bg;
    final blur = Stack(children: [
      EdgeBlur(height: height, sigma: 14),
      SizedBox(
        height: height,
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [bg.withValues(alpha: 0.9), bg.withValues(alpha: 0.82), bg.withValues(alpha: 0)],
              stops: [0, (top + 50) / height, 1],
            ),
          ),
        ),
      ),
    ]);
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final p = _ease.transform(progress.value.clamp(0.0, 1.0));
        if (p <= 0.001) return const SizedBox.shrink();
        final soft = math.sin(p * math.pi) * 7;
        return IgnorePointer(
          child: Stack(
            children: [
              p >= 0.999 ? blur : Opacity(opacity: p, child: blur),
              if (title != null)
                Positioned(
                  left: 72,
                  right: 72,
                  top: top + 14,
                  child: Opacity(
                    opacity: p,
                    child: Transform.translate(
                      offset: Offset(0, 10 * (1 - p)),
                      child: Transform.scale(
                        scale: 1.22 - 0.22 * p,
                        child: ImageFiltered(
                          enabled: soft > 0.3,
                          imageFilter: ui.ImageFilter.blur(sigmaX: soft, sigmaY: soft),
                          child: Text(
                            titleCase(title!),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.f(15.5, weight: FontWeight.w800, color: context.gc.text, letterSpacing: -0.2)
                                .copyWith(decoration: TextDecoration.none),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ParkedPill extends StatelessWidget {
  const _ParkedPill();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final ex = fit.currentExercise;
    return Pressable(
      onTap: fit.stepBackIntoSession,
      scale: 0.97,
      child: Semantics(
        button: true,
        label: t.resumeWorkout,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: GlassSurface(
            radius: 22,
            blur: 16,
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Material(
              type: MaterialType.transparency,
              child: Row(children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fit.sessionPaused ? t.paused : t.inProgress,
                        style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.2)),
                    const SizedBox(height: 2),
                    Text(ex == null ? '' : ex.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ValueListenableBuilder<int>(
                valueListenable: fit.clock,
                builder: (_, _, _) => Text(
                    guideWhere(set: true) ?? fit.elapsedLabel,
                    style: AppTheme.f(14, weight: FontWeight.w700, color: gc.textSecondary)),
              ),
              const SizedBox(width: 12),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: gc.ember, shape: BoxShape.circle),
                child: Icon(PhosphorIconsFill.play, size: 16, color: gc.onEmber),
              ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

void playWorkout(BuildContext context) {
  if (fit.sessionParked) {
    fit.stepBackIntoSession();
    return;
  }
  final planned = fit.todayRoutine;
  if (planned != null && planned.exerciseIds.isNotEmpty) {
    fit.startRoutine(planned);
    return;
  }
  showStartSheet(context);
}

class _NavBar extends StatefulWidget {
  const _NavBar();

  @override
  State<_NavBar> createState() => _NavBarState();
}

class _NavBarState extends State<_NavBar> {
  static const height = 78.0;
  static const _pillW = 62.0;
  static const _pillH = 33.0;
  static const _pillTop = 10.0;

  double? _dragX;
  int? _hover;
  int? _pressed;
  double _iw = 0;
  List<({String route, IconData icon, IconData fill, String label, VoidCallback go})> _tabs = const [];

  int get _here {
    final i = _tabs.indexWhere((x) => x.route == fit.route);
    return i < 0 ? 0 : i;
  }

  int get _selected => _hover ?? _here;

  void _dragTo(double x) {
    final near = (x / _iw).floor().clamp(0, _tabs.length - 1);
    if (near != _hover) HapticFeedback.selectionClick();
    setState(() {
      _dragX = x.clamp(_iw / 2, _iw * (_tabs.length - 0.5));
      _hover = near;
    });
  }

  void _dragEnd() {
    final target = _hover;
    setState(() {
      _dragX = null;
      _hover = null;
    });
    if (target != null && target != _here) _tabs[target].go();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    _tabs = [
      (
        route: 'home',
        icon: PhosphorIconsRegular.house,
        fill: PhosphorIconsFill.house,
        label: sentenceCase(t.home),
        go: fit.goHome
      ),
      (
        route: 'exercises',
        icon: PhosphorIconsRegular.barbell,
        fill: PhosphorIconsFill.barbell,
        label: sentenceCase(t.exercises),
        go: fit.goExercises
      ),
      (
        route: 'health',
        icon: PhosphorIconsRegular.heart,
        fill: PhosphorIconsFill.heart,
        label: t.healthTitle,
        go: fit.goHealth
      ),
      if (fit.nutritionBeta)
        (
          route: 'nutrition',
          icon: PhosphorIconsRegular.forkKnife,
          fill: PhosphorIconsFill.forkKnife,
          label: t.foodTab,
          go: fit.goNutrition
        ),
    ];
    return SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, c) {
        _iw = (c.maxWidth - 16) / _tabs.length;
        final drag = _dragX;
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(height / 2),
                boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 28, offset: Offset(0, 10))],
              ),
              child: GlassSurface(
                radius: height / 2,
                blur: 30,
                tint: fit.dark ? const Color(0xFF131313).withValues(alpha: 0.72) : null,
                child: const SizedBox.expand(),
              ),
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            top: _pillTop,
            height: _pillH,
            child: _LiquidPill(
              left: _selected * _iw + (_iw - _pillW) / 2,
              dragLeft: drag == null ? null : drag - _pillW / 2,
              width: _pillW,
              color: gc.text.withValues(alpha: fit.dark ? 0.14 : 0.09),
            ),
          ),
          Positioned.fill(
            left: 8,
            right: 8,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragStart: (d) => _dragTo(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => _dragTo(d.localPosition.dx),
              onHorizontalDragEnd: (_) => _dragEnd(),
              onHorizontalDragCancel: () {
                if (_dragX != null) _dragEnd();
              },
              child: Row(children: [
                for (final i in _tabs.indexed) Expanded(child: _item(gc, i.$1)),
              ]),
            ),
          ),
        ]);
      }),
    );
  }

  Widget _item(GymColors gc, int index) {
    final tab = _tabs[index];
    final selected = _selected == index;
    final pressed = _pressed == index && _dragX == null;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tab.go,
        onTapDown: (_) => setState(() => _pressed = index),
        onTapUp: (_) => setState(() => _pressed = null),
        onTapCancel: () => setState(() => _pressed = null),
        onLongPressStart: (d) {
          HapticFeedback.mediumImpact();
          _dragTo(index * _iw + d.localPosition.dx);
        },
        onLongPressMoveUpdate: (d) => _dragTo(index * _iw + d.localPosition.dx),
        onLongPressEnd: (_) => _dragEnd(),
        onLongPressCancel: () {
          if (_dragX != null) _dragEnd();
        },
        child: ExcludeSemantics(
          child: AnimatedScale(
            scale: pressed ? 0.88 : (selected && _dragX != null ? 1.06 : 1),
            duration: Duration(milliseconds: pressed ? 110 : 340),
            curve: pressed ? Curves.easeOut : Curves.easeOutBack,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: selected ? 1 : 0, end: selected ? 1 : 0),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              builder: (context, v, _) => Column(children: [
                const SizedBox(height: _pillTop),
                SizedBox(
                  height: _pillH,
                  child: Stack(alignment: Alignment.center, children: [
                    Opacity(opacity: 0.7 * (1 - v), child: Icon(tab.icon, size: 24, color: gc.text)),
                    Opacity(opacity: v, child: Icon(tab.fill, size: 24, color: gc.text)),
                  ]),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(3, 0, 3, 5),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(tab.label,
                            maxLines: 1,
                            style: AppTheme.f(12.5,
                                weight: selected ? FontWeight.w800 : FontWeight.w700,
                                color: Color.lerp(gc.textSecondary, gc.text, v))),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidPill extends StatefulWidget {
  const _LiquidPill({required this.left, required this.width, required this.color, this.dragLeft});

  final double left;
  final double? dragLeft;
  final double width;
  final Color color;

  @override
  State<_LiquidPill> createState() => _LiquidPillState();
}

class _LiquidPillState extends State<_LiquidPill> with TickerProviderStateMixin {
  late final AnimationController _move =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 460), value: 1);
  late final AnimationController _lift = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    reverseDuration: const Duration(milliseconds: 380),
  );
  late double _from = widget.left;
  late double _shown = widget.left;

  @override
  void didUpdateWidget(_LiquidPill old) {
    super.didUpdateWidget(old);
    final dragging = widget.dragLeft != null;
    if (dragging != (old.dragLeft != null)) {
      dragging ? _lift.forward() : _lift.reverse();
    }
    if (dragging) return;
    if (old.left == widget.left && old.dragLeft == null) return;
    _from = _shown;
    _move.forward(from: 0);
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  static const _liftCurve = Cubic(0.3, 1.25, 0.5, 1);

  @override
  void dispose() {
    _move.dispose();
    _lift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_move, _lift]),
      builder: (context, _) {
        final lift = _liftCurve.transform(_lift.value.clamp(0.0, 1.0));
        final double l, r;
        var squash = 1.0;
        final drag = widget.dragLeft;
        if (drag != null) {
          l = drag;
          r = drag + widget.width;
        } else {
          final t = _move.value;
          final to = widget.left;
          final right = to >= _from;
          final lead = const Cubic(0.2, 1.35, 0.35, 1).transform(t);
          final trail = const Cubic(0.45, 0, 0.2, 1).transform(t);
          l = _lerp(_from, to, right ? trail : lead);
          r = _lerp(_from + widget.width, to + widget.width, right ? lead : trail);
          squash = 1 - 0.14 * (1 - (2 * t - 1).abs()) * (to == _from ? 0 : 1);
        }
        _shown = l;
        final base = Color.lerp(widget.color, widget.color.withValues(alpha: (widget.color.a * 2.4).clamp(0.0, 1.0)), lift)!;
        final grow = 6 * lift;
        final inset = 5 * (1 - squash) - 4 * lift;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: l - grow,
              width: r - l + 2 * grow,
              top: inset,
              bottom: inset,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.16 * lift), width: 1),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.alphaBlend(Colors.white.withValues(alpha: 0.12 * lift), base),
                      base,
                    ],
                  ),
                  boxShadow: lift <= 0
                      ? null
                      : [BoxShadow(color: Colors.black.withValues(alpha: 0.28 * lift), blurRadius: 22, offset: const Offset(0, 8))],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Corners extends CustomPainter {
  const _Corners({required this.scale, required this.radius, required this.color});

  final double scale;
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final page = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * scale,
      height: size.height * scale,
    );
    final r = radius * scale;
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(1))
      ..addRRect(RRect.fromRectAndRadius(page.deflate(0.5), Radius.circular(r)));
    canvas.drawPath(path, Paint()..color = color..isAntiAlias = true);
  }

  @override
  bool shouldRepaint(_Corners old) => old.scale != scale || old.radius != radius || old.color != color;
}

class _SoftCopy extends CustomPainter {
  const _SoftCopy(this.image, this.amount);

  final ui.Image image;
  final double amount;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Offset.zero & size,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, amount.clamp(0.0, 1.0)),
    );
  }

  @override
  bool shouldRepaint(_SoftCopy old) => old.image != image || old.amount != amount;
}

class _Sidebar extends StatelessWidget {
  const _Sidebar();

  String _label(String id) => switch (id) {
        'home' => sentenceCase(t.home),
        'progress' => t.progressTitle,
        'exercises' => titleCase(t.exercises),
        'health' => t.healthTitle,
        'settings' => sentenceCase(t.profile),
        'routines' => sentenceCase(t.routines),
        'nutrition' => t.foodTab,
        'recovery' => sentenceCase(t.recoveryTitle),
        _ => titleCase(t.settings),
      };

  void _go(String id) {
    switch (id) {
      case 'home':
        fit.goHome();
      case 'progress':
        fit.goProgress();
      case 'exercises':
        fit.goExercises();
      case 'health':
        fit.goHealth();
      case 'settings':
        fit.goSettings();
      case 'routines':
        fit.goRoutines();
      case 'nutrition':
        fit.goNutrition();
      case 'recovery':
        fit.goRecovery();
      default:
        fit.goPreferences();
    }
  }

  String get _active {
    final r = fit.route;
    if (r.startsWith('preferences')) return 'preferences';
    if (const ['routine-edit', 'my-workout', 'ai-plan'].contains(r)) return 'routines';
    if (r == 'exercise-detail') return 'exercises';
    if (const ['history', 'workout', 'timeline', 'compare'].contains(r)) return 'progress';
    if (r == 'ready') return 'health';
    if (const ['moments', 'passes', 'places'].contains(r)) return 'settings';
    if (r == 'about' || r.startsWith('setup/')) return 'preferences';
    return r;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: fit, builder: (context, _) => _panel(context));

  Widget _panel(BuildContext context) {
    final gc = context.gc;
    final active = _active;
    final live = fit.isSessionActive;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 16),
      decoration: BoxDecoration(
        color: gc.bgRaised.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 6),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset('assets/img/app_icon.png', width: 34, height: 34, filterQuality: FilterQuality.medium),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text('GymMane',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(19, weight: FontWeight.w800, color: gc.text, letterSpacing: -0.4)),
            ),
          ]),
        ),
        const SizedBox(height: 24),
        _StartButton(live: live),
        const SizedBox(height: 22),
        for (final (id, icon, fill) in [
          ('home', PhosphorIconsRegular.house, PhosphorIconsFill.house),
          ('exercises', PhosphorIconsRegular.barbell, PhosphorIconsFill.barbell),
          ('health', PhosphorIconsRegular.heart, PhosphorIconsFill.heart),
          if (fit.nutritionBeta) ('nutrition', PhosphorIconsRegular.forkKnife, PhosphorIconsFill.forkKnife),
        ]) ...[
          _SideItem(
            label: _label(id),
            icon: icon,
            iconFill: fill,
            selected: active == id,
            onTap: () => _go(id),
          ),
          const SizedBox(height: 4),
        ],
        const SizedBox(height: 18),
        for (final (id, icon, fill) in [
          ('routines', PhosphorIconsRegular.listChecks, PhosphorIconsFill.listChecks),
          ('progress', PhosphorIconsRegular.chartLineUp, PhosphorIconsFill.chartLineUp),
          ('recovery', PhosphorIconsRegular.person, PhosphorIconsFill.person),
          ('settings', PhosphorIconsRegular.userCircle, PhosphorIconsFill.userCircle),
        ]) ...[
          _SideItem(
            label: _label(id),
            icon: icon,
            iconFill: fill,
            selected: active == id,
            small: true,
            onTap: () => _go(id),
          ),
          const SizedBox(height: 2),
        ],
        const Spacer(),
        _SideItem(
          label: _label('preferences'),
          icon: PhosphorIconsRegular.gearSix,
          iconFill: PhosphorIconsFill.gearSix,
          selected: active == 'preferences',
          small: true,
          onTap: () => _go('preferences'),
        ),
        const SizedBox(height: 10),
        const _ServerStatus(),
      ]),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.live});

  final bool live;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Pressable(
      onTap: () => live ? fit.stepBackIntoSession() : playWorkout(context),
      scale: 0.97,
      child: Semantics(
        button: true,
        child: Container(
          height: 48,
          decoration: BoxDecoration(color: gc.ember, borderRadius: BorderRadius.circular(100)),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(PhosphorIconsFill.play, size: 15, color: gc.onEmber),
            const SizedBox(width: 9),
            Flexible(
              child: FitText(live ? t.keepTraining : sentenceCase(t.startWorkout),
                  style: AppTheme.f(14.5, weight: FontWeight.w800, color: gc.onEmber)),
            ),
          ]),
        ),
      ),
    );
  }
}

class _SideItem extends StatefulWidget {
  const _SideItem({
    required this.label,
    required this.icon,
    required this.iconFill,
    required this.selected,
    required this.onTap,
    this.small = false,
  });

  final String label;
  final IconData icon;
  final IconData iconFill;
  final bool selected;
  final bool small;
  final VoidCallback onTap;

  @override
  State<_SideItem> createState() => _SideItemState();
}

class _SideItemState extends State<_SideItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final on = widget.selected;
    final h = widget.small ? 40.0 : 46.0;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Semantics(
        button: true,
        selected: on,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            height: h,
            padding: const EdgeInsetsDirectional.only(start: 14, end: 10),
            decoration: BoxDecoration(
              color: on ? gc.bgRaised2 : (_hover ? gc.bgRaised2.withValues(alpha: 0.5) : Colors.transparent),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              Icon(on ? widget.iconFill : widget.icon,
                  size: widget.small ? 17 : 19, color: on ? gc.text : gc.textSecondary),
              const SizedBox(width: 13),
              Expanded(
                child: Text(widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(widget.small ? 13.5 : 14.5,
                        weight: on ? FontWeight.w800 : FontWeight.w600, color: on ? gc.text : gc.textSecondary)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ServerStatus extends StatelessWidget {
  const _ServerStatus();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return ListenableBuilder(
      listenable: ServerLink.instance,
      builder: (context, _) {
        final link = ServerLink.instance;
        final ok = !link.available || link.online;
        final text = !link.available ? t.webServerLocal : (link.online ? t.webServerSaved : t.webServerOffline);
        return Padding(
          padding: const EdgeInsetsDirectional.only(start: 14, end: 8),
          child: Row(children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: ok ? gc.sage : gc.warn, shape: BoxShape.circle),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textTertiary)),
            ),
          ]),
        );
      },
    );
  }
}

class _DesktopPage extends StatelessWidget {
  const _DesktopPage({required this.route, required this.child});

  final String route;
  final Widget child;

  static const _flow = {'home', 'progress', 'settings', 'nutrition', 'preferences', 'routines', 'exercises', 'history', 'workout', 'exercise-detail', 'recovery'};

  @override
  Widget build(BuildContext context) {
    if (!DesktopScope.of(context)) return child;
    final max = _flow.contains(route) ? DesktopScope.flowWidth : DesktopScope.readingWidth;
    return LayoutBuilder(builder: (context, box) {
      final inset = route == 'history' ? 24.0 : 0.0;
      final width = (box.maxWidth - inset * 2) < max ? box.maxWidth - inset * 2 : max;
      final media = MediaQuery.of(context);
      return Center(
        child: SizedBox(
          width: width,
          height: box.maxHeight,
          child: MediaQuery(
            data: media.copyWith(size: Size(width, media.size.height)),
            child: child,
          ),
        ),
      );
    });
  }
}
