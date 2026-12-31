import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../models/guide.dart';
import '../models/live_session.dart';
import '../state/fit_state.dart';
import '../widgets/guide_kit.dart';
import '../widgets/ui_kit.dart';
import 'host.dart';
import 'live_channel.dart';

class LiveWorkout {
  LiveWorkout._();

  static const _channel = MethodChannel('gymmane/live_activity');
  static final _live = LiveChannel('gymmane/live');

  static bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static Future<void> sync() async {
    if (!_supported) return;
    if (onAndroid) await _live.listen(tapped, replayPending);
    await _live.run(_push);
  }

  static Future<void> _push() async {
    final s = fit.session, g = fit.guide, ex = fit.currentExercise;
    if (s == null || s.complete || s.manual || g == null || ex == null || g.set >= ex.sets.length) {
      await end();
      return;
    }
    final (:index, :total, :position) = where(s);
    final paused = fit.sessionPaused;
    final until = paused || g.counted || fit.guideOver ? null : g.endsAt;
    final at = until?.millisecondsSinceEpoch ?? 0;
    final weight = g.phase != Phase.rest && g.phase != Phase.turn && fit.takesWeight(ex.id);
    final title = guideTitle(g, ex);
    final detail = paused
        ? titleCase(t.paused)
        : [
            guideLine(g, ex, s.currentIndex),
            if (g.reps case final reps?) t.repCount(reps),
            if (weight) fit.weightLabelFor(ex.id, ex.sets[g.set].weight),
          ].join(' · ');
    final finished = [for (final e in s.exercises) e.sets.isNotEmpty && !e.sets.any((st) => st.open)];
    final key = [title, detail, index, total, at, paused, position, finished.join(), paused ? fit.sessionElapsed : 0].join('|');
    if (!_live.changed(key)) return;

    if (onIOS) {
      try {
        await _channel.invokeMethod<void>('update', {
          'exercise': title,
          'detail': detail,
          'index': index,
          'total': total,
          'restEnd': until == null ? null : at,
          'restLabel': '',
          'paused': paused,
        });
      } catch (e) {
        _live.forget();
        debugPrint('LiveWorkout unavailable: $e');
      }
      return;
    }
    await _live.update({
      'title': title,
      'detail': detail,
      'resting': until != null,
      'paused': paused,
      'restEnd': at,
      'awake': until != null,
      'tone': phaseTone(g.phase).toARGB32(),
      'startedAt': DateTime.now().millisecondsSinceEpoch - fit.sessionElapsed * 1000,
      'elapsed': fit.sessionElapsed,
      'index': index,
      'total': total,
      'segments': [for (final e in s.exercises) e.sets.length],
      'done': finished,
      'progress': position,
      'chip': paused ? '❚❚' : null,
      'channel': t.liveChannel,
      'channelWhy': t.liveChannelWhy,
      'actions': [
        if (paused)
          {'id': 'resume', 'label': '▶  ${t.liveResume}'}
        else ...[
          {'id': 'pause', 'label': '❚❚  ${t.livePause}'},
          {'id': 'skip', 'label': '${fit.guideByHand ? titleCase(t.continueBtn) : t.skip2}  ›'},
        ],
      ],
    });
  }

  @visibleForTesting
  static ({int index, int total, int position}) where(WorkoutSession s) {
    final many = s.exercises.length, at = s.currentIndex.clamp(0, many == 0 ? 0 : many - 1);
    var position = 0;
    for (var i = 0; i < at; i++) {
      position += s.exercises[i].sets.length;
    }
    if (many > 0) position += s.exercises[at].sets.where((st) => !st.open).length;
    final (:n, :of, :warm) = s.place;
    return (index: n > 0 ? n - 1 : 0, total: warm ? 0 : of, position: position);
  }

  @visibleForTesting
  static void replayPending(Map<String, dynamic> pending) {
    final s = fit.session;
    final ids = (pending['ids'] as List?)?.whereType<String>().toList() ?? const <String>[];
    if (s == null || s.complete || ids.isEmpty) return;
    final at = where(s);
    if (pending['index'] != at.index || pending['progress'] != at.position) return;
    for (final id in ids) {
      _act(id);
    }
  }

  static DateTime? _skippedAt;

  @visibleForTesting
  static void tapped(String id) {
    if (id == 'skip') {
      final now = DateTime.now(), last = _skippedAt;
      _skippedAt = now;
      if (last != null && now.difference(last).inMilliseconds.abs() < 350) return;
    }
    _act(id);
  }

  static void _act(String id) {
    final s = fit.session;
    if (s == null || s.complete) return;
    switch (id) {
      case 'pause' || 'closed':
        if (!fit.sessionPaused) fit.toggleSessionPause();
      case 'resume':
        if (fit.sessionPaused) fit.toggleSessionPause();
      case 'skip':
        fit.guideSkip();
      case 'restEnd':
        fit.syncGuide();
    }
  }

  static Future<void> end() async {
    if (!_supported) return;
    if (!onIOS) return _live.end();
    _live.forget();
    try {
      await _channel.invokeMethod<void>('end');
    } catch (e) {
      debugPrint('LiveWorkout.end failed: $e');
    }
  }
}
