import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/desktop.dart';
import '../l10n/l10n.dart';
import '../services/health_metrics.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/entrance.dart';
import '../widgets/health_cards.dart';
import '../widgets/look_kit.dart';
import '../widgets/ui_kit.dart';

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
  if (usual == null) return t.usualLearning;
  if (line.now >= usual.low && line.now <= usual.high) return t.inUsual;
  final off = line.now - (usual.low + usual.high) / 2;
  if (line.part == NightPart.stress) return off > 0 ? t.higherThanUsual : t.lowerThanUsual;
  return off > 0 ? t.moreThanUsual(_amount(line.part, off)) : t.lessThanUsual(_amount(line.part, -off));
}

String usualStory(List<NightLine> all) {
  final lines = {for (final l in all) l.part: l};
  final total = lines[NightPart.total];
  if (total == null) return '';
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
  ].join(' ${t.andWord} ');
  return t.fullLine(stages.isEmpty ? first : (toward > 0 ? t.withMore(first, stages) : t.withLess(first, stages)));
}

class UsualScreen extends StatelessWidget {
  const UsualScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final lines = fit.nightLines;
    final story = usualStory(lines);
    final wide = DesktopScope.of(context);
    return RiseScope(
      id: 'usual',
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
            const SizedBox(height: 6),
            _center(Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                BigTitle(t.comparedUsual),
                if (story.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(story,
                      style: AppTheme.f(16, weight: FontWeight.w600, color: gc.textSecondary, height: 1.4)),
                ],
              ]),
            )),
            if (lines.isNotEmpty) ...[
              const SizedBox(height: 16),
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
}

class UsualBar extends StatelessWidget {
  const UsualBar(this.line, {super.key, this.height = 14, required this.behind});

  final NightLine line;
  final double height;
  final Color behind;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _UsualPainter(line,
            track: softFill(gc),
            band: placeOf(metricOf(line.part)).tone.withValues(alpha: 0.6),
            dot: gc.text,
            ring: behind),
      ),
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
            UsualBar(line, behind: gc.bgRaised),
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
    final mid = size.height / 2, r = size.height / 2, thick = r * 5 / 7;
    final paint = Paint()..color = track;
    void bar(double a, double b) =>
        canvas.drawRRect(RRect.fromLTRBR(a, mid - thick, b, mid + thick, Radius.circular(thick)), paint);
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
