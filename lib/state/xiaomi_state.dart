part of 'fit_state.dart';

enum XiaomiSignIn { done, cancelled, offline, failed }

enum XiaomiStep { idle, opening, waiting, finishing, firstSync, syncing }

mixin XiaomiState on FitCore {
  final XiaomiHealth xiaomi = XiaomiHealth();
  bool xiaomiOn = false;
  bool xiaomiAgain = false;
  bool xiaomiBusy = false;
  XiaomiSync? _xiaomiSync;
  XiaomiDoor? _xiaomiDoor;
  bool _xiaomiOpening = false;
  Object? _xiaomiAttempt;
  Future<void>? _xiaomiRunning;
  DateTime? _xiaomiTried;
  String _xiaomiDevice = '';
  bool _xiaomiFinishing = false;
  XiaomiTrouble? xiaomiProblem;
  int xiaomiArrived = 0;
  bool _xiaomiFresh = false;

  static const _rest = Duration(seconds: 45);
  static const _waitStarts = Duration(seconds: 20);
  static const _pageAfter = Duration(milliseconds: 400);

  void loadXiaomi(Map<String, dynamic>? j) {
    xiaomi.load(j);
    xiaomiOn = _xiaomiSync != null || j?['on'] == true;
    xiaomiAgain = xiaomiOn && j?['again'] == true;
    final device = j?['device'];
    _xiaomiDevice = device is String && RegExp(r'^wb_[0-9a-f]{32}$').hasMatch(device) ? device : '';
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

  void xiaomiJoined() {}

  void xiaomiLanded() => notifyListeners();

  Future<void> startXiaomi() async {
    if (!onAndroid) return;
    final keys = await XiaomiAccount.load();
    if (keys != null) {
      _ownXiaomi(keys.userId, other: xiaomi.owner.isNotEmpty && xiaomi.owner != XiaomiCloud.ownerOf(keys.userId));
      _xiaomiSync = XiaomiSync(XiaomiCloud(keys, keep: XiaomiAccount.save), xiaomi);
      if (!xiaomiOn) {
        xiaomiOn = true;
        xiaomiJoined();
        _persist();
      }
      await refreshXiaomi(force: true);
    } else if (xiaomiOn && !xiaomiAgain) {
      xiaomiAgain = true;
      notifyListeners();
    }
  }

  void _ownXiaomi(String userId, {required bool other}) {
    if (other) xiaomi.clear();
    xiaomi.owner = XiaomiCloud.ownerOf(userId);
  }

  Future<XiaomiSignIn> signInXiaomi(Future<bool> Function(Uri page) open) async {
    if (_xiaomiOpening) return XiaomiSignIn.cancelled;
    _xiaomiDoor = null;
    final attempt = _xiaomiAttempt = Object();
    final before = _xiaomiSync?.cloud.keys;
    XiaomiDoor? door;
    _xiaomiOpening = xiaomiBusy = true;
    notifyListeners();
    try {
      final d = door = _xiaomiDoor = await XiaomiCloud.door(before?.deviceId ?? _keptXiaomiDevice());
      final sent = Completer<bool>();
      void mark(bool live) {
        if (!sent.isCompleted) sent.complete(live);
      }

      final wait = XiaomiCloud.through(d,
          keep: XiaomiAccount.save, waiting: () => identical(d, _xiaomiDoor), sent: () => mark(true));
      unawaited(wait.then<void>((_) {}, onError: (Object _) {}).whenComplete(() => mark(false)));
      if (!await sent.future.timeout(_waitStarts, onTimeout: () => false)) {
        if (identical(d, _xiaomiDoor)) _xiaomiDoor = null;
        return await wait == null ? XiaomiSignIn.offline : XiaomiSignIn.failed;
      }
      await Future<void>.delayed(_pageAfter);
      final opened = await open(d.page);
      _xiaomiOpening = false;
      if (!opened) {
        if (identical(d, _xiaomiDoor)) _xiaomiDoor = null;
        await wait.then<void>((_) {}, onError: (Object _) {});
        return XiaomiSignIn.failed;
      }
      final cloud = await wait;
      if (cloud == null) return XiaomiSignIn.cancelled;
      _xiaomiDoor = null;
      _xiaomiFinishing = true;
      notifyListeners();
      if (!_xiaomiInFront) unawaited(XiaomiAccount.front());
      await cloud.findRegion();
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
      if (identical(attempt, _xiaomiAttempt)) {
        _xiaomiOpening = false;
        _xiaomiFinishing = false;
        if (identical(door, _xiaomiDoor)) _xiaomiDoor = null;
        if (_xiaomiRunning == null && _xiaomiDoor == null) xiaomiBusy = false;
      }
      notifyListeners();
    }
  }

  bool get xiaomiSigning => _xiaomiOpening || _xiaomiDoor != null;

  bool get xiaomiWaiting => !_xiaomiOpening && _xiaomiDoor != null;

  XiaomiStep get xiaomiStep {
    if (_xiaomiOpening) return XiaomiStep.opening;
    if (_xiaomiDoor != null) return XiaomiStep.waiting;
    if (_xiaomiFinishing) return XiaomiStep.finishing;
    if (xiaomiBusy) return xiaomi.at == null ? XiaomiStep.firstSync : XiaomiStep.syncing;
    return XiaomiStep.idle;
  }

  bool get _xiaomiInFront => WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  Future<void> signOutXiaomi() async {
    _xiaomiSync?.stopped = true;
    _xiaomiSync = null;
    _xiaomiDoor = null;
    xiaomiOn = false;
    xiaomiAgain = false;
    xiaomiProblem = null;
    _xiaomiFresh = false;
    xiaomi.clear();
    _persist();
    notifyListeners();
    await XiaomiAccount.forget();
  }

  Future<void> refreshXiaomi({bool force = false}) {
    final sync = _xiaomiSync;
    if (sync == null || xiaomiAgain) return Future.value();
    final tried = _xiaomiTried;
    if (!force && tried != null && DateTime.now().difference(tried) < _rest) return Future.value();
    return _xiaomiRunning ??= _pullXiaomi(sync, force: force).whenComplete(() => _xiaomiRunning = null);
  }

  Future<void> _pullXiaomi(XiaomiSync sync, {bool force = false}) async {
    _xiaomiTried = DateTime.now();
    if (xiaomi.at == null) {
      xiaomiBusy = true;
      notifyListeners();
    }
    try {
      final fresh = await sync.pull(DateTime.now(), force: force, landed: () {
        if (identical(sync, _xiaomiSync)) xiaomiLanded();
      });
      if (identical(sync, _xiaomiSync)) xiaomiProblem = null;
      if (fresh && identical(sync, _xiaomiSync)) _persist();
    } on XiaomiException catch (e) {
      if (identical(sync, _xiaomiSync)) xiaomiProblem = e.trouble;
      if (e.trouble == XiaomiTrouble.signIn && identical(sync, _xiaomiSync)) {
        xiaomiAgain = true;
        _persist();
      }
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
