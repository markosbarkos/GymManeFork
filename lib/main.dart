import 'dart:async';
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/gymmane_app.dart';
import 'services/alarm_store.dart';
import 'services/auto_backup.dart';
import 'services/band_job.dart';
import 'services/device_kind.dart';
import 'services/file_share.dart';
import 'services/live_recovery.dart';
import 'services/librepods_hrm.dart';
import 'services/live_workout.dart';
import 'services/local_store.dart';
import 'services/media_store.dart';
import 'services/notif_sound.dart';
import 'services/app_icon.dart';
import 'services/nfc_tags.dart';
import 'services/graphics_mode.dart';
import 'services/heart_rate.dart';
import 'services/rest_alarm.dart';
import 'services/screen_awake.dart';
import 'state/fit_state.dart';
import 'services/quick_tiles.dart';
import 'services/watch_phone.dart';
import 'wear/wear_app.dart';
import 'wear/wear_surfaces.dart';
import 'wear/wear_sync.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
    systemStatusBarContrastEnforced: false,
  ));

  final watchCheck = DeviceKind.isWatch();
  await Future.wait([
    Store.instance.init(),
    MediaStore.init(),
    AlarmStore.init(),
    RestAlarm.instance.init(),
  ]);
  GraphicsMode.load();
  AppIcon.load();
  final watch = await watchCheck;
  _onWatch = watch;
  fit.guided = !watch;
  fit.openStore();
  NfcTags.load();
  fit.syncPhotoReminder();
  fit.syncTrainReminder();
  fit.syncRecoveryNotice();

  fit.addListener(_sessionSideEffects);
  _sessionSideEffects();

  if (watch) {
    WearSurfaces.watch();
    unawaited(WearSync.instance.init());
    runApp(const WearApp());
    GraphicsMode.watchFirstFrame();
    return;
  }

  BandJob.listen();
  AutoBackup.instance.init();
  unawaited(WatchPhone.init());
  unawaited(QuickTiles.init());
  unawaited(NotifSound.dropOld(const ['measures'], const {}));
  unawaited(HeartStrap.init());
  LibrePodsHrm.init();
  runApp(const GymManeApp());

  GraphicsMode.watchFirstFrame();
  if (!fit.dataLost) unawaited(MediaStore.dropStray(wait: const Duration(seconds: 20)));
  unawaited(clearHanded(older: const Duration(days: 1), wait: const Duration(seconds: 20)));
}

@pragma('vm:entry-point')
Future<void> bandSync() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  await BandJob.run();
}

bool _onWatch = false;

void _sessionSideEffects() {
  if (!_onWatch) {
    LiveWorkout.sync();
    LiveRecovery.sync();
    unawaited(LibrePodsHrm.sync(fit.librePodsHrm && fit.isWorkoutRunning));
  }
  final live = fit.trackingWorkout;
  ScreenAwake.keepOn(fit.screenStaysOn);
  if (_onWatch) {
    ScreenAwake.ongoing(live ? (fit.session!.name ?? 'GymMane') : null);
    _syncHeart();
  } else {
    _syncStrap();
  }
}

void _syncHeart() {
  final heart = HeartRate.instance;
  final s = fit.session;
  heart.sync(
    owner: s,
    live: s != null && !s.complete && s.manual == false,
    allowed: fit.wearHeart,
    onDenied: () => fit.setWearHeart(false),
  );
  final stats = heart.stats;
  if (stats != null && s != null && s.complete) fit.fileHeart(stats);
}

void _syncStrap() {
  final heart = HeartRate.strap;
  final s = fit.session;
  heart.sync(
    owner: s ?? (fit.strapLook ? fit : null),
    live: s == null ? fit.strapLook : !s.complete && s.manual == false,
    allowed: fit.strapId.isNotEmpty,
    args: fit.strapId,
  );
  final stats = heart.stats;
  if (stats != null && s != null && s.complete) fit.fileHeart(stats, heard: heart.heard);
}
