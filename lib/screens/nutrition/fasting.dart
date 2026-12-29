part of '../nutrition_screen.dart';

String _span(Duration d) {
  final m = d.inMinutes.abs();
  final h = m ~/ 60, rest = m % 60;
  return [if (h > 0) t.fastHours(h), if (rest > 0 || h == 0) t.fastMinutes(rest)].join(' ');
}

Widget _bigSpan(GymColors gc, Duration d) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text.rich(
        TextSpan(children: [
          for (final part in RegExp(r'\d+|\D+').allMatches(_span(d)))
            TextSpan(
              text: part[0],
              style: int.tryParse(part[0]!) == null
                  ? AppTheme.f(14.5, weight: FontWeight.w700, color: gc.textSecondary)
                  : AppTheme.d(28, weight: FontWeight.w800, color: gc.text, height: 1.15),
            ),
        ]),
        maxLines: 1,
      ),
    );

Future<DateTime?> _pickFastStart(BuildContext context, DateTime initial) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
    initialEntryMode: TimePickerEntryMode.inputOnly,
    helpText: t.fastStartedAt,
  );
  if (picked == null) return null;
  final now = DateTime.now();
  var at = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
  if (at.isAfter(now)) at = at.subtract(const Duration(days: 1));
  return at;
}

class _FastingCard extends StatefulWidget {
  const _FastingCard();

  @override
  State<_FastingCard> createState() => _FastingCardState();
}

class _FastingCardState extends State<_FastingCard> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && fit.fasting) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _editStart(BuildContext context) async {
    final at = await _pickFastStart(context, fit.fastStart ?? DateTime.now());
    if (at != null) fit.moveFastStart(at);
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final start = fit.fastStart;
    final goal = Duration(hours: fit.fastGoalHours);
    final now = DateTime.now();
    final elapsed = start == null ? Duration.zero : now.difference(start);
    final progress = start == null ? 0.0 : (elapsed.inSeconds / goal.inSeconds).clamp(0.0, 1.0);
    final reached = start != null && elapsed >= goal;
    final color = reached ? gc.sage : gc.brass;
    final last = fit.fasts.isEmpty ? null : fit.fasts.last;
    final streak = fit.fastStreak;

    final line = start == null
        ? (last == null
            ? t.fastIdle
            : [t.fastLast(_span(last.length)), if (streak >= 2) t.fastStreak(streak)].join(' · '))
        : reached
            ? t.fastReached(_span(elapsed - goal))
            : t.fastEndsAt(t.clockTime(start.add(goal)));

    return SoftCard(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(PhosphorIconsRegular.hourglassMedium, size: 16, color: start == null ? gc.textSecondary : color),
          const SizedBox(width: 8),
          Expanded(
              child: _kicker(
                  gc, [t.fastTracker, if (start != null) t.fastHours(fit.fastGoalHours)].join(' · ').toUpperCase())),
          _roundIcon(PhosphorIconsBold.dotsThree, gc.textSecondary, () => showFastingSheet(context), label: t.fastOptions),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          SizedBox(
            width: 74,
            height: 74,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: progress),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => CustomPaint(
                painter: _FastRing(v, track: gc.bgRaised2, color: color),
                child: Center(
                  child: Icon(
                    start == null
                        ? PhosphorIconsRegular.forkKnife
                        : reached
                            ? PhosphorIconsBold.check
                            : PhosphorIconsRegular.moonStars,
                    size: 22,
                    color: start == null ? gc.textTertiary : color,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: start == null ? null : () => showFastLength(context),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (start == null)
                  FitText(t.fastNone, style: AppTheme.d(22, weight: FontWeight.w800, color: gc.text, height: 1.2))
                else ...[
                  Text(reached ? t.fastDoneLabel : t.fastLeft,
                      style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textSecondary)),
                  const SizedBox(height: 2),
                  _bigSpan(gc, reached ? elapsed : Duration(minutes: ((goal - elapsed).inSeconds / 60).ceil())),
                ],
                const SizedBox(height: 2),
                Row(children: [
                  Flexible(
                    child: Text(line,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.s(12, color: reached ? gc.sage : gc.textSecondary, height: 1.3)),
                  ),
                  if (start != null) ...[
                    const SizedBox(width: 6),
                    Icon(PhosphorIconsRegular.pencilSimple, size: 13, color: gc.textTertiary),
                  ],
                ]),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        if (start == null)
          PrimaryButton(label: t.fastStart, height: 44, onTap: () => showFastLength(context))
        else
          Row(children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _editStart(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(children: [
                    Flexible(
                      child: Text(t.fastSince(t.clockTime(start)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.textSecondary)),
                    ),
                    const SizedBox(width: 6),
                    Icon(PhosphorIconsRegular.pencilSimple, size: 13, color: gc.textTertiary),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 132,
              child: PrimaryButton(
                label: t.fastEnd,
                height: 44,
                bg: reached ? null : gc.bgRaised2,
                fg: reached ? null : gc.text,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  final saved = fit.endFast();
                  if (saved == null) return;
                  showNotchToast(
                    context,
                    t.fastSaved,
                    subtitle: _span(saved.length),
                    icon: PhosphorIconsFill.hourglassMedium,
                    accent: saved.reached ? gc.sage : gc.brass,
                    action: t.fastAdjust,
                    onTap: () {
                      final kept = fit.fasts.where((r) => identical(r, saved));
                      if (kept.isNotEmpty) showFastEditor(context, record: kept.first);
                    },
                  );
                },
              ),
            ),
          ]),
      ]),
    );
  }
}

class _FastRing extends CustomPainter {
  _FastRing(this.value, {required this.track, required this.color});
  final double value;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 7.0;
    final rect = Offset.zero & size;
    final arc = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(arc, 0, math.pi * 2, false, base);
    if (value <= 0) return;
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(arc, -math.pi / 2, math.pi * 2 * value, false, fill);
  }

  @override
  bool shouldRepaint(_FastRing old) => old.value != value || old.color != color || old.track != track;
}

Future<void> showFastingSheet(BuildContext context) => _sheet<void>(context, (context) {
      final gc = context.gc;
      return AnimatedBuilder(
        animation: fit,
        builder: (context, _) {
          final week = fit.fastWeek;
          final recent = fit.fasts.reversed.take(10).toList();
          return _sheetFrame(context, [
            SheetTitle(t.fastTracker),
            if (week != null) ...[
              const SizedBox(height: 22),
              Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: _kicker(gc, t.fastThisWeek.toUpperCase())),
              Row(children: [
                Expanded(child: _fastStat(gc, t.fastCount, '${week.count}')),
                const SizedBox(width: 8),
                Expanded(child: _fastStat(gc, t.fastReachedCount, '${week.reached}')),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _fastStat(gc, t.fastAverage, _span(week.avg))),
              ]),
            ],
            if (recent.isNotEmpty) ...[
              const SizedBox(height: 22),
              Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: _kicker(gc, t.fastHistory.toUpperCase())),
              for (final r in recent)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Pressable(
                    scale: 0.98,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      showFastEditor(context, record: r);
                    },
                    child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                    decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
                    child: Row(children: [
                      Icon(r.reached ? PhosphorIconsBold.check : PhosphorIconsRegular.hourglassMedium,
                          size: 14, color: r.reached ? gc.sage : gc.textTertiary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_span(r.length), style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.text)),
                          Text('${t.shortDate(r.start)} · ${t.clockTime(r.start)} – ${t.clockTime(r.end)}',
                              style: AppTheme.s(11.5, color: gc.textSecondary)),
                        ]),
                      ),
                      RoundAction(
                        label: t.delete,
                        onTap: () => fit.removeFast(r),
                        child: Icon(PhosphorIconsRegular.trash, size: 15, color: gc.textTertiary),
                      ),
                    ]),
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 16),
            GhostButton(
              label: t.fastAdd,
              icon: PhosphorIconsRegular.plus,
              onTap: () => showFastEditor(context),
            ),
            if (fit.fasting) ...[
              const SizedBox(height: 8),
              GhostButton(
                label: t.fastCancel,
                icon: PhosphorIconsRegular.x,
                onTap: () {
                  fit.cancelFast();
                  Navigator.of(context).pop();
                },
              ),
            ],
            const SizedBox(height: 6),
          ]);
        },
      );
    });

Widget _fastStat(GymColors gc, String label, String value) => Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FitText(label, style: AppTheme.f(10.5, weight: FontWeight.w600, color: gc.textSecondary)),
        const SizedBox(height: 2),
        FitText(value, style: AppTheme.f(16, weight: FontWeight.w800, color: gc.text)),
      ]),
    );

Future<void> showFastLength(BuildContext context) => _sheet<void>(context, (_) => const _FastLengthSheet());

class _FastLengthSheet extends StatefulWidget {
  const _FastLengthSheet();

  @override
  State<_FastLengthSheet> createState() => _FastLengthSheetState();
}

class _FastLengthSheetState extends State<_FastLengthSheet> {
  late int _hours = fit.fastGoalHours;
  final DateTime? _running = fit.fastStart;
  final DateTime? _meal = fit.lastMealAt;
  bool _fromMeal = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _step(int by) {
    final next = (_hours + by).clamp(NutritionState.fastLeast, NutritionState.fastMost);
    if (next == _hours) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _hours = next);
  }

  void _done() {
    HapticFeedback.mediumImpact();
    fit.setFastGoal(_hours);
    if (_running == null) fit.startFast(at: _fromMeal ? _meal : null);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final now = DateTime.now();
    final meal = _meal;
    final end = (_running ?? (_fromMeal ? meal : null) ?? now).add(Duration(hours: _hours));
    final until = t.clockTime(end);
    Widget button(IconData icon, String label, int by) => RoundAction(
          label: label,
          size: 52,
          onTap: () => _step(by),
          child: Icon(icon, size: 19, color: gc.text),
        );
    return _sheetFrame(context, [
      SheetTitle(t.fastHowLong),
      const SizedBox(height: 18),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        button(PhosphorIconsBold.minus, t.decrease, -1),
        SizedBox(
          width: 140,
          child: Center(
            child: Semantics(
              label: t.fastHours(_hours),
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: MediaQuery.withNoTextScaling(
                  child: RollingText('$_hours', style: AppTheme.d(64, weight: FontWeight.w800, color: gc.text, height: 1.1)),
                ),
              ),
            ),
          ),
        ),
        button(PhosphorIconsBold.plus, t.increase, 1),
      ]),
      Text(
        end.isAfter(now) ? t.fastUntil(until) : t.fastReachedAt(until),
        textAlign: TextAlign.center,
        style: AppTheme.f(15, weight: FontWeight.w700, color: gc.accent),
      ),
      if (_running == null && meal != null && now.difference(meal).inMinutes >= 15) ...[
        const SizedBox(height: 16),
        Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
          _QuickChip(label: t.fastFromNow, selected: !_fromMeal, onTap: () => setState(() => _fromMeal = false)),
          _QuickChip(label: t.fastFromMeal, selected: _fromMeal, onTap: () => setState(() => _fromMeal = true)),
        ]),
      ],
      const SizedBox(height: 20),
      PrimaryButton(label: _running == null ? t.fastStart : t.save, onTap: _done),
      const SizedBox(height: 6),
    ]);
  }
}

Future<void> showFastEditor(BuildContext context, {FastRecord? record}) =>
    _sheet<void>(context, (_) => _FastEditSheet(record: record));

class _FastEditSheet extends StatefulWidget {
  const _FastEditSheet({this.record});

  final FastRecord? record;

  @override
  State<_FastEditSheet> createState() => _FastEditSheetState();
}

class _FastEditSheetState extends State<_FastEditSheet> {
  late DateTime _end = widget.record?.end ?? _now();
  late DateTime _start = widget.record?.start ?? _end.subtract(Duration(hours: fit.fastGoalHours));

  static DateTime _now() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day, n.hour, n.minute);
  }

  String? _problemText(String? p) => switch (p) {
        'future' => t.fastErrFuture,
        'order' => t.fastErrOrder,
        'short' => t.fastErrShort,
        'overlap' => t.fastErrOverlap,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final problem = fit.fastProblem(_start, _end, editing: widget.record);
    final goal = widget.record?.goalHours ?? fit.fastGoalHours;
    final length = _end.difference(_start);
    final reached = problem == null && length.inMinutes >= goal * 60;
    return _sheetFrame(context, [
      SheetTitle(widget.record == null ? t.fastAddTitle : t.fastEditTitle),
      const SizedBox(height: 16),
      WhenRow(
        label: t.fastStartRow,
        at: _start,
        help: t.fastStartedAt,
        onChanged: (v) => setState(() => _start = v),
      ),
      const SizedBox(height: 8),
      WhenRow(
        label: t.fastEndRow,
        at: _end,
        help: t.fastEndedAt,
        onChanged: (v) => setState(() => _end = v),
      ),
      const SizedBox(height: 14),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: Row(
          key: ValueKey(problem ?? '${length.inMinutes}'),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              problem != null
                  ? PhosphorIconsRegular.warningCircle
                  : reached
                      ? PhosphorIconsBold.check
                      : PhosphorIconsRegular.hourglassMedium,
              size: 14,
              color: problem != null ? gc.danger : (reached ? gc.sage : gc.textTertiary),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                _problemText(problem) ?? t.fastLasted(_span(length)),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTheme.f(12.5, weight: FontWeight.w600, color: problem != null ? gc.danger : gc.textSecondary),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        label: t.save,
        onTap: () {
          if (problem != null) {
            HapticFeedback.heavyImpact();
            return;
          }
          HapticFeedback.mediumImpact();
          fit.saveFast(_start, _end, replacing: widget.record);
          Navigator.of(context).pop();
        },
      ),
      const SizedBox(height: 6),
    ]);
  }
}
