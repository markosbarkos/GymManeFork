import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/workout.dart';
import '../services/health_metrics.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'band_sheet.dart';
import 'day_graph.dart';
import 'health_cards.dart';
import 'ui_kit.dart';
import 'vital_sheet.dart';

class WorkoutHeart extends StatefulWidget {
  const WorkoutHeart(this.session, {super.key});

  final LoggedSession session;

  static bool has(LoggedSession s) => s.hrAvg != null;

  @override
  State<WorkoutHeart> createState() => _WorkoutHeartState();
}

class _WorkoutHeartState extends State<WorkoutHeart> {
  static const _heart = HealthMetric.heartRate;
  VitalReading? _picked;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(WorkoutHeart old) {
    super.didUpdateWidget(old);
    if (old.session == widget.session) return;
    _picked = null;
    _load();
  }

  void _load() {
    final s = widget.session;
    if (WorkoutHeart.has(s)) fit.loadReadings(_heart, s.day, s.date);
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc, s = widget.session;
    final tone = healthTone(gc, HealthGroup.heart);
    final readings = fit.readingsDuring(_heart, s.day, s.date);
    final graph = readings.length > 2;
    final most = !graph ? null : readings.reduce((a, b) => b.value > a.value ? b : a);
    final top = most?.value.round() == s.hrMax ? most : null;
    final picked = _picked == null || !graph ? null : nearestReading(readings, _picked!.at);
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(PhosphorIconsFill.heartbeat, size: 17, color: tone),
          const SizedBox(width: 8),
          Expanded(
            child: Text(t.healthHeartRate, style: AppTheme.f(16, weight: FontWeight.w800, color: gc.text)),
          ),
          if (s.bandHeart)
            Text(t.bandTitle, style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textTertiary)),
        ]),
        AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !graph
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: DayGraph(
                    day: s.day,
                    until: s.date,
                    readings: readings,
                    picked: picked ?? top,
                    color: tone,
                    format: (v) => healthNumber(_heart, v),
                    height: 140,
                    onPick: (r) => setState(() => _picked = r),
                  ),
                ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: FactTile(t.vitalAverage, '${s.hrAvg}', note: t.healthBpm)),
            const SizedBox(width: 8),
            Expanded(
              child: FactTile(
                t.healthHigh,
                '${s.hrMax ?? s.hrAvg}',
                note: t.healthBpm,
                onTap: top == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        setState(() => _picked = top);
                      },
              ),
            ),
            if (s.kcal case final kcal?) ...[
              const SizedBox(width: 8),
              Expanded(
                child: FactTile(sentenceCase(t.kcalLabel), '${fit.energyOf(kcal)}', note: fit.energyUnit),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}

class HeartComing extends StatelessWidget {
  const HeartComing({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final tone = healthTone(gc, HealthGroup.heart);
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
      child: Row(children: [
        Icon(PhosphorIconsFill.heartbeat, size: 17, color: tone),
        const SizedBox(width: 8),
        Expanded(
          child: Text(t.workoutHeartComing, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
        ),
        PulseDot(tone, busy: true),
      ]),
    );
  }
}
