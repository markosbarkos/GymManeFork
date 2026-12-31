import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/band_sheet.dart';
import '../widgets/glass.dart';
import '../widgets/keyboard_guard.dart';
import '../widgets/look_kit.dart';
import '../widgets/ui_kit.dart';
import 'setup_panes.dart';

bool Function()? setupBack;

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.onClose});

  final VoidCallback? onClose;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static final _total = Setup.values.length;

  var _pane = GlobalKey<SetupPaneState>();
  late final int _first = widget.onClose == null ? 0 : 1;
  late int _at = _first;
  bool _back = false;

  bool get _over => _at > _total;

  @override
  void initState() {
    super.initState();
    if (widget.onClose != null) setupBack = _leave;
  }

  @override
  void dispose() {
    if (setupBack == _leave) setupBack = null;
    super.dispose();
  }

  void _go(int to) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _back = to < _at;
      _at = to;
      _pane = GlobalKey();
    });
  }

  void _start() {
    fit.useImperial();
    _go(1);
  }

  void _next() {
    if (!setupDone(Setup.values[_at - 1])) {
      _pane.currentState?.nudge();
      return;
    }
    _go(_at + 1);
  }

  bool _leave() {
    if (_over) return true;
    if (_at <= _first) return false;
    _go(_at - 1);
    return true;
  }

  void _finish() {
    fit.finishSetup();
    widget.onClose?.call();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final typing = KeyboardSpace.of(context) > 60;
    final page = SetupSteps(
      at: _at,
      total: _total,
      back: _back,
      onBack: () => _leave() ? null : widget.onClose?.call(),
      child: _at == 0
          ? _welcome(gc)
          : _over
              ? _done(gc)
              : SetupPane(
                  Setup.values[_at - 1],
                  key: _pane,
                  foot: typing
                      ? const SizedBox.shrink()
                      : AnimatedBuilder(animation: fit, builder: (_, _) => _foot()),
                ),
    );
    if (widget.onClose != null) return page;
    return PopScope(
      canPop: _at == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _leave();
      },
      child: Scaffold(
        backgroundColor: gc.bg,
        body: Stack(children: [
          const Positioned.fill(child: RepaintBoundary(child: AppBackground(pattern: 'dots'))),
          page,
        ]),
      ),
    );
  }

  Widget _foot() {
    if (_at == Setup.band.index + 1) return _bandFoot();
    final ready = setupDone(Setup.values[_at - 1]);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: ready ? 1 : 0.38,
      child: Dock([DockKey(icon: PhosphorIconsBold.caretRight, label: titleCase(t.next), main: true, onTap: _next)]),
    );
  }

  Widget _bandFoot() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(children: [
          if (xiaomiWanted) ...[
            BigChoice(t.xiaomiSignIn, main: true, onTap: () async {
              await signInXiaomi(context);
              if (mounted && fit.xiaomiOn && _at == Setup.band.index + 1) _next();
            }),
            const SizedBox(height: 8),
            BigChoice(t.bandLater, onTap: _next),
          ] else
            Dock([DockKey(icon: PhosphorIconsBold.caretRight, label: titleCase(t.next), main: true, onTap: _next)]),
        ]),
      );

  Widget _welcome(GymColors gc) => LookCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CardHead('GymMane', line: t.introSteps(_total)),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Image.asset('assets/img/runner.png',
                    fit: BoxFit.contain, opacity: const AlwaysStoppedAnimation(0.9)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
            child: Text(t.introStart,
                style: AppTheme.f(40, weight: FontWeight.w900, color: gc.text, height: 1.12)),
          ),
          Dock([DockKey(label: t.startShort, main: true, onTap: _start)]),
        ]),
      );

  Widget _done(GymColors gc) => LookCard(
        child: Column(children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  DoneCheck(color: Place.train.tone, size: 190),
                  const SizedBox(height: 28),
                  Text(t.allDone, style: AppTheme.f(40, weight: FontWeight.w900, color: gc.text, height: 1.1)),
                  const SizedBox(height: 6),
                  Text(t.courseReady, style: AppTheme.f(16.5, weight: FontWeight.w800, color: Place.train.ink)),
                ]),
              ),
            ),
          ),
          Dock([DockKey(label: t.letsGo, main: true, onTap: _finish)]),
        ]),
      );
}

class SetupScreen extends StatelessWidget {
  const SetupScreen(this.step, {super.key});

  final Setup step;

  @override
  Widget build(BuildContext context) {
    final typing = KeyboardSpace.of(context) > 60;
    return SetupFrame(
      top: Row(children: [
        TopKey(PhosphorIconsRegular.caretLeft,
            label: MaterialLocalizations.of(context).backButtonTooltip, onTap: fit.popRoute),
      ]),
      child: SetupPane(
        step,
        foot: typing
            ? const SizedBox.shrink()
            : Dock([
                DockKey(icon: PhosphorIconsBold.check, label: titleCase(t.done), main: true, onTap: fit.popRoute),
              ]),
      ),
    );
  }
}

class SetupSteps extends StatelessWidget {
  const SetupSteps({
    super.key,
    required this.at,
    required this.total,
    required this.back,
    required this.onBack,
    required this.child,
    this.trailing,
  });

  final int at;
  final int total;
  final bool back;
  final VoidCallback onBack;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => SetupFrame(
        top: _top(context),
        child: AnimatedSwitcher(
          duration: Duration(milliseconds: fit.calmMotion ? 0 : 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (now, before) => Stack(fit: StackFit.expand, children: [...before, ?now]),
          transitionBuilder: _turn,
          child: KeyedSubtree(key: ValueKey(at), child: child),
        ),
      );

  Widget _turn(Widget child, Animation<double> a) {
    final coming = child.key == ValueKey(at);
    final side = (coming != back ? 1 : -1) * 0.12;
    return SecondTap(
      anywhere: true,
      stops: () => !a.isCompleted,
      child: FadeTransition(
        opacity: a,
        child: SlideTransition(position: Tween(begin: Offset(side, 0), end: Offset.zero).animate(a), child: child),
      ),
    );
  }

  Widget _top(BuildContext context) {
    final step = at > total ? total : at;
    return Row(children: [
      if (at > 0 && at <= total)
        TopKey(PhosphorIconsRegular.caretLeft,
            label: MaterialLocalizations.of(context).backButtonTooltip, onTap: onBack)
      else
        const SizedBox.square(dimension: 46),
      const SizedBox(width: 8),
      Expanded(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(t.introOf(step, total),
              style: AppTheme.f(14, weight: FontWeight.w700, color: context.gc.textSecondary, height: 17 / 14)),
          const SizedBox(height: 7),
          StepBars(step, total),
        ]),
      ),
      const SizedBox(width: 8),
      trailing ?? const SizedBox.square(dimension: 46),
    ]);
  }
}

class SetupFrame extends StatelessWidget {
  const SetupFrame({super.key, required this.top, required this.child});

  final Widget top;
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560, maxHeight: 940),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Column(children: [top, const SizedBox(height: 10), Expanded(child: child)]),
            ),
          ),
        ),
      );
}
