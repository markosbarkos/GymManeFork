import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/workout.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/body_map.dart';
import '../widgets/keyboard_guard.dart';
import '../widgets/look_kit.dart';
import '../widgets/ui_kit.dart';
import 'exercise_picker.dart';
import 'exercises_screen.dart' show showCreateExerciseSheet;
import 'onboarding_screen.dart';

class MakeWorkoutScreen extends StatefulWidget {
  const MakeWorkoutScreen({super.key});

  @override
  State<MakeWorkoutScreen> createState() => _MakeWorkoutScreenState();
}

class _MakeWorkoutScreenState extends State<MakeWorkoutScreen> {
  late final List<String> _picks;
  late final TextEditingController _name;
  String _offered = '';
  int _at = 1;
  bool _back = false;

  @override
  void initState() {
    super.initState();
    fit.resumeNewWorkout();
    _picks = [...fit.newPicks];
    _name = TextEditingController(text: fit.newName);
    setupBack = _leave;
  }

  @override
  void dispose() {
    if (setupBack == _leave) setupBack = null;
    _name.dispose();
    super.dispose();
  }

  bool _leave() {
    if (_at == 1) return false;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _back = true;
      _at = 1;
    });
    return true;
  }

  void _keep() => fit.keepNewWorkout(_picks, _name.text == _offered ? '' : _name.text);

  void _toggle(String id) {
    setState(() {
      if (!_picks.remove(id)) _picks.add(id);
    });
    _keep();
  }

  void _next() {
    if (_picks.isEmpty) {
      HapticFeedback.heavyImpact();
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final name = fit.workoutNameFor(_picks);
    if (_name.text.trim().isEmpty || _name.text == _offered) _name.text = name;
    _offered = name;
    setState(() {
      _back = false;
      _at = 2;
    });
  }

  void _save() {
    FocusManager.instance.primaryFocus?.unfocus();
    fit.finishMakeWorkout(_picks, _name.text);
  }

  @override
  Widget build(BuildContext context) {
    final typing = KeyboardSpace.of(context) > 60;
    return SetupSteps(
      at: _at,
      total: 2,
      back: _back,
      onBack: () => _leave() ? null : fit.handleBack(),
      child: LayoutBuilder(
        builder: (context, room) => LookCard(
          child: TallEnough(
            height: typing ? 200 : 250,
            child: _at == 1
                ? _exercises(context, typing, room.maxHeight < 430)
                : _naming(context, typing, room.maxHeight < 330),
          ),
        ),
      ),
    );
  }

  Widget _exercises(BuildContext context, bool typing, bool low) => Column(children: [
        if (!low) ...[
          CardHead(t.whichExercises, line: _picks.isEmpty ? t.whereLine : t.itemsPicked(_picks.length)),
          const SizedBox(height: 14),
        ],
        Expanded(
          key: const ValueKey('list'),
          child: ExercisePickList(
            pool: () => fit.usualPicks,
            chosen: () => [for (final id in _picks) ?fit.exerciseById(id)],
            taken: _picks.contains,
            onPick: _toggle,
            onCreate: (name, made) => showCreateExerciseSheet(context, initialName: name, onCreated: (id) {
              if (!mounted) return;
              if (!_picks.contains(id)) _toggle(id);
              made(id);
            }),
            many: true,
            side: 6,
            fill: softFill(context.gc),
          ),
        ),
        if (!typing) ...[
          const SizedBox(height: 8),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: _picks.isEmpty ? 0.38 : 1,
            child: Dock([
              DockKey(
                  icon: PhosphorIconsBold.caretRight,
                  label: titleCase(t.next),
                  main: true,
                  height: low ? 52 : 70,
                  onTap: _next),
            ]),
          ),
        ],
      ]);

  Widget _naming(BuildContext context, bool typing, bool low) {
    final gc = context.gc;
    final sets = fit.routineMuscleSets(Routine('', '', [..._picks]));
    return Column(children: [
      if (!low || !typing) ...[
        CardHead(t.nameIt, line: t.exerciseCount(_picks.length)),
        const SizedBox(height: 18),
      ],
      Padding(
        key: const ValueKey('name'),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: softFill(gc), borderRadius: BorderRadius.circular(28)),
          child: TextField(
            controller: _name,
            onChanged: (_) => _keep(),
            minLines: 1,
            maxLines: 2,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            style: AppTheme.f(21, weight: FontWeight.w800, color: gc.text),
            cursorColor: gc.accent,
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              hintText: t.routineName,
              hintStyle: AppTheme.f(21, weight: FontWeight.w800, color: gc.textTertiary),
            ),
          ),
        ),
      ),
      Expanded(
        key: const ValueKey('body'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: LayoutBuilder(
            builder: (context, room) => room.maxHeight < 120
                ? const SizedBox.shrink()
                : Center(child: MiniBody(sets: sets, height: math.min(room.maxHeight, room.maxWidth * kBodyAspect))),
          ),
        ),
      ),
      if (!typing) Dock([DockKey(icon: PhosphorIconsBold.check, label: titleCase(t.save), main: true, onTap: _save)]),
    ]);
  }
}
