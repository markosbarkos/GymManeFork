import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../models/recovery.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'line_tile.dart';
import 'look_kit.dart';
import 'tones.dart';
import 'ui_kit.dart';

IconData recoveryIcon(String kind) => switch (kind) {
      'sauna' => PhosphorIconsBold.thermometerHot,
      'cold' => PhosphorIconsBold.snowflake,
      'contrast' => PhosphorIconsBold.circleHalf,
      _ => PhosphorIconsBold.wind,
    };

class RecoveryIcon extends StatelessWidget {
  const RecoveryIcon(this.kind, {super.key});

  final String kind;

  @override
  Widget build(BuildContext context) {
    final place = PlaceTheme.of(context) ?? Place.train;
    return IconSquare(recoveryIcon(kind), color: place == Place.train ? Tone.green.color : place.tone);
  }
}

class RecoveryHead extends StatelessWidget {
  const RecoveryHead(this.kind, {super.key});

  final String kind;

  @override
  Widget build(BuildContext context) => Row(children: [
        RecoveryIcon(kind),
        const SizedBox(width: 13),
        Expanded(
          child: FitText(recoveryKindName(kind),
              style: AppTheme.f(22, weight: FontWeight.w800, color: context.gc.text, height: 1.2)),
        ),
      ]);
}

double evenSize(BuildContext context, Iterable<String> texts, double size, double room,
    {FontWeight weight = FontWeight.w800}) {
  final scaler = MediaQuery.textScalerOf(context);
  final style = DefaultTextStyle.of(context).style.merge(AppTheme.f(size, weight: weight));
  final widest = texts.fold(0.0, (w, text) => math.max(w, measured(text, style, scaler: scaler).width));
  return widest <= room ? size : size * room / widest * 0.98;
}
