import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class HeartRate {
  HeartRate._(String name) : _channel = MethodChannel(name) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'bpm' && (_running || _starting)) add((call.arguments as num).toInt());
      if (call.method == 'lost') bpm.value = null;
    });
  }

  static final HeartRate instance = HeartRate._('gymmane/heart');
  static final HeartRate strap = HeartRate._('gymmane/strap');

  final MethodChannel _channel;

  final ValueNotifier<int?> bpm = ValueNotifier(null);
  final List<int> _samples = [];
  static const _together = Duration(seconds: 15);
  DateTime? _heardAt;
  Duration heard = Duration.zero;
  Object? _owner;
  bool _running = false;
  bool _starting = false;
  bool _wanted = false;
  Future<void> Function()? _after;
  Object? _deniedFor;

  @visibleForTesting
  void add(int value, {DateTime? at}) {
    if (value < 30 || value > 240) return;
    bpm.value = value;
    if (_owner == null) return;
    _samples.add(value);
    final now = at ?? DateTime.now(), before = _heardAt;
    _heardAt = now;
    if (before == null) return;
    final gap = now.difference(before);
    if (gap > Duration.zero && gap <= _together) heard += gap;
  }

  void _forget() {
    _samples.clear();
    _heardAt = null;
    heard = Duration.zero;
  }

  ({int avg, int max})? get stats {
    if (_samples.length < 3) return null;
    final sum = _samples.fold<int>(0, (a, b) => a + b);
    return (avg: (sum / _samples.length).round(), max: _samples.reduce((a, b) => a > b ? a : b));
  }

  @visibleForTesting
  void reset() {
    _forget();
    _owner = null;
    _running = false;
    _starting = false;
    _wanted = false;
    _after = null;
    _deniedFor = null;
    bpm.value = null;
  }

  Future<void> sync(
      {required Object? owner, required bool live, required bool allowed, Object? args, VoidCallback? onDenied}) async {
    if (!identical(owner, _owner)) {
      if (owner != null) _forget();
      _owner = owner;
    }
    _wanted = live && allowed;
    if (!_wanted) {
      _after = null;
      await _stop();
      return;
    }
    if (_running || identical(owner, _deniedFor)) return;
    if (_starting) {
      _after = () => sync(owner: owner, live: live, allowed: allowed, args: args, onDenied: onDenied);
      return;
    }
    _starting = true;
    await _start(owner, args, onDenied);
    _starting = false;
    final after = _after;
    _after = null;
    if (after != null && _wanted && !_running) await after();
  }

  Future<void> _start(Object? owner, Object? args, VoidCallback? onDenied) async {
    try {
      if (await _channel.invokeMethod<bool>('available') != true) return;
      if (await _channel.invokeMethod<bool>('granted') != true) {
        if (await _channel.invokeMethod<bool>('permission') != true) {
          _deniedFor = owner;
          onDenied?.call();
          return;
        }
      }
      if (!identical(owner, _owner) || !_wanted) return;
      _running = await _channel.invokeMethod<bool>('start', args) == true;
      if (!_wanted) await _stop();
    } catch (e) {
      debugPrint('HeartRate unavailable: $e');
    }
  }

  Future<void> _stop() async {
    bpm.value = null;
    if (!_running) return;
    _running = false;
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (e) {
      debugPrint('HeartRate unavailable: $e');
    }
  }
}

class HeartStrap {
  HeartStrap._();

  static const _channel = MethodChannel('gymmane/strap');
  static bool _can = false;

  static bool get available => _can;

  static Future<void> init() async {
    try {
      _can = await _channel.invokeMethod<bool>('canPair') == true;
    } catch (_) {
      _can = false;
    }
  }

  static Future<bool> ready() async {
    try {
      return await _channel.invokeMethod<bool>('available') == true;
    } catch (_) {
      return false;
    }
  }

  static Future<({String id, String name})?> pair() async {
    try {
      if (await _channel.invokeMethod<bool>('permission') != true) return null;
      final r = await _channel.invokeMapMethod<String, dynamic>('pair');
      final id = r?['id'] as String?;
      if (id == null || id.isEmpty) return null;
      return (id: id, name: (r?['name'] as String?) ?? '');
    } catch (e) {
      debugPrint('HeartStrap unavailable: $e');
      return null;
    }
  }

  static Future<void> forget(String id) async {
    try {
      await _channel.invokeMethod<void>('forget', id);
    } catch (e) {
      debugPrint('HeartStrap unavailable: $e');
    }
  }
}
