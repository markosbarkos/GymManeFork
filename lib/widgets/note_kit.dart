
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:video_player/video_player.dart';

import '../l10n/l10n.dart';
import '../services/media_store.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'file_thumb.dart';
import 'glass.dart';
import 'local_image.dart';

String noteHeroTag(String scope, String name) => 'nm:$scope:$name';

class NoteThumb extends StatelessWidget {
  const NoteThumb({
    super.key,
    required this.name,
    this.size = 64,
    this.badge,
    this.onRemove,
    this.natural = false,
    this.scope,
  });

  final String name;
  final double size;
  final String? badge;
  final VoidCallback? onRemove;
  final bool natural;
  final String? scope;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final path = MediaStore.pathFor(name);
    final photo = path != null && !MediaStore.isVideo(name);
    final fallback = Icon(PhosphorIconsRegular.imageSquare, size: size * 0.34, color: gc.textTertiary);

    Widget inner;
    if (path == null) {
      inner = fallback;
    } else if (!photo) {
      inner = Icon(PhosphorIconsFill.playCircle, size: size * 0.38, color: gc.textSecondary);
    } else if (natural) {
      inner = FileThumb(
        path,
        height: size,
        fit: BoxFit.contain,
        frameBuilder: (_, child, frame, sync) =>
            frame == null && !sync ? SizedBox(width: size, height: size) : child,
        errorBuilder: (_, _, _) => SizedBox(width: size, height: size, child: fallback),
      );
    } else {
      inner = FileThumb(
        path,
        width: size,
        height: size,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    final tag = scope;
    if (photo && tag != null) inner = Hero(tag: noteHeroTag(tag, name), child: inner);

    final tile = natural && photo
        ? ClipRRect(borderRadius: BorderRadius.circular(16), child: inner)
        : Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(16)),
            clipBehavior: Clip.antiAlias,
            child: Center(child: inner),
          );

    return SizedBox(
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          tile,
          if (badge != null)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xA6000000),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(badge!,
                    style: AppTheme.f(14, weight: FontWeight.w700, color: Colors.white)),
              ),
            ),
          if (onRemove != null)
            Positioned(
              top: -6,
              right: -6,
              child: Semantics(
                button: true,
                label: t.noteRemoveMedia,
                child: GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: gc.bgRaised2,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(PhosphorIconsBold.x, size: 11, color: gc.text),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> showNoteMedia(BuildContext context, List<String> media, int index, {String? scope}) =>
    Navigator.of(context).push(StillPageRoute<void>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: const Color(0xF2000000),
      barrierLabel: t.cancel,
      transitionDuration: const Duration(milliseconds: 360),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, _, _) => _MediaViewer(media: media, start: index, scope: scope),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation.drive(CurveTween(curve: Curves.easeOut)), child: child),
    ));

class _MediaViewer extends StatefulWidget {
  const _MediaViewer({required this.media, required this.start, this.scope});

  final List<String> media;
  final int start;
  final String? scope;

  @override
  State<_MediaViewer> createState() => _MediaViewerState();
}

class _MediaViewerState extends State<_MediaViewer> {
  late final PageController _pages = PageController(initialPage: widget.start);
  late int _index = widget.start;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: widget.media.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) {
              final name = widget.media[i];
              final path = MediaStore.pathFor(name);
              if (path == null) return const SizedBox.shrink();
              if (MediaStore.isVideo(name)) {
                return _FullVideo(key: ValueKey(path), path: path);
              }
              final image = Image(image: localImage(path), fit: BoxFit.contain);
              return InteractiveViewer(
                maxScale: 5,
                child: Center(
                  child: scope == null ? image : Hero(tag: noteHeroTag(scope, name), child: image),
                ),
              );
            },
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: t.cancel,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).pop(),
                        child: const Padding(
                          padding: EdgeInsets.all(10),
                          child: Icon(PhosphorIconsBold.x, size: 20, color: Colors.white),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (widget.media.length > 1)
                      Text('${_index + 1}/${widget.media.length}',
                          style: AppTheme.f(14, weight: FontWeight.w600, color: Colors.white)),
                    const SizedBox(width: 10),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FullVideo extends StatefulWidget {
  const _FullVideo({super.key, required this.path});
  final String path;

  @override
  State<_FullVideo> createState() => _FullVideoState();
}

class _FullVideoState extends State<_FullVideo> {
  VideoPlayerController? _c;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = localVideo(widget.path);
    try {
      await c.initialize();
      await c.setLooping(true);
      await c.play();
      if (!mounted) {
        c.dispose();
        return;
      }
      setState(() => _c = c);
    } catch (_) {
      c.dispose();
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (_failed) {
      return const Center(
          child: Icon(PhosphorIconsRegular.videoCamera, size: 48, color: Colors.white38));
    }
    if (c == null) {
      return const Center(
        child: CupertinoActivityIndicator(radius: 13, color: Colors.white70),
      );
    }
    return GestureDetector(
      onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
      child: Center(
        child: AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
      ),
    );
  }
}
