import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/workout.dart';
import '../catalog/body_svg.dart';
import '../state/fit_state.dart';
import 'body_map.dart';
import 'svg_icon.dart';
import 'ui_kit.dart';

const kShareClassic = 6;
const kShareMotionSeconds = 3.6;
const kShareVideoSeconds = 5.0;

enum _Look { grid, serif, giant, day, report, best, list, week, sets, body }

const _liftLooks = [_Look.grid, _Look.best, _Look.list, _Look.week, _Look.serif, _Look.giant, _Look.day, _Look.report, _Look.sets, _Look.body];
const _moving = {_Look.giant, _Look.day, _Look.report, _Look.sets, _Look.body};

int shareLookCount(LoggedSession s) => kShareClassic + _liftLooks.length;

_Look _lookOf(LoggedSession s, int look) => _liftLooks[(look - kShareClassic).clamp(0, _liftLooks.length - 1)];

bool shareLookMoves(LoggedSession s, int look) => look >= kShareClassic && _moving.contains(_lookOf(s, look));

double shareStep(double t, double from, double to, [Curve curve = Curves.easeOutCubic]) {
  if (t <= from) return 0;
  if (t >= to) return 1;
  return curve.transform((t - from) / (to - from));
}

String shareClock(int sec) {
  final h = sec ~/ 3600, m = sec % 3600 ~/ 60, s = sec % 60;
  final end = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$end' : '$m:$end';
}

class ShareFacts {
  ShareFacts._(this.session, this.prs);

  final LoggedSession session;
  final int prs;

  static final _cache = Expando<ShareFacts>();

  static ShareFacts of(LoggedSession s, int prs) {
    final hit = _cache[s];
    if (hit != null && hit.prs == prs) return hit;
    return _cache[s] = ShareFacts._(s, prs);
  }

  DateTime get start => session.day;
  String get weekday => t.weekday(start.weekday);
  String get clock => t.clockTime(start);

  String get title => fit.sessionHeading(session);

  String get duration => shareClock(session.durationSec);
  String get volume => fit.volumeLabel(session.volume);
  double get volumeValue => session.volume;
  int get sets => session.setCount;

  List<LoggedExercise> get lifts => [for (final e in session.exercises) if (e.sets.isNotEmpty) e];

  int get number {
    final i = fit.sessions.indexOf(session);
    return i < 0 ? fit.sessions.length : i + 1;
  }

  late final Map<String, double> muscles = () {
    final out = <String, double>{};
    for (final e in session.exercises) {
      final ex = fit.exerciseById(e.id);
      if (ex == null || !fit.countsForMuscles(e.id)) continue;
      final n = e.workingSets.length.toDouble();
      if (n <= 0) continue;
      out[ex.primary] = (out[ex.primary] ?? 0) + n;
      for (final m in ex.secondary) {
        out[m] = (out[m] ?? 0) + n / 2;
      }
    }
    return out;
  }();

  String best(LoggedExercise e) {
    final sets = e.workingSets.isEmpty ? e.sets : e.workingSets;
    if (sets.isEmpty) return '';
    final top = sets.reduce((a, b) => a.weight * (a.reps + 1) >= b.weight * (b.reps + 1) ? a : b);
    if (top.weight > 0 && top.reps > 0 && (top.km ?? 0) <= 0) return '${fit.weightLabel(top.weight)} × ${top.reps}';
    return fit.loggedSetLabel(top);
  }
}

class ShareLook extends StatelessWidget {
  const ShareLook({
    super.key,
    required this.facts,
    required this.look,
    required this.color,
    required this.showDate,
    this.at = 1,
  });

  final ShareFacts facts;
  final int look;
  final Color color;
  final bool showDate;
  final double at;

  static double widthOf(LoggedSession s, int look) => switch (_lookOf(s, look)) {
        _Look.grid => 320,
        _Look.serif => 300,
        _Look.giant => 330,
        _Look.day => 300,
        _Look.report => 320,
        _Look.best => 310,
        _Look.list => 290,
        _Look.week => 290,
        _Look.sets => 300,
        _Look.body => 300,
      };

  bool get _light => color.computeLuminance() > 0.5;

  List<Shadow> get _shadow =>
      _light ? const [Shadow(color: Color(0x59000000), blurRadius: 12, offset: Offset(0, 1))] : const [];

  TextStyle _base(double size, {double alpha = 1, double height = 1.05, double spacing = 0}) => TextStyle(
        fontSize: size,
        height: height,
        letterSpacing: spacing,
        color: color.withValues(alpha: alpha * color.a),
        shadows: _shadow,
        fontFeatures: const [ui.FontFeature.tabularFigures()],
      );

  TextStyle _anton(double size, {double alpha = 1}) =>
      _base(size, alpha: alpha, height: 0.98).copyWith(fontFamily: 'Anton', letterSpacing: size * -0.01);

  TextStyle _wide(double size, {double weight = 800, double alpha = 1, double spacing = 0}) => _base(size, alpha: alpha, height: 1, spacing: spacing)
      .copyWith(fontFamily: 'Archivo', fontVariations: [const ui.FontVariation('wdth', 125), ui.FontVariation('wght', weight)]);

  TextStyle _mono(double size, {bool bold = false, double alpha = 1, double height = 1.25}) => _base(size, alpha: alpha, height: height)
      .copyWith(fontFamily: 'SpaceMono', fontWeight: bold ? FontWeight.w700 : FontWeight.w400);

  TextStyle _serif(double size, {bool italic = false, double alpha = 1, double height = 1.1}) => _base(size, alpha: alpha, height: height)
      .copyWith(fontFamily: 'InstrumentSerif', fontStyle: italic ? FontStyle.italic : FontStyle.normal);

  Widget _rise(double p, Widget child, {double lift = 0.55}) {
    if (p >= 1) return child;
    return ClipRect(
      child: Align(
        alignment: Alignment.topLeft,
        child: FractionalTranslation(
          translation: Offset(0, (1 - p) * lift),
          child: Opacity(opacity: p.clamp(0.0, 1.0), child: child),
        ),
      ),
    );
  }

  Widget _fade(double p, Widget child) => p >= 1
      ? child
      : Opacity(
          opacity: p.clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset(0, (1 - p) * 8), child: child),
        );

  Widget _fit(String text, TextStyle style, {Alignment align = Alignment.centerLeft}) => SizedBox(
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: align,
          child: Ltr(child: Text(text, maxLines: 1, softWrap: false, style: style)),
        ),
      );

  Widget _stretch(String text, TextStyle style) => SizedBox(
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.fitWidth,
          alignment: Alignment.centerLeft,
          child: Ltr(child: Text(text, maxLines: 1, softWrap: false, style: style)),
        ),
      );

  String get _dateLine => '${facts.weekday} · ${facts.clock}';

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: SizedBox(
        width: widthOf(facts.session, look),
        child: switch (_lookOf(facts.session, look)) {
          _Look.grid => _liftGrid(),
          _Look.serif => _serifCard(),
          _Look.giant => _liftGiant(),
          _Look.day => _liftDay(),
          _Look.report => _liftReport(),
          _Look.best => _liftBest(),
          _Look.list => _liftList(),
          _Look.week => _liftWeek(),
          _Look.sets => _liftSets(),
          _Look.body => _liftBody(),
        },
      ),
    );
  }

  ({LoggedExercise e, LoggedSet s})? get _topSet {
    ({LoggedExercise e, LoggedSet s})? best;
    for (final e in facts.lifts) {
      for (final x in e.workingSets.isEmpty ? e.sets : e.workingSets) {
        if (x.weight <= 0 || (x.km ?? 0) > 0) continue;
        if (best == null || x.weight > best.s.weight) best = (e: e, s: x);
      }
    }
    return best;
  }

  Widget _liftSets() {
    final lifts = facts.lifts.take(5).toList();
    double load(LoggedSet x) => x.weight > 0 ? x.weight * math.max(x.reps, 1) : (x.reps > 0 ? x.reps.toDouble() : (x.sec ?? 0) / 10);
    final count = shareStep(at, 0.12, 0.9, Curves.easeOutCubic);
    final head = shareStep(at, 0, 0.22);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      _rise(head, _fit(facts.title.toUpperCase(), _wide(22, weight: 840, spacing: -0.3))),
      if (showDate) ...[
        const SizedBox(height: 3),
        _fade(shareStep(at, 0.04, 0.24), Text(_dateLine, style: _mono(10, alpha: 0.75))),
      ],
      const SizedBox(height: 16),
      for (final (k, e) in lifts.indexed) ...[
        if (k > 0) const SizedBox(height: 12),
        () {
          final start = 0.1 + k * 0.13;
          final loads = [for (final x in e.sets) load(x)];
          final top = loads.isEmpty ? 1.0 : math.max(loads.reduce(math.max), 1e-6);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            _fade(
              shareStep(at, start, start + 0.16),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                  child: Text(e.name.toUpperCase(),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: _wide(10.5, weight: 780, spacing: 0.3)),
                ),
                const SizedBox(width: 10),
                Ltr(child: Text(facts.best(e), style: _mono(10.5, bold: true, alpha: 0.85))),
              ]),
            ),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final (i, x) in e.sets.take(14).indexed) ...[
                if (i > 0) const SizedBox(width: 7),
                () {
                  final grow = shareStep(at, start + 0.06 + i * 0.03, start + 0.36 + i * 0.03, Curves.easeOutCubic);
                  return Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 9,
                      height: 34 * (0.2 + 0.8 * loads[i] / top) * grow,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: color.a * (x.kind == SetKind.warmup ? 0.3 : 0.92)),
                        borderRadius: BorderRadius.circular(4.5),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Opacity(
                      opacity: grow,
                      child: SizedBox(
                        width: 18,
                        child: Text(x.reps > 0 ? '${x.reps}' : '·',
                            textAlign: TextAlign.center, maxLines: 1, style: _mono(8.5, alpha: 0.7, height: 1)),
                      ),
                    ),
                  ]);
                }(),
              ],
            ]),
          ]);
        }(),
      ],
      const SizedBox(height: 16),
      Ltr(
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${(facts.sets * count).round()}', style: _anton(34)),
          const SizedBox(width: 6),
          Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(t.setsCaps, style: _wide(11, weight: 760, alpha: 0.8))),
          const Spacer(),
          _fade(shareStep(at, 0.7, 0.92), Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(facts.volume.toUpperCase(), style: _wide(13, weight: 820)),
          )),
        ]),
      ),
    ]);
  }

  Widget _sup(String value, String unit, TextStyle style, {double ratio = 0.42}) => Ltr(
        child: Text.rich(
          TextSpan(children: [
            TextSpan(text: value),
            if (unit.isNotEmpty)
              WidgetSpan(
                alignment: PlaceholderAlignment.top,
                child: Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Text(unit, style: style.copyWith(fontSize: (style.fontSize ?? 20) * ratio, height: 1)),
                ),
              ),
          ]),
          maxLines: 1,
          style: style,
        ),
      );

  TextStyle _plain(double size, {double weight = 500, double alpha = 1}) => _base(size, alpha: alpha, height: 1)
      .copyWith(fontFamily: 'Archivo', fontVariations: [const ui.FontVariation('wdth', 100), ui.FontVariation('wght', weight)]);

  Widget _cells(List<(String, String, String)> items, {int columns = 2, double size = 26}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var row = 0; row < items.length; row += columns) ...[
            if (row > 0) const SizedBox(height: 16),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = row; i < row + columns; i++)
                Expanded(
                  child: i >= items.length
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsetsDirectional.only(end: 12),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          Text(items[i].$1.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: _plain(9.5, weight: 560, alpha: 0.9)),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: _sup(items[i].$2, items[i].$3, _plain(size, weight: 430)),
                          ),
                        ]),
                        ),
                ),
            ]),
          ],
        ],
      );

  (String, String) _split(String text) {
    final i = text.lastIndexOf(' ');
    return i < 0 ? (text, '') : (text.substring(0, i), text.substring(i + 1));
  }

  Widget _liftGrid() {
    final top = _topSet;
    final v = _split(facts.volume);
    final items = <(String, String, String)>[
      (t.volume, v.$1, v.$2.toUpperCase()),
      (t.setsCaps, '${facts.sets}', ''),
      (t.timeCaps, shareClock(facts.session.durationSec), ''),
      (t.exercises, '${facts.lifts.length}', ''),
      if (top != null) () {
        final w = _split(fit.weightLabel(top.s.weight));
        return (t.prBestSet, '${w.$1} ${w.$2} × ${top.s.reps}', '');
      }(),
      if (facts.prs > 0) ('PR', '${facts.prs}', ''),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      _fit(facts.title.toUpperCase(), _wide(20, weight: 840, spacing: -0.3)),
      if (showDate) ...[const SizedBox(height: 2), Text(_dateLine.toUpperCase(), style: _wide(9.5, weight: 600, alpha: 0.75, spacing: 0.8))],
      const SizedBox(height: 14),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: _cells(items.take(6).toList())),
      const SizedBox(width: 12),
      SizedBox(
        width: 120 / kBodyAspect,
        height: 120,
        child: CustomPaint(painter: ShareBodyPainter(muscles: facts.muscles, color: color, progress: 1)),
      ),
      ]),
    ]);
  }

  Widget _liftBest() {
    final top = _topSet;
    if (top == null) return _liftGrid();
    final w = fit.weightLabel(top.s.weight).toUpperCase();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text(t.prBestSet.toUpperCase(), style: _wide(9.5, weight: 700, alpha: 0.8, spacing: 1.6)),
      const SizedBox(height: 4),
      _stretch(top.e.name.toUpperCase(), _wide(30, weight: 840, spacing: -0.4)),
      const SizedBox(height: 2),
      _stretch('$w × ${top.s.reps}', _anton(96)),
      const SizedBox(height: 10),
      Ltr(
        child: Row(children: [
          Expanded(child: Text(facts.title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: _wide(10, weight: 700, alpha: 0.85))),
          if (showDate) Text(_dateLine.toUpperCase(), style: _wide(9.5, weight: 600, alpha: 0.75, spacing: 0.8)),
        ]),
      ),
    ]);
  }

  Widget _liftList() {
    final lifts = facts.lifts.take(9).toList();
    final more = facts.lifts.length - lifts.length;
    String sets(LoggedExercise e) {
      final work = e.workingSets.isEmpty ? e.sets : e.workingSets;
      final reps = [for (final x in work) x.reps];
      if (reps.toSet().length == 1) return '${reps.length}×${reps.first}';
      return reps.length <= 4 ? reps.join('·') : '${reps.length}×';
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text(facts.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: _mono(13, bold: true)),
      if (showDate) Text(_dateLine, style: _mono(10, alpha: 0.7)),
      const SizedBox(height: 12),
      for (final e in lifts)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Ltr(
            child: Row(children: [
              Expanded(child: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: _mono(10.5))),
              const SizedBox(width: 10),
              SizedBox(width: 58, child: Text(sets(e), maxLines: 1, style: _mono(10.5, alpha: 0.75))),
              SizedBox(width: 76, child: Text(facts.best(e), textAlign: TextAlign.right, style: _mono(10.5, bold: true))),
            ]),
          ),
        ),
      if (more > 0) Text('+$more', style: _mono(10, alpha: 0.6)),
      const SizedBox(height: 10),
      Ltr(
        child: Row(children: [
          Text('${facts.volume} · ${facts.sets} ${t.setsCaps.toLowerCase()}', style: _mono(10.5, bold: true)),
          const Spacer(),
          Text(shareClock(facts.session.durationSec), style: _mono(10.5, bold: true)),
        ]),
      ),
    ]);
  }

  Widget _liftWeek() {
    final start = fit.weekStartOf(facts.start);
    final trained = <int>{};
    for (final x in fit.sessions) {
      final d = daysBetween(start, x.dayKey);
      if (d >= 0 && d < 7) trained.add(d);
    }
    final today = daysBetween(start, facts.start);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        Text(t.stickerWeek.toUpperCase(), style: _wide(9.5, weight: 700, alpha: 0.8, spacing: 1.4)),
        const Spacer(),
        Ltr(child: Text('${trained.length}/7', style: _wide(9.5, weight: 800))),
      ]),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (var i = 0; i < 7; i++)
          Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: trained.contains(i) ? color : Colors.transparent,
                border: Border.all(color: color.withValues(alpha: color.a * (i == today ? 1 : 0.4)), width: i == today ? 2 : 1.2),
              ),
            ),
            const SizedBox(height: 6),
            Text(t.weekdayInitial(shiftDays(start, i).weekday).toUpperCase(),
                style: _wide(9, weight: i == today ? 800 : 600, alpha: i == today ? 1 : 0.7)),
          ]),
      ]),
      const SizedBox(height: 18),
      _stretch(facts.title.toUpperCase(), _wide(28, weight: 840, spacing: -0.4)),
      const SizedBox(height: 4),
      Ltr(
        child: Text(
          [facts.volume, '${facts.sets} ${t.setsCaps.toLowerCase()}', shareClock(facts.session.durationSec), if (showDate) facts.weekday].join('  ·  '),
          style: _mono(10, alpha: 0.85),
        ),
      ),
    ]);
  }

  Widget _liftBody() {
    final muscles = facts.muscles.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = muscles.isEmpty ? 1.0 : muscles.first.value;
    final shown = muscles.take(5).toList();
    const h = 170.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      _rise(shareStep(at, 0, 0.3), _fit(facts.title.toUpperCase(), _wide(22, weight: 840, spacing: -0.3))),
      const SizedBox(height: 4),
      _fade(
        shareStep(at, 0.1, 0.35),
        Ltr(child: Text('${facts.volume}  ·  ${facts.sets} ${t.setsCaps.toLowerCase()}  ·  ${shareClock(facts.session.durationSec)}', style: _mono(10.5, alpha: 0.85))),
      ),
      const SizedBox(height: 12),
      Center(
        child: SizedBox(
          width: h / kBodyAspect,
          height: h,
          child: CustomPaint(painter: ShareBodyPainter(muscles: facts.muscles, color: color, progress: shareStep(at, 0.15, 0.8, Curves.linear))),
        ),
      ),
      const SizedBox(height: 14),
      Wrap(spacing: 18, runSpacing: 10, children: [
        for (final (k, m) in shown.indexed)
          SizedBox(
            width: 141,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              _fade(
                shareStep(at, 0.35 + k * 0.08, 0.6 + k * 0.08),
                Row(children: [
                  Expanded(child: Text(t.muscle(m.key), maxLines: 1, overflow: TextOverflow.ellipsis, style: _mono(10.5))),
                  Text(fmt(m.value), style: _mono(10.5, bold: true)),
                ]),
              ),
              const SizedBox(height: 3),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: (m.value / top) * shareStep(at, 0.4 + k * 0.08, 0.75 + k * 0.08, Curves.easeOutQuart),
                  child: Container(height: 3, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
                ),
              ),
            ]),
          ),
      ]),
    ]);
  }

  Widget _serifCard() {
    final cols = [
      (sentenceCase(t.volume), facts.volume),
      (sentenceCase(t.setsCaps), '${facts.sets}'),
      (sentenceCase(t.timeCaps), _hm(facts.session.durationSec).toLowerCase()),
    ];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (showDate) _fade(shareStep(at, 0, 0.3), Text(_dateLine, style: _serif(15, alpha: 0.85))),
      const SizedBox(height: 4),
      _fade(
        shareStep(at, 0.12, 0.45),
        _fit(facts.title, _serif(46, height: 1), align: Alignment.center),
      ),
      const SizedBox(height: 12),
      Row(children: [
        for (final (k, c) in cols.indexed)
          Expanded(
            child: _fade(
              shareStep(at, 0.35 + k * 0.1, 0.6 + k * 0.1),
              Column(children: [
                Text(c.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: _serif(14, alpha: 0.8)),
                FittedBox(fit: BoxFit.scaleDown, child: Ltr(child: Text(c.$2, maxLines: 1, style: _serif(21, italic: true)))),
              ]),
            ),
          ),
      ]),
    ]);
  }

  Widget _liftGiant() {
    final count = shareStep(at, 0.04, 0.66, Curves.easeOutQuart);
    final value = fit.volumeValue(facts.volumeValue * count);
    final finalValue = fit.volumeValue(facts.volumeValue);
    final unit = fit.volumeUnit.toUpperCase();
    final foot = shareStep(at, 0.6, 0.9);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      _fade(
        shareStep(at, 0, 0.25),
        Row(children: [
          Expanded(child: Text(facts.title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: _wide(11, weight: 800, spacing: 0.6))),
          const SizedBox(width: 10),
          Text(t.volume, style: _wide(9.5, weight: 650, alpha: 0.75, spacing: 1.2)),
        ]),
      ),
      const SizedBox(height: 4),
      SizedBox(
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.fitWidth,
          alignment: Alignment.centerLeft,
          child: Ltr(
            child: Stack(children: [
              Opacity(opacity: 0, child: Text('$finalValue $unit', maxLines: 1, softWrap: false, style: _anton(120))),
              Positioned.fill(
                child: Row(children: [
                  Text(value, maxLines: 1, softWrap: false, style: _anton(120)),
                  const Spacer(),
                  Text(unit, maxLines: 1, softWrap: false, style: _anton(120)),
                ]),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 8),
      _fade(
        foot,
        Ltr(
          child: Row(children: [
            Text('${facts.sets} ${t.setsCaps}', style: _anton(22)),
            const Spacer(),
            Text(_hm(facts.session.durationSec), style: _anton(22)),
          ]),
        ),
      ),
      if (showDate || facts.prs > 0) ...[
        const SizedBox(height: 10),
        _fade(
          foot,
          Text(
            [if (showDate) _dateLine, if (facts.prs > 0) t.prCount(facts.prs)].join('  ·  ').toUpperCase(),
            style: _wide(9.5, weight: 600, alpha: 0.8, spacing: 1.2),
          ),
        ),
      ],
    ]);
  }

  Widget _liftDay() {
    final lines = [facts.weekday.toUpperCase(), facts.title.toUpperCase(), facts.volume.toUpperCase()];
    final small = [
      _hm(facts.session.durationSec),
      '${facts.sets} ${t.setsCaps}',
      if (facts.prs > 0) t.prCount(facts.prs).toUpperCase(),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      for (final (k, text) in lines.indexed) ...[
        if (k > 0) const SizedBox(height: 2),
        _rise(shareStep(at, 0.04 + k * 0.12, 0.38 + k * 0.12), _stretch(text, _wide(40, weight: 820, spacing: -0.5))),
      ],
      const SizedBox(height: 8),
      _fade(
        shareStep(at, 0.5, 0.78),
        Ltr(
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            for (final x in small) Text(x, style: _wide(11.5, weight: 760)),
          ]),
        ),
      ),
    ]);
  }

  Widget _liftReport() {
    final lifts = facts.lifts.take(7).toList();
    final more = facts.lifts.length - lifts.length;
    final volumes = [for (final e in lifts) e.volume];
    final top = volumes.isEmpty ? 0.0 : volumes.reduce(math.max);
    final cells = [
      (t.timeCaps.toLowerCase(), shareClock(facts.session.durationSec)),
      (t.volume.toLowerCase(), facts.volume),
      (t.setsCaps.toLowerCase(), '${facts.sets}'),
      (t.exercises.toLowerCase(), '${facts.lifts.length}'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      _fade(
        shareStep(at, 0, 0.25),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: Text(facts.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: _mono(13.5, bold: true))),
          if (showDate) Text('${facts.weekday}, ${facts.clock}', style: _mono(11, alpha: 0.75)),
        ]),
      ),
      const SizedBox(height: 7),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: shareStep(at, 0.05, 0.35),
          child: Container(height: 1, color: color.withValues(alpha: 0.35)),
        ),
      ),
      const SizedBox(height: 10),
      _fade(
        shareStep(at, 0.15, 0.4),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final c in cells)
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: _mono(8.5, alpha: 0.7)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Ltr(child: Text(c.$2, maxLines: 1, style: _mono(13, bold: true))),
                ),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 14),
      for (final (k, e) in lifts.indexed) ...[
        _fade(
          shareStep(at, 0.3 + k * 0.06, 0.5 + k * 0.06),
          Row(children: [
            Expanded(
              child: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: _mono(10.5)),
            ),
            const SizedBox(width: 8),
            Text(facts.best(e), style: _mono(10.5, bold: true)),
          ]),
        ),
        const SizedBox(height: 3),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: (top <= 0 ? 0.05 : math.max(0.05, volumes[k] / top)) *
                shareStep(at, 0.34 + k * 0.06, 0.66 + k * 0.06, Curves.easeOutQuart),
            child: Container(
              height: 4,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.8 * color.a), borderRadius: BorderRadius.circular(2)),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
      if (more > 0) Text('+$more', style: _mono(10, alpha: 0.65)),
    ]);
  }

  String _hm(int sec) {
    final h = sec ~/ 3600, m = (sec % 3600) ~/ 60;
    return h > 0 ? '${h}H ${m}M' : '${m}M ${(sec % 60).toString().padLeft(2, '0')}S';
  }
}

class ShareBodyPainter extends CustomPainter {
  ShareBodyPainter({required this.muscles, required this.color, required this.progress});

  final Map<String, double> muscles;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final art = currentBody;
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / bodyViewW);
    paintBodyBase(canvas, art, color.withValues(alpha: color.a * 0.1), color.withValues(alpha: color.a * 0.15));
    final ranked = muscles.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = ranked.isEmpty ? 1.0 : ranked.first.value;
    canvas.save();
    clipMuscles(canvas, art);
    for (final (i, m) in ranked.indexed) {
      final start = ranked.length <= 1 ? 0.0 : i / ranked.length * 0.6;
      final shown = ((progress - start) / 0.4).clamp(0.0, 1.0);
      if (shown <= 0) continue;
      final alpha = (0.38 + 0.62 * m.value / top) * shown;
      final paint = Paint()..color = color.withValues(alpha: color.a * alpha);
      for (final d in art.fills[m.key] ?? const <String>[]) {
        canvas.drawPath(svgPath(d), paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ShareBodyPainter old) => old.progress != progress || old.color != color || old.muscles != muscles;
}





