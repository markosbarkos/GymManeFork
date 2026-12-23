import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../services/health_metrics.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'entrance.dart';
import 'health_cards.dart';
import 'line_tile.dart' show softInk;
import 'nutrition_art.dart' show CalorieRing;
import 'tones.dart';
import 'ui_kit.dart';

TextStyle _titleStyle(double size, Color color) =>
    AppTheme.f(size, weight: FontWeight.w800, color: color, letterSpacing: -0.5, height: 1.1);

double _titleSize(BuildContext context, String title, double width) {
  final scaler = MediaQuery.textScalerOf(context);
  final dir = Directionality.of(context);
  bool fits(double size) {
    final style = _titleStyle(size, const Color(0xFF000000));
    final all = TextPainter(
        text: TextSpan(text: title, style: style), maxLines: 2, textDirection: dir, textScaler: scaler)
      ..layout(maxWidth: width);
    var ok = !all.didExceedMaxLines;
    all.dispose();
    for (final word in title.split(' ')) {
      if (!ok) break;
      final one = TextPainter(
          text: TextSpan(text: word, style: style), maxLines: 1, textDirection: dir, textScaler: scaler)
        ..layout();
      ok = one.width <= width;
      one.dispose();
    }
    return ok;
  }

  for (final size in const [24.0, 21.0, 18.0]) {
    if (fits(size)) return size;
  }
  return 16;
}

String readyCallName(ReadyCall c) => switch (c) {
      ReadyCall.hard => t.readyHard,
      ReadyCall.easy => t.readyEasy,
      ReadyCall.rest => t.readyRest,
    };

Color readyColor(GymColors gc, ReadyCall? c) => switch (c) {
      ReadyCall.hard => gc.sage,
      ReadyCall.easy => gc.warn,
      ReadyCall.rest => gc.danger,
      null => gc.textTertiary,
    };

Color readyTone(GymColors gc, ReadyCall? c) => switch (c) {
      ReadyCall.hard => Tone.green.color,
      ReadyCall.easy => Tone.gold.color,
      ReadyCall.rest => restColor(0),
      null => gc.textTertiary,
    };

String _note(ReadyNote n, int age) => switch (n) {
      ReadyNote.sleptWell => t.readySleptWell,
      ReadyNote.sleptShort => t.readySleptShort(ReadyScore.need(age).low ~/ 60),
      ReadyNote.hrvUp => t.readyHrvUp,
      ReadyNote.hrvNormal => t.readyHrvNormal,
      ReadyNote.hrvLow => t.readyHrvLow,
      ReadyNote.restingDown => t.readyRestingDown,
      ReadyNote.restingNormal => t.readyRestingNormal,
      ReadyNote.restingUp => t.readyRestingUp,
      ReadyNote.tired => t.readyTired,
    };

String readyWhy(ReadyScore r, int age) {
  final parts = [for (final n in r.notes) _note(n, age)];
  final first = capitalize(parts.first);
  if (parts.length < 2) return t.readyOne(first);
  return r.mixed ? t.readyBut(first, parts[1]) : t.readyAnd(first, parts[1]);
}

class ReadyCard extends StatelessWidget {
  const ReadyCard({super.key, required this.today, this.plain = false});

  final ReadyToday today;
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final r = today.score;
    final color = plain ? readyTone(gc, r?.call) : readyColor(gc, r?.call);
    final learning = r == null && today.sleep != null;
    final need = today.base < ReadyRange.minBase;
    final (have, of) = need ? (today.base, ReadyRange.minBase) : (today.week, ReadyRange.minWeek);
    final title = r != null
        ? readyCallName(r.call)
        : learning
            ? t.readyLearning
            : t.readyNoSleep;
    final line = r != null
        ? readyWhy(r, fit.profile.age)
        : learning
            ? (need ? t.readyNights(have, of) : t.readyWeek(have, of))
            : null;
    final center = r != null
        ? RollIn('${r.score}', style: AppTheme.f(30, weight: FontWeight.w800, color: gc.text, height: 1))
        : learning
            ? Text('$have', style: AppTheme.f(26, weight: FontWeight.w800, color: gc.text, height: 1))
            : Icon(healthIcon(HealthMetric.sleep), size: 26, color: gc.textTertiary);
    return Container(
      padding: EdgeInsets.fromLTRB(18, plain ? 18 : 16, 18, 18),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (!plain) ...[
        Row(children: [
          Icon(PhosphorIconsFill.lightning, size: 15, color: gc.sage),
          const SizedBox(width: 8),
          Expanded(
            child: Text(t.readyTitle.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
          ),
          const SizedBox(width: 8),
          Text(t.noteToday, style: AppTheme.f(13, weight: FontWeight.w800, color: gc.text)),
        ]),
        const SizedBox(height: 16),
        ],
        LayoutBuilder(builder: (context, box) {
          final ring = plain ? 88.0 : (box.maxWidth * 0.34).clamp(84.0, 104.0);
          final gap = ring < 100 ? 14.0 : 18.0;
          final size = _titleSize(context, title, box.maxWidth - ring - gap);
          return Row(children: [
            Semantics(
              label: r == null ? title : '${r.score}',
              child: CalorieRing(
                pct: r != null ? r.score / 100 : (learning && of > 0 ? have / of : 0),
                size: ring,
                stroke: ring / 10.4,
                color: color,
                solid: plain,
                child: ExcludeSemantics(child: center),
              ),
            ),
            SizedBox(width: gap),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _titleStyle(size, gc.text)),
                if (line != null) ...[
                  const SizedBox(height: 6),
                  Text(line,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(plain ? 14.5 : 13.5,
                          weight: plain ? FontWeight.w700 : FontWeight.w500, color: gc.textSecondary, height: 1.3)),
                ],
              ]),
            ),
          ]);
        }),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: _ReadyTile(metric: HealthMetric.sleep, label: t.healthSleep, value: today.sleep?.toDouble(), plain: plain),
            ),
            SizedBox(width: plain ? 8 : 10),
            Expanded(child: _ReadyTile(metric: HealthMetric.hrv, label: t.readyHrv, value: today.hrv, plain: plain)),
            SizedBox(width: plain ? 8 : 10),
            Expanded(
                child: _ReadyTile(metric: HealthMetric.restingHr, label: t.readyResting, value: today.resting, plain: plain)),
          ]),
        ),
      ]),
    );
  }
}

class _ReadyTile extends StatelessWidget {
  const _ReadyTile({required this.metric, required this.label, required this.value, this.plain = false});

  final HealthMetric metric;
  final String label;
  final double? value;
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final v = value;
    return Pressable(
      scale: 0.96,
      onTap: () => showHealthDetail(context, metric),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
        decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (plain)
            Row(children: [
              Icon(
                switch (metric) {
                  HealthMetric.sleep => PhosphorIconsFill.moon,
                  HealthMetric.hrv => PhosphorIconsBold.waveform,
                  _ => PhosphorIconsFill.heart,
                },
                size: 17,
                color: switch (metric) {
                  HealthMetric.sleep => Tone.yellow.color,
                  HealthMetric.hrv => Tone.blue.color,
                  _ => Tone.pink.color,
                },
              ),
              const SizedBox(width: 6),
              Expanded(child: FitText(label, style: AppTheme.f(13, weight: FontWeight.w700, color: softInk(gc)))),
            ])
          else
            Icon(healthIcon(metric), size: 16, color: healthTone(gc, metric.group)),
          SizedBox(height: plain ? 5 : 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Ltr(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  RollIn(v == null ? '—' : healthNumber(metric, v),
                      style: AppTheme.f(19, weight: FontWeight.w800, color: gc.text, height: 1.15)),
                  if (v != null) ...[
                    const SizedBox(width: 3),
                    Text(healthUnit(metric), style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textSecondary)),
                  ],
                ],
              ),
            ),
          ),
          if (!plain) ...[
            const SizedBox(height: 2),
            FitText(label, style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary)),
          ],
        ]),
      ),
    );
  }
}
