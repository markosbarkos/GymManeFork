import 'package:flutter/material.dart';

import '../models/workout.dart';
import '../services/media_store.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../widgets/file_thumb.dart';
import '../widgets/ui_kit.dart';
import 'moments_screen.dart';

class SessionPhotos extends StatelessWidget {
  const SessionPhotos(this.session, {super.key});

  final LoggedSession session;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final photos = fit.momentsOf(session);
    return SizedBox(
      height: 72,
      child: ListView.separated(
        key: const PageStorageKey('h-session_photos-110'),
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: photos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final m = photos[i];
          final path = MediaStore.pathFor(m.file) ?? '';
          return Pressable(
            onTap: () => openMoment(context, m),
            child: Hero(
              tag: m.file,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: path.isEmpty ? ColoredBox(color: gc.bgRaised2) : FileThumb(path, width: 72, height: 72),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
