import 'package:flutter/material.dart';

import '../state/fit_state.dart';

enum Tone {
  green(0xFF3DDC84, 0xFF1FA35C),
  orange(0xFFFF763B, 0xFFE2571E),
  yellow(0xFFFFD24A, 0xFFDB9400),
  gold(0xFFFFB938, 0xFFC97F00),
  blue(0xFF61C7FF, 0xFF1F86C4),
  pink(0xFFFF5A6E, 0xFFD93A50),
  rose(0xFFFF8FA8, 0xFFD8517A),
  peach(0xFFFF9E6B, 0xFFD25F26);

  const Tone(this._bright, this._deep);

  final int _bright;
  final int _deep;

  Color get color => Color(fit.dark ? _bright : _deep);
}

Color get goodInk => Color(fit.dark ? 0xFF3DDC84 : 0xFF14804A);

const _healingBright = [
  (0.0, Color(0xFFFF4B4B)),
  (0.35, Color(0xFFFF7A3D)),
  (0.65, Color(0xFFFFB938)),
  (1.0, Color(0xFFFFE04A)),
];

const _healingDeep = [
  (0.0, Color(0xFFD63A3A)),
  (0.35, Color(0xFFE2571E)),
  (0.65, Color(0xFFDB8A00)),
  (1.0, Color(0xFFD6A800)),
];

Color restColor(double done) {
  final stops = fit.dark ? _healingBright : _healingDeep;
  final v = done.clamp(0.0, 1.0);
  for (var i = 1; i < stops.length; i++) {
    final (from, a) = stops[i - 1];
    final (to, b) = stops[i];
    if (v <= to) return Color.lerp(a, b, (v - from) / (to - from))!;
  }
  return stops.last.$2;
}

Color get readyMuscle => Color(fit.dark ? 0xFF2FA866 : 0xFF43B377);
