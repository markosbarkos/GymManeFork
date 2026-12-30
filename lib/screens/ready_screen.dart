import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/desktop.dart';
import '../l10n/l10n.dart';
import '../services/health_metrics.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/course_sheets.dart';
import '../widgets/entrance.dart';
import '../widgets/health_cards.dart';
import '../widgets/look_kit.dart';
import '../widgets/muscle_rest_card.dart' show muscleNames;
import '../widgets/ui_kit.dart';
import 'health_screen.dart';

String nightPartName(NightPart p) => switch (p) {
      NightPart.total => t.nightTotal,
      NightPart.deep => t.nightDeep,
      NightPart.light => t.nightLight,
      NightPart.rem => t.nightRem,
      NightPart.resting => t.healthRestingHr,
      NightPart.hrv => t.healthHrv,
      NightPart.stress => t.healthStress,
    };

HealthMetric metricOf(NightPart p) => switch (p) {
      NightPart.resting => HealthMetric.restingHr,
      NightPart.hrv => HealthMetric.hrv,
      NightPart.stress => HealthMetric.stress,
      _ => HealthMetric.sleep,
    };

String _amount(NightPart p, num v) => switch (p) {
      NightPart.resting => '${v.round()} ${t.healthBpm}',
      NightPart.hrv => '${v.round()} ms',
      NightPart.stress => healthNumber(HealthMetric.stress, v.toDouble()),
      _ => hoursText(v.round()),
    };

String nightCompare(NightLine line) {
  final usual = line.usual;
  if (usual == null) return t.readyLearning;
  if (line.now >= usual.low && line.now <= usual.high) return t.inUsual;
  final off = line.now - (usual.low + usual.high) / 2;
  if (line.part == NightPart.stress) return off > 0 ? t.higherThanUsual : t.lowerThanUsual;
  return off > 0 ? t.moreThanUsual(_amount(line.part, off)) : t.lessThanUsual(_amount(line.part, -off));
}

String readyStory(ReadyToday today) {
  final lines = {for (final l in fit.nightLines) l.part: l};
  final total = lines[NightPart.total];
  final out = <String>[];
  if (total != null) {
    int side(NightPart p) {
      final l = lines[p], u = l?.usual;
      return l == null || u == null ? 0 : (l.now > u.high ? 1 : (l.now < u.low ? -1 : 0));
    }

    final usual = total.usual;
    final way = side(NightPart.total);
    final off = usual == null ? 0 : (total.now - (usual.low + usual.high) / 2).abs().round();
    final first = usual == null
        ? t.sleptFor(hoursText(total.now.round()))
        : way > 0
            ? t.sleptLonger(hoursText(off))
            : way < 0
                ? t.sleptLess(hoursText(off))
                : t.sleptUsual;
    final toward = way < 0 ? -1 : 1;
    final stages = [
      if (side(NightPart.deep) == toward) t.stageDeep,
      if (side(NightPart.rem) == toward) 'REM',
    ];
    out.add(stages.isEmpty
        ? t.readyOne(first)
        : t.readyOne(toward > 0
            ? t.withMore(first, stages.join(' ${t.andWord} '))
            : t.withLess(first, stages.join(' ${t.andWord} '))));
  }
  final parts = today.score?.parts ?? const <ReadyPart, double>{};
  bool weak(ReadyPart p) => (parts[p] ?? 100).round() < ReadyScore.good;
  final tired = fit.muscleRests().keys.toList();
  if (weak(ReadyPart.hrv)) {
    out.add(t.hrvLowLine);
  } else if (weak(ReadyPart.resting)) {
    out.add(t.restingUpLine);
  } else if (weak(ReadyPart.stress)) {
    out.add(t.stressHighLine);
  } else if (tired.isNotEmpty) {
    out.add(t.stillResting(muscleNames(tired).toLowerCase()));
  } else {
    out.add(t.allRested);
  }
  return out.join(' ');
}

class ReadyScreen extends StatelessWidget {
  const ReadyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final today = fit.readyToday;
    final lines = fit.nightLines;
    final wide = DesktopScope.of(context);
    return RiseScope(
      id: 'ready',
      once: false,
      child: SafeArea(
        bottom: false,
        child: ListView(
          clipBehavior: Clip.none,
          padding: wide ? const EdgeInsets.fromLTRB(32, 30, 32, 48) : const EdgeInsets.fromLTRB(12, 8, 12, 40),
          children: riseAll([
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TopKey(PhosphorIconsRegular.caretLeft, size: 22, label: t.back, onTap: fit.popRoute),
            ),
            const SizedBox(height: 10),
            if (today != null) _center(_card(context, gc, today)),
            if (lines.isNotEmpty) ...[
              const SizedBox(height: 22),
              _center(Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(t.comparedUsual,
                    style: AppTheme.f(21, weight: FontWeight.w800, color: gc.text, height: 1.2)),
              )),
              const SizedBox(height: 10),
              _center(Container(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(36)),
                child: Column(children: [for (final l in lines) _UsualRow(l)]),
              )),
              const SizedBox(height: 14),
              _center(Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(t.usualKey, style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.textTertiary)),
              )),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _center(Widget child) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: SizedBox(width: double.infinity, child: child),
        ),
      );

  Widget _card(BuildContext context, GymColors gc, ReadyToday today) {
    final face = readyFace(gc, today);
    final asks = fit.courseOn && !const {CourseDay.ready, CourseDay.done, CourseDay.sick}.contains(fit.courseDay);
    return LookCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: CardHead(t.readyTitle, line: face.line)),
          Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: ReadyRing(face)),
        ]),
        if (today.sleep != null || today.score != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
            child: Text(readyStory(today),
                style: AppTheme.f(16.5, weight: FontWeight.w600, color: gc.text, height: 1.45)),
          ),
        if (asks) ...[
          const SizedBox(height: 12),
          Dock([
            DockKey(label: t.moreTime, flex: 15, onTap: () => showCourseNo(context)),
            DockKey(label: t.imReady, main: true, onTap: () => showCourseYes(context)),
          ]),
        ],
      ]),
    );
  }
}

class _UsualRow extends StatelessWidget {
  const _UsualRow(this.line);

  final NightLine line;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final metric = metricOf(line.part);
    final place = placeOf(metric);
    return Semantics(
      button: true,
      child: Pressable(
        scale: 0.98,
        onTap: () => showHealthDetail(context, metric),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(healthIcon(metric), size: 21, color: place.ink),
              const SizedBox(width: 12),
              Expanded(
                child: FitText(nightPartName(line.part),
                    style: AppTheme.f(16.5, weight: FontWeight.w700, color: gc.text)),
              ),
              const SizedBox(width: 10),
              Text(_amount(line.part, line.now),
                  style: AppTheme.f(18, weight: FontWeight.w800, color: gc.text)),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              height: 14,
              width: double.infinity,
              child: CustomPaint(
                painter: _UsualPainter(line, track: gc.bgRaised2, band: place.tone.withValues(alpha: 0.6), dot: gc.text, ring: gc.bgRaised),
              ),
            ),
            const SizedBox(height: 6),
            Text(nightCompare(line), style: AppTheme.f(14, weight: FontWeight.w600, color: gc.textSecondary)),
          ]),
        ),
      ),
    );
  }
}

class _UsualPainter extends CustomPainter {
  _UsualPainter(this.line, {required this.track, required this.band, required this.dot, required this.ring});

  final NightLine line;
  final Color track, band, dot, ring;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2, r = size.height / 2;
    final paint = Paint()..color = track;
    void bar(double a, double b) =>
        canvas.drawRRect(RRect.fromLTRBR(a, mid - 5, b, mid + 5, const Radius.circular(5)), paint);
    bar(0, size.width);
    final usual = line.usual;
    if (usual == null) return;
    final wide = usual.high > usual.low ? usual.high - usual.low : 1.0;
    final from = math.min(usual.low - wide * 1.6, line.now - wide * 0.3);
    final to = math.max(usual.high + wide * 1.6, line.now + wide * 0.3);
    double at(double v) => (v - from) / (to - from) * size.width;
    paint.color = band;
    bar(at(usual.low), at(usual.high));
    final x = at(line.now).clamp(r, size.width - r);
    canvas.drawCircle(Offset(x, mid), r + 2.5, Paint()..color = ring);
    canvas.drawCircle(Offset(x, mid), r, Paint()..color = dot);
  }

  @override
  bool shouldRepaint(_UsualPainter old) =>
      old.line != line || old.track != track || old.band != band || old.dot != dot || old.ring != ring;
}
