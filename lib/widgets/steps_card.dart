import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../screens/trend_screen.dart';
import '../services/health_metrics.dart';
import '../services/health_steps.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'entrance.dart';
import 'glass.dart';
import 'health_cards.dart';
import 'nutrition_art.dart';
import 'ui_kit.dart';

String stepCount(int n) => groupedInt(n);

String stepsSource() => fit.stepsWaiting
    ? t.stepsPhoneForNow
    : fit.stepsFromBand(todayDate())
        ? t.stepsFromBand
        : t.stepsFromPhone;

class StepsCard extends StatelessWidget {
  const StepsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final granted = fit.stepsAccess == HealthAccess.granted;
    return Pressable(
      onTap: granted ? () => showStepsSheet(context) : fit.askStepsAccess,
      child: SoftCard(
        radius: 22,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: granted ? _counts(gc) : _locked(gc),
      ),
    );
  }

  Widget _locked(GymColors gc) {
    return Row(
      children: [
        Icon(PhosphorIconsRegular.footprints, size: 19, color: gc.accent),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.stepsNoAccess, style: AppTheme.f(14.5, color: gc.text)),
              const SizedBox(height: 2),
              Text(health(t.stepsGrant),
                  style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary)),
            ],
          ),
        ),
        Icon(PhosphorIconsBold.caretRight, size: 14, color: gc.textTertiary),
      ],
    );
  }

  Widget _counts(GymColors gc) {
    final today = fit.stepsToday;
    final goal = fit.stepsGoal;
    final pct = (today / goal).clamp(0.0, 1.0);
    final days = fit.stepsWeekDays;
    final counts = [for (final d in days) fit.stepsOnDay(d)];
    final top = [goal, ...counts].reduce((a, b) => a > b ? a : b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FitText(t.stepsToday.toUpperCase(),
                  style: AppTheme.f(9.5,
                      weight: FontWeight.w600, color: gc.textTertiary, letterSpacing: 0.9)),
              const SizedBox(height: 6),
              Ltr(child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: RollIn(stepCount(today),
                          style: AppTheme.f(23, weight: FontWeight.w800, color: gc.text)),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(t.stepsOfGoal(stepCount(goal)),
                      style: AppTheme.f(11, weight: FontWeight.w600, color: gc.textSecondary)),
                ],
              )),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: SizedBox(
                  height: 5,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      Positioned.fill(child: ColoredBox(color: gc.bgRaised2)),
                      FractionallySizedBox(
                        widthFactor: pct,
                        heightFactor: 1,
                        child: ColoredBox(color: gc.ember),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < days.length; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              _bar(gc, days[i], counts[i], top, i == days.length - 1),
            ],
          ],
        ),
      ],
    );
  }

  Widget _bar(GymColors gc, DateTime day, int n, int top, bool today) {
    final reached = n >= fit.stepsGoal;
    final h = n <= 0 ? 3.0 : (34 * n / top).clamp(3.0, 34.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: h,
          decoration: BoxDecoration(
            color: reached ? gc.ember : (today ? gc.accent : gc.mutedFill),
            borderRadius: BorderRadius.circular(100),
          ),
        ),
        const SizedBox(height: 6),
        Text(t.weekdayInitial(day.weekday),
            style: AppTheme.f(9,
                weight: FontWeight.w700, color: today ? gc.text : gc.textTertiary)),
      ],
    );
  }
}

void openStepsTrend(BuildContext context) {
  final days = fit.healthLastDays(HealthState.healthKept);
  final points = [
    for (final d in days)
      if (fit.stepsOnDay(d) case final n when n > 0) (date: d, value: n.toDouble()),
  ];
  final kept = points.isEmpty ? 0 : daysBetween(points.first.date, days.last) + 1;
  openTrendScreen(
    context,
    title: t.homeCardSteps,
    subtitle: health(t.healthSource),
    ranges: [7, 30, if (kept > 30) 90, if (kept > 90) 365],
    series: [
      TrendSeries(
        name: t.homeCardSteps,
        unit: '',
        points: points,
        format: (v) => stepCount(v.round()),
        judged: false,
        daily: true,
        running: true,
        color: healthTone(context.gc, HealthGroup.activity),
      ),
    ],
  );
}

void showStepsSheet(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ListenableBuilder(listenable: fit, builder: (context, _) => const _StepsSheet()),
    );

class _StepsSheet extends StatelessWidget {
  const _StepsSheet();

  Widget _goal(GymColors gc, Color tone, List<int> counts) {
    void change(int by) {
      HapticFeedback.selectionClick();
      fit.setStepsGoal(fit.stepsGoal + by);
    }

    final walked = counts.where((n) => n > 0).length;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Icon(PhosphorIconsFill.flag, size: 18, color: tone),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.stepsGoal, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
            if (walked > 0) ...[
              const SizedBox(height: 1),
              Text(t.stepsGoalHit(counts.where((n) => n >= fit.stepsGoal).length, walked),
                  style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.3)),
            ],
          ]),
        ),
        const SizedBox(width: 8),
        StepperControl(
          value: stepCount(fit.stepsGoal),
          minWidth: 52,
          gap: 6,
          onDec: () => change(-500),
          onInc: () => change(500),
        ),
      ]),
    );
  }

  Widget _point(GymColors gc, IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 16, color: gc.textTertiary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text,
                style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tone = healthTone(gc, HealthGroup.activity);
    final today = todayDate();
    final worn = fit.stepsFromBand(today);
    final week = fit.stepsWeekDays;
    final counts = [for (final d in week) fit.stepsOnDay(d)];
    return AppSheet(children: [
      SheetTitle(t.homeCardSteps, subtitle: '${healthWhen(today)} · ${stepsSource()}'),
      const SizedBox(height: 14),
      Ltr(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(stepCount(fit.stepsToday),
                  style: AppTheme.f(48, weight: FontWeight.w800, color: gc.text, height: 1.05, letterSpacing: -1)),
              const SizedBox(width: 6),
              Text(t.stepsOfGoal(stepCount(fit.stepsGoal)),
                  style: AppTheme.f(16, weight: FontWeight.w600, color: gc.textSecondary)),
            ],
          ),
        ),
      ),
      if (counts.where((n) => n > 0).length > 1) ...[
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: SectionLabel(t.healthLast7)),
          FullViewChip(onTap: () => openStepsTrend(context)),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(20)),
          child: ValueLineChart(
            values: [for (final n in counts) n > 0 ? n.toDouble() : null],
            labels: [for (final d in week) t.weekdayInitial(d.weekday)],
            format: (v) => stepCount(v.round()),
            color: tone,
            goal: fit.stepsGoal.toDouble(),
            highlight: 6,
            height: 150,
          ),
        ),
      ],
      const SizedBox(height: 14),
      _goal(gc, tone, counts),
      const SizedBox(height: 18),
      _point(gc, PhosphorIconsRegular.watch,
          fit.stepsWaiting ? t.stepsInfoForNow : (worn ? t.stepsInfoBand : t.stepsInfoPhone)),
      _point(gc, PhosphorIconsRegular.deviceMobile, t.stepsInfoLocal),
      _point(gc, PhosphorIconsRegular.toggleLeft, health(t.stepsInfoOff)),
      const SizedBox(height: 10),
      if (fit.stepsOn && !worn) ...[
        Center(
          child: GhostButton(label: t.openBandApp, icon: PhosphorIconsRegular.watch, onTap: HealthSteps.openBand),
        ),
        const SizedBox(height: 12),
      ],
      if (fit.stepsAvailable) ...[
        Center(
          child: GhostButton(
              label: t.stepsManage, icon: PhosphorIconsRegular.shieldCheck, onTap: HealthSteps.openSettings),
        ),
        const SizedBox(height: 12),
      ],
      PrimaryButton(label: t.done, onTap: () => Navigator.of(context).pop()),
    ]);
  }
}
