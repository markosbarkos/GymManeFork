import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'body_map.dart';
import 'body_rulers.dart';
import 'glass.dart';
import 'look_kit.dart';
import 'photo_source_sheet.dart';
import 'profile_avatar.dart';
import 'ui_kit.dart';

Future<bool> pickProfilePhoto(BuildContext context) async {
  final source = await pickPhotoSource(context);
  if (source == null) return false;
  final shot =
      await ImagePicker().pickImage(source: source, maxWidth: 512, maxHeight: 512, imageQuality: 80);
  if (shot == null) return false;
  fit.setProfilePhoto(await shot.readAsBytes());
  return true;
}

Future<void> showPictureSheet(BuildContext context) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final own = fit.profilePhoto != null;
        final now = own ? null : (fit.profile.art.isEmpty ? kFaces.first : fit.profile.art);
        return AppSheet(children: [
          SheetTitle(t.yourPicture),
          const SizedBox(height: 18),
          for (final row in [kFaces.take(3), kFaces.skip(3)]) ...[
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              for (final id in row)
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Semantics(
                      button: true,
                      selected: id == now,
                      label: fit.exerciseById(id)?.name,
                      child: Pressable(
                        scale: 0.94,
                        onTap: () {
                          fit.setProfileArt(id);
                          Navigator.of(sheet).pop();
                        },
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: id == now ? sheet.gc.text : Colors.transparent, width: 3),
                          ),
                          child: DrawnFace(id, size: 82),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 14),
          ],
          const SizedBox(height: 4),
          BigChoice(t.choosePhoto, icon: PhosphorIconsRegular.camera, main: true, onTap: () async {
            if (await pickProfilePhoto(sheet) && sheet.mounted) Navigator.of(sheet).pop();
          }),
          if (own) ...[
            const SizedBox(height: 8),
            BigChoice(t.removePhoto, icon: PhosphorIconsRegular.trash, onTap: () {
              fit.clearProfilePhoto();
              Navigator.of(sheet).pop();
            }),
          ],
        ]);
      },
    );

Future<void> showSexSheet(BuildContext context) => showAppSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheet) => AppSheet(children: [
        SheetTitle(sentenceCase(t.sexLabel)),
        const SizedBox(height: 16),
        for (final (sex, label, icon) in [
          ('female', t.female, PhosphorIconsRegular.genderFemale),
          ('male', t.male, PhosphorIconsRegular.genderMale),
        ]) ...[
          PickTile(
            label: label,
            icon: icon,
            on: fit.profile.sex == sex,
            onTap: () {
              fit.updateProfile(sex: sex);
              Navigator.of(sheet).pop();
            },
          ),
          const SizedBox(height: 8),
        ],
      ]),
    );

class ProfileFacts extends StatelessWidget {
  const ProfileFacts({super.key});

  @override
  Widget build(BuildContext context) {
    final p = fit.profile, female = p.sex == 'female';
    final facts = [
      _Fact(t.yearsOld(p.age), t.birthDate, () => editAge(context), _CalendarPage(p.birthday)),
      _Fact(fit.heightLabel(p.heightCm), titleCase(t.heightLabel), () => editHeight(context), const _Tall()),
      _Fact(fit.weightLabel(p.weightKg), titleCase(t.weightLabel), () => editBodyWeight(context), _Dial(p.weightKg)),
      _Fact(
        female ? t.female : t.male,
        sentenceCase(t.sexLabel),
        () => showSexSheet(context),
        Icon(female ? PhosphorIconsBold.genderFemale : PhosphorIconsBold.genderMale, size: 70, color: Place.train.tone),
      ),
    ];
    return Column(children: [
      for (var i = 0; i < facts.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: facts[i]),
            const SizedBox(width: 10),
            Expanded(child: facts[i + 1]),
          ]),
        ),
      ],
    ]);
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.value, this.name, this.onTap, this.picture);

  final String value;
  final String name;
  final VoidCallback onTap;
  final Widget picture;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      button: true,
      label: '$name, $value',
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        scale: 0.97,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 158),
          padding: const EdgeInsets.fromLTRB(10, 18, 10, 14),
          decoration: BoxDecoration(color: softFill(gc), borderRadius: BorderRadius.circular(30)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            SizedBox(height: 92, child: Center(child: picture)),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, maxLines: 1, style: AppTheme.f(18, weight: FontWeight.w800, color: gc.text)),
            ),
          ]),
        ),
      ),
    );
  }
}

class _CalendarPage extends StatelessWidget {
  const _CalendarPage(this.day);

  final DateTime? day;

  @override
  Widget build(BuildContext context) => Container(
        width: 84,
        height: 88,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: MediaQuery.withNoTextScaling(
          child: Column(children: [
            Container(
              height: 28,
              width: double.infinity,
              alignment: Alignment.center,
              color: Place.train.tone,
              child: Text(day == null ? '' : t.monthShort(day!.month).toUpperCase(),
                  style: AppTheme.f(14.5, weight: FontWeight.w900, color: kOnTone)),
            ),
            Expanded(
              child: Center(
                child: day == null
                    ? const Icon(PhosphorIconsBold.plus, size: 30, color: kOnTone)
                    : Text('${day!.day}', style: AppTheme.f(38, weight: FontWeight.w900, color: kOnTone, height: 1.1)),
              ),
            ),
          ]),
        ),
      );
}

class _Tall extends StatelessWidget {
  const _Tall();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
      CustomPaint(
        size: const Size(44, 90),
        painter: BodyPainter(
          gc: gc,
          token: 'tall${gc.text}',
          crop: kBodyFront,
          color: (_) => gc.text.withValues(alpha: 0.75),
          quiet: true,
        ),
      ),
      const SizedBox(width: 12),
      CustomPaint(size: const Size(44, 90), painter: _RulerPainter(gc.textTertiary, Place.train.tone)),
    ]);
  }
}

class _RulerPainter extends CustomPainter {
  _RulerPainter(this.line, this.mark);

  final Color line;
  final Color mark;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6
      ..color = line;
    const n = 12;
    for (var i = 0; i <= n; i++) {
      final y = 3 + (size.height - 6) * i / n;
      canvas.drawLine(Offset(size.width - 2 - (i % 4 == 0 ? 17 : 9), y), Offset(size.width - 2, y), pen);
    }
    canvas.drawLine(
        const Offset(2, 3),
        Offset(size.width - 2, 3),
        pen
          ..strokeWidth = 4
          ..color = mark);
  }

  @override
  bool shouldRepaint(_RulerPainter old) => old.line != line || old.mark != mark;
}

class _Dial extends StatelessWidget {
  const _Dial(this.kg);

  final double kg;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: ((kg - 32) / 104).clamp(0.02, 1.0)),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) =>
          CustomPaint(size: const Size(132, 78), painter: _DialPainter(v, gc.textTertiary, Place.train.tone, gc.text)),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.at, this.line, this.fill, this.needle);

  final double at;
  final Color line, fill, needle;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = Offset(size.width / 2, size.height - 10);
    final r = size.width / 2 - 6;
    final arc = Rect.fromCircle(center: mid, radius: r);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 9
      ..color = line.withValues(alpha: 0.6);
    canvas.drawArc(arc, math.pi, math.pi, false, pen);
    canvas.drawArc(arc, math.pi, math.pi * at, false, pen..color = fill);
    Offset on(double v, double radius) => mid + Offset(math.cos(math.pi * (1 + v)), math.sin(math.pi * (1 + v))) * radius;
    pen
      ..strokeWidth = 3
      ..color = line;
    for (final v in const [0.25, 0.5, 0.75]) {
      canvas.drawLine(on(v, r - 11), on(v, r - 17), pen);
    }
    canvas.drawLine(
        mid,
        on(at, r - 20),
        pen
          ..strokeWidth = 5
          ..color = needle);
    canvas.drawCircle(mid, 7, Paint()..color = needle);
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.at != at || old.line != line || old.fill != fill || old.needle != needle;
}
