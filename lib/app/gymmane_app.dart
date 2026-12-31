import 'dart:async';

import 'package:flutter/cupertino.dart' show DefaultCupertinoLocalizations;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsBinding;

import '../l10n/l10n.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/keyboard_guard.dart';
import 'app_shell.dart';
import 'desktop.dart';

class GymManeApp extends StatefulWidget {
  const GymManeApp({super.key});

  static const maxTextScale = 1.15;

  @override
  State<GymManeApp> createState() => _GymManeAppState();
}

class _GymManeAppState extends State<GymManeApp> {
  var _look = (fit.themeMode, fit.themePref == 'amoled', fit.textSize, fit.calmMotion);
  var _route = fit.route;
  final _pause = _TapPause();

  @override
  void initState() {
    super.initState();
    fit.addListener(_watch);
  }

  @override
  void dispose() {
    fit.removeListener(_watch);
    _pause.dispose();
    super.dispose();
  }

  void _watch() {
    final look = (fit.themeMode, fit.themePref == 'amoled', fit.textSize, fit.calmMotion);
    if (look != _look) setState(() => _look = look);
    if (fit.route != _route) {
      _route = fit.route;
      _pause.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        title: 'GymMane',
        debugShowCheckedModeBanner: false,
        scrollBehavior: kIsWeb ? const _WebScroll() : null,
        theme: AppTheme.light,
        darkTheme: _look.$2 ? AppTheme.amoled : AppTheme.dark,
        themeMode: _look.$1,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
          DefaultCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          final media = MediaQuery.of(context);
          final system = media.textScaler.clamp(maxScaleFactor: GymManeApp.maxTextScale).scale(100) / 100;
          return MediaQuery(
            data: media.copyWith(
              textScaler: TextScaler.linear(system * fit.textFactor),
              disableAnimations: media.disableAnimations || fit.calmMotion,
            ),
            child: ValueListenableBuilder(
              valueListenable: _pause.on,
              builder: (_, on, child) => AbsorbPointer(absorbing: on, child: child),
              child: kIsWeb ? _WebFrame(child: child!) : KeyboardGuard(child: _ButtonNavScrim(child: child!)),
            ),
          );
        },
        navigatorObservers: [_pause],
        onGenerateRoute: (_) => null,
        onGenerateInitialRoutes: (_) => [_ShellRoute()],
    );
  }
}

class _TapPause extends NavigatorObserver {
  final on = ValueNotifier(false);
  Timer? _end;

  void start() {
    if (!SemanticsBinding.instance.disableAnimations) return;
    on.value = true;
    _end?.cancel();
    _end = Timer(const Duration(milliseconds: 266), () => on.value = false);
  }

  void dispose() {
    _end?.cancel();
    on.dispose();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) start();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => start();
}

class _ShellRoute extends MaterialPageRoute<void> {
  _ShellRoute() : super(settings: const RouteSettings(name: '/'), builder: (_) => const AppShell());

  @override
  bool didPop(void result) => settings.name != '/' && super.didPop(result);
}

class _ButtonNavScrim extends StatelessWidget {
  const _ButtonNavScrim({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bar = MediaQuery.viewPaddingOf(context).bottom;
    final buttons = MediaQuery.systemGestureInsetsOf(context).left == 0;
    return Stack(
      children: [
        child,
        if (buttons && bar > 0)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: bar,
            child: IgnorePointer(child: ColoredBox(color: context.gc.bg)),
          ),
      ],
    );
  }
}

class _WebScroll extends MaterialScrollBehavior {
  const _WebScroll();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class _WebFrame extends StatelessWidget {
  const _WebFrame({required this.child});

  final Widget child;

  static const _column = 640.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    if (size.width <= _column + 40 || DesktopScope.wideFor(size.width)) return child;
    return ColoredBox(
      color: context.gc.bg,
      child: Center(
        child: SizedBox(
          width: _column,
          child: MediaQuery(
            data: media.copyWith(size: Size(_column, size.height)),
            child: child,
          ),
        ),
      ),
    );
  }
}
