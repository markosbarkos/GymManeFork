import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../services/health_metrics.dart';
import '../services/health_steps.dart';
import '../services/vital_scale.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../screens/recovery_player.dart' show showBreathSheet;
import 'band_sheet.dart';
import 'day_graph.dart';
import 'glass.dart';
import 'health_cards.dart';
import 'line_tile.dart';
import 'look_kit.dart';
import 'nutrition_art.dart' show ValueLineChart;
import 'tones.dart';
import 'ui_kit.dart';
import 'vital_zones.dart';

String vitalWhen(HealthMetric m, Vital v) => switch (v.kind) {
      VitalKind.reading => capitalize(bandWhen(v.at)),
      VitalKind.daily => averagedByDay(m) ? '${t.vitalAverage} · ${healthWhen(v.at)}' : healthWhen(v.at),
    };

String vitalEmpty(HealthMetric m) {
  if (fit.healthFailed.contains(m)) return t.healthReadFailed;
  return fit.bandSharing[m.name] == BandShare.off && !fit.xiaomiOn ? t.vitalOff : t.healthNoData;
}

bool averagedByDay(HealthMetric m) =>
    m.averaged && !(fit.xiaomiHeld && (m == HealthMetric.hrv || m == HealthMetric.respiration));

String vitalAverageName(HealthMetric m) => averagedByDay(m) ? t.vitalDailyAverage(healthName(m)) : healthName(m);

String? vitalRange(HealthMetric m) => switch (m) {
      HealthMetric.spo2 => t.vitalRangeSpo2,
      HealthMetric.heartRate || HealthMetric.restingHr => t.vitalRangeHeart,
      HealthMetric.respiration => t.vitalRangeBreaths,
      HealthMetric.hrv => t.vitalRangeHrv,
      _ => null,
    };

class BigFigure extends StatelessWidget {
  const BigFigure(this.value, this.unit, {super.key, this.large = false});

  final String value;
  final String unit;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Ltr(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(value,
                style: AppTheme.f(large ? 58 : 48,
                    weight: large ? FontWeight.w900 : FontWeight.w800,
                    color: gc.text,
                    height: 1.05,
                    letterSpacing: large ? 0 : -1)),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(unit,
                  style: AppTheme.f(large ? 18 : 16,
                      weight: large ? FontWeight.w700 : FontWeight.w600, color: gc.textSecondary)),
            ],
          ],
        ),
      ),
    );
  }
}

class FactTile extends StatelessWidget {
  const FactTile(this.label, this.value, {super.key, this.note, this.onTap, this.tone});

  final String label;
  final String value;
  final String? note;
  final VoidCallback? onTap;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tile = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: gc.bgRaised2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tone?.withValues(alpha: 0.7) ?? Colors.transparent, width: 1.4),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FitText(label.toUpperCase(),
            style: AppTheme.f(9, weight: FontWeight.w600, color: gc.textTertiary, letterSpacing: 0.8)),
        const SizedBox(height: 6),
        FitText(value, style: AppTheme.f(17, weight: FontWeight.w800, color: gc.text)),
        if (note != null) ...[
          const SizedBox(height: 2),
          FitText(note!, style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textSecondary)),
        ],
      ]),
    );
    return onTap == null ? tile : Pressable(onTap: onTap, scale: 0.96, child: tile);
  }
}

class WeekHead extends StatelessWidget {
  const WeekHead({super.key, this.average, this.onFull});

  final String? average;
  final VoidCallback? onFull;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Row(children: [
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SectionLabel(t.healthLast7),
            if (average != null) ...[
              const SizedBox(width: 9),
              Text(t.weekAvg(average!), style: AppTheme.f(12, weight: FontWeight.w700, color: gc.textSecondary)),
            ],
          ]),
        ),
      ),
      if (onFull != null) ...[const SizedBox(width: 8), FullViewChip(onTap: onFull!)],
    ]);
  }
}

void showVitalSheet(BuildContext context, HealthMetric metric) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      place: placeOf(metric),
      builder: (_) => ListenableBuilder(listenable: fit, builder: (context, _) => _VitalSheet(metric)),
    );

class _VitalSheet extends StatefulWidget {
  const _VitalSheet(this.metric);

  final HealthMetric metric;

  @override
  State<_VitalSheet> createState() => _VitalSheetState();
}

class _VitalSheetState extends State<_VitalSheet> {
  DateTime? _chosen;
  VitalReading? _picked;
  bool _about = false;

  HealthMetric get metric => widget.metric;

  bool get _tense => [
        fit.healthOnDay(metric, todayDate())?.first,
        fit.readingsOn(metric, todayDate()).lastOrNull?.value,
      ].any((v) => v != null && VitalScale.stress.zoneOf(zoneValue(metric, v)).tone.index >= ZoneTone.watch.index);

  void _choose(DateTime day, DateTime newest) {
    setState(() {
      _chosen = day == newest ? null : day;
      _picked = null;
    });
    fit.loadReadings(metric, day);
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tone = placeOf(metric).ink;
    final now = fit.vital(metric);
    final newest = now == null ? todayDate() : dayOf(now.at);
    final day = _chosen ?? newest;
    final whole = fit.healthOnDay(metric, day);
    final past = _chosen != null;
    final shown = past ? whole : now?.values;
    final unit = shown == null ? '' : healthUnit(metric);
    final week = fit.healthLastDays(7);
    final weekly = [
      for (final d in week)
        if (fit.healthOnDay(metric, d)?.first case final v?) healthShown(metric, v) else null,
    ];
    final range = vitalRange(metric);
    final scale = vitalScale(metric, day);
    final kept = weekly.whereType<double>();
    return AppSheet(children: [
      Stack(children: [
        Padding(
          padding: EdgeInsetsDirectional.only(end: range == null ? 0 : 28),
          child: SheetTitle(healthName(metric),
              subtitle: past
                  ? [if (averagedByDay(metric)) t.vitalAverage, healthWhen(day)].join(' · ')
                  : now == null
                      ? vitalEmpty(metric)
                      : [vitalWhen(metric, now), ?valueSourceName(metric)].join(' · ')),
        ),
        if (range != null) PositionedDirectional(top: -9, end: -8, child: _aboutButton(gc)),
      ]),
      const SizedBox(height: 14),
      BigFigure(shown == null ? '—' : healthValue(metric, shown), unit),
      if (scale != null && shown != null) ...[
        const SizedBox(height: 14),
        ZoneBar(scale, zoneValue(metric, shown.first)),
      ],
      if (!past && metric == HealthMetric.stress && _tense) ...[
        const SizedBox(height: 16),
        GhostButton(
          label: t.breatheMinute,
          icon: PhosphorIconsRegular.wind,
          highlight: true,
          onTap: () => showBreathSheet(context, minute: true),
        ),
      ],
      AnimatedSize(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: _about && range != null
            ? Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(range,
                    textAlign: TextAlign.center,
                    style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
              )
            : const SizedBox(width: double.infinity),
      ),
      ..._readings(gc, tone, day, whole),
      if (kept.length > 1) ...[
        const SizedBox(height: 20),
        WeekHead(
          average: trendNumber(metric, kept.reduce((a, b) => a + b) / kept.length),
          onFull: () => openHealthTrend(context, metric),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(20)),
          child: ValueLineChart(
            values: weekly,
            labels: [for (final d in week) t.weekdayInitial(d.weekday)],
            tags: metric == HealthMetric.stress ? [for (final d in week) d == day ? null : ''] : null,
            format: (v) => trendNumber(metric, v),
            color: tone,
            highlight: week.indexOf(day),
            fromZero: false,
            height: 140,
            onPick: (i) => _choose(week[i], newest),
          ),
        ),
      ],
      if (metric == HealthMetric.stress && !past) ..._helps(gc),
      const SizedBox(height: 18),
      if (now == null && !fit.xiaomiOn && fit.bandSharing[metric.name] == BandShare.off)
        PrimaryButton(label: t.healthOpenSettings, onTap: HealthSteps.openSharing)
      else
        PrimaryButton(label: t.done, onTap: () => Navigator.of(context).pop()),
    ]);
  }

  List<Widget> _helps(GymColors gc) {
    final facts = fit.stressHelps;
    if (facts.isEmpty) return const [];
    return [
      const SizedBox(height: 20),
      Text(t.stressLowers, style: AppTheme.f(16, weight: FontWeight.w800, color: gc.text)),
      const SizedBox(height: 10),
      for (final f in facts)
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: LineTile(
            icon: switch (f.help) {
              StressHelp.workout => PhosphorIconsFill.barbell,
              StressHelp.sleep => PhosphorIconsFill.moon,
              StressHelp.breathing => PhosphorIconsFill.wind,
              StressHelp.sauna => PhosphorIconsFill.thermometerHot,
              StressHelp.cold => PhosphorIconsFill.snowflake,
            },
            color: switch (f.help) {
              StressHelp.workout => Tone.green.color,
              StressHelp.sleep => Tone.yellow.color,
              StressHelp.sauna => Tone.orange.color,
              _ => Tone.blue.color,
            },
            label: switch (f.help) {
              StressHelp.workout => t.stressWorkout,
              StressHelp.sleep => t.stressSleep(ReadyScore.need(fit.profile.age).low ~/ 60),
              StressHelp.breathing => t.recoveryKindBreath,
              StressHelp.sauna => t.recoveryKindSauna,
              StressHelp.cold => t.recoveryKindCold,
            },
            value: t.stressLess(f.percent),
          ),
        ),
    ];
  }

  Widget _aboutButton(GymColors gc) => Semantics(
        button: true,
        expanded: _about,
        label: t.vitalAbout,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _about = !_about);
          },
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(_about ? PhosphorIconsFill.info : PhosphorIconsRegular.info, size: 20, color: gc.textSecondary),
          ),
        ),
      );

  List<Widget> _readings(GymColors gc, Color tone, DateTime day, List<double>? whole) {
    final read = fit.dayRead(metric, day);
    final many = fit.readsThroughDay(metric);
    final waiting = read == DayRead.loading && many && whole != null;
    if (read != DayRead.ready && !waiting && (_chosen == null || !many)) return const [];
    final readings = fit.readingsOn(metric, day);
    final scale = metric == HealthMetric.stress || metric == HealthMetric.spo2 ? vitalScale(metric, day) : null;
    VitalReading? least, most;
    for (final r in readings) {
      if (least == null || r.value <= least.value) least = r;
      if (most == null || r.value >= most.value) most = r;
    }
    final picked = _picked == null ? null : nearestReading(readings, _picked!.at, within: const Duration(minutes: 1));
    void pick(VitalReading r) {
      HapticFeedback.selectionClick();
      setState(() => _picked = r);
    }

    Widget fact(String label, VitalReading? read, double? value, bool Function(double a, double b) past) {
      final r = read != null && value != null && past(value, read.value) ? null : read;
      return Expanded(
        child: FactTile(
          label,
          r != null ? healthNumber(metric, r.value) : (value == null ? '—' : healthNumber(metric, value)),
          note: r == null ? null : t.clockTime(r.at),
          onTap: r == null ? null : () => pick(r),
          tone: r != null && r == picked ? (scale == null ? tone : _zone(gc, r.value)) : null,
        ),
      );
    }

    return [
      const SizedBox(height: 18),
      Container(
        height: 182,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(20)),
        child: switch (read) {
          DayRead.ready => DayGraph(
              day: day,
              readings: readings,
              picked: picked,
              color: tone,
              scale: scale,
              format: (v) => healthNumber(metric, v),
              band: metric == HealthMetric.spo2 ? (95, 100) : null,
              onPick: (r) => setState(() => _picked = r),
            ),
          DayRead.loading => Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: tone),
              ),
            ),
          _ => Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(read == DayRead.failed ? t.dayFailed : t.dayNone,
                    style: AppTheme.f(13, weight: FontWeight.w600, color: gc.textSecondary)),
                if (read == DayRead.failed) ...[
                  const SizedBox(height: 10),
                  LinkButton(t.nfcRetry, onTap: () {
                    fit.loadReadings(metric, day);
                    setState(() {});
                  }),
                ],
              ]),
            ),
        },
      ),
      if (readings.length > 1 || whole != null && whole.length > 2) ...[
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            fact(t.healthLow, readings.length > 1 ? least : null, whole?.elementAtOrNull(1), (a, b) => a <= b - 1),
            const SizedBox(width: 8),
            Expanded(
              child: FactTile(t.vitalAverage, whole == null ? '—' : healthNumber(metric, whole.first)),
            ),
            const SizedBox(width: 8),
            fact(t.healthHigh, readings.length > 1 ? most : null, whole?.elementAtOrNull(2), (a, b) => a >= b + 1),
          ]),
        ),
      ],
    ];
  }

  Color _zone(GymColors gc, double v) =>
      zoneColor(gc, vitalScale(metric, todayDate())!.zoneOf(zoneValue(metric, v)).tone);
}
