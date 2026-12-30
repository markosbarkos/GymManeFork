import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../screens/trend_screen.dart';
import '../services/health_metrics.dart';
import '../services/health_steps.dart';
import '../services/vital_scale.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'band_sheet.dart';
import 'glass.dart';
import 'liquid_notch.dart';
import 'nutrition_art.dart' show ValueLineChart;
import 'sleep_sheet.dart';
import 'ui_kit.dart';
import 'vital_sheet.dart';
import 'vital_zones.dart';

String healthName(HealthMetric m) => switch (m) {
      HealthMetric.restingHr => t.healthRestingHr,
      HealthMetric.heartRate => t.healthHeartRate,
      HealthMetric.hrv => t.healthHrv,
      HealthMetric.spo2 => t.healthSpo2,
      HealthMetric.respiration => t.healthRespiration,
      HealthMetric.stress => t.healthStress,
      HealthMetric.bloodPressure => t.healthBloodPressure,
      HealthMetric.temperature => t.healthTemperature,
      HealthMetric.sleep => t.healthSleep,
      HealthMetric.distance => t.healthDistance,
      HealthMetric.floors => t.healthFloors,
      HealthMetric.elevation => t.healthElevation,
      HealthMetric.activeKcal => t.healthActiveKcal,
    };

String healthGroupName(HealthGroup g) => switch (g) {
      HealthGroup.heart => t.healthGroupHeart,
      HealthGroup.vitals => t.healthGroupVitals,
      HealthGroup.sleep => t.healthSleep,
      HealthGroup.activity => t.healthGroupActivity,
    };

IconData healthIcon(HealthMetric m) => switch (m) {
      HealthMetric.restingHr => PhosphorIconsRegular.heart,
      HealthMetric.heartRate => PhosphorIconsRegular.heartbeat,
      HealthMetric.hrv => PhosphorIconsRegular.waveform,
      HealthMetric.spo2 => PhosphorIconsRegular.drop,
      HealthMetric.respiration => PhosphorIconsRegular.wind,
      HealthMetric.stress => PhosphorIconsRegular.smileyNervous,
      HealthMetric.bloodPressure => PhosphorIconsRegular.gauge,
      HealthMetric.temperature => PhosphorIconsRegular.thermometer,
      HealthMetric.sleep => PhosphorIconsRegular.moonStars,
      HealthMetric.distance => PhosphorIconsRegular.path,
      HealthMetric.floors => PhosphorIconsRegular.stairs,
      HealthMetric.elevation => PhosphorIconsRegular.mountains,
      HealthMetric.activeKcal => PhosphorIconsRegular.fire,
    };

Color healthTone(GymColors gc, HealthGroup g) => switch (g) {
      HealthGroup.heart => gc.accent,
      HealthGroup.vitals => gc.info,
      HealthGroup.sleep => gc.warn,
      HealthGroup.activity => gc.sage,
    };

double healthShown(HealthMetric m, double v) => switch (m) {
      HealthMetric.temperature => fit.isLb ? v * 9 / 5 + 32 : v,
      HealthMetric.distance => fit.toDisplayKm(v / 1000),
      HealthMetric.elevation => fit.isLb ? v * 3.28084 : v,
      HealthMetric.sleep => v / 60,
      _ => v,
    };

String healthNumber(HealthMetric m, double v) {
  final shown = healthShown(m, v);
  return switch (m) {
    HealthMetric.sleep => '${v.round() ~/ 60}:${(v.round() % 60).toString().padLeft(2, '0')}',
    HealthMetric.distance => fmt((shown * 100).round() / 100),
    HealthMetric.spo2 || HealthMetric.respiration || HealthMetric.temperature => fmt((shown * 10).round() / 10),
    HealthMetric.stress => zoneName(VitalScale.stress.zoneOf(zoneValue(m, v)).word),
    _ => '${shown.round()}',
  };
}

String healthValue(HealthMetric m, List<double> v) => m == HealthMetric.bloodPressure && v.length > 1
    ? '${v[0].round()}/${v[1].round()}'
    : healthNumber(m, v.first);

String healthUnit(HealthMetric m) => switch (m) {
      HealthMetric.restingHr || HealthMetric.heartRate => t.healthBpm,
      HealthMetric.hrv => 'ms',
      HealthMetric.spo2 => '%',
      HealthMetric.respiration => t.healthBreaths,
      HealthMetric.bloodPressure => 'mmHg',
      HealthMetric.temperature => fit.isLb ? '°F' : '°C',
      HealthMetric.sleep => t.unitHours,
      HealthMetric.distance => fit.distanceUnit,
      HealthMetric.elevation => fit.isLb ? 'ft' : 'm',
      HealthMetric.activeKcal => 'kcal',
      HealthMetric.floors || HealthMetric.stress => '',
    };

String healthWhen(DateTime day) {
  final d = daysBetween(day, todayDate());
  return d == 0
      ? t.noteToday
      : d == 1
          ? t.noteYesterday
          : t.shortDate(day);
}

String? healthUpdatedLine() => fit.healthBusy
    ? t.healthUpdating
    : switch (fit.healthSyncedAt) { final at? => t.healthUpdated(t.clockTime(at)), _ => null };

String vitalName(HealthMetric m) => m == HealthMetric.hrv ? t.readyHrv : healthName(m);

String hoursText(int minutes) {
  final h = minutes ~/ 60, m = minutes % 60;
  return h == 0 ? t.doseMinutes(m) : (m == 0 ? t.hoursOnly(h) : t.hoursMinutes(h, m));
}

Future<void> allowHealth(HealthMetric m) async {
  if (!await fit.setHealthMetric(m, true)) await HealthSteps.openSettings();
}

void showHealthPicker(BuildContext context) {
  final gc = context.gc;
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) => ListenableBuilder(
      listenable: fit,
      builder: (sheet, _) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.9),
        child: Container(
          padding: sheetPad(sheet),
          decoration: sheetDecoration(gc),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              const SizedBox(height: 20),
              SheetTitle(t.healthPickTitle),
              const SizedBox(height: 16),
              if (HealthMetric.offered.any((m) => !fit.healthShown.contains(m)))
                Center(
                  child: Pressable(
                    onTap: () async {
                      if (!await fit.allowAllHealth()) await HealthSteps.openSettings();
                    },
                    child: Container(
                      height: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(color: gc.text, borderRadius: BorderRadius.circular(100)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(PhosphorIconsBold.checks, size: 16, color: gc.bg),
                        const SizedBox(width: 8),
                        Text(t.healthAllowAll, style: AppTheme.f(14, weight: FontWeight.w800, color: gc.bg)),
                      ]),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Flexible(
                child: FloatingActions(
                  actions: Row(children: [
                    if (fit.healthConnectHere) ...[
                      Expanded(
                        child: Pressable(
                          onTap: HealthSteps.openSettings,
                          child: Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: gc.bgRaised2,
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(PhosphorIconsRegular.shieldCheck, size: 17, color: gc.text),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(t.stepsManage,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text)),
                              ),
                            ]),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: fit.healthConnectHere ? 0 : 1,
                      child: SizedBox(
                        width: 112,
                        child: PrimaryButton(label: t.done, onTap: () => Navigator.of(sheet).pop()),
                      ),
                    ),
                  ]),
                  child: SheetScroll(
                  padding: const EdgeInsets.only(bottom: 84),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final g in HealthGroup.values)
                        if (_picks(g) case final picks when picks.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
                          child: Text(healthGroupName(g).toUpperCase(),
                              style: AppTheme.f(10,
                                  weight: FontWeight.w600, color: gc.textTertiary, letterSpacing: 0.9)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
                          child: Column(children: [
                            if (g == HealthGroup.activity && fit.stepsAvailable) ...[
                              _stepsPickRow(gc),
                              Divider(height: 1, thickness: 1, color: gc.border.withValues(alpha: 0.6)),
                            ],
                            for (final (i, m) in picks.indexed) ...[
                              if (i > 0) Divider(height: 1, thickness: 1, color: gc.border.withValues(alpha: 0.6)),
                              _pickRow(gc, m),
                            ],
                          ]),
                        ),
                      ],
                      _HealthLinks(),
                    ],
                  ),
                ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

List<HealthMetric> _picks(HealthGroup g) =>
    [for (final m in HealthMetric.listed) if (m.group == g && fit.healthKnown(m)) m];

Widget _stepsPickRow(GymColors gc) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        if (!await fit.setStepsOn(!fit.stepsOn)) await HealthSteps.openSettings();
      },
      child: SizedBox(
        height: 52,
        child: Row(children: [
          Icon(PhosphorIconsRegular.footprints, size: 17, color: healthTone(gc, HealthGroup.activity)),
          const SizedBox(width: 12),
          Expanded(child: Text(t.homeCardSteps, style: AppTheme.f(14.5, weight: FontWeight.w500, color: gc.text))),
          TinySwitch(on: fit.stepsOn),
        ]),
      ),
    );

Widget _pickRow(GymColors gc, HealthMetric m) {
  final on = fit.healthShown.contains(m);
  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () async {
      if (!await fit.setHealthMetric(m, !on)) await HealthSteps.openSettings();
    },
    child: SizedBox(
      height: 52,
      child: Row(children: [
        Icon(healthIcon(m), size: 17, color: healthTone(gc, m.group)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(healthName(m), style: AppTheme.f(14.5, weight: FontWeight.w500, color: gc.text)),
        ),
        TinySwitch(on: on),
      ]),
    ),
  );
}

String trendNumber(HealthMetric m, double v) => switch (m) {
      HealthMetric.sleep => healthNumber(m, v * 60),
      HealthMetric.distance => fmt((v * 100).round() / 100),
      HealthMetric.spo2 || HealthMetric.respiration || HealthMetric.temperature => fmt((v * 10).round() / 10),
      HealthMetric.stress => healthNumber(m, v),
      _ => '${v.round()}',
    };

void openSleepTrend(BuildContext context) => openHealthTrend(context, HealthMetric.sleep);

void openHealthTrend(BuildContext context, HealthMetric metric) {
  final gc = context.gc;
  final days = fit.healthLastDays(HealthState.healthKept);
  final metrics = [
    for (final m in fit.healthMetrics)
      if (days.where((d) => fit.healthOnDay(m, d) != null).length >= 2 || m == metric) m,
  ];
  final first = days.indexWhere((d) => metrics.any((m) => fit.healthOnDay(m, d) != null));
  final kept = first < 0 ? 0 : days.length - first;
  openTrendScreen(
    context,
    title: t.healthTitle,
    initial: metrics.indexOf(metric).clamp(0, metrics.length - 1),
    ranges: [7, 30, if (kept > 30) 90, if (kept > 90) 365],
    series: [
      for (final m in metrics)
        TrendSeries(
          name: healthName(m),
          averaged: averagedByDay(m),
          unit: healthUnit(m),
          points: [
            for (final d in days)
              if (fit.healthOnDay(m, d)?.first case final v?) (date: d, value: healthShown(m, v)),
          ],
          format: (v) => trendNumber(m, v),
          words: m == HealthMetric.stress ? VitalScale.stress : null,
          judged: false,
          daily: true,
          running: m.summed,
          color: healthTone(gc, m.group),
        ),
    ],
  );
}

void showHealthDetail(BuildContext context, HealthMetric metric) {
  if (metric == HealthMetric.sleep && fit.lastNight != null) {
    showSleepSheet(context);
    return;
  }
  if (metric.pointwise) {
    showVitalSheet(context, metric);
    return;
  }
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ListenableBuilder(listenable: fit, builder: (context, _) => _DailySheet(metric)),
  );
}

class _DailySheet extends StatefulWidget {
  const _DailySheet(this.metric);

  final HealthMetric metric;

  @override
  State<_DailySheet> createState() => _DailySheetState();
}

class _DailySheetState extends State<_DailySheet> {
  DateTime? _chosen;

  HealthMetric get metric => widget.metric;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tone = healthTone(gc, metric.group);
    final latest = fit.healthLatest(metric);
    final newest = latest?.day ?? todayDate();
    final day = _chosen ?? newest;
    final values = _chosen == null ? latest?.values : fit.healthOnDay(metric, day);
    final week = fit.healthLastDays(7);
    final today = todayDate();
    final month = [
      for (final d in fit.healthLastDays(HealthState.healthDays))
        if (fit.healthOnDay(metric, d)?.first case final v? when !metric.summed || d != today) (day: d, value: v),
    ];
    final unit = healthUnit(metric);
    FactTile one(String label, double Function(double, double) pick) {
      if (month.isEmpty) return FactTile(label, '—');
      final best = month.map((e) => e.value).reduce(pick);
      final on = month.lastWhere((e) => e.value == best);
      return FactTile(label, healthNumber(metric, best), note: healthWhen(on.day));
    }

    return AppSheet(children: [
      SheetTitle(healthName(metric),
          subtitle: values == null
              ? vitalEmpty(metric)
              : [healthWhen(day), if (_chosen == null) ?valueSourceName(metric)].join(' · ')),
      const SizedBox(height: 14),
      BigFigure(values == null ? '—' : healthValue(metric, values), values == null ? '' : unit),
      const SizedBox(height: 20),
      WeekHead(onFull: month.length > 1 ? () => openHealthTrend(context, metric) : null),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
        decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(20)),
        child: ValueLineChart(
          values: [
            for (final d in week)
              if (fit.healthOnDay(metric, d)?.first case final v?) healthShown(metric, v) else null,
          ],
          labels: [for (final d in week) t.weekdayInitial(d.weekday)],
          format: (v) => switch (metric) {
            HealthMetric.sleep => healthNumber(metric, v * 60),
            HealthMetric.distance => fmt((v * 10).round() / 10),
            _ => '${v.round()}',
          },
          color: tone,
          highlight: week.indexOf(day),
          fromZero: metric.summed,
          height: 150,
          onPick: (i) => setState(() => _chosen = week[i] == newest ? null : week[i]),
        ),
      ),
      const SizedBox(height: 10),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: one(t.healthLow, math.min)),
          const SizedBox(width: 8),
          Expanded(
            child: FactTile(
              t.vitalAverage,
              month.isEmpty
                  ? '—'
                  : healthNumber(metric, month.fold(0.0, (s, e) => s + e.value) / month.length),
              note: month.isEmpty ? null : t.healthLast30,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: one(t.healthHigh, math.max)),
        ]),
      ),
      const SizedBox(height: 18),
      PrimaryButton(label: t.done, onTap: () => Navigator.of(context).pop()),
    ]);
  }
}

class _HealthLinks extends StatefulWidget {
  const _HealthLinks();

  @override
  State<_HealthLinks> createState() => _HealthLinksState();
}

class _HealthLinksState extends State<_HealthLinks> {
  final _asking = <String, bool>{};

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    Widget row(IconData icon, String title, String hint, bool saved, Future<bool> Function(bool) set) {
      final on = _asking[title] ?? saved;
      return Pressable(
          scale: 0.98,
          onTap: () async {
            if (_asking.containsKey(title)) return;
            HapticFeedback.selectionClick();
            setState(() => _asking[title] = !saved);
            final ok = await set(!saved);
            if (mounted) setState(() => _asking.remove(title));
            if (!ok && context.mounted) {
              showNotchToast(context, health(t.healthLinkDenied),
                  icon: PhosphorIconsFill.warningCircle, accent: gc.warn, action: t.healthOpenSettings,
                  onTap: () => HealthSteps.openSettings());
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Icon(icon, size: 18, color: on ? gc.accent : gc.textSecondary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: AppTheme.f(14.5, weight: FontWeight.w600, color: gc.text)),
                  const SizedBox(height: 2),
                  Text(hint, style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.3)),
                ]),
              ),
              const SizedBox(width: 10),
              TinySwitch(on: on),
            ]),
          ),
        );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
        child: SectionLabel(t.healthLinksTitle),
      ),
      Container(
        decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          row(PhosphorIconsRegular.watch, t.healthLinkWorkouts, t.healthLinkWorkoutsHint, fit.hcWorkouts, fit.setHcWorkouts),
          Divider(height: 1, thickness: 1, color: gc.border.withValues(alpha: 0.6), indent: 14, endIndent: 14),
          row(PhosphorIconsRegular.scales, t.healthLinkWeight, t.healthLinkWeightHint, fit.hcWeights, fit.setHcWeights),
          Divider(height: 1, thickness: 1, color: gc.border.withValues(alpha: 0.6), indent: 14, endIndent: 14),
          row(PhosphorIconsRegular.barbell, t.healthLinkWrite, health(t.healthLinkWriteHint), fit.hcWrite, fit.setHcWrite),
        ]),
      ),
    ]);
  }
}
