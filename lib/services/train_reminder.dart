import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../l10n/l10n.dart';
import '../models/day_clock.dart';
import 'notif_sound.dart';

class TrainReminder {
  TrainReminder._();
  static final TrainReminder instance = TrainReminder._();

  static const _firstId = 1010;
  static const _againId = 1100;
  static const _slots = 14;
  static const _horizonDays = 28;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool enabled = true;
  Future<void> _queue = Future.value();

  Future<void> _serial(Future<void> Function() job) =>
      _queue = _queue.then((_) => job()).catchError((Object e) => debugPrint('Workout reminder: $e'));

  AndroidNotificationDetails _android(Duration lasts) => AndroidNotificationDetails(
        NotifSound.channelOf('train_reminder', SoundGroup.train),
        t.notifTrainChannel,
        channelDescription: t.notifTrainChannelWhy,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: NotifSound.plays(SoundGroup.train),
        sound: NotifSound.soundOf(SoundGroup.train),
        timeoutAfter: lasts.inMilliseconds,
      );

  DarwinNotificationDetails get _darwin => const DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
      );

  Future<void> cancel() => _serial(() async {
        if (!enabled || _planned == '') return;
        if (await _cancel()) _planned = '';
      });

  String? _planned;

  Future<bool> _cancel() async {
    if (!enabled) return false;
    _planned = null;
    var gone = true;
    for (var i = 0; i < _slots; i++) {
      try {
        await _plugin.cancel(id: _firstId + i);
        await _plugin.cancel(id: _againId + i);
      } catch (_) {
        gone = false;
      }
    }
    return gone;
  }

  Future<void> schedule({
    required int minuteOfDay,
    required bool Function(DateTime day) restOn,
    int? Function(DateTime day)? minuteOn,
    bool skipToday = false,
    int againMinutes = 0,
  }) =>
      _serial(() => _schedule((day) => minuteOn?.call(day) ?? minuteOfDay, skipToday, againMinutes, restOn));

  Future<void> _schedule(int Function(DateTime day) minuteOn, bool skipToday, int againMinutes,
      bool Function(DateTime day) restOn) async {
    if (!enabled) return;
    final mode = await reminderMode(_plugin);
    final now = DateTime.now();
    final today = todayDate();
    final plan = <({DateTime at, DateTime? again, DateTime over})>[];
    for (var i = skipToday ? 1 : 0; i < _horizonDays && plan.length < _slots; i++) {
      final key = DateTime(today.year, today.month, today.day + i);
      final minuteOfDay = minuteOn(key);
      final day = atClock(key, minuteOfDay ~/ 60, minuteOfDay % 60);
      final again = againMinutes > 0 && minuteOfDay + againMinutes < 24 * 60
          ? day.add(Duration(minutes: againMinutes))
          : null;
      if (!day.isAfter(now) && !(again?.isAfter(now) ?? false)) continue;
      if (restOn(key)) continue;
      plan.add((at: day, again: again, over: DateTime(key.year, key.month, key.day + 1, dayCutoffHour)));
    }
    final text = [
      mode.name,
      NotifSound.channelOf('train_reminder', SoundGroup.train),
      for (final p in plan) (p.at.isAfter(now) ? p.at.toUtc() : null, p.again?.toUtc()),
    ].join('|');
    if (text == _planned) return;
    await _cancel();
    for (final (slot, (:at, :again, :over)) in plan.indexed) {
      try {
        if (again != null && again.isAfter(now)) {
          await _plugin.zonedSchedule(
            id: _againId + slot,
            title: t.notifTrainTitle,
            body: t.notifTrainAgainBody,
            scheduledDate: atLocal(again),
            notificationDetails: NotificationDetails(android: _android(over.difference(again)), iOS: _darwin),
            androidScheduleMode: mode,
          );
        }
        if (!at.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id: _firstId + slot,
          title: t.notifTrainTitle,
          body: t.notifTrainBody,
          scheduledDate: atLocal(at),
          notificationDetails:
              NotificationDetails(android: _android((again ?? over).difference(at)), iOS: _darwin),
          androidScheduleMode: mode,
        );
      } catch (e) {
        debugPrint('Could not schedule the workout reminder: $e');
        return;
      }
    }
    _planned = text;
  }
}

Future<AndroidScheduleMode> reminderMode(FlutterLocalNotificationsPlugin plugin) async {
  try {
    final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (await android?.canScheduleExactNotifications() ?? false) return AndroidScheduleMode.exactAllowWhileIdle;
  } catch (_) {}
  return AndroidScheduleMode.inexactAllowWhileIdle;
}

tz.TZDateTime atLocal(DateTime wallClock) {
  final utc = wallClock.toUtc();
  return tz.TZDateTime.utc(utc.year, utc.month, utc.day, utc.hour, utc.minute, utc.second);
}
