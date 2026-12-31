import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../services/file_share.dart';
import '../services/plan_share.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/keyboard_guard.dart';
import '../widgets/look_kit.dart';
import '../widgets/paste_back.dart';
import '../widgets/ui_kit.dart';
import 'onboarding_screen.dart';
import 'plan_import_sheet.dart' show pickTextFile;

class AiPlanScreen extends StatefulWidget {
  const AiPlanScreen({super.key});

  @override
  State<AiPlanScreen> createState() => _AiPlanScreenState();
}

class _AiPlanScreenState extends State<AiPlanScreen> with PasteBack {
  final TextEditingController _answer = TextEditingController();
  List<String> _missed = const [];
  final Set<String> _failed = {};
  String? _wrong;
  String _added = '';
  int _at = 1;
  bool _back = false;

  @override
  void initState() {
    super.initState();
    setupBack = _leave;
  }

  @override
  void dispose() {
    if (setupBack == _leave) setupBack = null;
    _answer.dispose();
    super.dispose();
  }

  void _go(int to) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _back = to < _at;
      _at = to;
    });
  }

  bool _leave() {
    if (_at != 2) return false;
    answered();
    _go(1);
    return true;
  }

  @override
  bool isAnswer(String text) => !_failed.contains(text) && _isPlan(text);

  bool _isPlan(String text) => !text.contains(t.planIntro) && parsePlan(text).isNotEmpty;

  @override
  void onAnswer(String text) {
    _answer.text = text;
    _import();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: fit.planRequestText()));
    if (!mounted) return;
    askedAi();
    HapticFeedback.lightImpact();
    _go(2);
  }

  Future<void> _export() async {
    try {
      await shareFile('gymmane-exercises.txt', utf8Bytes(fit.planRequestText()),
          mime: 'text/plain', subject: 'GymMane exercises');
    } catch (_) {
      return;
    }
    if (!mounted) return;
    askedAi();
    _go(2);
  }

  Future<void> _paste() async {
    String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } catch (_) {}
    if (!mounted) return;
    onAnswer(text ?? '');
  }

  Future<void> _file() async {
    final text = await pickTextFile();
    if (text == null || !mounted) return;
    onAnswer(text);
  }

  void _import() {
    final raw = _answer.text;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_isPlan(raw)) {
      HapticFeedback.heavyImpact();
      setState(() {
        _wrong = t.askAiWrong;
        _missed = const [];
        _at = 2;
      });
      return;
    }
    final outcome = fit.applyPlan(parsePlan(raw), schedule: fit.weeklyPlan.isEmpty);
    final good = outcome.added > 0 || outcome.notesAdded > 0;
    if (good) {
      answered();
    } else {
      HapticFeedback.heavyImpact();
      _failed.add(raw);
      askedAi();
    }
    setState(() {
      _missed = outcome.missed;
      _wrong = good ? null : t.planNothing;
      _added = outcome.added > 0
          ? '${t.routinesAdded(outcome.routines)} · ${t.exerciseCount(outcome.added)}'
          : '${t.routineNotesAdded} · ${t.noteCount(outcome.notesAdded)}';
      _back = false;
      _at = good ? 3 : 2;
    });
  }

  void _more(BuildContext context) => showAppSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheet) => AppSheet(children: [
          SheetTitle(t.moreOptions),
          const SizedBox(height: 14),
          OptionGroup([
            OptionItem(t.shareAsFile, icon: PhosphorIconsRegular.shareNetwork, onTap: () {
              Navigator.pop(sheet);
              _export();
            }),
            OptionItem(t.chooseFile, icon: PhosphorIconsRegular.fileArrowUp, onTap: () {
              Navigator.pop(sheet);
              _file();
            }),
            OptionItem(t.showFormat, icon: PhosphorIconsRegular.bracketsCurly, onTap: () {
              Navigator.pop(sheet);
              _format(context);
            }),
          ]),
        ]),
      );

  void _format(BuildContext context) => showAppSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheet) => AppSheet(children: [
          SheetTitle(t.showFormat),
          const SizedBox(height: 14),
          SelectableText(FitState.planTemplate,
              style: TextStyle(fontFamily: 'monospace', fontSize: 11.5, color: sheet.gc.textSecondary, height: 1.4)),
        ]),
      );

  @override
  Widget build(BuildContext context) => SetupSteps(
        at: _at,
        total: 2,
        back: _back,
        onBack: () => _leave() ? null : fit.backFromAiPlan(),
        trailing: _at > 2
            ? null
            : TopKey(PhosphorIconsBold.dotsThree, label: t.moreOptions, onTap: () => _more(context)),
        child: switch (_at) { 1 => _ask(), 2 => LayoutBuilder(builder: (context, room) => _bring(context, room.maxHeight < 330)), _ => _done(context) },
      );

  Widget _ask() => LookCard(
        child: Column(children: [
          CardHead(t.askAnyAi, line: t.askAnyAiLine),
          Expanded(
            child: LayoutBuilder(
              builder: (context, room) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: room.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 20, 14, 20),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (final (i, text) in [t.aiStepCopy, t.aiStepAsk, t.aiStepBack].indexed) ...[
                        if (i > 0) const SizedBox(height: 26),
                        StepLine(i + 1, text),
                      ],
                    ]),
                  ),
                ),
              ),
            ),
          ),
          Dock([DockKey(label: t.mealAiCopy, main: true, onTap: _copy)]),
        ]),
      );

  Widget _bring(BuildContext context, bool low) {
    final gc = context.gc;
    final typing = KeyboardSpace.of(context) > 60, paste = _wrong != null || _answer.text.trim().isEmpty;
    return LookCard(
      child: TallEnough(
        height: typing ? 130 : 260,
        child: Column(children: [
          if (!low || !typing) ...[CardHead(t.pasteAnswer), const SizedBox(height: 16)],
          Expanded(
            key: const ValueKey('answer'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: TextField(
                controller: _answer,
                expands: true,
                minLines: null,
                maxLines: null,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                onChanged: (_) => setState(() {
                  _wrong = null;
                  _missed = const [];
                }),
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                style: AppTheme.f(14, weight: FontWeight.w600, color: gc.text, height: 1.4),
                cursorColor: gc.accent,
                decoration: InputDecoration(
                  hintText: t.aiPasteHint,
                  hintStyle: AppTheme.f(16, weight: FontWeight.w700, color: gc.textSecondary),
                  filled: true,
                  fillColor: softFill(gc),
                  contentPadding: const EdgeInsets.all(20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(32), borderSide: BorderSide.none),
                ),
              ),
            ),
          ),
          if (_wrong case final wrong?)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                child: Text(wrong,
                    textAlign: TextAlign.center,
                    style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.danger, height: 1.4)),
              ),
            ),
          if (_missed.isNotEmpty) _notFound(gc),
          const SizedBox(height: 14),
          if (!typing || (!low && !paste))
            Dock([DockKey(label: paste ? t.pasteAction : t.importAction, main: true, onTap: paste ? _paste : _import)]),
        ]),
      ),
    );
  }

  Widget _notFound(GymColors gc) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
        child: Column(children: [
          Text(t.aiMissing(_missed.length),
              textAlign: TextAlign.center,
              style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.textSecondary, height: 1.4)),
          const SizedBox(height: 4),
          Text(_missed.join(' · '),
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTheme.f(13, weight: FontWeight.w600, color: gc.textSecondary, height: 1.4)),
        ]),
      );

  Widget _done(BuildContext context) => LookCard(
        child: Column(children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  DoneCheck(color: Place.train.tone, size: 150),
                  const SizedBox(height: 28),
                  Text(t.allDone, style: AppTheme.f(40, weight: FontWeight.w900, color: context.gc.text, height: 1.1)),
                  const SizedBox(height: 6),
                  Text(_added,
                      textAlign: TextAlign.center,
                      style: AppTheme.f(16.5, weight: FontWeight.w800, color: Place.train.ink)),
                  if (_missed.isNotEmpty) _notFound(context.gc),
                ]),
              ),
            ),
          ),
          Dock([DockKey(label: titleCase(t.done), main: true, onTap: fit.backFromAiPlan)]),
        ]),
      );
}
