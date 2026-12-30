import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../models/live_session.dart';
import '../models/workout.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/exercise_history_sheet.dart';
import '../widgets/exercise_media.dart';
import '../widgets/exercise_preview.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/rolling_text.dart';
import '../widgets/ruler_picker.dart';
import '../widgets/set_kind.dart';
import '../widgets/svg_icon.dart';
import '../widgets/timer_panel.dart' show clockLabel;
import '../widgets/ui_kit.dart';
import '../widgets/workout_notes.dart';
import 'exercise_picker.dart';

class LogScreen extends StatelessWidget {
  const LogScreen({super.key});

  static const _numCol = 26.0;
  static const _checkCol = 40.0;
  static const _gap = 10.0;
  static const _tightGap = 6.0;
  static const _effortCol = 36.0;
  static const _prevFlex = 6;
  static const _cellFlex = 5;

  Widget _lightNote(GymColors gc) => Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Icon(PhosphorIconsRegular.feather, size: 17, color: gc.sage),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.lightSession,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(13.5, weight: FontWeight.w800, color: gc.text)),
              const SizedBox(height: 2),
              Text(t.lightSessionNote,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary, height: 1.3)),
            ]),
          ),
          LinkButton(t.lightSessionOff, onTap: fit.toggleLightSession, size: 12.5),
        ]),
      );

  Widget _timeBar(BuildContext context, GymColors gc, WorkoutSession s) {
    final start = fit.manualStart ?? s.loggedAt ?? DateTime.now();
    final minutes = fit.manualMinutes;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        RoundAction(
          label: t.stepOutOfWorkout,
          onTap: fit.parkSession,
          child: Icon(PhosphorIconsBold.caretDown, size: 15, color: gc.text),
        ),
        const SizedBox(width: 12),
        Icon(PhosphorIconsRegular.calendarPlus, size: 15, color: gc.brass),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '${t.logging} · ${t.longDate(start)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.brass, letterSpacing: 0.6),
          ),
        ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        _chip(
          gc,
          PhosphorIconsRegular.clock,
          TimeOfDay.fromDateTime(start).format(context),
          t.manualStartTime,
          () async {
            final v = await askRuler(context,
                title: t.manualStartTime,
                value: (start.hour * 60 + start.minute).toDouble(),
                min: 0,
                max: 24 * 60 - 5,
                step: 5,
                majorEvery: 12,
                format: (v) => TimeOfDay(hour: v.round() ~/ 60, minute: v.round() % 60).format(context),
                tickLabel: (v) => '${v.round() ~/ 60}');
            if (v != null) fit.setManualStart(v.round());
          },
        ),
        const SizedBox(width: 8),
        _chip(
          gc,
          PhosphorIconsRegular.timer,
          minutes == 0 ? t.manualDurationUnset : '$minutes min',
          t.manualDuration,
          () async {
            final v = await askRuler(context,
                title: t.manualDuration,
                value: (minutes == 0 ? 60 : minutes).toDouble(),
                min: 5,
                max: 240,
                step: 5,
                majorEvery: 6,
                format: (v) => '${v.round()} min',
                tickLabel: (v) => '${v.round()}');
            if (v != null) fit.setManualMinutes(v.round());
          },
        ),
      ]),
    ]);
  }

  Widget _chip(GymColors gc, IconData icon, String value, String label, VoidCallback onTap) => Semantics(
        button: true,
        label: label,
        child: Pressable(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: gc.bgRaised,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: gc.border),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 15, color: gc.brass),
              const SizedBox(width: 8),
              Text(value, style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.text)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: fit, builder: (context, _) => _screen(context));

  Widget _screen(BuildContext context) {
    final gc = context.gc;
    final s = fit.session;
    if (s == null) return const SizedBox.shrink();
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
          child: _timeBar(context, gc, s),
        ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: (_) => true,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 32 + MediaQuery.viewPaddingOf(context).bottom),
              child: _page(context, gc, s),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _page(BuildContext context, GymColors gc, WorkoutSession s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stats(gc, s),
        const SizedBox(height: 16),
        if (s.deload) ...[
          _lightNote(gc),
          const SizedBox(height: 12),
        ],
        for (var i = 0; i < s.exercises.length; i++) ...[
          _exercise(context, gc, s, i),
          SizedBox(height: s.exercises[i].linkedNext && i < s.exercises.length - 1 ? 4 : 12),
        ],
        const SizedBox(height: 6),
        GhostButton(
          label: t.addExercise,
          icon: PhosphorIconsRegular.plus,
          onTap: () => showAddToSessionSheet(context),
        ),
        const SizedBox(height: 12),
        PrimaryButton(label: t.finishSession, onTap: fit.finishSession, height: 52),
      ],
    );
  }

  Widget _stats(GymColors gc, WorkoutSession s) {
    final count = fit.sessionSetCount;
    Widget stat(String label, Widget value) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FitText(label, style: AppTheme.f(10, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1)),
            const SizedBox(height: 3),
            value,
          ]),
        );
    final style = AppTheme.f(17, weight: FontWeight.w800, color: gc.text);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        stat(t.duration, RollingText(fit.elapsedLabel, style: style)),
        stat(t.volume, FitText('${fit.weightValue(fit.sessionVolumeKg)} ${fit.units}', style: style)),
        stat(t.setsCaps, RollingText('${count.done}/${count.total}', style: style)),
      ]),
    );
  }

  Widget _exercise(BuildContext context, GymColors gc, WorkoutSession s, int i) {
    final ex = s.exercises[i];
    final def = fit.exerciseById(ex.id);
    final mode = fit.modeOf(ex.id);
    final repsOnly = fit.isRepsOnly(ex.id);
    final nth = fit.nthInSession(ex);
    final prev = fit.lastSetsFor(ex.id, nth);
    final linkedIn = i > 0 && s.exercises[i - 1].linkedNext;
    final linked = linkedIn || (ex.linkedNext && i < s.exercises.length - 1);
    final done = ex.sets.isNotEmpty && ex.sets.every((st) => st.done);
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 12, 6, 8),
      decoration: BoxDecoration(
        color: gc.bgRaised,
        borderRadius: BorderRadius.circular(20),
        border: linked ? Border(left: BorderSide(color: gc.brass, width: 3)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              Semantics(
                button: true,
                label: ex.name,
                child: GestureDetector(
                  onTap: def == null ? null : () => showExercisePreview(context, def, details: true),
                  child: SizedBox(
                    width: 46,
                    height: 46,
                    child: def == null ? const SizedBox.shrink() : ExerciseMedia(ex: def, height: 46, radius: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(ex.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(16, weight: FontWeight.w800, color: done ? gc.sage : gc.text, height: 1.15)),
                  const SizedBox(height: 3),
                  Row(children: [
                    if (linked) ...[
                      Icon(PhosphorIconsRegular.link, size: 11, color: gc.brass),
                      const SizedBox(width: 4),
                      Text(t.superset,
                          style: AppTheme.f(11, weight: FontWeight.w700, color: gc.brass, letterSpacing: 0.3)),
                      Text('  ·  ', style: AppTheme.f(11, weight: FontWeight.w500, color: gc.textTertiary)),
                    ],
                    Flexible(
                      child: Text(
                          [
                            muscleLabel(ex.primary),
                            if (fit.blockOf(ex) case (n: final n, of: final of) when of > 1) t.routineRepeatTag(n, of),
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textTertiary)),
                    ),
                  ]),
                ]),
              ),
              Semantics(
                button: true,
                label: t.moreOptions,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _menu(context, i),
                  child: SizedBox(
                    width: 40,
                    height: 44,
                    child: Icon(PhosphorIconsBold.dotsThree, size: 20, color: gc.textSecondary),
                  ),
                ),
              ),
            ]),
          ),
          if (WorkoutNoteStrip.offers(ex.id, slot: ex.routineSlot))
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
              child: WorkoutNoteStrip(exerciseId: ex.id, slot: ex.routineSlot),
            ),
          if (fit.lastSetNotes(ex.id, nth).isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: LastSetNotes(exerciseId: ex.id, nth: nth),
            ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
            child: _setsHeader(gc, mode, repsOnly, fit.eachSideIn(ex) || fit.sidedRepsIn(ex), ex.id),
          ),
          for (var j = 0; j < ex.sets.length; j++)
            _swipeSet(context, gc, i, j, ex.sets[j],
                _setRow(gc, i, j, ex.sets[j], repsOnly, prev: j < prev.length ? prev[j] : null)),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Pressable(
              scale: 0.98,
              onTap: () {
                HapticFeedback.selectionClick();
                fit.addSet(i);
              },
              child: Container(
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(12)),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(t.addSet,
                      maxLines: 1,
                      style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.textSecondary, letterSpacing: 0.4)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _menu(BuildContext context, int i) {
    final s = fit.session;
    if (s == null || i >= s.exercises.length) return;
    final ex = s.exercises[i];
    final mode = fit.modeOf(ex.id);
    final repsOnly = fit.isRepsOnly(ex.id);
    final name = ex.name;
    showAppSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheet) {
        final gc = sheet.gc;
        return Container(
          padding: sheetPad(sheet),
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.85),
          decoration: sheetDecoration(gc),
          child: SheetScroll(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                const SizedBox(height: 16),
                SheetTitle(name, subtitle: muscleLabel(ex.primary)),
                const SizedBox(height: 14),
                OptionGroup([
                  if (fit.lastSummaryFor(ex.id) != null)
                    OptionItem(sentenceCase(t.history), icon: PhosphorIconsRegular.clockCounterClockwise, onTap: () {
                      Navigator.pop(sheet);
                      showExerciseHistorySheet(context, ex.id);
                    }),
                  OptionItem(t.newNote, icon: PhosphorIconsRegular.pushPin, onTap: () {
                    Navigator.pop(sheet);
                    showWorkoutNoteEditor(context, ex.id);
                  }),
                  if (mode != 'cardio' && repsOnly)
                    OptionItem(sentenceCase(t.addWeightAction), icon: PhosphorIconsRegular.barbell, onTap: () {
                      Navigator.pop(sheet);
                      fit.toggleRepsOnly(ex.id);
                    })
                  else if (mode.isEmpty && fit.hasWarmup(i))
                    OptionItem(t.removeWarmup, icon: PhosphorIconsRegular.fire, onTap: () {
                      Navigator.pop(sheet);
                      fit.removeWarmupSets(i);
                    })
                  else if (mode.isEmpty)
                    OptionItem(sentenceCase(t.addWarmup), icon: PhosphorIconsRegular.fire, onTap: () {
                      Navigator.pop(sheet);
                      fit.addWarmupSets(i);
                    }),
                  if (mode != 'cardio' && !repsOnly)
                    OptionItem(t.exerciseUnitSwitch(fit.isLbFor(ex.id) ? 'kg' : 'lb'),
                        icon: PhosphorIconsRegular.scales, onTap: () {
                      Navigator.pop(sheet);
                      fit.setExerciseUnits(ex.id, fit.isLbFor(ex.id) ? 'kg' : 'lb');
                    }),
                  if (mode == 'cardio')
                    OptionItem(t.exerciseUnitSwitch(fit.isMiFor(ex.id) ? 'km' : 'mi'),
                        icon: PhosphorIconsRegular.ruler, onTap: () {
                      Navigator.pop(sheet);
                      fit.setExerciseDistance(ex.id, fit.isMiFor(ex.id) ? 'km' : 'mi');
                    }),
                  OptionItem(t.addNote, icon: PhosphorIconsRegular.notePencil, onTap: () {
                    Navigator.pop(sheet);
                    showWorkoutNoteEditor(context, ex.id);
                  }),
                  if (i > 0)
                    OptionItem(t.moveUp, icon: PhosphorIconsRegular.arrowUp, onTap: () {
                      Navigator.pop(sheet);
                      fit.moveSessionExercise(i, -1);
                    }),
                  if (i < s.exercises.length - 1)
                    OptionItem(t.moveDown, icon: PhosphorIconsRegular.arrowDown, onTap: () {
                      Navigator.pop(sheet);
                      fit.moveSessionExercise(i, 1);
                    }),
                  if (i < s.exercises.length - 1)
                    OptionItem(ex.linkedNext ? t.supersetUnlink : t.supersetLink,
                        icon: ex.linkedNext ? PhosphorIconsRegular.linkBreak : PhosphorIconsRegular.link, onTap: () {
                      Navigator.pop(sheet);
                      fit.toggleSessionLink(i);
                      if (!s.exercises[i].linkedNext) return;
                      HapticFeedback.selectionClick();
                      showNotchToast(context, t.superset,
                          subtitle: t.supersetHint, icon: PhosphorIconsFill.link, accent: gc.brass);
                    }),
                  OptionItem(t.lightSession,
                      icon: PhosphorIconsRegular.feather,
                      selected: s.deload,
                      onTap: () {
                        Navigator.pop(sheet);
                        fit.toggleLightSession();
                      }),
                  if (s.exercises.length > 1)
                    OptionItem(t.dropExerciseAction, icon: PhosphorIconsRegular.trash, danger: true, onTap: () {
                      Navigator.pop(sheet);
                      _confirmDrop(context, i, name);
                    }),
                ]),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _cell(String value, {required void Function(BuildContext) onEdit}) => Builder(
        builder: (context) {
          final gc = context.gc;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onEdit(context),
            child: SizedBox(
              height: 44,
              child: Center(
                child: Container(
                  height: 34,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(10)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RollingText(value, style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text)),
                  ),
                ),
              ),
            ),
          );
        },
      );

  String _prevLabel(LoggedSet p, int exIdx) {
    final id = fit.session?.exercises[exIdx].id;
    if ((p.km ?? 0) > 0) return fit.loggedSetLabel(p, id: id);
    final timed = p.sec != null && p.reps <= 0;
    final first = timed ? durationLabel(p.sec!) : (p.sided ? t.sidesReps(p.left!, p.right!) : '${p.reps}');
    if (p.weight <= 0) return timed ? first : '×$first';
    final w = id == null ? fit.weightValue(p.weight) : fit.weightValueFor(id, p.weight);
    return timed ? '$first × $w' : '$first×$w';
  }

  Widget _prevCell(GymColors gc, int exIdx, int j, LoggedSet? prev) {
    final text = Text(
      prev == null ? '—' : _prevLabel(prev, exIdx),
      maxLines: 1,
      textAlign: TextAlign.center,
      style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.textTertiary),
    );
    if (prev == null) return Center(child: FittedBox(fit: BoxFit.scaleDown, child: text));
    return Semantics(
      button: true,
      label: t.usePrevious,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          fit.copyPreviousSet(exIdx, j);
        },
        child: SizedBox(
          height: 44,
          child: Center(
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: gc.border),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(PhosphorIconsBold.arrowBendDownRight, size: 10, color: gc.textSecondary),
                  const SizedBox(width: 3),
                  Text(_prevLabel(prev, exIdx),
                      maxLines: 1, style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.textSecondary)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _swipeSet(BuildContext context, GymColors gc, int exIdx, int j, SessionSet st, Widget child) {
    return Dismissible(
      key: ObjectKey(st),
      dismissThresholds: const {DismissDirection.startToEnd: 0.5},
      background: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.only(left: 18),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: gc.sage.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(PhosphorIconsRegular.copy, size: 18, color: gc.sage),
      ),
      secondaryBackground: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.only(right: 18),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: gc.danger.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(PhosphorIconsRegular.trash, size: 18, color: gc.danger),
      ),
      confirmDismiss: (dir) async {
        if (dir != DismissDirection.startToEnd) return true;
        _duplicateSet(context, exIdx, j);
        return false;
      },
      onDismissed: (_) => _deleteSet(context, exIdx, j),
      child: child,
    );
  }

  void _duplicateSet(BuildContext context, int exIdx, int j) {
    final copy = fit.duplicateSet(exIdx, j);
    if (copy == null) return;
    HapticFeedback.lightImpact();
    showNotchToast(
      context,
      t.setDuplicated,
      icon: PhosphorIconsFill.copy,
      accent: context.gc.sage,
      action: t.undo,
      onTap: () => fit.removeSetObject(exIdx, copy),
      duration: const Duration(milliseconds: 3200),
    );
  }

  void _deleteSet(BuildContext context, int exIdx, int j) {
    final gone = fit.removeSet(exIdx, j);
    if (gone == null) return;
    HapticFeedback.mediumImpact();
    showNotchToast(
      context,
      t.setDeleted,
      icon: PhosphorIconsFill.trash,
      accent: context.gc.danger,
      action: t.undo,
      onTap: () => fit.insertSet(exIdx, j, gone),
      duration: const Duration(milliseconds: 3200),
    );
  }

  Future<void> _confirmDrop(BuildContext context, int exIdx, String name) async {
    final ok = await askConfirm(
      context,
      title: t.dropExercise,
      body: t.dropExerciseBody(name),
      confirmLabel: t.drop,
    );
    if (ok) fit.removeSessionExercise(exIdx);
  }

  Widget _setsHeader(GymColors gc, String mode, bool repsOnly, bool sided, String exId) {
    final s = AppTheme.f(11, weight: FontWeight.w600, color: gc.textSecondary, letterSpacing: 0.4);

    Widget label(String t) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: Text(t, maxLines: 1, softWrap: false, style: s),
        );
    final effort = _showsEffort(mode);
    final gap = effort ? _tightGap : _gap;
    return Row(children: [
      SizedBox(width: _numCol, child: label(t.setCol)),
      SizedBox(width: gap),
      Expanded(flex: _prevFlex, child: label(t.previousCol)),
      for (final h in _headers(mode, repsOnly, sided, fit.unitsFor(exId), fit.distanceUnitFor(exId))) ...[
        SizedBox(width: gap),
        Expanded(flex: _cellFlex, child: label(h)),
      ],
      if (effort) ...[
        SizedBox(width: gap),
        SizedBox(width: _effortCol, child: label(fit.usesRir ? 'RIR' : 'RPE')),
      ],
      SizedBox(width: gap),
      const SizedBox(width: _checkCol),
    ]);
  }

  List<Widget> _cells(int exIdx, int j, SessionSet st, String mode, bool repsOnly) {
    final cardio = mode == 'cardio';
    final exId = fit.session!.exercises[exIdx].id;
    final sided = fit.sidedRepsIn(fit.session!.exercises[exIdx]);
    Widget reps() => _cell(
          '${st.reps}',
          onEdit: (context) => _ruler(
            context,
            title: t.repsTitle,
            value: st.reps.toDouble(),
            max: 100,
            step: 1,
            majorEvery: 5,
            typeFirst: true,
            onSave: (v) => fit.setSessionReps(exIdx, j, v.round()),
          ),
        );
    Widget repsLeft() => _cell(
          '${st.reps}',
          onEdit: (context) => _ruler(
            context,
            title: t.repsLeftTitle,
            value: st.reps.toDouble(),
            max: 100,
            step: 1,
            majorEvery: 5,
            typeFirst: true,
            onSave: (v) => fit.setSessionReps(exIdx, j, v.round()),
          ),
        );
    Widget repsRight() => _cell(
          '${st.repsR ?? st.reps}',
          onEdit: (context) => _ruler(
            context,
            title: t.repsRightTitle,
            value: (st.repsR ?? st.reps).toDouble(),
            max: 100,
            step: 1,
            majorEvery: 5,
            typeFirst: true,
            onSave: (v) => fit.setSessionRepsRight(exIdx, j, v.round()),
          ),
        );
    Widget weight() => _cell(
          fit.weightValueFor(exId, st.weight),
          onEdit: (context) => _ruler(
            context,
            title: t.weightTitle(fit.unitsFor(exId).toUpperCase()),
            value: fit.toShownFor(exId, st.weight),
            max: fit.isLbFor(exId) ? 1540 : 700,
            step: fit.rulerStepFor(exId),
            majorEvery: 10,
            unit: fit.unitsFor(exId),
            typedDecimals: true,
            typeFirst: true,
            units: [
              RulerUnit('kg', max: 700, step: fit.rulerStepIn(false), toBase: (v) => v, fromBase: (v) => v),
              RulerUnit('lb', max: 1540, step: fit.rulerStepIn(true), toBase: fit.lbToKg, fromBase: fit.kgToLb),
            ],
            onUnit: (u) => fit.setExerciseUnits(exId, u),
            onSave: (v) => fit.setSessionWeightShown(exIdx, j, v),
          ),
        );
    Widget time() => _cell(
          durationLabel(st.sec ?? 0),
          onEdit: (context) => cardio
              ? _ruler(
                  context,
                  title: t.timeMinutesTitle,
                  value: ((st.sec ?? 0) / 60).roundToDouble(),
                  max: 300,
                  step: 1,
                  majorEvery: 5,
                  unit: 'min',
                  onSave: (v) => fit.setSessionSeconds(exIdx, j, (v * 60).round()),
                )
              : _ruler(
                  context,
                  title: t.timeSecondsTitle,
                  value: (st.sec ?? 0).toDouble(),
                  max: 3600,
                  step: 5,
                  majorEvery: 6,
                  format: (v) => clockLabel(v.round()),
                  onSave: (v) => fit.setSessionSeconds(exIdx, j, v.round()),
                ),
        );
    Widget distance() => _cell(
          fit.distanceValueFor(exId, st.km ?? 0),
          onEdit: (context) => _ruler(
            context,
            title: t.distanceTitle(fit.distanceUnitFor(exId)),
            value: fit.toDisplayKmFor(exId, st.km ?? 0),
            max: 100,
            step: 0.1,
            majorEvery: 10,
            unit: fit.distanceUnitFor(exId),
            onSave: (v) => fit.setSessionDistanceShown(exIdx, j, v),
          ),
        );
    return switch (mode) {
      'cardio' => [distance(), time()],
      'time' => [time(), if (!repsOnly) weight()],
      _ => [if (sided) ...[repsLeft(), repsRight()] else reps(), if (!repsOnly) weight()],
    };
  }

  List<String> _headers(String mode, bool repsOnly, bool sided, String unit, String dist) => switch (mode) {
        'cardio' => [t.distanceCol(dist.toUpperCase()), t.timeCol],
        'time' => [sided ? t.timePerSideCol : t.timeCol, if (!repsOnly) t.weightCol(unit.toUpperCase())],
        _ => [
            if (sided) ...[t.repsLeftCol, t.repsRightCol] else t.repsCol,
            if (!repsOnly) t.weightCol(unit.toUpperCase()),
          ],
      };

  Widget _setRow(GymColors gc, int exIdx, int j, SessionSet st, bool repsOnly, {LoggedSet? prev}) {
    final mode = fit.modeOf(fit.session?.exercises[exIdx].id ?? '');
    return Builder(
      builder: (ctx) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onLongPress: () {
          HapticFeedback.mediumImpact();
          _kindSheet(ctx, exIdx, j, st.kind);
        },
        child: _setRowBody(gc, exIdx, j, st, repsOnly, mode, prev),
      ),
    );
  }

  Widget _setRowBody(
      GymColors gc, int exIdx, int j, SessionSet st, bool repsOnly, String mode, LoggedSet? prev) {
    final effort = _showsEffort(mode);
    final gap = effort ? _tightGap : _gap;
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: st.done ? gc.sageSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        SizedBox(
          width: _numCol,
          child: Builder(
            builder: (ctx) => Semantics(
              button: true,
              label: t.setType,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _kindSheet(ctx, exIdx, j, st.kind),
                child: _setBadge(gc, exIdx, j, st),
              ),
            ),
          ),
        ),
        SizedBox(width: gap),
        Expanded(flex: _prevFlex, child: _prevCell(gc, exIdx, j, prev)),
        for (final cell in _cells(exIdx, j, st, mode, repsOnly)) ...[
          SizedBox(width: gap),
          Expanded(flex: _cellFlex, child: cell),
        ],
        if (effort) ...[
          SizedBox(width: gap),
          SizedBox(width: _effortCol, child: _effortCell(gc, exIdx, j, st)),
        ],
        SizedBox(width: gap),
        Semantics(
          button: true,
          checked: st.done,
          label: t.markSet(j + 1),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => fit.toggleSetAt(exIdx, j),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Stack(clipBehavior: Clip.none, children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: st.done ? gc.sage : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(color: st.done ? gc.sage : gc.textTertiary, width: 2),
                    ),
                    child: st.done
                        ? Center(child: SvgPathIcon(Ic.checkBold, size: 14, color: Colors.white))
                        : null,
                  ),
                  if (fit.liveSetIsRecord(exIdx, j))
                    Positioned(top: -6, right: -8, child: RecordBadge(label: sentenceCase(t.personalRecord))),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  bool _showsEffort(String mode) => fit.logRpe && mode != 'cardio';

  Widget _effortCell(GymColors gc, int exIdx, int j, SessionSet st) {
    final rpe = st.rpe;
    return Builder(
      builder: (ctx) => Semantics(
        button: true,
        label: fit.usesRir ? 'RIR' : 'RPE',
        value: rpe == null ? null : fmt(fit.usesRir ? 10 - rpe : rpe),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _editEffort(ctx, exIdx, j, rpe),
          child: SizedBox(
            height: 44,
            child: Center(
              child: Container(
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: rpe == null ? Colors.transparent : gc.bgRaised2,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: rpe == null ? gc.border : Colors.transparent),
                ),
                child: Text(
                  rpe == null ? '–' : fmt(fit.usesRir ? 10 - rpe : rpe),
                  style: AppTheme.f(14,
                      weight: FontWeight.w700, color: rpe == null ? gc.textTertiary : gc.text),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editEffort(BuildContext context, int exIdx, int j, double? rpe) async {
    final rir = fit.usesRir;
    final v = await askRuler(context,
        title: rir ? 'RIR' : 'RPE',
        value: rir ? 10 - (rpe ?? 8) : rpe ?? 8,
        min: rir ? 0 : 1,
        max: rir ? 9 : 10,
        step: 0.5,
        majorEvery: 2,
        format: (v) => fmt(v),
        hint: rir ? t.rirHint : t.rpeHint,
        clearLabel: rpe == null ? null : t.none);
    if (v == null) return;
    fit.setSessionRpe(exIdx, j, v.isNaN ? null : (rir ? 10 - v : v));
  }

  Widget _setBadge(GymColors gc, int exIdx, int j, SessionSet st) {
    final sets = fit.session?.exercises[exIdx].sets ?? const <SessionSet>[];
    var working = 0;
    for (var i = 0; i <= j && i < sets.length; i++) {
      if (sets[i].counts) working++;
    }
    final tag = setKindTag(st.kind);
    final base = st.kind == SetKind.warmup
        ? tag
        : tag.isEmpty
            ? '$working'
            : '$working·$tag';
    final text = st.rpe == null || fit.logRpe ? base : '$base${fit.effortTag(st.rpe!)}';
    final label = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(text,
          maxLines: 1,
          softWrap: false,
          style: AppTheme.f(16, weight: FontWeight.w700, color: setKindColor(gc, st.kind))),
    );
    if (st.note.trim().isEmpty) return label;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Flexible(child: label),
      const SizedBox(width: 3),
      Icon(PhosphorIconsFill.notePencil, size: 10, color: gc.accent),
    ]);
  }

  Future<void> _kindSheet(BuildContext context, int exIdx, int j, SetKind current) async {
    await showAppSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheet) {
        final gc = sheet.gc;
        return StatefulBuilder(
          builder: (sheet, setSheet) {
            final live = fit.session?.exercises[exIdx].sets[j];
            final kindNow = live?.kind ?? current;
            return Container(
              padding: sheetPad(sheet),
              decoration: sheetDecoration(gc),
              child: SheetScroll(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SheetHandle(),
                    const SizedBox(height: 18),
                    Text(t.setType,
                        style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary, letterSpacing: 0.4)),
                    const SizedBox(height: 12),
                    SetKindOptions(
                      current: kindNow,
                      onPick: (kind) => setSheet(() => fit.setSetKind(exIdx, j, kind)),
                    ),
                    const SizedBox(height: 14),
                    SetNoteField(
                      initial: live?.note ?? '',
                      last: fit.previousFor(exIdx, j)?.note,
                      onChanged: (v) => fit.setSetNote(exIdx, j, v),
                    ),
                    const SizedBox(height: 18),
                    PrimaryButton(label: t.done, onTap: () => Navigator.of(sheet).pop()),
                    const SizedBox(height: 4),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        Navigator.of(sheet).pop();
                        _deleteSet(context, exIdx, j);
                      },
                      child: SizedBox(
                        height: 48,
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(PhosphorIconsRegular.trash, size: 16, color: gc.danger),
                          const SizedBox(width: 8),
                          Text(t.deleteSet,
                              style: AppTheme.f(14, weight: FontWeight.w600, color: gc.danger)),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _ruler(
    BuildContext context, {
    required String title,
    required double value,
    required double max,
    required double step,
    required void Function(double) onSave,
    int majorEvery = 10,
    String unit = '',
    String Function(double)? format,
    bool typedDecimals = false,
    bool typeFirst = false,
    List<RulerUnit> units = const [],
    ValueChanged<String>? onUnit,
  }) async {
    final v = await askRuler(context,
        units: units,
        onUnit: onUnit,
        title: title,
        value: value,
        min: 0,
        max: max,
        step: step,
        unit: unit,
        majorEvery: majorEvery,
        format: format,
        tickLabel: format,
        typedDecimals: typedDecimals,
        typeFirst: typeFirst);
    if (v != null) onSave(v);
  }
}
