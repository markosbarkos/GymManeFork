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
  const ProfileAvatar({super.key, this.size = 52});

  final double size;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: fit, builder: (context, _) => _avatar(context));

  Widget _avatar(BuildContext context) {
    final gc = context.gc;
    final bytes = fit.profilePhoto;
    return Container(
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
  }
}
