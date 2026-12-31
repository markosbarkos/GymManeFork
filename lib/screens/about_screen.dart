import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/entrance.dart';
import '../widgets/ui_kit.dart';

const kAppVersion = '1.1.3';
const _kSource = 'markosbarkos/GymManeFork';
const _kOriginal = 'InlitX/GymMane';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    if (embedded) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: riseAll(_content(gc)));
    }
    return RiseScope(
      id: 'about',
      once: false,
      child: SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        key: const PageStorageKey('about'),
        clipBehavior: Clip.none,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: riseAll([
            ScreenHeader(
              title: t.about,
              onBack: fit.backFromAbout,
              titleSize: 18,
              titleSpacing: 1,
            ),
            const SizedBox(height: 18),
            ..._content(gc),
          ]),
        ),
      ),
      ),
    );
  }

  List<Widget> _content(GymColors gc) => [
        _hero(gc),
        const SizedBox(height: 10),
        kIsWeb
            ? _promise(gc, PhosphorIconsRegular.hardDrives, t.webOwnServer, t.webOwnServerWhy)
            : _promise(gc, PhosphorIconsRegular.shieldCheck, t.fullyOffline, t.fullyOfflineWhy),
        const SizedBox(height: 10),
        _link(gc, PhosphorIconsRegular.githubLogo, t.sourceCode, _kSource, 'https://github.com/$_kSource'),
        const SizedBox(height: 10),
        _link(gc, PhosphorIconsRegular.gitFork, t.basedOn, t.basedOnGymmane, 'https://github.com/$_kOriginal'),
        const SizedBox(height: 10),
        _link(gc, PhosphorIconsRegular.coffee, t.buyCoffee, 'ko-fi.com/inlitx', 'https://ko-fi.com/inlitx'),
        const SizedBox(height: 26),
        Center(
          child: ExcludeSemantics(
            child: Image.asset('assets/img/support-cat.png', width: 240, filterQuality: FilterQuality.medium),
          ),
        ),
      ];

  Widget _circle(GymColors gc, IconData icon) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: gc.text.withValues(alpha: 0.09), shape: BoxShape.circle),
        child: Icon(icon, size: 19.2, color: gc.text),
      );

  Widget _hero(GymColors gc) {
    return Container(
      height: 178,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: gc.bgRaised,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          Positioned(
            left: -46,
            bottom: -56,
            child: Container(
              width: 162,
              height: 162,
              decoration: BoxDecoration(color: gc.accentSoft, shape: BoxShape.circle),
            ),
          ),
          Positioned(
            left: 128,
            top: -42,
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(color: gc.emberSoft, shape: BoxShape.circle),
            ),
          ),
          Positioned(
            right: 6,
            top: 14,
            bottom: 14,
            child: Opacity(
              opacity: 0.6,
              child: Image.asset('assets/img/runner.png', fit: BoxFit.fitHeight),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('GymMane',
                    style: AppTheme.f(33, weight: FontWeight.w800, color: gc.text, letterSpacing: -0.5)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: gc.bgRaised2,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(t.version(kAppVersion),
                      style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textSecondary)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _promise(GymColors gc, IconData icon, String title, String why) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          _circle(gc, icon),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text)),
                const SizedBox(height: 3),
                Text(why, style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _link(GymColors gc, IconData icon, String label, String value, String url) {
    return Semantics(
      button: true,
      link: true,
      child: Pressable(
        onTap: () => _open(url),
        scale: 0.975,
        child: Container(
          height: 68,
          padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 16, 0),
          decoration: BoxDecoration(
            color: gc.bgRaised,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              _circle(gc, icon),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(10, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.3)),
                    const SizedBox(height: 3),
                    FitText(value, style: AppTheme.f(15.5, weight: FontWeight.w700, color: gc.text)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(PhosphorIconsRegular.arrowUpRight, size: 15, color: gc.textTertiary),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
}
