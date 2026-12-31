import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'dialogs.dart';
import 'glass.dart';
import 'liquid_notch.dart';
import 'look_kit.dart';
import 'ui_kit.dart';

class BarGlass extends StatelessWidget {
  const BarGlass({super.key});

  static const height = 78.0;

  @override
  Widget build(BuildContext context) => DecoratedBox(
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
      );
}

class BarSwitch extends StatelessWidget {
  const BarSwitch({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final calm = MediaQuery.disableAnimationsOf(context), now = child.key;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      layoutBuilder: (current, before) => Stack(fit: StackFit.expand, children: [...before, ?current]),
      transitionBuilder: (child, a) {
        final coming = child.key == now;
        final page = ExcludeSemantics(
          excluding: !coming,
          child: SecondTap(anywhere: true, stops: () => !a.isCompleted, child: child),
        );
        if (calm) return Visibility(visible: coming, child: page);
        return FadeTransition(
          opacity: a.drive(CurveTween(curve: Interval(coming ? 0.3 : 0.6, 1, curve: Curves.easeOut))),
          child: SlideTransition(
            position: a.drive(Tween(begin: Offset(0, coming ? 0.22 : -0.12), end: Offset.zero)
                .chain(CurveTween(curve: Curves.easeOutCubic))),
            child: page,
          ),
        );
      },
      child: child,
    );
  }
}

class PickBar extends StatefulWidget {
  const PickBar({super.key});

  @override
  State<PickBar> createState() => _PickBarState();
}

class _PickBarState extends State<PickBar> {
  static const _key = 54.0;

  Widget? _last;

  Future<void> _save(BuildContext context) async {
    final accent = context.gc.sage;
    final name = await askText(context, title: t.routineName, initial: fit.chosenName);
    if (name == null || !fit.choosing) return;
    final id = fit.saveChosen(name);
    if (id.isEmpty || !context.mounted) return;
    showNotchToast(context, name, subtitle: t.savedAsRoutine, icon: PhosphorIconsFill.listChecks, accent: accent);
  }

  Widget _press(double order, String label, VoidCallback onTap, Widget child) {
    void press() {
      HapticFeedback.mediumImpact();
      onTap();
    }

    return Semantics(
      container: true,
      button: true,
      sortKey: OrdinalSortKey(order),
      label: label,
      excludeSemantics: true,
      onTap: press,
      child: Pressable(scale: 0.92, onTap: press, child: child),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: fit,
        builder: (context, _) => fit.choosing ? _last = _row(context) : _last ?? _row(context),
      );

  Widget _row(BuildContext context) {
    final gc = context.gc;
    final slim = MediaQuery.sizeOf(context).width < 350;
    final open = fit.sessionOpen, add = open && fit.sessionPicks.any((id) => !fit.inSession(id));
    final save = titleCase(t.save);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 24, end: 9),
      child: Row(children: [
        Expanded(
          child: Semantics(
            container: true,
            liveRegion: true,
            sortKey: const OrdinalSortKey(0),
            child: FitText(t.itemsPicked(fit.sessionPicks.length),
                style: AppTheme.f(16.5, weight: FontWeight.w800, color: gc.text)
                    .copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ),
        const SizedBox(width: 8),
        _press(
          1,
          save,
          () => _save(context),
          Container(
            height: _key,
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: slim ? 14 : 18),
            decoration: BoxDecoration(color: softFill(gc), borderRadius: BorderRadius.circular(_key / 2)),
            child: Text(save, maxLines: 1, style: AppTheme.f(16, weight: FontWeight.w800, color: gc.text)),
          ),
        ),
        const SizedBox(width: 8),
        _press(
          2,
          add ? t.startAdd : (open ? t.resumeWorkout : t.startNow),
          fit.playChosen,
          Container(
            width: slim ? 62 : 76,
            height: _key,
            decoration: BoxDecoration(color: gc.ember, borderRadius: BorderRadius.circular(_key / 2)),
            child: Icon(add ? PhosphorIconsBold.plus : PhosphorIconsFill.play, size: 24, color: gc.onEmber),
          ),
        ),
        const SizedBox(width: 2),
        _press(
          3,
          t.cancel,
          fit.stopChoosing,
          SizedBox.square(dimension: 48, child: Icon(PhosphorIconsBold.x, size: 20, color: gc.text)),
        ),
      ]),
    );
  }
}
