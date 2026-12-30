import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

mixin PasteBack<T extends StatefulWidget> on State<T> {
  AppLifecycleListener? _life;
  bool _asked = false;

  bool isAnswer(String text);

  void onAnswer(String text);

  void askedAi() {
    _asked = true;
    if (!kIsWeb) _life ??= AppLifecycleListener(onResume: () => unawaited(_look()));
  }

  void answered() => _asked = false;

  Future<void> _look() async {
    for (final wait in const [350, 900]) {
      await Future<void>.delayed(Duration(milliseconds: wait));
      if (!mounted || !_asked) return;
      String text;
      try {
        text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
      } catch (_) {
        return;
      }
      if (!mounted || !_asked) return;
      if (!isAnswer(text)) continue;
      _asked = false;
      onAnswer(text);
      return;
    }
  }

  @override
  void dispose() {
    _life?.dispose();
    super.dispose();
  }
}
