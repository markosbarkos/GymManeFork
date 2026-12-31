import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/desktop.dart';
import '../catalog/program_templates.dart';
import '../l10n/l10n.dart';
import '../models/workout.dart';
import '../services/plan_pdf.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/entrance.dart';
import '../widgets/exercise_media.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/look_kit.dart';
import '../widgets/routine_folder.dart';
import '../widgets/ui_kit.dart';
import 'circuit_screen.dart';
import 'plan_import_sheet.dart';

class RoutinesScreen extends StatelessWidget {
  const RoutinesScreen({super.key});

  bool get _none => fit.routines.isEmpty && fit.circuits.isEmpty && !_planned;

  bool get _planned => fit.rotating || fit.weeklyPlan.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final wide = DesktopScope.of(context);
    final head = Row(children: [
      TopKey(PhosphorIconsRegular.caretLeft, size: 22, label: t.back, onTap: fit.backFromRoutines),
      const SizedBox(width: 4),
      Expanded(child: BigTitle(t.myWorkouts)),
      TopKey(PhosphorIconsBold.dotsThree, label: t.moreOptions, onTap: () => _showMore(context)),
    ]);
    if (wide) return _desktop(context, head);
    return RiseScope(
      id: 'routines',
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, room) => SingleChildScrollView(
            key: const PageStorageKey('routines'),
            clipBehavior: Clip.none,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: riseAll([
                head,
                const SizedBox(height: 12),
                _ways(_none ? (room.maxHeight * 0.5).clamp(176, fit.aiOn ? 420 : 220) : 176),
                ..._saved(context),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _desktop(BuildContext context, Widget head) => RiseScope(
        id: 'routines',
        child: SingleChildScrollView(
          key: const PageStorageKey('routines'),
          clipBehavior: Clip.none,
          padding: const EdgeInsets.fromLTRB(32, 30, 32, 48),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ...riseAll([head]),
            const SizedBox(height: 22),
            if (_none)
              Center(
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: Rise(index: 1, child: _ways(320))),
              )
            else
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 400, child: Rise(index: 1, child: _ways(260))),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: riseAll(_saved(context, top: 0), from: 2),
                  ),
                ),
              ]),
          ]),
        ),
      );

  Widget _ways(double height) => Row(children: [
        Expanded(
          child: WayTile(t.createCustom,
              icon: PhosphorIconsRegular.plus, height: height, main: true, onTap: fit.goMakeWorkout),
        ),
        if (fit.aiOn) ...[
          const SizedBox(width: 10),
          Expanded(
            child: WayTile(t.generateWithAi,
                icon: PhosphorIconsRegular.sparkle, height: height, onTap: fit.goAiPlan),
          ),
        ],
      ]);

  List<Widget> _saved(BuildContext context, {double top = 10}) {
    final gc = context.gc;
    final loose = fit.routinesInGroup('');
    return [
      if (_planned) ...[SizedBox(height: top), _weekRow(gc)],
      for (final group in fit.routineGroups) ...[
        const SizedBox(height: 10),
        _groupBlock(context, gc, group),
      ],
      if (loose.isNotEmpty) ...[
        SizedBox(height: _planned || fit.routineGroups.isNotEmpty ? 10 : top),
        _rows(context, loose),
      ],
      if (fit.circuits.isNotEmpty) ...[const SizedBox(height: 22), const CircuitSection()],
      if (fit.archivedRoutines.isNotEmpty) ...[
        const SizedBox(height: 10),
        _archivedHeader(gc),
        AnimatedSize(
          duration: Duration(milliseconds: fit.calmMotion ? 1 : 340),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: fit.showArchivedRoutines
              ? Opacity(opacity: 0.6, child: _rows(context, fit.archivedRoutines))
              : const SizedBox(width: double.infinity),
        ),
      ],
    ];
  }

  Widget _rows(BuildContext context, List<Routine> list) => Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(color: context.gc.bgRaised, borderRadius: BorderRadius.circular(32)),
        child: Column(children: [
          for (final r in list) WorkoutRow(routine: r, onMenu: () => showRoutineMenu(context, r)),
        ]),
      );

  String get _weekLine {
    if (fit.rotating) {
      final next = fit.rotationUpcoming, place = t.introOf(fit.rotationStep + 1, fit.rotationSteps.length);
      return [
        fit.restingToday ? t.restDayShort : place,
        if (next != null) t.rotationRestUpNext(fit.routineTitle(next)),
      ].join(' · ');
    }
    final today = todayDate();
    final now = fit.pendingRoutinesOn(today);
    if (now.isNotEmpty) return t.planOn(t.rotationRestToday, now.map(fit.routineTitle).join(' + '));
    final next = fit.nextPlannedAfter(today);
    if (next == null) return t.planFixedWeek;
    final day = next.day == shiftDays(today, 1) ? t.tomorrow : titleCase(t.weekday(next.day.weekday));
    return t.planOn(day, fit.routineTitle(next.routine));
  }

  Widget _weekRow(GymColors gc) => Semantics(
        button: true,
        child: Pressable(
          scale: 0.98,
          onTap: fit.goWeekPlan,
          child: Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsetsDirectional.fromSTEB(12, 11, 18, 11),
            decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(28)),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(15)),
                child: Icon(
                    fit.rotating ? PhosphorIconsRegular.arrowsClockwise : PhosphorIconsRegular.calendarDots,
                    size: 25,
                    color: Place.train.ink),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(fit.rotating ? t.planRotation : t.yourWeek,
                      style: AppTheme.f(16, weight: FontWeight.w700, color: gc.text)),
                  const SizedBox(height: 2),
                  Text(_weekLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.textSecondary)),
                ]),
              ),
              const SizedBox(width: 12),
              Icon(PhosphorIconsBold.caretRight, size: 14, color: gc.textTertiary),
            ]),
          ),
        ),
      );

  Widget _archivedHeader(GymColors gc) {
    final open = fit.showArchivedRoutines;
    return Semantics(
      button: true,
      expanded: open,
      label: t.archivedRoutines,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: fit.toggleArchivedRoutines,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 13, 13, 13),
          child: Row(
            children: [
              Icon(PhosphorIconsRegular.archive, size: 19, color: gc.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(t.archivedRoutines,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(15.5, weight: FontWeight.w800, color: gc.textSecondary)),
              ),
              Text('${fit.archivedRoutines.length}',
                  style: AppTheme.f(14, weight: FontWeight.w700, color: gc.textSecondary)),
              const SizedBox(width: 6),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(PhosphorIconsBold.caretDown, size: 14, color: gc.textTertiary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _groupBlock(BuildContext context, GymColors gc, String name) {
    final list = fit.routinesInGroup(name);
    final open = !fit.collapsedGroups.contains(name);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _groupHeader(context, gc, name, list.length, open),
        AnimatedSize(
          duration: Duration(milliseconds: fit.calmMotion ? 1 : 340),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: open ? _rows(context, list) : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _groupHeader(BuildContext context, GymColors gc, String name, int count, bool open) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            expanded: open,
            label: name,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => fit.toggleGroupCollapsed(name),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 13, 0, 13),
                child: Row(
                  children: [
                    Icon(PhosphorIconsRegular.folderSimple, size: 19, color: gc.textSecondary),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.f(15.5, weight: FontWeight.w800, color: gc.text)),
                    ),
                    const SizedBox(width: 8),
                    Text('$count', style: AppTheme.f(14, weight: FontWeight.w700, color: gc.textSecondary)),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(PhosphorIconsBold.caretDown, size: 13, color: gc.textTertiary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Semantics(
          button: true,
          label: t.moreOptions,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _groupMenu(context, name, count),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 13, 13, 13),
              child: Icon(PhosphorIconsBold.dotsThree, size: 18, color: gc.textTertiary),
            ),
          ),
        ),
      ],
    );
  }

  void _groupMenu(BuildContext context, String name, int count) {
    showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) => AppSheet(
          children: [
            SheetTitle(name, subtitle: t.routineCount(count)),
            const SizedBox(height: 14),
            OptionGroup([
              if (fit.routineGroups.indexOf(name) > 0)
                OptionItem(t.groupMoveUp, icon: PhosphorIconsRegular.arrowUp, onTap: () {
                  Navigator.pop(sheet);
                  fit.moveGroup(name, -1);
                }),
              if (fit.routineGroups.indexOf(name) < fit.routineGroups.length - 1)
                OptionItem(t.groupMoveDown, icon: PhosphorIconsRegular.arrowDown, onTap: () {
                  Navigator.pop(sheet);
                  fit.moveGroup(name, 1);
                }),
              if (count > 1)
                OptionItem(t.routinesOrder, icon: PhosphorIconsRegular.arrowsDownUp, onTap: () {
                  Navigator.pop(sheet);
                  showRoutineOrderSheet(context, name);
                }),
              OptionItem(t.groupRename, icon: PhosphorIconsRegular.pencilSimple, onTap: () async {
                Navigator.pop(sheet);
                final next = await askText(context, title: t.groupRename, initial: name, hint: t.groupNameHint);
                if (next != null && next != name) fit.renameGroup(name, next);
              }),
              OptionItem(t.groupUngroup, icon: PhosphorIconsRegular.folderSimpleMinus, onTap: () {
                Navigator.pop(sheet);
                fit.renameGroup(name, '');
              }),
              OptionItem(t.groupDeleteAll, icon: PhosphorIconsRegular.trash, danger: true, onTap: () async {
                Navigator.pop(sheet);
                final ok = await askConfirm(
                  context,
                  title: t.groupDeleteTitle(name),
                  body: t.groupDeleteBody(t.routineCount(count)),
                  confirmLabel: t.delete,
                  danger: true,
                );
                if (ok) fit.deleteGroup(name);
              }),
            ]),
          ],
      ),
    );
  }
}

void _showMore(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        void go(VoidCallback act) {
          Navigator.pop(sheet);
          act();
        }

        return AppSheet(children: [
          SheetTitle(t.startNowTitle),
          const SizedBox(height: 14),
          Row(children: [
            for (final (i, (label, id, muscles)) in [
              (t.familyPush, 'I4hDWkc', ['chest', 'shoulders', 'triceps']),
              (t.familyPull, 'lBDjFxJ', ['back', 'biceps', 'trapezius']),
              (t.familyLegs, '6YUfHPL', ['quads', 'hamstrings', 'glutes']),
              (t.familyCore, 'plank-hold', ['abdomen', 'obliques']),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _kind(sheet.gc, label, id, () => go(() => fit.startWorkout(muscles)))),
            ],
          ]),
          const SizedBox(height: 10),
          OptionGroup([
            OptionItem(t.pickExercisesOption,
                icon: PhosphorIconsRegular.listPlus, onTap: () => go(fit.startPicking)),
            OptionItem(t.pickMuscles, icon: PhosphorIconsRegular.person, onTap: () => go(fit.startWorkout)),
          ]),
          const SizedBox(height: 22),
          OptionGroup([
            OptionItem(t.yourWeek, icon: PhosphorIconsRegular.calendarDots, onTap: () => go(fit.goWeekPlan)),
            OptionItem(t.templates,
                icon: PhosphorIconsRegular.stack, onTap: () => go(() => _showTemplates(context))),
            OptionItem(t.newTimedCircuit,
                icon: PhosphorIconsRegular.timer, onTap: () => go(() => showCircuitEditor(context))),
            OptionItem(t.importRoutines,
                icon: PhosphorIconsRegular.downloadSimple, onTap: () => go(() => showPlanImportSheet(context))),
            if (fit.activeRoutines.isNotEmpty)
              OptionItem(t.shareWeek,
                  icon: PhosphorIconsRegular.shareNetwork, onTap: () => go(() => showShareWeek(context))),
          ]),
        ]);
      },
    );

Widget _kind(GymColors gc, String label, String id, VoidCallback onTap) => Semantics(
      button: true,
      child: Pressable(
        scale: 0.96,
        onTap: onTap,
        child: Container(
          height: 116,
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(26)),
          child: Column(children: [
            Expanded(
              child: LayoutBuilder(
                builder: (_, box) => ExerciseMedia(
                    ex: fit.exerciseById(id)!, height: box.maxHeight, radius: 12, bordered: false, plain: true),
              ),
            ),
            const SizedBox(height: 6),
            FitText(label, style: AppTheme.f(15.5, weight: FontWeight.w800, color: gc.text)),
          ]),
        ),
      ),
    );

void showShareWeek(BuildContext context) {
  final planned = fit.activeRoutines.where((r) => [for (var d = 1; d <= 7; d++) ...fit.planIdsOn(d)].contains(r.id)).toList();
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
              const SizedBox(height: 18),
              sheetOption(gc, PhosphorIconsRegular.calendarDots, t.shareWeek, t.shareWeekHint, () {
                Navigator.pop(sheet);
                sharePlan(planned.isEmpty ? fit.activeRoutines : [
                  ...planned,
                  ...fit.activeRoutines.where((r) => !planned.contains(r)),
                ], title: t.weeklyPlan);
              }),
              sheetOption(gc, PhosphorIconsRegular.filePdf, t.pdfPlan, t.pdfPlanHint, () {
                Navigator.pop(sheet);
                sharePlanPdf(planned.isEmpty ? fit.activeRoutines : [
                  ...planned,
                  ...fit.activeRoutines.where((r) => !planned.contains(r)),
                ], week: true);
              }),
              const SizedBox(height: 14),
              Text(t.shareRoutine.toUpperCase(),
                  style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4)),
              const SizedBox(height: 8),
              for (final r in [
                for (final group in fit.routineGroups) ...fit.routinesInGroup(group),
                ...fit.routinesInGroup(''),
              ])
                sheetOption(
                  gc,
                  PhosphorIconsRegular.listChecks,
                  fit.routineTitle(r),
                  [if (r.group.isNotEmpty) r.group, t.exerciseCount(r.exerciseIds.length)].join(' · '),
                  () {
                    Navigator.pop(sheet);
                    sharePlan([r]);
                  },
                ),
            ],
          ),
        ),
      );
    },
  );
}

Widget sheetOption(GymColors gc, IconData icon, String title, String hint, VoidCallback onTap,
    {IconData trailing = PhosphorIconsRegular.shareNetwork}) {
  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(color: gc.emberSoft, borderRadius: BorderRadius.circular(11)),
          child: Icon(icon, size: 19, color: gc.ember),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(14, weight: FontWeight.w600, color: gc.text)),
              const SizedBox(height: 2),
              Text(hint,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textSecondary)),
            ],
          ),
        ),
        Icon(trailing, size: 16, color: gc.textSecondary),
      ]),
    ),
  );
}

void _showTemplates(BuildContext context) {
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
              SheetTitle(t.templates, subtitle: t.templatesHint),
              const SizedBox(height: 16),
              for (final template in kProgramTemplates)
                _templateCard(context, gc, sheet, template),
            ],
          ),
        ),
      );
    },
  );
}

Widget _templateCard(
    BuildContext context, GymColors gc, BuildContext sheet, ProgramTemplate template) {
  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () {
      final filled = fit.weeklyPlan.isNotEmpty;
      final made = fit.applyTemplate(template);
      Navigator.pop(sheet);
      if (made == 0 || !context.mounted) return;
      showNotchToast(context, t.templateAdded(made),
          subtitle: filled ? t.templateWeekKept : template.name,
          icon: PhosphorIconsFill.stack,
          accent: context.gc.sage);
    },
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: gc.bgRaised2,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: gc.emberSoft, borderRadius: BorderRadius.circular(12)),
            child: Icon(PhosphorIconsRegular.stack, size: 20, color: gc.ember),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(template.name,
                    style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text, letterSpacing: 0.5)),
                const SizedBox(height: 2),
                Text(t.templateBlurb(template.id),
                    style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary, height: 1.35)),
                const SizedBox(height: 4),
                Text(template.hasWeek ? t.dayCount(template.days.length) : t.workoutsN(template.days.length),
                    style: AppTheme.f(11, weight: FontWeight.w500, color: gc.textTertiary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(PhosphorIconsRegular.plus, size: 16, color: gc.textSecondary),
        ],
      ),
    ),
  );
}

void showTodayPlanMenu(BuildContext context, Routine r) {
  showAppSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final gc = sheet.gc;
      return Container(
        decoration: sheetDecoration(gc),
        clipBehavior: Clip.antiAlias,
        child: SheetScroll(padding: sheetPad(sheet), child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SizedBox(height: 16),
            SheetTitle(fit.routineTitle(r), subtitle: t.exerciseCount(r.exerciseIds.length)),
            const SizedBox(height: 14),
            OptionGroup([
              if (fit.rotating)
                OptionItem(t.rotationSkip, icon: PhosphorIconsRegular.skipForward, onTap: () {
                  Navigator.pop(sheet);
                  fit.skipRotation();
                })
              else
                OptionItem(t.moveToDay, icon: PhosphorIconsRegular.calendarDots, detail: t.moveToDayHint, onTap: () {
                  Navigator.pop(sheet);
                  showMoveDaySheet(context, r);
                }),
              OptionItem(t.editEntry, icon: PhosphorIconsRegular.pencilSimple, onTap: () {
                Navigator.pop(sheet);
                fit.openRoutine(r.id);
              }),
              OptionItem(fit.rotating ? t.planRotation : sentenceCase(t.weeklyPlan),
                  icon: PhosphorIconsRegular.listChecks, onTap: () {
                Navigator.pop(sheet);
                fit.goWeekPlan();
              }),
            ]),
          ],
        )),
      );
    },
  );
}

void showMoveDaySheet(BuildContext context, Routine r) {
  final today = todayDate();
  final days = [for (var i = 1; i <= 7; i++) shiftDays(today, i)];
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final gc = sheet.gc;
      return Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.8),
        padding: sheetPad(sheet),
        decoration: sheetDecoration(gc),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SizedBox(height: 16),
            SheetTitle(t.moveToDay, subtitle: '${fit.routineTitle(r)} · ${t.moveToDayHint}'),
            const SizedBox(height: 14),
            Flexible(
              child: OptionGroup(
                scroll: true,
                [
                  for (final (i, d) in days.indexed)
                    OptionItem(
                      i == 0 ? t.tomorrow : '${titleCase(t.weekday(d.weekday))} ${d.day}',
                      icon: PhosphorIconsRegular.calendarBlank,
                      detail: () {
                        final there = fit.routinesOn(d);
                        return there.isEmpty ? t.restDayShort : there.map(fit.routineTitle).join(' + ');
                      }(),
                      onTap: () {
                        Navigator.pop(sheet);
                        final undo = fit.moveRoutineDay(r.id, today, d);
                        if (undo == null) return;
                        HapticFeedback.lightImpact();
                        showNotchToast(context, t.movedToast,
                            subtitle: '${fit.routineTitle(r)} → ${i == 0 ? t.tomorrow : titleCase(t.weekday(d.weekday))}',
                            icon: PhosphorIconsFill.calendarCheck,
                            accent: context.gc.brass,
                            action: t.undo,
                            onTap: undo);
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

void showRoutineMenu(BuildContext context, Routine r, {bool editing = false}) {
  final host = Navigator.of(context).context;
  final own = const ['my-workout', 'routine-edit'].contains(fit.route) && fit.activeRoutineId == r.id;
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final gc = sheet.gc;
      return AppSheet(
          children: [
            SheetTitle(fit.routineTitle(r), subtitle: t.exerciseCount(r.exerciseIds.length)),
            const SizedBox(height: 14),
            OptionGroup([
              if (!editing)
                OptionItem(t.editEntry, icon: PhosphorIconsRegular.pencilSimple, onTap: () {
                  Navigator.pop(sheet);
                  fit.openRoutine(r.id);
                }),
              if (r.exerciseIds.isNotEmpty)
                OptionItem(titleCase(t.startWorkout), icon: PhosphorIconsRegular.play, onTap: () {
                  Navigator.pop(sheet);
                  fit.startRoutine(r);
                }),
              OptionItem(t.shareRoutine, icon: PhosphorIconsRegular.shareNetwork, onTap: () {
                Navigator.pop(sheet);
                sharePlan([r]);
              }),
              if (r.exerciseIds.isNotEmpty)
                OptionItem(t.pdfExport, icon: PhosphorIconsRegular.filePdf, onTap: () {
                  Navigator.pop(sheet);
                  sharePlanPdf([r]);
                }),
              if (!editing)
                OptionItem(t.duplicateRoutine, icon: PhosphorIconsRegular.copy, onTap: () {
                  Navigator.pop(sheet);
                  fit.duplicateRoutine(r.id);
                }),
              if (!r.archived && fit.routinesInGroup(r.group).length > 1)
                OptionItem(t.routinesOrder, icon: PhosphorIconsRegular.arrowsDownUp, onTap: () {
                  Navigator.pop(sheet);
                  showRoutineOrderSheet(host, r.group);
                }),
              OptionItem(r.archived ? t.restoreExercise : t.archiveRoutine,
                  icon: r.archived ? PhosphorIconsRegular.arrowUUpLeft : PhosphorIconsRegular.archive, onTap: () {
                Navigator.pop(sheet);
                final undo = fit.archiveRoutine(r.id, !r.archived);
                if (undo == null) return;
                if (own) fit.popRoute(fallback: 'routines');
                showNotchToast(
                  host,
                  t.routineArchived,
                  icon: PhosphorIconsFill.archive,
                  accent: gc.brass,
                  action: t.undo,
                  onTap: undo,
                  duration: const Duration(milliseconds: 3600),
                );
              }),
              if (!editing)
                OptionItem(t.delete, icon: PhosphorIconsRegular.trash, danger: true, onTap: () async {
                  Navigator.pop(sheet);
                  final ok = await askConfirm(
                    host,
                    title: t.deleteRoutine,
                    body: fit.routineTitle(r),
                    confirmLabel: t.delete,
                    danger: true,
                  );
                  if (!ok) return;
                  fit.deleteRoutine(r.id);
                  if (own) fit.popRoute(fallback: 'routines');
                }),
            ]),
          ],
      );
    },
  );
}

void showRoutineOrderSheet(BuildContext context, String group) {
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final gc = sheet.gc;
      return AnimatedBuilder(
        animation: fit,
        builder: (sheet, _) {
          final list = fit.routinesInGroup(group);
          return AppSheet(children: [
            SheetTitle(t.routinesOrder, subtitle: t.routinesOrderHint),
            const SizedBox(height: 16),
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              proxyDecorator: (child, _, _) => Material(color: Colors.transparent, child: child),
              onReorder: (from, to) {
                HapticFeedback.selectionClick();
                fit.reorderRoutines(group, from, to > from ? to - 1 : to);
              },
              children: [
                for (final (i, r) in list.indexed)
                  Container(
                    key: ValueKey(r.id),
                    margin: const EdgeInsets.only(bottom: 8),
                    constraints: const BoxConstraints(minHeight: 52),
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
                    decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
                    child: Row(children: [
                      Expanded(
                        child: Text(fit.routineTitle(r),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text)),
                      ),
                      ReorderableDragStartListener(
                        index: i,
                        child: SizedBox(
                          width: 48,
                          height: 44,
                          child: Icon(PhosphorIconsRegular.dotsSixVertical, size: 18, color: gc.textTertiary),
                        ),
                      ),
                    ]),
                  ),
              ],
            ),
          ]);
        },
      );
    },
  );
}
