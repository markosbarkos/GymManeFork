import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/desktop.dart';
import '../l10n/l10n.dart';
import '../services/food_library.dart';
import '../services/media_store.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/entrance.dart';
import '../widgets/file_thumb.dart';
import '../widgets/look_kit.dart';
import '../widgets/name_ticker.dart';
import '../widgets/photo_source_sheet.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/profile_facts.dart';
import '../widgets/ui_kit.dart';
import 'gym_pass_screen.dart';
import 'recap_screen.dart';
import 'settings_screen.dart';

const List<String> kProfileBadges = ['gold', 'blue', 'green'];

Color badgeColor(String id) => switch (id) {
      'blue' => const Color(0xFF4A9EEB),
      'green' => const Color(0xFF54B979),
      _ => const Color(0xFFE8B84B),
    };

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  bool _busy = false;
  double get _reach {
    final h = MediaQuery.sizeOf(context).height / 873;
    return (210 * h * h).clamp(110.0, 210.0);
  }
  final _scroll = ScrollController();
  final _pull = ValueNotifier<double>(0);
  late final AnimationController _back;
  double _from = 0;
  bool _armed = false;
  bool _opening = false;
  int _burst = 0;
  final _face = GlobalKey();
  Offset? _start;

  @override
  void initState() {
    super.initState();
    if (fit.nutritionBeta) FoodLibrary.load();
    _back = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))
      ..addListener(() => _pull.value = _from * (1 - Curves.easeOutCubic.transform(_back.value)));
  }

  @override
  void dispose() {
    _back.dispose();
    _scroll.dispose();
    _pull.dispose();
    super.dispose();
  }

  void _move(PointerMoveEvent e) {
    if (_opening || !_scroll.hasClients) return;
    final dy = e.delta.dy;
    final atTop = _scroll.position.pixels <= 0.5;
    if (_pull.value <= 0) {
      if (!atTop || dy <= 0) return;
      final box = _face.currentContext?.findRenderObject();
      if (box is RenderBox && box.hasSize) _start = box.localToGlobal(box.size.center(Offset.zero));
    }
    _back.stop();
    final drag = dy < 0 ? 0.8 : 0.66 * (1 - (_pull.value / (_reach * 1.45)).clamp(0.0, 0.88));
    _pull.value = (_pull.value + dy * drag).clamp(0.0, _reach * 1.3);
    if (_scroll.position.pixels != 0) _scroll.jumpTo(0);
    final armed = _pull.value >= _reach;
    if (armed != _armed) {
      _armed = armed;
      if (armed) {
        HapticFeedback.heavyImpact();
        _burst++;
      }
    }
  }

  Future<void> _release(PointerEvent _) async {
    if (_opening || _pull.value <= 0) return;
    if (_pull.value >= _reach) {
      _opening = true;
      await openRecap(context);
      _pull.value = 0;
      _armed = false;
      _opening = false;
      return;
    }
    _from = _pull.value;
    _armed = false;
    _back.forward(from: 0);
  }

  Future<void> _snapshot() async {
    if (_busy) return;
    final source = await pickPhotoSource(context);
    if (source == null || !mounted) return;
    setState(() => _busy = true);
    try {
      if (source == ImageSource.gallery) {
        final shots = await ImagePicker()
            .pickMultiImage(maxWidth: 1440, maxHeight: 1920, imageQuality: 88);
        for (final shot in shots) {
          await fit.addMoment(shot.path);
        }
        return;
      }
      final shot = await ImagePicker()
          .pickImage(source: source, maxWidth: 1440, maxHeight: 1920, imageQuality: 88);
      if (shot == null) return;
      await fit.addMoment(shot.path);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final top = MediaQuery.paddingOf(context).top;
    final wide = DesktopScope.of(context);
    final boxes = <Widget>[
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _card(gc),
        const SizedBox(height: 10),
        _numbers(gc),
      ]),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _heading(gc, t.snapshots,
            count: fit.momentCount > 0 ? '${fit.momentCount}' : null,
            onMore: fit.momentCount > 0 ? fit.goMoments : null),
        const SizedBox(height: 12),
        _photoCards(context, gc),
      ]),
      if (fit.passOn)
        _box(gc,
            title: t.gymPass,
            count: fit.gymPasses.length > 1 ? '${fit.gymPasses.length}' : null,
            onMore: fit.goGymPasses,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: fit.lastPass == null
                  ? GymPassEmpty(onTap: () => addGymPass(context))
                  : GymPassCarousel(key: ValueKey(fit.gymPasses.length)),
            )),
      _box(gc,
          title: t.historyTitle,
          count: fit.sessions.isEmpty ? null : '${fit.sessions.length}',
          onMore: fit.sessions.isEmpty ? null : fit.goHistory,
          child: _year(gc)),
    ];
    final scroll = RiseScope(
      id: 'profile',
      child: ListView(
        key: const PageStorageKey('settings'),
        controller: _scroll,
        physics: const ClampingScrollPhysics(),
        padding: wide ? EdgeInsets.fromLTRB(32, top + 30, 32, 48) : EdgeInsets.fromLTRB(12, top + 8, 12, 40),
        children: [
          Row(children: [
            TopKey(PhosphorIconsRegular.caretLeft, size: 22, label: t.back, onTap: fit.popRoute),
            Expanded(child: Center(child: _grabber(gc))),
            TopKey(PhosphorIconsBold.dotsThree, label: t.editProfile, onTap: () => showProfileSheet(context)),
          ]),
          const SizedBox(height: 10),
          if (wide)
            CardFlow(minColumn: 370, maxColumns: 2, gap: 22, children: riseAll(boxes))
          else
            for (final (i, box) in boxes.indexed) ...[
              if (i > 0) const SizedBox(height: 22),
              Rise(index: i, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 620), child: box))),
            ],
        ],
      ),
    );
    return Listener(
      onPointerMove: _move,
      onPointerUp: _release,
      onPointerCancel: _release,
      child: AnimatedBuilder(
        animation: _pull,
        child: scroll,
        builder: (context, child) {
          final pull = _pull.value;
          final p = (pull / _reach).clamp(0.0, 1.0);
          final size = MediaQuery.sizeOf(context);
          return Stack(children: [
            Positioned.fill(
              child: p <= 0
                  ? const SizedBox.shrink()
                  : IgnorePointer(
                      child: Opacity(
                        opacity: Curves.easeIn.transform(((p - 0.15) / 0.85).clamp(0.0, 1.0)),
                        child: Transform.scale(
                          scale: 1.3 - 0.3 * Curves.easeOutCubic.transform(p),
                          child: NameTicker(
                            text: fit.displayName,
                            color: gc.text.withValues(alpha: 0.07),
                            rows: 0,
                          ),
                        ),
                      ),
                    ),
            ),
            Positioned.fill(
              child: Transform.translate(
                offset: Offset(0, pull * 0.55),
                child: Opacity(opacity: (1 - p).clamp(0.0, 1.0), child: child),
              ),
            ),
            if (p > 0) _traveller(gc, size, top, pull, p),
          ]);
        },
      ),
    );
  }

  Widget _grabber(GymColors gc) => IgnorePointer(
        child: ValueListenableBuilder<double>(
          valueListenable: _pull,
          builder: (_, v, _) => CustomPaint(
            size: const Size(44, 18),
            painter: _GrabberPainter(Curves.easeOutCubic.transform((v / 64).clamp(0.0, 1.0)), gc.text),
          ),
        ),
      );

  Future<void> _rename() async {
    final name = await askText(context, title: titleCase(t.nameLabel), initial: fit.displayName);
    if (name != null) fit.updateProfile(name: name);
  }

  Widget _card(GymColors gc) {
    final p = fit.profile, banner = fit.profileBanner;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Place.train.card, borderRadius: BorderRadius.circular(42)),
      child: Stack(children: [
        if (banner != null)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 150,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Place.train.card.withValues(alpha: 0.1), Place.train.card],
                ),
              ),
              child: Image.memory(banner, fit: BoxFit.cover, gaplessPlayback: true),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Column(children: [
            Semantics(
              button: true,
              label: t.yourPicture,
              child: Pressable(
                scale: 0.97,
                onTap: () => showPictureSheet(context),
                child: Stack(clipBehavior: Clip.none, children: [
                  ValueListenableBuilder<double>(
                    valueListenable: _pull,
                    builder: (_, v, child) => Opacity(opacity: v > 0 ? 0 : 1, child: child),
                    child: ProfileAvatar(key: _face, size: _faceSize, hat: true),
                  ),
                  PositionedDirectional(
                    end: -2,
                    bottom: 0,
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: gc.text,
                        shape: BoxShape.circle,
                        border: Border.all(color: Place.train.card, width: 4),
                      ),
                      child: Icon(PhosphorIconsRegular.camera, size: 21, color: gc.bg),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            Semantics(
              button: true,
              label: '${titleCase(t.nameLabel)}, ${fit.displayName}',
              excludeSemantics: true,
              onTap: _rename,
              child: Pressable(
                scale: 0.97,
                onTap: _rename,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Flexible(
                    child: Text(fit.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(27, weight: FontWeight.w800, color: gc.text, height: 1.2)),
                  ),
                  if (p.badge.isNotEmpty) ...[
                    const SizedBox(width: 7),
                    Icon(PhosphorIconsFill.sealCheck,
                        size: 21, color: badgeColor(p.badge), textDirection: TextDirection.ltr),
                  ],
                  const SizedBox(width: 9),
                  Icon(PhosphorIconsRegular.pencilSimple, size: 20, color: gc.textSecondary),
                ]),
              ),
            ),
            if (p.handle.isNotEmpty)
              Text('@${fit.profileHandle}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(15, weight: FontWeight.w700, color: gc.textSecondary)),
            const SizedBox(height: 18),
            ProfileFacts(),
          ]),
        ),
      ]),
    );
  }

  static const _faceSize = 132.0;

  Widget _numbers(GymColors gc) {
    final (hours, hourUnit) = fit.trainedSpan;
    final (lifted, liftUnit) = fit.liftedSpan;
    return Semantics(
      button: true,
      child: Pressable(
        scale: 0.98,
        onTap: fit.goProgress,
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 16, 16),
          decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(32)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(PhosphorIconsRegular.chartLineUp, size: 21, color: gc.text),
              const SizedBox(width: 10),
              Expanded(child: Text(t.progressTitle, style: AppTheme.f(17, weight: FontWeight.w800, color: gc.text))),
              Icon(PhosphorIconsBold.caretRight, size: 14, color: gc.textTertiary),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: _yearStat(gc, '${fit.totalSessions}', '', t.statWorkouts)),
              Expanded(child: _yearStat(gc, hours, hourUnit, t.statTrained)),
              Expanded(child: _yearStat(gc, lifted, liftUnit, t.statLifted)),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _traveller(GymColors gc, Size size, double top, double pull, double p) {
    final big = _faceSize + (kRecapAvatar - _faceSize) * Curves.easeInOutSine.transform(p);
    final center = Offset(size.width / 2, recapAvatarY(size));
    final ring = math.min(size.width / 2 - kRecapAvatar / 2 - 14, 120.0);
    const startAngle = math.pi * 0.82;
    final entry = center + Offset(math.cos(startAngle), math.sin(startAngle)) * ring;
    final start = (_start ?? Offset(size.width / 2, top + 88 + _faceSize / 2)) + Offset(0, pull * 0.55);
    const split = 0.3;
    final Offset spot;
    if (p < split) {
      spot = Offset.lerp(start, entry, Curves.easeIn.transform(p / split))!;
    } else {
      final v = (p - split) / (1 - split);
      final angle = startAngle - 1.05 * math.pi * Curves.easeInOutSine.transform(v);
      final shrink = Curves.easeInCubic.transform(((v - 0.35) / 0.65).clamp(0.0, 1.0));
      spot = center + Offset(math.cos(angle), math.sin(angle)) * ring * (1 - shrink);
    }
    final at = spot - Offset(big / 2, big / 2);
    final armed = pull >= _reach;
    final pop = armed ? 1.06 : 1.0;
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(children: [
          if (armed)
            Positioned(
              left: center.dx - (kRecapAvatar + 200) / 2,
              top: center.dy - (kRecapAvatar + 200) / 2,
              child: StoryRings(key: ValueKey(_burst), size: kRecapAvatar, color: Colors.white),
            ),
          Positioned(
            left: at.dx,
            top: at.dy,
            child: AnimatedScale(
              scale: pop,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              child: ProfileAvatar(size: big, hat: true, hatGone: p / 0.4),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: center.dy + kRecapAvatar / 2 + 34,
            child: Opacity(
              opacity: ((p - 0.55) / 0.45).clamp(0.0, 1.0),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  armed ? t.recapRelease : t.recapPull(t.monthInline(fit.recapMonth.month)),
                  key: ValueKey(armed),
                  textAlign: TextAlign.center,
                  style: AppTheme.f(15, weight: FontWeight.w800, color: armed ? gc.text : gc.textSecondary),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _year(GymColors gc) {
    final months = fit.sessionsByMonth;
    final peak = months.fold(1, math.max);
    final thisMonth = todayDate().month;
    final best = fit.bestMonthThisYear;
    final lifted = fit.liftedSpanOf(fit.volumeThisYearKg);

    return SizedBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _yearStat(gc, '${fit.sessionsThisYear}', '', t.statWorkouts)),
              Expanded(child: _yearStat(gc, lifted.$1, lifted.$2, t.statLifted)),
              Expanded(
                child: _yearStat(gc, '${fit.monthsTrainedThisYear}', '/12', t.yearMonths),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 58,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var m = 1; m <= 12; m++) ...[
                  if (m > 1) const SizedBox(width: 5),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: months[m - 1] > 0 ? () => fit.goHistory(month: DateTime(DateTime.now().year, m)) : null,
                      child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: months[m - 1] / peak),
                      duration: Duration(milliseconds: 650 + m * 35),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => Container(
                        height: 6 + 52 * v,
                        decoration: BoxDecoration(
                          color: m == thisMonth
                              ? gc.ember
                              : (months[m - 1] > 0 ? gc.textTertiary : gc.bgRaised2),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              for (var m = 1; m <= 12; m++) ...[
                if (m > 1) const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    t.monthInitial(m),
                    textAlign: TextAlign.center,
                    style: AppTheme.f(9.5,
                        weight: FontWeight.w600,
                        color: m == thisMonth ? gc.text : gc.textTertiary),
                  ),
                ),
              ],
            ],
          ),
          if (best > 0) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Text('${t.yearBestMonth} · ',
                    style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textTertiary)),
                Text(t.monthName(best),
                    style: AppTheme.f(12, weight: FontWeight.w700, color: gc.textSecondary)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _yearStat(GymColors gc, String value, String unit, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Ltr(child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              RollIn(value, style: AppTheme.f(26, weight: FontWeight.w800, color: gc.text)),
              if (unit.isNotEmpty)
                Text(unit,
                    style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.textSecondary)),
            ],
          )),
        ),
        const SizedBox(height: 5),
        Text(label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.f(9.5,
                weight: FontWeight.w600, color: gc.textTertiary, letterSpacing: 0.9)),
      ],
    );
  }

  Widget _heading(GymColors gc, String title, {String? count, VoidCallback? onMore}) {
    final label = AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onMore,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 2),
        child: Row(
          children: [
            Flexible(flex: 20, child: Text(title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: label)),
            if (count != null) ...[
              const SizedBox(width: 8),
              Text(count, style: label.copyWith(color: gc.textSecondary)),
            ],
            const Spacer(),
            if (onMore != null) _seeAll(gc, onMore),
          ],
        ),
      ),
    );
  }

  Widget _seeAll(GymColors gc, VoidCallback onTap) => Pressable(
        onTap: onTap,
        scale: 0.94,
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(14)),
          child: Text(t.healthSeeAll, style: AppTheme.f(12, weight: FontWeight.w700, color: gc.text)),
        ),
      );

  Widget _box(GymColors gc, {required String title, String? count, VoidCallback? onMore, required Widget child}) {
    final dark = gc.bg.computeLuminance() < 0.5;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: gc.bgRaised,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: gc.text.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: dark
                    ? [Color.lerp(gc.bg, Colors.black, 0.5)!, Color.lerp(gc.bg, gc.bgRaised, 0.4)!]
                    : [gc.bgRaised2, gc.bg],
              ),
            ),
            child: child,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 4),
            child: Row(
              children: [
                Flexible(
                  flex: 20,
                  child: Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text)),
                ),
                if (count != null) ...[
                  const SizedBox(width: 7),
                  Text(count, style: AppTheme.f(14, weight: FontWeight.w700, color: gc.textTertiary)),
                ],
                const Spacer(),
                if (onMore != null) ...[const SizedBox(width: 8), _seeAll(gc, onMore)],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _turns = [-0.06, 0.045, -0.03, 0.055];

  Widget _photoCards(BuildContext context, GymColors gc) {
    return LayoutBuilder(builder: (context, outer) => _photoFan(gc, DesktopScope.of(context) && outer.maxWidth < 640));
  }

  Widget _photoFan(GymColors gc, bool big) {
    final shots = fit.momentsNewest.take(4).map((m) => m.file).toList();
    final w = big ? 168.0 : 104.0, h = big ? 222.0 : 136.0;
    return Semantics(
      button: true,
      label: shots.isEmpty ? t.addPhoto : t.photosCard,
      child: Pressable(
        onTap: shots.isEmpty ? _snapshot : fit.goMoments,
        scale: 0.97,
        child: SizedBox(
          height: h + 20,
          child: LayoutBuilder(builder: (context, box) {
            const n = 4;
            final step = math.min(w * 0.8, (box.maxWidth - w) / (n - 1));
            final pad = math.max(0.0, (box.maxWidth - w - step * (n - 1)) / 2);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < n; i++)
                  Positioned(
                    left: pad + i * step,
                    top: i.isOdd ? 12 : 6,
                    width: w,
                    height: h,
                    child: Transform.rotate(
                      angle: _turns[i],
                      child: i < shots.length ? _shot(gc, shots[i]) : _ghost(gc),
                    ),
                  ),
                if (shots.isEmpty)
                  Positioned.fill(
                    child: Center(
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: gc.text,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 18)],
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(PhosphorIconsRegular.camera, size: 16, color: gc.bg),
                          const SizedBox(width: 7),
                          Text(t.addPhoto, style: AppTheme.f(13, weight: FontWeight.w800, color: gc.bg)),
                        ]),
                      ),
                    ),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _frame(GymColors gc, Widget child) {
    final dark = gc.bg.computeLuminance() < 0.5;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: dark ? gc.bgRaised2 : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.4 : 0.12), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(16), child: child),
    );
  }

  Widget _shot(GymColors gc, String file) => _frame(
        gc,
        FileThumb(MediaStore.pathFor(file) ?? '',
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => ColoredBox(color: gc.bgRaised2)),
      );

  Widget _ghost(GymColors gc) => Opacity(
        opacity: 0.5,
        child: _frame(gc, ColoredBox(color: gc.bgRaised)),
      );
}

class _GrabberPainter extends CustomPainter {
  const _GrabberPainter(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final half = 16 - 4 * t;
    final lift = 5 * t;
    final path = Path()
      ..moveTo(size.width / 2 - half, mid - lift)
      ..lineTo(size.width / 2, mid + lift)
      ..lineTo(size.width / 2 + half, mid - lift);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: 0.22 + 0.4 * t),
    );
  }

  @override
  bool shouldRepaint(_GrabberPainter old) => old.t != t || old.color != color;
}
