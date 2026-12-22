import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../services/health_metrics.dart';
import '../services/health_steps.dart';
import '../services/host.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'dialogs.dart';
import 'glass.dart';
import 'health_cards.dart';
import 'liquid_notch.dart';
import 'ui_kit.dart';

String bandWhen(DateTime at) {
  final gone = DateTime.now().difference(at);
  if (gone.inMinutes < 1) return t.bandJustNow;
  if (gone.inMinutes < 60) return t.bandMinutesAgo(gone.inMinutes);
  final ago = daysBetween(dayOf(at), todayDate());
  if (ago <= 0) return t.clockTime(at);
  return ago == 1 ? '${healthWhen(at)} ${t.clockTime(at)}' : healthWhen(at);
}

bool get xiaomiWanted => onAndroid && (!fit.xiaomiOn || fit.xiaomiAgain);

(String, Color) bandStatus(GymColors gc) {
  if (fit.xiaomiBusy) return (fit.xiaomiSigning ? t.xiaomiSigning : t.xiaomiSyncing, gc.info);
  if (fit.xiaomiAgain) return (t.xiaomiAgain, gc.warn);
  final at = fit.bandLastAt;
  if (at == null) return (t.bandNever, gc.warn);
  return fit.bandQuiet ? (t.bandStale(bandWhen(at)), gc.warn) : (t.bandLast(bandWhen(at)), gc.sage);
}

Future<void> signInXiaomi(BuildContext context) async {
  final gc = context.gc;
  HapticFeedback.selectionClick();
  final got = await fit.signInXiaomi((page) async {
    try {
      return await launchUrl(page, mode: LaunchMode.inAppBrowserView);
    } on PlatformException {
      return false;
    }
  });
  if (!context.mounted || got == XiaomiSignIn.cancelled) return;
  final done = got == XiaomiSignIn.done;
  showNotchToast(
    context,
    switch (got) {
      XiaomiSignIn.done => t.xiaomiSignedIn,
      XiaomiSignIn.offline => t.xiaomiOffline,
      _ => t.xiaomiFailed,
    },
    icon: done ? PhosphorIconsFill.checkCircle : PhosphorIconsFill.warningCircle,
    accent: done ? gc.sage : gc.warn,
  );
}

class BandCard extends StatelessWidget {
  const BandCard({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final (line, tone) = bandStatus(gc);
    return Pressable(
      scale: 0.98,
      onTap: () => showBandSheet(context),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
        decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
        child: Row(children: [
          Image.asset('assets/img/health-band.webp', height: 52, cacheHeight: 156),
          const SizedBox(width: 16),
          Expanded(
            child: Semantics(
              button: true,
              label: '${t.bandTitle}, $line',
              child: ExcludeSemantics(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.bandTitle, style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text)),
                  const SizedBox(height: 4),
                  _StatusLine(line, tone),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 10),
          if (xiaomiWanted && (!fit.xiaomiBusy || fit.xiaomiWaiting))
            Semantics(
              button: true,
              label: t.xiaomiSignIn,
              child: Pressable(
                scale: 0.95,
                onTap: () => signInXiaomi(context),
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: gc.ember, borderRadius: BorderRadius.circular(100)),
                  child: ExcludeSemantics(
                    child: Text(t.xiaomiSignInShort,
                        style: AppTheme.f(13.5, weight: FontWeight.w800, color: gc.onEmber)),
                  ),
                ),
              ),
            )
          else
            Icon(PhosphorIconsBold.caretRight, size: 13, color: gc.textTertiary),
        ]),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine(this.line, this.tone, {this.centered = false});

  final String line;
  final Color tone;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final words = FitText(line, style: AppTheme.f(12.5, weight: FontWeight.w500, color: context.gc.textSecondary));
    return Row(
      mainAxisAlignment: centered ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: tone, shape: BoxShape.circle)),
        const SizedBox(width: 7),
        centered ? Flexible(child: words) : Expanded(child: words),
      ],
    );
  }
}

List<String> get _bandKeys => [
      for (final k in [...HealthMetrics.bandKeys, HealthMetric.stress.name])
        if (fit.bandSources[k]?.at != null ||
            !fit.xiaomiOn && !(HealthMetric.values.asNameMap()[k]?.onlyWithData ?? false))
          k,
    ];

void showBandSheet(BuildContext context) {
  final gc = context.gc;
  fit.refreshBand();
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) => ListenableBuilder(
      listenable: fit,
      builder: (sheet, _) {
        final (line, tone) = bandStatus(gc);
        final keys = _bandKeys;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.9),
          child: Container(
            padding: sheetPad(sheet),
            decoration: sheetDecoration(gc),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                const SizedBox(height: 18),
                Center(child: Image.asset('assets/img/health-band.webp', height: 84, cacheHeight: 252)),
                const SizedBox(height: 12),
                Text(t.bandTitle, textAlign: TextAlign.center, style: AppTheme.f(19, color: gc.text)),
                const SizedBox(height: 6),
                _StatusLine(line, tone, centered: true),
                const SizedBox(height: 16),
                Flexible(
                  child: FloatingActions(
                    actions: Row(children: [
                      Expanded(
                        child: Pressable(
                          onTap: HealthSteps.openBandBattery,
                          child: Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(100)),
                            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(PhosphorIconsRegular.batteryCharging, size: 18, color: gc.text),
                              const SizedBox(width: 8),
                              Flexible(
                                child: FitText(t.bandBattery,
                                    style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text)),
                              ),
                            ]),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: PrimaryButton(label: t.openBandApp, onTap: HealthSteps.openBand)),
                    ]),
                    child: SheetScroll(
                      padding: const EdgeInsets.only(bottom: 84),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        if (onAndroid || fit.xiaomiOn) ...[
                          const _XiaomiRow(),
                          const SizedBox(height: 12),
                        ],
                        if (keys.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
                            child: Column(children: [
                              for (final (i, key) in keys.indexed) ...[
                                if (i > 0) Divider(height: 1, thickness: 1, color: gc.border.withValues(alpha: 0.6)),
                                _BandRow(key),
                              ],
                            ]),
                          ),
                      ]),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _XiaomiRow extends StatelessWidget {
  const _XiaomiRow();

  Future<void> _leave(BuildContext context) async {
    final sure = await askConfirm(context,
        title: t.xiaomiSignOut, body: t.xiaomiSignOutBody, confirmLabel: t.xiaomiSignOut, danger: true);
    if (sure) await fit.signOutXiaomi();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final wanted = xiaomiWanted;
    final action = wanted ? t.xiaomiSignInShort : t.xiaomiSignOut;
    final off = fit.xiaomiBusy && !(wanted && fit.xiaomiWaiting);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Icon(PhosphorIconsFill.userCircle, size: 26, color: wanted ? gc.textTertiary : gc.sage),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.xiaomiAccount, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
            const SizedBox(height: 1),
            Text(wanted ? t.xiaomiAdds : t.xiaomiSignedIn,
                style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.3)),
          ]),
        ),
        const SizedBox(width: 10),
        Pressable(
          scale: 0.95,
          onTap: off ? null : () => wanted ? signInXiaomi(context) : _leave(context),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: off ? 0.45 : 1,
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: wanted ? gc.ember : gc.bgRaised,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(action,
                  style: AppTheme.f(13.5, weight: FontWeight.w800, color: wanted ? gc.onEmber : gc.text)),
            ),
          ),
        ),
      ]),
    );
  }
}

class _BandRow extends StatelessWidget {
  const _BandRow(this.name);

  final String name;

  Future<void> _allow() async {
    HapticFeedback.selectionClick();
    await HealthMetrics.requestKeys([name]);
    if (!(await HealthMetrics.grantedKeys()).contains(name)) {
      await HealthSteps.openSettings();
      return;
    }
    final metric = HealthMetric.values.asNameMap()[name];
    metric == null ? await fit.stepsAllowed() : await fit.setHealthMetric(metric, true);
    await fit.refreshBand();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final metric = HealthMetric.values.asNameMap()[name];
    final source = fit.bandSources[name];
    final at = source?.at;
    final off = source != null && at == null && fit.bandSharing[name] == BandShare.off;
    final open = source == null || off;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: source == null ? _allow : (off ? HealthSteps.openSharing : null),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Icon(metric == null ? PhosphorIconsRegular.footprints : healthIcon(metric),
              size: 17, color: healthTone(gc, metric?.group ?? HealthGroup.activity)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(metric == null ? t.homeCardSteps : healthName(metric),
                style: AppTheme.f(14.5, weight: FontWeight.w500, color: gc.text)),
          ),
          const SizedBox(width: 10),
          Text(
            source == null
                ? t.healthAllow
                : off
                    ? t.vitalOffShort
                    : at == null
                        ? t.bandNothing
                        : metric == HealthMetric.restingHr
                            ? healthWhen(at)
                            : capitalize(bandWhen(at)),
            style: AppTheme.f(12.5,
                weight: FontWeight.w700, color: open ? gc.accent : (at == null ? gc.textTertiary : gc.text)),
          ),
        ]),
      ),
    );
  }
}
