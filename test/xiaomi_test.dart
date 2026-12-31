import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/xiaomi_cloud.dart';
import 'package:gymmane/services/xiaomi_entry.dart';
import 'package:gymmane/services/xiaomi_health.dart';

class FakeXiaomi {
  FakeXiaomi(this.now);

  final DateTime now;
  final String secret = base64.encode([for (var i = 0; i < 16; i++) i * 7 + 3]);
  final String device = 'wb_0123456789abcdef0123456789abcdef';
  String pass = 'V1:first';
  String service = 'service-1';
  String home = 'us';
  int code = 0;
  int security = 0;
  bool offline = false;
  bool secretOnlyInHeader = false;
  bool rotates = false;
  int page = 1000;
  int bucket = 7200;
  int logins = 0;
  int status = 200;
  late DateTime clock = now;
  Duration tick = Duration.zero;
  int waits = 0;
  int holds = 0;
  bool refused = false;
  bool strange = false;
  bool brokenHandOver = false;
  bool bareHandOver = false;
  bool plainAuthErr = false;
  bool noLocation = false;
  bool badLocation = false;
  int handOvers = 0;
  int doors = 0;
  final Map<String, int> stumbles = {};
  final Map<String, List<Map<String, dynamic>>> rows = {};
  final Map<String, List<Map<String, dynamic>>> daily = {};
  final List<Map<String, dynamic>> sports = [];
  late final Set<String> registered = {home};
  final Set<String> silent = {};
  late final Set<String> devices = {device};
  final List<String> ways = [];
  final Set<String> refusedWays = {};
  Completer<void>? confirm;
  bool refusesGet = false;
  bool refusesPost = false;
  int gets = 0;
  int posts = 0;
  final List<String> asked = [];

  XiaomiKeys get keys => XiaomiKeys(userId: '42', passToken: pass, deviceId: device);

  void put(String key, DateTime at, Map<String, dynamic> value, {String sid = 'band', int? time}) {
    final seconds = time ?? at.millisecondsSinceEpoch ~/ 1000;
    (rows[key] ??= []).add({'key': key, 'time': seconds, 'sid': sid, 'value': jsonEncode(value)});
  }

  void putDaily(String key, DateTime day, Map<String, dynamic> value) {
    final seconds = DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ 1000;
    (daily[key] ??= []).add({'tag': 'daily_report', 'key': key, 'time': seconds, 'value': jsonEncode(value)});
  }

  void putSport(String sport, DateTime start, int minutes, Map<String, dynamic> value, {bool deleted = false}) {
    final from = start.millisecondsSinceEpoch ~/ 1000, to = from + minutes * 60;
    sports.add({
      'key': sport,
      'time': from,
      'sid': 'band',
      if (deleted) 'deleted': true,
      'value': jsonEncode({'start_time': from, 'end_time': to, 'duration': minutes * 60, 'sport_type': 1, ...value}),
    });
  }

  static String regionOfHost(String host) => host == 'hlth.io.mi.com' ? 'cn' : host.split('.').first;

  static Map<String, String> cookies(Map<String, String> headers) => {
        for (final pair in (headers['cookie'] ?? '').split('; '))
          if (pair.contains('=')) pair.substring(0, pair.indexOf('=')): pair.substring(pair.indexOf('=') + 1),
      };

  Future<XiaomiReply> send(String method, Uri url, Map<String, String> headers, [String? form]) async {
    if (offline) throw const XiaomiException(XiaomiTrouble.offline);
    expect(url.scheme, 'https');
    final sent = cookies(headers);
    if (url.path == '/longPolling/loginUrl') return _door(url, sent);
    if (url.path == '/lp/s') {
      await confirm?.future;
      return _wait(url);
    }
    if (url.host == 'account.xiaomi.com') return _account(url, sent);
    expect(sent.containsKey('passToken'), isFalse, reason: 'the sign-in secret only ever goes to the account page');
    if (url.host == 'sts-hlth.io.mi.com') return _sts(url);
    return _data(method, url, headers, sent, form);
  }

  XiaomiReply _reply(String body, {int status = 200, Map<String, List<String>> headers = const {}}) =>
      (status: status, headers: headers, body: body);

  XiaomiReply _door(Uri url, Map<String, String> sent) {
    final q = url.queryParameters;
    expect(url.host, 'account.xiaomi.com');
    expect(q['sid'], 'miothealth');
    expect(q['qs'], '?sid=miothealth', reason: 'the browser gets the page, not JSON');
    expect(q.containsKey('_json'), isFalse);
    final plain = noLocation || badLocation;
    expect(q['_sign'], plain ? isNull : 'sig+1');
    expect(q['serviceParam'], plain ? '' : '{"checkSafePhone":false}');
    expect(q['callback'], XiaomiCloud.callback);
    expect(q['_hasLogo'], 'false');
    expect(q['_qrsize'], '240');
    expect(sent['deviceId'], device);
    final page = strange ? 'https://xiaomi.com.example.org/login' : 'https://sgp.account.xiaomi.com/longPolling/login?ticket=1';
    return _reply('&&&START&&&${jsonEncode({
          'loginUrl': page,
          'lp': 'https://sgp.lp.account.xiaomi.com/lp/s?k=1',
          'timeout': 300,
          'code': 0,
        })}');
  }

  XiaomiReply _wait(Uri url) {
    clock = clock.add(tick);
    if (waits-- > 0) throw const XiaomiException(XiaomiTrouble.offline);
    if (holds-- > 0) {
      clock = clock.add(const Duration(seconds: 6));
      return _reply('&&&START&&&{"code":0}');
    }
    if (refused) return _reply('&&&START&&&{"code":70016,"desc":"expired"}');
    final sign = bareHandOver ? '' : '&clientSign=${Uri.encodeQueryComponent(XiaomiSeal.clientSign(nonce, secret))}';
    return _reply('&&&START&&&{"code":0,"nonce":$nonce,"userId":42,"cUserId":"c42",'
        '"passToken":"$pass","ssecurity":"$secret",'
        '"location":"https://sts-hlth.io.mi.com/healthapp/${brokenHandOver ? 'gone' : 'sts'}?d=$device&p_ur=CA$sign"}');
  }

  XiaomiReply _account(Uri url, Map<String, String> sent) {
    expect(url.path, '/pass/serviceLogin');
    expect(url.queryParameters['sid'], 'miothealth');
    expect(devices, contains(sent['deviceId']));
    if (!sent.containsKey('passToken')) {
      doors++;
      return _reply('&&&START&&&${jsonEncode({
            'code': 70016,
            if (badLocation)
              'location': 'https://account.xiaomi.com/fe/service/login?a=%E0%A4%A'
            else if (!noLocation)
              'location': 'https://account.xiaomi.com/fe/service/login?_json=true&sid=miothealth'
                  '&qs=%3Fsid%3Dmiothealth%26_json%3Dtrue&callback=${Uri.encodeQueryComponent(XiaomiCloud.callback)}'
                  '&_sign=sig%2B1&serviceParam=%7B%22checkSafePhone%22%3Afalse%7D&_locale=en_US',
          })}');
    }
    logins++;
    expect(sent['userId'], '42');
    final way = sent.containsKey('sdkVersion')
        ? 'sdk'
        : url.queryParameters.containsKey('callback')
            ? 'callback'
            : 'app';
    ways.add(way);
    expect(sent.containsKey('PassportDeviceId'), way == 'callback');
    if (refusedWays.contains(way)) return _reply('&&&START&&&{"code":70016,"desc":"no"}');
    if (code != 0) return _reply('&&&START&&&${jsonEncode({'code': code, 'desc': 'no'})}');
    if (sent['passToken'] != pass) return _reply('&&&START&&&{"code":70016,"desc":"wrong"}');
    final headers = <String, List<String>>{
      'extension-pragma': [jsonEncode({'ssecurity': secret})],
    };
    if (rotates) {
      pass = 'V1:next$logins';
      headers['set-cookie'] = ['other=1; Path=/', 'passToken=$pass; Domain=account.xiaomi.com; Path=/; HttpOnly'];
    }
    service = 'service-${logins + 1}';
    return _reply(
      '&&&START&&&{"code":0,"securityStatus":$security,"nonce":7823495872345987072,"userId":42,"cUserId":"c42",'
      '${secretOnlyInHeader ? '' : '"ssecurity":"$secret",'}'
      '"location":"https://sts-hlth.io.mi.com/healthapp/sts?d=$device&p_ur=CA&ticket=0"}',
      headers: headers,
    );
  }

  static const nonce = '7823495872345987072';

  XiaomiReply _sts(Uri url) {
    final signs = url.queryParametersAll['clientSign'] ?? const <String>[];
    expect(signs.length, lessThan(2), reason: 'a link is signed once');
    if (url.path == '/healthapp/gone') return _reply('no', status: 404);
    if (url.path == '/healthapp/sts') {
      handOvers++;
      if (signs.isEmpty) return _reply('unsigned', status: 401);
      expect(signs.single, base64.encode(sha1.convert(utf8.encode('nonce=$nonce&$secret')).bytes));
      return _reply('', status: 302, headers: {
        'location': ['/healthapp/ok?p_ur=CA'],
        'set-cookie': ['hop=1; Path=/'],
      });
    }
    return _reply('ok', headers: {
      'set-cookie': ['serviceToken=EXPIRED; Max-Age=0', 'serviceToken=$service; Path=/; HttpOnly'],
    });
  }

  XiaomiReply _data(String method, Uri url, Map<String, String> headers, Map<String, String> sent, String? form) {
    if (status != 200) return _reply('busy', status: status);
    final region = regionOfHost(url.host);
    String sign(String text) => base64.encode(sha1.convert(utf8.encode(text)).bytes);
    final asks = url.path == '/healthapp/region/user_region';
    final path = asks ? '/region/user_region' : url.path;
    final String signed, plain;
    if (method == 'POST') {
      posts++;
      if (refusesPost) return _reply('', status: 401);
      final f = Uri.splitQueryString(form!);
      signed = XiaomiSeal.signedNonce(secret, f['_nonce']!);
      plain = utf8.decode(XiaomiSeal.rc4(signed, base64.decode(f['data']!)));
      expect(utf8.decode(XiaomiSeal.rc4(signed, base64.decode(f['rc4_hash__']!))),
          sign('POST&$path&data=$plain&$signed'));
      expect(f['signature'], sign('POST&$path&data=${f['data']}&rc4_hash__=${f['rc4_hash__']}&$signed'));
      expect(sent['PassportDeviceId'], device);
    } else {
      expect(method, 'GET');
      expect(form, isNull);
      gets++;
      if (refusesGet) return _reply('', status: 401);
      expect(headers['region_tag'], region);
      final q = url.queryParameters;
      signed = XiaomiSeal.signedNonce(secret, q['_nonce']!);
      final data = q['data'] == null ? <int>[] : base64.decode(q['data']!);
      final stream = XiaomiSeal.rc4(signed, [...data, ...base64.decode(q['rc4_hash__']!)]);
      plain = utf8.decode(stream.sublist(0, data.length));
      final hash = utf8.decode(stream.sublist(data.length));
      if (asks) {
        expect(q.containsKey('data'), isFalse);
        expect(hash, sign('GET&$path&$signed'));
        expect(q['signature'], sign('GET&$path&rc4_hash__=${q['rc4_hash__']}&$signed'));
      } else {
        expect(hash, sign('GET&$path&data=$plain&$signed'), reason: 'one RC4 stream runs through every field');
        expect(q['signature'], sign('GET&$path&data=${q['data']}&rc4_hash__=${q['rc4_hash__']}&$signed'));
      }
      expect(sent.containsKey('PassportDeviceId'), isFalse);
      expect(sent['userId'], '42');
    }
    XiaomiReply seal(Object body) =>
        _reply(base64.encode(XiaomiSeal.rc4(signed, utf8.encode(jsonEncode(body)))));
    if (sent['serviceToken'] != service) {
      if (plainAuthErr) return _reply(jsonEncode({'code': 2, 'message': 'auth err'}));
      return seal({'code': 3, 'message': 'please login'});
    }
    expect(sent['cUserId'], 'c42');
    if (asks) {
      asked.add('region:$region');
      if (silent.contains(region)) return _reply('', status: 503);
      return seal({
        'code': 0,
        'result': registered.contains(region)
            ? {'country': 'CA', 'region': region}
            : {'advise_country': 'CA', 'advise_region': 'us'},
      });
    }
    final payload = jsonDecode(plain) as Map<String, dynamic>;
    final here = region == home;
    if (url.path.endsWith('get_latest_fitness_data')) {
      asked.add('latest');
      final params = payload['params'] as List;
      if (method == 'GET' && params.any((p) => !(p as Map).containsKey('time'))) {
        return seal({'code': -8, 'message': 'invalid params'});
      }
      return seal({
        'code': 0,
        'result': {
          'data_list': [
            if (here)
              for (final p in params)
                ...([...?rows[p['key']]]..sort((a, b) => (b['time'] as int).compareTo(a['time'] as int)))
                    .take(p['limit'] as int),
          ],
        },
      });
    }
    final sport = url.path == '/app/v1/data/get_sport_records_by_time';
    final summary = url.path.endsWith('get_aggregated_fitness_data_by_time');
    final key = sport ? 'sports' : payload['key'] as String;
    if (summary) {
      expect(payload['tag'], 'daily_report');
      expect(((payload['start_time'] as int) % 86400, (payload['end_time'] as int) % 86400), (0, 0),
          reason: 'days are asked for by their own mark');
    } else if (!sport) {
      expect(url.path, '/app/v1/data/get_fitness_data_by_time');
    }
    final call = summary ? 'daily:$key' : key;
    asked.add(call);
    if (stumbles[call] case final left? when left != 0) {
      stumbles[call] = left - 1;
      return seal({'code': -1, 'message': 'try later'});
    }
    final all = [
      if (here)
        for (final r in sport ? sports : (summary ? daily : rows)[key] ?? const <Map<String, dynamic>>[])
          if (r['time'] as int case final at
              when at >= (payload['start_time'] as int) + (summary || sport ? 1 : bucket) &&
                  at <= (payload['end_time'] as int))
            r,
    ]..sort((a, b) => (b['time'] as int).compareTo(a['time'] as int));
    final from = int.parse(payload['next_key'] as String? ?? '0');
    final size = math.min(page, (payload['limit'] as int?) ?? page);
    final to = math.min(all.length, from + size);
    return seal({
      'code': 0,
      'result': {
        sport ? 'sport_records' : 'data_list': all.sublist(math.min(from, all.length), to),
        'has_more': to < all.length,
        if (to < all.length) 'next_key': '$to',
      },
    });
  }
}

class FakePage implements XiaomiPage {
  FakePage({this.opens = true, this.browses = true, this.onOpen, this.onTurn});

  final bool opens;
  final bool browses;
  final void Function(FakePage page)? onOpen;
  final void Function(FakePage page)? onTurn;
  final seen = <String>[];
  final _events = StreamController<XiaomiPageEvent>.broadcast();

  void say(XiaomiPageEvent event) => _events.add(event);

  @override
  Stream<XiaomiPageEvent> get events => _events.stream;

  @override
  Future<bool> open(Uri address) async {
    seen.add('open');
    if (opens) onOpen?.call(this);
    return opens;
  }

  @override
  Future<bool> browse(Uri address) async {
    expect(address.path, '/longPolling/login');
    seen.add('browse');
    return browses;
  }

  @override
  Future<void> turn(Uri address) async {
    seen.add('turn');
    onTurn?.call(this);
  }

  @override
  Future<void> cover(bool on) async => seen.add(on ? 'cover' : 'uncover');

  @override
  Future<void> close() async => seen.add('close');
}

void main() {
  final now = DateTime(2026, 12, 16, 15, 30);
  DateTime at(int back, int hour, [int minute = 0]) => DateTime(2026, 12, 16 - back, hour, minute);
  int sec(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;
  String key(int back) => HealthMetrics.dayKey(DateTime(2026, 12, 16 - back));

  late FakeXiaomi server;
  late List<XiaomiKeys> kept;

  XiaomiKeys open({String region = ''}) =>
      server.keys.copyWith(ssecurity: server.secret, serviceToken: server.service, cUserId: 'c42', region: region);

  XiaomiCloud cloud([XiaomiKeys? keys]) => XiaomiCloud(keys ?? server.keys,
      keep: (k) async => kept.add(k), send: server.send, now: () => now, random: math.Random(7));

  setUp(() {
    server = FakeXiaomi(now);
    kept = [];
  });

  Map<String, dynamic> night(int back, {int hrv = 48, double? breath = 14.6}) {
    final bed = sec(at(back + 1, 23));
    final wake = sec(at(back, 6, 30));
    return {
      'total_duration': 450,
      'segment_details': [
        {
          'bedtime': bed,
          'wake_up_time': wake,
          'avg_hrv': hrv,
          'min_hrv': 30,
          'max_hrv': 70,
          'avg_breath': ?breath,
          'items': [
            {'start_time': bed, 'end_time': bed + 7200, 'state': 3},
            {'start_time': bed + 7200, 'end_time': bed + 10800, 'state': 2},
            {'start_time': bed + 10800, 'end_time': bed + 16200, 'state': 4},
            {'start_time': bed + 16800, 'end_time': wake, 'state': 3},
          ],
        },
      ],
    };
  }

  Map<String, dynamic> stages(int back) {
    final full = (night(back)['segment_details'] as List).single as Map<String, dynamic>;
    return {'bedtime': full['bedtime'], 'wake_up_time': full['wake_up_time'], 'duration': 450, 'items': full['items']};
  }

  Map<String, dynamic> summary(int back, {int hrv = 48, double? breath = 14.6}) {
    final full = (night(back, hrv: hrv, breath: breath)['segment_details'] as List).single as Map<String, dynamic>;
    return {
      'total_duration': 450,
      'segment_details': [
        {for (final e in full.entries) if (e.key != 'items') e.key: e.value},
      ],
    };
  }

  group('signing', () {
    test('matches the Mi Fitness app byte for byte', () {
      final secret = base64.encode([for (var i = 0; i < 16; i++) i]);
      final nonce = base64.encode([for (var i = 16; i < 28; i++) i]);
      expect(XiaomiSeal.signedNonce(secret, nonce), '3Cf46O4tCKK8y7Lb1sjgf/uhlBAfw0WMNN7VX3LAlxo=');
      const plains = ['{}', '{"key":"heart_rate","start_time":1,"end_time":2}', '{"note":"测试 UTF-8 & + /"}'];
      for (final (path, i, data, hash, signature) in const [
        ('/app/v1/data/get_fitness_data_by_time', 0, 'JIk=', 'uj7OPdQ5cto0Yd9yLM0Km196V70rWnzxGSWnbQ==',
            'gZqrYajW49IewkFgVNCLrkdHeww='),
        ('/app/v1/data/get_fitness_data_by_time', 1,
            'JNbpDfhqoS9Q8TRB73kM6RC6LmQwlBRTP/x+foM9crV+W+RaET9RAo0FHKJtKHo0',
            'xbc6kZEzkKLoaJ6cbsaNn1xsSD4gjh+5Kzd5Bg==', 'kXIza1GUipdZ4CCRF2ZrEWeDREc='),
        ('/app/v1/data/get_fitness_data_by_time', 2, 'JNbsB/UtuTcacuC4c4nrqDGLSmUqx0YSZqgOKJc=',
            'f2/afEWdQVslYmWBBTqAPCN+Cvi6IK64Sd3KuA==', 'kxEnN9zSh55APDfudFRYTWJh5GI='),
        ('/service/gen_download_url', 1, 'JNbpDfhqoS9Q8TRB73kM6RC6LmQwlBRTP/x+foM9crV+W+RaET9RAo0FHKJtKHo0',
            'wechtvVBkbC3cJuAcZa5sEgPXyF0o3GaHEt1Bg==', '0O3ai9OgPjq/Y92lIKER9p1bOUY='),
      ]) {
        final seal = XiaomiSeal.of('GET', path, secret, plains[i], nonce);
        expect(seal.query, {'data': data, 'rc4_hash__': hash, 'signature': signature, '_nonce': nonce});
        expect(seal.open(data), plains[i]);
      }
      final other = base64.encode(utf8.encode('0123456789abcdef0123456789abcdef'));
      final zero = base64.encode(List.filled(12, 0));
      const steps = '{"key":"steps","start_time":1,"end_time":2}';
      expect(XiaomiSeal.of('GET', '/app/v1/data/get_fitness_data_by_time', other, steps, zero).query, {
        '_nonce': zero,
        'data': 'LhV6GC/cdzfsukkktc8Ze7tM69kjSwYLxAth3zzKkyDsno+zuNNhmiXTOQ==',
        'rc4_hash__': 'raAnUDjtsiF4TdkYZSWhXfXSfNw3D0vW8Lq3DQ==',
        'signature': 'ia5lpFuRcw4FmKEUoFqstrHsCAc=',
      });
      final reply = XiaomiSeal.of('GET', '/x', other, null, zero);
      expect(reply.query.keys.toSet(), {'rc4_hash__', 'signature', '_nonce'});
      expect(reply.open('LhVyEjKbby+v4g4mo55ANbwasNB1exlAkxoxkGibzA=='), '{"code":0,"result":{"ok":true}}');
      expect(XiaomiSeal.clientSign('7823495872345987072', 'AwoRGB8mLTQ7QklQV15lbA=='), 'YA+3H4GK732/+F6IN5FtpLWcFus=');
    });

    test('the older way of asking still seals the same as before', () {
      const secret = 'AwoRGB8mLTQ7QklQV15lbA==';
      const plain = '{"key":"stress","start_time":1765774800,"end_time":1765900000,"reverse":true,"note":"é✓"}';
      final seal = XiaomiSeal.posted('/app/v1/data/get_fitness_data_by_time', secret, plain, 'BRAbJjE8R1JdaHN+');
      expect(seal.nonce, '+ZRx0vpm/oKGBblv2jBk0xljI0GrpuGzACSSK5Etmpw=');
      expect(seal.query['data'],
          'T0Zf/G9SFWmYlsxg+Ax+Tm8RbylLOq46VrncjB95RZvS6PqFI147EWOQN7ITfHGEcr0Un+uix8+CBTWqOoCBfqYFe5WjaYxfnlHtxLejz5ES94sa61E1kkA0g5U=');
      expect(seal.query['rc4_hash__'], 'ZQt4w0Ebdx+ZhfRWxDk+NH5UXwZ2Cr1+Z6eNkw==');
      expect(seal.query['signature'], 'ebaGRRCqxB7p3tZCcGiwXOPSXPA=');
      expect(seal.open(seal.query['data']!), plain);
    });

    test('a nonce carries the minute it was made in', () {
      final bytes = base64.decode(XiaomiSeal.newNonce(now, math.Random(1)));
      expect(bytes.length, 12);
      expect(bytes.sublist(8).fold<int>(0, (n, b) => n << 8 | b), now.millisecondsSinceEpoch ~/ 60000);
    });
  });

  group('cookies', () {
    test('reads only the cookie it was asked for and skips dead ones', () {
      expect(XiaomiCloud.cookieIn(['xpassToken=no; Path=/', 'passToken=yes; Path=/'], 'passToken'), 'yes');
      expect(XiaomiCloud.cookieIn(['passToken=EXPIRED; Path=/'], 'passToken'), isNull);
      expect(XiaomiCloud.cookieIn(['passToken=a; Max-Age=0'], 'passToken'), isNull);
      expect(XiaomiCloud.cookieIn(['passToken="a=b=="; Max-Age=3600'], 'passToken'), 'a=b==');
    });

    test('every phone gets its own device id', () {
      final one = XiaomiCloud.newDeviceId(), two = XiaomiCloud.newDeviceId();
      expect(one, matches(RegExp(r'^wb_[0-9a-f]{32}$')));
      expect(one, isNot(two));
    });

    test('keys survive saving and never show up in text', () {
      final keys = server.keys.copyWith(ssecurity: 's', serviceToken: 't', region: 'us', checked: 2);
      expect(XiaomiKeys.fromJson(jsonDecode(jsonEncode(keys.toJson())))!.toJson(), keys.toJson());
      expect('$keys', isNot(contains(server.pass)));
      expect(XiaomiKeys.fromJson({'user': '1'}), isNull);
      expect(XiaomiKeys.fromJson('x'), isNull);
    });
  });

  group('signing in', () {
    Future<XiaomiDoor> door() => XiaomiCloud.door(server.device, send: server.send, now: now);
    Future<XiaomiCloud?> enter(XiaomiDoor d, {bool Function()? waiting}) => XiaomiCloud.through(d,
        keep: (k) async => kept.add(k),
        waiting: waiting ?? () => true,
        send: server.send,
        now: () => server.clock,
        pause: Duration.zero);

    test('waits for the browser and comes back with a working session', () async {
      final d = await door();
      expect(d.page.host, 'sgp.account.xiaomi.com');
      expect(d.until, now.add(const Duration(minutes: 5)));
      server.waits = 3;
      final c = (await enter(d))!;
      expect(c.keys.open, isTrue);
      expect(c.keys.passToken, server.pass);
      expect(c.keys.region, 'us');
      expect(server.logins, 0, reason: 'the browser already signed in');
      expect(server.handOvers, 1, reason: 'the link Xiaomi signed is used as it is');
      expect(kept.single.toJson(), c.keys.toJson(), reason: 'saved once, when everything worked');
      server.put('stress', at(0, 9), {'stress': 30});
      expect((await c.between('stress', at(0, 0), now)).single.value['stress'], 30);
    });

    test('signs the hand-over itself when Xiaomi leaves it unsigned', () async {
      server.bareHandOver = true;
      final c = (await enter(await door()))!;
      expect(c.keys.open, isTrue);
      expect(server.logins, 0);
      expect(server.handOvers, 2);
    });

    test('renews with the pass token when the first hand-over fails', () async {
      server.brokenHandOver = true;
      final c = (await enter(await door()))!;
      expect(c.keys.open, isTrue);
      expect(server.logins, 1);
    });

    test('a sign-in that fails saves nothing', () async {
      server
        ..brokenHandOver = true
        ..rotates = true
        ..security = 8;
      await expectLater(enter(await door()), throwsA(isA<XiaomiException>()));
      expect(kept, isEmpty);
    });

    test('the wait is out before the page can open, and says so once', () async {
      final d = await door();
      server.waits = 2;
      final seen = <String>[];
      Future<XiaomiReply> send(String method, Uri url, Map<String, String> headers, [String? form]) {
        if (url.path == '/lp/s') seen.add('wait');
        return server.send(method, url, headers, form);
      }

      final c = await XiaomiCloud.through(d,
          keep: (k) async => kept.add(k),
          waiting: () => true,
          sent: () => seen.add('sent'),
          send: send,
          now: () => server.clock,
          pause: Duration.zero);
      expect(c?.keys.open, isTrue);
      expect(seen, ['wait', 'sent', 'wait', 'wait']);
    });

    test('the page keeps Xiaomi’s own sign-in details, or works without them', () async {
      await door();
      expect(server.doors, 1);
      server.noLocation = true;
      final d = await door();
      expect(server.doors, 2);
      expect(d.page.host, 'sgp.account.xiaomi.com');
      server
        ..noLocation = false
        ..badLocation = true;
      await door();
      expect(server.doors, 3);
      expect(server.logins, 0);
    });

    test('keeps waiting when Xiaomi ends a long wait without an answer', () async {
      final d = await door();
      server.holds = 3;
      final c = await enter(d);
      expect(c?.keys.open, isTrue);
      expect(server.holds, -1);
    });

    test('an answer that comes after the sign-in was stopped is not used', () async {
      var asked = 0;
      expect(await enter(await door(), waiting: () => asked++ < 1), isNull);
      expect(kept, isEmpty);
      expect(server.handOvers, 0);
    });

    test('stops when the person closes the browser', () async {
      server.waits = 1000;
      var left = 4;
      expect(await enter(await door(), waiting: () => left-- > 0), isNull);
      expect(kept, isEmpty);
    });

    test('gives up after five minutes or when Xiaomi says no', () async {
      final d = await door();
      server
        ..waits = 1000
        ..clock = now.add(const Duration(minutes: 4, seconds: 59));
      server.tick = const Duration(seconds: 1);
      await expectLater(enter(d), throwsA(isA<XiaomiException>()));
      server
        ..clock = now
        ..waits = 0
        ..refused = true;
      await expectLater(enter(d), throwsA(isA<XiaomiException>()));
    });

    test('never opens a page that isn’t Xiaomi’s', () async {
      server.strange = true;
      await expectLater(door(), throwsA(isA<XiaomiException>()));
    });
  });

  group('the sign-in window', () {
    final steps = <XiaomiStep>[];
    const web = XiaomiSigned(user: '42', pass: 'V1:first', cUser: 'c42', device: 'wb_page');

    XiaomiEntry entry(FakePage page) {
      late final XiaomiEntry e;
      steps.clear();
      server.devices.add('wb_page');
      return e = XiaomiEntry(page,
          device: server.device,
          keep: (k) async => kept.add(k),
          onStep: () => steps.add(e.step),
          send: server.send,
          now: () => server.clock,
          pause: Duration.zero,
          lead: Duration.zero,
          patience: const Duration(seconds: 2));
    }

    test('closes itself as soon as the person has signed in, with no confirm page', () async {
      server.confirm = Completer<void>();
      final page = FakePage(onOpen: (p) => p.say(web));
      final c = await entry(page).run();
      expect(c?.keys.open, isTrue);
      expect(c!.keys.deviceId, 'wb_page', reason: 'the pass token belongs to the page’s own device');
      expect(page.seen, ['open', 'cover', 'close']);
      expect(steps, [XiaomiStep.finishing]);
      expect(kept.single.toJson(), c.keys.toJson(), reason: 'saved once');
      server.put('stress', at(0, 9), {'stress': 30});
      expect((await c.between('stress', at(0, 0), now)).single.value['stress'], 30);
    });

    test('falls back to Xiaomi’s confirm page when the page’s cookies are refused', () async {
      server
        ..confirm = Completer<void>()
        ..code = 70016;
      final page = FakePage(onOpen: (p) => p.say(web));
      final e = entry(page);
      final signed = e.run();
      while (!page.seen.contains('uncover')) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(e.step, XiaomiStep.waiting);
      expect(kept, isEmpty);
      server.confirm!.complete();
      final c = await signed;
      expect(c?.keys.open, isTrue);
      expect(c!.keys.deviceId, server.device);
      expect(page.seen, ['open', 'cover', 'uncover', 'cover', 'close'], reason: 'the account page stays out of sight');
      expect(kept.length, 1);
    });

    test('closing the window stops at once and keeps nothing', () async {
      server.confirm = Completer<void>();
      final page = FakePage(onOpen: (p) => p.say(const XiaomiClosed()));
      final e = entry(page);
      expect(await e.run(), isNull);
      server.confirm!.complete();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(kept, isEmpty);
      expect(server.handOvers, 0);
    });

    test('closing it while signing in stops too', () async {
      server.confirm = Completer<void>();
      final page = FakePage(onOpen: (p) => p
        ..say(web)
        ..say(const XiaomiClosed()));
      expect(await entry(page).run(), isNull);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(kept, isEmpty);
    });

    test('Google sign-in moves to the browser and still finishes', () async {
      server.confirm = Completer<void>();
      final page = FakePage(onOpen: (p) => p.say(const XiaomiOutside()));
      final e = entry(page);
      final signed = e.run();
      while (!page.seen.contains('browse')) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      server.confirm!.complete();
      expect((await signed)?.keys.open, isTrue);
      expect(e.browsed, isTrue);
      expect(page.seen, ['open', 'browse', 'cover', 'close']);
    });

    test('trouble with the wait never closes a window the person is using', () async {
      server
        ..confirm = Completer<void>()
        ..refused = true;
      final page = FakePage(
        onOpen: (_) => server.confirm!.complete(),
        onTurn: (p) {
          if (p.seen.where((s) => s == 'turn').length == 3) p.say(web);
        },
      );
      expect((await entry(page).run())?.keys.open, isTrue);
      expect(server.doors, 4);
      expect(page.seen, ['open', 'turn', 'turn', 'turn', 'cover', 'close']);
      expect(steps, [XiaomiStep.waiting, XiaomiStep.finishing]);
    });

    test('a window that never gets a working wait gives up in the end', () async {
      server
        ..confirm = Completer<void>()
        ..refused = true;
      final page = FakePage(onOpen: (_) => server.confirm!.complete());
      await expectLater(entry(page).run(), throwsA(isA<XiaomiException>()));
      expect(server.doors, 7);
      expect(page.seen.last, 'close');
      expect(kept, isEmpty);
    });

    test('a window left open for half an hour closes by itself', () async {
      server
        ..waits = 1000
        ..tick = const Duration(seconds: 100);
      final page = FakePage();
      expect(await entry(page).run(), isNull);
      expect(server.doors, inInclusiveRange(6, 8));
      expect(page.seen.last, 'close');
    });

    test('a confirm that cannot be finished gets a fresh page, not Xiaomi’s account page', () async {
      server
        ..confirm = Completer<void>()
        ..brokenHandOver = true
        ..code = 70016;
      final page = FakePage(onOpen: (_) {
        final tapped = server.confirm!;
        server.confirm = Completer<void>();
        tapped.complete();
      });
      final signed = entry(page).run();
      while (!page.seen.contains('uncover')) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      server.brokenHandOver = false;
      server.confirm!.complete();
      expect((await signed)?.keys.open, isTrue);
      expect(page.seen, ['open', 'cover', 'turn', 'uncover', 'cover', 'close']);
      expect(steps, [XiaomiStep.finishing, XiaomiStep.waiting, XiaomiStep.finishing]);
      expect(kept.length, 1);
    });

    test('only the first cookies are tried, once', () async {
      server
        ..confirm = Completer<void>()
        ..code = 70016;
      final page = FakePage(onOpen: (p) => p.say(web));
      final signed = entry(page).run();
      while (!page.seen.contains('uncover')) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      page.say(const XiaomiSigned(user: '42', pass: 'V1:second'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(server.logins, 1);
      expect(page.seen, ['open', 'cover', 'uncover']);
      server.confirm!.complete();
      expect((await signed)?.keys.open, isTrue);
    });

    test('a phone without a web view uses the browser', () async {
      server.confirm = Completer<void>();
      final page = FakePage(opens: false);
      final e = entry(page);
      final signed = e.run();
      while (!e.browsed) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      server.confirm!.complete();
      expect((await signed)?.keys.open, isTrue);
      expect(page.seen, ['open', 'browse', 'cover', 'close']);
      final none = FakePage(opens: false, browses: false);
      server.confirm = Completer<void>();
      await expectLater(entry(none).run(), throwsA(isA<XiaomiException>()));
    });

    test('a slow sign-in gets a new ticket before the old one runs out', () async {
      server
        ..waits = 1000
        ..tick = const Duration(seconds: 100);
      final page = FakePage(onTurn: (p) => p.say(web));
      final c = await entry(page).run();
      expect(c?.keys.open, isTrue);
      expect(page.seen.take(2), ['open', 'turn']);
      expect(server.doors, greaterThan(1));
    });

    test('says so when there is no internet', () async {
      server.offline = true;
      final page = FakePage();
      await expectLater(entry(page).run(),
          throwsA(isA<XiaomiException>().having((e) => e.trouble, 'trouble', XiaomiTrouble.offline)));
      server.offline = false;
      server.confirm = Completer<void>();
      final lost = FakePage(onOpen: (p) => p.say(const XiaomiPageFailed(offline: true)));
      await expectLater(entry(lost).run(),
          throwsA(isA<XiaomiException>().having((e) => e.trouble, 'trouble', XiaomiTrouble.offline)));
      expect(lost.seen, isNot(contains('browse')));
    });

    test('a page that breaks opens in the browser', () async {
      server.confirm = Completer<void>();
      final page = FakePage(onOpen: (p) => p.say(const XiaomiPageFailed()));
      final signed = entry(page).run();
      while (!page.seen.contains('browse')) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      server.confirm!.complete();
      expect((await signed)?.keys.open, isTrue);
    });
  });

  group('session', () {
    test('asks the way the Mi Fitness app does, and tries the other known ways before giving up', () async {
      final c = cloud(server.keys.copyWith(cUserId: 'c42'));
      await c.refresh();
      expect(server.ways, ['app']);
      server
        ..ways.clear()
        ..refusedWays.addAll(['app', 'callback']);
      await c.refresh();
      expect(server.ways, ['app', 'callback', 'sdk']);
      expect(c.keys.open, isTrue);
      server.refusedWays.add('sdk');
      await expectLater(c.refresh(),
          throwsA(isA<XiaomiException>().having((e) => e.trouble, 'trouble', XiaomiTrouble.signIn)));
    });

    test('signs in with the pass token and learns the region', () async {
      final c = cloud();
      await c.refresh();
      expect(c.keys.open, isTrue);
      expect(c.keys.serviceToken, server.service);
      expect(c.keys.cUserId, 'c42');
      expect(c.keys.region, 'us', reason: 'Canada is kept with the US');
      expect(kept.last.toJson(), c.keys.toJson());
    });

    test('saves a replaced pass token before anything else can fail', () async {
      server.rotates = true;
      server.security = 8;
      final c = cloud();
      await expectLater(c.refresh(), throwsA(isA<XiaomiException>()));
      expect(kept.single.passToken, server.pass);
      server.security = 0;
      await c.refresh();
      expect(c.keys.passToken, server.pass);
      expect(c.keys.open, isTrue);
    });

    test('finds the secret in the header when the body leaves it out', () async {
      server.secretOnlyInHeader = true;
      final c = cloud();
      await c.refresh();
      expect(c.keys.ssecurity, server.secret);
    });

    test('only a rejected token asks to sign in again', () async {
      for (final (code, trouble) in [
        (70016, XiaomiTrouble.signIn),
        (70022, XiaomiTrouble.busy),
        (87001, XiaomiTrouble.failed),
      ]) {
        server.code = code;
        await expectLater(cloud().refresh(),
            throwsA(isA<XiaomiException>().having((e) => e.trouble, 'trouble', trouble)));
      }
    });

    test('asks every region which one holds the account', () async {
      server.home = 'sg';
      server.registered
        ..clear()
        ..add('sg');
      final c = cloud();
      expect(await c.findRegion(), 'sg');
      expect(kept.last.region, 'sg');
      expect(kept.last.checked, XiaomiCloud.regionCheck);
      expect(server.asked.where((a) => a.startsWith('region:')).length, XiaomiCloud.regions.length);
    });

    test('two regions: the one with the newest steps wins', () async {
      server.registered.addAll(['sg', 'us']);
      server.putDaily('steps', at(0, 0), {'steps': 900});
      expect(await cloud().findRegion(), 'us');
    });

    test('without an answer, the region with the newest data wins', () async {
      server
        ..silent.addAll(XiaomiCloud.regions)
        ..put('heart_rate', at(0, 9), {'time': sec(at(0, 9)), 'bpm': 60});
      final c = cloud(open(region: 'de'));
      expect(await c.findRegion(), 'us');
    });

    test('no answer at all keeps Xiaomi’s own country, then the phone’s', () async {
      server
        ..silent.addAll(XiaomiCloud.regions)
        ..refusesPost = true;
      final c = cloud(open(region: 'de'));
      expect(await c.findRegion(), 'de');
      final phone = XiaomiCloud(open(),
          keep: (k) async => kept.add(k),
          send: server.send,
          now: () => now,
          random: math.Random(7),
          country: () => 'CA');
      expect(await phone.findRegion(), 'us');
      expect(XiaomiCloud.regionOf('ca'), 'us');
      expect(XiaomiCloud.regionOf('UK'), 'de');
      expect(XiaomiCloud.regionOf('JP'), 'sg');
      expect(XiaomiCloud.regionOf('IN'), 'i2');
      expect(XiaomiCloud.regionOf('ZZ'), '');
    });

    test('an old session is renewed once and the question asked again', () async {
      server.put('stress', at(0, 9), {'stress': 30});
      final c = cloud();
      await c.refresh();
      server.service = 'changed-on-the-server';
      final rows = await c.between('stress', at(0, 0), now);
      expect(rows.single.value['stress'], 30);
      expect(server.logins, 2);
    });

    test('an old session answered in plain text is renewed too', () async {
      server.put('stress', at(0, 9), {'stress': 30});
      final c = cloud();
      await c.refresh();
      server
        ..service = 'changed-on-the-server'
        ..plainAuthErr = true;
      expect((await c.between('stress', at(0, 0), now)).single.value['stress'], 30);
      expect(server.logins, 2);
    });

    test('the session is renewed once a day so the pass token never dies', () async {
      final c = cloud();
      await c.refresh();
      expect(c.keys.renewed, now.millisecondsSinceEpoch);
      expect(XiaomiKeys.fromJson(jsonDecode(jsonEncode(c.keys.toJson())))!.renewed, c.keys.renewed);
      await c.renew();
      expect(server.logins, 1, reason: 'a fresh session is left alone');
      final day = cloud(c.keys.copyWith(renewed: now.subtract(const Duration(hours: 25)).millisecondsSinceEpoch));
      await day.renew();
      expect(server.logins, 2);
      expect(day.keys.renewed, now.millisecondsSinceEpoch);
    });

    test('a renewal that fails waits an hour and never stops the data', () async {
      var clock = now;
      final keys = server.keys
          .copyWith(ssecurity: server.secret, serviceToken: server.service, cUserId: 'c42', region: 'us');
      final c = XiaomiCloud(keys, keep: (k) async => kept.add(k), send: server.send, now: () => clock);
      server
        ..code = 70022
        ..put('stress', at(0, 9), {'stress': 30});
      await c.renew();
      await c.renew();
      expect(server.logins, 1);
      expect((await c.between('stress', at(0, 0), now)).single.value['stress'], 30);
      clock = now.add(const Duration(minutes: 61));
      await c.renew();
      expect(server.logins, 2);
    });

    test('falls back to the older way of asking when Xiaomi refuses the first, and keeps it', () async {
      server
        ..refusesGet = true
        ..put('stress', at(0, 9), {'stress': 30});
      final c = cloud();
      await c.refresh();
      expect((await c.between('stress', at(0, 0), now)).single.value['stress'], 30);
      expect(c.posts, isTrue);
      final before = server.gets;
      expect((await c.between('stress', at(0, 0), now)).single.value['stress'], 30);
      expect(server.gets, before, reason: 'it remembers what worked');
      expect(server.logins, 1, reason: 'a refused way of asking is not an expired session');
    });

    test('the new way is kept when it works', () async {
      server.put('stress', at(0, 9), {'stress': 30});
      final c = cloud();
      await c.refresh();
      await c.between('stress', at(0, 0), now);
      expect(c.posts, isFalse);
      expect(server.posts, 0);
    });

    test('reads every page', () async {
      for (var m = 0; m < 250; m++) {
        server.put('heart_rate', at(0, 3).add(Duration(minutes: m)), {'bpm': 60 + m % 5});
      }
      server.page = 100;
      final rows = await cloud().between('heart_rate', at(0, 0), now);
      expect(rows.length, 250);
      expect(rows.map((r) => r.time).toSet().length, 250);
    });

    test('tells offline, busy and broken apart', () async {
      final c = cloud();
      await c.refresh();
      Future<void> ask(XiaomiTrouble trouble) => expectLater(c.between('sleep', at(1, 0), now),
          throwsA(isA<XiaomiException>().having((e) => e.trouble, 'trouble', trouble)));
      server.status = 429;
      await ask(XiaomiTrouble.busy);
      server.status = 500;
      await ask(XiaomiTrouble.failed);
      server.offline = true;
      await ask(XiaomiTrouble.offline);
    });
  });

  group('records', () {
    XiaomiRow row(String k, DateTime t, Map<String, dynamic> value, {String sid = 'band'}) =>
        XiaomiRow(key: k, time: sec(t), value: value, sid: sid);

    test('a night brings its stages, HRV and breathing', () {
      final got = XiaomiHealth.sleep([row('sleep', at(0, 6, 30), night(0))]);
      final n = got.nights[key(0)]!;
      expect(n.staged, isTrue);
      expect(n.minutesOf(SleepStage.deep), 60);
      expect(n.minutesOf(SleepStage.rem), 90);
      expect(n.minutesOf(SleepStage.awake), 10, reason: 'the gap between two stages');
      expect(n.asleepMinutes, 440);
      expect(got.hrv, {key(0): [48.0, 30.0, 70.0]});
      expect(got.breaths, {key(0): [14.6]});
      expect(got.woke[key(0)], at(0, 6, 30));
    });

    test('QA-576 a night with a waking around midnight is one night with its HRV, also when it comes in two pulls', () {
      XiaomiRow part(DateTime from, DateTime to, int hrv) => row('sleep', to, {
            'bedtime': sec(from),
            'wake_up_time': sec(to),
            'avg_hrv': hrv,
            'items': [
              {'start_time': sec(from), 'end_time': sec(to), 'state': 3},
            ],
          });
      final before = part(at(2, 23), at(1, 7), 60);
      final evening = part(at(1, 22), at(1, 23, 50), 40), morning = part(at(0, 0, 15), at(0, 6, 30), 50);
      final got = XiaomiHealth.sleep([before, evening, morning]);
      expect({for (final e in got.nights.entries) e.key: e.value.totalMinutes}, {key(1): 480, key(0): 485});
      expect(got.hrv, {key(1): [60.0], key(0): [50.0]});

      final health = XiaomiHealth()..add('sleep', [evening], DateTime.now());
      expect(health.nights.keys, [key(1)]);
      health.add('sleep', [evening, morning], DateTime.now());
      expect(health.nights.keys, [key(0)]);
      expect(health.days[HealthMetric.sleep], {key(0): [485.0]});
    });

    test('the daily summary adds HRV and breathing to the night with stages', () {
      final got = XiaomiHealth.sleep([
        row('sleep', at(0, 6, 30), stages(0)),
        row('sleep', at(0, 0), summary(0, hrv: 52)),
      ]);
      final n = got.nights[key(0)]!;
      expect(n.minutesOf(SleepStage.deep), 60);
      expect(n.asleepMinutes, 440, reason: 'the same night is counted once');
      expect(got.hrv[key(0)]!.first, 52.0);
      expect(got.breaths, {key(0): [14.6]});
      final alone = XiaomiHealth.sleep([row('sleep', at(0, 0), summary(0))]).nights[key(0)]!;
      expect(alone.staged, isFalse);
      expect(alone.asleepMinutes, 450);
    });

    test('stage codes follow the Mi Fitness app', () {
      final bed = sec(at(1, 23)), wake = bed + 4 * 3600;
      final value = {
        'bedtime': bed,
        'wake_up_time': wake,
        'items': [
          {'start_time': bed, 'end_time': bed + 600, 'state': 0},
          {'start_time': bed + 600, 'end_time': bed + 3600, 'state': 3},
          {'start_time': bed + 3600, 'end_time': bed + 7200, 'state': 2},
          {'start_time': bed + 7200, 'end_time': bed + 10800, 'state': 4},
          {'start_time': bed + 10800, 'end_time': bed + 12600, 'state': 1},
          {'start_time': bed + 12600, 'end_time': wake, 'state': 5},
        ],
      };
      final n = XiaomiHealth.sleep([row('sleep', at(0, 3), value)]).nights.values.single;
      expect(n.minutesOf(SleepStage.awake), 40);
      expect(n.minutesOf(SleepStage.light), 50);
      expect(n.minutesOf(SleepStage.deep), 60);
      expect(n.minutesOf(SleepStage.rem), 60);
      expect(n.minutesOf(SleepStage.asleep), 30);
    });

    test('a flat record and one in milliseconds read the same', () {
      final flat = (night(0)['segment_details'] as List).single as Map<String, dynamic>;
      final inMs = {
        ...flat,
        'bedtime': (flat['bedtime'] as int) * 1000,
        'wake_up_time': (flat['wake_up_time'] as int) * 1000,
      };
      for (final value in [flat, inMs]) {
        expect(XiaomiHealth.sleep([row('watch_night_sleep', at(0, 6, 30), value)]).nights[key(0)]!.asleepMinutes, 440);
      }
    });

    test('the phone’s guess never sits beside the band’s night', () {
      final bed = sec(at(1, 21)), wake = sec(at(0, 9));
      final guess = {'bedtime': bed, 'wake_up_time': wake, 'items': <Object>[]};
      final rows = [
        row('sleep', at(0, 9), guess, sid: 'hlth.gen_1'),
        row('sleep', at(0, 6, 30), night(0)),
      ];
      expect(XiaomiHealth.sleep(rows).nights[key(0)]!.asleepMinutes, 440);
      expect(XiaomiHealth.sleep(rows.take(1).toList()).nights[key(0)]!.asleepMinutes, 720);
    });

    test('impossible numbers are left out', () {
      final got = XiaomiHealth.sleep([row('sleep', at(0, 6, 30), night(0, hrv: 999, breath: 0))]);
      expect(got.hrv, isEmpty);
      expect(got.breaths, isEmpty);
      expect(got.nights, isNotEmpty);
      final points = XiaomiHealth.points([
        row('spo2', at(0, 3), {'spo2': 0}),
        row('spo2', at(0, 4), {'spo2': 97}),
        row('spo2', at(-2, 4), {'spo2': 98}),
        row('spo2', at(0, 5), {'spo2': 'x'}),
      ], const ['spo2'], 50, 100, now);
      expect(points, [(at: at(0, 4), value: 97.0)]);
    });

    test('steps count the band once and the phone only without a band', () {
      final rows = [
        row('steps', at(0, 8), {'steps': 100, 'distance': 70}),
        row('steps', at(0, 8), {'steps': 100, 'distance': 70}),
        row('steps', at(0, 8), {'steps': 104}, sid: 'hlth.gen_1'),
        row('steps', at(0, 9), {'steps': 50, 'distance': 35}),
        row('steps', at(0, 10), {'steps': 900}, sid: 'hlth.gen_1'),
        row('steps', at(1, 10), {'steps': 300}, sid: 'hlth.gen_1'),
      ];
      expect(XiaomiHealth.totals(rows, 'steps', now), {key(0): 150.0, key(1): 300.0});
      expect(XiaomiHealth.totals(rows, 'distance', now), {key(0): 105.0});
    });

    test('resting heart rate lands on its own day wherever the phone is', () {
      final h = XiaomiHealth()
        ..add('resting', [
          row('resting_heart_rate', at(0, 9), {'date_time': sec(at(0, 0)), 'bpm': 56}),
          row('resting_heart_rate', at(1, 9), {'date_time': DateTime.utc(2026, 12, 15).millisecondsSinceEpoch ~/ 1000, 'bpm': 58}),
        ], now);
      expect(h.days[HealthMetric.restingHr], {key(0): [56.0], key(1): [58.0]});
      expect(h.readings[HealthMetric.restingHr], isNull);
    });

    test('stress gives a number for the day and the readings behind it', () {
      final h = XiaomiHealth()
        ..add('stress', [
          for (final (m, v) in [(0, 20), (30, 40), (60, 30)])
            row('stress', at(0, 9).add(Duration(minutes: m)), {'stress': v}),
        ], now);
      expect(h.days[HealthMetric.stress], {key(0): [30.0, 20.0, 40.0]});
      expect(h.readings[HealthMetric.stress]!.last, (at: at(0, 10), value: 30.0));
      expect(h.last['stress'], at(0, 10));
    });
  });

  group('syncing', () {
    void fill() {
      for (var d = 0; d < 20; d++) {
        server
          ..put('sleep', at(d, 6, 30), stages(d))
          ..putDaily('sleep', at(d, 0), summary(d, hrv: 40 + d))
          ..put('resting_heart_rate', at(d, 9), {'date_time': sec(at(d, 0)), 'bpm': 55 + d % 4})
          ..put('stress', at(d, 12), {'stress': 20 + d})
          ..put('steps', at(d, 12), {'steps': 5000 + d, 'distance': 3500})
          ..put('calories', at(d, 12), {'calories': 320})
          ..put('heart_rate', at(d, 12), {'bpm': 70})
          ..put('spo2', at(d, 3), {'spo2': 97});
      }
      server.putSport('outdoor_running', at(1, 7), 30, {'calories': 280, 'avg_hrm': 151, 'max_hrm': 174, 'distance': 5010});
    }

    void days(int count) {
      for (var d = 0; d < count; d++) {
        server
          ..putDaily('steps', at(d, 0), {'steps': 8000 + d, 'distance': 6000 + d, 'calories': 300})
          ..putDaily('heart_rate', at(d, 0), {'avg_hr': 72, 'min_hr': 48, 'max_hr': 150, 'avg_rhr': 55})
          ..putDaily('spo2', at(d, 0), {'avg_spo2': 97, 'min_spo2': 92, 'max_spo2': 100})
          ..putDaily('stress', at(d, 0), {'avg_stress': 31, 'min_stress': 5, 'max_stress': 78})
          ..putDaily('calories', at(d, 0), {'calories': 410 + d});
      }
    }

    test('the first time fills everything in', () async {
      fill();
      final h = XiaomiHealth();
      var landed = 0;
      expect(await XiaomiSync(cloud(), h).pull(now, landed: () => landed++), isTrue);
      expect(landed, XiaomiHealth.groups.length);
      expect(h.nights.length, 20);
      expect(h.days[HealthMetric.hrv]!.length, 20);
      expect(h.days[HealthMetric.respiration]!.length, 20);
      expect(h.days[HealthMetric.restingHr]!.length, 20);
      expect(h.days[HealthMetric.stress]!.length, 20);
      expect(h.steps.length, 20);
      expect(h.days[HealthMetric.heartRate]!.length, XiaomiHealth.heavyDays);
      expect(h.nights[key(3)]!.minutesOf(SleepStage.deep), 60);
      expect(h.days[HealthMetric.hrv]![key(3)]!.first, 43.0);
      expect(h.workouts.values.single.kcal, 280);
      expect(h.at, now);
      expect(server.asked, isNot(contains('latest')), reason: 'that call needs a time nobody has pinned down');
    });

    test('reads again after ten minutes, or at once when asked', () async {
      fill();
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h);
      await sync.pull(now);
      server.asked.clear();
      expect(await sync.pull(now.add(const Duration(minutes: 2))), isFalse);
      expect(server.asked, isEmpty);
      server.put('steps', at(0, 15), {'steps': 640});
      expect(await sync.pull(now.add(const Duration(minutes: 4)), force: true), isTrue);
      expect(h.steps[key(0)], 5640);
      expect(h.steps[key(1)], 5001);
      server.put('steps', at(1, 0, 30), {'steps': 7});
      server.asked.clear();
      await sync.pull(now.add(const Duration(minutes: 15)));
      expect(h.steps[key(1)], 5008, reason: 'yesterday is read whole, its first hours too');
      expect(server.asked.toSet(),
          containsAll(['sleep', 'daily:sleep', 'resting_heart_rate', 'stress', 'single_stress', 'steps', 'calories']));
      expect(server.asked, isNot(contains('latest')));
    });

    test('an account saved in the wrong region is moved and read again in full', () async {
      fill();
      final h = XiaomiHealth()..done['stress'] = now.subtract(const Duration(minutes: 30));
      final c = cloud(open(region: 'sg'));
      await XiaomiSync(c, h).pull(now);
      expect(c.keys.region, 'us');
      expect(c.keys.checked, XiaomiCloud.regionCheck);
      expect(h.days[HealthMetric.stress]!.length, 20, reason: 'the whole month, not just since the last read');
      server.asked.clear();
      await XiaomiSync(c, h).pull(now.add(const Duration(minutes: 20)));
      expect(server.asked.where((a) => a.startsWith('region:')), isEmpty, reason: 'asked once');
    });

    test('one small question tells whether the band has sent anything new', () async {
      fill();
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h, pause: Duration.zero);
      await sync.pull(now);
      server.asked.clear();
      expect(await sync.moved(now), isFalse);
      expect(server.asked.length, 1);
      server.put('heart_rate', at(0, 12, 40), {'bpm': 72});
      expect(await sync.moved(now), isTrue);
      await sync.pull(now, force: true);
      expect(await sync.moved(now), isFalse);
    });

    test('without a heart rate it goes by the steps, and with nothing yet it reads everything', () async {
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h, pause: Duration.zero);
      expect(await sync.moved(now), isTrue);
      expect(server.asked, isEmpty);
      server.put('steps', at(0, 9), {'steps': 900});
      await sync.pull(now);
      expect(await sync.moved(now), isFalse);
      server.put('steps', at(0, 10), {'steps': 300}, sid: 'hlth.gen_phone');
      expect(await sync.moved(now), isFalse, reason: 'the phone’s own steps are not the band');
      server.put('steps', at(0, 11), {'steps': 300});
      expect(await sync.moved(now), isTrue);
    });

    test('one past day can be asked for, with its spot checks and nothing from the days around it', () async {
      server
        ..put('heart_rate', at(3, 23, 50), {'bpm': 50})
        ..put('heart_rate', at(2, 0, 10), {'bpm': 61})
        ..put('heart_rate', at(2, 14), {'bpm': 88})
        ..put('single_heart_rate', at(2, 14, 30), {'bpm': 90})
        ..put('heart_rate', at(1, 0, 5), {'bpm': 52});
      final sync = XiaomiSync(cloud(), XiaomiHealth(), pause: Duration.zero);
      final got = await sync.readings(HealthMetric.heartRate, at(2, 0), at(1, 0));
      expect([for (final r in got) r.value], [61, 88, 90]);
      expect(await sync.readings(HealthMetric.hrv, at(2, 0), at(1, 0)), isEmpty);
    });

    test('a past day still comes when only its spot checks cannot be read, and fails when the day cannot', () async {
      server.put('stress', at(2, 9), {'stress': 33});
      final sync = XiaomiSync(cloud(), XiaomiHealth(), pause: Duration.zero);
      server.stumbles['single_stress'] = 9;
      expect((await sync.readings(HealthMetric.stress, at(2, 0), at(1, 0))).single.value, 33);
      server.stumbles['stress'] = 9;
      await expectLater(sync.readings(HealthMetric.stress, at(2, 0), at(1, 0)), throwsA(isA<XiaomiException>()));
    });

    test('days away from the app are filled in later', () async {
      fill();
      final h = XiaomiHealth();
      await XiaomiSync(cloud(), h).pull(now);
      final later = now.add(const Duration(days: 6));
      for (var d = 1; d <= 6; d++) {
        server.put('stress', now.add(Duration(days: d, hours: -1)), {'stress': 50});
      }
      await XiaomiSync(cloud(), h).pull(later);
      expect(h.days[HealthMetric.stress]!.length, 26);
    });

    test('a nap never replaces the night it follows', () async {
      server.put('sleep', at(2, 6, 30), night(2), time: sec(at(3, 23)));
      final nap = {'bedtime': sec(at(2, 14)), 'wake_up_time': sec(at(2, 14, 30)), 'items': <Object>[]};
      server.put('sleep', at(2, 14, 30), nap);
      final h = XiaomiHealth()..done['sleep'] = now.subtract(const Duration(minutes: 11));
      await XiaomiSync(cloud(), h).pull(now);
      expect(h.nights[key(2)]!.asleepMinutes, 440);
      expect(h.nights[key(2)]!.napMinutes, 30);
    });

    test('no internet keeps what was there', () async {
      fill();
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h);
      await sync.pull(now);
      final before = jsonEncode(h.toJson());
      server.offline = true;
      await expectLater(sync.pull(now, force: true), throwsA(isA<XiaomiException>()));
      expect(jsonEncode(h.toJson()), before);
    });

    test('spot checks count, older ones stay out', () async {
      server
        ..put('heart_rate', at(0, 9), {'time': sec(at(0, 9)), 'bpm': 70})
        ..put('single_heart_rate', at(0, 10), {'time': sec(at(0, 10)), 'bpm': 88})
        ..put('single_heart_rate', at(9, 10), {'time': sec(at(9, 10)), 'bpm': 120});
      final h = XiaomiHealth();
      await XiaomiSync(cloud(), h).pull(now);
      expect(h.days[HealthMetric.heartRate], {key(0): [79.0, 70.0, 88.0]});
      expect(h.readings[HealthMetric.heartRate]!.last, (at: at(0, 10), value: 88.0));
    });

    test('signing out in the middle of a sync leaves nothing behind', () async {
      fill();
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h);
      final pulling = sync.pull(now);
      sync.stopped = true;
      expect(await pulling, isFalse);
      expect(h.isEmpty, isTrue);
      expect(h.at, isNull);
      expect(h.done, isEmpty);
    });

    test('the account the numbers belong to is kept with them', () {
      final h = XiaomiHealth()..owner = XiaomiCloud.ownerOf('42');
      expect(h.owner, hasLength(16));
      expect(h.owner, isNot(XiaomiCloud.ownerOf('43')));
      expect((XiaomiHealth()..load(jsonDecode(jsonEncode(h.toJson())))).owner, h.owner);
      expect((h..clear()).owner, isEmpty);
    });

    test('a background sync is handed over once, and only if it is newer and the same account', () async {
      fill();
      final behind = XiaomiHealth()..owner = XiaomiCloud.ownerOf('42');
      final app = XiaomiHealth()..load(jsonDecode(jsonEncode(behind.toJson())));
      await XiaomiSync(cloud(), behind).pull(now);
      final left = jsonDecode(jsonEncode(behind.toJson(recent: true)));
      expect(app.takeNewer(left), isTrue);
      expect(app.nights.length, 20);
      expect(app.days[HealthMetric.stress], behind.days[HealthMetric.stress]);
      expect(app.readings[HealthMetric.stress], behind.readings[HealthMetric.stress]);
      expect(app.at, now);
      expect(app.takeNewer(left), isFalse);
      final other = XiaomiHealth()..owner = XiaomiCloud.ownerOf('43');
      expect(other.takeNewer(left), isFalse);
      expect(other.isEmpty, isTrue);
      expect(app.takeNewer(null), isFalse);
      expect(app.takeNewer('nonsense'), isFalse);
      expect(app.nights.length, 20);
    });

    test('stress still shows when Xiaomi only has the day’s summary', () async {
      server
        ..putDaily('stress', at(3, 0), {'avg_stress': 41, 'min_stress': 12, 'max_stress': 80})
        ..putDaily('stress', at(2, 0), {'avg_stress': 35, 'min_stress': 0, 'max_stress': 60})
        ..putDaily('stress', at(1, 0), {'avg_stress': 0})
        ..putDaily('stress', at(0, 0), {'avg_stress': 50, 'min_stress': 50, 'max_stress': 50})
        ..put('stress', at(0, 9), {'stress': 20})
        ..put('stress', at(0, 10), {'stress': 30});
      final h = XiaomiHealth();
      expect(await XiaomiSync(cloud(), h).pull(now), isTrue);
      expect(h.days[HealthMetric.stress], {
        key(3): [41, 12, 80],
        key(2): [35, 35, 35],
        key(0): [50, 20, 50],
      }, reason: 'the average is Xiaomi’s own, and today’s readings can only widen it');
      expect(h.last['stress'], at(0, 10));
      expect(h.readings[HealthMetric.stress]!.map((r) => r.value), [20, 30]);
    });

    test('a one-off server error is asked again, so the first sync misses nothing', () async {
      fill();
      server.stumbles.addAll({'sleep': 1, 'daily:sleep': 1, 'stress': 1, 'steps': 1});
      final h = XiaomiHealth();
      expect(await XiaomiSync(cloud(), h, pause: Duration.zero).pull(now), isTrue);
      expect(h.done.keys, unorderedEquals(XiaomiHealth.groups.keys));
      expect(h.nights.length, 20);
      expect(h.days[HealthMetric.hrv]!.length, 20);
      expect(h.days[HealthMetric.stress]!.length, 20);
    });

    test('a group that keeps failing is read in full the next time, the rest still lands', () async {
      fill();
      server.stumbles['sleep'] = -1;
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h, pause: Duration.zero);
      expect(await sync.pull(now), isTrue);
      expect(h.nights, isEmpty);
      expect(h.done.containsKey('sleep'), isFalse);
      expect(h.days[HealthMetric.stress]!.length, 20);
      server.stumbles.clear();
      server.asked.clear();
      await sync.pull(now.add(const Duration(minutes: 2)));
      expect(h.nights.length, 20);
      expect(server.asked, unorderedEquals(['sleep', 'daily:sleep']));
    });

    test('the day’s stress still comes in when the single readings cannot be read', () async {
      server
        ..stumbles['stress'] = -1
        ..putDaily('stress', at(0, 0), {'avg_stress': 41, 'min_stress': 12, 'max_stress': 80});
      final h = XiaomiHealth();
      expect(await XiaomiSync(cloud(), h, pause: Duration.zero).pull(now), isTrue);
      expect(h.days[HealthMetric.stress], {key(0): [41, 12, 80]});
    });

    test('one odd record never stops the rest', () async {
      fill();
      server.rows['stress']!.add({'key': 'stress', 'time': sec(at(0, 13)), 'sid': 'band', 'value': '{"stress":[1,2]}'});
      server.rows['sleep']!.add({'key': 'sleep', 'time': sec(at(0, 13)), 'sid': 'band', 'value': '{"segment_details":{"a":1}}'});
      final h = XiaomiHealth();
      expect(await XiaomiSync(cloud(), h).pull(now), isTrue);
      expect(h.days[HealthMetric.stress]!.length, 20);
      expect(h.nights.length, 20);
    });

    test('every day shows the numbers Mi Fitness shows, three months back', () async {
      fill();
      days(120);
      final h = XiaomiHealth();
      await XiaomiSync(cloud(), h).pull(now);
      expect(h.steps.length, XiaomiHealth.keptDays);
      expect(h.steps[key(1)], 8001, reason: 'not the 5001 counted from the single rows');
      expect(h.steps[key(80)], 8080);
      expect(h.days[HealthMetric.distance]![key(4)], [6004.0]);
      expect(h.days[HealthMetric.activeKcal]![key(40)], [450.0]);
      expect(h.days[HealthMetric.heartRate]![key(60)], [72.0, 48.0, 150.0]);
      expect(h.days[HealthMetric.spo2]![key(60)], [97.0, 92.0, 100.0]);
      expect(h.days[HealthMetric.stress]![key(2)], [31.0, 5.0, 78.0]);
      expect(h.readings[HealthMetric.heartRate]!.every((r) => !r.at.isBefore(at(1, 0))), isTrue);
    });

    test('today can only grow past the total that Xiaomi has so far', () async {
      server
        ..putDaily('steps', at(0, 0), {'steps': 3000, 'distance': 2100})
        ..putDaily('heart_rate', at(0, 0), {'avg_hr': 70, 'min_hr': 55, 'max_hr': 110})
        ..put('steps', at(0, 8), {'steps': 2800, 'distance': 2000})
        ..put('steps', at(0, 15), {'steps': 900, 'distance': 650})
        ..put('heart_rate', at(0, 15), {'bpm': 141});
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h, pause: Duration.zero);
      await sync.pull(now);
      expect(h.steps[key(0)], 3700);
      expect(h.days[HealthMetric.distance]![key(0)], [2650.0]);
      expect(h.days[HealthMetric.heartRate]![key(0)], [70.0, 55.0, 141.0]);
      server.daily.clear();
      server.putDaily('steps', at(0, 0), {'steps': 4200, 'distance': 3000});
      await sync.pull(now, force: true);
      expect(h.steps[key(0)], 4200);
    });

    test('a day Xiaomi has closed is not changed by counting its rows again', () async {
      server
        ..putDaily('steps', at(1, 0), {'steps': 9000, 'distance': 6400})
        ..putDaily('heart_rate', at(1, 0), {'avg_hr': 68, 'min_hr': 50, 'max_hr': 132})
        ..put('steps', at(1, 9), {'steps': 4000, 'distance': 2800})
        ..put('heart_rate', at(1, 9), {'bpm': 99});
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h, pause: Duration.zero);
      await sync.pull(now);
      server.stumbles.addAll({'daily:steps': 9, 'daily:heart_rate': 9});
      await sync.pull(now, force: true);
      expect(h.steps[key(1)], 9000);
      expect(h.days[HealthMetric.distance]![key(1)], [6400.0]);
      expect(h.days[HealthMetric.heartRate]![key(1)]!.first, 68.0);
      final back = XiaomiHealth()..load(jsonDecode(jsonEncode(h.toJson())));
      expect(back.tells('steps', key(1)), isTrue);
      expect(back.tells('steps', key(2)), isFalse);
    });

    test('a band that was away for days fills every one of them in', () async {
      for (var d = 8; d < 20; d++) {
        server
          ..put('heart_rate', at(d, 12), {'bpm': 70})
          ..put('steps', at(d, 12), {'steps': 5000})
          ..put('sleep', at(d, 6, 30), night(d));
      }
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h, pause: Duration.zero);
      for (var d = 7; d > 0; d--) {
        await sync.pull(at(d, 20), force: true);
      }
      for (var d = 0; d < 8; d++) {
        server
          ..put('heart_rate', at(d, 12), {'bpm': 64})
          ..put('steps', at(d, 12), {'steps': 6000})
          ..put('sleep', at(d, 6, 30), night(d));
      }
      await sync.pull(now, force: true);
      expect([for (var d = 0; d < 8; d++) h.steps[key(d)]], everyElement(6000));
      expect([for (var d = 0; d < 8; d++) h.nights.containsKey(key(d))], everyElement(isTrue));
      expect(h.days[HealthMetric.heartRate]!.keys, containsAll([for (var d = 0; d < 7; d++) key(d)]));
    });

    test('what an older version saved is read once more in full', () async {
      fill();
      days(60);
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h, pause: Duration.zero);
      await sync.pull(now);
      final old = jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>
        ..remove('v')
        ..remove('told')
        ..['steps'] = {key(0): 5000, key(1): 5001};
      final back = XiaomiHealth()..load(old);
      expect(back.done, isEmpty);
      expect(back.steps[key(1)], 5001);
      await XiaomiSync(cloud(), back, pause: Duration.zero).pull(now);
      expect(back.steps.length, 60);
      expect(back.steps[key(1)], 8001);
    });

    test('a zone far from Greenwich still gets today’s total', () {
      final marks = [for (final h in [0, 9, 15, 23]) XiaomiCloud.dayMark(DateTime(2026, 12, 16, h))];
      expect(marks.toSet(), {DateTime.utc(2026, 12, 16).millisecondsSinceEpoch ~/ 1000});
    });

    test('workouts come with what the band measured, and odd ones stay out', () async {
      server
        ..putSport('outdoor_running', at(1, 7), 32,
            {'calories': 301, 'total_cal': 350, 'avg_hrm': 148, 'max_hrm': 171, 'min_hrm': 90, 'distance': 5230, 'steps': 5100})
        ..putSport('strength_training', at(2, 18), 55, {'calories': 240, 'avg_hrm': 118, 'max_hrm': 20})
        ..putSport('indoor_running', at(3, 18), 20, {'calories': 0, 'avg_hrm': 0, 'distance': 0})
        ..putSport('outdoor_walking', at(4, 18), 20, {'calories': 90}, deleted: true)
        ..putSport('outdoor_walking', at(5, 18), 2000, {'calories': 90})
        ..putSport('outdoor_walking', at(100, 18), 20, {'calories': 90});
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h, pause: Duration.zero);
      await sync.pull(now);
      final got = h.workouts.values.toList()..sort((a, b) => b.start.compareTo(a.start));
      expect(got.length, 3);
      expect((got[0].exerciseId, got[0].seconds, got[0].kcal, got[0].heart, got[0].peak, got[0].meters),
          ('outdoor-run', 1920, 301, 148, 171, 5230.0));
      expect((got[0].start, got[0].end), (at(1, 7), at(1, 7, 32)));
      expect((got[1].exerciseId, got[1].kcal, got[1].heart, got[1].peak), (null, 240, 118, null));
      expect((got[2].kcal, got[2].heart, got[2].meters), (null, null, null));
      final back = XiaomiHealth()..load(jsonDecode(jsonEncode(h.toJson())));
      expect(back.workouts.length, 3);
      expect(back.workouts.values.first.toJson(), h.workouts.values.first.toJson());
      server.stumbles['sports'] = 9;
      expect(await sync.pull(now, force: true), isFalse);
      expect(h.workouts.length, 3, reason: 'one part that fails never empties what was there');
    });

    test('one part that never works is no trouble while the rest does', () async {
      fill();
      server.stumbles['sports'] = -1;
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h, pause: Duration.zero);
      expect(await sync.pull(now), isTrue);
      server.asked.clear();
      expect(await sync.pull(now.add(const Duration(minutes: 2))), isFalse);
      expect(server.asked.toSet(), {'sports'});
      expect(h.at, now);
      for (final key in [...XiaomiHealth.groups.values.expand((k) => k), ...XiaomiHealth.reports.values.map((k) => 'daily:$k')]) {
        server.stumbles[key] = -1;
      }
      await expectLater(sync.pull(now.add(const Duration(minutes: 3)), force: true), throwsA(isA<XiaomiException>()));
    });

    test('comes back the same after a restart', () async {
      fill();
      final h = XiaomiHealth();
      await XiaomiSync(cloud(), h).pull(now);
      final back = XiaomiHealth()..load(jsonDecode(jsonEncode(h.toJson())));
      expect(jsonEncode(back.toJson()), jsonEncode(h.toJson()));
      expect(back.since('stress', now), at(1, 0));
      expect((XiaomiHealth()..load('nonsense')).isEmpty, isTrue);
    });
  });
}
