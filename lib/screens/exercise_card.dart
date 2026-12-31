part of 'exercise_detail_screen.dart';

class _ExerciseCard extends StatefulWidget {
  const _ExerciseCard({super.key, required this.ex, required this.parts});

  final Exercise ex;
  final _ExerciseDetailScreenState parts;

  @override
  State<_ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<_ExerciseCard> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _beat = ValueNotifier(0);
  final _clock = GuideClock(Phase.work, 1, reps: 1)..start();

  Exercise get ex => widget.ex;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) => _beat.value++);
  }

  void _run() {
    final run = ex.art.isNotEmpty &&
        !fit.hasCustomMedia(ex.id) &&
        !fit.calmMotion &&
        !MediaQuery.disableAnimationsOf(context);
    if (run == _ticker.isActive) return;
    run ? _ticker.start() : _ticker.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(_ExerciseCard old) {
    super.didUpdateWidget(old);
    _run();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final own = fit.hasCustomMedia(ex.id);
    final art = Semantics(
      button: own,
      label: own ? exerciseName(ex) : null,
      child: Pressable(
        scale: 1,
        onTap: own ? () => showExercisePreview(context, ex) : null,
        child: GuideArt(ex: ex, clock: _clock, beat: _beat),
      ),
    );
    return SafeArea(
      bottom: false,
      child: Center(
        child: LayoutBuilder(builder: (context, room) {
          final flat = room.maxHeight < 520 && room.maxWidth > room.maxHeight * 1.2;
          return ConstrainedBox(
            constraints: BoxConstraints(maxWidth: flat ? 900 : 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
              child: Column(children: [
                Row(children: [
                  TopKey(PhosphorIconsBold.caretLeft, size: 21, label: t.back, onTap: fit.closeExerciseDetail),
                  const Spacer(),
                  TopKey(PhosphorIconsRegular.star,
                      label: t.favouritesOnly,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        fit.toggleFavorite(ex.id);
                      },
                      child: _star(gc)),
                  TopKey(PhosphorIconsBold.dotsThree, size: 25, label: t.moreOptions, onTap: _change),
                ]),
                const SizedBox(height: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 18, 10, 16),
                    decoration: BoxDecoration(color: Place.train.card, borderRadius: BorderRadius.circular(42)),
                    child: flat
                        ? Row(children: [
                            Expanded(child: art),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(children: [
                                Expanded(child: SingleChildScrollView(child: _head(gc))),
                                const SizedBox(height: 8),
                                _dock(gc),
                              ]),
                            ),
                          ])
                        : Column(children: [
                            _head(gc),
                            const SizedBox(height: 8),
                            Expanded(child: SizedBox(width: double.infinity, child: art)),
                            const SizedBox(height: 14),
                            _dock(gc),
                          ]),
                  ),
                ),
              ]),
            ),
          );
        }),
      ),
    );
  }

  Widget _star(GymColors gc) {
    final on = fit.favorites[ex.id] ?? false;
    return Icon(on ? PhosphorIconsFill.star : PhosphorIconsRegular.star,
        size: 23, color: on ? Place.train.ink : gc.text);
  }

  Widget _head(GymColors gc) {
    final small = MediaQuery.sizeOf(context).width < 350;
    final notHere = fit.alternativesHere(ex, 3).isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 8, top: 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              LookTitle(exerciseName(ex)),
              const SizedBox(height: 2),
              Text(t.mainlyMuscle(muscleLabel(ex.primary).toLowerCase()),
                  style: AppTheme.f(16.5, weight: FontWeight.w800, color: Place.train.ink, height: 23 / 16.5)),
              if (fit.isArchived(ex.id))
                _chip(gc, PhosphorIconsFill.archive, '${t.archivedShort} · ${t.restoreExercise}',
                    () => fit.toggleArchived(ex.id)),
              if (notHere)
                _chip(gc, PhosphorIconsFill.mapPin,
                    t.notHere(t.equipment(ex.equipment).toLowerCase(), fit.activePlace!.name), _similar),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          button: true,
          label: t.detailAnatomy,
          child: Pressable(
            scale: 0.95,
            onTap: _muscles,
            child: MiniBody(sets: _heat(ex), height: small ? 92 : 108),
          ),
        ),
      ]),
    );
  }

  Widget _chip(GymColors gc, IconData icon, String label, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(top: 9),
        child: Semantics(
          button: true,
          child: Pressable(
            scale: 0.95,
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(color: softFill(gc), borderRadius: BorderRadius.circular(22)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 17, color: weightColor),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(14.5, weight: FontWeight.w800, color: gc.text, height: 1.2)),
                ),
              ]),
            ),
          ),
        ),
      );

  Widget _dock(GymColors gc) {
    final add = fit.sessionOpen && !fit.inSession(ex.id);
    final planned = fit.routinesWith(ex.id) > 0;
    return FirstLook(
      child: Dock([
        DockKey(text: '?', size: 27, label: titleCase(t.howTo), onTap: _howTo),
        DockKey(
          icon: add ? null : PhosphorIconsFill.play,
          size: 29,
          label: add
              ? t.startAdd
              : fit.sessionOpen
                  ? t.resumeWorkout
                  : t.startNow,
          main: true,
          onTap: () => fit.startWithExercise(ex.id),
        ),
        DockKey(
          icon: planned ? PhosphorIconsBold.check : PhosphorIconsBold.plus,
          color: planned ? Place.train.ink : null,
          label: t.addToRoutine,
          onTap: () => widget.parts._pickRoutine(context, ex),
        ),
      ]),
    );
  }

  Future<void> _sheet(List<Widget> Function(BuildContext sheet, GymColors gc, Exercise ex) build) {
    final id = ex.id;
    return showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        return AnimatedBuilder(
          animation: fit,
          builder: (sheet, _) {
            final now = fit.exerciseById(id);
            return now == null ? const SizedBox.shrink() : AppSheet(children: build(sheet, sheet.gc, now));
          },
        );
      },
    );
  }

  void _howTo() => showAppSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _HowToSheet(ex.id),
      );

  void _muscles() => showAppSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _MusclesSheet(ex.id, widget.parts),
      );

  void _change() => showAppSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheet) => _ChangeSheet(ex.id, open: (what) {
          Navigator.of(sheet).pop();
          if (!mounted) return;
          switch (what) {
            case _More.progress:
              _progress();
            case _More.notes:
              showWorkoutNotesSheet(context, ex.id);
            case _More.similar:
              _similar();
            case _More.settings:
              widget.parts._openSettings(context, ex.id);
            case _More.stopwatch:
              _sheet((_, _, _) => [SheetTitle(titleCase(t.stopwatch)), const SizedBox(height: 14), const StopwatchCard()]);
            case _More.edit:
              showCreateExerciseSheet(context, editing: ex);
            case _More.merge:
              widget.parts._merge(context, ex);
            case _More.delete:
              widget.parts._confirmDelete(context, ex);
            case _More.art:
              fit.clearExerciseMedia(ex.id);
          }
        }),
      );

  void _progress() => _sheet((sheet, gc, ex) => [
        SheetTitle(titleCase(t.progress), subtitle: exerciseName(ex)),
        const SizedBox(height: 16),
        ...widget.parts._progressParts(sheet, gc, ex),
      ]);

  void _similar() => _sheet((sheet, gc, ex) => [
        SheetTitle(titleCase(t.similar), subtitle: exerciseName(ex)),
        const SizedBox(height: 16),
        ...widget.parts._similarParts(gc, ex, (id) {
          Navigator.of(sheet).pop();
          fit.openExercise(id);
        }),
      ]);
}

Map<String, double> _heat(Exercise ex) => {
      for (final m in littleWork(ex)) m: 0.4,
      for (final m in ex.secondary) m: 2,
      ex.primary: 3,
    };

class _HowToSheet extends StatefulWidget {
  const _HowToSheet(this.id);

  final String id;

  @override
  State<_HowToSheet> createState() => _HowToSheetState();
}

class _HowToSheetState extends State<_HowToSheet> {
  bool _whole = false;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: fit,
        builder: (context, _) {
          final gc = context.gc;
          final ex = fit.exerciseById(widget.id);
          if (ex == null) return const SizedBox.shrink();
          final all = fit.activeExerciseSteps(ex), short = shortSteps(ex);
          final own = fit.isCustom(ex.id);
          final steps = _whole || short.isEmpty ? all : short;
          return AppSheet(children: [
            SheetTitle(titleCase(t.howTo), subtitle: '${t.equipment(ex.equipment)} · ${t.difficulty(ex.difficulty)}'),
            const SizedBox(height: 20),
            if (steps.isEmpty)
              Text(t.noStepsYet,
                  textAlign: TextAlign.center,
                  style: AppTheme.f(15, weight: FontWeight.w600, color: gc.textSecondary, height: 1.45)),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final (i, step) in steps.indexed) ...[
                  if (i > 0) const SizedBox(height: 16),
                  StepLine(i + 1, step),
                ],
                if (_whole && ex.aliases.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(t.alsoCalled(ex.aliases.join(', ')),
                      style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.textSecondary, height: 1.4)),
                ],
              ]),
            ),
            if (!_whole && short.isNotEmpty) ...[
              const SizedBox(height: 12),
              Center(child: LinkButton(t.stepsMore, color: gc.textSecondary, size: 14.5, onTap: () => setState(() => _whole = true))),
            ] else if (own) ...[
              const SizedBox(height: 18),
              BigChoice(steps.isEmpty ? t.addSteps : t.editExercise,
                  onTap: () => showCreateExerciseSheet(context, editing: ex)),
            ],
          ]);
        },
      );
}

class _MusclesSheet extends StatefulWidget {
  const _MusclesSheet(this.id, this.parts);

  final String id;
  final _ExerciseDetailScreenState parts;

  @override
  State<_MusclesSheet> createState() => _MusclesSheetState();
}

class _MusclesSheetState extends State<_MusclesSheet> {
  String? _picked;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: fit,
        builder: (context, _) {
          final gc = context.gc;
          final ex = fit.exerciseById(widget.id);
          if (ex == null) return const SizedBox.shrink();
          final ramp = heatRamp(gc, fit.heatTone);
          final most = ramp[3], some = ramp[2], bit = ramp[0];
          final little = littleWork(ex);
          final at = _picked ?? ex.primary;
          final share = at == ex.primary
              ? t.mostWork
              : ex.secondary.contains(at)
                  ? t.someWork
                  : little.contains(at)
                      ? t.littleWork
                      : t.noWork;
          final room = MediaQuery.sizeOf(context);
          return AppSheet(children: [
            SheetTitle(t.detailAnatomy),
            const SizedBox(height: 14),
            Center(
              child: SizedBox(
                width: math.min(room.width - 40, room.height * 0.36 / kBodyAspect),
                child: BodyTintMap(
                  tints: {for (final m in little) m: bit, for (final m in ex.secondary) m: some, ex.primary: most},
                  outline: at,
                  onTap: (id) {
                    HapticFeedback.selectionClick();
                    setState(() => _picked = id);
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),
            Semantics(
              liveRegion: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(muscleLabel(at), style: AppTheme.f(21, weight: FontWeight.w800, color: gc.text)),
                const SizedBox(height: 2),
                Text(share, style: AppTheme.f(15, weight: FontWeight.w700, color: gc.textSecondary)),
              ]),
            ),
            const SizedBox(height: 18),
            _level(gc, most, t.heatMost, [ex.primary], at),
            const SizedBox(height: 10),
            _level(gc, some, t.heatSome, ex.secondary, at,
                onEdit: () => widget.parts._editSecondary(context, ex.id)),
            if (little.isNotEmpty) ...[
              const SizedBox(height: 10),
              _level(gc, bit, t.heatLittle, little, at),
            ],
            if (fit.countsForMuscles(ex.id)) ...[
              const SizedBox(height: 20),
              widget.parts._detailField(context, ex),
            ],
          ]);
        },
      );

  Widget _level(GymColors gc, Color color, String label, List<String> muscles, String at, {VoidCallback? onEdit}) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 27 + math.min(MediaQuery.textScalerOf(context).scale(58), 80),
          height: 44,
          child: Row(children: [
            Container(width: 14, height: 14, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 9),
            Expanded(
              child: FitText(label, style: AppTheme.f(15, weight: FontWeight.w700, color: gc.textSecondary)),
            ),
          ]),
        ),
        Expanded(
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in muscles)
              Semantics(
                button: true,
                selected: m == at,
                child: Pressable(
                  scale: 0.95,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _picked = m);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(
                      color: m == at ? gc.ember : gc.bgRaised2,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Align(
                      widthFactor: 1,
                      child: Text(muscleLabel(m),
                          style: AppTheme.f(15.5, weight: FontWeight.w700, color: m == at ? gc.onEmber : gc.text)),
                    ),
                  ),
                ),
              ),
            if (onEdit != null)
              Semantics(
                button: true,
                label: t.editEntry,
                child: Pressable(
                  scale: 0.9,
                  onTap: onEdit,
                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(PhosphorIconsRegular.pencilSimple, size: 18, color: gc.textSecondary),
                  ),
                ),
              ),
          ]),
        ),
      ]);
}

enum _More { progress, notes, similar, settings, stopwatch, edit, merge, delete, art }

class _ChangeSheet extends StatelessWidget {
  const _ChangeSheet(this.id, {required this.open});

  final String id;
  final ValueChanged<_More> open;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: fit,
        builder: (context, _) {
          final gc = context.gc;
          final ex = fit.exerciseById(id);
          if (ex == null) return const SizedBox.shrink();
          final own = fit.isCustom(id);
          final notes = fit.notesFor(id).length;
          final more = [
            (_More.progress, PhosphorIconsRegular.chartLineUp, titleCase(t.progress)),
            (_More.notes, PhosphorIconsRegular.notebook, notes == 0 ? titleCase(t.notes) : '${titleCase(t.notes)} · $notes'),
            (_More.similar, PhosphorIconsRegular.squaresFour, titleCase(t.similar)),
            (_More.settings, PhosphorIconsRegular.slidersHorizontal, titleCase(t.settings)),
            if (fit.runsClock(id)) (_More.stopwatch, PhosphorIconsRegular.timer, titleCase(t.stopwatch)),
            if (own) (_More.edit, PhosphorIconsRegular.pencilSimple, t.editShort),
            if (own && fit.exerciseHistory(id).isNotEmpty) (_More.merge, PhosphorIconsRegular.gitMerge, t.mergeExercise),
            if (own) (_More.delete, PhosphorIconsRegular.trash, titleCase(t.delete)),
            if (fit.hasCustomMedia(id) && !own) (_More.art, PhosphorIconsRegular.arrowCounterClockwise, t.useDefaultArt),
          ];
          return AppSheet(children: [
            SheetTitle(t.changeIt),
            const SizedBox(height: 10),
            ..._steps(context),
            const SizedBox(height: 14),
            for (var i = 0; i < more.length; i += 2) ...[
              if (i > 0) const SizedBox(height: 8),
              Row(children: [
                Expanded(child: _tile(gc, more[i])),
                const SizedBox(width: 8),
                Expanded(child: i + 1 < more.length ? _tile(gc, more[i + 1]) : const SizedBox.shrink()),
              ]),
            ],
          ]);
        },
      );

  Widget _tile(GymColors gc, (_More, IconData, String) item) => Semantics(
        button: true,
        child: Pressable(
          onTap: () => open(item.$1),
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(20)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(item.$2, size: 20, color: item.$1 == _More.delete ? gc.danger : gc.text),
                const SizedBox(width: 9),
                Text(item.$3,
                    style: AppTheme.f(15.5,
                        weight: FontWeight.w700, color: item.$1 == _More.delete ? gc.danger : gc.text)),
              ]),
            ),
          ),
        ),
      );

  List<Widget> _steps(BuildContext context) {
    final cardio = fit.isCardio(id), timed = fit.isTimed(id), counted = fit.goesBySets(id);
    final fixed = fit.planDecides(id);
    final sets = fit.openingSets(id);
    final seconds = timed ? fit.nextHoldSeconds(id) ?? fit.secondsOf(id) : fit.secondsOf(id);
    final rest = fit.usualBreak(id);
    final kg = sets.isEmpty ? 0.0 : sets.first.weight;
    final even = sets.every((st) => st.weight == kg);
    return [
      if (fit.canPickSets(id))
        LookRow(
          t.goBy,
          child: SegToggle([
            SegOption(t.bySetsShort, counted, () => fit.setGoesBySets(id, true)),
            SegOption(t.byTimeShort, !counted, () => fit.setGoesBySets(id, false)),
          ], hPad: 18, vPad: 10, fontSize: 14.5),
        ),
      if (cardio)
        LookRow(
          t.byTimeShort,
          child: BigStepper(
            value: t.doseMinutes((fit.cardioSeconds(id) / 60).round()),
            onStep: (by) => fit.setCardioSeconds(id, fit.cardioSeconds(id) + by * 300),
          ),
        )
      else ...[
        if (!fit.planDecides(id) || !fit.hasProgress(id))
          LookRow(t.bySetsShort,
              child: BigStepper(value: '${fit.setsOf(id)}', onStep: (by) => fit.setOwnSets(id, fit.setsOf(id) + by))),
        if (fixed)
          LookRow(titleCase(t.nextTime),
              child: Text(fit.nextTargetLabel(id) ?? t.repCount(sets.isEmpty ? 0 : sets.first.reps),
                  style: AppTheme.f(17.5, weight: FontWeight.w800, color: context.gc.text)))
        else if (counted)
          LookRow(t.repsShort,
              child: BigStepper(value: '${fit.askedReps(id)}', onStep: (by) => fit.setOwnReps(id, fit.askedReps(id) + by)))
        else
          LookRow(t.byTimeShort,
              child: BigStepper(value: t.doseOnce(seconds), onStep: (by) => fit.setOwnSeconds(id, seconds + by * 5))),
        if (fit.takesWeight(id) && even && sets.isNotEmpty)
          LookRow(
            t.weightShort,
            child: BigStepper(
              value: fit.weightLabelFor(id, kg),
              onStep: (by) => fit.setNextKg(id, fit.steppedKg(id, kg, by)),
              onEdit: () async {
                final v = await askNumber(context,
                    title: t.weightShort, initial: fit.weightValueFor(id, kg), decimal: true);
                if (v != null) fit.setNextKg(id, fit.fromShownFor(id, v));
              },
            ),
          ),
      ],
      if (!cardio)
        LookRow(
          t.circuitRest,
          child: BigStepper(
            value: rest == 0 ? t.restOff : clockLabel(rest),
            onStep: (by) => fit.setExerciseRest(id, rest + by * 15),
          ),
        ),
    ];
  }
}
