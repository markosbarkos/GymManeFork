import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

enum XiaomiTrouble { offline, signIn, busy, failed }

class XiaomiException implements Exception {
  const XiaomiException(this.trouble);

  final XiaomiTrouble trouble;

  @override
  String toString() => 'XiaomiException(${trouble.name})';
}

class _Expired implements Exception {
  const _Expired();
}

class XiaomiKeys {
  const XiaomiKeys({
    required this.userId,
    required this.passToken,
    required this.deviceId,
    this.cUserId = '',
    this.ssecurity = '',
    this.serviceToken = '',
    this.region = '',
    this.renewed = 0,
  });

  final String userId;
  final String passToken;
  final String deviceId;
  final String cUserId;
  final String ssecurity;
  final String serviceToken;
  final String region;
  final int renewed;

  bool get open => ssecurity.isNotEmpty && serviceToken.isNotEmpty;

  XiaomiKeys copyWith({
    String? userId,
    String? passToken,
    String? cUserId,
    String? ssecurity,
    String? serviceToken,
    String? region,
    int? renewed,
  }) =>
      XiaomiKeys(
        userId: userId ?? this.userId,
        passToken: passToken ?? this.passToken,
        deviceId: deviceId,
        cUserId: cUserId ?? this.cUserId,
        ssecurity: ssecurity ?? this.ssecurity,
        serviceToken: serviceToken ?? this.serviceToken,
        region: region ?? this.region,
        renewed: renewed ?? this.renewed,
      );

  Map<String, dynamic> toJson() => {
        'user': userId,
        'pass': passToken,
        'device': deviceId,
        if (cUserId.isNotEmpty) 'cUser': cUserId,
        if (ssecurity.isNotEmpty) 'secret': ssecurity,
        if (serviceToken.isNotEmpty) 'service': serviceToken,
        if (region.isNotEmpty) 'region': region,
        if (renewed > 0) 'renewed': renewed,
      };

  static XiaomiKeys? fromJson(Object? raw) {
    if (raw is! Map) return null;
    String of(String k) => raw[k] is String ? raw[k] as String : '';
    if (of('user').isEmpty || of('device').isEmpty) return null;
    if (of('pass').isEmpty && (of('secret').isEmpty || of('service').isEmpty)) return null;
    return XiaomiKeys(
      userId: of('user'),
      passToken: of('pass'),
      deviceId: of('device'),
      cUserId: of('cUser'),
      ssecurity: of('secret'),
      serviceToken: of('service'),
      region: of('region'),
      renewed: raw['renewed'] is num ? (raw['renewed'] as num).toInt() : 0,
    );
  }

  @override
  String toString() => 'XiaomiKeys';
}

typedef XiaomiDoor = ({Uri page, Uri wait, DateTime until, String device});

typedef XiaomiReply = ({int status, Map<String, List<String>> headers, String body});

typedef XiaomiSend = Future<XiaomiReply> Function(String method, Uri url, Map<String, String> headers, [String? form]);

class XiaomiSeal {
  const XiaomiSeal._(this.nonce, this.form);

  final String nonce;
  final Map<String, String> form;

  static String newNonce(DateTime now, math.Random random) {
    final minutes = now.millisecondsSinceEpoch ~/ 60000;
    return base64.encode([
      for (var i = 0; i < 8; i++) random.nextInt(256),
      for (var shift = 24; shift >= 0; shift -= 8) (minutes >> shift) & 0xff,
    ]);
  }

  static String signedNonce(String ssecurity, String nonce) =>
      base64.encode(sha256.convert([...base64.decode(ssecurity), ...base64.decode(nonce)]).bytes);

  static Uint8List rc4(String key, List<int> data) {
    final k = base64.decode(key);
    final s = [for (var i = 0; i < 256; i++) i];
    var j = 0;
    for (var i = 0; i < 256; i++) {
      j = (j + s[i] + k[i % k.length]) & 0xff;
      final held = s[i];
      s[i] = s[j];
      s[j] = held;
    }
    var i = 0;
    j = 0;
    int next() {
      i = (i + 1) & 0xff;
      j = (j + s[i]) & 0xff;
      final held = s[i];
      s[i] = s[j];
      s[j] = held;
      return s[(s[i] + s[j]) & 0xff];
    }

    for (var n = 0; n < 1024; n++) {
      next();
    }
    return Uint8List.fromList([for (final b in data) b ^ next()]);
  }

  static String _sha1(String text) => base64.encode(sha1.convert(utf8.encode(text)).bytes);

  static String clientSign(String nonce, String ssecurity) => _sha1('nonce=$nonce&$ssecurity');

  static XiaomiSeal of(String path, String ssecurity, String plain, String nonce) {
    final signed = signedNonce(ssecurity, nonce);
    final hash = base64.encode(rc4(signed, utf8.encode(_sha1('POST&$path&data=$plain&$signed'))));
    final data = base64.encode(rc4(signed, utf8.encode(plain)));
    return XiaomiSeal._(signed, {
      '_nonce': nonce,
      'data': data,
      'rc4_hash__': hash,
      'signature': _sha1('POST&$path&data=$data&rc4_hash__=$hash&$signed'),
    });
  }

  String open(String body) => utf8.decode(rc4(nonce, base64.decode(body.trim())));
}

class XiaomiRow {
  const XiaomiRow({required this.key, required this.time, required this.value, this.sid = ''});

  final String key;
  final int time;
  final String sid;
  final Map<String, dynamic> value;

  bool get phone => sid.startsWith('hlth.gen_');

  static XiaomiRow? from(Object? raw) {
    if (raw is! Map) return null;
    var value = raw['value'];
    if (value is String) {
      try {
        value = jsonDecode(value);
      } on FormatException {
        return null;
      }
    }
    if (value is! Map) return null;
    return XiaomiRow(
      key: raw['key'] is String ? raw['key'] as String : '',
      time: switch (raw['time']) { final num n => n.toInt(), final String s => int.tryParse(s) ?? 0, _ => 0 },
      sid: raw['sid'] is String ? raw['sid'] as String : '',
      value: value.cast<String, dynamic>(),
    );
  }
}

class XiaomiCloud {
  XiaomiCloud(this._keys, {required this.keep, XiaomiSend? send, DateTime Function()? now, math.Random? random})
      : _send = send ?? _web,
        _now = now ?? DateTime.now,
        _random = random ?? math.Random.secure();

  XiaomiKeys _keys;
  final Future<void> Function(XiaomiKeys keys) keep;
  final XiaomiSend _send;
  final DateTime Function() _now;
  final math.Random _random;
  Future<void>? _refreshing;
  DateTime? _renewTried;

  XiaomiKeys get keys => _keys;

  static const sid = 'miothealth';
  static const callback = 'https://sts-hlth.io.mi.com/healthapp/sts';
  static const _account = 'https://account.xiaomi.com';
  static const _agent = 'APP/com.xiaomi.miwatch.pro APPV/3.49.1 iosPassportSDK/4.2.64 iOS/18.7.8 '
      'MK/aVBob25lMTQsMw== DEVT/aVBob25l DEVS/aU9T BRA/QXBwbGU= L/en_US miHSTS';
  static const _browser = 'Mozilla/5.0 (Linux; Android 16) AppleWebKit/537.36 (KHTML, like Gecko) '
      'Chrome/140.0.0.0 Mobile Safari/537.36';
  static const _app = 'rwelJuWBFJxmbMKD';
  static const regions = ['cn', 'sg', 'us', 'de', 'ru', 'i2'];

  static String newDeviceId([math.Random? random]) {
    final r = random ?? math.Random.secure();
    return 'wb_${[for (var i = 0; i < 32; i++) r.nextInt(16).toRadixString(16)].join()}';
  }

  static String ownerOf(String userId) => sha1.convert(utf8.encode('gymmane:$userId')).toString().substring(0, 16);

  static String regionOf(String country) => switch (country.toUpperCase()) {
        '' => '',
        'CN' => 'cn',
        'IN' => 'i2',
        'RU' => 'ru',
        'US' || 'BR' || 'CA' || 'MX' => 'us',
        'DE' || 'GB' || 'FR' || 'IT' || 'ES' || 'NL' || 'PL' || 'SE' || 'NO' || 'DK' || 'FI' || 'AT' || 'CH' || 'BE' =>
          'de',
        _ => 'sg',
      };

  static String hostOf(String region) => region == 'cn' ? 'hlth.io.mi.com' : '${region.isEmpty ? 'sg' : region}.hlth.io.mi.com';

  static const _gone = {'', '-', 'expired', 'deleted', 'null'};

  static String? cookieIn(Iterable<String> setCookies, String name) {
    for (final line in setCookies) {
      final pair = line.split(';').first;
      final eq = pair.indexOf('=');
      if (eq <= 0 || pair.substring(0, eq).trim().toLowerCase() != name.toLowerCase()) continue;
      if (RegExp(r'max-age\s*=\s*0(\D|$)', caseSensitive: false).hasMatch(line)) continue;
      final value = pair.substring(eq + 1).trim().replaceAll('"', '');
      if (!_gone.contains(value.toLowerCase())) return value;
    }
    return null;
  }

  static final HttpClient _http = HttpClient()..connectionTimeout = const Duration(seconds: 12);
  static const _slice = Duration(seconds: 1);
  static const _held = Duration(seconds: 5);

  static Future<XiaomiReply> _web(String method, Uri url, Map<String, String> headers, [String? form]) =>
      _fetch(method, url, headers, form);

  static Future<XiaomiReply> _fetch(String method, Uri url, Map<String, String> headers, String? form,
      {Duration limit = const Duration(seconds: 25), void Function()? sent, bool Function()? alive}) async {
    HttpClientRequest? request;
    try {
      request = await _http.openUrl(method, url).timeout(const Duration(seconds: 15));
      request.followRedirects = false;
      headers.forEach(request.headers.set);
      if (form != null) {
        final bytes = utf8.encode(form);
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/x-www-form-urlencoded');
        request.contentLength = bytes.length;
        request.add(bytes);
      }
      final answer = request.close();
      sent?.call();
      final response = alive == null ? await answer.timeout(limit) : await _hold(request, answer, limit, alive);
      final got = <String, List<String>>{};
      response.headers.forEach((k, v) => got[k.toLowerCase()] = [...v]);
      final body = await response
          .transform(const Utf8Decoder(allowMalformed: true))
          .join()
          .timeout(const Duration(seconds: 25));
      return (status: response.statusCode, headers: got, body: body);
    } on IOException {
      throw const XiaomiException(XiaomiTrouble.offline);
    } on TimeoutException {
      request?.abort();
      throw const XiaomiException(XiaomiTrouble.offline);
    }
  }

  static Future<HttpClientResponse> _hold(
      HttpClientRequest request, Future<HttpClientResponse> answer, Duration limit, bool Function() alive) async {
    final end = DateTime.now().add(limit);
    while (true) {
      final left = end.difference(DateTime.now());
      if (left <= Duration.zero) throw TimeoutException('held');
      try {
        return await answer.timeout(left < _slice ? left : _slice);
      } on TimeoutException {
        if (alive()) continue;
        request.abort();
        throw const XiaomiException(XiaomiTrouble.offline);
      }
    }
  }

  static bool _trusted(Uri? url) =>
      url != null && url.scheme == 'https' && (url.host.endsWith('.mi.com') || url.host.endsWith('.xiaomi.com'));

  static String _plainQs(String qs) {
    final lead = qs.startsWith('?');
    final kept = [
      for (final part in (lead ? qs.substring(1) : qs).split('&'))
        if (part.isNotEmpty && part.split('=').first != '_json') part,
    ].join('&');
    return lead ? '?$kept' : kept;
  }

  static Future<XiaomiDoor> door(String device, {XiaomiSend? send, DateTime? now}) async {
    final time = now ?? DateTime.now();
    final call = send ?? _web;
    final headers = {'user-agent': _browser, 'cookie': 'deviceId=$device'};
    final query = <String, String>{
      'sid': sid,
      'qs': '?sid=$sid',
      'callback': callback,
      'serviceParam': '',
      '_locale': 'en_US',
    };
    try {
      final start =
          await call('GET', Uri.parse('$_account/pass/serviceLogin?sid=$sid&_json=true&_locale=en_US'), headers);
      final told = Uri.tryParse(_text(_json(start.body)?['location']));
      if (_trusted(told)) query.addAll(told!.queryParameters);
    } on XiaomiException catch (e) {
      if (e.trouble == XiaomiTrouble.offline) rethrow;
    } on FormatException {
      query['qs'] = '?sid=$sid';
    }
    query
      ..remove('_json')
      ..['sid'] = sid
      ..['qs'] = _plainQs(query['qs'] ?? '?sid=$sid')
      ..putIfAbsent('callback', () => callback)
      ..addAll({
        'theme': '',
        'bizDeviceType': '',
        '_hasLogo': 'false',
        '_qrsize': '240',
        '_dc': '${time.millisecondsSinceEpoch}',
      });
    final text = [
      for (final e in query.entries) '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
    ].join('&');
    final reply = await call('GET', Uri.parse('$_account/longPolling/loginUrl?$text'), headers);
    final body = _json(reply.body);
    final page = Uri.tryParse(_text(body?['loginUrl'])), wait = Uri.tryParse(_text(body?['lp']));
    if (!_trusted(page) || !_trusted(wait)) throw const XiaomiException(XiaomiTrouble.failed);
    final seconds = _int(body!['timeout'], 300).clamp(60, 300);
    return (page: page!, wait: wait!, until: time.add(Duration(seconds: seconds)), device: device);
  }

  static Future<XiaomiCloud?> through(
    XiaomiDoor door, {
    required Future<void> Function(XiaomiKeys keys) keep,
    required bool Function() waiting,
    void Function()? sent,
    XiaomiSend? send,
    DateTime Function()? now,
    Duration pause = const Duration(seconds: 1),
    Duration hold = const Duration(minutes: 2),
  }) async {
    final clock = now ?? DateTime.now;
    var quick = 0;
    var told = false;
    void out() {
      if (told) return;
      told = true;
      sent?.call();
    }

    while (waiting() && clock().isBefore(door.until)) {
      final left = door.until.difference(clock());
      final limit = left < hold ? left : hold;
      final headers = {'user-agent': _browser, 'cookie': 'deviceId=${door.device}'};
      final began = clock();
      final XiaomiReply reply;
      try {
        if (send != null) {
          final answer = send('GET', door.wait, headers);
          out();
          reply = await answer;
        } else {
          reply = await _fetch('GET', door.wait, headers, null, limit: limit, sent: out, alive: waiting);
        }
      } on XiaomiException {
        if (waiting() && clock().difference(began) < limit) await Future<void>.delayed(pause);
        continue;
      }
      final body = reply.status == 200 ? _json(reply.body) : null;
      final user = _text(body?['userId']);
      if (body == null || user.isEmpty) {
        if (clock().difference(began) >= _held) {
          quick = 0;
          continue;
        }
        if (++quick > 8) throw const XiaomiException(XiaomiTrouble.failed);
        await Future<void>.delayed(pause);
        continue;
      }
      if (!waiting()) return null;
      final pass = _credential(reply, 'passToken') ?? _text(body['passToken']);
      var done = false;
      final cloud = XiaomiCloud(XiaomiKeys(userId: user, passToken: pass, deviceId: door.device), keep: (k) async {
        if (done) await keep(k);
      }, send: send, now: now);
      try {
        await cloud._enter(reply, body, browser: true);
      } on XiaomiException {
        await cloud.refresh();
      }
      done = true;
      await keep(cloud.keys);
      return cloud;
    }
    if (waiting()) throw const XiaomiException(XiaomiTrouble.failed);
    return null;
  }

  static String? _credential(XiaomiReply reply, String name) {
    final cookie = cookieIn(reply.headers['set-cookie'] ?? const [], name);
    if (cookie != null) return cookie;
    final header = reply.headers[name.toLowerCase()]?.firstOrNull?.trim();
    return header == null || _gone.contains(header.toLowerCase()) ? null : header;
  }

  static Map<String, dynamic>? _json(String body) {
    final text = body.trim();
    try {
      final got = jsonDecode(text.startsWith('&&&START&&&') ? text.substring(11) : text);
      return got is Map ? got.cast<String, dynamic>() : null;
    } on FormatException {
      return null;
    }
  }

  static int _int(Object? v, [int or = 0]) =>
      switch (v) { final num n => n.toInt(), final String s => int.tryParse(s) ?? or, _ => or };

  static String _text(Object? v) => v == null ? '' : '$v';

  Future<void> _store(XiaomiKeys next) async {
    _keys = next;
    await keep(next);
  }

  Map<String, String> get _device => {'deviceId': _keys.deviceId, 'PassportDeviceId': _keys.deviceId};

  static String _cookies(Map<String, String> all) => all.entries.map((e) => '${e.key}=${e.value}').join('; ');

  Future<XiaomiReply> _login({required bool withCallback}) => _send(
        'GET',
        Uri.parse('$_account/pass/serviceLogin?sid=$sid&_json=true'
            '${withCallback ? '&callback=${Uri.encodeQueryComponent(callback)}' : ''}&d=${_keys.deviceId}'),
        {
          'user-agent': _agent,
          'cookie': _cookies({'userId': _keys.userId, 'passToken': _keys.passToken, ..._device}),
        },
      );

  Future<void> _rotate(XiaomiReply reply, [Map<String, dynamic>? body]) async {
    var fresh = _credential(reply, 'passToken');
    if (fresh == null && body != null) {
      final told = _text(body['passToken']);
      final of = reply.headers['re-pass-token']?.firstOrNull?.trim().toUpperCase() ?? '';
      final held = md5.convert(utf8.encode(_keys.passToken)).toString().toUpperCase();
      if (told.isNotEmpty && (of.isEmpty || of == held)) fresh = told;
    }
    if (fresh != null && fresh != _keys.passToken) await _store(_keys.copyWith(passToken: fresh));
  }

  Future<void> refresh() => _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<void> renew() async {
    final now = _now();
    final age = now.millisecondsSinceEpoch - _keys.renewed;
    if (_keys.renewed > 0 && age >= 0 && age < const Duration(days: 1).inMilliseconds) return;
    final tried = _renewTried;
    if (tried != null && !tried.isAfter(now) && now.difference(tried) < const Duration(hours: 1)) return;
    _renewTried = now;
    try {
      await refresh();
    } on XiaomiException {
      return;
    }
  }

  Future<void> _refresh() async {
    if (_keys.passToken.isEmpty) throw const XiaomiException(XiaomiTrouble.signIn);
    final reply = await _login(withCallback: true);
    await _rotate(reply);
    if (reply.status == 429) throw const XiaomiException(XiaomiTrouble.busy);
    final body = _json(reply.body);
    if (body == null) throw const XiaomiException(XiaomiTrouble.failed);
    final code = _int(body['code'], -1);
    if (code == 70016) throw const XiaomiException(XiaomiTrouble.signIn);
    if (code == 70022) throw const XiaomiException(XiaomiTrouble.busy);
    if (code != 0) throw const XiaomiException(XiaomiTrouble.failed);
    if (_int(body['securityStatus']) != 0) throw const XiaomiException(XiaomiTrouble.signIn);
    await _rotate(reply, body);
    await _enter(reply, body);
  }

  Future<void> _enter(XiaomiReply reply, Map<String, dynamic> body, {bool browser = false}) async {
    Map<String, dynamic>? pragma(XiaomiReply r) => _json(r.headers['extension-pragma']?.firstOrNull ?? '');
    var ssecurity = _text(body['ssecurity']);
    if (ssecurity.isEmpty) ssecurity = _text(pragma(reply)?['ssecurity']);
    if (ssecurity.isEmpty && _keys.passToken.isNotEmpty) {
      final more = await _login(withCallback: false);
      await _rotate(more);
      ssecurity = _text(pragma(more)?['ssecurity']);
      if (ssecurity.isEmpty) ssecurity = _text(_json(more.body)?['ssecurity']);
    }
    final location = _text(body['location']);
    if (ssecurity.isEmpty || location.isEmpty) throw const XiaomiException(XiaomiTrouble.failed);

    var nonce = _text(body['nonce']);
    if (nonce.isEmpty) nonce = _text(pragma(reply)?['nonce']);
    final start = location.startsWith('http') ? location : '$_account$location';
    String? signed;
    if (nonce.isNotEmpty && !RegExp(r'[?&]clientSign=').hasMatch(start)) {
      final sign = Uri.encodeQueryComponent(XiaomiSeal.clientSign(nonce, ssecurity));
      signed = '$start${start.contains('?') ? '&' : '?'}clientSign=$sign&_userIdNeedEncrypt=true';
    }
    ({String token, String country})? got;
    for (final url in [if (!browser) ?signed, start, if (browser) ?signed]) {
      got = await _exchange(url);
      if (got != null) break;
    }
    if (got == null) throw const XiaomiException(XiaomiTrouble.failed);

    final cUser = _credential(reply, 'cUserId') ?? _text(body['cUserId'] ?? body['encryptedUserId']);
    final user = _text(body['userId']);
    await _store(_keys.copyWith(
      userId: user.isEmpty ? null : user,
      cUserId: cUser.isEmpty ? null : cUser,
      ssecurity: ssecurity,
      serviceToken: got.token,
      region: _keys.region.isEmpty ? regionOf(got.country) : null,
      renewed: _now().millisecondsSinceEpoch,
    ));
  }

  Future<({String token, String country})?> _exchange(String start) async {
    Uri? next = Uri.tryParse(start);
    var country = '';
    final jar = <String, String>{};
    for (var hop = 0; hop < 12; hop++) {
      final at = next;
      if (at == null || !_trusted(at)) return null;
      country = at.queryParameters['p_ur'] ?? country;
      final home = at.host == 'account.xiaomi.com';
      final reply = await _send('GET', at, {
        'user-agent': _agent,
        'cookie': _cookies({
          ...jar,
          ..._device,
          if (home) ...{'userId': _keys.userId, 'passToken': _keys.passToken},
        }),
      });
      if (home) await _rotate(reply);
      final token = _credential(reply, 'serviceToken') ?? _credential(reply, '${sid}_serviceToken');
      if (token != null) return (token: token, country: country);
      final moved = reply.headers['location']?.firstOrNull ?? '';
      if (reply.status < 300 || reply.status > 399 || moved.isEmpty) return null;
      if (!home) {
        for (final line in reply.headers['set-cookie'] ?? const <String>[]) {
          final name = line.split('=').first.trim();
          if (cookieIn([line], name) case final value?) jar[name] = value;
        }
      }
      next = Uri.tryParse(moved);
      if (next != null) next = at.resolveUri(next);
    }
    return null;
  }

  static const _expiredCodes = {3, 401, 403, 1002, 10017, 70016};
  static const _expiredWords = [
    'login',
    'log in',
    'token',
    'unauth',
    'not auth',
    'auth err',
    'auth fail',
    'authenticat',
    'expired',
    'session',
    'invalid user',
  ];

  static bool _saysExpired(Map<String, dynamic> body) {
    final code = _int(body['code']);
    final said = _text(body['message'] ?? body['msg'] ?? body['description']).toLowerCase();
    return _expiredCodes.contains(code) || code != 0 && _expiredWords.any(said.contains);
  }

  Future<Map<String, dynamic>> _ask(String path, Map<String, dynamic> payload, {String? region}) async {
    final held = _keys;
    final sealed = XiaomiSeal.of(path, held.ssecurity, jsonEncode(payload), XiaomiSeal.newNonce(_now(), _random));
    final reply = await _send(
      'POST',
      Uri.https(hostOf(region ?? held.region), path),
      {
        'user-agent': _agent,
        'cookie': _cookies({
          'serviceToken': held.serviceToken,
          if (held.cUserId.isNotEmpty) 'cUserId': held.cUserId else 'userId': held.userId,
          'PassportDeviceId': held.deviceId,
          'locale': 'en',
          'auth_key': _app,
        }),
      },
      sealed.form.entries.map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}').join('&'),
    );
    if (reply.status == 401 || reply.status == 403) throw const _Expired();
    if (reply.status == 429) throw const XiaomiException(XiaomiTrouble.busy);
    if (reply.status < 200 || reply.status > 299) throw const XiaomiException(XiaomiTrouble.failed);
    Map<String, dynamic>? body;
    try {
      body = _json(sealed.open(reply.body));
    } on FormatException {
      body = _json(reply.body);
    }
    if (body == null || _saysExpired(body)) throw const _Expired();
    if (_int(body['code']) != 0) throw const XiaomiException(XiaomiTrouble.failed);
    return body;
  }

  Future<Map<String, dynamic>> _call(String path, Map<String, dynamic> payload) async {
    if (!_keys.open) await refresh();
    final held = _keys;
    try {
      return await _ask(path, payload);
    } on _Expired {
      if (_keys.serviceToken == held.serviceToken) await refresh();
      try {
        return await _ask(path, payload);
      } on _Expired {
        throw const XiaomiException(XiaomiTrouble.failed);
      }
    }
  }

  static List<XiaomiRow> _rows(Map<String, dynamic> body) {
    final result = body['result'];
    final list = result is Map ? result['data_list'] : null;
    return list is List ? [for (final r in list) ?XiaomiRow.from(r)] : const [];
  }

  static const _byTime = '/app/v1/data/get_fitness_data_by_time';
  static const _latest = '/app/v1/data/get_latest_fitness_data';

  Future<List<XiaomiRow>> between(String key, DateTime from, DateTime to, {int pages = 200}) async {
    final rows = <XiaomiRow>[];
    var next = '';
    for (var page = 0; page < pages; page++) {
      final body = await _call(_byTime, {
        'key': key,
        'start_time': from.millisecondsSinceEpoch ~/ 1000,
        'end_time': to.millisecondsSinceEpoch ~/ 1000,
        'reverse': true,
        if (next.isNotEmpty) 'next_key': next,
      });
      rows.addAll(_rows(body));
      final result = body['result'];
      final more = result is Map && '${result['has_more']}' == 'true' ? _text(result['next_key']) : '';
      if (more.isEmpty || more == next) break;
      next = more;
    }
    return rows;
  }

  Future<List<XiaomiRow>> latest(List<String> keys, int limit) async => _rows(await _call(_latest, {
        'params': [
          for (final k in keys) {'key': k, 'limit': limit},
        ],
      }));

  Future<String> findRegion() async {
    if (!_keys.open) await refresh();
    final hint = _keys.region;
    final probes = [
      for (final r in regions)
        _ask(_latest, {
          'params': [
            for (final k in const ['heart_rate', 'steps', 'sleep']) {'key': k, 'limit': 1},
          ],
        }, region: r)
            .timeout(const Duration(seconds: 12))
            .then((body) => _rows(body).fold<int>(0, (n, row) => math.max(n, row.time)))
            .catchError((Object _) => -1),
    ];
    final mine = regions.indexOf(hint);
    if (mine >= 0 && await probes[mine] > 0) return hint;
    final seen = await Future.wait(probes);
    final newest = seen.reduce(math.max);
    final best = [for (final (i, r) in regions.indexed) if (seen[i] == newest) r];
    final region = best.contains(hint) ? hint : (newest < 0 ? 'sg' : best.first);
    if (region != _keys.region) await _store(_keys.copyWith(region: region));
    return region;
  }
}
