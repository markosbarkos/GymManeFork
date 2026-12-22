import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/health_metrics.dart';
import '../services/vital_scale.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'ui_kit.dart';

String zoneName(ZoneWord w) => switch (w) {
      ZoneWord.relaxed => t.stressRelaxed,
      ZoneWord.mild => t.stressMild,
      ZoneWord.moderate => t.stressModerate,
      ZoneWord.severe => t.stressSevere,
      ZoneWord.low => t.zoneLow,
      ZoneWord.below => t.zoneBelow,
      ZoneWord.normal => t.zoneNormal,
      ZoneWord.high => t.zoneHigh,
      ZoneWord.slow => t.zoneSlow,
      ZoneWord.fast => t.zoneFast,
      ZoneWord.lower => t.zoneLower,
      ZoneWord.usual => t.zoneUsual,
      ZoneWord.higher => t.zoneHigher,
      ZoneWord.short => t.zoneShort,
      ZoneWord.enough => t.zoneEnough,
      ZoneWord.long => t.zoneLong,
    };

Color zoneColor(GymColors gc, ZoneTone tone) => switch (tone) {
      ZoneTone.good => gc.sage,
      ZoneTone.calm => gc.info,
      ZoneTone.watch => gc.warn,
      ZoneTone.alert => gc.danger,
    };

VitalScale? vitalScale(HealthMetric m, DateTime day) {
  if (m != HealthMetric.hrv) return VitalScale.of(m);
  final usual = fit.usualRange(m, day);
  return usual == null ? null : VitalScale.usual(usual.low, usual.high);
}

double zoneValue(HealthMetric m, double v) => switch (m) {
      HealthMetric.spo2 || HealthMetric.respiration => (v * 10).round() / 10,
      _ => v.roundToDouble(),
    };

class ZoneBar extends StatelessWidget {
  const ZoneBar(this.scale, this.value, {super.key, this.named = true, this.height = 10, this.knob = 18, this.back});

  final VitalScale scale;
  final double value;
  final bool named;
  final double height;
  final double knob;
  final Color? back;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final now = scale.indexOf(value);
    final last = scale.zones.length - 1;
    int wide(int i) => (scale.shareOf(i) * 1000).round();
    final bar = SizedBox(
      height: knob,
      child: LayoutBuilder(
        builder: (context, box) => Stack(alignment: Alignment.center, children: [
          Row(children: [
            for (final (i, z) in scale.zones.indexed) ...[
              if (i > 0) SizedBox(width: named ? 3 : 2),
              Expanded(
                flex: wide(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: height,
                  decoration: BoxDecoration(
                    color: zoneColor(gc, z.tone).withValues(alpha: i == now ? 0.95 : 0.3),
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(i == 0 ? height : 3),
                      right: Radius.circular(i == last ? height : 3),
                    ),
                  ),
                ),
              ),
            ],
          ]),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            left: (box.maxWidth - knob) * scale.placeOf(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: knob,
              height: knob,
              decoration: BoxDecoration(
                color: back ?? gc.bgRaised,
                shape: BoxShape.circle,
                border: Border.all(color: zoneColor(gc, scale.zones[now].tone), width: knob * 0.22),
              ),
            ),
          ),
        ]),
      ),
    );
    if (!named) return ExcludeSemantics(child: Ltr(child: bar));
    return ExcludeSemantics(
      child: Ltr(
        child: Column(children: [
          bar,
          const SizedBox(height: 7),
          Row(children: [
            for (final (i, z) in scale.zones.indexed)
              Expanded(
                flex: wide(i),
                child: Center(
                  child: FitText(zoneName(z.word),
                      style: AppTheme.f(11,
                          weight: i == now ? FontWeight.w800 : FontWeight.w600,
                          color: i == now ? gc.text : gc.textTertiary)),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}

class ZoneWordLine extends StatelessWidget {
  const ZoneWordLine({super.key, this.zone, this.note, this.size = 12, this.centered = false});

  final VitalZone? zone;
  final String? note;
  final double size;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final z = zone;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: centered ? Alignment.center : AlignmentDirectional.centerStart,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (z != null) ...[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: zoneColor(gc, z.tone), shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
        ],
        Text.rich(
          TextSpan(children: [
            if (z != null)
              TextSpan(text: zoneName(z.word), style: AppTheme.f(size, weight: FontWeight.w700, color: gc.text)),
            if (note != null)
              TextSpan(
                text: z == null ? note : ' · $note',
                style: AppTheme.f(size, weight: FontWeight.w500, color: gc.textSecondary),
              ),
          ]),
          maxLines: 1,
        ),
      ]),
    );
  }
}
