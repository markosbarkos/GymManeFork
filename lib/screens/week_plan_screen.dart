import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/desktop.dart';
import '../l10n/l10n.dart';
import '../models/workout.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/body_map.dart';
import '../widgets/dialogs.dart';
import '../widgets/entrance.dart';
import '../widgets/glass.dart';
import '../widgets/look_kit.dart';
import '../widgets/svg_icon.dart';
import '../widgets/ui_kit.dart';
import 'routines_screen.dart' show sheetOption, showShareWeek;

class WeekPlanScreen extends StatelessWidget {
  const WeekPlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final wide = DesktopScope.of(context);
    return RiseScope(
      id: 'week-plan',
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              key: const PageStorageKey('week-plan'),
              clipBehavior: Clip.none,
              padding: wide ? const EdgeInsets.fromLTRB(0, 30, 0, 48) : const EdgeInsets.fromLTRB(12, 8, 12, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: riseAll([
                  Row(children: [
                    TopKey(PhosphorIconsRegular.caretLeft, size: 22, label: t.back, onTap: fit.handleBack),
                    const SizedBox(width: 4),
                    Expanded(child: BigTitle(t.yourWeek)),
                    if (fit.activeRoutines.isNotEmpty)
                      TopKey(PhosphorIconsRegular.shareNetwork,
                          size: 23, label: t.shareWeek, onTap: () => showShareWeek(context)),
                  ]),
                  const SizedBox(height: 12),
                  LookSeg(
                    [(false, t.planFixedWeek), (true, t.planRotation)],
                    value: fit.rotation,
                    onPick: fit.setRotation,
                  ),
                  const SizedBox(height: 12),
                  _plan(context, gc),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _plan(BuildContext context, GymColors gc) => AnimatedSize(
        duration: Duration(milliseconds: fit.calmMotion ? 1 : 380),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: Duration(milliseconds: fit.calmMotion ? 0 : 320),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (current, previous) =>
              Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a.drive(CurveTween(curve: const Interval(0.45, 1))),
            child: SlideTransition(
              position: Tween(
                begin: Offset(child.key == const ValueKey(true) ? 0.06 : -0.06, 0),
                end: Offset.zero,
              ).animate(a),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(fit.rotation),
            child: fit.rotation
                ? _rotationCard(context, gc)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SoftCard(
                        radius: 32,
                        borderColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                        child: Column(children: [for (int i = 0; i < 7; i++) _dayRow(context, gc, i)]),
                      ),
                      if (fit.activeRoutines.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _plansRow(context, gc),
                      ],
                    ],
                  ),
          ),
        ),
      );

  Widget _plansRow(BuildContext context, GymColors gc) {
    Widget chip(String label, bool active, VoidCallback onTap, {IconData? icon}) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              color: active ? gc.ember : gc.bgRaised,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: active ? gc.ember : gc.border),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: gc.textSecondary),
                const SizedBox(width: 5),
              ],
              Text(label,
                  style: AppTheme.f(12.5,
                      weight: FontWeight.w600, color: active ? gc.onEmber : (icon != null ? gc.textSecondary : gc.text))),
            ]),
          ),
        );

    return SingleChildScrollView(
      key: const PageStorageKey('h-week_plan-plans'),
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final p in fit.savedPlans) ...[
          chip(p.name, p.id == fit.currentPlanId, () {
            if (p.id == fit.currentPlanId) return _planMenu(context, p);
            HapticFeedback.selectionClick();
            fit.switchPlan(p.id);
          }),
          const SizedBox(width: 8),
        ],
        chip(t.planNew, false, () => _newPlanSheet(context), icon: PhosphorIconsBold.plus),
      ]),
    );
  }

  Future<void> _namePlan(BuildContext context, {required bool empty}) async {
    final name = await askText(context, title: t.planName, hint: t.planNameHint);
    if (name != null && name.trim().isNotEmpty) fit.savePlanAs(name, empty: empty);
  }

  void _newPlanSheet(BuildContext context) {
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
              SheetTitle(t.planNew, subtitle: t.plansHint),
              const SizedBox(height: 14),
              sheetOption(gc, PhosphorIconsRegular.floppyDisk, t.planSaveWeek, t.planSaveWeekHint, () {
                Navigator.pop(sheet);
                _namePlan(context, empty: false);
              }, trailing: PhosphorIconsRegular.caretRight),
              sheetOption(gc, PhosphorIconsRegular.calendarBlank, t.planEmptyWeek, t.planEmptyWeekHint, () {
                Navigator.pop(sheet);
                _namePlan(context, empty: true);
              }, trailing: PhosphorIconsRegular.caretRight),
            ],
          )),
        );
      },
    );
  }

  void _planMenu(BuildContext context, SavedPlan p) {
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
              SheetTitle(p.name, subtitle: t.plansHint),
              const SizedBox(height: 14),
              OptionGroup([
                OptionItem(t.planRename, icon: PhosphorIconsRegular.pencilSimple, onTap: () async {
                  Navigator.pop(sheet);
                  final name = await askText(context, title: t.planName, initial: p.name, hint: t.planNameHint);
                  if (name != null) fit.renamePlan(p.id, name);
                }),
                OptionItem(t.planDelete, icon: PhosphorIconsRegular.trash, danger: true, onTap: () async {
                  Navigator.pop(sheet);
                  final ok = await askConfirm(context,
                      title: t.planDelete, body: t.planDeleteBody, confirmLabel: t.delete, danger: true);
                  if (ok) fit.deletePlan(p.id);
                }),
              ]),
            ],
          )),
        );
      },
    );
  }

  Widget _rotationCard(BuildContext context, GymColors gc) {
    final list = fit.rotationSteps;
    final step = fit.rotationStep;
    final routines = fit.rotationRoutines;
    return SoftCard(
      radius: 22,
      borderColor: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(routines.isEmpty ? t.rotationEmpty : t.rotationHint,
                style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.35)),
          ),
          if (list.length > 1) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(children: [
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      height: 5,
                      decoration: BoxDecoration(
                        color: i < step
                            ? gc.sage
                            : i == step
                                ? gc.ember
                                : gc.bgRaised2,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(t.rotationProgress(step, list.length),
                  style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textTertiary)),
            ),
          ],
          const SizedBox(height: 8),
          ReorderableListView(
            shrinkWrap: true,
            buildDefaultDragHandles: false,
            physics: const NeverScrollableScrollPhysics(),
            proxyDecorator: liftedRow(14),
            onReorderStart: reorderPicked,
            onReorderEnd: reorderDropped,
            onReorder: fit.reorderRotation,
            children: [
              for (var i = 0; i < list.length; i++)
                if (RoutinesState.isRestStep(list[i]))
                  _rotationRestRow(context, gc, list[i], i, i == step)
                else
                  _rotationRow(context, gc, list[i], fit.rotationStepRoutine(list[i])!, i, i == step,
                      routines.indexWhere((r) => r.id == RoutinesState.routineOfStep(list[i]))),
            ],
          ),
          _rotationAddRow(gc, PhosphorIconsBold.plus, t.rotationAdd, () => _pickRotation(context)),
          if (routines.isNotEmpty)
            _rotationAddRow(gc, PhosphorIconsRegular.bed, t.rotationAddRest, () {
              HapticFeedback.selectionClick();
              fit.addRotationRest();
            }),
          if (list.length > 1) ...[
            Divider(height: 1, thickness: 1, indent: 12, endIndent: 12, color: gc.border.withValues(alpha: 0.6)),
            Row(children: [
              Expanded(child: _rotationAction(gc, PhosphorIconsRegular.skipForward, t.rotationSkip, fit.skipRotation)),
              Container(width: 1, height: 18, color: gc.border),
              Expanded(
                child: _rotationAction(
                    gc, PhosphorIconsRegular.arrowCounterClockwise, t.rotationRestart, fit.restartRotation),
              ),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _rotationAddRow(GymColors gc, IconData icon, String label, VoidCallback onTap) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: gc.border, width: 1.5),
              ),
              child: Icon(icon, size: 13, color: gc.textSecondary),
            ),
            const SizedBox(width: 12),
            Text(label, style: AppTheme.f(14, weight: FontWeight.w600, color: gc.textSecondary)),
          ]),
        ),
      );

  Widget _rotationRestRow(BuildContext context, GymColors gc, String id, int i, bool isNext) {
    final done = i < fit.rotationStep;
    final today = isNext && fit.restingToday;
    return Container(
      key: ValueKey('rot-$id'),
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: isNext ? gc.sageSoft : gc.bgRaised,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _rotationRestMenu(context, id, isNext),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
              child: Row(children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isNext ? gc.sage : (done ? gc.sageSoft : gc.bgRaised2),
                    shape: BoxShape.circle,
                  ),
                  child: done
                      ? Icon(PhosphorIconsBold.check, size: 13, color: gc.sage)
                      : Icon(PhosphorIconsFill.bed, size: 14, color: isNext ? gc.bg : gc.textSecondary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.restDayShort,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
                      const SizedBox(height: 1),
                      Text(
                        [
                          if (today) t.rotationRestToday else if (isNext) t.rotationNext,
                          t.rotationRestHint,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(11.5,
                            weight: isNext ? FontWeight.w700 : FontWeight.w500,
                            color: isNext ? gc.sage : gc.textTertiary),
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ),
        ReorderableDragStartListener(
          index: i,
          child: Semantics(
            label: t.reorderHandle(t.restDayShort),
            child: SizedBox(
              width: 40,
              height: 48,
              child: Icon(PhosphorIconsRegular.dotsSixVertical, size: 18, color: gc.textTertiary),
            ),
          ),
        ),
      ]),
    );
  }

  void _rotationRestMenu(BuildContext context, String id, bool isNext) {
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
              SheetTitle(t.restDayShort, subtitle: t.rotationRestHint),
              const SizedBox(height: 14),
              OptionGroup([
                if (isNext)
                  OptionItem(t.rotationSkipRest, icon: PhosphorIconsRegular.skipForward, onTap: () {
                    Navigator.pop(sheet);
                    fit.skipRotation();
                  })
                else
                  OptionItem(t.rotationMakeNext, icon: PhosphorIconsRegular.flagPennant, onTap: () {
                    Navigator.pop(sheet);
                    fit.setRotationNext(id);
                  }),
                OptionItem(t.rotationRemove, icon: PhosphorIconsRegular.minusCircle, danger: true, onTap: () {
                  Navigator.pop(sheet);
                  fit.removeRotationRest(id);
                }),
              ]),
            ],
          )),
        );
      },
    );
  }

  Widget _rotationAction(GymColors gc, IconData icon, String label, VoidCallback onTap) => Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 14, color: gc.textSecondary),
              const SizedBox(width: 6),
              Flexible(
                child: FitText(label, style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary)),
              ),
            ]),
          ),
        ),
      );

  Widget _rotationRow(BuildContext context, GymColors gc, String stepId, Routine r, int i, bool isNext, int order) {
    final letter = String.fromCharCode(65 + order % 26);
    final done = i < fit.rotationStep;
    return Container(
      key: ValueKey('rot-$stepId'),
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: isNext ? gc.emberSoft : gc.bgRaised,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _rotationMenu(context, stepId, r, isNext),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
              child: Row(children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isNext ? gc.ember : (done ? gc.sageSoft : gc.bgRaised2),
                    shape: BoxShape.circle,
                  ),
                  child: done
                      ? Icon(PhosphorIconsBold.check, size: 13, color: gc.sage)
                      : Text(letter,
                          style: AppTheme.f(13, weight: FontWeight.w800, color: isNext ? gc.onEmber : gc.text)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(fit.routineTitle(r),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
                      const SizedBox(height: 1),
                      Text(
                        [
                          if (isNext) t.rotationNext,
                          t.exerciseCount(r.exerciseIds.length),
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(11.5,
                            weight: isNext ? FontWeight.w700 : FontWeight.w500,
                            color: isNext ? gc.ember : gc.textTertiary),
                      ),
                    ],
                  ),
                ),
                if (r.exerciseIds.isNotEmpty && fit.showMiniBody) ...[
                  const SizedBox(width: 8),
                  MiniBody(sets: fit.routineMuscleSets(r), height: 38),
                ],
              ]),
            ),
          ),
        ),
        ReorderableDragStartListener(
          index: i,
          child: Semantics(
            label: t.reorderHandle(fit.routineTitle(r)),
            child: SizedBox(
              width: 40,
              height: 48,
              child: Icon(PhosphorIconsRegular.dotsSixVertical, size: 18, color: gc.textTertiary),
            ),
          ),
        ),
      ]),
    );
  }

  void _rotationMenu(BuildContext context, String stepId, Routine r, bool isNext) {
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
                if (!isNext)
                  OptionItem(t.rotationMakeNext, icon: PhosphorIconsRegular.flagPennant, onTap: () {
                    Navigator.pop(sheet);
                    fit.setRotationNext(stepId);
                  }),
                if (r.exerciseIds.isNotEmpty)
                  OptionItem(titleCase(t.startWorkout), icon: PhosphorIconsRegular.play, onTap: () {
                    Navigator.pop(sheet);
                    fit.startRoutine(r);
                  }),
                OptionItem(t.editEntry, icon: PhosphorIconsRegular.pencilSimple, onTap: () {
                  Navigator.pop(sheet);
                  fit.openRoutine(r.id);
                }),
                OptionItem(t.routineAddAgain, icon: PhosphorIconsRegular.copySimple, onTap: () {
                  Navigator.pop(sheet);
                  fit.repeatRotationStep(stepId);
                }),
                OptionItem(t.rotationRemove, icon: PhosphorIconsRegular.minusCircle, danger: true, onTap: () {
                  Navigator.pop(sheet);
                  fit.removeRotationStep(stepId);
                }),
              ]),
            ],
          )),
        );
      },
    );
  }

  void _pickRotation(BuildContext context) {
    final routines = [
      for (final group in fit.routineGroups) ...fit.routinesInGroup(group),
      ...fit.routinesInGroup(''),
    ];
    if (routines.isEmpty) {
      fit.goMakeWorkout();
      return;
    }
    showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final gc = sheet.gc;
        return AnimatedBuilder(
          animation: fit,
          builder: (sheet, _) => Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.72),
            padding: sheetPad(sheet),
            decoration: sheetDecoration(gc),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                const SizedBox(height: 16),
                SheetTitle(t.rotationAdd, subtitle: t.rotationPickHint),
                const SizedBox(height: 14),
                Flexible(
                  child: OptionGroup(
                    scroll: true,
                    [
                      for (final r in routines)
                        OptionItem(
                          fit.routineTitle(r),
                          detail: fit.inRotation(r.id)
                              ? String.fromCharCode(65 + fit.rotationRoutines.indexOf(r) % 26)
                              : (r.group.isEmpty ? null : r.group),
                          selected: fit.inRotation(r.id),
                          onTap: () => fit.toggleRotationRoutine(r.id),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                PrimaryButton(label: t.done, onTap: () => Navigator.pop(sheet)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _dayRow(BuildContext context, GymColors gc, int i) {
    final weekday = fit.weekdayAt(i);
    final day = fit.dateForWeekday(i);
    final assigned = fit.routinesOn(day);
    final isToday = todayDate().weekday == weekday;
    final moved = fit.movedOn(day);
    return Pressable(
      scale: 0.98,
      onTap: () => _pickRoutine(context, weekday, day),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Text(t.weekdayShort(weekday),
                maxLines: 1,
                softWrap: false,
                style: AppTheme.f(14, weight: FontWeight.w600, color: isToday ? gc.ember : gc.text)),
            const SizedBox(width: 14),
            if (moved) ...[
              Icon(PhosphorIconsBold.arrowsLeftRight, size: 12, color: gc.brass),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(assigned.isEmpty ? t.restDayShort : assigned.map(fit.routineTitle).join(' + '),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(14, weight: FontWeight.w500, color: assigned.isNotEmpty ? gc.text : gc.textTertiary)),
            ),
            const SizedBox(width: 8),
            SvgPathIcon(Ic.chevronRight, size: 14, color: gc.textTertiary),
          ],
        ),
      ),
    );
  }

  void _pickRoutine(BuildContext context, int weekday, DateTime day) {
    final routines = [
      for (final group in fit.routineGroups) ...fit.routinesInGroup(group),
      ...fit.routinesInGroup(''),
    ];
    showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final gc = sheet.gc;
        return AnimatedBuilder(
          animation: fit,
          builder: (sheet, _) => Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.72),
          padding: sheetPad(sheet),
          decoration: sheetDecoration(gc),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              const SizedBox(height: 16),
              SheetTitle(titleCase(t.setDay(t.weekday(weekday).toUpperCase()))),
              if (fit.multiPlan) ...[
                const SizedBox(height: 4),
                Text(t.multiPlanHint, style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary)),
              ],
              if (fit.movedOn(day)) ...[
                const SizedBox(height: 14),
                OptionGroup([
                  OptionItem(
                    t.backToPlan,
                    icon: PhosphorIconsRegular.arrowCounterClockwise,
                    detail: fit.routinesOn(day).map(fit.routineTitle).join(' + '),
                    onTap: () {
                      fit.undoMoves(day);
                      Navigator.pop(sheet);
                    },
                  ),
                ]),
              ],
              const SizedBox(height: 14),
              Flexible(
                child: OptionGroup(
                  scroll: true,
                  [
                    OptionItem(
                      t.restDayShort,
                      icon: PhosphorIconsRegular.moonStars,
                      selected: fit.planIdsOn(weekday).isEmpty,
                      onTap: () {
                        fit.assignRoutineToDay(weekday, null);
                        Navigator.pop(sheet);
                      },
                    ),
                    for (final r in routines)
                      OptionItem(
                        fit.routineTitle(r),
                        detail: r.group.isEmpty ? null : r.group,
                        selected: fit.plannedOn(weekday, r.id),
                        onTap: () {
                          if (fit.multiPlan) return fit.togglePlanDay(weekday, r.id);
                          fit.assignRoutineToDay(weekday, r.id);
                          Navigator.pop(sheet);
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        );
      },
    );
  }
}
