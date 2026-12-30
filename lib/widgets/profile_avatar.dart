import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'exercise_art.dart';
import 'look_kit.dart';

const kDefaultBanner = AssetImage('assets/img/banner_default.jpg');

const kFaces = ['lBDjFxJ', 'I4hDWkc', '6YUfHPL', 'ila4NZS', 'pistol-squat', 'yn8yg1r'];

class DrawnFace extends StatelessWidget {
  const DrawnFace(this.id, {super.key, required this.size});

  final String id;
  final double size;

  @override
  Widget build(BuildContext context) {
    final slug = fit.exerciseById(id)?.art ?? '';
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.16),
      decoration: BoxDecoration(color: Place.train.tone, shape: BoxShape.circle),
      child: Theme(
        data: AppTheme.light,
        child: ExerciseArt(slug: slug, height: size * 0.68, radius: 0, bordered: false, plain: true),
      ),
    );
  }
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, this.size = 52, this.hat = false, this.hatGone = 0});

  final double size;
  final bool hat;
  final double hatGone;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: fit, builder: (context, _) => _avatar(context));

  Widget _avatar(BuildContext context) {
    final gc = context.gc;
    final bytes = fit.profilePhoto;
    final photo = Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: gc.bgRaised, shape: BoxShape.circle),
      foregroundDecoration: bytes == null
          ? null
          : BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gc.border)),
      child: bytes == null
          ? DrawnFace(fit.profile.art.isEmpty ? kFaces.first : fit.profile.art, size: size)
          : Image(image: MemoryImage(bytes), fit: BoxFit.cover, gaplessPlayback: true),
    );
    if (!hat || !fit.festive || hatGone >= 1) return photo;
    final r = size / 2;
    final s = r * 1.34;
    const theta = 0.62;
    const phi = theta + 0.22;
    final d = r * 0.9;
    final px = r + d * math.sin(theta);
    final py = r - d * math.cos(theta);
    const ox = 0.023, oy = 0.267;
    final rx = (ox * math.cos(phi) - oy * math.sin(phi)) * s;
    final ry = (ox * math.sin(phi) + oy * math.cos(phi)) * s;
    final g = Curves.easeIn.transform(hatGone.clamp(0.0, 1.0));
    return Stack(clipBehavior: Clip.none, children: [
      photo,
      Positioned(
        left: px - rx - s / 2 + g * s * 0.55,
        top: py - ry - s / 2 - g * s * 0.9,
        child: IgnorePointer(
          child: Opacity(
            opacity: 1 - Curves.easeInQuad.transform(hatGone.clamp(0.0, 1.0)),
            child: Transform.rotate(
              angle: phi + g * 0.9,
              child: Transform.scale(
                scale: 1 - g * 0.15,
                child: Image.asset('assets/seasonal/santa_hat.webp',
                    width: s, height: s, filterQuality: FilterQuality.medium, gaplessPlayback: true),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}
