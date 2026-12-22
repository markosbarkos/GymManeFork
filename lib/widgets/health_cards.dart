import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../screens/pressure_screen.dart' show openPressureScreen;
import '../screens/trend_screen.dart';
import '../models/sleep_night.dart';
import '../services/health_metrics.dart';
import '../services/health_steps.dart';
import '../services/host.dart';
import '../services/vital_scale.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'band_sheet.dart';
import 'charts.dart';
import 'entrance.dart';
import 'glass.dart';
import 'liquid_notch.dart';
import 'nutrition_art.dart' show ValueLineChart;
import 'sleep_sheet.dart';
import 'steps_card.dart';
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

String vitalUnit(HealthMetric m, List<double> v) =>
    m == HealthMetric.stress ? zoneName(VitalScale.stress.zoneOf(zoneValue(m, v.first)).word) : healthUnit(m);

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

class HealthCard extends StatelessWidget {
  const HealthCard({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: fit, builder: (context, _) => _card(context));

  Widget _card(BuildContext context) {
    final gc = context.gc;
    final top = fit.healthTop;
    return Pressable(
      onTap: () {
        fit.pushRoute('health');
        fit.refreshHealth();
      },
      scale: 0.98,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(26)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(PhosphorIconsFill.heartbeat, size: 15, color: gc.accent),
              const SizedBox(width: 7),
              Expanded(
                child: Text(t.healthTitle.toUpperCase(),
                    style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
              ),
              RoundAction(
                label: t.healthPinTitle,
                size: 32,
                onTap: () => showHealthPins(context),
                child: Icon(PhosphorIconsBold.pencilSimple, size: 14, color: gc.textSecondary),
              ),
            ]),
            const SizedBox(height: 14),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < top.length; i++) ...[
                    if (i > 0)
                      Container(
                        width: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        color: gc.border.withValues(alpha: 0.7),
                      ),
                    Expanded(child: _HealthFigure(top[i])),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(height: 1, color: gc.border.withValues(alpha: 0.6)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: Text(healthUpdatedLine() ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary)),
              ),
              Text('${t.healthSeeAll} · ${fit.healthMetrics.length}',
                  style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.text)),
              const SizedBox(width: 4),
              Icon(PhosphorIconsBold.caretRight, size: 12, color: gc.text),
            ]),
          ],
        ),
      ),
    );
  }
}

class _HealthFigure extends StatelessWidget {
  const _HealthFigure(this.metric);

  final HealthMetric metric;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tone = healthTone(gc, metric.group);
    final latest = fit.vital(metric);
    final unit = latest == null ? '' : vitalUnit(metric, latest.values);
    final series = [for (final v in fit.healthSeries(metric, 14)) if (v != null) healthShown(metric, v)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(healthIcon(metric), size: 15, color: tone),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Ltr(child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              RollIn(latest == null ? '—' : healthValue(metric, latest.values),
                  style: AppTheme.f(26, weight: FontWeight.w800, color: gc.text)),
              if (latest != null && unit.isNotEmpty) ...[
                const SizedBox(width: 3),
                Text(unit, style: AppTheme.f(11, weight: FontWeight.w600, color: gc.textSecondary)),
              ],
            ],
          )),
        ),
        const SizedBox(height: 2),
        Text(healthName(metric),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textTertiary, height: 1.2)),
        const Spacer(),
        const SizedBox(height: 10),
        series.length < 2 ? const SizedBox(height: 22) : Sparkline(values: series, height: 22, color: tone),
      ],
    );
  }
}

const _pageOrder = [
  [HealthMetric.sleep],
  [HealthMetric.heartRate, HealthMetric.restingHr, HealthMetric.hrv],
  [
    HealthMetric.stress,
    HealthMetric.spo2,
    HealthMetric.respiration,
    HealthMetric.bloodPressure,
    HealthMetric.temperature,
  ],
  [HealthMetric.distance, HealthMetric.floors, HealthMetric.elevation, HealthMetric.activeKcal],
];

class HealthScreen extends StatelessWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final shown = fit.healthMetrics;
    final banded = onAndroid || fit.bandSources.isNotEmpty;
    return RiseScope(
      id: 'health',
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: gc.accent,
          backgroundColor: gc.bgRaised2,
          onRefresh: () => fit.freshen(asked: true),
          child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          clipBehavior: Clip.none,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: riseAll([
              Row(children: [
                RoundAction(
                  label: t.back,
                  onTap: fit.popRoute,
                  child: Icon(PhosphorIconsBold.caretLeft, size: 16, color: gc.text),
                ),
                const Spacer(),
                RoundAction(
                  label: t.healthPickTitle,
                  onTap: () => showHealthPicker(context),
                  child: Icon(PhosphorIconsBold.slidersHorizontal, size: 16, color: gc.text),
                ),
              ]),
              const SizedBox(height: 18),
              Text(t.healthTitle,
                  style: AppTheme.f(32, weight: FontWeight.w800, color: gc.text, letterSpacing: -0.9, height: 1.05)),
              if (healthUpdatedLine() case final line? when !banded) ...[
                const SizedBox(height: 4),
                Text(line, style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary)),
              ],
              if (banded) ...[
                const SizedBox(height: 18),
                const BandCard(),
              ],
              if (shown.isEmpty && !fit.xiaomiOn) ...[
                const SizedBox(height: 14),
                Center(
                  child: GhostButton(
                    label: health(t.healthUseConnect),
                    icon: PhosphorIconsFill.heartbeat,
                    onTap: () async {
                      if (!await fit.allowAllHealth()) await HealthSteps.openSettings();
                    },
                  ),
                ),
              ],
              for (final group in _pageOrder)
                if ([
                  if (group.contains(HealthMetric.distance) && fit.stepsOn) const _StepsRow(),
                  for (final m in group) if (shown.contains(m)) HealthRow(m),
                ]
                    case final rows when rows.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _RowCard(rows),
                ],
              if (shown.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 22, 4, 0),
                  child: Text(t.vitalNotMedical,
                      textAlign: TextAlign.center,
                      style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textTertiary)),
                ),
            ]),
          ),
          ),
        ),
      ),
    );
  }
}

class _RowCard extends StatelessWidget {
  const _RowCard(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
      child: Column(children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) Divider(height: 1, thickness: 1, indent: 64, endIndent: 16, color: gc.border.withValues(alpha: 0.5)),
          row,
        ],
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.tone,
    required this.name,
    required this.value,
    required this.unit,
    required this.under,
    required this.onTap,
    this.picture,
    this.below,
  });

  final IconData icon;
  final Color tone;
  final String name;
  final String value;
  final String unit;
  final Widget? under;
  final VoidCallback onTap;
  final Widget? picture;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Pressable(
      scale: 0.98,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: tone.withValues(alpha: 0.14), shape: BoxShape.circle),
              child: Icon(icon, size: 19, color: tone),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FitText(name, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
                if (under != null) ...[const SizedBox(height: 4), under!],
              ]),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 118),
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Ltr(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        RollIn(value, style: AppTheme.f(21, weight: FontWeight.w800, color: gc.text, height: 1.1)),
                        if (unit.isNotEmpty) ...[
                          const SizedBox(width: 3),
                          Text(unit, style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textSecondary)),
                        ],
                      ],
                    ),
                  ),
                ),
                if (picture != null) ...[
                  const SizedBox(height: 6),
                  SizedBox(width: 92, height: 16, child: Center(child: picture)),
                ],
              ]),
            ),
          ]),
          if (below != null) ...[const SizedBox(height: 14), below!],
        ]),
      ),
    );
  }
}

class _WeekBars extends StatelessWidget {
  const _WeekBars(this.values, this.color);

  final List<double?> values;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final top = values.fold(0.0, (m, v) => math.max(m, v ?? 0));
    return ExcludeSemantics(
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final (i, v) in values.indexed) ...[
          if (i > 0) const SizedBox(width: 5),
          Expanded(
            child: Container(
              height: v == null || top <= 0 ? 3 : 3 + 13 * v / top,
              decoration: BoxDecoration(
                color: v == null ? gc.mutedFill : color.withValues(alpha: i == values.length - 1 ? 1 : 0.4),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

void showHealthPins(BuildContext context) {
  final gc = context.gc;
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) => ListenableBuilder(
      listenable: fit,
      builder: (sheet, _) {
        final top = fit.healthTop;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.85),
          child: Container(
            padding: sheetPad(sheet),
            decoration: sheetDecoration(gc),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                const SizedBox(height: 20),
                Text(t.healthPinTitle, textAlign: TextAlign.center, style: AppTheme.f(19, color: gc.text)),
                const SizedBox(height: 6),
                Text(t.healthPinHint,
                    textAlign: TextAlign.center,
                    style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
                const SizedBox(height: 16),
                Flexible(
                  child: FloatingActions(
                    actions: PrimaryButton(label: t.done, onTap: () => Navigator.of(sheet).pop()),
                    child: SheetScroll(
                    padding: const EdgeInsets.only(bottom: 84),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
                      child: Column(children: [
                        for (final (i, m) in fit.healthMetrics.indexed) ...[
                          if (i > 0) Divider(height: 1, thickness: 1, color: gc.border.withValues(alpha: 0.6)),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => fit.toggleHealthPin(m),
                            child: SizedBox(
                              height: 52,
                              child: Row(children: [
                                Icon(healthIcon(m), size: 17, color: healthTone(gc, m.group)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(healthName(m),
                                      style: AppTheme.f(14.5, weight: FontWeight.w500, color: gc.text)),
                                ),
                                AnimatedScale(
                                  scale: top.contains(m) ? 1 : 0.7,
                                  duration: const Duration(milliseconds: 240),
                                  curve: Curves.easeOutBack,
                                  child: Icon(
                                    top.contains(m) ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.circle,
                                    size: 22,
                                    color: top.contains(m) ? gc.accent : gc.textTertiary,
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        ],
                      ]),
                    ),
                  ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class HealthRow extends StatelessWidget {
  const HealthRow(this.metric, {super.key});

  final HealthMetric metric;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tone = healthTone(gc, metric.group);
    final latest = fit.vital(metric);
    final granted = fit.healthAllowed(metric);
    final night = metric == HealthMetric.sleep && latest != null ? fit.nightOn(latest.at) : null;
    final first = latest?.values.first;
    final scale = latest == null ? null : vitalScale(metric, dayOf(latest.at));
    final value = first == null ? null : zoneValue(metric, first);
    final when = latest == null
        ? null
        : night != null && dayOf(latest.at) == todayDate()
            ? '${t.clockTime(night.start)} – ${t.clockTime(night.end)}'
            : scale != null && latest.kind == VitalKind.daily && dayOf(latest.at) == todayDate()
                ? null
                : switch (vitalWhen(metric, latest)) { final w when w != t.noteToday => w, _ => null };
    final zone = value == null ? null : scale?.zoneOf(value);
    return _Row(
      icon: healthIcon(metric),
      tone: tone,
      name: healthName(metric),
      value: latest == null ? '—' : healthValue(metric, latest.values),
      unit: latest == null ? '' : healthUnit(metric),
      under: !granted || latest == null
          ? Text(granted ? vitalEmpty(metric) : t.healthAllow,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.f(12, weight: FontWeight.w600, color: granted ? gc.textTertiary : tone))
          : zone == null && when == null
              ? null
              : ZoneWordLine(zone: zone, note: when),
      picture: night != null || latest == null
          ? null
          : scale != null
              ? ZoneBar(scale, value!, named: false, height: 6, knob: 13)
              : _picture(tone, latest),
      below: night != null && night.staged ? _SleepMini(night) : null,
      onTap: metric == HealthMetric.bloodPressure
          ? () => openPressureScreen(context)
          : (granted ? () => showHealthDetail(context, metric) : () => _allow(metric)),
    );
  }

  Widget? _picture(Color tone, Vital latest) {
    if (metric.summed) {
      final week = fit.healthSeries(metric, 7);
      return week.whereType<double>().length < 2 ? null : _WeekBars(week, tone);
    }
    final readings = fit.readingsOn(metric, latest.at);
    final series = readings.length > 1
        ? [for (final v in thinReadings(readings, 60)) healthShown(metric, v)]
        : [for (final v in fit.healthSeries(metric, 14)) if (v != null) healthShown(metric, v)];
    return series.length < 2 ? null : Sparkline(values: series, height: 16, color: tone);
  }
}

class _SleepMini extends StatelessWidget {
  const _SleepMini(this.night);

  final SleepNight night;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SleepStageBar(night: night),
      const SizedBox(height: 10),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(children: [
          for (final (i, s) in kSleepOrder.indexed) ...[
            if (i > 0) const SizedBox(width: 12),
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: sleepStageColor(gc, s), shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(sleepStageName(s), style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textSecondary)),
            const SizedBox(width: 4),
            Text(sleepTime(night.minutesOf(s)), style: AppTheme.f(11.5, weight: FontWeight.w800, color: gc.text)),
          ],
        ]),
      ),
    ]);
  }
}

class _StepsRow extends StatelessWidget {
  const _StepsRow();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tone = healthTone(gc, HealthGroup.activity);
    final today = fit.stepsToday;
    return _Row(
      icon: PhosphorIconsRegular.footprints,
      tone: tone,
      name: t.homeCardSteps,
      value: stepCount(today),
      unit: '',
      under: ZoneWordLine(note: t.stepsOfGoal(stepCount(fit.stepsGoal))),
      picture: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          height: 6,
          width: double.infinity,
          child: ColoredBox(
            color: gc.bgRaised2,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: (today / fit.stepsGoal).clamp(0.0, 1.0),
                heightFactor: 1,
                child: DecoratedBox(decoration: BoxDecoration(color: tone, borderRadius: BorderRadius.circular(6))),
              ),
            ),
          ),
        ),
      ),
      onTap: () => showStepsSheet(context),
    );
  }
}

Future<void> _allow(HealthMetric m) async {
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
              Text(t.healthPickTitle, textAlign: TextAlign.center, style: AppTheme.f(19, color: gc.text)),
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
          row(PhosphorIconsRegular.heartbeat, t.healthLinkHeart, t.healthLinkHeartHint, fit.hcHeart, fit.setHcHeart),
          Divider(height: 1, thickness: 1, color: gc.border.withValues(alpha: 0.6), indent: 14, endIndent: 14),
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
