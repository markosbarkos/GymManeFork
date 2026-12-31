import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../services/health_metrics.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'band_sheet.dart' show PulseDot;
import 'ui_kit.dart';

enum Place {
  train(0xFF3DDC84, 0xFF3DDC84, 0xFF1A211D, 0xFF22B866, 0xFF137C48, 0xFFE2F3E9, 0xFF262D29, 0xFF2F3532, 0xFF3B443F),
  sleep(0xFFFFD24A, 0xFFFFD24A, 0xFF23211A, 0xFFF0B400, 0xFF8A6100, 0xFFFAF0D4, 0xFF2E2A22, 0xFF36322A, 0xFF474136),
  heart(0xFFE8A98B, 0xFFE8A98B, 0xFF241F1C, 0xFFD0693C, 0xFF9E4E27, 0xFFF8E6DD, 0xFF2F2925, 0xFF37302C, 0xFF483F3A),
  calm(0xFF61C7FF, 0xFF61C7FF, 0xFF192129, 0xFF35A8E8, 0xFF15699A, 0xFFE0EEF7, 0xFF242D33, 0xFF2C353C, 0xFF3A464F),
  food(0xFFFF9E6B, 0xFFFF9E6B, 0xFF251F1A, 0xFFE8752F, 0xFFA84A12, 0xFFFBE8DA, 0xFF302821, 0xFF392F27, 0xFF4A3E34);

  const Place(this._tone, this._ink, this._card, this._toneDay, this._inkDay, this._cardDay, this._sheet, this._soft,
      this._pill);

  final int _tone, _ink, _card, _toneDay, _inkDay, _cardDay, _sheet, _soft, _pill;

  Color get tone => Color(fit.dark ? _tone : _toneDay);

  Color get ink => Color(fit.dark ? _ink : _inkDay);

  Color get card => Color(fit.dark ? _card : _cardDay);

  GymColors accent(GymColors gc) => gc.copyWith(accent: ink, accentSoft: ink.withValues(alpha: 0.16));

  GymColors sheet(GymColors gc) {
    final deep = gc.bg.computeLuminance() == 0 ? 0.4 : 0.0;
    Color night(int c) => Color.lerp(Color(c), Colors.black, deep)!;
    final (raised, soft, pill) = fit.dark
        ? (night(_sheet), night(_soft), night(_pill))
        : (Color.lerp(Colors.white, card, 0.5)!, Color.lerp(card, tone, 0.07)!, Color.lerp(card, tone, 0.18)!);
    return accent(gc).copyWith(bgRaised: raised, bgRaised2: soft, border: pill, mutedFill: pill);
  }
}

Place placeOf(HealthMetric? m) => switch (m) {
      HealthMetric.heartRate || HealthMetric.restingHr || HealthMetric.bloodPressure => Place.heart,
      HealthMetric.stress ||
      HealthMetric.spo2 ||
      HealthMetric.hrv ||
      HealthMetric.respiration ||
      HealthMetric.temperature =>
        Place.calm,
      HealthMetric.sleep => Place.sleep,
      HealthMetric.activeKcal => Place.food,
      _ => Place.train,
    };

class _PlaceMark extends ThemeExtension<_PlaceMark> {
  const _PlaceMark(this.place);

  final Place place;

  @override
  _PlaceMark copyWith() => this;

  @override
  _PlaceMark lerp(_PlaceMark? other, double t) => t < 0.5 ? this : other ?? this;
}

class PlaceTheme extends StatelessWidget {
  const PlaceTheme(this.place, {super.key, required this.child});

  final Place place;
  final Widget child;

  static Place? of(BuildContext context) => Theme.of(context).extension<_PlaceMark>()?.place;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gc = theme.extension<GymColors>();
    if (gc == null) return child;
    return Theme(data: theme.copyWith(extensions: [place.sheet(gc), _PlaceMark(place)]), child: child);
  }
}

Color softFill(GymColors gc) => gc.text.withValues(alpha: fit.dark ? 0.09 : 0.07);

const kOnTone = Color(0xFF07140C);

class LookCard extends StatelessWidget {
  const LookCard({super.key, required this.child, this.place = Place.train});

  final Widget child;
  final Place place;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.fromLTRB(10, 24, 10, 16),
        decoration: BoxDecoration(color: place.card, borderRadius: BorderRadius.circular(42)),
        child: child,
      );
}

class CardHead extends StatelessWidget {
  const CardHead(this.title, {super.key, this.line, this.place = Place.train});

  final String title;
  final String? line;
  final Place place;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: SizedBox(
          width: double.infinity,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LookTitle(title),
            if (line case final line? when line.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(line, style: AppTheme.f(16.5, weight: FontWeight.w800, color: place.ink, height: 23 / 16.5)),
            ],
          ]),
        ),
      );
}

class StepBars extends StatelessWidget {
  const StepBars(this.done, this.total, {super.key});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return ExcludeSemantics(
      child: Row(children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(width: 5),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 5,
              decoration:
                  BoxDecoration(color: i < done ? gc.ember : gc.bgRaised2, borderRadius: BorderRadius.circular(3)),
            ),
          ),
        ],
      ]),
    );
  }
}

class PickTile extends StatelessWidget {
  const PickTile({
    super.key,
    required this.label,
    required this.on,
    required this.onTap,
    this.icon,
    this.leading,
    this.line,
    this.many = false,
  });

  final String label;
  final String? line;
  final bool on;
  final bool many;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget Function(Color ink)? leading;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final ink = on ? kOnTone : gc.text;
    return Semantics(
      button: true,
      selected: on,
      inMutuallyExclusiveGroup: !many,
      child: Pressable(
        scale: 0.98,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 84),
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
          decoration:
              BoxDecoration(color: on ? Place.train.tone : softFill(gc), borderRadius: BorderRadius.circular(32)),
          child: Row(children: [
            if (icon != null) Icon(icon, size: 38, color: ink),
            if (leading != null) leading!(ink),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTheme.f(18.5, weight: FontWeight.w800, color: ink, height: 1.25)),
                  if (line != null)
                    Text(line!,
                        style: AppTheme.f(14,
                            weight: FontWeight.w700, color: ink.withValues(alpha: on ? 0.75 : 0.7), height: 1.35)),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class WayTile extends StatelessWidget {
  const WayTile(this.label, {super.key, required this.icon, required this.onTap, required this.height, this.main = false});

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final double height;
  final bool main;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final ink = main ? kOnTone : gc.text;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        scale: 0.97,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          height: height,
          padding: const EdgeInsetsDirectional.fromSTEB(22, 22, 16, 20),
          decoration:
              BoxDecoration(color: main ? Place.train.tone : Place.train.card, borderRadius: BorderRadius.circular(42)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 44, color: main ? ink : Place.train.ink),
            const SizedBox(height: 12),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.bottomStart,
                child: LayoutBuilder(
                  builder: (context, room) => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.bottomStart,
                    child: Text(room.maxWidth < 260 ? label.replaceFirst(' ', '\n') : label,
                        style: AppTheme.f(23, weight: FontWeight.w800, color: ink, height: 1.15)),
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

class TickRow extends StatelessWidget {
  const TickRow(this.label, {super.key, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      button: true,
      checked: on,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(children: [
            Expanded(child: Text(label, style: AppTheme.f(17, weight: FontWeight.w700, color: gc.text))),
            const SizedBox(width: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: on
                  ? Icon(PhosphorIconsFill.checkCircle, key: const ValueKey(true), size: 30, color: Place.train.tone)
                  : Icon(PhosphorIconsRegular.circle, key: const ValueKey(false), size: 30, color: gc.textTertiary),
            ),
          ]),
        ),
      ),
    );
  }
}

class BigTitle extends StatelessWidget {
  const BigTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          header: true,
          child: Text(text,
              maxLines: 1, style: AppTheme.f(30, weight: FontWeight.w800, color: context.gc.text, height: 38 / 30)),
        ),
      );
}

class ColourLine extends StatelessWidget {
  const ColourLine(this.color, this.text, {super.key});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 7, 4, 7),
        child: Row(children: [
          Container(width: 28, height: 28, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: AppTheme.f(16.5, weight: FontWeight.w700, color: context.gc.text))),
        ]),
      );
}

class LookSeg<T> extends StatelessWidget {
  const LookSeg(this.options, {super.key, required this.value, required this.onPick, this.height = 60, this.size = 16.5});

  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onPick;
  final double height;
  final double size;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final at = math.max(0, options.indexWhere((o) => o.$1 == value)), n = options.length;
    final edge = height >= 56 ? 5.0 : 4.0;
    return Container(
      height: height,
      padding: EdgeInsets.symmetric(horizontal: edge),
      decoration: BoxDecoration(color: softFill(gc), borderRadius: BorderRadius.circular(height / 2)),
      child: Stack(children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: edge),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional(n < 2 ? 0 : -1 + 2 * at / (n - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: DecoratedBox(
                  decoration: BoxDecoration(color: gc.ember, borderRadius: BorderRadius.circular(height / 2 - edge))),
            ),
          ),
        ),
        Row(children: [
          for (final (v, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: v == value,
                inMutuallyExclusiveGroup: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onPick(v);
                  },
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: AppTheme.f(size,
                              weight: FontWeight.w800, color: v == value ? gc.onEmber : gc.textSecondary),
                          child: Text(label, maxLines: 1),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}

class TabHead extends StatelessWidget {
  const TabHead(this.title, {super.key, this.note, this.busy = false, this.keys = const []});

  final String title;
  final String? note;
  final bool busy;
  final List<Widget> keys;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 46,
        child: Row(children: [
          const SizedBox(width: 4),
          Expanded(
            child: Row(children: [
              Flexible(child: BigTitle(title)),
              if (note != null) ...[
                const SizedBox(width: 12),
                Flexible(
                  child: Text(note!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(15.5, weight: FontWeight.w700, color: context.gc.textSecondary)),
                ),
              ],
              if (busy) ...[const SizedBox(width: 12), PulseDot(context.gc.info, busy: true)],
            ]),
          ),
          ...keys,
        ]),
      );
}

class TopKey extends StatelessWidget {
  const TopKey(this.icon, {super.key, required this.label, required this.onTap, this.size = 24, this.color, this.child});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double size;
  final Color? color;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Pressable(
          scale: 0.9,
          onTap: onTap,
          child: SizedBox.square(
            dimension: 46,
            child: Center(child: child ?? Icon(icon, size: size, color: color ?? context.gc.text)),
          ),
        ),
      );
}

class DockKey extends StatelessWidget {
  const DockKey({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.size = 25,
    this.main = false,
    this.flex,
    this.height = 70,
    this.color,
    this.text,
  });

  final String label;
  final String? text;
  final VoidCallback onTap;
  final IconData? icon;
  final double size;
  final bool main;
  final int? flex;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final ink = main ? gc.onEmber : color ?? gc.text;
    void press() {
      HapticFeedback.mediumImpact();
      onTap();
    }

    return Expanded(
      flex: flex ?? (main ? 19 : 10),
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: press,
        child: Pressable(
          scale: 0.94,
          onTap: press,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: main ? gc.ember : softFill(gc), borderRadius: BorderRadius.circular(28)),
            child: icon != null && text != null
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(icon, size: size, color: ink),
                      const SizedBox(width: 10),
                      Text(text!, maxLines: 1, style: AppTheme.f(17, weight: FontWeight.w800, color: ink)),
                    ]),
                  )
                : icon != null
                    ? Icon(icon, size: size, color: ink)
                    : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(text ?? label,
                        maxLines: 1,
                        style: text != null
                            ? AppTheme.f(size, weight: FontWeight.w900, color: ink)
                            : AppTheme.f(main ? 19 : 17, weight: FontWeight.w800, color: ink)),
                  ),
          ),
        ),
      ),
    );
  }
}

class Dock extends StatelessWidget {
  const Dock(this.keys, {super.key});

  final List<Widget> keys;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(children: [
          for (final (i, key) in keys.indexed) ...[if (i > 0) const SizedBox(width: 8), key],
        ]),
      );
}

class BigChoice extends StatelessWidget {
  const BigChoice(this.label, {super.key, required this.onTap, this.icon, this.tint, this.main = false, this.detail});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? tint;
  final bool main;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final ink = main ? gc.onEmber : gc.text;
    final button = Semantics(
      button: true,
      child: Pressable(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 62),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: main ? gc.ember : softFill(gc), borderRadius: BorderRadius.circular(24)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 22, color: tint ?? ink), const SizedBox(width: 10)],
            Flexible(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(titleCase(label),
                    textAlign: TextAlign.center,
                    style: AppTheme.f(17, weight: FontWeight.w800, color: ink, height: 1.2)),
                if (detail != null) ...[
                  const SizedBox(height: 2),
                  Text(detail!,
                      textAlign: TextAlign.center,
                      style: AppTheme.f(13,
                          weight: FontWeight.w600,
                          color: main ? gc.onEmber.withValues(alpha: 0.7) : gc.textSecondary)),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
    return main ? StayBright(child: button) : button;
  }
}

class BigStepper extends StatelessWidget {
  const BigStepper({
    super.key,
    required this.value,
    required this.onStep,
    this.big = false,
    this.width = 78,
    this.onEdit,
  });

  final String value;
  final ValueChanged<int> onStep;
  final bool big;
  final double width;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final text = Text(value,
        maxLines: 1,
        style: AppTheme.f(big ? 48 : 17.5, weight: big ? FontWeight.w900 : FontWeight.w800, color: gc.text)
            .copyWith(fontFeatures: const [FontFeature.tabularFigures()]));
    return Row(mainAxisSize: MainAxisSize.min, children: [
      _StepKey(PhosphorIconsBold.minus, t.decrease, () => onStep(-1), big: big),
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onEdit,
        child: SizedBox(
          width: width,
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: text)),
        ),
      ),
      _StepKey(PhosphorIconsBold.plus, t.increase, () => onStep(1), big: big),
    ]);
  }
}

class _StepKey extends StatefulWidget {
  const _StepKey(this.icon, this.label, this.onStep, {required this.big});

  final IconData icon;
  final String label;
  final VoidCallback onStep;
  final bool big;

  @override
  State<_StepKey> createState() => _StepKeyState();
}

class _StepKeyState extends State<_StepKey> {
  Timer? _wait, _run;
  bool _held = false;

  void _step() {
    HapticFeedback.selectionClick();
    widget.onStep();
  }

  void _hold() {
    _stop();
    _held = false;
    _wait = Timer(const Duration(milliseconds: 420), () {
      _held = true;
      _run = Timer.periodic(const Duration(milliseconds: 90), (_) => _step());
    });
  }

  void _stop() {
    _wait?.cancel();
    _run?.cancel();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final size = widget.big ? 58.0 : 46.0;
    return Semantics(
      button: true,
      label: widget.label,
      child: Listener(
        onPointerDown: (_) => _hold(),
        onPointerUp: (_) => _stop(),
        onPointerCancel: (_) => _stop(),
        child: Pressable(
          scale: 0.9,
          onTap: () => _held ? _held = false : _step(),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: softFill(gc), shape: BoxShape.circle),
            child: Icon(widget.icon, size: widget.big ? 21 : 17, color: gc.text),
          ),
        ),
      ),
    );
  }
}

class LookRow extends StatelessWidget {
  const LookRow(this.label, {super.key, required this.child, this.hint, this.onHint});

  final String label;
  final Widget child;
  final String? hint;
  final VoidCallback? onHint;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final note = hint == null
        ? null
        : Text(hint!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.f(12.5, weight: FontWeight.w700, color: onHint == null ? gc.textTertiary : gc.accent));
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Row(children: [
        Expanded(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            label.contains(' ')
                ? Text(label, style: AppTheme.f(17, weight: FontWeight.w700, color: gc.text))
                : FitText(label, style: AppTheme.f(17, weight: FontWeight.w700, color: gc.text)),
            if (note != null) ...[
              const SizedBox(height: 2),
              GestureDetector(behavior: HitTestBehavior.opaque, onTap: onHint, child: note),
            ],
          ]),
        ),
        const SizedBox(width: 12),
        child,
      ]),
    );
  }
}

class LookTitle extends StatelessWidget {
  const LookTitle(this.text, {super.key});

  static const _sizes = [(27.0, 2), (23.0, 3), (19.0, 3), (17.0, 4), (15.0, 5)];

  final String text;

  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, child: NameFit(text, sizes: _sizes, weight: FontWeight.w800, height: 32 / 27));
}

class NameFit extends StatelessWidget {
  const NameFit(this.text, {super.key, required this.sizes, this.weight = FontWeight.w700, this.height = 1.2, this.align});

  final String text;
  final List<(double, int)> sizes;
  final FontWeight weight;
  final double height;
  final TextAlign? align;

  bool _splits(TextStyle style, TextDirection direction, TextScaler scaler, double width) {
    final joints = RegExp(r'\S+-\S+').allMatches(text);
    if (joints.isEmpty) return false;
    final p = TextPainter(text: TextSpan(text: text, style: style), textDirection: direction, textScaler: scaler)
      ..layout(maxWidth: width);
    double line(int at) => p.getOffsetForCaret(TextPosition(offset: at), Rect.zero).dy;
    final split = joints.any((m) => line(m.start + 1) != line(m.end - 1));
    p.dispose();
    return split;
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final base = DefaultTextStyle.of(context).style;
    TextStyle style(double size) => base.merge(AppTheme.f(size, weight: weight, color: gc.text, height: height));
    return LayoutBuilder(builder: (context, room) {
      final scaler = MediaQuery.textScalerOf(context);
      final direction = Directionality.of(context);
      ({double width, double height, bool cut}) laid(String s, double size, [int? lines]) => measured(s, style(size),
          direction: direction,
          scaler: scaler,
          maxLines: lines,
          maxWidth: lines == null ? double.infinity : room.maxWidth);
      bool fits(double size, int lines) {
        final whole = laid(text, size, lines);
        return !whole.cut &&
            whole.height <= room.maxHeight &&
            text.split(' ').every((word) => laid(word, size).width <= room.maxWidth);
      }

      final good = sizes.where((s) => fits(s.$1, s.$2));
      final (size, lines) = good.where((s) => !_splits(style(s.$1), direction, scaler, room.maxWidth)).firstOrNull ??
          good.firstOrNull ??
          sizes.last;
      return Text(text, maxLines: lines, textAlign: align, overflow: TextOverflow.ellipsis, style: style(size));
    });
  }
}

class DoneCheck extends StatefulWidget {
  const DoneCheck({super.key, required this.color, this.size = 150});

  final Color color;
  final double size;

  @override
  State<DoneCheck> createState() => _DoneCheckState();
}

class _DoneCheckState extends State<DoneCheck> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isCompleted || _c.isAnimating) return;
    fit.calmMotion || MediaQuery.disableAnimationsOf(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(size: Size.square(widget.size), painter: _CheckPainter(_c, widget.color)),
      );
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.at, this.color) : super(repaint: at);

  final Animation<double> at;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    final ring = const Interval(0, 0.6, curve: Curves.easeInOutCubic).transform(at.value);
    if (ring > 0) {
      canvas.drawArc(Rect.fromCircle(center: Offset(50 * s, 50 * s), radius: 44 * s), -math.pi / 2,
          math.pi * 2 * ring, false, pen..strokeWidth = 6 * s);
    }
    final tick = const Interval(0.5, 1, curve: Curves.easeOutCubic).transform(at.value);
    if (tick <= 0) return;
    final path = Path()
      ..moveTo(31 * s, 51.5 * s)
      ..lineTo(44.5 * s, 65 * s)
      ..lineTo(70 * s, 37.5 * s);
    final line = path.computeMetrics().first;
    canvas.drawPath(line.extractPath(0, line.length * tick), pen..strokeWidth = 8 * s);
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.color != color || old.at != at;
}

class StepLine extends StatelessWidget {
  const StepLine(this.n, this.text, {super.key});

  final int n;
  final String text;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: gc.bgRaised2, shape: BoxShape.circle),
        child: Text('$n', style: AppTheme.f(15.5, weight: FontWeight.w800, color: gc.text)),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(text, style: AppTheme.f(17, weight: FontWeight.w700, color: gc.text, height: 1.35)),
        ),
      ),
    ]);
  }
}
