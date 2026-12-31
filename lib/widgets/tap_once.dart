import 'dart:async';

import 'package:flutter/widgets.dart';

mixin TapOnce<T extends StatefulWidget> on State<T> {
  static const _pause = Duration(milliseconds: 400);

  Timer? _tapped;

  void holdTaps() {
    _tapped?.cancel();
    _tapped = Timer(_pause, () {});
  }

  void once(VoidCallback act) {
    if (_tapped?.isActive ?? false) return;
    holdTaps();
    act();
  }

  @override
  void dispose() {
    _tapped?.cancel();
    super.dispose();
  }
}

class OnceArea extends StatefulWidget {
  const OnceArea({super.key, required this.child});

  final Widget child;

  static void tap(BuildContext context, VoidCallback act) =>
      context.findAncestorStateOfType<_OnceAreaState>()!.once(act);

  @override
  State<OnceArea> createState() => _OnceAreaState();
}

class _OnceAreaState extends State<OnceArea> with TapOnce {
  @override
  Widget build(BuildContext context) => widget.child;
}
