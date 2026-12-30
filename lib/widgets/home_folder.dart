import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'ui_kit.dart';

class HomeFolder extends StatelessWidget {
  const HomeFolder({
    super.key,
    required this.title,
    required this.detail,
    required this.peek,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String detail;
  final Widget peek;
  final VoidCallback onTap;
  final Widget? badge;

  static const height = 150.0;
  static const _front = 60.0;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final dark = gc.bg.computeLuminance() < 0.5;
    return Semantics(
      button: true,
      label: '$title, $detail',
      child: Pressable(
        onTap: onTap,
        scale: 0.96,
        child: SizedBox(
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                top: 26,
                child: CustomPaint(
                  painter: _BackPainter(Color.lerp(gc.bgRaised, gc.bg, dark ? 0.45 : 0.6)!),
                ),
              ),
              Positioned(left: 10, right: 10, top: 22, height: _front + 6, child: peek),
              Positioned.fill(
                top: _front,
                child: CustomPaint(
                  painter: _FrontPainter(
                    top: Color.lerp(gc.bgRaised, dark ? Colors.white : gc.bgRaised, dark ? 0.1 : 0)!,
                    bottom: Color.lerp(gc.bgRaised, dark ? Colors.white : gc.bg, dark ? 0.02 : 0.35)!,
                    edge: dark ? Colors.white.withValues(alpha: 0.08) : gc.border,
                    shadow: Colors.black.withValues(alpha: dark ? 0.5 : 0.12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(13, 24, 10, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(title,
                                  maxLines: 1,
                                  style: AppTheme.f(15.5, weight: FontWeight.w800, color: gc.text)),
                            ),
                          ),
                          if (badge != null) ...[const SizedBox(width: 7), badge!],
                        ]),
                        const Spacer(),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text.rich(
                            TextSpan(children: [
                              for (final (i, part) in detail.split('☆').indexed) ...[
                                if (i > 0)
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Icon(PhosphorIconsRegular.star, size: 11, color: gc.textSecondary),
                                  ),
                                TextSpan(text: part),
                              ],
                            ]),
                            maxLines: 1,
                            style: AppTheme.f(11, weight: FontWeight.w600, color: gc.textSecondary)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Path _folderPath(Size s, {required bool tabLeft, double tab = 12}) {
  const r = 16.0;
  final w = s.width, h = s.height;
  final split = w * 0.48;
  final p = Path();
  if (tabLeft) {
    p
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(split - 10, 0)
      ..cubicTo(split + 2, 0, split + 4, tab, split + 18, tab)
      ..lineTo(w - r, tab)
      ..quadraticBezierTo(w, tab, w, tab + r);
  } else {
    p
      ..moveTo(0, tab + r)
      ..quadraticBezierTo(0, tab, r, tab)
      ..lineTo(w - split - 18, tab)
      ..cubicTo(w - split - 4, tab, w - split - 2, 0, w - split + 10, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r);
  }
  return p
    ..lineTo(w, h - r - 2)
    ..quadraticBezierTo(w, h, w - r - 2, h)
    ..lineTo(r + 2, h)
    ..quadraticBezierTo(0, h, 0, h - r - 2)
    ..close();
}

class _BackPainter extends CustomPainter {
  _BackPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(_folderPath(size, tabLeft: false, tab: 10), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BackPainter o) => o.color != color;
}

class _FrontPainter extends CustomPainter {
  _FrontPainter({required this.top, required this.bottom, required this.edge, required this.shadow});
  final Color top;
  final Color bottom;
  final Color edge;
  final Color shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _folderPath(size, tabLeft: true);
    canvas.drawShadow(path.shift(const Offset(0, -6)), shadow, 10, true);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [edge, edge.withValues(alpha: 0)],
          stops: const [0, 0.6],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_FrontPainter o) =>
      o.top != top || o.bottom != bottom || o.edge != edge || o.shadow != shadow;
}
