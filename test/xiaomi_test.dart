import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/xiaomi_cloud.dart';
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
  final Set<String> hidden = {};
  final Map<String, List<Map<String, dynamic>>> rows = {};
  final List<String> asked = [];

  XiaomiKeys get keys => XiaomiKeys(userId: '42', passToken: pass, deviceId: device);

  void put(String key, DateTime at, Map<String, dynamic> value, {String sid = 'band', int? time}) {
    final seconds = time ?? at.millisecondsSinceEpoch ~/ 1000;
    (rows[key] ??= []).add({'key': key, 'time': seconds, 'sid': sid, 'value': jsonEncode(value)});
  }

  static Map<String, String> cookies(Map<String, String> headers) => {
        for (final pair in (headers['cookie'] ?? '').split('; '))
          if (pair.contains('=')) pair.substring(0, pair.indexOf('=')): pair.substring(pair.indexOf('=') + 1),
      };

  Future<XiaomiReply> send(String method, Uri url, Map<String, String> headers, [String? form]) async {
    if (offline) throw const XiaomiException(XiaomiTrouble.offline);
    expect(url.scheme, 'https');
    final sent = cookies(headers);
    if (url.path == '/longPolling/loginUrl') return _door(url, sent);
    if (url.path == '/lp/s') return _wait(url);
    if (url.host == 'account.xiaomi.com') return _account(url, sent);
    expect(sent.containsKey('passToken'), isFalse, reason: 'the sign-in secret only ever goes to the account page');
    if (url.host == 'sts-hlth.io.mi.com') return _sts(url);
    return _data(url, sent, form!);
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
    expect(sent['deviceId'], device);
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

  XiaomiReply _data(Uri url, Map<String, String> sent, String form) {
    if (status != 200) return _reply('busy', status: status);
    final fields = Uri.splitQueryString(form);
    final signed = XiaomiSeal.signedNonce(secret, fields['_nonce']!);
    String sign(String text) => base64.encode(sha1.convert(utf8.encode(text)).bytes);
    final plain = utf8.decode(XiaomiSeal.rc4(signed, base64.decode(fields['data']!)));
    expect(utf8.decode(XiaomiSeal.rc4(signed, base64.decode(fields['rc4_hash__']!))),
        sign('POST&${url.path}&data=$plain&$signed'));
    expect(fields['signature'],
        sign('POST&${url.path}&data=${fields['data']}&rc4_hash__=${fields['rc4_hash__']}&$signed'));
    expect(sent['PassportDeviceId'], device);
    XiaomiReply seal(Object body) =>
        _reply(base64.encode(XiaomiSeal.rc4(signed, utf8.encode(jsonEncode(body)))));
    if (sent['serviceToken'] != service) {
      if (plainAuthErr) return _reply(jsonEncode({'code': 2, 'message': 'auth err'}));
      return seal({'code': 3, 'message': 'please login'});
    }
    expect(sent['cUserId'], 'c42');
    final payload = jsonDecode(plain) as Map<String, dynamic>;
    final here = url.host == XiaomiCloud.hostOf(home);
    if (url.path.endsWith('get_latest_fitness_data')) {
      asked.add('latest');
      return seal({
        'code': 0,
        'result': {
          'data_list': [
            if (here)
              for (final p in payload['params'] as List)
                ...([...?rows[p['key']]]..sort((a, b) => (b['time'] as int).compareTo(a['time'] as int)))
                    .take(p['limit'] as int),
          ],
        },
      });
    }
    final key = payload['key'] as String;
    asked.add(key);
    final all = [
      if (here && !hidden.contains(key))
        for (final r in rows[key] ?? const <Map<String, dynamic>>[])
          if (r['time'] as int case final at when at >= (payload['start_time'] as int) && at <= (payload['end_time'] as int)) r,
    ]..sort((a, b) => (b['time'] as int).compareTo(a['time'] as int));
    final from = int.parse(payload['next_key'] as String? ?? '0');
    final to = math.min(all.length, from + page);
    return seal({
      'code': 0,
      'result': {
        'data_list': all.sublist(math.min(from, all.length), to),
        'has_more': to < all.length,
        if (to < all.length) 'next_key': '$to',
      },
    });
  }
}

void main() {
  final now = DateTime(2026, 12, 16, 15, 30);
  DateTime at(int back, int hour, [int minute = 0]) => DateTime(2026, 12, 16 - back, hour, minute);
  int sec(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;
  String key(int back) => HealthMetrics.dayKey(DateTime(2026, 12, 16 - back));

  late FakeXiaomi server;
  late List<XiaomiKeys> kept;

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

  group('signing', () {
    test('matches what the original sync app sends', () {
      const secret = 'AwoRGB8mLTQ7QklQV15lbA==';
      const plain = '{"key":"stress","start_time":1765774800,"end_time":1765900000,"reverse":true,"note":"é✓"}';
      final seal = XiaomiSeal.of('/app/v1/data/get_fitness_data_by_time', secret, plain, 'BRAbJjE8R1JdaHN+');
      expect(seal.nonce, '+ZRx0vpm/oKGBblv2jBk0xljI0GrpuGzACSSK5Etmpw=');
      expect(seal.form['data'],
          'T0Zf/G9SFWmYlsxg+Ax+Tm8RbylLOq46VrncjB95RZvS6PqFI147EWOQN7ITfHGEcr0Un+uix8+CBTWqOoCBfqYFe5WjaYxfnlHtxLejz5ES94sa61E1kkA0g5U=');
      expect(seal.form['rc4_hash__'], 'ZQt4w0Ebdx+ZhfRWxDk+NH5UXwZ2Cr1+Z6eNkw==');
      expect(seal.form['signature'], 'ebaGRRCqxB7p3tZCcGiwXOPSXPA=');
      expect(seal.open(seal.form['data']!), plain);
      expect(XiaomiSeal.clientSign('7823495872345987072', secret), 'YA+3H4GK732/+F6IN5FtpLWcFus=');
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
      final keys = server.keys.copyWith(ssecurity: 's', serviceToken: 't', region: 'us');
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

  group('session', () {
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

    test('goes to the region with the newest data', () async {
      server.home = 'sg';
      server.put('heart_rate', at(0, 9), {'time': sec(at(0, 9)), 'bpm': 60});
      final c = cloud();
      expect(await c.findRegion(), 'sg');
      expect(kept.last.region, 'sg');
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

    test('reads every page', () async {
      for (var m = 0; m < 250; m++) {
        server.put('heart_rate', at(0, 1).add(Duration(minutes: m)), {'bpm': 60 + m % 5});
      }
      server.page = 100;
      final rows = await cloud().between('heart_rate', at(0, 0), now);
      expect(rows.length, 250);
      expect(rows.map((r) => r.time).toSet().length, 250);
    });

    test('tells offline, busy and broken apart', () async {
      final c = cloud();
      await c.refresh();
      Future<void> ask(XiaomiTrouble trouble) => expectLater(c.latest(const ['sleep'], 1),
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
          ..put('sleep', at(d, 6, 30), night(d, hrv: 40 + d))
          ..put('resting_heart_rate', at(d, 9), {'date_time': sec(at(d, 0)), 'bpm': 55 + d % 4})
          ..put('stress', at(d, 12), {'stress': 20 + d})
          ..put('steps', at(d, 12), {'steps': 5000 + d, 'distance': 3500})
          ..put('calories', at(d, 12), {'calories': 320})
          ..put('heart_rate', at(d, 12), {'bpm': 70})
          ..put('spo2', at(d, 3), {'spo2': 97});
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
      expect(h.at, now);
    });

    test('after that it only asks for what changed', () async {
      fill();
      final h = XiaomiHealth();
      final sync = XiaomiSync(cloud(), h);
      await sync.pull(now);
      server.asked.clear();
      expect(await sync.pull(now.add(const Duration(minutes: 2))), isFalse);
      expect(server.asked.toSet(), {'latest'});
      server.put('steps', at(0, 15), {'steps': 640});
      server.asked.clear();
      expect(await sync.pull(now.add(const Duration(minutes: 4))), isTrue);
      expect(server.asked.where((k) => k != 'latest'), ['steps']);
      expect(h.steps[key(0)], 5640);
      expect(h.steps[key(1)], 5001);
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
      final h = XiaomiHealth()..done['sleep'] = now;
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
      await expectLater(sync.pull(now), throwsA(isA<XiaomiException>()));
      expect(jsonEncode(h.toJson()), before);
    });

    test('spot checks count even when the time list leaves them out, older ones stay out', () async {
      server
        ..hidden.add('single_heart_rate')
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
