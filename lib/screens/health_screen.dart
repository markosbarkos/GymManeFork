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
import '../widgets/nutrition_art.dart' show CalorieRing;
import '../widgets/ready_card.dart';
import '../widgets/sleep_graph.dart' show sleepStageColor;
import '../widgets/steps_card.dart';
import '../widgets/ui_kit.dart';
import '../widgets/vital_sheet.dart';
import '../widgets/vital_zones.dart';
import 'pressure_screen.dart';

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
    final ready = fit.readyToday;
    final body = [for (final m in _body) if (shown.contains(m)) m];
    final moves = [for (final m in _moves) if (shown.contains(m)) m];
    final cards = <Widget>[
      if (calls) const BandCard(),
      if (shown.isEmpty && !fit.xiaomiOn)
        BigChoice(t.healthUseConnect, icon: PhosphorIconsRegular.heartbeat, main: true, onTap: () async {
          if (!await fit.allowAllHealth()) await HealthSteps.openSettings();
        }),
      if (ready != null) ReadyDoor(ready),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (shown.contains(HealthMetric.sleep)) ...[
            Expanded(child: _SleepTile()),
            const SizedBox(width: 10),
          ],
          Expanded(child: _MuscleTile()),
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

typedef ReadyFace = ({String line, double pct, String? score, String? of, Color color});

ReadyFace readyFace(GymColors gc, ReadyToday today) {
  final r = today.score;
  if (r != null) {
    return (line: readyCallName(r.call), pct: r.score / 100, score: '${r.score}', of: null, color: readyTone(gc, r.call));
  }
  final need = today.base < ReadyRange.minBase;
  final (have, of) = need ? (today.base, ReadyRange.minBase) : (today.week, ReadyRange.minWeek);
  if (today.sleep == null) return (line: t.readyNoSleep, pct: 0, score: null, of: null, color: gc.textTertiary);
  return (line: t.readyLearning, pct: have / of, score: '$have', of: t.ofNights(of), color: gc.textTertiary);
}

class ReadyRing extends StatelessWidget {
  const ReadyRing(this.face, {super.key, this.size = 112});

  final ReadyFace face;
  final double size;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return CalorieRing(
      pct: face.pct,
      size: size,
      stroke: size * 0.085,
      color: face.color,
      solid: true,
      child: face.score == null
          ? Icon(PhosphorIconsRegular.moon, size: size * 0.3, color: gc.textTertiary)
          : Column(mainAxisSize: MainAxisSize.min, children: [
              Text(face.score!,
                  style: AppTheme.f(size * 0.36, weight: FontWeight.w900, color: gc.text, height: 1.05)),
              if (face.of != null)
                SizedBox(
                  width: size * 0.62,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(face.of!,
                        style: AppTheme.f(12, weight: FontWeight.w700, color: gc.textSecondary, height: 1.2)),
                  ),
                ),
            ]),
    );
  }
}

class ReadyDoor extends StatelessWidget {
  const ReadyDoor(this.today, {super.key});

  final ReadyToday today;

  @override
  Widget build(BuildContext context) {
    final face = readyFace(context.gc, today);
    return Semantics(
      button: true,
      label: '${t.readyTitle}, ${face.line}${face.score == null ? '' : ', ${face.score}'}',
      excludeSemantics: true,
      child: Pressable(
        scale: 0.98,
        onTap: () => fit.pushRoute('ready'),
        child: LookCard(
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  LookTitle(t.readyTitle),
                  const SizedBox(height: 3),
                  Row(children: [
                    Flexible(
                      child: Text(face.line,
                          style: AppTheme.f(16.5, weight: FontWeight.w800, color: Place.train.ink, height: 23 / 16.5)),
                    ),
                    const SizedBox(width: 6),
                    Icon(PhosphorIconsBold.caretRight, size: 14, color: Place.train.ink),
                  ]),
                ]),
              ),
            ),
            Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: ReadyRing(face)),
          ]),
        ),
      ),
    );
  }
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
          Text(healthWhen(last.day), style: AppTheme.f(13, weight: FontWeight.w700, color: gc.textSecondary)),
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

class _MuscleTile extends StatelessWidget {
  const _MuscleTile();

  @override
  Widget build(BuildContext context) => _Tile(
        place: Place.train,
        icon: PhosphorIconsRegular.person,
        label: t.muscles,
        onTap: fit.goRecovery,
        children: [
          const SizedBox(height: 12),
          Expanded(child: Center(child: FittedBox(child: MiniTints(restTints(), height: 120)))),
        ],
      );
}

Place placeOf(HealthMetric? m) => switch (m) {
      HealthMetric.heartRate || HealthMetric.restingHr || HealthMetric.bloodPressure => Place.heart,
      HealthMetric.stress ||
      HealthMetric.spo2 ||
      HealthMetric.hrv ||
      HealthMetric.respiration ||
      HealthMetric.temperature =>
        Place.calm,
      HealthMetric.sleep => Place.sleep,
      HealthMetric.activeKcal => Place.food,
      _ => Place.train,
    };

typedef _Reading = ({String value, String unit, String? note, Color? tone});

class _Vitals extends StatelessWidget {
  const _Vitals({required this.body, required this.moves});

  final List<HealthMetric> body;
  final List<HealthMetric> moves;

  _Reading _read(GymColors gc, HealthMetric m) {
    final latest = fit.vital(m);
    if (!fit.healthAllowed(m)) return (value: '—', unit: '', note: t.healthAllow, tone: placeOf(m).ink);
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
