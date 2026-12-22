import 'dart:async';

import 'xiaomi_cloud.dart';

enum XiaomiStep { idle, opening, waiting, finishing, firstSync, syncing }

sealed class XiaomiPageEvent {
  const XiaomiPageEvent();
}

class XiaomiSigned extends XiaomiPageEvent {
  const XiaomiSigned({required this.user, required this.pass, this.cUser = '', this.device = ''});

  final String user;
  final String pass;
  final String cUser;
  final String device;
}

class XiaomiClosed extends XiaomiPageEvent {
  const XiaomiClosed();
}

class XiaomiOutside extends XiaomiPageEvent {
  const XiaomiOutside();
}

class XiaomiPageFailed extends XiaomiPageEvent {
  const XiaomiPageFailed({this.offline = false});

  final bool offline;
}

abstract interface class XiaomiPage {
  Stream<XiaomiPageEvent> get events;

  Future<bool> open(Uri address);

  Future<bool> browse(Uri address);

  Future<void> turn(Uri address);

  Future<void> cover(bool on);

  Future<void> close();
}

class XiaomiEntry {
  XiaomiEntry(
    this.page, {
    required this.device,
    required this.keep,
    this.onStep,
    this.send,
    DateTime Function()? now,
    this.pause = const Duration(seconds: 1),
    this.lead = const Duration(milliseconds: 400),
    this.patience = const Duration(seconds: 20),
  }) : _now = now ?? DateTime.now;

  final XiaomiPage page;
  final String device;
  final Future<void> Function(XiaomiKeys keys) keep;
  final void Function()? onStep;
  final XiaomiSend? send;
  final DateTime Function() _now;
  final Duration pause;
  final Duration lead;
  final Duration patience;

  static const _patient = 6;
  static const _longest = Duration(minutes: 30);

  final _done = Completer<XiaomiCloud?>();
  XiaomiStep _step = XiaomiStep.opening;
  Uri? _address;
  Future<bool>? _browser;
  bool _window = false;
  bool _browsed = false;
  bool _tried = false;
  bool _trying = false;
  bool _lost = false;

  XiaomiStep get step => _step;

  bool get over => _done.isCompleted;

  bool get browsed => _browsed;

  void stop() => _end(null);

  Future<XiaomiCloud?> run() async {
    _done.future.ignore();
    final heard = page.events.listen(_hear);
    try {
      unawaited(_doors());
      final cloud = await _done.future;
      if (cloud != null) await keep(cloud.keys);
      return cloud;
    } finally {
      await heard.cancel();
      await page.close();
    }
  }

  Future<void> _keep(XiaomiKeys keys) async {
    if (over) await keep(keys);
  }

  void _go(XiaomiStep next) {
    if (over || _step == next) return;
    _step = next;
    onStep?.call();
  }

  void _end(XiaomiCloud? cloud) {
    if (over) return;
    if (cloud != null) _go(XiaomiStep.finishing);
    _done.complete(cloud);
  }

  void _fail(XiaomiTrouble trouble) {
    if (!over) _done.completeError(XiaomiException(trouble));
  }

  Future<void> get _over => _done.future.then<void>((_) {}, onError: (Object _) {});

  Future<void> _doors() async {
    final began = _now();
    var bad = 0;
    while (!over) {
      XiaomiTrouble trouble;
      try {
        final door = await XiaomiCloud.door(device, send: send, now: _now());
        if (over) return;
        final (wait, live, why) = _listen(door);
        if (!await live) throw XiaomiException(why() ?? XiaomiTrouble.offline);
        if (!await _show(door.page)) return;
        await Future.any([wait, _over]);
        if (over) return;
        if (!_now().isBefore(door.until)) {
          if (!_window || _now().difference(began) > _longest) return _end(null);
          bad = 0;
          continue;
        }
        trouble = why() ?? XiaomiTrouble.failed;
      } on XiaomiException catch (e) {
        trouble = e.trouble;
      } catch (_) {
        trouble = XiaomiTrouble.failed;
      }
      if (!_window || ++bad > _patient) return _fail(trouble);
      await Future.any([Future<void>.delayed(pause * 5), _over]);
    }
  }

  (Future<void>, Future<bool>, XiaomiTrouble? Function()) _listen(XiaomiDoor door) {
    final sent = Completer<bool>();
    XiaomiTrouble? trouble;
    void tell(bool live) {
      if (!sent.isCompleted) sent.complete(live);
    }

    final wait = XiaomiCloud.through(
      door,
      keep: _keep,
      waiting: () => !over,
      sent: () => tell(true),
      answered: () {
        _go(XiaomiStep.finishing);
        unawaited(page.cover(true));
      },
      send: send,
      now: _now,
      pause: pause,
    ).then<void>((cloud) {
      if (cloud != null) _end(cloud);
    }, onError: (Object e) {
      trouble = e is XiaomiException ? e.trouble : XiaomiTrouble.failed;
      if (_step == XiaomiStep.finishing && !_trying) _lost = true;
    }).whenComplete(() => tell(false));
    return (wait, sent.future.timeout(patience, onTimeout: () => false), () => trouble);
  }

  Future<bool> _show(Uri address) async {
    final first = _address == null;
    _address = address;
    if (first) {
      await Future<void>.delayed(lead);
      if (over) return false;
      _window = true;
      if (!await page.open(address)) _window = false;
      if (!_window && !await _browse()) return false;
      if (_step == XiaomiStep.opening) _go(XiaomiStep.waiting);
    } else if (_window) {
      await page.turn(address);
      if (_lost) await _uncover();
    }
    return !over;
  }

  Future<void> _uncover() async {
    _lost = false;
    if (over) return;
    _go(XiaomiStep.waiting);
    await page.cover(false);
  }

  Future<bool> _browse() => _browser ??= _browsing();

  Future<bool> _browsing() async {
    final address = _address;
    if (over || address == null) return false;
    _browsed = await page.browse(address);
    if (over) return false;
    _browsed ? _go(XiaomiStep.waiting) : _fail(XiaomiTrouble.failed);
    return _browsed;
  }

  void _hear(XiaomiPageEvent event) {
    if (over) return;
    switch (event) {
      case XiaomiSigned():
        unawaited(_try(XiaomiKeys(
          userId: event.user,
          passToken: event.pass,
          cUserId: event.cUser,
          deviceId: event.device.isEmpty ? device : event.device,
        )));
      case XiaomiClosed():
        _window = false;
        _end(null);
      case XiaomiPageFailed(offline: true):
        _window = false;
        _fail(XiaomiTrouble.offline);
      case XiaomiOutside() || XiaomiPageFailed():
        _window = false;
        unawaited(_browse());
    }
  }

  Future<void> _try(XiaomiKeys keys) async {
    if (_tried) return;
    _tried = _trying = true;
    _go(XiaomiStep.finishing);
    await page.cover(true);
    final joining = XiaomiCloud.joined(keys, keep: _keep, waiting: () => !over, send: send, now: _now);
    unawaited(joining.then((cloud) {
      if (cloud != null) _end(cloud);
    }));
    await Future.any([joining, Future<void>.delayed(patience)]);
    _trying = false;
    await _uncover();
  }
}
