import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'ui_kit.dart';

Color softInk(GymColors gc) => Color.lerp(gc.textSecondary, gc.text, 0.42)!;

class LineTile extends StatelessWidget {
  const LineTile({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    this.value,
    this.note,
    this.trailing,
    this.onTap,
    this.selected = false,
    this.lines = 2,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String? value;
  final String? note;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool selected;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final row = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      constraints: const BoxConstraints(minHeight: 62),
      padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 18, 8),
      decoration: BoxDecoration(
        color: selected ? Color.lerp(gc.bgRaised2, gc.text, 0.09) : gc.bgRaised2,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(18)),
          child: Icon(icon, size: 23, color: color),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Text(label,
              maxLines: lines,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text, height: 1.25)),
        ),
        if (note case final text?) ...[
          const SizedBox(width: 10),
          Text(text, style: AppTheme.f(14.5, weight: FontWeight.w700, color: softInk(gc))),
        ],
        if (value case final text?) ...[
          const SizedBox(width: 10),
          Ltr(
            child: Text(text,
                style: AppTheme.f(16, weight: FontWeight.w800, color: gc.text)
                    .copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ],
        if (trailing case final end?) ...[const SizedBox(width: 10), end],
      ]),
    );
    final tap = onTap;
    if (tap == null) return row;
    return Semantics(button: true, selected: selected, child: Pressable(scale: 0.97, onTap: tap, child: row));
  }
}

class IconSquare extends StatelessWidget {
  const IconSquare(this.icon, {super.key, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(color: context.gc.bgRaised2, borderRadius: BorderRadius.circular(15)),
        child: Icon(icon, size: 25, color: color),
      );
}

class NavTile extends StatelessWidget {
  const NavTile({super.key, required this.icon, required this.color, required this.label, this.note, required this.onTap});

  final IconData icon;
  final Color color;
  final String label;
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      button: true,
      child: Pressable(
        scale: 0.97,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsetsDirectional.fromSTEB(12, 11, 18, 11),
          decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(28)),
          child: Row(children: [
            IconSquare(icon, color: color),
            const SizedBox(width: 13),
            Expanded(
              child: FitText(label, style: AppTheme.f(16, weight: FontWeight.w700, color: gc.text)),
            ),
            if (note case final text?) ...[
              const SizedBox(width: 10),
              Text(text, style: AppTheme.f(14.5, weight: FontWeight.w700, color: softInk(gc))),
            ],
            const SizedBox(width: 12),
            Icon(PhosphorIconsBold.caretRight, size: 14, color: gc.textTertiary),
          ]),
        ),
      ),
    );
  }
}
