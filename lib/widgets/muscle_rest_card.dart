import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../catalog/exercise_catalog.dart' show kBodyZones;
import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../models/recovery.dart' show clockOf;
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'body_map.dart';
import 'glass.dart';
import 'guide_kit.dart' show levelName;
import 'line_tile.dart';
import 'tones.dart';
import 'ui_kit.dart';

String muscleNames(List<String> ids) {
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
  if (out.length > 4) return t.muscleCount(ids.length);
  return [for (final (i, n) in out.indexed) i == 0 ? n : n.toLowerCase()].join(', ');
}

String restWhen(DateTime at, DateTime now, {bool inside = false}) {
  final late = at.hour < 5;
  final day = shiftDays(dayOf(at), late ? -1 : 0);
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

class MuscleRestCard extends StatelessWidget {
  const MuscleRestCard({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final now = DateTime.now();
    final rows = fit.restRows(now: now);
    final tints = <String, Color>{
      for (final row in rows)
        for (final id in row.muscles)
          id: row.rest == null ? readyMuscle : restColor(row.rest!.done(now)),
    };
    void open(RestRow row) {
      HapticFeedback.selectionClick();
      showMuscleRest(context, row);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 8),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 312),
            child: BodyTintMap(
              tints: tints,
              onTap: (id) => open(rows.firstWhere((r) => r.muscles.contains(id))),
            ),
          ),
        ),
        const SizedBox(height: 10),
        for (final row in rows) _RestTile(row: row, now: now, onTap: () => open(row)),
      ]),
    );
  }
}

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
                    child: Text(t.muscle(id),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text)),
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
        RestWhy.base => Tone.blue.color,
        RestWhy.work => Tone.orange.color,
        RestWhy.legs => Tone.peach.color,
        RestWhy.sleep => Tone.yellow.color,
        RestWhy.food => Tone.rose.color,
      };

  Widget _line(RestWhy why, IconData icon, String label, MuscleRest rest) {
    final hours = rest.parts[why] ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: LineTile(
        icon: icon,
        color: _color(why),
        label: label,
        value: hours == 0 ? null : why == RestWhy.base ? t.restHours(hours) : t.restMore(hours),
        trailing: hours > 0
            ? null
            : Icon(PhosphorIconsFill.checkCircle, size: 25, color: Tone.green.color, semanticLabel: t.restNoExtra),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final now = DateTime.now();
    final rest = row.rest!;
    final done = rest.done(now);
    final helped = row.helped;
    final total = rest.parts.values.fold(0, (a, b) => a + b);
    return AppSheet(children: [
      const SizedBox(height: 2),
      Row(children: [
        _RestFigure(muscles: row.muscles, done: done, color: restColor(done), size: 78),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(muscleNames(row.muscles),
                maxLines: 2,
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
      _line(RestWhy.base, PhosphorIconsFill.timer, t.restBasic, rest),
      _line(
        RestWhy.work,
        PhosphorIconsFill.barbell,
        rest.effort != null
            ? t.restWorkout(levelName(rest.effort!))
            : helped == null
                ? t.restHelped
                : t.restHelpedMuscle(t.muscle(helped).toLowerCase()),
        rest,
      ),
      if (rest.parts.containsKey(RestWhy.legs))
        _line(RestWhy.legs, PhosphorIconsFill.sneakerMove, t.restLegs, rest),
      if (rest.night case final minutes?)
        _line(RestWhy.sleep, PhosphorIconsFill.moon, t.restSlept(clockOf(minutes)), rest),
      if (rest.protein case final grams?)
        _line(RestWhy.food, PhosphorIconsFill.egg, t.restProtein(grams.round()), rest),
      if (total > rest.hours)
        LineTile(
          icon: PhosphorIconsFill.flagCheckered,
          color: Tone.green.color,
          label: t.restMost,
          value: t.restHours(rest.hours),
        ),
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
        Text(_stamp(rest.start), style: label),
        Text(_stamp(rest.ready), style: label),
      ]),
    ]);
  }
}
