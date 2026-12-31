import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'look_kit.dart';
import 'ui_kit.dart';

List<(String, bool, VoidCallback)> homeCardRows() => [
      (t.homeCardFocus, fit.showFocus, fit.toggleFocusCard),
      for (final id in kHomeBlocks)
        if (id != 'ready' || fit.readyToday != null)
          (_blockLabel(id), fit.homeCards.contains(id), () => fit.toggleHomeCard(id)),
    ];

class HomeCardsPanel extends StatelessWidget {
  const HomeCardsPanel({super.key, required this.found});

  final Widget Function(String label, Widget row) found;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final rows = homeCardRows();
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 14, 14),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(28)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 2),
          child: Text(t.homeCardsTitle,
              style: AppTheme.f(19, weight: FontWeight.w800, color: gc.text, letterSpacing: -0.3)),
        ),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              flex: 11,
              child: Column(children: [
                for (final (i, (label, on, tap)) in rows.indexed) ...[
                  if (i > 0) const SizedBox(height: 8),
                  found(label, Pressable(
                    scale: 0.97,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      tap();
                    },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 46),
                      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
                      child: Row(children: [
                        Expanded(
                          child: Text(label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.f(13.5, weight: FontWeight.w700, color: on ? gc.text : gc.textSecondary)),
                        ),
                        const SizedBox(width: 6),
                        TinySwitch(on: on),
                      ]),
                    ),
                  )),
                ],
              ]),
            ),
            const SizedBox(width: 12),
            Expanded(flex: 8, child: SizedBox(height: rows.length * 54.0 - 8, child: _HomeSketch(gc: gc))),
          ]),
        if (fit.homeCards.length > 1) ...[
        const SizedBox(height: 8),
        found(t.homeOrderRow, Pressable(
          scale: 0.97,
          onTap: () {
            HapticFeedback.selectionClick();
            _showOrderSheet(context);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 12, 8),
            decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              Expanded(
                child: Text(t.homeOrderRow,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.text)),
              ),
              const SizedBox(width: 6),
              Icon(PhosphorIconsRegular.arrowsDownUp, size: 17, color: gc.textSecondary),
            ]),
          ),
        )),
        ],
      ]),
    );
  }
}

String _blockLabel(String id) => switch (id) {
      'weekdays' => t.homeOrderWeekdays,
      'ready' => t.readyTitle,
      'steps' => t.homeGlance,
      'week' => t.homeCardWeek,
      'routines' => t.homeCardRoutines,
      'activity' => titleCase(t.activityLabel),
      _ => t.homeCardRecommended,
    };

void _showOrderSheet(BuildContext context) {
  var order = [
    for (final id in fit.homeOrderShown)
      if (fit.homeCards.contains(id)) id,
  ];
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final gc = sheet.gc;
      return StatefulBuilder(
        builder: (sheet, setSheet) => AppSheet(children: [
          SheetTitle(t.homeOrderRow, subtitle: t.homeOrderHint),
          const SizedBox(height: 16),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            proxyDecorator: (child, _, _) => Material(color: Colors.transparent, child: child),
            onReorder: (from, to) {
              HapticFeedback.selectionClick();
              final next = [...order];
              next.insert(to > from ? to - 1 : to, next.removeAt(from));
              setSheet(() => order = next);
              fit.setHomeOrder([...next, for (final id in fit.homeOrderShown) if (!next.contains(id)) id]);
            },
            children: [
              for (final (i, id) in order.indexed)
                Container(
                  key: ValueKey(id),
                  margin: const EdgeInsets.only(bottom: 8),
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
                  decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    Expanded(
                      child: Text(_blockLabel(id),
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
        ]),
      );
    },
  );
}

class _HomeSketch extends StatelessWidget {
  const _HomeSketch({required this.gc});

  final GymColors gc;

  Widget _bar(double w, double h, Color color) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(h)),
      );

  Widget _box(double h, {Widget? child, Color? color, EdgeInsets? pad}) => Container(
        height: h,
        padding: pad ?? const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(color: color ?? gc.bgRaised, borderRadius: BorderRadius.circular(10)),
        child: child,
      );

  Widget _dot(double size, Color color) =>
      Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: color));

  Widget _hoop(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: 2)),
      );

  Widget _pair(double h, Widget child) => Row(children: [
        Expanded(child: _box(h, child: child)),
        const SizedBox(width: 6),
        Expanded(child: _box(h, child: child)),
      ]);

  Widget _block(String id) {
    final strong = gc.text.withValues(alpha: 0.7), soft = gc.text.withValues(alpha: 0.22);
    switch (id) {
      case 'weekdays':
        return _box(26,
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (var i = 0; i < 7; i++) _dot(9, i > 2 && i < 6 ? gc.text : gc.bgRaised2),
            ]));
      case 'ready':
        return _box(30,
            child: Row(children: [
              _hoop(16, gc.sage),
              const SizedBox(width: 8),
              Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                _bar(34, 6, strong),
                const SizedBox(height: 4),
                _bar(22, 4, soft),
              ]),
            ]));
      case 'steps':
        return _pair(
            30,
            Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              _bar(20, 6, strong),
              const SizedBox(height: 5),
              _bar(double.infinity, 3, soft),
            ]));
      case 'week':
        return _box(28,
            child: Row(children: [
              for (final w in [18.0, 12.0, 10.0]) ...[_bar(w, 6, strong), const SizedBox(width: 7)],
              const Spacer(),
              _hoop(12, gc.accent),
            ]));
      case 'routines':
        return _box(38,
            child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              for (final w in [34.0, 26.0]) Row(children: [_bar(w, 5, strong), const Spacer(), _dot(9, soft)]),
            ]));
      case 'activity':
        return _box(40,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var r = 0; r < 3; r++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1.5),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    for (var c = 0; c < 9; c++)
                      Container(
                        width: 7,
                        height: 6,
                        decoration: BoxDecoration(
                          color: (r + c) % 3 == 0 ? gc.accent.withValues(alpha: 0.4 + c * 0.06) : gc.bgRaised2,
                          borderRadius: BorderRadius.circular(1.5),
                        ),
                      ),
                  ]),
                ),
            ]));
      default:
        return Row(children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            Expanded(child: _box(30)),
          ],
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strong = gc.text.withValues(alpha: 0.7), soft = gc.text.withValues(alpha: 0.22);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          color: gc.bg,
          padding: const EdgeInsets.fromLTRB(9, 12, 9, 0),
          child: Stack(children: [
            OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: double.infinity,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Align(alignment: Alignment.centerLeft, child: _bar(30, 7, strong)),
                const SizedBox(height: 9),
                Container(
                  height: 104,
                  padding: const EdgeInsets.fromLTRB(9, 10, 9, 8),
                  decoration: BoxDecoration(color: Place.train.card, borderRadius: BorderRadius.circular(14)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _bar(44, 6, strong),
                    const SizedBox(height: 4),
                    _bar(26, 4, Place.train.ink),
                    Expanded(
                      child: Center(child: Icon(PhosphorIconsRegular.personSimpleRun, size: 32, color: strong)),
                    ),
                    Row(children: [
                      _bar(17, 15, softFill(gc)),
                      const SizedBox(width: 4),
                      Expanded(child: _bar(double.infinity, 15, gc.text)),
                      const SizedBox(width: 4),
                      _bar(17, 15, softFill(gc)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 6),
                _pair(20, Center(child: _bar(22, 4, soft))),
                const SizedBox(height: 6),
                for (final id in fit.homeOrderShown)
                  AnimatedSize(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: fit.homeCards.contains(id)
                        ? Padding(padding: const EdgeInsets.only(bottom: 6), child: _block(id))
                        : const SizedBox(width: double.infinity),
                  ),
              ]),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 36,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [gc.bg.withValues(alpha: 0), gc.bg],
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
