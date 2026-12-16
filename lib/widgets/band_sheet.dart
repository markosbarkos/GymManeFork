import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../services/health_metrics.dart';
import '../services/health_steps.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'health_cards.dart';
import 'ui_kit.dart';
import 'vital_sheet.dart';

String bandWhen(DateTime at) {
  final gone = DateTime.now().difference(at);
  if (gone.inMinutes < 1) return t.bandJustNow;
  if (gone.inMinutes < 60) return t.bandMinutesAgo(gone.inMinutes);
  final ago = daysBetween(dayOf(at), todayDate());
  if (ago <= 0) return t.clockTime(at);
  return ago == 1 ? '${healthWhen(at)} ${t.clockTime(at)}' : healthWhen(at);
}

class BandCard extends StatelessWidget {
  const BandCard({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final at = fit.bandLastAt;
    final quiet = fit.bandQuiet;
    final line = at == null
        ? t.bandNever
        : quiet
            ? t.bandStale(bandWhen(at))
            : t.bandLast(bandWhen(at));
    return Semantics(
      button: true,
      label: '${t.bandTitle}, $line',
      child: Pressable(
        scale: 0.98,
        onTap: () => showBandSheet(context),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
          decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
          child: Row(children: [
            Image.asset('assets/img/health-band.webp', height: 52, cacheHeight: 156),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t.bandTitle, style: AppTheme.f(15, weight: FontWeight.w700, color: gc.text)),
                const SizedBox(height: 4),
                Row(children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(color: quiet ? gc.warn : gc.sage, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: FitText(line, style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary)),
                  ),
                ]),
              ]),
            ),
            const SizedBox(width: 10),
            Icon(PhosphorIconsBold.caretRight, size: 13, color: gc.textTertiary),
          ]),
        ),
      ),
    );
  }
}

void showBandSheet(BuildContext context) {
  final gc = context.gc;
  fit.refreshBand();
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) => ListenableBuilder(
      listenable: fit,
      builder: (sheet, _) => ConstrainedBox(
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
              Text(t.bandSheetHint,
                  textAlign: TextAlign.center,
                  style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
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
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
                        child: Column(children: [
                          for (final (i, key) in [...HealthMetrics.bandKeys, HealthMetric.stress.name].indexed) ...[
                            if (i > 0) Divider(height: 1, thickness: 1, color: gc.border.withValues(alpha: 0.6)),
                            _BandRow(key),
                          ],
                        ]),
                      ),
                      if (fit.bandSharing.values.contains(BandShare.never)) ...[
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(t.vitalMissingHint(bandAppName),
                              style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
                        ),
                      ],
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
                        child: SectionLabel(t.bandAutoTitle),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
                        child: Column(children: [
                          _step(gc, PhosphorIconsFill.batteryCharging, gc.sage, t.bandAutoBattery),
                          _step(gc, PhosphorIconsFill.watch, gc.info, t.bandAutoInside),
                          _step(gc, PhosphorIconsFill.arrowsClockwise, gc.accent, t.bandAutoHere),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _step(GymColors gc, IconData icon, Color tone, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: tone),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: AppTheme.f(13, weight: FontWeight.w500, color: gc.text, height: 1.4)),
        ),
      ]),
    );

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
    final tone = healthTone(gc, metric?.group ?? HealthGroup.activity);
    final share = metric == null ? fit.bandSharing[name] : fit.sharingOf(metric);
    final off = source != null && at == null && share == BandShare.off;
    final never = at == null && share == BandShare.never;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: never
          ? (metric != null && fit.canType(metric) ? () => showTypeVital(context, metric) : null)
          : source == null
              ? _allow
              : off
                  ? HealthSteps.openSharing
                  : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(children: [
          Icon(metric == null ? PhosphorIconsRegular.footprints : healthIcon(metric), size: 17, color: tone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(metric == null ? t.homeCardSteps : healthName(metric),
                  style: AppTheme.f(14.5, weight: FontWeight.w500, color: gc.text)),
              if (at != null && source!.app.isNotEmpty) ...[
                const SizedBox(height: 1),
                FitText(t.bandFrom(source.app),
                    style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary)),
              ],
            ]),
          ),
          const SizedBox(width: 10),
          Text(
            never
                ? t.vitalCantShort
                : source == null
                    ? t.healthAllow
                    : off
                        ? t.vitalOffShort
                        : at == null
                            ? t.bandNothing
                            : capitalize(bandWhen(at)),
            style: AppTheme.f(12.5,
                weight: FontWeight.w700,
                color: never
                    ? gc.textTertiary
                    : source == null || off
                        ? gc.accent
                        : at == null
                            ? gc.textTertiary
                            : gc.text),
          ),
        ]),
      ),
    );
  }
}
