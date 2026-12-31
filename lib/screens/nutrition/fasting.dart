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
  if (at.isAfter(now)) at = DateTime(now.year, now.month, now.day - 1, picked.hour, picked.minute);
  return at;
}

class _FastTick extends StatefulWidget {
  const _FastTick({required this.builder});

  final WidgetBuilder builder;

  @override
  State<_FastTick> createState() => _FastTickState();
}

class _FastTickState extends State<_FastTick> {
  Timer? _tick;

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    fit.addListener(_refresh);
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (fit.fasting) _refresh();
    });
  }

  @override
  void dispose() {
    fit.removeListener(_refresh);
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

({Duration elapsed, Duration goal, bool reached, double share})? _fastNow() {
  final start = fit.fastStart;
  if (start == null) return null;
  final goal = Duration(hours: fit.fastGoalHours);
  final elapsed = DateTime.now().difference(start);
  return (
    elapsed: elapsed,
    goal: goal,
    reached: elapsed >= goal,
    share: (elapsed.inSeconds / goal.inSeconds).clamp(0.0, 1.0),
  );
}

Duration _fastLeft(({Duration elapsed, Duration goal, bool reached, double share}) now) =>
    Duration(minutes: ((now.goal - now.elapsed).inSeconds / 60).ceil());

String? _fastBefore() {
  if (fit.fasts.isEmpty) return null;
  final streak = fit.fastStreak;
  return [t.fastLast(_span(fit.fasts.last.length)), if (streak >= 2) t.fastStreak(streak)].join(' · ');
}

class _FastingTile extends StatelessWidget {
  const _FastingTile();

  @override
  Widget build(BuildContext context) => _FastTick(builder: (context) {
        final gc = context.gc;
        final now = _fastNow();
        return _DayTile(
          title: t.fastTracker,
          height: 98,
          onTap: () => showFastingSheet(context),
          art: Align(
            alignment: AlignmentDirectional.topEnd,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(top: 14, end: 14),
              child: now == null
                  ? Icon(PhosphorIconsFill.hourglassMedium, size: 22, color: Place.food.ink)
                  : CalorieRing(
                      pct: now.share,
                      size: 30,
                      stroke: 4.5,
                      color: now.reached ? Tone.green.color : Place.food.tone,
                      track: softFill(gc),
                      solid: true,
                    ),
            ),
          ),
          foot: [
            FitText(
              now == null
                  ? t.fastOff
                  : now.reached
                      ? t.fastDoneLabel
                      : t.fastLeftShort(_span(_fastLeft(now))),
              style: AppTheme.f(16,
                  weight: FontWeight.w800,
                  color: now == null ? gc.text : (now.reached ? Tone.green.color : Place.food.ink),
                  height: 1.25),
            ),
          ],
        );
      });
}

Future<void> showFastingSheet(BuildContext context) => _sheet<void>(context, (context) {
      final gc = context.gc;
      final week = fit.fastWeek;
      final recent = fit.fasts.reversed.take(10).toList();
      Widget kicker(String text) =>
          Padding(padding: const EdgeInsets.only(left: 4, bottom: 8, top: 22), child: _kicker(gc, text.toUpperCase()));
      return _sheetFrame(context, [
        if (fit.fasting) const _FastRunning() else const _FastLength(),
        if (week != null) ...[
          kicker(t.fastThisWeek),
          Row(children: [
            Expanded(child: _fastStat(gc, t.fastCount, '${week.count}')),
            const SizedBox(width: 8),
            Expanded(child: _fastStat(gc, t.fastReachedCount, '${week.reached}')),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: _fastStat(gc, t.fastAverage, _span(week.avg))),
          ]),
        ],
        if (recent.isNotEmpty) ...[
          kicker(t.fastHistory),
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
                  padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
                  decoration: _box(gc, 22),
                  child: Row(children: [
                    Icon(r.reached ? PhosphorIconsBold.check : PhosphorIconsRegular.hourglassMedium,
                        size: 16, color: r.reached ? Tone.green.color : gc.textTertiary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_span(r.length), style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text)),
                        Text('${t.shortDate(r.start)} · ${t.clockTime(r.start)} – ${t.clockTime(r.end)}',
                            style: AppTheme.s(12.5, color: gc.textSecondary)),
                      ]),
                    ),
                    RoundAction(
                      label: t.delete,
                      onTap: () => _OneAway.tap(context, () => fit.removeFast(r)),
                      child: Icon(PhosphorIconsRegular.trash, size: 15, color: gc.textTertiary),
                    ),
                  ]),
                ),
              ),
            ),
        ],
        const SizedBox(height: 14),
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
      ]);
    });

class _FastRunning extends StatelessWidget {
  const _FastRunning();

  Future<void> _editStart(BuildContext context) async {
    final at = await _pickFastStart(context, fit.fastStart ?? DateTime.now());
    if (at != null) fit.moveFastStart(at);
  }

  void _end(BuildContext context) {
    HapticFeedback.mediumImpact();
    final host = Navigator.of(context, rootNavigator: true).context;
    final saved = fit.endFast();
    Navigator.of(context).pop();
    if (saved == null || !host.mounted) return;
    showNotchToast(
      host,
      t.fastSaved,
      subtitle: _span(saved.length),
      icon: PhosphorIconsFill.hourglassMedium,
      accent: saved.reached ? Tone.green.color : Place.food.tone,
      action: t.fastAdjust,
      onTap: () {
        final kept = fit.fasts.where((r) => r == saved);
        if (kept.isNotEmpty) showFastEditor(host, record: kept.first);
      },
    );
  }

  Widget _fact(GymColors gc, String label, VoidCallback onTap) => Expanded(
        child: Semantics(
          button: true,
          child: Pressable(
            scale: 0.96,
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 50),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: _box(gc, 22),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(child: FitText(label, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text))),
                const SizedBox(width: 7),
                Icon(PhosphorIconsRegular.pencilSimple, size: 15, color: gc.textSecondary),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => _FastTick(builder: (context) {
        final gc = context.gc;
        final now = _fastNow();
        final start = fit.fastStart;
        if (now == null || start == null) return const SizedBox.shrink();
        final color = now.reached ? Tone.green.color : Place.food.tone;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SheetTitle(t.fastTracker),
          const SizedBox(height: 18),
          Center(
            child: CalorieRing(
              pct: now.share,
              size: 204,
              stroke: 16,
              color: color,
              track: _key(gc),
              solid: true,
              child: SizedBox(
                width: 150,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(now.reached ? t.fastDoneLabel : t.fastLeft,
                      style: AppTheme.f(14, weight: FontWeight.w700, color: now.reached ? color : gc.textSecondary)),
                  const SizedBox(height: 2),
                  _bigSpan(gc, now.reached ? now.elapsed : _fastLeft(now)),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            now.reached
                ? t.fastReached(_span(now.elapsed - now.goal))
                : t.fastEndsAt(t.clockTime(start.add(now.goal))),
            textAlign: TextAlign.center,
            style: AppTheme.f(16, weight: FontWeight.w800, color: now.reached ? color : Place.food.ink),
          ),
          const SizedBox(height: 16),
          Row(children: [
            _fact(gc, t.fastSince(t.clockTime(start)), () => _editStart(context)),
            const SizedBox(width: 8),
            _fact(gc, t.fastHours(fit.fastGoalHours), () => showFastLength(context)),
          ]),
          const SizedBox(height: 10),
          PrimaryButton(label: t.fastEnd, onTap: () => _end(context)),
        ]);
      });
}

Widget _fastStat(GymColors gc, String label, String value) => Container(
      padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
      decoration: _box(gc, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FitText(label, style: AppTheme.f(10.5, weight: FontWeight.w600, color: gc.textSecondary)),
        const SizedBox(height: 2),
        FitText(value, style: AppTheme.f(16, weight: FontWeight.w800, color: gc.text)),
      ]),
    );

Future<void> showFastLength(BuildContext context) =>
    _sheet<void>(context, (sheet) => _sheetFrame(sheet, [const _FastLength()]));

class _FastLength extends StatefulWidget {
  const _FastLength();

  @override
  State<_FastLength> createState() => _FastLengthState();
}

class _FastLengthState extends State<_FastLength> {
  late int _hours = fit.fastGoalHours;
  final DateTime? _running = fit.fastStart;
  final DateTime? _meal = switch (fit.lastMealAt) { null => null, final at => fit.fastStartFrom(at) };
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
    final before = _running == null ? _fastBefore() : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetTitle(t.fastHowLong, subtitle: _running == null ? before ?? t.fastIdle : null),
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
        style: AppTheme.f(16, weight: FontWeight.w800, color: Place.food.ink),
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
