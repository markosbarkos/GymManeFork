import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/workout.dart';
import 'server/server_link.dart';

class Store {
  Store._();
  static final Store instance = Store._();

  static const _key = 'gymmane_v1';
  SharedPreferences? _prefs;
  final ValueNotifier<bool> troubled = ValueNotifier(false);

  Future<void> init() async {
    final person = ServerLink.person;
    if (_prefs == null && person != null) SharedPreferences.setPrefix('flutter.$person.');
    if (_prefs == null) {
      _prefs = await SharedPreferences.getInstance();
      _saved = _sent = _prefs?.getString(_key) ?? '';
    }
    if (kIsWeb) await ServerLink.instance.connect();
  }

  Map<String, dynamic> load() {
    final link = ServerLink.instance;
    var raw = link.available ? link.remoteText : null;
    if (raw == null) {
      raw = _prefs?.getString(_key);
      if (link.available && raw != null && raw.isNotEmpty) link.push(raw);
    }
    return decodeState(raw);
  }

  static Map<String, dynamic> decodeState(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }

  bool get unreadable {
    final raw = _prefs?.getString(_key) ?? '';
    return !ServerLink.instance.available && raw.isNotEmpty && raw != '{}' && decodeState(raw).isEmpty;
  }

  String? get aside => _prefs?.getString('${_key}_aside');

  void setAside() {
    final raw = _prefs?.getString(_key) ?? '';
    if (raw.isNotEmpty) _prefs?.setString('${_key}_aside', raw);
  }

  Future<void> dropAside() async {
    if (aside != null) await _prefs?.remove('${_key}_aside');
  }

  String? note(String key) => _prefs?.getString('gm_$key');

  Future<void> setNote(String key, String value) async {
    try {
      if (await _prefs?.setString('gm_$key', value) == false) troubled.value = true;
    } catch (e) {
      debugPrint('Store.setNote failed: ${e.runtimeType}');
      troubled.value = true;
    }
  }

  String _saved = '';
  String _sent = '';
  final Map<String, Future<void> Function()> _leaving = {};
  Future<void>? _sweeping;
  int _readers = 0;

  @visibleForTesting
  int get leaving => _leaving.length;

  Future<T> keepFiles<T>(Future<T> Function() work) async {
    _readers++;
    try {
      return await work();
    } finally {
      _readers--;
      await _sweep();
    }
  }

  Future<void> release(String file, Future<void> Function() delete) {
    _leaving[file] = delete;
    return _sweeping ??= Future.microtask(_sweep).whenComplete(() => _sweeping = null);
  }

  Future<void> _sweep() async {
    if (_leaving.isEmpty || _readers > 0) return;
    await Future.wait([for (final file in unnamed({..._leaving.keys})) _leaving.remove(file)!()]);
  }

  String get saved => _saved;

  Set<String> unnamed(Set<String> files, {String also = ''}) => files
      .difference(_namedIn(_saved, files))
      .difference(_namedIn(also, files))
      .difference(identical(_saved, _sent) ? const {} : _namedIn(_sent, files))
      .difference(_namedIn(aside ?? '', files));

  static Set<String> _namedIn(String text, Set<String> files) {
    final lengths = {for (final f in files) f.length};
    final out = <String>{};
    var at = text.indexOf('"');
    while (at >= 0) {
      final next = text.indexOf('"', at + 1);
      if (next < 0) break;
      if (lengths.contains(next - at - 1)) {
        final name = text.substring(at + 1, next);
        if (files.contains(name)) out.add(name);
      }
      at = next;
    }
    return out;
  }

  Future<bool> save(Map<String, dynamic> data, {Map<String, String> raw = const {}, bool onlyNew = false}) async {
    try {
      final waiting = {..._leaving.keys};
      var text = encode(data);
      for (final e in raw.entries) {
        text = text.replaceFirst(jsonEncode(rawMark(e.key)), e.value);
      }
      final link = ServerLink.instance;
      if (link.available) {
        link.push(text);
        return true;
      }
      final kept = onlyNew && identical(_saved, _sent) && !troubled.value && text == _saved;
      _sent = text;
      final saved = kept || (await _prefs?.setString(_key, text) ?? false);
      troubled.value = !saved;
      if (saved) {
        _saved = text;
        unawaited(_sweep());
        if (_readers == 0 && identical(_saved, _sent)) waiting.forEach(_leaving.remove);
      }
      return saved;
    } catch (e) {
      debugPrint('Store.save failed: ${e.runtimeType}');
      troubled.value = true;
      return false;
    }
  }

  static String rawMark(String tag) => '\u0000$tag\u0000';

  static String encode(Object? data) {
    try {
      return jsonEncode(data);
    } on JsonUnsupportedObjectError {
      return jsonEncode(finite(data));
    }
  }

  static Object? finite(Object? v) => switch (v) {
        double d when !d.isFinite => 0.0,
        Map m => {for (final e in m.entries) '${e.key}': finite(e.value)},
        List l => [for (final x in l) finite(x)],
        _ => v,
      };

  String exportJson(Map<String, dynamic> data) =>
      const JsonEncoder.withIndent('  ').convert(finite(data));

  String exportCsv(List<LoggedSession> sessions) {
    final rows = StringBuffer(
        'date,exercise,muscle,set,reps,weight_kg,volume_kg,est_1rm_kg,distance_km,duration_s,set_type,rpe,rir,note\n');
    final ordered = [...sessions]..sort((a, b) => a.date.compareTo(b.date));
    for (final s in ordered) {
      final day = s.dayKey.toIso8601String().split('T').first;
      for (final e in s.exercises) {
        for (var i = 0; i < e.sets.length; i++) {
          final st = e.sets[i];
          rows.writeln([
            day,
            _csv(e.name),
            e.primary,
            i + 1,
            st.reps,
            _num(st.weight),
            _num(st.volume),
            _num(st.oneRm),
            st.km == null ? '' : _num(st.km!),
            st.sec ?? '',
            st.kind.name,
            st.rpe == null ? '' : _num(st.rpe!),
            st.rir == null ? '' : _num(st.rir!),
            _csv(st.note),
          ].join(','));
        }
      }
    }
    return rows.toString();
  }

  static String _csv(String v) =>
      v.contains(RegExp('[",\n]')) ? '"${v.replaceAll('"', '""')}"' : v;

  static String _num(double v) => v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

  Map<String, dynamic>? tryParse(String raw) {
    try {
      final decoded = jsonDecode(raw.trim());
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}
