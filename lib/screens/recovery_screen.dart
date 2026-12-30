import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/desktop.dart';
import '../l10n/l10n.dart';
import '../models/recovery.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/body_map.dart';
import '../widgets/dialogs.dart';
import '../widgets/entrance.dart';
import '../widgets/glass.dart';
import '../widgets/line_tile.dart';
import '../widgets/look_kit.dart';
import '../widgets/muscle_rest_card.dart';
import '../widgets/recovery_art.dart';
import '../widgets/rolling_text.dart';
import '../widgets/ruler_picker.dart';
import '../widgets/tones.dart';
import '../widgets/ui_kit.dart';
import '../widgets/when_row.dart';
import 'progress_screen.dart' show showBodyMapHelp, showMuscleTime;
import 'recovery_player.dart';

export 'recovery_player.dart' show showBreathSheet;

String recoveryKindDesc(String kind) => switch (kind) {
      'sauna' => t.recoveryDescSauna,
      'cold' => t.recoveryDescCold,
      'contrast' => t.recoveryDescContrast,
      _ => t.recoveryDescBreath,
    };

String _minutes(int sec) => sec < 60 ? clockOf(sec) : '${(sec / 60).round()} min';

String _temp(double c) => fit.isLb ? '${(c * 9 / 5 + 32).round()} °F' : '${c.round()} °C';

String recoveryDetail(RecoveryEntry e) {
  final parts = <String>[
    if (e.kind == 'contrast') ...[
      '${_minutes(e.sec)} ${t.recoveryHeat.toLowerCase()}',
      '${_minutes(e.coldSec)} ${t.recoveryCold.toLowerCase()}',
    ] else if (e.kind == 'cold')
      clockOf(e.sec)
    else
      _minutes(e.sec),
    if (e.tempC != null) _temp(e.tempC!),
    if (e.rounds > 1) t.recoveryRoundsCount(e.rounds),
    if (e.pattern case final p?) breathName(p),
    if (e.bestHold > 0) t.recoveryBestHold(clockOf(e.bestHold)),
    if (e.feel case final f?) '$f/5',
  ];
  return parts.join(' · ');
}

class RecoveryScreen extends StatefulWidget {
  const RecoveryScreen({super.key});

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  bool _trained = false;
  String? _muscle;

  @override
  Widget build(BuildContext context) {
    final wide = DesktopScope.of(context);
    final past = fit.recoveryRecent.length;
    final under = <Widget>[
      if (fit.recoveryOn) const _KindRow(),
      NavTile(
        icon: PhosphorIconsBold.personSimpleTaiChi,
        color: Tone.green.color,
        label: t.recoveryStretches,
        onTap: () {
          fit.clearExFilters();
          fit.setKindFilter('stretch');
          fit.goExercises();
        },
      ),
      if (fit.recoveryOn && past > 0)
        NavTile(
          icon: PhosphorIconsBold.clockCounterClockwise,
          color: Tone.orange.color,
          label: t.recoveryPast,
          note: '$past',
          onTap: () => showRecoveryPast(context),
        ),
    ];
    return SafeArea(
      bottom: false,
      child: RiseScope(
        id: 'recovery',
        child: LayoutBuilder(
          builder: (context, room) => ListView(
            key: const PageStorageKey('recovery'),
            clipBehavior: Clip.none,
            padding: wide ? const EdgeInsets.fromLTRB(32, 30, 32, 48) : const EdgeInsets.fromLTRB(12, 8, 12, 40),
            children: riseAll([
              _center(Row(children: [
                TopKey(PhosphorIconsRegular.caretLeft, size: 22, label: t.back, onTap: fit.popRoute),
                const Spacer(),
                TopKey(PhosphorIconsRegular.question,
                    label: t.bodyMapHelp,
                    onTap: () => _trained ? showBodyMapHelp(context, null) : showRestColours(context)),
              ])),
              const SizedBox(height: 8),
              _center(SizedBox(height: math.max(430, room.maxHeight - 66 - 138), child: _card(context))),
              for (final card in under) ...[const SizedBox(height: 10), _center(card)],
            ]),
          ),
        ),
      ),
    );
  }

  Widget _center(Widget child) =>
      Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child));

  Widget _card(BuildContext context) {
    final gc = context.gc;
    final now = DateTime.now();
    final rows = fit.restRows(now: now);
    final resting = rows.fold(0, (n, r) => n + (r.rest == null ? 0 : r.muscles.length));
    final slots = fit.trainSlots(TrainSpan.week);
    final times = fit.muscleSecondsFrom(slots.first.from, slots.last.to);
    final top = times.values.fold(0.0, math.max);
    return LookCard(
      child: Column(children: [
        CardHead(t.muscles,
            line: _trained ? t.trainedWeek : (resting == 0 ? t.allRestedLine : t.stillRestingLine(resting))),
        const SizedBox(height: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              child: BodyTintMap(
                tints: _trained
                    ? {
                        for (final e in times.entries)
                          if (e.value > 0) e.key: heatBlend(gc, e.value / top),
                      }
                    : restTints(),
                outline: _muscle,
                onTap: (id) {
                  HapticFeedback.selectionClick();
                  setState(() => _muscle = _muscle == id ? null : id);
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        _about(context, gc, rows, times, now),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: LookSeg(
            [(false, t.restingTab), (true, t.trainedTab)],
            value: _trained,
            onPick: (v) => setState(() => _trained = v),
          ),
        ),
      ]),
    );
  }

  Widget _about(BuildContext context, GymColors gc, List<RestRow> rows, Map<String, double> times, DateTime now) {
    final id = _muscle;
    final row = id == null ? rows.last : rows.firstWhere((r) => r.muscles.contains(id));
    final resting = [for (final r in rows) if (r.rest != null) ...r.muscles];
    final minutes = id == null ? 0 : ((times[id] ?? 0) / 60).round();
    final (String name, String line, VoidCallback open) = _trained
        ? id == null
            ? (
                t.muscleGoalsAll,
                times.values.every((v) => v <= 0) ? t.notThisWeek : t.tapMuscle,
                () => showMuscleTime(context, TrainSpan.week)
              )
            : (
                t.muscle(id),
                minutes > 0 ? t.minThisWeek(minutes) : t.notThisWeek,
                () => showMuscleTime(context, TrainSpan.week)
              )
        : (
            id != null ? t.muscle(id) : muscleNames(resting.isEmpty ? row.muscles : resting),
            row.rest == null ? (id == null ? t.colourRested : t.restedWord) : restWhen(row.rest!.ready, now),
            () => id == null && rows.length > 2 ? showRestList(context) : showMuscleRest(context, row)
          );
    return Semantics(
      button: true,
      liveRegion: true,
      child: Pressable(
        scale: 0.98,
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FitText(name, style: AppTheme.f(18.5, weight: FontWeight.w800, color: gc.text, height: 1.25)),
                Text(line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.textSecondary, height: 1.4)),
              ]),
            ),
            Icon(PhosphorIconsBold.caretRight, size: 15, color: gc.textTertiary),
          ]),
        ),
      ),
    );
  }
}

Future<void> showRestColours(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) => AppSheet(children: [
        SheetTitle(t.bodyMapHelp),
        const SizedBox(height: 12),
        ColourLine(readyMuscle, t.colourRested),
        ColourLine(restColor(0.9), t.colourAlmost),
        ColourLine(restColor(0.3), t.colourResting),
      ]),
    );

class _KindRow extends StatelessWidget {
  const _KindRow();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 10),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(32)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final kind in kRecoveryKinds)
          Expanded(
            child: Semantics(
              button: true,
              label: recoveryKindName(kind),
              child: Pressable(
                scale: 0.94,
                onTap: () => kind == 'breath' ? showBreathSheet(context) : showRecoverySheet(context, kind),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
                  child: ExcludeSemantics(
                    child: Column(children: [
                      SizedBox(height: 52, width: double.infinity, child: FittedBox(child: RecoveryArt(kind, size: 52))),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(kind == 'cold' ? t.recoveryCold : recoveryKindName(kind),
                            maxLines: 1, style: AppTheme.f(13.5, weight: FontWeight.w700, color: softInk(gc))),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

Future<void> showRecoveryPast(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ListenableBuilder(
        listenable: fit,
        builder: (context, _) => AppSheet(children: [
          SheetTitle(t.recoveryPast),
          const SizedBox(height: 16),
          _WeekCard(),
          const SizedBox(height: 10),
          for (final e in fit.recoveryRecent.take(30)) _RecentRow(e),
        ]),
      ),
    );

class _WeekCard extends StatelessWidget {
  const _WeekCard();

  Future<void> _goal(BuildContext context, bool heat) async {
    final v = await askNumber(context,
        title: heat ? t.recoveryGoalHeat : t.recoveryGoalCold,
        initial: '${heat ? fit.heatGoalMin : fit.coldGoalMin}',
        decimal: false);
    if (v == null) return;
    heat ? fit.setRecoveryGoals(heat: v.round()) : fit.setRecoveryGoals(cold: v.round());
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final week = fit.recoveryWeek;
    final days = fit.recoveryWeekDays;
    final top = days.fold(0, math.max);
    final today = daysBetween(fit.weekStartDate, todayDate());
    final bestCold = fit.bestColdSec;
    final bestHold = fit.bestHoldSec;

    Widget bar(double value, double goal) => ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 5,
            width: double.infinity,
            child: ColoredBox(
              color: gc.bgRaised2,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: goal <= 0 ? 0 : (value / goal).clamp(0.0, 1.0),
                  heightFactor: 1,
                  child: ColoredBox(color: gc.text),
                ),
              ),
            ),
          ),
        );

    Widget goalBlock({required bool heat, required int sec, required double size}) {
      final goal = heat ? fit.heatGoalMin : fit.coldGoalMin;
      final min = (sec / 60).round();
      return Semantics(
        button: true,
        label: heat ? t.recoveryGoalHeat : t.recoveryGoalCold,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _goal(context, heat),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text((heat ? t.recoveryHeat : t.recoveryCold).toUpperCase(),
                style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            Ltr(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  RollingText('$min', style: AppTheme.f(size, weight: FontWeight.w800, color: gc.text, height: 1)),
                  const SizedBox(width: 5),
                  Text('min', style: AppTheme.f(size * 0.36, weight: FontWeight.w700, color: gc.textSecondary)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            bar(sec / 60, goal.toDouble()),
            const SizedBox(height: 5),
            FitText(t.recoveryOfGoal(goal), style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textTertiary)),
          ]),
        ),
      );
    }

    return SoftCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(flex: 3, child: goalBlock(heat: true, sec: week.heat, size: 44)),
          const SizedBox(width: 22),
          Expanded(flex: 2, child: goalBlock(heat: false, sec: week.cold, size: 30)),
        ]),
        const SizedBox(height: 18),
        SizedBox(
          height: 52,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    width: 8,
                    height: days[i] == 0 ? 4 : 6 + 24 * days[i] / math.max(1, top),
                    decoration: BoxDecoration(
                      color: days[i] == 0 ? gc.bgRaised2 : (i == today ? gc.text : gc.text.withValues(alpha: 0.45)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(t.weekdayInitial((fit.weekStartDay - 1 + i) % 7 + 1),
                      style: AppTheme.f(10.5, weight: FontWeight.w700, color: i == today ? gc.text : gc.textTertiary)),
                ]),
              ),
            ],
          ]),
        ),
        if (week.breath > 0 || bestCold > 0 || bestHold > 0) ...[
          const SizedBox(height: 14),
          Text(
            [
              if (week.breath > 0) '${t.recoveryKindBreath}: ${_minutes(week.breath)}',
              if (bestCold > 0) t.recoveryBestCold(clockOf(bestCold)),
              if (bestHold > 0) t.recoveryBestHold(clockOf(bestHold)),
            ].join(' · '),
            style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary, height: 1.4),
          ),
        ],
      ]),
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow(this.e);

  final RecoveryEntry e;

  Future<void> _delete(BuildContext context) async {
    final ok = await askConfirm(context,
        title: t.recoveryDeleteTitle,
        body: '${recoveryKindName(e.kind)} · ${recoveryDetail(e)}',
        confirmLabel: t.delete,
        danger: true);
    if (ok) fit.removeRecovery(e.id);
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      button: true,
      label: '${recoveryKindName(e.kind)}, ${recoveryDetail(e)}',
      child: Pressable(
        scale: 0.98,
        onTap: () {
          HapticFeedback.selectionClick();
          showRecoverySheet(context, e.kind, entry: e);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            SizedBox(width: 46, height: 38, child: FittedBox(child: RecoveryArt(e.kind, size: 36))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(recoveryKindName(e.kind),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text)),
                const SizedBox(height: 2),
                Text(recoveryDetail(e),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary)),
              ]),
            ),
            const SizedBox(width: 10),
            Text(t.shortDate(e.date), style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textTertiary)),
            const SizedBox(width: 8),
            RoundAction(
              label: t.delete,
              onTap: () => _delete(context),
              child: Icon(PhosphorIconsRegular.trash, size: 15, color: gc.textTertiary),
            ),
          ]),
        ),
      ),
    );
  }
}

Future<void> showRecoverySheet(BuildContext context, String kind, {RecoveryEntry? entry}) {
  final live = entry == null ? fit.recoveryLive : null;
  return showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RecoverySheet(kind: live?.kind ?? kind, entry: entry),
  );
}

class _Field {
  _Field(this.id, this.label, this.value, this.lo, this.hi, this.step, this.major, {this.on = true});

  final String id;
  final String label;
  double value;
  final double lo;
  final double hi;
  final double step;
  final int major;
  bool on;
}

enum _Mode { setup, running, done }

class _RecoverySheet extends StatefulWidget {
  const _RecoverySheet({required this.kind, this.entry});

  final String kind;
  final RecoveryEntry? entry;

  @override
  State<_RecoverySheet> createState() => _RecoverySheetState();
}

class _RecoverySheetState extends State<_RecoverySheet> {
  late final _note = TextEditingController(text: widget.entry?.note);
  late final List<_Field> _fields = _build();
  var _active = 0;
  late var _mode = widget.entry == null && fit.recoveryLive != null ? _Mode.running : _Mode.setup;
  late DateTime _at = widget.entry?.date ?? DateTime.now();
  var _logging = false;
  late int? _feel = widget.entry?.feel;
  String? _savedId;
  ({int heat, int cold, int rest, int rounds})? _done;

  String get _kind => widget.kind;

  double _toShown(double c) => fit.isLb ? c * 9 / 5 + 32 : c;

  double _fromShown(double v) => fit.isLb ? (v - 32) * 5 / 9 : v;

  bool get _editing => widget.entry != null;

  bool get _form => _editing || _logging;

  List<_Field> _build() {
    if (_kind == 'breath') return [];
    final last = widget.entry ?? fit.lastRecovery(_kind);
    final lb = fit.isLb;
    final cold = _kind == 'cold';
    final rounds = math.max(1, last?.rounds ?? 1);
    final maxRounds = _editing ? math.max(10.0, rounds.toDouble()) : 10.0;
    double keep(double v, double step, [double lo = 0, double hi = double.infinity]) =>
        _editing ? v : ((v / step).roundToDouble() * step).clamp(lo, hi).toDouble();
    return [
      if (cold)
        _Field('min', t.recoveryGoal, keep((last?.sec ?? 120) / 60, 0.5), 0.5, 15, 0.5, 2)
      else
        _Field('min', _kind == 'contrast' ? t.recoveryHeat : t.recoveryMinutes,
            keep((last?.sec ?? 900) / 60 / rounds, 1, 1, 60), 0, 60, 1, 5),
      if (_kind == 'contrast')
        _Field('cold', t.recoveryCold, keep((last?.coldSec ?? 180) / 60 / rounds, 0.5), 0.5, 15, 0.5, 2),
      if (_kind == 'sauna')
        _Field('rest', t.recoveryRest,
            last == null || last.restSec == 0 && !_editing
                ? 5.0
                : keep(last.restSec / 60 / math.max(1, rounds - 1), 1, 0, 30),
            0, 30, 1, 5),
      if (_kind != 'contrast')
        _Field(
          'temp',
          t.recoveryTemp,
          keep(_toShown(last?.tempC ?? (cold ? 10 : 80)), 1),
          cold ? (lb ? 32 : 0) : (lb ? 104 : 40),
          cold ? (lb ? 68 : 20) : (lb ? 230 : 110),
          1,
          lb ? 10 : 5,
          on: last?.tempC != null,
        ),
      if (_kind != 'cold')
        _Field('rounds', t.recoveryRounds,
            (last?.rounds ?? (_kind == 'contrast' ? 3 : 2)).toDouble().clamp(1.0, maxRounds),
            1, maxRounds, 1, 1),
    ];
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  _Field? _byId(String id) {
    for (final f in _fields) {
      if (f.id == id) return f;
    }
    return null;
  }

  int _sec(String id) => _total(id, 1);

  int get _rounds => (_byId('rounds')?.value ?? 1).round();

  int _total(String id, int times) => ((_byId(id)?.value ?? 0) * 60 * times).round();

  List<(String, int)> get _plan => recoveryPlan(_kind,
      heat: math.max(30, _sec('min')), cold: math.max(30, _sec('cold')), rest: _sec('rest'), rounds: _rounds);

  double? get _tempC {
    final temp = _byId('temp');
    if (temp == null || !temp.on) return null;
    return (_fromShown(temp.value) * 10).round() / 10;
  }

  String _label(_Field f) => f.id == 'min' && _kind == 'cold' && _form ? t.recoveryMinutes : f.label;

  bool _inClock(_Field f) =>
      f.step < 1 || (f.id == 'min' || f.id == 'rest') && (f.value * 60).round() % 60 != 0;

  String _show(_Field f) => _inClock(f) ? clockOf((f.value * 60).round()) : '${f.value.round()}';

  String _unit(_Field f) => switch (f.id) {
        'temp' => fit.isLb ? '°F' : '°C',
        'rounds' => '',
        _ => _inClock(f) ? '' : 'min',
      };

  void _logNow() {
    if (fit.recoveryInFuture(_at)) {
      HapticFeedback.heavyImpact();
      return;
    }
    final old = widget.entry;
    final breath = _kind == 'breath';
    final rounds = _kind == 'cold' ? 1 : _rounds;
    final rests = rounds > 1 ? rounds - 1 : (old?.rounds == 1 ? 1 : 0);
    _savedId = fit
        .addRecovery(
          kind: _kind,
          sec: breath ? old!.sec : math.max(1, _total('min', rounds)),
          coldSec: _total('cold', rounds),
          restSec: _kind == 'sauna' ? _total('rest', rests) : 0,
          tempC: breath ? null : _tempC,
          coldTempC: old?.coldTempC,
          rounds: breath ? old!.rounds : rounds,
          pattern: old?.pattern,
          holds: old?.holds ?? const [],
          feel: _feel,
          note: _note.text,
          date: _at,
          replacing: old,
        )
        .id;
    HapticFeedback.lightImpact();
    Navigator.of(context).pop();
  }

  void _startTimer() {
    fit.seeRecoveryTip();
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    fit.startRecoveryLive(_kind, _plan, tempC: _tempC, note: _note.text);
    setState(() => _mode = _Mode.running);
  }

  void _finished() {
    final result = fit.finishRecoveryLive();
    if (result == null) {
      Navigator.of(context).pop();
      return;
    }
    _savedId = result.entry?.id;
    setState(() {
      _done = result.done;
      _mode = _Mode.done;
    });
  }

  Widget _tile(GymColors gc, int i) {
    final f = _fields[i];
    final on = i == _active;
    final unit = _unit(f);
    final value = unit.isEmpty ? _show(f) : '${_show(f)} $unit';
    return Semantics(
      button: true,
      selected: on,
      label: _label(f),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() {
            _active = i;
            f.on = true;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: on ? gc.bgRaised2 : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? gc.accent.withValues(alpha: 0.5) : gc.border.withValues(alpha: 0.6)),
          ),
          child: Column(children: [
            FitText(_label(f).toUpperCase(),
                style: AppTheme.f(10, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1)),
            const SizedBox(height: 4),
            SizedBox(
              height: 28,
              child: Center(
                child: f.on
                    ? Ltr(child: FitText(value, style: AppTheme.f(20, weight: FontWeight.w800, color: on ? gc.text : gc.textSecondary)))
                    : Text(t.recoveryAdd, style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.accent)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _setup(GymColors gc) {
    final f = _fields.isEmpty ? null : _fields[_active];
    final best = fit.bestColdSec;
    final future = _form && fit.recoveryInFuture(_at);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_form) ...[
        WhenRow(
          label: t.recoveryWhen,
          at: _at,
          help: t.recoveryWhenHelp,
          onChanged: (v) => setState(() => _at = v),
        ),
        if (future) ...[
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(PhosphorIconsRegular.warningCircle, size: 14, color: gc.danger),
            const SizedBox(width: 6),
            Flexible(
              child: Text(t.recoveryErrFuture,
                  textAlign: TextAlign.center,
                  style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.danger)),
            ),
          ]),
        ],
        const SizedBox(height: 14),
      ],
      if (!fit.recoveryTipSeen && !_form && widget.kind != 'breath') ...[
        const RecoveryTip(),
        const SizedBox(height: 14),
      ],
      if (f != null) ...[
        Row(children: [
          for (var i = 0; i < _fields.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(child: _tile(gc, i)),
          ],
        ]),
        const SizedBox(height: 14),
        RulerPicker(
          key: ValueKey('$_active'),
          value: f.value.clamp(f.lo, f.hi),
          min: f.lo,
          max: f.hi,
          step: f.step,
          majorEvery: f.major,
          label: (v) => f.step < 1 ? '${v.round()}' : '${v.round()}',
          onChanged: (v) => setState(() {
            f.value = v;
            f.on = true;
          }),
        ),
      ],
      if (_kind == 'cold' && best > 0 && !_form) ...[
        const SizedBox(height: 6),
        Center(
          child: Text(t.recoveryBestCold(clockOf(best)),
              style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textTertiary)),
        ),
      ],
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
        child: TextField(
          controller: _note,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          cursorColor: gc.accent,
          style: AppTheme.f(14.5, weight: FontWeight.w600, color: gc.text),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: _form ? t.recoveryNoteHint : t.recoveryNoteStart,
            hintStyle: AppTheme.f(14.5, weight: FontWeight.w500, color: gc.textTertiary),
            counterText: '',
          ),
        ),
      ),
      if (_form) ...[
        const SizedBox(height: 18),
        FeelPicker(value: _feel, onChanged: (v) => setState(() => _feel = v)),
      ],
      const SizedBox(height: 16),
      if (!_form) ...[
        PrimaryButton(label: t.recoveryStart, onTap: _startTimer),
        const SizedBox(height: 4),
        Center(
          child: LinkButton(t.recoveryJustLog, onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _logging = true;
                _at = DateTime.now();
              });
            }, color: gc.textSecondary, size: 13.5),
        ),
      ] else ...[
        PrimaryButton(label: t.save, onTap: _logNow),
        const SizedBox(height: 6),
      ],
    ]);
  }

  Widget _summary(GymColors gc) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 10),
      Center(child: SizedBox(height: 86, child: RecoveryArt(_kind, size: 86))),
      const SizedBox(height: 16),
      Center(child: Text(t.breathDone, style: AppTheme.f(24, weight: FontWeight.w800, color: gc.text))),
      const SizedBox(height: 6),
      Center(
        child: Text(recoverySummary(_done!),
            textAlign: TextAlign.center, style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.textSecondary)),
      ),
      const SizedBox(height: 22),
      if (_savedId case final id?)
        FeelPicker(
          value: _feel,
          onChanged: (v) {
            setState(() => _feel = v);
            fit.setRecoveryFeel(id, v);
          },
        )
      else
        Center(
          child: Text(t.recoveryTooShort,
              textAlign: TextAlign.center,
              style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.textTertiary)),
        ),
      const SizedBox(height: 18),
      PrimaryButton(label: t.done, onTap: () => Navigator.of(context).pop()),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final body = switch (_mode) {
      _Mode.setup => _setup(gc),
      _Mode.running => GuidedTimer(onFinish: _finished),
      _Mode.done => _summary(gc),
    };
    return PopScope(
      canPop: _mode != _Mode.running,
      child: Container(
        decoration: sheetDecoration(gc),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SheetHandle(margin: const EdgeInsets.symmetric(vertical: 12)),
            Flexible(
              child: SheetScroll(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    SizedBox(width: 60, height: 44, child: FittedBox(child: RecoveryArt(_kind, size: 42))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(recoveryKindName(_kind),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.f(19, weight: FontWeight.w800, color: gc.text)),
                        Text(recoveryKindDesc(_kind),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: KeyedSubtree(key: ValueKey(_mode), child: body),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
