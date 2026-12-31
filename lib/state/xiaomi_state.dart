part of 'fit_state.dart';

enum XiaomiSignIn { done, cancelled, offline, failed }

mixin XiaomiState on FitCore {
  final XiaomiHealth xiaomi = XiaomiHealth();
  bool xiaomiOn = false;
  bool xiaomiAgain = false;
  bool xiaomiBusy = false;
  XiaomiSync? _xiaomiSync;
  XiaomiEntry? _xiaomiEntry;
  Future<void>? _xiaomiRunning;
  Future<void>? _xiaomiStarting;
  Timer? _xiaomiSoon;
  DateTime? _xiaomiTried;
  String _xiaomiDevice = '';
  XiaomiTrouble? xiaomiProblem;
  int xiaomiArrived = 0;
  bool _xiaomiFresh = false;
  int _xiaomiTurn = 0;
  bool _xiaomiLooking = false;

  static const _rest = Duration(seconds: 45);
  static const _upload = Duration(seconds: 20);
  static const _soonAgain = Duration(minutes: 5);

  void loadXiaomi(Map<String, dynamic>? j) {
    xiaomi.load(j);
    if (_xiaomiSync case final sync?) _restartXiaomi(sync);
    final user = _xiaomiSync?.cloud.keys.userId;
    if (user != null) _ownXiaomi(user, other: xiaomi.owner.isNotEmpty && xiaomi.owner != XiaomiCloud.ownerOf(user));
    xiaomiOn = user != null || j?['on'] == true;
    if (user == null) xiaomiAgain = xiaomiOn && j?['again'] == true;
    final device = j?['device'];
    _xiaomiDevice = device is String && RegExp(r'^wb_[0-9a-f]{32}$').hasMatch(device) ? device : '';
  }

  void _restartXiaomi(XiaomiSync sync) {
    sync.stopped = true;
    _xiaomiSync = XiaomiSync(sync.cloud, xiaomi);
    _xiaomiRunning?.whenComplete(() => refreshXiaomi(force: true));
  }

  Map<String, dynamic>? get xiaomiJson {
    final held = xiaomi.toJson();
    if (!xiaomiOn && held.isEmpty && _xiaomiDevice.isEmpty) return null;
    return {
      if (xiaomiOn) 'on': true,
      if (xiaomiAgain) 'again': true,
      if (_xiaomiDevice.isNotEmpty) 'device': _xiaomiDevice,
      ...held,
    };
  }

  String _keptXiaomiDevice() {
    if (_xiaomiDevice.isEmpty) {
      _xiaomiDevice = XiaomiCloud.newDeviceId();
      _persist();
    }
    return _xiaomiDevice;
  }

  bool get xiaomiHeld => xiaomiOn || !xiaomi.isEmpty;

  void xiaomiJoined() {}

  void xiaomiLanded() => notifyListeners();

  void xiaomiSynced() {}

  Future<void> Function(XiaomiKeys keys) _keepXiaomi() {
    final turn = _xiaomiTurn;
    return (keys) async {
      if (turn == _xiaomiTurn) await XiaomiAccount.save(keys);
    };
  }

  Future<void> startXiaomi() => _xiaomiStarting ??= _startXiaomi().whenComplete(() => _xiaomiStarting = null);

  Future<void> _startXiaomi() async {
    if (!onAndroid) return;
    final turn = _xiaomiTurn;
    final held = await XiaomiAccount.load();
    if (_xiaomiSync != null || turn != _xiaomiTurn) return;
    final keys = held.keys;
    if (keys == null) {
      if (!held.read || !xiaomiOn || xiaomiAgain) return;
      xiaomiAgain = true;
      notifyListeners();
      return;
    }
    _ownXiaomi(keys.userId, other: xiaomi.owner.isNotEmpty && xiaomi.owner != XiaomiCloud.ownerOf(keys.userId));
    await _takeXiaomiInbox();
    if (_xiaomiSync != null || turn != _xiaomiTurn) return;
    _xiaomiSync = XiaomiSync(XiaomiCloud(keys, keep: _keepXiaomi()), xiaomi);
    if (!xiaomiOn) {
      xiaomiOn = true;
      xiaomiJoined();
      _persist();
    }
    await refreshXiaomi(force: true);
  }

  Future<void> _takeXiaomiInbox() async {
    final raw = await XiaomiInbox.read();
    if (raw == null) return;
    if (xiaomi.takeNewer(raw)) {
      xiaomiLanded();
      xiaomiSynced();
      _persist();
    }
    if (!readOnly) await XiaomiInbox.clear();
  }

  Future<void> leaveXiaomiInbox(DateTime? before) async {
    if (xiaomi.at != null && xiaomi.at != before) await XiaomiInbox.put(xiaomi.toJson(recent: true));
  }

  void _ownXiaomi(String userId, {required bool other}) {
    if (other) xiaomi.clear();
    xiaomi.owner = XiaomiCloud.ownerOf(userId);
  }

  Future<XiaomiSignIn> signInXiaomi(XiaomiPage page) async {
    final running = _xiaomiEntry;
    if (running != null && running.step != XiaomiStep.waiting) return XiaomiSignIn.cancelled;
    running?.stop();
    final before = _xiaomiSync?.cloud.keys;
    final entry = _xiaomiEntry = XiaomiEntry(
      page,
      device: before?.deviceId ?? _keptXiaomiDevice(),
      keep: _keepXiaomi(),
      onStep: notifyListeners,
    );
    notifyListeners();
    try {
      final cloud = await entry.run();
      if (cloud == null) return XiaomiSignIn.cancelled;
      if (entry.browsed && !_xiaomiInFront) unawaited(XiaomiAccount.front());
      await cloud.findRegion();
      if (!identical(entry, _xiaomiEntry)) return XiaomiSignIn.cancelled;
      _xiaomiSync?.stopped = true;
      await _xiaomiRunning?.catchError((Object _) {});
      final user = cloud.keys.userId;
      _ownXiaomi(user,
          other: xiaomi.owner.isNotEmpty
              ? xiaomi.owner != XiaomiCloud.ownerOf(user)
              : before != null && before.userId != user);
      _xiaomiSync = XiaomiSync(cloud, xiaomi);
      xiaomiOn = true;
      xiaomiAgain = false;
      xiaomiJoined();
      _persist();
      _xiaomiFresh = true;
      unawaited(refreshXiaomi(force: true));
      return XiaomiSignIn.done;
    } on XiaomiException catch (e) {
      return e.trouble == XiaomiTrouble.offline ? XiaomiSignIn.offline : XiaomiSignIn.failed;
    } catch (_) {
      return XiaomiSignIn.failed;
    } finally {
      if (identical(entry, _xiaomiEntry)) _xiaomiEntry = null;
      notifyListeners();
    }
  }

  XiaomiStep get xiaomiStep {
    if (_xiaomiEntry case final entry?) return entry.step;
    if (xiaomiBusy) return xiaomi.at == null ? XiaomiStep.firstSync : XiaomiStep.syncing;
    return XiaomiStep.idle;
  }

  bool get _xiaomiInFront => WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  Future<void> signOutXiaomi({bool clear = false}) async {
    _xiaomiTurn++;
    _xiaomiSync?.stopped = true;
    _xiaomiSync = null;
    _xiaomiEntry?.stop();
    _xiaomiEntry = null;
    _xiaomiSoon?.cancel();
    xiaomiOn = false;
    xiaomiAgain = false;
    xiaomiProblem = null;
    _xiaomiFresh = false;
    if (clear) xiaomi.clear();
    _persist();
    notifyListeners();
    await XiaomiAccount.forget();
    await XiaomiInbox.clear();
  }

  Future<void> refreshXiaomi({bool force = false}) {
    final sync = _xiaomiSync;
    if (sync == null && xiaomiOn && !xiaomiAgain && onAndroid) return startXiaomi();
    if (sync == null || xiaomiAgain) return Future.value();
    final tried = _xiaomiTried;
    if (!force && tried != null && DateTime.now().difference(tried).abs() < _rest) return Future.value();
    return _xiaomiRunning ??= _pullXiaomi(sync, force: force).whenComplete(() => _xiaomiRunning = null);
  }

  Future<List<VitalReading>?> xiaomiReadings(HealthMetric m, DateTime from, DateTime to) async {
    if (!xiaomiOn || XiaomiHealth.groupOf(m) == null) return const [];
    final sync = _xiaomiSync;
    if (sync == null || xiaomiAgain) return null;
    try {
      final got = await sync.readings(m, from, to);
      return identical(sync, _xiaomiSync) ? got : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> refreshXiaomiIfMoved() async {
    final sync = _xiaomiSync;
    if (sync == null || xiaomiAgain || _xiaomiRunning != null || _xiaomiLooking) return;
    _xiaomiLooking = true;
    try {
      if (!await sync.moved(DateTime.now())) return;
      await _xiaomiRunning?.catchError((Object _) {});
      if (identical(sync, _xiaomiSync)) await refreshXiaomi(force: true);
    } catch (_) {
      return;
    } finally {
      _xiaomiLooking = false;
    }
  }

  void refreshXiaomiSoon() {
    if (_xiaomiSync == null || xiaomiAgain || (_xiaomiSoon?.isActive ?? false)) return;
    final tried = _xiaomiTried;
    final left = tried == null ? Duration.zero : _soonAgain - DateTime.now().difference(tried).abs();
    _xiaomiSoon = Timer(left > _upload ? left : _upload, () => refreshXiaomi(force: true));
  }

  Future<void> _pullXiaomi(XiaomiSync sync, {bool force = false}) async {
    _xiaomiTried = DateTime.now();
    if (xiaomi.at == null || _xiaomiFresh) {
      xiaomiBusy = true;
      notifyListeners();
    }
    try {
      final fresh = await sync.pull(DateTime.now(), force: force, landed: () {
        if (identical(sync, _xiaomiSync)) xiaomiLanded();
      });
      if (identical(sync, _xiaomiSync)) {
        xiaomiProblem = null;
        if (fresh) _persist();
        xiaomiSynced();
      }
    } on XiaomiException catch (e) {
      if (identical(sync, _xiaomiSync)) xiaomiProblem = e.trouble;
      if (e.trouble == XiaomiTrouble.signIn && identical(sync, _xiaomiSync)) {
        xiaomiAgain = true;
        _persist();
      }
    } catch (e) {
      debugPrint('Xiaomi sync failed: ${e.runtimeType}');
      if (identical(sync, _xiaomiSync)) xiaomiProblem = XiaomiTrouble.failed;
    } finally {
      xiaomiBusy = false;
      if (_xiaomiFresh && identical(sync, _xiaomiSync)) {
        _xiaomiFresh = false;
        xiaomiArrived++;
      }
      notifyListeners();
    }
  }
}
