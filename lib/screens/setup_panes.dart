import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/free_week.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/band_sheet.dart';
import '../widgets/body_rulers.dart';
import '../widgets/glass.dart';
import '../widgets/guide_kit.dart';
import '../widgets/keyboard_guard.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/look_kit.dart';
import '../widgets/paste_back.dart';
import '../widgets/tap_once.dart';
import '../widgets/ui_kit.dart';
import '../widgets/wheels.dart';

enum Setup { you, free, where, items, hard, by, band }

const kSpotIcons = {
  'home': PhosphorIconsRegular.house,
  'outdoors': PhosphorIconsRegular.treeEvergreen,
  'gym': PhosphorIconsRegular.barbell,
};

String setupTitle(Setup step) => switch (step) {
      Setup.you => t.aboutYou,
      Setup.free => t.whenFree,
      Setup.where => t.whereTitle,
      Setup.items => t.itemsTitle,
      Setup.hard => t.hardTitle,
      Setup.by => t.goTitle,
      Setup.band => t.bandYours,
    };

bool setupDone(Setup step) => switch (step) {
      Setup.you => fit.profile.birthday != null && fit.sexKnown,
      Setup.free => !fit.freeWeek.isEmpty,
      Setup.where => fit.gear.isNotEmpty,
      _ => true,
    };

class SetupPane extends StatefulWidget {
  const SetupPane(this.step, {super.key, required this.foot});

  final Setup step;
  final Widget foot;

  @override
  State<SetupPane> createState() => SetupPaneState();
}

class SetupPaneState extends State<SetupPane> with TapOnce {
  final _find = TextEditingController();
  int _day = fit.weekStartDay - 1;
  int _shake = 0;

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  void nudge() {
    if (widget.step == Setup.you && fit.profile.birthday == null) {
      _birthday();
    } else if (widget.step == Setup.free) {
      _time();
    } else {
      HapticFeedback.heavyImpact();
      setState(() => _shake++);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: fit,
        builder: (context, _) {
          final gc = context.gc;
          final keys = KeyboardSpace.of(context);
          final typing = keys > 60 && MediaQuery.sizeOf(context).height - keys < 320;
          final least = widget.step == Setup.items ? 200 + MediaQuery.textScalerOf(context).scale(60) : 0;
          return LayoutBuilder(
            builder: (context, room) => LookCard(
              child: Column(children: [
                typing || room.maxHeight < least
                    ? const SizedBox.shrink()
                    : CardHead(setupTitle(widget.step), line: _line),
                Expanded(
                  child: switch (widget.step) {
                    Setup.you => _you(gc),
                    Setup.free => _free(gc),
                    Setup.where => _where(),
                    Setup.items => _items(gc),
                    Setup.hard => _hard(),
                    Setup.by => _by(gc),
                    Setup.band => _band(),
                  },
                ),
                widget.foot,
              ]),
            ),
          );
        },
      );

  String? get _line => switch (widget.step) {
        Setup.you => null,
        Setup.free => t.whenFreeLine,
        Setup.where => t.whereLine,
        Setup.items => fit.spots.length == 1 ? t.placePresetName(fit.spots.single) : null,
        Setup.hard => t.hardLine,
        Setup.by => t.goLine,
        Setup.band => xiaomiStepLine() ?? (fit.xiaomiOn ? t.xiaomiSignedIn : t.bandYoursLine),
      };

  Widget _fill(List<Widget> children, {MainAxisAlignment at = MainAxisAlignment.start}) => CustomScrollView(
        physics: const ClampingScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(mainAxisAlignment: at, children: children),
          ),
        ],
      );

  Future<void> _birthday() async {
    final day = await askBirthday(context, fit.profile.birthday);
    if (day != null) fit.updateProfile(birthday: day);
  }

  void _height(int by) {
    final cm = fit.profile.heightCm;
    final to = fit.isInches ? ((cm / 2.54).round() + by) * 2.54 : cm.roundToDouble() + by;
    fit.updateProfile(heightDelta: to - cm);
  }

  void _weight(int by) {
    final kg = fit.profile.weightKg;
    final to = fit.isLb ? fit.toDisplayWeight(kg).round() + by.toDouble() : (kg * 2).round() / 2 + by / 2;
    fit.updateProfile(weightDelta: fit.fromDisplayWeight(to) - kg);
  }

  Widget _you(GymColors gc) {
    final p = fit.profile, born = p.birthday;
    return _fill(at: MainAxisAlignment.center, [
      const SizedBox(height: 16),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(children: [
          LookRow(
            t.birthDate,
            child: Semantics(
              button: true,
              child: Pressable(
                scale: 0.96,
                onTap: _birthday,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48, minWidth: 92),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(color: softFill(gc), borderRadius: BorderRadius.circular(24)),
                  child: Center(
                    widthFactor: 1,
                    child: Text(born == null ? t.pickIt : t.shortDateYear(born),
                        style: AppTheme.f(16, weight: FontWeight.w800, color: gc.text)),
                  ),
                ),
              ),
            ),
          ),
          LookRow(titleCase(t.heightLabel),
              child: BigStepper(
                  value: fit.heightLabel(p.heightCm), onStep: _height, onEdit: () => editHeight(context))),
          LookRow(titleCase(t.weightLabel),
              child: BigStepper(
                  value: fit.weightLabel(p.weightKg), onStep: _weight, onEdit: () => editBodyWeight(context))),
        ]),
      ),
      const SizedBox(height: 22),
      Shaking(
        turn: _shake,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(children: [
            for (final (i, (sex, label, icon)) in [
              ('female', t.female, PhosphorIconsRegular.genderFemale),
              ('male', t.male, PhosphorIconsRegular.genderMale),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _sex(gc, sex, label, icon)),
            ],
          ]),
        ),
      ),
      const SizedBox(height: 16),
    ]);
  }

  Widget _sex(GymColors gc, String sex, String label, IconData icon) {
    final on = fit.sexKnown && fit.profile.sex == sex;
    final ink = on ? kOnTone : gc.text;
    return Semantics(
      button: true,
      selected: on,
      child: Pressable(
        scale: 0.97,
        onTap: () {
          HapticFeedback.selectionClick();
          fit.pickSex(sex);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration:
              BoxDecoration(color: on ? Place.train.tone : softFill(gc), borderRadius: BorderRadius.circular(30)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 23, color: ink),
              const SizedBox(width: 9),
              Text(label, style: AppTheme.f(18, weight: FontWeight.w800, color: ink)),
            ]),
          ),
        ),
      ),
    );
  }

  Future<void> _time([FreeTime? was]) async {
    final day = _day, now = fit.freeWeek[day];
    final after = now.isEmpty ? 18 * 60 : now.last.to + 60;
    final from = after + 60 <= kDayMinutes ? after : 6 * 60;
    final picked = await askFreeTime(context, t.weekday(day + 1), was ?? (from: from, to: from + 60));
    if (picked != null) fit.setFreeWeek(fit.freeWeek.put(day, picked, instead: was));
  }

  Widget _free(GymColors gc) {
    final week = fit.freeWeek, times = week[_day];
    final other = week.days.where((d) => d != _day).firstOrNull;
    final course = fit.course, train = fit.trainTimes(course?.off == true ? 0 : fit.trainDays);
    return _fill([
      const SizedBox(height: 16),
      Shaking(
        turn: _shake,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Row(children: [
            for (var i = 0; i < 7; i++)
              Expanded(child: _dayKey(gc, fit.weekdayAt(i) - 1, week[fit.weekdayAt(i) - 1].isNotEmpty)),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsetsDirectional.only(start: 14, end: 4, top: 12, bottom: 4),
        child: Row(children: [
          Expanded(
            child: Text(t.weekday(_day + 1), style: AppTheme.f(21, weight: FontWeight.w800, color: gc.text)),
          ),
          Semantics(
            button: true,
            child: Pressable(
              onTap: _time,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(PhosphorIconsBold.plus, size: 16, color: Place.train.ink),
                  const SizedBox(width: 7),
                  Text(t.addTime, style: AppTheme.f(16, weight: FontWeight.w800, color: Place.train.ink)),
                ]),
              ),
            ),
          ),
        ]),
      ),
      for (final time in times)
        Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 8), child: _timeRow(gc, time)),
      if (times.isEmpty) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(t.notFree, style: AppTheme.f(17, weight: FontWeight.w700, color: gc.textSecondary)),
          ),
        ),
        if (other != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: BigChoice(t.sameTimes(t.weekdayInline(other + 1)),
                onTap: () => fit.setFreeWeek(week.withDay(_day, week[other]))),
          ),
      ],
      const Spacer(),
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: BigChoice(t.askAi, icon: PhosphorIconsRegular.sparkle, tint: Place.train.ink, onTap: () => showAskFreeTimes(context)),
      ),
      if (train.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
          child: SizedBox(
            width: double.infinity,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(course == null ? t.youStart : t.youTrain,
                  style: AppTheme.f(16, weight: FontWeight.w800, color: Place.train.ink)),
              Text(trainTimesLine(train),
                  style: AppTheme.f(21, weight: FontWeight.w900, color: gc.text, height: 1.3)),
            ]),
          ),
        ),
      const SizedBox(height: 16),
    ]);
  }

  Widget _dayKey(GymColors gc, int d, bool free) {
    final here = d == _day;
    void pick() {
      HapticFeedback.selectionClick();
      setState(() => _day = d);
    }

    return Semantics(
      button: true,
      selected: here,
      label: '${t.weekday(d + 1)}${free ? '' : ', ${t.notFree}'}',
      excludeSemantics: true,
      onTap: pick,
      child: Pressable(
        scale: 0.94,
        onTap: pick,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 60,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: free ? Place.train.tone : softFill(gc),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: gc.text.withValues(alpha: here ? 1 : 0), width: 3),
          ),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: Text(t.weekdayInitial(d + 1),
                style: AppTheme.f(17, weight: FontWeight.w800, color: free ? kOnTone : gc.text)),
          ),
        ),
      ),
    );
  }

  Widget _timeRow(GymColors gc, FreeTime time) {
    final from = clockOf(time.from), to = clockOf(time.to);
    return Container(
      constraints: const BoxConstraints(minHeight: 58),
      decoration: BoxDecoration(color: softFill(gc), borderRadius: BorderRadius.circular(29)),
      child: Row(children: [
        Expanded(
          child: Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _time(time),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 20, top: 14, bottom: 14),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: from),
                        TextSpan(text: '  ${t.timeBetween}  ', style: TextStyle(color: gc.textSecondary)),
                        TextSpan(text: to),
                      ]),
                      maxLines: 1,
                      style: AppTheme.f(18, weight: FontWeight.w800, color: gc.text),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        TopKey(PhosphorIconsRegular.trash,
            size: 21,
            color: gc.textSecondary,
            label: t.removeTime('$from ${t.timeBetween} $to'),
            onTap: () => once(() => fit.setFreeWeek(fit.freeWeek.drop(_day, time)))),
        const SizedBox(width: 6),
      ]),
    );
  }

  Widget _tiles(List<Widget> tiles) => Shaking(
        turn: _shake,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 18, 6, 14),
          child: Column(children: [
            for (final (i, tile) in tiles.indexed) ...[
              if (i > 0) const SizedBox(height: 12),
              Expanded(child: tile),
            ],
          ]),
        ),
      );

  Widget _where() => _fill([
        Expanded(
          child: _tiles([
            for (final MapEntry(key: spot, value: icon) in kSpotIcons.entries)
              PickTile(
                label: t.placePresetName(spot),
                icon: icon,
                on: fit.gear.containsKey(spot),
                many: true,
                onTap: () => fit.toggleSpot(spot),
              ),
          ]),
        ),
      ]);

  Widget _items(GymColors gc) {
    final spots = fit.spots;
    final lists = {for (final s in spots) s: fit.itemsToShow(s, _find.text)};
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 0),
      child: Column(children: [
        SearchField(
          controller: _find,
          hint: t.itemsSearch,
          color: softFill(gc),
          onChanged: (_) => setState(() {}),
        ),
        Expanded(
          child: lists.values.every((l) => l.isEmpty)
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(8, 24, 8, 0),
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    child:
                        Text(t.itemsNone, style: AppTheme.f(16, weight: FontWeight.w700, color: gc.textSecondary)),
                  ),
                )
              : ScrollFade(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 14),
                    children: [
                      for (final MapEntry(key: spot, value: list) in lists.entries) ...[
                        if (spots.length > 1)
                          Padding(
                            padding: EdgeInsets.only(top: spot == spots.first ? 10 : 22, bottom: 4),
                            child: Text(t.placePresetName(spot),
                                style: AppTheme.f(16.5, weight: FontWeight.w800, color: Place.train.ink)),
                          ),
                        for (final item in list)
                          TickRow(t.itemName(item),
                              key: ValueKey((spot, item)),
                              on: fit.gear[spot]!.contains(item),
                              onTap: () => fit.toggleItem(spot, item)),
                      ],
                    ],
                  ),
                ),
        ),
      ]),
    );
  }

  Widget _hard() => _fill([
        Expanded(
          child: _tiles([
            for (final (i, line) in [t.hardEasy, t.hardMedium, t.hardHard].indexed)
              PickTile(
                label: levelName(i),
                line: line,
                leading: (ink) => LevelPillars(i, color: ink),
                on: fit.level == i,
                onTap: () => fit.setLevel(i),
              ),
          ]),
        ),
      ]);

  Widget _by(GymColors gc) => _fill([
        Expanded(
          child: _tiles([
            for (final (sets, label, line, icon) in [
              (true, t.goSets, t.goSetsLine, PhosphorIconsRegular.listChecks),
              (false, t.goTime, t.goTimeLine, PhosphorIconsRegular.timer),
            ])
              PickTile(
                  label: label,
                  line: line,
                  icon: icon,
                  on: fit.bySets == sets,
                  onTap: () => fit.setBySets(sets)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
          child: SizedBox(
            width: double.infinity,
            child: Text(fit.bySets ? t.goSetsNote : t.goTimeNote,
                style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.textSecondary, height: 1.4)),
          ),
        ),
      ]);

  Widget _band() => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: fit.xiaomiOn
                ? DoneCheck(key: const ValueKey(true), color: Place.train.tone)
                : Icon(PhosphorIconsRegular.watch,
                    key: const ValueKey(false), size: 190, color: Place.train.tone),
          ),
        ),
      );
}

String trainTimesLine(List<({int day, FreeTime time})> times) {
  final all = [
    for (final (:day, :time) in times) '${t.weekdayShort(day + 1)} ${shortClockOf(time.from)}'.replaceAll(' ', '\u00a0'),
  ];
  return all.length < 2 ? all.join() : t.twoMuscles(all.sublist(0, all.length - 1).join(', '), all.last);
}

class LevelPillars extends StatelessWidget {
  const LevelPillars(this.level, {super.key, required this.color, this.size = 38});

  final int level;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: size * 0.2,
                height: size * (0.34 + 0.24 * i),
                margin: EdgeInsets.only(bottom: size * 0.08),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: i <= level ? 1 : 0.3),
                  borderRadius: BorderRadius.circular(size * 0.07),
                ),
              ),
          ],
        ),
      );
}

class Shaking extends StatelessWidget {
  const Shaking({super.key, required this.turn, required this.child});

  final int turn;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        key: ValueKey(turn),
        tween: Tween(begin: turn == 0 ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 420),
        builder: (context, v, child) => Transform.translate(
          offset: Offset(v >= 1 ? 0 : 9 * (1 - v) * _wave(v), 0),
          child: child,
        ),
        child: child,
      );

  static double _wave(double v) {
    final at = (v * 6) % 2;
    return at < 1 ? 1 - 2 * at : 2 * at - 3;
  }
}

Future<void> showAskFreeTimes(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AskFreeTimes(),
    );

class _AskFreeTimes extends StatefulWidget {
  const _AskFreeTimes();

  @override
  State<_AskFreeTimes> createState() => _AskFreeTimesState();
}

class _AskFreeTimesState extends State<_AskFreeTimes> with PasteBack {
  bool _copied = false;
  bool _wrong = false;

  Future<void> _copy() async {
    await Clipboard.setData(const ClipboardData(text: freeTimesPrompt));
    if (!mounted) return;
    askedAi();
    setState(() => _copied = true);
  }

  @override
  bool isAnswer(String text) => text.trim() != freeTimesPrompt.trim() && FreeWeek.read(text) != null;

  @override
  void onAnswer(String text) => _read(text);

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (mounted) _read(data?.text ?? '');
  }

  void _read(String text) {
    final week = FreeWeek.read(text);
    if (week == null) {
      HapticFeedback.heavyImpact();
      setState(() => _wrong = true);
      return;
    }
    fit.setFreeWeek(week);
    final host = Navigator.of(context, rootNavigator: true).context;
    Navigator.of(context).pop();
    if (host.mounted) {
      showNotchToast(host, t.askAiFilled, icon: PhosphorIconsFill.checkCircle, accent: Place.train.tone);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return AppSheet(children: [
      SheetTitle(t.askAi),
      const SizedBox(height: 18),
      BigChoice(t.askAiCopy, icon: _copied ? PhosphorIconsBold.check : null, onTap: _copy),
      const SizedBox(height: 8),
      BigChoice(t.askAiPaste, main: _copied, onTap: _paste),
      const SizedBox(height: 16),
      Text(_wrong ? t.askAiWrong : t.askAiFree,
          textAlign: TextAlign.center,
          style: AppTheme.f(14.5,
              weight: FontWeight.w700, color: _wrong ? gc.danger : gc.textSecondary, height: 1.4)),
    ]);
  }
}
