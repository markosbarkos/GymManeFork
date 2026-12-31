import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../catalog/exercise_catalog.dart' show kBodyZones;
import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../models/recovery.dart' show clockOf;
import '../services/health_metrics.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'body_map.dart';
import 'glass.dart';
import 'guide_kit.dart' show levelName;
import 'health_cards.dart' show healthNumber;
import 'line_tile.dart';
import 'look_kit.dart';
import 'tones.dart';
import 'ui_kit.dart';

String muscleNames(List<String> ids, {int? first}) {
  final left = {...ids};
  final out = <String>[];
  for (final m in kMuscles) {
    if (!left.contains(m.id)) continue;
    final family =
        kBodyZones.entries.where((z) => z.value.contains(m.id) && left.containsAll(z.value)).firstOrNull;
    if (family == null) {
      left.remove(m.id);
      out.add(t.muscle(m.id));
    } else {
      left.removeAll(family.value);
      out.add(t.muscleGroupName(family.key));
    }
  }
  if (ids.length == kMuscles.length) return t.muscleGoalsAll;
  if (first == null && out.length > 4) return t.muscleCount(ids.length);
  final more = first == null ? 0 : out.length - first;
  final names = [for (final (i, n) in out.take(first ?? 4).indexed) i == 0 ? n : n.toLowerCase()].join(', ');
  return more > 0 ? '$names +$more' : names;
}

String restWhen(DateTime at, DateTime now, {bool inside = false}) {
  final late = at.hour < 5;
  final day = shiftDays(at, late ? -1 : 0);
  final days = daysBetween(dayOf(now), day);
  final night = late || at.hour >= 21;
  final part = night
      ? t.dayNight
      : at.hour < 12
          ? t.dayMorning
          : at.hour < 17
              ? t.dayAfternoon
              : t.dayEvening;
  if (days > 1) return t.restOnDay(t.weekday(day.weekday), part);
  final when = days == 1 ? t.restTomorrow(part) : (night ? t.restTonight : t.restToday(part));
  return inside ? when.toLowerCase() : when;
}

String _stamp(DateTime at) => '${t.weekdayShort(at.weekday)} ${t.clockTime(at)}';

Rect _viewOf(List<String> muscles) {
  final first = muscles.first;
  if (kLegMuscles.contains(first)) {
    return Rect.fromLTWH(muscles.contains('quads') ? -14 : 282, 178, 258, 258);
  }
  const behind = {'back', 'trapezius', 'triceps', 'glutes', 'lowerback'};
  return Rect.fromLTWH(muscles.every(behind.contains) ? 282 : -14, 2, 258, 258);
}

class _RestFigure extends StatelessWidget {
  const _RestFigure({required this.muscles, required this.done, required this.color, this.size = 60});

  final List<String> muscles;
  final double done;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RestRing(done, color, gc.bgRaised2, size * 0.075),
        child: Padding(
          padding: EdgeInsets.all(size * 0.117),
          child: ClipOval(
            child: CustomPaint(
              painter: BodyPainter(
                gc: gc,
                token: 'w${muscles.join(',')}$color',
                crop: _viewOf(muscles),
                color: (id) => muscles.contains(id) ? color : idleMuscle(gc),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RestRing extends CustomPainter {
  _RestRing(this.done, this.color, this.track, this.stroke);

  final double done;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawOval(rect, paint);
    canvas.drawArc(rect, -math.pi / 2, math.max(0.02, done) * 2 * math.pi, false, paint..color = color);
  }

  @override
  bool shouldRepaint(_RestRing old) =>
      old.done != done || old.color != color || old.track != track || old.stroke != stroke;
}

Map<String, Color> restTints() {
  final now = DateTime.now();
  return {
    for (final row in fit.restRows(now: now))
      for (final id in row.muscles) id: row.rest == null ? readyMuscle : restColor(row.rest!.done(now)),
  };
}

Future<void> showRestList(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final now = DateTime.now();
        return AppSheet(children: [
          SheetTitle(t.muscles),
          const SizedBox(height: 10),
          for (final row in fit.restRows(now: now))
            _RestTile(
              row: row,
              now: now,
              onTap: () {
                HapticFeedback.selectionClick();
                showMuscleRest(sheet, row);
              },
            ),
        ]);
      },
    );

class _RestTile extends StatelessWidget {
  const _RestTile({required this.row, required this.now, required this.onTap});

  final RestRow row;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final rest = row.rest;
    return Semantics(
      button: true,
      child: Pressable(
        scale: 0.97,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(2, 7, 6, 7),
          child: Row(children: [
            _RestFigure(
              muscles: row.muscles,
              done: rest?.done(now) ?? 1,
              color: rest == null ? Tone.green.color : restColor(rest.done(now)),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(muscleNames(row.muscles),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(16, weight: FontWeight.w700, color: gc.text, height: 1.25)),
                const SizedBox(height: 2),
                Text(rest == null ? t.restReadyNow : restWhen(rest.ready, now),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(14.5, weight: FontWeight.w700, color: rest == null ? goodInk : softInk(gc))),
              ]),
            ),
            const SizedBox(width: 10),
            Icon(PhosphorIconsBold.caretRight, size: 14, color: gc.textTertiary),
          ]),
        ),
      ),
    );
  }
}

Future<void> showMuscleRest(BuildContext context, RestRow row) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => row.rest == null ? _ReadySheet(row.muscles) : _RestSheet(row),
    );

class _ReadySheet extends StatelessWidget {
  const _ReadySheet(this.muscles);

  final List<String> muscles;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final days = fit.daysSinceTrained();
    int age(String id) => days[id] ?? 1 << 20;
    final rows = [...muscles]..sort((a, b) => age(b).compareTo(age(a)));
    return AppSheet(children: [
      SheetTitle(t.restReadyNow),
      const SizedBox(height: 16),
      for (final id in rows)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Semantics(
            button: true,
            child: Pressable(
              scale: 0.97,
              onTap: () {
                Navigator.of(context).pop();
                fit.browseMuscle(id);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  _RestFigure(muscles: [id], done: 1, color: Tone.green.color, size: 48),
                  const SizedBox(width: 13),
                  Expanded(
                    child: FitText(t.muscle(id), style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text)),
                  ),
                  const SizedBox(width: 10),
                  Text(days[id] == null ? t.neverTrained : t.trainedAgo(days[id]!),
                      style: AppTheme.f(14, weight: FontWeight.w700, color: softInk(gc))),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }
}

class _RestSheet extends StatelessWidget {
  const _RestSheet(this.row);

  final RestRow row;

  static Color _color(RestWhy why) => switch (why) {
        RestWhy.base => Tone.green.color,
        RestWhy.work => Tone.orange.color,
        RestWhy.long => Tone.gold.color,
        RestWhy.legs => Tone.peach.color,
        RestWhy.heart => Place.heart.tone,
        RestWhy.age || RestWhy.bmi => Tone.rose.color,
        RestWhy.sleep => Tone.yellow.color,
        RestWhy.food => Tone.peach.color,
        RestWhy.oxygen || RestWhy.stress => Tone.blue.color,
      };

  static IconData _icon(RestWhy why) => switch (why) {
        RestWhy.base => PhosphorIconsFill.timer,
        RestWhy.work => PhosphorIconsFill.barbell,
        RestWhy.long => PhosphorIconsFill.stack,
        RestWhy.legs => PhosphorIconsFill.sneakerMove,
        RestWhy.heart => PhosphorIconsFill.heartbeat,
        RestWhy.age => PhosphorIconsFill.cake,
        RestWhy.bmi => PhosphorIconsFill.scales,
        RestWhy.sleep => PhosphorIconsFill.moon,
        RestWhy.food => PhosphorIconsFill.egg,
        RestWhy.oxygen => PhosphorIconsFill.drop,
        RestWhy.stress => PhosphorIconsFill.smileyNervous,
      };

  static String _name(RestWhy why, MuscleRest rest) => switch (why) {
        RestWhy.base => t.restBasic,
        RestWhy.work => t.restWorkout(levelName(rest.effort ?? 0)),
        RestWhy.long => rest.cardio ? t.recipeMinutes(rest.minutes) : t.setCount(rest.sets),
        RestWhy.legs => t.restLegs,
        RestWhy.heart => t.restHeart(rest.heart!),
        RestWhy.age => t.restAge(fit.profile.age),
        RestWhy.bmi => t.restBmi(fmt((fit.bodyMass * 10).round() / 10)),
        RestWhy.sleep => rest.parts.containsKey(why) && rest.night! >= sleepNeed(fit.profile.age)
            ? t.restAwake(rest.awake!)
            : t.restSlept(clockOf(rest.night!)),
        RestWhy.food => t.restProtein(rest.protein!.round()),
        RestWhy.oxygen => t.restOxygen(rest.oxygen!.round()),
        RestWhy.stress => t.restStress(healthNumber(HealthMetric.stress, rest.stress!)),
      };

  static String _unknown(RestWhy why) => switch (why) {
        RestWhy.heart => t.healthHeartRate,
        RestWhy.sleep => t.healthSleep,
        RestWhy.oxygen => t.healthSpo2,
        RestWhy.stress => t.healthStress,
        _ => t.foodTab,
      }
          .toLowerCase();

  Widget _line(RestWhy why, MuscleRest rest) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: LineTile(
          icon: _icon(why),
          color: _color(why),
          label: _name(why, rest),
          value: why == RestWhy.base ? t.restHours(rest.parts[why]!) : t.restMore(rest.parts[why]!),
        ),
      );

  Widget _fine(GymColors gc, RestWhy why, MuscleRest rest) => Container(
        padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 13, 7),
        decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(100)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(PhosphorIconsFill.checkCircle, size: 17, color: goodInk, semanticLabel: t.restNoExtra),
          const SizedBox(width: 6),
          Flexible(
            child: Text(_name(why, rest), style: AppTheme.f(13.5, weight: FontWeight.w700, color: softInk(gc))),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final now = DateTime.now();
    final rest = row.rest!;
    final done = rest.done(now);
    final helped = row.helped;
    final total = rest.parts.values.fold(0, (a, b) => a + b);
    final fine = [
      if (rest.heart != null) RestWhy.heart,
      if (rest.night != null) RestWhy.sleep,
      if (rest.oxygen != null) RestWhy.oxygen,
      if (rest.stress != null) RestWhy.stress,
      if (rest.protein != null) RestWhy.food,
    ].where((w) => !rest.parts.containsKey(w)).toList();
    final unknown = fit.restUnknown(rest, now: now);
    return AppSheet(children: [
      const SizedBox(height: 2),
      Row(children: [
        _RestFigure(muscles: row.muscles, done: done, color: restColor(done), size: 78),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(muscleNames(row.muscles),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(22, weight: FontWeight.w800, color: gc.text, height: 1.2)),
            const SizedBox(height: 3),
            Text(t.restReadyAt(restWhen(rest.ready, now, inside: true)),
                style: AppTheme.f(16.5, weight: FontWeight.w800, color: softInk(gc), height: 1.3)),
          ]),
        ),
      ]),
      const SizedBox(height: 16),
      _RestLine(rest: rest, done: done, color: _color),
      const SizedBox(height: 16),
      if (rest.effort == null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(helped == null ? t.restHelped : t.restHelpedMuscle(t.muscle(helped).toLowerCase()),
              style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text)),
        ),
      for (final why in rest.parts.keys) _line(why, rest),
      if (total > rest.hours)
        LineTile(
          icon: PhosphorIconsFill.flagCheckered,
          color: Tone.green.color,
          label: t.restMost,
          value: t.restHours(rest.hours),
        ),
      if (fine.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(spacing: 7, runSpacing: 7, children: [for (final why in fine) _fine(gc, why, rest)]),
      ],
      if (unknown.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(t.restUnknown(unknown.map(_unknown).join(', ')),
            style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.textSecondary, height: 1.4)),
      ],
    ]);
  }
}

class _RestLine extends StatelessWidget {
  const _RestLine({required this.rest, required this.done, required this.color});

  final MuscleRest rest;
  final double done;
  final Color Function(RestWhy) color;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    var left = rest.hours;
    final bars = <(RestWhy, int)>[];
    for (final e in rest.parts.entries) {
      final hours = math.min(left, e.value);
      if (hours <= 0) break;
      bars.add((e.key, hours));
      left -= hours;
    }
    final label = AppTheme.f(13.5, weight: FontWeight.w700, color: gc.textSecondary);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ExcludeSemantics(
        child: LayoutBuilder(builder: (context, box) {
          final x = (box.maxWidth * done).clamp(9.0, box.maxWidth - 9);
          return Ltr(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Align(
                alignment: Alignment(box.maxWidth <= 0 ? 0 : x / box.maxWidth * 2 - 1, 0),
                child: Text(t.restNow, style: AppTheme.f(13, weight: FontWeight.w800, color: gc.text)),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 18,
                child: Stack(children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 3,
                    height: 12,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Row(children: [
                        for (final (i, (why, hours)) in bars.indexed) ...[
                          if (i > 0) const SizedBox(width: 2),
                          Expanded(flex: hours, child: ColoredBox(color: color(why), child: const SizedBox.expand())),
                        ],
                      ]),
                    ),
                  ),
                  Positioned(
                    left: x - 9,
                    top: 0,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: gc.text,
                        shape: BoxShape.circle,
                        border: Border.all(color: gc.bgRaised, width: 4),
                      ),
                    ),
                  ),
                ]),
              ),
            ]),
          );
        }),
      ),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Flexible(child: FitText(_stamp(rest.start), style: label)),
        const SizedBox(width: 12),
        Flexible(child: FitText(_stamp(rest.ready), style: label)),
      ]),
    ]);
  }
}
