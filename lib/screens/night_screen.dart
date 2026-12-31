import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../models/sleep_night.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/health_cards.dart' show healthWhen;
import '../widgets/sleep_graph.dart';
import '../widgets/svg_icon.dart';
import '../widgets/ui_kit.dart';

Future<void> openNight(BuildContext context, DateTime day) {
  HapticFeedback.selectionClick();
  return Navigator.of(context, rootNavigator: true).push(StillPageRoute<void>(
    transitionDuration: const Duration(milliseconds: 200),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (_, _, _) => NightScreen(day: day),
    transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
  ));
}

class NightScreen extends StatefulWidget {
  const NightScreen({super.key, required this.day});

  final DateTime day;

  @override
  State<NightScreen> createState() => _NightScreenState();
}

class _NightScreenState extends State<NightScreen> {
  static const _turn = Duration(milliseconds: 700);

  Timer? _wait;
  bool? _upright;
  bool _settled = false;
  bool _leaving = false;
  bool _gone = false;

  bool get _tall => MediaQuery.orientationOf(context) == Orientation.portrait;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    _wait = Timer(_turn, () => setState(() => _settled = true));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _upright ??= _tall;
    if (_leaving && _tall) _close();
  }

  @override
  void dispose() {
    _wait?.cancel();
    SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  void _leave() {
    if (_leaving) return;
    setState(() => _leaving = true);
    if (_tall || _upright != true) {
      _close();
      return;
    }
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    _wait?.cancel();
    _wait = Timer(_turn, _close);
  }

  void _close() {
    if (_gone) return;
    _gone = true;
    _wait?.cancel();
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      })
      ..ensureVisualUpdate();
  }

  Widget _lead(GymColors gc, SleepNight night) => Row(mainAxisSize: MainAxisSize.min, spacing: 14, children: [
        RoundBtn(icon: Ic.chevronLeft, onTap: _leave),
        SizedBox(
          width: 140,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Ltr(
                child: Text.rich(TextSpan(children: [
                  TextSpan(
                      text: sleepTime(nightMinutes(night) ?? night.totalMinutes),
                      style: AppTheme.f(26, weight: FontWeight.w800, color: gc.text, height: 1.1)),
                  TextSpan(
                      text: ' ${t.unitHours}',
                      style: AppTheme.f(13, weight: FontWeight.w600, color: gc.textSecondary)),
                ])),
              ),
            ),
            FitText(
              fit.nightStages.isEmpty
                  ? '${t.healthSleep} · ${healthWhen(widget.day)}'
                  : '${nightStageNames()} · ${night.shareIn(fit.nightStages)}%',
              style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary),
            ),
          ]),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (done, _) {
        if (!done) _leave();
      },
      child: Material(
        color: gc.bgRaised,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: !_leaving && (_settled || !_tall) ? 1 : 0,
          child: SafeArea(
            minimum: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: ListenableBuilder(
              listenable: fit,
              builder: (context, _) {
                final night = fit.nightOn(widget.day);
                if (night == null) return const SizedBox.expand();
                final graph = SleepGraph(night: night, back: gc.bgRaised, full: true);
                return LayoutBuilder(
                  builder: (context, box) => box.maxWidth >= 560
                      ? Column(children: [
                          Row(children: [
                            _lead(gc, night),
                            const SizedBox(width: 20),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerEnd,
                                child: NightPicks(night: night, inOne: true),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 4),
                          Expanded(child: graph),
                        ])
                      : Column(children: [
                          Align(alignment: AlignmentDirectional.centerStart, child: _lead(gc, night)),
                          Flexible(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(maxHeight: box.maxWidth * 1.15),
                              child: graph,
                            ),
                          ),
                          const SizedBox(height: 18),
                          NightPicks(night: night),
                        ]),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
