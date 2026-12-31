import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../models/free_week.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'look_kit.dart';
import 'ui_kit.dart';

class Wheel extends StatefulWidget {
  const Wheel({super.key, required this.count, required this.at, required this.label, required this.onTurn, this.name});

  final int count;
  final int at;
  final String Function(int i) label;
  final ValueChanged<int> onTurn;
  final String? name;

  static double extent(BuildContext context) => MediaQuery.textScalerOf(context).scale(46);

  @override
  State<Wheel> createState() => _WheelState();
}

class _WheelState extends State<Wheel> {
  late final _scroll = FixedExtentScrollController(initialItem: widget.at);
  bool _following = false;

  @override
  void didUpdateWidget(Wheel old) {
    super.didUpdateWidget(old);
    if (widget.at != old.at) _follow();
  }

  void _follow() => WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || _following || !_scroll.hasClients || _scroll.selectedItem == widget.at) return;
        if (_scroll.position.isScrollingNotifier.value) return;
        _following = true;
        await _scroll.animateToItem(widget.at,
            duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
        _following = false;
        if (mounted) _follow();
      });

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _turn(int i) {
    if (_following) return;
    HapticFeedback.selectionClick();
    widget.onTurn(i);
  }

  bool _stopped(ScrollEndNotification _) {
    _follow();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      label: widget.name,
      value: widget.label(widget.at),
      increasedValue: widget.at + 1 < widget.count ? widget.label(widget.at + 1) : null,
      decreasedValue: widget.at > 0 ? widget.label(widget.at - 1) : null,
      onIncrease: widget.at + 1 < widget.count ? () => widget.onTurn(widget.at + 1) : null,
      onDecrease: widget.at > 0 ? () => widget.onTurn(widget.at - 1) : null,
      child: ExcludeSemantics(
        child: NotificationListener<ScrollEndNotification>(
          onNotification: _stopped,
          child: ListWheelScrollView.useDelegate(
            controller: _scroll,
            itemExtent: Wheel.extent(context),
            physics: const FixedExtentScrollPhysics(),
            diameterRatio: 100,
            onSelectedItemChanged: _turn,
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: widget.count,
              builder: (context, i) {
                final on = i == widget.at;
                return Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 120),
                      style: AppTheme.f(19.5,
                              weight: on ? FontWeight.w800 : FontWeight.w600, color: on ? gc.text : gc.textTertiary)
                          .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                      child: Text(widget.label(i), maxLines: 1),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class WheelRow extends StatelessWidget {
  const WheelRow(this.wheels, {super.key, this.names});

  final List<Widget> wheels;
  final List<String>? names;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final extent = Wheel.extent(context);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (names != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: ExcludeSemantics(
            child: Row(children: [
              for (final n in names!)
                Expanded(
                  child: Text(n,
                      textAlign: TextAlign.center,
                      style: AppTheme.f(15.5, weight: FontWeight.w800, color: Place.train.ink)),
                ),
            ]),
          ),
        ),
      SizedBox(
        height: extent * 5,
        child: Stack(children: [
          Center(
            child: Container(
              height: extent,
              decoration: BoxDecoration(color: softFill(gc), borderRadius: BorderRadius.circular(extent / 2)),
            ),
          ),
          Row(children: [for (final w in wheels) Expanded(child: w)]),
        ]),
      ),
    ]);
  }
}

String clockOf(int minutes) => t.clockTime(DateTime(2000, 1, 1, 0, minutes));

String shortClockOf(int minutes) =>
    minutes % 60 == 0 ? t.hourTime(DateTime(2000, 1, 1, 0, minutes)) : clockOf(minutes);

Future<FreeTime?> askFreeTime(BuildContext context, String day, FreeTime start) => showAppSheet<FreeTime>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FreeTimeSheet(day, start),
    );

class _FreeTimeSheet extends StatefulWidget {
  const _FreeTimeSheet(this.day, this.start);

  final String day;
  final FreeTime start;

  @override
  State<_FreeTimeSheet> createState() => _FreeTimeSheetState();
}

class _FreeTimeSheetState extends State<_FreeTimeSheet> {
  static const _step = 5;
  static const _slots = kDayMinutes ~/ _step;

  late int _from = (widget.start.from / _step).round().clamp(0, _slots - 1);
  late int _to = (widget.start.to / _step).round().clamp(_from + 1, _slots);
  late int _length = _to - _from;
  bool _toSet = false;

  void _setFrom(int i) => setState(() {
        final length = _length;
        _from = i;
        if (!_toSet || _to <= i) _to = (i + length).clamp(i + 1, _slots);
      });

  void _setTo(int i) => setState(() {
        _toSet = true;
        _to = i + 1 > _from ? i + 1 : _from + 1;
        _length = _to - _from;
      });

  @override
  Widget build(BuildContext context) => AppSheet(children: [
        SheetTitle(widget.day),
        const SizedBox(height: 18),
        WheelRow([
          Wheel(count: _slots, at: _from, name: t.timeFrom, label: (i) => clockOf(i * _step), onTurn: _setFrom),
          Wheel(count: _slots, at: _to - 1, name: t.timeTo, label: (i) => clockOf((i + 1) * _step), onTurn: _setTo),
        ], names: [t.timeFrom, t.timeTo]),
        const SizedBox(height: 18),
        BigChoice(t.save,
            main: true, onTap: () => Navigator.of(context).pop((from: _from * _step, to: _to * _step))),
      ]);
}

Future<DateTime?> askBirthday(BuildContext context, DateTime? start) => showAppSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BirthdaySheet(start ?? DateTime(DateTime.now().year - 25)),
    );

class _BirthdaySheet extends StatefulWidget {
  const _BirthdaySheet(this.start);

  final DateTime start;

  @override
  State<_BirthdaySheet> createState() => _BirthdaySheetState();
}

class _BirthdaySheetState extends State<_BirthdaySheet> {
  static const _oldest = 90, _youngest = 10;

  final _now = todayDate();
  late final _first = _now.year - _oldest;
  late int _year = widget.start.year.clamp(_first, _now.year - _youngest);
  late int _month = widget.start.month;
  late int _day = widget.start.day;

  int get _days => DateTime(_year, _month + 1, 0).day;

  void _set({int? year, int? month, int? day}) => setState(() {
        _year = year ?? _year;
        _month = month ?? _month;
        _day = day ?? _day;
        if (_day > _days) _day = _days;
      });

  void _save() {
    final last = DateTime(_now.year - _youngest, _now.month, _now.day);
    final picked = DateTime(_year, _month, _day);
    Navigator.of(context).pop(picked.isAfter(last) ? last : picked);
  }

  @override
  Widget build(BuildContext context) => AppSheet(children: [
        SheetTitle(t.birthDate),
        const SizedBox(height: 18),
        WheelRow([
          Wheel(count: 12, at: _month - 1, label: (i) => t.monthShort(i + 1), onTurn: (i) => _set(month: i + 1)),
          Wheel(key: ValueKey(_days), count: _days, at: _day - 1, label: (i) => '${i + 1}', onTurn: (i) => _set(day: i + 1)),
          Wheel(
            count: _oldest - _youngest + 1,
            at: _year - _first,
            label: (i) => '${_first + i}',
            onTurn: (i) => _set(year: _first + i),
          ),
        ]),
        const SizedBox(height: 18),
        BigChoice(t.save, main: true, onTap: _save),
      ]);
}
