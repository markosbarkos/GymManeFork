import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'course_sheets.dart' show partName;
import 'exercise_art.dart';
import 'exercise_preview.dart';
import 'glass.dart';
import 'look_kit.dart';
import 'tones.dart';
import 'ui_kit.dart';

const kFeatIcon = PhosphorIconsFill.mountains;

String _featTitle(Feat feat) => switch (feat) {
      Feat.workout => t.featWorkout,
      Feat.pushUp => t.featPushUp,
      Feat.dip => t.featDip,
      Feat.squat => t.featSquat,
      Feat.bench => t.featBench,
      Feat.pullUp => t.featPullUp,
      Feat.deadlift => t.featDeadlift,
      Feat.pistol => t.featPistol,
      Feat.lSit => t.featLSit,
      Feat.handstand => t.featHandstand,
      Feat.muscleUp => t.featMuscleUp,
      Feat.frontLever => t.featFrontLever,
      Feat.humanFlag => t.featHumanFlag,
      Feat.planche => t.featPlanche,
    };

String featName(String key) {
  final [name, ...rest] = key.split(':');
  final feat = Feat.values.asNameMap()[name];
  if (feat != null) return _featTitle(feat);
  final n = int.tryParse(rest.firstOrNull ?? '') ?? 0;
  return switch (FeatLine.values.asNameMap()[name]) {
    FeatLine.workouts => t.workoutsN(n),
    FeatLine.hours => t.featDoneHours(n),
    FeatLine.weeks => t.featDoneWeeks(n),
    FeatLine.course => t.featDonePart(partName(n - 1)),
    FeatLine.nights => t.featDoneNights(n),
    FeatLine.steps => t.featDoneSteps(n),
    FeatLine.protein => t.featDoneProtein(n),
    null => '',
  };
}

(IconData, Color, String) _lineLook(FeatLine line) => switch (line) {
      FeatLine.workouts => (PhosphorIconsFill.barbell, Tone.green.color, t.featLineWorkouts),
      FeatLine.hours => (PhosphorIconsFill.timer, Tone.green.color, t.featLineHours),
      FeatLine.weeks => (PhosphorIconsFill.calendarCheck, Tone.green.color, t.featLineWeeks),
      FeatLine.course => (PhosphorIconsFill.path, Tone.green.color, t.yourCourse),
      FeatLine.nights => (PhosphorIconsFill.moon, Tone.gold.color, t.featLineNights),
      FeatLine.steps => (PhosphorIconsFill.footprints, Tone.green.color, t.featLineSteps),
      FeatLine.protein => (PhosphorIconsFill.egg, Tone.peach.color, t.featLineProtein),
    };

bool _roomy(BuildContext context) =>
    (MediaQuery.sizeOf(context).width - 96) / 2 >= MediaQuery.textScalerOf(context).scale(132);

Future<void> showFeats(BuildContext context) async {
  fit.countFeatDays();
  final fresh = fit.newFeats;
  await showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AnimatedBuilder(animation: fit, builder: (context, _) => _FeatsSheet(fresh)),
  );
  fit.seeFeats();
}

class _FeatsSheet extends StatelessWidget {
  const _FeatsSheet(this.fresh);

  static const _ahead = 4;

  final Set<String> fresh;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final done = fit.feats.earned.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final ahead = fit.featsAhead.take(_ahead).toList();
    final lines = FeatLine.values.where(fit.featLineShown).toList();
    return AppSheet(children: [
      SheetTitle(t.featsTitle),
      const SizedBox(height: 16),
      _grid([
        for (final MapEntry(key: feat, value: on) in done) _FeatTile(feat, on: on, fresh: fresh.contains(feat.name)),
      ]),
      for (final line in lines) ...[
        const SizedBox(height: 8),
        _FeatRow(line, fresh: fresh.any((key) => key.startsWith('${line.name}:'))),
      ],
      if (ahead.isNotEmpty) ...[
        if (done.isNotEmpty || lines.isNotEmpty) ...[
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 6, bottom: 10),
            child: Text(t.recoveryNext, style: AppTheme.f(17, weight: FontWeight.w800, color: gc.text)),
          ),
        ],
        _grid([for (final feat in ahead) _FeatTile(feat)]),
      ],
    ]);
  }

  Widget _grid(List<Widget> tiles) => Column(children: [
        for (var i = 0; i < tiles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: tiles[i]),
            const SizedBox(width: 8),
            Expanded(child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox.shrink()),
          ]),
        ],
      ]);
}

class _FeatTile extends StatelessWidget {
  const _FeatTile(this.feat, {this.on, this.fresh = false});

  final Feat feat;
  final DateTime? on;
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final ex = fit.featExercise(feat), name = _featTitle(feat);
    final lift = kFeatLifts.containsKey(feat) && on == null;
    final line = switch (on) {
      final on? => fresh ? t.recapTickFresh : t.shortDate(on),
      null when lift => t.featOfWeight(
          fit.weightValue(fit.feats.lifted[feat] ?? 0), fit.weightLabel(fit.featWeight)),
      null => '',
    };
    return Semantics(
      button: true,
      label: '$name $line',
      excludeSemantics: true,
      onTap: () => showExercisePreview(context, ex),
      child: Pressable(
        scale: 0.97,
        onTap: () => showExercisePreview(context, ex),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
          decoration: BoxDecoration(
            color: on == null ? null : gc.bgRaised2,
            border: Border.all(color: on == null ? gc.border : gc.bgRaised2, width: 1.5),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Opacity(
              opacity: on == null ? 0.4 : 1,
              child: ExerciseArt(slug: ex.art, height: 104, bordered: false, plain: true),
            ),
            const SizedBox(height: 10),
            for (final part in _roomy(context) ? [name] : [name.split(' ').first, name.split(' ').skip(1).join(' ')])
              _words(context, part, 22,
                  AppTheme.f(15.5, weight: FontWeight.w800, color: on == null ? gc.textSecondary : gc.text)),
            _words(context, line, 19,
                AppTheme.f(13.5, weight: FontWeight.w700, color: fresh ? Place.train.ink : gc.textSecondary)),
          ]),
        ),
      ),
    );
  }

  Widget _words(BuildContext context, String text, double height, TextStyle style) => SizedBox(
        height: MediaQuery.textScalerOf(context).scale(height),
        width: double.infinity,
        child: FitText(text, style: style),
      );
}

class _FeatRow extends StatelessWidget {
  const _FeatRow(this.line, {required this.fresh});

  final FeatLine line;
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final (icon, color, label) = _lineLook(line);
    final course = line == FeatLine.course;
    final now = fit.featNow(line), next = fit.featNext(line);
    final share = course ? (fit.feats.step - 1) % kPartSteps / kPartSteps : now / next;
    final value = course ? partName(now) : t.doneOf(now, next);
    return Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 66),
        padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 18, 8),
        decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(26)),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(18)),
            child: Icon(icon, size: 23, color: color),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  child: _roomy(context)
                      ? FitText(label, style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text))
                      : Text(label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text, height: 1.2)),
                ),
                const SizedBox(width: 10),
                Text(value,
                    style: AppTheme.f(14.5, weight: FontWeight.w700, color: fresh ? Place.train.ink : gc.textSecondary)),
              ]),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 6,
                  child: ColoredBox(
                    color: gc.bgRaised,
                    child: FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: share.clamp(0.0, 1.0),
                      child: ColoredBox(color: color),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
