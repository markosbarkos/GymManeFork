part of '../progress_screen.dart';

(String, String) timeSpan(int seconds) {
  final minutes = (seconds / 60).round();
  return minutes < 60 ? ('$minutes', 'min') : (clockOf(minutes), t.unitHours);
}

String _timeText(num seconds) {
  final (value, unit) = timeSpan(seconds.round());
  return '$value $unit';
}

class _TimeCard extends StatefulWidget {
  const _TimeCard({required this.span, required this.onSpan});

  final TrainSpan span;
  final ValueChanged<TrainSpan> onSpan;

  @override
  State<_TimeCard> createState() => _TimeCardState();
}

class _TimeCardState extends State<_TimeCard> {
  int? _picked;

  @override
  void didUpdateWidget(_TimeCard old) {
    super.didUpdateWidget(old);
    if (old.span != widget.span) _picked = null;
  }

  static const _barRoom = 88.0;

  Widget _spans(GymColors gc) {
    final names = {TrainSpan.week: t.weekTab, TrainSpan.month: t.monthTab, TrainSpan.year: t.yearTab};
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(100)),
      child: Row(children: [
        for (final span in TrainSpan.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: span == widget.span,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (span == widget.span) return;
                  HapticFeedback.selectionClick();
                  widget.onSpan(span);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: span == widget.span ? gc.ember : gc.ember.withValues(alpha: 0),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(names[span]!,
                      maxLines: 1,
                      style: AppTheme.f(14.5,
                          weight: FontWeight.w800, color: span == widget.span ? gc.onEmber : softInk(gc))),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  String _name(TrainSlot slot) => switch (widget.span) {
        TrainSpan.week => t.weekdayInitial(slot.from.weekday),
        TrainSpan.month => slot.from == slot.to ? '${slot.from.day}' : '${slot.from.day}–${slot.to.day}',
        TrainSpan.year => t.monthInitial(slot.from.month),
      };

  String _full(TrainSlot slot) => switch (widget.span) {
        TrainSpan.week => t.weekday(slot.from.weekday),
        TrainSpan.month => '${t.shortDate(slot.from)} – ${t.shortDate(slot.to)}',
        TrainSpan.year => t.monthName(slot.from.month),
      };

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final slots = fit.trainSlots(widget.span);
    final times = [for (final s in slots) fit.secondsFrom(s.from, s.to)];
    final top = times.fold(0, math.max);
    final (value, unit) = timeSpan(times.fold(0, (a, b) => a + b));
    final year = widget.span == TrainSpan.year;
    final today = todayDate();
    final picked = _picked;
    final on = Tone.orange.color;
    final off = heatRamp(gc, 'ember').first;
    final count = widget.span == TrainSpan.week
        ? t.trainDaysOf(fit.daysDoneThisWeek, fit.weeklyTarget)
        : t.trainWorkouts(fit.sessionsFrom(slots.first.from, slots.last.to).length);

    Widget bar(int i) {
      final seconds = times[i], slot = slots[i];
      final chosen = picked == i;
      final lit = seconds > 0 && (picked == null || chosen);
      final here = !today.isBefore(slot.from) && !today.isAfter(slot.to);
      final label = seconds <= 0 || (year && !chosen)
          ? ''
          : year
              ? _timeText(seconds)
              : '${(seconds / 60).round()}';
      void pick() {
        HapticFeedback.selectionClick();
        setState(() => _picked = chosen || seconds <= 0 ? null : i);
      }

      return Semantics(
        button: true,
        selected: chosen,
        label: '${_full(slot)}, ${_timeText(seconds)}',
        excludeSemantics: true,
        onTap: pick,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: pick,
          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            SizedBox(
              height: 17,
              child: OverflowBox(
                maxWidth: 120,
                child: Text(label,
                    maxLines: 1,
                    style: AppTheme.f(13, weight: FontWeight.w800, color: picked == null || chosen ? gc.text : gc.textSecondary)),
              ),
            ),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(maxWidth: 34),
              height: seconds <= 0 ? 4 : math.max(8, _barRoom * seconds / math.max(1, top)),
              decoration: BoxDecoration(
                color: seconds <= 0 ? gc.bgRaised2 : (lit ? on : off),
                borderRadius: BorderRadius.circular(seconds <= 0 ? 2 : 8),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 17,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(_name(slot),
                    maxLines: 1,
                    style: AppTheme.f(12.5,
                        weight: FontWeight.w700,
                        color: here ? gc.text : (slot.from.isAfter(today) ? gc.textTertiary : gc.textSecondary))),
              ),
            ),
          ]),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(32)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _spans(gc),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Ltr(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                    RollIn(value,
                        style: AppTheme.f(50, weight: FontWeight.w900, color: gc.text, letterSpacing: -1.5, height: 1.08)),
                    const SizedBox(width: 6),
                    Text(unit, style: AppTheme.f(19, weight: FontWeight.w800, color: gc.textSecondary)),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(PhosphorIconsFill.barbell, size: 20, color: Tone.orange.color),
                const SizedBox(width: 6),
                Text(count, maxLines: 1, style: AppTheme.f(14.5, weight: FontWeight.w800, color: gc.text)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 46 + _barRoom,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < slots.length; i++) ...[
              if (i > 0) SizedBox(width: year ? 6 : 10),
              Expanded(child: bar(i)),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _MuscleTimeCard extends StatefulWidget {
  const _MuscleTimeCard({super.key, required this.span});

  final TrainSpan span;

  @override
  State<_MuscleTimeCard> createState() => _MuscleTimeCardState();
}

class _MuscleTimeCardState extends State<_MuscleTimeCard> {
  static const _shown = 4;
  String? _focus;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final slots = fit.trainSlots(widget.span);
    final times = fit.muscleSecondsFrom(slots.first.from, slots.last.to);
    final top = times.values.fold(0.0, math.max);
    final order = [for (final e in times.entries) if (e.value > 0) e.key]
      ..sort((a, b) => times[b]!.compareTo(times[a]!));
    final rows = order.take(_shown).toList();
    final focus = _focus;
    if (focus != null && !rows.contains(focus)) {
      if (rows.length == _shown) rows.removeLast();
      rows.add(focus);
    }
    final missed = [
      for (final e in kBodyZones.entries)
        if (e.value.every((id) => times[id]! <= 0)) t.muscleGroupName(e.key).toLowerCase(),
    ];
    final card = Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(32)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 312),
            child: BodyTintMap(
              tints: {
                for (final e in times.entries)
                  if (e.value > 0) e.key: heatBlend(gc, e.value / top),
                ?focus: gc.text,
              },
              onTap: (id) {
                HapticFeedback.selectionClick();
                setState(() => _focus = focus == id ? null : id);
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
            child: Text(t.muscleMapEmpty, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.textSecondary)),
          )
        else
          Semantics(
            button: true,
            child: Pressable(
              scale: 0.98,
              onTap: () => showMuscleTime(context, widget.span),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final id in rows)
                    _MuscleBar(
                      name: t.muscle(id),
                      seconds: times[id]!,
                      top: top,
                      bold: id == focus,
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 5, bottom: 2),
                    child: Row(children: [
                      Expanded(
                        child: Text(missed.isEmpty ? t.muscleGoalsAll : t.muscleNotYet(missed.join(', ')),
                            style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.textSecondary, height: 1.35)),
                      ),
                      const SizedBox(width: 10),
                      _caret(gc),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
    return Stack(children: [
      card,
      PositionedDirectional(
        top: 0,
        end: 0,
        child: Semantics(
          button: true,
          label: t.bodyMapHelp,
          child: Pressable(
            scale: 0.9,
            onTap: () => showBodyMapHelp(context, rows.isEmpty ? null : (rows.first, times[rows.first]!)),
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Icon(PhosphorIconsBold.question, size: 20, color: gc.textTertiary),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _MuscleBar extends StatelessWidget {
  const _MuscleBar({required this.name, required this.seconds, required this.top, this.bold = false, this.tall = false});

  final String name;
  final double seconds;
  final double top;
  final bool bold;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final share = top <= 0 ? 0.0 : (seconds / top).clamp(0.0, 1.0);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: tall ? 10 : 5.5),
      child: Row(children: [
        SizedBox(
          width: 96,
          child: FitText(name,
              style: AppTheme.f(15, weight: bold ? FontWeight.w800 : FontWeight.w700, color: bold ? gc.text : softInk(gc))),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: SizedBox(
              height: 9,
              child: ColoredBox(
                color: gc.bgRaised2,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: share),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, _) => FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: v,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: heatBlend(gc, share), borderRadius: BorderRadius.circular(5)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 74,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: Text(_timeText(seconds),
                maxLines: 1,
                style: AppTheme.f(15, weight: FontWeight.w800, color: gc.text)
                    .copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ),
      ]),
    );
  }
}

class _GridCard extends StatefulWidget {
  const _GridCard();

  @override
  State<_GridCard> createState() => _GridCardState();
}

class _GridCardState extends State<_GridCard> {
  DateTime? _day;

  void _pick(DateTime day) {
    HapticFeedback.selectionClick();
    if (day == _day) {
      showDaySheet(context, day);
    } else {
      setState(() => _day = day);
    }
  }

  Widget _grid(GymColors gc) {
    final levels = fit.heatmapWeeks;
    final cols = levels.length ~/ 7;
    final first = fit.heatmapWeekDate(0);
    const gap = 5.0;
    return LayoutBuilder(builder: (context, box) {
      final cell = (box.maxWidth - gap * (cols - 1)) / cols;
      final months = <Widget>[];
      int? seen;
      for (var c = 0; c < cols; c++) {
        final month = shiftDays(first, c * 7 + 6).month;
        if (month != seen && c <= cols - 2) {
          months.add(Positioned(
            left: c * (cell + gap),
            child: Text(t.monthShort(month), style: AppTheme.f(13, weight: FontWeight.w700, color: gc.textSecondary)),
          ));
        }
        seen = month;
      }
      return Ltr(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: 18, child: Stack(clipBehavior: Clip.none, children: months)),
          const SizedBox(height: 7),
          for (var r = 0; r < 7; r++)
            Padding(
              padding: EdgeInsets.only(top: r == 0 ? 0 : gap),
              child: Row(children: [
                for (var c = 0; c < cols; c++) ...[
                  if (c > 0) const SizedBox(width: gap),
                  _cell(gc, levels[c * 7 + r], shiftDays(first, c * 7 + r), cell),
                ],
              ]),
            ),
        ]),
      );
    });
  }

  Widget _cell(GymColors gc, int level, DateTime day, double size) {
    if (level < 0) return SizedBox.square(dimension: size);
    return Semantics(
      button: true,
      label: _note(day),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _pick(day),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: level == 0 ? gc.heatEmpty : heatLevelColor(gc, level),
            borderRadius: BorderRadius.circular(5),
            border: day == _day ? Border.all(color: gc.text, width: 2) : null,
          ),
        ),
      ),
    );
  }

  String _note(DateTime day) {
    final seconds = fit.secondsFrom(day, day);
    if (seconds <= 0) return '${t.shortDate(day)} · ${fit.sessionsOn(day).isEmpty ? t.gridRest : t.gridWorkout}';
    final muscles = fit.muscleSecondsFrom(day, day);
    final zones = {
      for (final z in kBodyZones.entries) z.key: z.value.fold(0.0, (sum, id) => sum + muscles[id]!),
    };
    final most = zones.entries.reduce((a, b) => b.value > a.value ? b : a);
    return [
      t.shortDate(day),
      [if (most.value > 0) t.muscleGroupName(most.key), _timeText(seconds)].join(' '),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final day = _day;
    final words = Text(
        day == null ? (fit.heatmapYear ? t.yearTab : t.gridWeeks(kHeatmapDays ~/ 7)) : _note(day),
        maxLines: 1,
        style: AppTheme.f(14.5, weight: FontWeight.w700, color: day == null ? gc.textSecondary : softInk(gc)));
    final card = Container(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 6),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(32)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (fit.heatmapYear)
          HeatmapYear(
            levels: fit.heatmapShown,
            firstDay: fit.heatmapShownDate(0),
            weekdays: fit.heatmapLabels,
            onTapDay: (i) => _pick(fit.heatmapShownDate(i)),
          )
        else
          _grid(gc),
        const SizedBox(height: 4),
        Row(children: [
          Icon(PhosphorIconsFill.fire, size: 18, color: Tone.orange.color),
          const SizedBox(width: 7),
          Expanded(
            child: FitText(t.streakDays(fit.currentStreak),
                style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
          ),
          const SizedBox(width: 10),
          if (day == null)
            Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: words)
          else
            Flexible(
              flex: 2,
              child: Semantics(
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => showDaySheet(context, day),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: words)),
                      const SizedBox(width: 6),
                      Icon(PhosphorIconsBold.caretRight, size: 12, color: gc.textTertiary),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
    return fit.festive ? SnowCap(seed: 7, child: card) : card;
  }
}
