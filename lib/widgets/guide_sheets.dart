import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/live_session.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'look_kit.dart';
import 'ui_kit.dart';

Future<int?> askReps(BuildContext context, int start) => showAppSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RepsSheet(start),
    );

class _RepsSheet extends StatefulWidget {
  const _RepsSheet(this.start);

  final int start;

  @override
  State<_RepsSheet> createState() => _RepsSheetState();
}

class _RepsSheetState extends State<_RepsSheet> {
  late int _n = widget.start.clamp(0, 999);

  @override
  Widget build(BuildContext context) => AppSheet(children: [
        SheetTitle(t.howManyDid),
        const SizedBox(height: 20),
        Center(
          child: BigStepper(
            value: '$_n',
            big: true,
            width: 124,
            onStep: (by) => setState(() => _n = (_n + by).clamp(0, 999)),
          ),
        ),
        const SizedBox(height: 24),
        BigChoice(t.save, main: true, onTap: () => Navigator.of(context).pop(_n)),
      ]);
}

enum GuideWait { short, long, easier, stop }

Future<GuideWait?> askWait(BuildContext context) => showAppSheet<GuideWait>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) => AppSheet(children: [
        SheetTitle(t.waitAsk),
        const SizedBox(height: 18),
        for (final (i, (what, label)) in [
          (GuideWait.short, t.wait30),
          (GuideWait.long, t.wait60),
          (GuideWait.easier, t.waitEasier),
          (GuideWait.stop, t.waitStop),
        ].indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          BigChoice(label, onTap: () => Navigator.of(sheet).pop(what)),
        ],
      ]),
    );

Future<EndWhy?> askEnd(BuildContext context) => showAppSheet<EndWhy>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _EndSheet(),
    );

class _EndSheet extends StatefulWidget {
  const _EndSheet();

  @override
  State<_EndSheet> createState() => _EndSheetState();
}

class _EndSheetState extends State<_EndSheet> {
  bool _sick = false;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    void pick(EndWhy why) => Navigator.of(context).pop(why);
    return AppSheet(children: [
      AnimatedSize(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: _sick
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 6),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Icon(PhosphorIconsRegular.bed, size: 46, color: gc.text),
                ),
                const SizedBox(height: 14),
                SheetTitle(t.endGetWell),
                const SizedBox(height: 10),
                Text(t.endDoctor, style: AppTheme.f(16, weight: FontWeight.w700, color: gc.text, height: 1.4)),
                const SizedBox(height: 24),
                BigChoice(t.breathDone, main: true, onTap: () => pick(EndWhy.sick)),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SheetTitle(t.endAsk),
                const SizedBox(height: 18),
                for (final (i, (why, label)) in [
                  (EndWhy.hard, t.endHard),
                  (EndWhy.time, t.endTime),
                  (EndWhy.sick, t.endSick),
                  (EndWhy.just, t.endJust),
                ].indexed) ...[
                  if (i > 0) const SizedBox(height: 8),
                  BigChoice(label, onTap: () => why == EndWhy.sick ? setState(() => _sick = true) : pick(why)),
                ],
              ]),
      ),
    ]);
  }
}
