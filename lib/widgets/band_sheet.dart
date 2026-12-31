import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../services/health_metrics.dart';
import '../services/health_steps.dart';
import '../services/heart_rate.dart';
import '../services/host.dart';
import '../services/xiaomi_account.dart' show XiaomiWindow;
import '../services/xiaomi_cloud.dart' show XiaomiTrouble;
import '../services/xiaomi_entry.dart' show XiaomiStep;
import '../services/xiaomi_health.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'dialogs.dart';
import 'glass.dart';
import 'health_cards.dart';
import 'liquid_notch.dart';
import 'look_kit.dart';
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

bool get _xiaomiSpinning => fit.xiaomiStep == XiaomiStep.opening || fit.xiaomiStep == XiaomiStep.finishing;

String? xiaomiStepLine() => switch (fit.xiaomiStep) {
      XiaomiStep.opening => t.xiaomiOpening,
      XiaomiStep.waiting => t.xiaomiWaiting,
      XiaomiStep.finishing => t.xiaomiSigning,
      XiaomiStep.firstSync => t.xiaomiFirstSync(XiaomiHealth.keptDays),
      XiaomiStep.syncing => t.xiaomiSyncing,
      XiaomiStep.idle => null,
    };

bool _nightFromXiaomi(DateTime day) {
  final night = fit.nightOn(day);
  final cloud = fit.xiaomi.nights[HealthMetrics.dayKey(day)];
  return night != null && cloud != null && cloud.start == night.start && cloud.end == night.end;
}

bool fromXiaomiAccount(String key) => fit.bandSources[key]?.app == t.xiaomiAccount;

bool _xiaomiHas(HealthMetric m) =>
    (fit.xiaomi.days[m]?.isNotEmpty ?? false) || (fit.xiaomi.readings[m]?.isNotEmpty ?? false);

List<(HealthMetric, String, bool)> get xiaomiAdds => [
      (HealthMetric.hrv, t.hrvShort, _xiaomiHas(HealthMetric.hrv)),
      (HealthMetric.stress, healthName(HealthMetric.stress), _xiaomiHas(HealthMetric.stress)),
      (HealthMetric.respiration, t.xiaomiBreathing, _xiaomiHas(HealthMetric.respiration)),
      (HealthMetric.restingHr, t.xiaomiRestingShort, _xiaomiHas(HealthMetric.restingHr)),
      (HealthMetric.sleep, t.xiaomiStages, fit.xiaomi.nights.values.any((n) => n.staged)),
    ];

var _bandOpen = 0;

bool get _xiaomiHasData => !fit.xiaomi.isEmpty || fit.xiaomi.readings.values.any((r) => r.isNotEmpty);

bool get _xiaomiEmpty =>
    fit.xiaomiOn &&
    !fit.xiaomiAgain &&
    fit.xiaomiStep == XiaomiStep.idle &&
    fit.xiaomiProblem == null &&
    fit.xiaomi.at != null &&
    !_xiaomiHasData;

String? get _xiaomiTrouble => switch (fit.xiaomiProblem) {
      null || XiaomiTrouble.signIn => null,
      XiaomiTrouble.offline => t.xiaomiOffline,
      XiaomiTrouble.busy => t.xiaomiBusyNow,
      XiaomiTrouble.failed => t.xiaomiSyncTrouble,
    };

void _seeBand(BuildContext context) {
  if (context.mounted) showBandSheet(context);
}

void showXiaomiArrived(BuildContext context) {
  final gc = context.gc;
  final got = [for (final (_, name, has) in xiaomiAdds) if (has) name];
  final (String title, String? subtitle, bool good) = fit.xiaomiAgain
      ? (t.xiaomiAgain, null, false)
      : _xiaomiTrouble != null
          ? (_xiaomiTrouble!, null, false)
          : !_xiaomiHasData
              ? (t.xiaomiNone, t.xiaomiNoneHint, false)
              : (t.xiaomiGot, got.isEmpty ? null : got.join(', '), true);
  final see = _bandOpen == 0;
  showNotchToast(
    context,
    title,
    subtitle: subtitle,
    icon: good ? PhosphorIconsFill.checkCircle : PhosphorIconsFill.warningCircle,
    accent: good ? gc.sage : gc.warn,
    action: see ? t.xiaomiSee : null,
    onTap: see ? () => _seeBand(context) : null,
  );
}

String? nightSourceName(DateTime day) {
  if (fit.nightOn(day) == null) return null;
  return _nightFromXiaomi(day) ? t.xiaomiAccount : health(t.hcSection);
}

String? dataSourceName(String key) {
  if (fit.bandSources[key]?.at == null) return null;
  return fromXiaomiAccount(key) ? t.xiaomiAccount : health(t.hcSection);
}

String? valueSourceName(HealthMetric m) {
  final now = fit.vital(m);
  if (now == null || now.kind == VitalKind.reading) return dataSourceName(m.name);
  if (m == HealthMetric.sleep) return nightSourceName(now.at);
  final cloud = fit.xiaomi.days[m]?[HealthMetrics.dayKey(now.at)]?.firstOrNull;
  if (cloud == now.values.first) return t.xiaomiAccount;
  return fit.bandSources[m.name]?.at == null ? null : health(t.hcSection);
}

bool get bandCalls =>
    xiaomiWanted ||
    fit.xiaomiStep != XiaomiStep.idle ||
    fit.xiaomiProblem != null ||
    fit.bandLastAt == null ||
    fit.bandQuiet;

bool get bandBusy => fit.xiaomiStep != XiaomiStep.idle || fit.healthBusy && !fit.xiaomiAgain;

(String, Color) bandStatus(GymColors gc) {
  if (xiaomiStepLine() case final busy?) return (busy, gc.info);
  if (fit.xiaomiAgain) return (t.xiaomiAgain, gc.warn);
  return _bandNews(gc);
}

(String, Color) _bandNews(GymColors gc) {
  if (fit.healthBusy) return (t.healthUpdating, gc.info);
  final at = fit.bandLastAt;
  if (at == null) return (t.bandNever, gc.warn);
  return fit.bandQuiet ? (t.bandStale(bandWhen(at)), gc.warn) : (t.bandLast(bandWhen(at)), gc.sage);
}

DateTime? _pairAsked;

Future<void> pairHeart(BuildContext context) async {
  if (fit.strapId.isEmpty) {
    final now = DateTime.now(), asked = _pairAsked;
    if (asked != null && now.difference(asked).inMilliseconds.abs() < 1000) return;
    _pairAsked = now;
    final picked = await HeartStrap.pair();
    if (picked != null) fit.setStrap(picked.id, picked.name);
    return;
  }
  final ok = await askConfirm(context,
      title: t.hrStrapForgetTitle, body: t.hrStrapForgetBody, confirmLabel: t.hrStrapForget, danger: true);
  if (!ok) return;
  await HeartStrap.forget(fit.strapId);
  fit.setStrap('', '');
}

Future<void> signInXiaomi(BuildContext context) async {
  final gc = context.gc;
  HapticFeedback.selectionClick();
  final got = await fit.signInXiaomi(XiaomiWindow(
    look: {
      'back': gc.bg.toARGB32(),
      'raised': gc.bgRaised.toARGB32(),
      'edge': gc.border.toARGB32(),
      'text': gc.text.toARGB32(),
      'dim': gc.textSecondary.toARGB32(),
      'accent': gc.accent.toARGB32(),
      'dark': fit.dark,
      'title': t.xiaomiAccount,
      'close': t.xiaomiClose,
      'opening': t.xiaomiOpening,
      'signing': t.xiaomiSigning,
    },
    browser: (address) async {
      try {
        return await launchUrl(address, mode: LaunchMode.inAppBrowserView);
      } on PlatformException {
        return false;
      }
    },
  ));
  if (!context.mounted || got == XiaomiSignIn.cancelled) return;
  final done = got == XiaomiSignIn.done;
  showNotchToast(
    context,
    switch (got) {
      XiaomiSignIn.done => t.xiaomiSignedIn,
      XiaomiSignIn.offline => t.xiaomiOffline,
      _ => t.xiaomiFailed,
    },
    subtitle: done ? t.xiaomiFirstSync(XiaomiHealth.keptDays) : null,
    icon: done ? PhosphorIconsFill.checkCircle : PhosphorIconsFill.warningCircle,
    accent: done ? gc.sage : gc.warn,
    action: done && _bandOpen == 0 ? t.xiaomiSee : null,
    onTap: done && _bandOpen == 0 ? () => _seeBand(context) : null,
  );
}

class BandCard extends StatelessWidget {
  const BandCard({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: fit, builder: (context, _) => _card(context));

  Widget _card(BuildContext context) {
    final gc = context.gc;
    final (line, tone) = bandStatus(gc);
    return Pressable(
      scale: 0.98,
      onTap: () => showBandSheet(context),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 18, 14),
        decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(32)),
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
                  _StatusLine(line, tone, busy: bandBusy),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 10),
          if (xiaomiWanted && _xiaomiSpinning)
            const _Spinner()
          else if (xiaomiWanted)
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
  const _StatusLine(this.line, this.tone, {this.centered = false, this.busy = false, this.size = 12.5});

  final String line;
  final Color tone;
  final bool centered;
  final bool busy;
  final double size;

  @override
  Widget build(BuildContext context) {
    final words = FitText(line, style: AppTheme.f(size, weight: FontWeight.w500, color: context.gc.textSecondary));
    return Row(
      mainAxisAlignment: centered ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        PulseDot(tone, busy: busy),
        const SizedBox(width: 7),
        centered ? Flexible(child: words) : Expanded(child: words),
      ],
    );
  }
}

class PulseDot extends StatefulWidget {
  const PulseDot(this.tone, {super.key, this.busy = false});

  final Color tone;
  final bool busy;

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(PulseDot old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.busy && !calm) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else if (_pulse.isAnimating || _pulse.value != 0) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dot = Container(width: 7, height: 7, decoration: BoxDecoration(color: widget.tone, shape: BoxShape.circle));
    if (!widget.busy) return dot;
    return SizedBox(
      width: 7,
      height: 7,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) => Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
          Transform.scale(
            scale: 1 + _pulse.value * 1.8,
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: widget.tone.withValues(alpha: (1 - _pulse.value) * 0.45),
                shape: BoxShape.circle,
              ),
            ),
          ),
          child!,
        ]),
        child: dot,
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 38,
        height: 38,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: context.gc.accent),
          ),
        ),
      );
}

List<String> get _bandKeys => [
      for (final k in [...HealthMetrics.bandKeys, HealthMetric.stress.name])
        if (fit.bandSources[k]?.at != null ||
            !fit.xiaomiOn && !(HealthMetric.values.asNameMap()[k]?.onlyWithData ?? false))
          k,
    ];

void showBandSheet(BuildContext context) {
  fit.refreshBand().then((_) => fit.wakeBand());
  _bandOpen++;
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final gc = sheet.gc;
      return ListenableBuilder(
        listenable: fit,
        builder: (sheet, _) {
          final (line, tone) = fit.bandLastAt == null ? bandStatus(gc) : _bandNews(gc);
          final keys = _bandKeys;
          final linked = fit.xiaomiOn || fit.healthGranted.isNotEmpty;
          final stuck = linked && (fit.bandLastAt == null || fit.bandQuiet || _xiaomiEmpty);
          final list = SheetScroll(
            padding: EdgeInsets.only(bottom: stuck ? 84 : 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (onAndroid || fit.xiaomiOn) ...[
                const _XiaomiRow(),
                const SizedBox(height: 12),
              ],
              if (fit.bandUnrestricted == false) ...[
                const _FreeRow(),
                const SizedBox(height: 12),
              ],
              if (HeartStrap.available) ...[
                const _LiveRow(),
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
          );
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
                  _StatusLine(line, tone, centered: true, busy: bandBusy),
                  const SizedBox(height: 16),
                  Flexible(
                    child: stuck
                        ? FloatingActions(
                            actions: PrimaryButton(label: t.openBandApp, onTap: HealthSteps.openBand), child: list)
                        : list,
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  ).whenComplete(() => _bandOpen--);
}

class _LiveRow extends StatefulWidget {
  const _LiveRow();

  @override
  State<_LiveRow> createState() => _LiveRowState();
}

class _LiveRowState extends State<_LiveRow> {
  static const _patience = Duration(seconds: 12);
  Timer? _late;
  String _looking = '';
  String? _help;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) fit.lookAtStrap(true);
    });
  }

  void _follow() {
    if (_looking == fit.strapId) return;
    _looking = fit.strapId;
    _help = null;
    _late?.cancel();
    if (_looking.isEmpty) return;
    HeartStrap.ready().then((on) {
      if (!on) _tell(t.bandLiveOff);
    });
    _late = Timer(_patience, () => _tell(t.bandLiveHint));
  }

  void _tell(String help) {
    if (mounted && _looking.isNotEmpty) setState(() => _help ??= help);
  }

  @override
  void dispose() {
    _late?.cancel();
    scheduleMicrotask(() => fit.lookAtStrap(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([fit, HeartRate.strap.bpm]),
        builder: (context, _) {
          _follow();
          return _row(context);
        },
      );

  Widget _row(BuildContext context) {
    final gc = context.gc;
    final paired = fit.strapId.isNotEmpty;
    final bpm = paired ? HeartRate.strap.bpm.value : null;
    final hint = AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.3);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Icon(PhosphorIconsFill.heartbeat, size: 26, color: paired ? Place.heart.ink : gc.textTertiary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.bandLive, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
            const SizedBox(height: 2),
            if (bpm != null)
              _StatusLine(t.bandLiveNow(bpm), gc.sage, busy: true, size: 11.5)
            else if (paired && _help == null)
              _StatusLine(t.bandLiveFind, gc.info, busy: true, size: 11.5)
            else
              Text(_help ?? t.bandLiveHint, style: hint),
          ]),
        ),
        const SizedBox(width: 10),
        _Pill(
          paired ? t.hrStrapForget : t.hrStrapConnect,
          strong: !paired && !xiaomiWanted,
          onTap: () => pairHeart(context),
        ),
      ]),
    );
  }
}

class _FreeRow extends StatelessWidget {
  const _FreeRow();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Icon(PhosphorIconsFill.batteryWarning, size: 26, color: gc.warn),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.bandFree, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
            const SizedBox(height: 2),
            Text(t.bandFreeHint,
                style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.3)),
          ]),
        ),
        const SizedBox(width: 10),
        _Pill(t.bandFreeOpen, onTap: HealthSteps.openBandBattery),
      ]),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, {required this.onTap, this.strong = true});

  final String label;
  final VoidCallback? onTap;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Pressable(
      scale: 0.95,
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: onTap == null ? 0.45 : 1,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: strong ? gc.ember : gc.bgRaised,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(label,
              style: AppTheme.f(13.5, weight: FontWeight.w800, color: strong ? gc.onEmber : gc.text)),
        ),
      ),
    );
  }
}

String _turnOn(HealthMetric m) => switch (m) {
      HealthMetric.hrv => t.bandTurnOn(t.healthSleep, t.bandSetHrv),
      HealthMetric.respiration => t.bandTurnOn(t.healthSleep, t.bandSetBreaths),
      HealthMetric.sleep => t.bandTurnOn(t.healthSleep, t.bandSetStages),
      HealthMetric.stress => t.bandTurnOn(t.healthStress, t.bandSetStress),
      _ => t.bandTurnOn(t.healthHeartRate, t.bandSetHeart),
    };

class _XiaomiRow extends StatefulWidget {
  const _XiaomiRow();

  @override
  State<_XiaomiRow> createState() => _XiaomiRowState();
}

class _XiaomiRowState extends State<_XiaomiRow> {
  HealthMetric? _asked;

  void _ask(HealthMetric m) {
    HapticFeedback.selectionClick();
    setState(() => _asked = _asked == m ? null : m);
  }

  Future<void> _leave(BuildContext context) async {
    final sure = await askConfirm(context,
        title: t.xiaomiSignOut, body: t.xiaomiSignOutBody, confirmLabel: t.xiaomiSignOut, danger: true);
    if (sure) await fit.signOutXiaomi();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: fit, builder: (context, _) => _row(context));

  Widget _row(BuildContext context) {
    final gc = context.gc;
    final wanted = xiaomiWanted;
    final signedIn = fit.xiaomiOn && !fit.xiaomiAgain;
    final step = xiaomiStepLine();
    final off = !wanted && step != null;
    final trouble = _xiaomiTrouble;
    final empty = _xiaomiEmpty;
    final (String line, Color? tone) = step != null
        ? (step, gc.info)
        : fit.xiaomiAgain
            ? (t.xiaomiAgain, gc.warn)
            : !signedIn
                ? (t.xiaomiAddsThese, null)
                : trouble != null
                    ? (trouble, gc.warn)
                    : fit.xiaomi.at == null
                        ? (t.xiaomiSignedIn, gc.sage)
                        : empty
                            ? (t.xiaomiNone, gc.warn)
                            : (t.xiaomiSynced(bandWhen(fit.xiaomi.at!)), gc.sage);
    final adds = xiaomiAdds;
    final syncing = fit.xiaomiStep == XiaomiStep.firstSync;
    _Add state(bool has) => !signedIn
        ? _Add.offer
        : has
            ? _Add.got
            : syncing
                ? _Add.coming
                : empty || fit.xiaomi.at == null
                    ? _Add.none
                    : _Add.ask;
    final asked = [for (final (m, _, has) in adds) if (m == _asked && state(has) == _Add.ask) m].firstOrNull;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 14),
      decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(PhosphorIconsFill.userCircle, size: 26, color: signedIn ? gc.sage : gc.textTertiary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.xiaomiAccount, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
              const SizedBox(height: 2),
              if (tone == null)
                Text(line, style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.3))
              else
                _StatusLine(line, tone, busy: step != null, size: 11.5),
              if (empty) ...[
                const SizedBox(height: 2),
                Text(t.xiaomiNoneHint,
                    style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary, height: 1.3)),
              ],
            ]),
          ),
          const SizedBox(width: 10),
          if (wanted && _xiaomiSpinning)
            const _Spinner()
          else
            _Pill(
              wanted ? t.xiaomiSignInShort : t.xiaomiSignOut,
              strong: wanted,
              onTap: off ? null : () => wanted ? signInXiaomi(context) : _leave(context),
            ),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final (m, name, has) in adds)
            _AddChip(
              icon: healthIcon(m),
              tone: placeOf(m).ink,
              label: name,
              state: state(has),
              open: m == asked,
              onTap: state(has) == _Add.ask ? () => _ask(m) : null,
            ),
        ]),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: asked == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_turnOn(asked),
                      style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary, height: 1.35)),
                ),
        ),
      ]),
    );
  }
}

enum _Add { offer, coming, got, none, ask }

class _AddChip extends StatelessWidget {
  const _AddChip(
      {required this.icon,
      required this.tone,
      required this.label,
      required this.state,
      this.open = false,
      this.onTap});

  final IconData icon;
  final Color tone;
  final String label;
  final _Add state;
  final bool open;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final chip = AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: open ? 1 : (state == _Add.none ? 0.45 : (state == _Add.ask ? 0.6 : 1)),
      child: Container(
        height: 30,
        padding: const EdgeInsetsDirectional.fromSTEB(9, 0, 10, 0),
        decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(100)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: tone),
          const SizedBox(width: 5),
          Text(label, style: AppTheme.f(12, weight: FontWeight.w700, color: gc.text)),
          if (state == _Add.got) ...[
            const SizedBox(width: 5),
            Icon(PhosphorIconsBold.check, size: 11, color: gc.sage),
          ] else if (state == _Add.coming) ...[
            const SizedBox(width: 6),
            SizedBox(width: 10, height: 10, child: CircularProgressIndicator(strokeWidth: 1.6, color: gc.textTertiary)),
          ] else if (state == _Add.ask) ...[
            const SizedBox(width: 5),
            Icon(PhosphorIconsBold.question, size: 11, color: gc.textSecondary),
          ],
        ]),
      ),
    );
    if (onTap == null) return chip;
    return Semantics(
      button: true,
      expanded: open,
      child: Pressable(scale: 0.95, onTap: onTap, child: chip),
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
              size: 17, color: placeOf(metric).ink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(metric == null ? t.homeCardSteps : healthName(metric),
                  style: AppTheme.f(14.5, weight: FontWeight.w500, color: gc.text)),
              if (dataSourceName(name) case final from?) ...[
                const SizedBox(height: 2),
                Row(children: [
                  Icon(fromXiaomiAccount(name) ? PhosphorIconsFill.userCircle : PhosphorIconsFill.heartbeat,
                      size: 12, color: fromXiaomiAccount(name) ? gc.accent : gc.info),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(from,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textTertiary)),
                  ),
                ]),
              ],
            ]),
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
