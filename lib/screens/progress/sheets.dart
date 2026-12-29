part of '../progress_screen.dart';

Future<void> _open(BuildContext context, Widget Function(BuildContext) build) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ListenableBuilder(listenable: fit, builder: (context, _) => build(context)),
    );

Widget _caret(GymColors gc) => Icon(PhosphorIconsBold.caretRight, size: 14, color: gc.textTertiary);

Future<void> showProgressMore(BuildContext context) => _open(context, (sheet) {
      Widget row(IconData icon, Tone tone, String label, VoidCallback go, {String? note}) => Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: LineTile(
              icon: icon,
              color: tone.color,
              label: label,
              note: note,
              onTap: () {
                Navigator.of(sheet).pop();
                go();
              },
            ),
          );
      return AppSheet(children: [
        if (fit.sessions.isNotEmpty) ...[
          row(PhosphorIconsBold.clockCounterClockwise, Tone.orange, t.progressPast, fit.goHistory,
              note: groupedInt(fit.totalSessions)),
          row(PhosphorIconsBold.fileText, Tone.blue, t.reportTitle, () => showReportSheet(context)),
        ],
        row(PhosphorIconsBold.export, Tone.green, sentenceCase(t.share), () => showShareSheet(context)),
        row(PhosphorIconsFill.palette, Tone.pink, t.heatToneTitle, () => showHeatToneSheet(context)),
      ]);
    });

Future<void> showBody(BuildContext context) => _open(context, (sheet) {
      final weight = fit.latestBodyweight;
      void go(VoidCallback route) {
        Navigator.of(sheet).pop();
        route();
      }

      return AppSheet(children: [
        SheetTitle(t.progressBody),
        const SizedBox(height: 14),
        LineTile(
          icon: PhosphorIconsFill.scales,
          color: Tone.blue.color,
          label: sentenceCase(t.weightLabel),
          note: weight == null ? null : fit.weightLabel(weight.kg),
          onTap: () => weight == null ? showLogBodyweightSheet(sheet) : showBodyweightSheet(sheet),
        ),
        const SizedBox(height: 7),
        LineTile(
          icon: PhosphorIconsFill.ruler,
          color: Tone.gold.color,
          label: sentenceCase(t.measures),
          onTap: () => go(fit.goMeasures),
        ),
        const SizedBox(height: 7),
        LineTile(
          icon: PhosphorIconsFill.camera,
          color: Tone.orange.color,
          label: t.progressPhotos,
          note: fit.shotCount == 0 ? null : '${fit.shotCount}',
          onTap: () => go(fit.goTimeline),
        ),
      ]);
    });

Future<void> showBodyMapHelp(BuildContext context, (String, double)? top) => _open(context, (sheet) {
      final gc = sheet.gc;
      Widget row(Color color, String text) => Padding(
            padding: const EdgeInsets.fromLTRB(4, 7, 4, 7),
            child: Row(children: [
              Container(width: 26, height: 26, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 14),
              Expanded(child: Text(text, style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text))),
            ]),
          );
      return AppSheet(children: [
        SheetTitle(t.bodyMapHelp),
        const SizedBox(height: 12),
        row(heatBlend(gc, 1), t.bodyMapMost),
        row(heatBlend(gc, 0.3), t.bodyMapLess),
        row(idleMuscle(gc), t.bodyMapNone),
        if (top case (final id, final seconds)) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(t.bodyMapMinutes(t.muscle(id), _timeText(seconds)),
                style: AppTheme.f(14, weight: FontWeight.w600, color: gc.textSecondary, height: 1.45)),
          ),
        ],
      ]);
    });

Future<void> showMuscleTime(BuildContext context, TrainSpan span) => _open(context, (sheet) {
      final slots = fit.trainSlots(span);
      final times = fit.muscleSecondsFrom(slots.first.from, slots.last.to);
      final top = times.values.fold(0.0, math.max);
      final order = [for (final m in kMuscles) m.id]..sort((a, b) => times[b]!.compareTo(times[a]!));
      final goals = fit.muscleProgress(7).where((r) => r.target > 0).toList();
      final met = goals.where((r) => r.sets >= r.target - 0.01).length;
      return AppSheet(children: [
        SheetTitle(t.muscleGoalsAll),
        const SizedBox(height: 10),
        for (final id in order)
          Semantics(
            button: true,
            child: Pressable(
              scale: 0.98,
              onTap: () {
                if (!fit.canBrowseMuscle(id)) return;
                Navigator.of(sheet).pop();
                fit.browseMuscle(id);
              },
              child: _MuscleBar(name: t.muscle(id), seconds: times[id]!, top: top, tall: true),
            ),
          ),
        const SizedBox(height: 10),
        LineTile(
          icon: PhosphorIconsBold.target,
          color: Tone.orange.color,
          label: t.muscleGoalsTitle,
          note: goals.isEmpty ? null : t.muscleGoalsOf(met, goals.length),
          onTap: () => showMuscleGoalsSheet(sheet),
        ),
        const SizedBox(height: 7),
        DetailedMuscleBreakdown(week: span == TrainSpan.week),
      ]);
    });

Future<void> showStrength(BuildContext context) => _open(context, (_) => _StrengthSheet());

typedef _Lift = ({String id, String name, List<({DateTime date, double value})> points, double best});

class _StrengthSheet extends StatelessWidget {
  const _StrengthSheet();

  static const _shown = 4;

  _Lift _lift(({String id, String name, int sessions}) e) {
    final points = fit.exerciseSeries(e.id, TrendKind.top);
    final values = points.map((p) => p.value);
    final ex = fit.exerciseById(e.id);
    return (
      id: e.id,
      name: ex == null ? e.name : exerciseName(ex),
      points: points,
      best: values.isEmpty ? 0 : values.reduce(fit.isAssisted(e.id) ? math.min : math.max),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tracked = fit.trackedExercises;
    final active = fit.activeStrengthId;
    final picked = tracked.take(_shown).toList();
    if (active != null && !picked.any((e) => e.id == active)) {
      picked
        ..removeLast()
        ..add(tracked.firstWhere((e) => e.id == active));
    }
    final lifts = [for (final e in picked) _lift(e)];
    final lift = lifts.where((l) => l.id == active).firstOrNull;
    final today = todayDate();
    final (kilos, unit) = fit.liftedSpanOf(fit.volumeFrom(DateTime(today.year, today.month), today));
    final notes = _strengthNotes().length;
    return AppSheet(children: [
      if (lift != null && lift.points.isNotEmpty) ...[
        _LiftHead(lift: lift),
        const SizedBox(height: 16),
      ] else ...[
        SheetTitle(t.progressStrength),
        const SizedBox(height: 14),
      ],
      for (final l in lifts)
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: LineTile(
            icon: PhosphorIconsFill.trophy,
            color: Tone.gold.color,
            label: l.name,
            value: fit.weightLabelFor(l.id, l.best),
            selected: l.id == active,
            onTap: () {
              HapticFeedback.selectionClick();
              fit.setStrengthExercise(l.id);
            },
          ),
        ),
      LineTile(
        icon: PhosphorIconsFill.medal,
        color: Tone.pink.color,
        label: t.progressAllRecords,
        note: '${fit.personalRecords.length}',
        onTap: () => showRecords(context),
      ),
      const SizedBox(height: 7),
      LineTile(
        icon: PhosphorIconsFill.barbell,
        color: Tone.orange.color,
        label: t.progressLifted,
        value: '$kilos $unit',
      ),
      if (notes > 0) ...[
        const SizedBox(height: 7),
        LineTile(
          icon: PhosphorIconsFill.lightbulb,
          color: Tone.yellow.color,
          label: t.progressNotes,
          note: '$notes',
          onTap: () => showStrengthNotes(context),
        ),
      ],
    ]);
  }
}

class _LiftHead extends StatelessWidget {
  const _LiftHead({required this.lift});

  static const _dots = 24;

  final _Lift lift;

  List<double> _line(bool less) {
    final all = [for (final p in lift.points) p.value];
    if (all.length <= _dots) return all;
    return [
      for (var i = 0; i < _dots; i++)
        all
            .sublist(i * all.length ~/ _dots, (i + 1) * all.length ~/ _dots)
            .reduce(less ? math.min : math.max),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final id = lift.id;
    final less = fit.isAssisted(id);
    final gain = (lift.best - lift.points.first.value).abs();
    final dates = AppTheme.f(14, weight: FontWeight.w700, color: gc.textSecondary);
    final (first, last) = (lift.points.first.date, lift.points.last.date);
    String day(DateTime d) => first.year == last.year ? t.shortDate(d) : t.shortDateYear(d);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(lift.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(16.5, weight: FontWeight.w700, color: softInk(gc), height: 1.3)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text.rich(
                TextSpan(text: fmt(fit.toShownFor(id, lift.best)), children: [
                  TextSpan(
                      text: ' ${fit.unitsFor(id)}',
                      style: AppTheme.f(17, weight: FontWeight.w800, color: gc.textSecondary)),
                ]),
                style: AppTheme.f(38, weight: FontWeight.w900, color: gc.text, height: 1.12)
                    .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ),
          ]),
        ),
        if (gain >= 0.05) ...[
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration:
                BoxDecoration(color: Tone.green.color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(100)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(less ? PhosphorIconsBold.trendDown : PhosphorIconsBold.trendUp, size: 16, color: goodInk),
              const SizedBox(width: 7),
              Text('${less ? '−' : '+'}${fit.weightLabelFor(id, gain)}',
                  style: AppTheme.f(15, weight: FontWeight.w800, color: goodInk)),
            ]),
          ),
        ],
      ]),
      const SizedBox(height: 14),
      Semantics(
        button: true,
        label: lift.name,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => openTrendScreen(context, title: lift.name, series: exerciseTrendSeries(id)),
          child: AspectRatio(
            aspectRatio: 320 / 120,
            child: CustomPaint(painter: _LiftPainter(_line(less), Tone.gold.color, gc.bgRaised)),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(day(first), style: dates),
        if (lift.points.length > 1) Text(day(last), style: dates),
      ]),
    ]);
  }
}

class _LiftPainter extends CustomPainter {
  _LiftPainter(this.values, this.color, this.hole);

  final List<double> values;
  final Color color;
  final Color hole;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 320;
    final low = values.reduce(math.min), high = values.reduce(math.max);
    final spread = high - low;
    double y(double v) => (spread <= 0 ? 60 : 106 - (v - low) / spread * 92) * k;
    final step = values.length < 2 ? 0.0 : 300 / (values.length - 1);
    final dots = [for (final (i, v) in values.indexed) Offset((10 + i * step) * k, y(v))];
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5 * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (dots.length > 1) {
      final line = Path()..moveTo(dots.first.dx, dots.first.dy);
      for (final d in dots.skip(1)) {
        line.lineTo(d.dx, d.dy);
      }
      canvas.drawPath(
        Path.from(line)
          ..lineTo(dots.last.dx, 118 * k)
          ..lineTo(dots.first.dx, 118 * k)
          ..close(),
        Paint()..color = color.withValues(alpha: 0.13),
      );
      canvas.drawPath(line, stroke);
    }
    canvas.drawCircle(dots.last, 6.5 * k, Paint()..color = hole);
    canvas.drawCircle(dots.last, 6.5 * k, stroke);
  }

  @override
  bool shouldRepaint(_LiftPainter old) => !listEquals(old.values, values) || old.color != color || old.hole != hole;
}

typedef _Note = ({IconData icon, Tone tone, String text, String? exerciseId});

List<_Note> _strengthNotes() {
  final effect = fit.readinessEffect;
  final balance = fit.structuralBalance;
  return [
    for (final n in fit.weekInsights)
      (
        icon: switch (n.kind) {
          'load' => PhosphorIconsFill.gauge,
          'muscle' => PhosphorIconsFill.hourglassMedium,
          'balance' => PhosphorIconsFill.scales,
          _ => PhosphorIconsBold.trendUp,
        },
        tone: switch (n.kind) {
          'load' => Tone.pink,
          'muscle' => Tone.orange,
          'balance' => Tone.blue,
          _ => Tone.green,
        },
        text: n.text,
        exerciseId: n.exerciseId,
      ),
    if (balance?.behind case final id?)
      (
        icon: PhosphorIconsFill.barbell,
        tone: Tone.gold,
        text: _behindText(id),
        exerciseId: id,
      ),
    if (effect != null && effect.pct.abs() >= 3)
      (
        icon: PhosphorIconsFill.moon,
        tone: Tone.yellow,
        text: effect.pct < 0 ? t.readinessSleepLess(-effect.pct) : t.readinessSleepMore(effect.pct),
        exerciseId: null,
      ),
  ];
}

String _behindText(String id) {
  final l = fit.structuralBalance!.lifts.firstWhere((l) => l.id == id);
  final ex = fit.exerciseById(id);
  return t.balanceBehind(ex == null ? id : exerciseName(ex), fit.weightLabel(l.target - l.kg));
}

Future<void> showStrengthNotes(BuildContext context) => _open(context, (sheet) {
      final gc = sheet.gc;
      return AppSheet(children: [
        SheetTitle(t.progressNotes),
        const SizedBox(height: 14),
        for (final n in _strengthNotes())
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: LineTile(
              icon: n.icon,
              color: n.tone.color,
              label: n.text,
              lines: 4,
              trailing: n.exerciseId == null ? null : _caret(gc),
              onTap: n.exerciseId == null
                  ? null
                  : () {
                      Navigator.of(sheet).popUntil((r) => r is! PopupRoute);
                      fit.openExercise(n.exerciseId!);
                    },
            ),
          ),
      ]);
    });

Future<void> showRecords(BuildContext context) => _open(context, (_) => _RecordsSheet());

class _RecordsSheet extends StatefulWidget {
  const _RecordsSheet();

  @override
  State<_RecordsSheet> createState() => _RecordsSheetState();
}

class _RecordsSheetState extends State<_RecordsSheet> {
  static const _few = 8;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final all = fit.personalRecords;
    final q = foldText(_search.text.trim());
    final rows = [
      for (final (rank, r) in all.indexed)
        if (q.isEmpty || foldText(r.name).contains(q)) (rank: rank, record: r),
    ];
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.88),
        padding: sheetPad(context),
        decoration: sheetDecoration(gc),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          SheetTitle(t.progressAllRecords),
          const SizedBox(height: 12),
          if (all.length > _few) ...[
            SearchField(
              controller: _search,
              hint: t.searchExercises,
              color: gc.bgRaised2,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
          ],
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 8),
              itemCount: rows.length,
              itemBuilder: (context, i) => _RecordRow(record: rows[i].record, rank: rows[i].rank),
            ),
          ),
        ]),
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.record, required this.rank});

  final PersonalRecord record;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final ex = fit.exerciseById(record.id);
    final medal = rank < 3 ? [Tone.gold.color, softInk(gc), Tone.peach.color][rank] : null;
    return Semantics(
      button: true,
      child: Pressable(
        onTap: () => showExerciseHistorySheet(context, record.id),
        scale: 0.98,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Stack(clipBehavior: Clip.none, children: [
              SizedBox.square(
                dimension: 48,
                child: ex == null
                    ? Container(
                        decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(14)),
                        child: Icon(PhosphorIconsFill.barbell, size: 22, color: gc.textTertiary),
                      )
                    : ExerciseMedia(ex: ex, height: 48, radius: 14, bordered: false),
              ),
              if (medal != null)
                Positioned(
                  right: -5,
                  top: -5,
                  child: Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: medal,
                      shape: BoxShape.circle,
                      border: Border.all(color: gc.bgRaised, width: 2),
                    ),
                    child: Text('${rank + 1}', style: AppTheme.f(10, weight: FontWeight.w800, color: gc.bgRaised)),
                  ),
                ),
            ]),
            const SizedBox(width: 14),
            Expanded(
              child: Text(ex == null ? record.name : exerciseName(ex),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text, height: 1.25)),
            ),
            const SizedBox(width: 12),
            Text(
                record.kind == PrKind.weight
                    ? fit.weightLabelFor(record.id, record.best)
                    : fit.recordLabel(record),
                style: AppTheme.f(17, weight: FontWeight.w800, color: gc.text)
                    .copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          ]),
        ),
      ),
    );
  }
}
