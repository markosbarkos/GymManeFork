import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/desktop.dart';
import '../l10n/l10n.dart';
import '../models/sleep_night.dart';
import '../services/health_metrics.dart';
import '../services/health_steps.dart';
import '../services/host.dart';
import '../services/vital_scale.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/band_sheet.dart';
import '../widgets/body_map.dart';
import '../widgets/entrance.dart';
import '../widgets/health_cards.dart';
import '../widgets/look_kit.dart';
import '../widgets/muscle_rest_card.dart';
import '../widgets/sleep_graph.dart' show sleepStageColor;
import '../widgets/steps_card.dart';
import '../widgets/tones.dart';
import '../widgets/ui_kit.dart';
import '../widgets/vital_sheet.dart';
import '../widgets/vital_zones.dart';
import 'pressure_screen.dart';
import 'usual_screen.dart';

const _body = [
  HealthMetric.heartRate,
  HealthMetric.restingHr,
  HealthMetric.stress,
  HealthMetric.spo2,
  HealthMetric.hrv,
  HealthMetric.respiration,
  HealthMetric.bloodPressure,
  HealthMetric.temperature,
];

const _moves = [HealthMetric.distance, HealthMetric.floors, HealthMetric.elevation, HealthMetric.activeKcal];

class HealthScreen extends StatelessWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final wide = DesktopScope.of(context);
    final shown = fit.healthMetrics;
    final banded = onAndroid || fit.bandSources.isNotEmpty;
    final calls = banded && bandCalls;
    final lines = fit.nightLines, sleeps = shown.contains(HealthMetric.sleep);
    final body = [
      for (final m in _body)
        if (shown.contains(m) || m == HealthMetric.bloodPressure && fit.healthLatest(m) != null) m,
    ];
    final moves = [for (final m in _moves) if (shown.contains(m)) m];
    final cards = <Widget>[
      if (calls) const BandCard(),
      if (shown.isEmpty && !fit.xiaomiOn)
        BigChoice(t.healthUseConnect, icon: PhosphorIconsRegular.heartbeat, main: true, onTap: () async {
          if (!await fit.allowAllHealth()) await HealthSteps.openSettings();
        }),
      MuscleGlance(),
      if (sleeps || lines.isNotEmpty)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (sleeps) Expanded(child: _SleepTile()),
            if (sleeps && lines.isNotEmpty) const SizedBox(width: 10),
            if (lines.isNotEmpty) Expanded(child: _UsualTile(lines)),
          ]),
        ),
      if (body.isNotEmpty || moves.isNotEmpty || fit.stepsOn) _Vitals(body: body, moves: moves),
      if (shown.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(t.vitalNotMedical,
              textAlign: TextAlign.center,
              style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.textTertiary)),
        ),
    ];
    return RiseScope(
      id: 'health',
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: gc.accent,
          backgroundColor: gc.bgRaised2,
          onRefresh: () => fit.freshen(asked: true),
          child: ListView(
            key: const PageStorageKey('health'),
            physics: const AlwaysScrollableScrollPhysics(),
            clipBehavior: Clip.none,
            padding: wide ? const EdgeInsets.fromLTRB(32, 30, 32, 48) : const EdgeInsets.fromLTRB(12, 12, 12, 112),
            children: riseAll([
              for (final (i, part) in [
                TabHead(t.healthTitle, note: banded ? null : healthUpdatedLine(), keys: [
                  if (banded && !calls) _BandKey(),
                  TopKey(PhosphorIconsRegular.slidersHorizontal,
                      label: t.healthPickTitle, onTap: () => showHealthPicker(context)),
                ]),
                ...cards,
              ].indexed) ...[
                if (i > 0) const SizedBox(height: 10),
                Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 620), child: part)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class _BandKey extends StatelessWidget {
  const _BandKey();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final (line, tone) = bandStatus(gc);
    return TopKey(
      PhosphorIconsRegular.watch,
      label: '${t.bandTitle}, $line',
      onTap: () => showBandSheet(context),
      child: Stack(clipBehavior: Clip.none, children: [
        Icon(PhosphorIconsRegular.watch, size: 24, color: gc.text),
        PositionedDirectional(end: -3, top: -1, child: PulseDot(tone, busy: bandBusy)),
      ]),
    );
  }
}

class MuscleGlance extends StatelessWidget {
  const MuscleGlance({super.key});

  static const _most = 3;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final now = DateTime.now();
    final slots = fit.trainSlots(TrainSpan.week);
    final times = fit.muscleSecondsFrom(slots.first.from, slots.last.to).entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final fresh = <String>[], resting = <String>[];
    var done = 1.0;
    for (final row in fit.restRows(now: now)) {
      (row.rest == null ? fresh : resting).addAll(row.muscles);
      done = math.min(done, row.rest?.done(now) ?? 1);
    }
    return Semantics(
      button: true,
      child: Pressable(
        scale: 0.98,
        onTap: fit.goRecovery,
        child: LookCard(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: LookTitle(t.muscles)),
                    const SizedBox(width: 6),
                    Icon(PhosphorIconsBold.caretRight, size: 14, color: Place.train.ink),
                  ]),
                  if (times.isNotEmpty)
                    _line(gc, null, t.mostThisWeek, listOfMuscles(times.take(_most).map((e) => e.key))),
                  if (resting.isNotEmpty) _line(gc, restColor(done), t.restingTab, muscleNames(resting, first: _most)),
                  if (fresh.isNotEmpty) _line(gc, readyMuscle, t.freshWord, muscleNames(fresh, first: _most)),
                ]),
              ),
              const SizedBox(width: 14),
              MiniTints(restTints(), height: MediaQuery.sizeOf(context).width < 390 ? 124 : 150),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _line(GymColors gc, Color? color, String label, String names) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (color != null) ...[
              Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 7),
            ],
            Expanded(
              child: FitText(label, style: AppTheme.f(13, weight: FontWeight.w700, color: gc.textSecondary)),
            ),
          ]),
          const SizedBox(height: 2),
          Text(names,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.f(15.5, weight: FontWeight.w800, color: gc.text, height: 1.25)),
        ]),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.place, required this.icon, required this.label, required this.onTap, required this.children});

  final Place place;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: Pressable(
          scale: 0.97,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 176),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: place.card, borderRadius: BorderRadius.circular(36)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, size: 19, color: place.ink),
                const SizedBox(width: 8),
                Expanded(child: FitText(label, style: AppTheme.f(16, weight: FontWeight.w800, color: place.ink))),
              ]),
              ...children,
            ]),
          ),
        ),
      );
}

class _SleepTile extends StatelessWidget {
  const _SleepTile();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    const m = HealthMetric.sleep;
    final last = fit.lastNight;
    final granted = fit.healthAllowed(m);
    final now = last != null && last.day == todayDate();
    return _Tile(
      place: Place.sleep,
      icon: PhosphorIconsRegular.moon,
      label: t.healthSleep,
      onTap: () => granted ? showHealthDetail(context, m) : allowHealth(m),
      children: [
        const SizedBox(height: 8),
        if (last == null)
          Text(granted ? vitalEmpty(m) : t.healthAllow,
              style: AppTheme.f(15, weight: FontWeight.w700, color: gc.textSecondary))
        else
          FitText(hoursText(last.night.totalMinutes),
              style: AppTheme.f(24, weight: FontWeight.w800, color: gc.text, height: 1.15)),
        if (last != null && !now)
          Text(healthWhen(last.day), style: AppTheme.f(13, weight: FontWeight.w700, color: gc.textSecondary))
        else if (fit.sleptLess case final less?)
          Text(t.lessThanUsual(hoursText(less)),
              style: AppTheme.f(13, weight: FontWeight.w700, color: gc.textSecondary)),
        const Spacer(),
        const SizedBox(height: 14),
        if (last != null && last.night.staged)
          SizedBox(
            height: 56,
            width: double.infinity,
            child: CustomPaint(painter: _LanesPainter(last.night, gc)),
          ),
      ],
    );
  }
}

class _LanesPainter extends CustomPainter {
  _LanesPainter(this.night, this.gc);

  final SleepNight night;
  final GymColors gc;

  static const _lanes = [SleepStage.awake, SleepStage.rem, SleepStage.light, SleepStage.deep];

  @override
  void paint(Canvas canvas, Size size) {
    final whole = night.end.difference(night.start).inSeconds;
    if (whole <= 0) return;
    final step = size.height / _lanes.length, high = step * 0.72;
    for (final p in night.parts) {
      final lane = _lanes.indexOf(p.stage == SleepStage.asleep ? SleepStage.light : p.stage);
      final from = p.start.difference(night.start).inSeconds / whole * size.width;
      final to = p.end.difference(night.start).inSeconds / whole * size.width;
      final box = Rect.fromLTRB(from, lane * step + (step - high) / 2, math.max(to, from + 3), lane * step + (step + high) / 2);
      canvas.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(math.min(4, box.width / 2))),
          Paint()..color = sleepStageColor(gc, p.stage));
    }
  }

  @override
  bool shouldRepaint(_LanesPainter old) => old.night != night || old.gc != gc;
}

class _UsualTile extends StatelessWidget {
  const _UsualTile(this.lines);

  final List<NightLine> lines;

  static const _shown = [NightPart.total, NightPart.resting, NightPart.hrv, NightPart.stress];

  @override
  Widget build(BuildContext context) => _Tile(
        place: Place.calm,
        icon: PhosphorIconsRegular.arrowsHorizontal,
        label: t.yourUsual,
        onTap: () => fit.pushRoute('usual'),
        children: [
          const SizedBox(height: 6),
          for (final l in lines)
            if (_shown.contains(l.part))
              Expanded(
                child: Row(children: [
                  Icon(healthIcon(metricOf(l.part)),
                      size: 16, color: placeOf(metricOf(l.part)).ink, semanticLabel: nightPartName(l.part)),
                  const SizedBox(width: 9),
                  Expanded(child: UsualBar(l, height: 11, behind: Place.calm.card)),
                ]),
              ),
        ],
      );
}

typedef _Reading = ({String value, String unit, String? note, Color? tone});

class _Vitals extends StatelessWidget {
  const _Vitals({required this.body, required this.moves});

  final List<HealthMetric> body;
  final List<HealthMetric> moves;

  _Reading _read(GymColors gc, HealthMetric m) {
    final latest = fit.vital(m);
    if (latest == null && !fit.healthAllowed(m)) {
      return (value: '—', unit: '', note: t.healthAllow, tone: placeOf(m).ink);
    }
    if (latest == null) return (value: '—', unit: '', note: null, tone: null);
    final zone = m == HealthMetric.stress
        ? null
        : vitalScale(m, dayOf(latest.at))?.zoneOf(zoneValue(m, latest.values.first));
    final off = zone != null && (zone.tone == ZoneTone.watch || zone.tone == ZoneTone.alert);
    final old = dayOf(latest.at) != todayDate();
    return (
      value: healthValue(m, latest.values),
      unit: healthUnit(m),
      note: old ? healthWhen(latest.at) : (off ? zoneName(zone.word) : null),
      tone: off && !old ? zoneColor(gc, zone.tone) : null,
    );
  }

  void _open(BuildContext context, HealthMetric m) {
    if (m == HealthMetric.bloodPressure) {
      openPressureScreen(context);
    } else if (fit.healthAllowed(m)) {
      showHealthDetail(context, m);
    } else {
      allowHealth(m);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final side = [
      if (fit.stepsOn)
        fit.stepsReady || !fit.stepsAvailable
            ? _move(gc, PhosphorIconsRegular.footprints, Place.train, t.homeCardSteps, stepCount(fit.stepsToday), '',
                () => showStepsSheet(context))
            : _move(gc, PhosphorIconsRegular.footprints, Place.train, t.homeCardSteps, '—', '', fit.askStepsAccess,
                t.healthAllow),
      for (final m in moves)
        () {
          final r = _read(gc, m);
          return _move(gc, healthIcon(m), placeOf(m), healthName(m), r.value, r.unit, () => _open(context, m), r.note);
        }(),
    ];
    final left = Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 10, 6),
      decoration: BoxDecoration(color: softFill(gc), borderRadius: BorderRadius.circular(32)),
      child: Column(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        for (final m in body) _row(context, gc, m, _read(gc, m)),
      ]),
    );
    final right = Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      child: Column(mainAxisAlignment: MainAxisAlignment.spaceAround, children: side),
    );
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(42)),
      child: body.isEmpty || side.isEmpty
          ? (body.isEmpty ? right : left)
          : IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(flex: 28, child: left),
                Expanded(flex: 20, child: right),
              ]),
            ),
    );
  }

  Widget _figure(GymColors gc, String value, String unit) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          RollIn(value, style: AppTheme.f(21, weight: FontWeight.w800, color: gc.text, height: 1.2)),
          if (unit.isNotEmpty) ...[
            const SizedBox(width: 5),
            Text(unit, style: AppTheme.f(13, weight: FontWeight.w700, color: gc.textSecondary)),
          ],
        ]),
      );

  Widget _label(GymColors gc, String name, String? note, Color? tone) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(children: [
          Text(name, style: AppTheme.f(13, weight: FontWeight.w700, color: gc.textSecondary, height: 1.25)),
          if (note != null) ...[
            const SizedBox(width: 6),
            Text(note, style: AppTheme.f(13, weight: FontWeight.w800, color: tone ?? gc.textTertiary, height: 1.25)),
          ],
        ]),
      );

  Widget _row(BuildContext context, GymColors gc, HealthMetric m, _Reading r) => Semantics(
        button: true,
        child: Pressable(
          scale: 0.97,
          onTap: () => _open(context, m),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Row(children: [
              Icon(healthIcon(m), size: 24, color: placeOf(m).ink),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_label(gc, vitalName(m), r.note, r.tone), _figure(gc, r.value, r.unit)],
                ),
              ),
            ]),
          ),
        ),
      );

  Widget _move(GymColors gc, IconData icon, Place place, String name, String value, String unit, VoidCallback onTap,
          [String? note]) =>
      Semantics(
        button: true,
        child: Pressable(
          scale: 0.97,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: SizedBox(
              width: double.infinity,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, size: 24, color: place.ink),
                const SizedBox(height: 3),
                _figure(gc, value, unit),
                _label(gc, name, note, null),
              ]),
            ),
          ),
        ),
      );
}
