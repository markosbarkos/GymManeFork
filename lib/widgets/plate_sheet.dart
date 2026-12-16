import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'dialogs.dart';
import 'glass.dart';
import 'ui_kit.dart';

void showPlateSheet(BuildContext context, double displayTarget, {double? startBar}) {
  final gc = context.gc;
  var bar = startBar ?? fit.defaultBar;
  showAppSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setSheet) {
        final rows = fit.platesPerSide(displayTarget, bar);
        final loadable = fit.loadableTotal(displayTarget, bar);
        return Container(
          padding: sheetPad(sheet),
          decoration: sheetDecoration(gc),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              const SizedBox(height: 16),
              SheetTitle(t.toolTitle('plate')),
              const SizedBox(height: 4),
              Text('${fmt(displayTarget)} ${fit.units}',
                  textAlign: TextAlign.center,
                  style: AppTheme.f(30, weight: FontWeight.w700, color: gc.ember)),
              const SizedBox(height: 18),
              Text(t.barWeight,
                  style: AppTheme.f(10, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.5)),
              const SizedBox(height: 8),
              Row(children: [
                for (final option in fit.barOptions) ...[
                  _sheetBarChip(gc, '${fmt(option)} ${fit.units}', bar == option, () => setSheet(() => bar = option)),
                  const SizedBox(width: 8),
                ],
                _sheetBarChip(
                    gc,
                    fit.barOptions.contains(bar) ? t.custom : '${fmt(bar)} ${fit.units}',
                    !fit.barOptions.contains(bar), () async {
                  final v = await askNumber(sheet, title: t.barWeight, initial: fmt(bar), decimal: true);
                  if (v != null && v >= 0) setSheet(() => bar = v);
                }),
              ]),
              const SizedBox(height: 18),
              Text(t.perSide,
                  style: AppTheme.f(10, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.5)),
              const SizedBox(height: 10),
              if (rows.isEmpty)
                Text(t.justTheBar, style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary))
              else
                for (final p in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${fmt(p.weight)} ${fit.units}',
                            style: AppTheme.f(14, weight: FontWeight.w600, color: gc.text)),
                        Text(t.perSideCount(p.count), style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary)),
                      ],
                    ),
                  ),
              if (loadable < displayTarget - 0.01) ...[
                const SizedBox(height: 2),
                Text(t.plateAchievable('${fmt(loadable)} ${fit.units}'),
                    style: AppTheme.f(12, weight: FontWeight.w500, color: gc.brass)),
              ],
              const SizedBox(height: 18),
              PrimaryButton(label: t.done, onTap: () => Navigator.of(sheet).pop()),
            ],
          ),
        );
      },
    ),
  );
}

Widget _sheetBarChip(GymColors gc, String label, bool active, VoidCallback onTap) => Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? gc.ember : gc.bgRaised2,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.f(13, weight: FontWeight.w600, color: active ? gc.onEmber : gc.textSecondary)),
        ),
      ),
    );
