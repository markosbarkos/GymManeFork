import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../catalog/exercise_catalog.dart';
import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/exercise_media.dart';
import '../widgets/exercise_preview.dart';
import '../widgets/glass.dart';
import '../widgets/ui_kit.dart';
import 'exercises_screen.dart' show showCreateExerciseSheet;

Future<void> showAddToSessionSheet(BuildContext context, {VoidCallback? before}) => _openPicker(
      context,
      pool: fit.sessionSuggestions,
      taken: fit.inSession,
      onPick: (id) {
        if (fit.inSession(id)) return;
        before?.call();
        fit.addExerciseToSession(id);
      },
    );

Future<void> showPicksSheet(BuildContext context) => _openPicker(
      context,
      pool: fit.pickPool,
      taken: fit.sessionPicks.contains,
      onPick: fit.togglePick,
      many: true,
    );

Future<void> _openPicker(
  BuildContext context, {
  required List<Exercise> Function() pool,
  required bool Function(String id) taken,
  required void Function(String id) onPick,
  bool many = false,
}) =>
    showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PickerSheet(host: context, pool: pool, taken: taken, onPick: onPick, many: many),
    );

class _PickerSheet extends StatelessWidget {
  const _PickerSheet({
    required this.host,
    required this.pool,
    required this.taken,
    required this.onPick,
    required this.many,
  });

  final BuildContext host;
  final List<Exercise> Function() pool;
  final bool Function(String id) taken;
  final void Function(String id) onPick;
  final bool many;

  void _pick(BuildContext context, String id) {
    if (!many) Navigator.of(context).pop();
    onPick(id);
  }

  void _create(BuildContext context, String name) {
    Navigator.of(context).pop();
    if (host.mounted) showCreateExerciseSheet(host, initialName: name, onCreated: onPick);
  }

  @override
  Widget build(BuildContext context) => Container(
        height: MediaQuery.sizeOf(context).height * 0.86,
        padding: EdgeInsets.only(top: 12, bottom: 14 + MediaQuery.paddingOf(context).bottom),
        decoration: sheetDecoration(context.gc),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          Expanded(
            child: ExercisePickList(
              pool: pool,
              first: fit.selectedMuscles,
              taken: taken,
              many: many,
              onPick: (id) => _pick(context, id),
              onCreate: (name, _) => _create(context, name),
            ),
          ),
          if (many)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: PrimaryButton(label: t.breathDone, onTap: () => Navigator.of(context).pop()),
            ),
        ]),
      );
}

class ExercisePickList extends StatefulWidget {
  const ExercisePickList({
    super.key,
    required this.pool,
    required this.taken,
    required this.onPick,
    required this.onCreate,
    this.first = const [],
    this.chosen = _none,
    this.many = false,
    this.side = 20,
    this.fill,
  });

  final List<Exercise> Function() pool;
  final List<String> first;
  final List<Exercise> Function() chosen;
  final bool Function(String id) taken;
  final void Function(String id) onPick;
  final void Function(String name, void Function(String id) made) onCreate;
  final bool many;
  final double side;
  final Color? fill;

  static List<Exercise> _none() => const [];

  @override
  State<ExercisePickList> createState() => _ExercisePickListState();
}

class _ExercisePickListState extends State<ExercisePickList> {
  final _search = TextEditingController();
  late final List<String> _muscles = [
    ...widget.first,
    for (final zone in kBodyZones.values)
      for (final m in zone)
        if (!widget.first.contains(m)) m,
  ];
  late final List<Exercise> _usual = widget.pool();
  late List<Exercise> _top = widget.chosen();
  String? _muscle;
  int _fresh = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Exercise> get _shown {
    final q = _search.text.trim();
    if (q.isNotEmpty) return fit.trainSearchResults(q);
    if (_muscle != null) return fit.pickPool(_muscle);
    return _top.isEmpty ? _usual : [..._top, for (final ex in _usual) if (!_top.contains(ex)) ex];
  }

  void _pick(String id) {
    HapticFeedback.selectionClick();
    widget.onPick(id);
    if (widget.many && mounted) setState(() {});
  }

  void _made(String id) {
    if (!mounted) return;
    final chosen = widget.chosen();
    _search.clear();
    setState(() {
      _top = [for (final ex in chosen) if (ex.id == id) ex, for (final ex in chosen) if (ex.id != id) ex];
      _muscle = null;
      _fresh++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final list = _shown, side = widget.side, fill = widget.fill ?? gc.bgRaised2;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: Row(children: [
          Expanded(
            child: SearchField(
              controller: _search,
              hint: t.searchExercises,
              color: fill,
              onChanged: (_) => setState(() => _top = widget.chosen()),
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            label: sentenceCase(t.newExercise),
            child: Pressable(
              scale: 0.92,
              onTap: () => widget.onCreate(_search.text.trim(), _made),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
                child: Icon(PhosphorIconsRegular.plus, size: 19, color: gc.text),
              ),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 34,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: side),
          itemCount: _muscles.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final m = _muscles[i], on = m == _muscle && _search.text.trim().isEmpty;
            return Center(
              child: Pill(
                label: t.muscle(m),
                bg: on ? gc.ember : fill,
                fg: on ? gc.onEmber : gc.textSecondary,
                onTap: () {
                  HapticFeedback.selectionClick();
                  _search.clear();
                  setState(() {
                    _top = widget.chosen();
                    _muscle = on ? null : m;
                  });
                },
                hPad: 14,
                vPad: 7,
                fontSize: 13,
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: list.isEmpty
            ? Center(
                child: Text(t.noMatches, style: AppTheme.f(14, weight: FontWeight.w600, color: gc.textSecondary)))
            : ScrollFade(
                child: ListView.separated(
                  key: ValueKey((_muscle, _search.text, _fresh)),
                  padding: EdgeInsets.fromLTRB(side, 0, side, 12),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final ex = list[i], on = widget.taken(ex.id);
                    return PickRow(
                      ex: ex,
                      fill: widget.fill,
                      selected: widget.many ? on : null,
                      icon: on ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.plus,
                      ink: on ? gc.text : gc.textSecondary,
                      onTap: on && !widget.many ? null : () => _pick(ex.id),
                    );
                  },
                ),
              ),
      ),
    ]);
  }
}

class PickRow extends StatelessWidget {
  const PickRow({
    super.key,
    required this.ex,
    required this.icon,
    required this.ink,
    required this.onTap,
    this.selected,
    this.fill,
  });

  final Exercise ex;
  final IconData icon;
  final Color ink;
  final VoidCallback? onTap;
  final bool? selected;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final last = fit.lastSetsFor(ex.id).isNotEmpty;
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        scale: 0.98,
        onTap: onTap,
        onLongPress: () => showExercisePreview(context, ex),
        child: Opacity(
          opacity: fit.fitsHere(ex) ? 1 : 0.55,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
            decoration: BoxDecoration(color: fill ?? gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              Semantics(
                button: true,
                label: exerciseName(ex),
                child: GestureDetector(
                  onTap: () => showExercisePreview(context, ex),
                  child: SizedBox(width: 52, child: ExerciseMedia(ex: ex, height: 52, radius: 13, bordered: false)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(exerciseName(ex),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text, height: 1.25)),
                  const SizedBox(height: 2),
                  Text(
                      [muscleLabel(ex.primary), t.equipment(ex.equipment), if (last) t.swapDoneBefore].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.textSecondary)),
                ]),
              ),
              const SizedBox(width: 10),
              if (fit.favorites[ex.id] == true) ...[
                Icon(PhosphorIconsFill.star, size: 14, color: gc.accent),
                const SizedBox(width: 8),
              ],
              Icon(icon, size: 20, color: ink),
            ]),
          ),
        ),
      ),
    );
  }
}

Future<void> showPickSheet(BuildContext context, String id) async {
  final ex = fit.exerciseById(id);
  if (ex == null) return;
  final to = await showAppSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final gc = sheet.gc;
      final others = fit.alikes(ex).where((e) => !fit.isPicked(e.id)).toList();
      return Container(
        padding: sheetPad(sheet, bottom: 20),
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.86),
        decoration: sheetDecoration(gc),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          SheetTitle(exerciseName(ex), subtitle: muscleLabel(ex.primary)),
          const SizedBox(height: 16),
          Flexible(
            child: ScrollFade(
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: others.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) => PickRow(
                  ex: others[i],
                  icon: PhosphorIconsRegular.arrowsLeftRight,
                  ink: gc.textSecondary,
                  onTap: () => Navigator.of(sheet).pop(others[i].id),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          OptionGroup([
            OptionItem(t.removePick,
                icon: PhosphorIconsRegular.trash, danger: true, onTap: () => Navigator.of(sheet).pop('')),
          ]),
        ]),
      );
    },
  );
  if (to == null) return;
  to.isEmpty ? fit.togglePick(id) : fit.replacePick(id, to);
}
