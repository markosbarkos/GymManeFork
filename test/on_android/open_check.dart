import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:gymmane/main.dart' as app;
import 'package:gymmane/services/local_store.dart';

const _keys = '{"user":"1000","pass":"check","device":"wb_check","secret":"MTIzNDU2Nzg5MDEyMzQ1Ng==",'
    '"service":"check","region":"us"}';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = _NoInternet();
  await Store.instance.init();
  if (Store.instance.load().isEmpty) {
    await Store.instance.save(_sample());
    await Future<void>.delayed(const Duration(seconds: 2));
  }
  await const MethodChannel('gymmane/xiaomi').invokeMethod<bool>('save', {'keys': _keys});
  await app.main();
}

@pragma('vm:entry-point')
Future<void> bandSync() {
  HttpOverrides.global = _NoInternet();
  return app.bandSync();
}

class _NoInternet extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => super.createHttpClient(context)
    ..connectionFactory = (url, proxyHost, proxyPort) => throw const SocketException('No internet in this check');
}

Map<String, dynamic> _sample() {
  final now = DateTime.now();
  String at(int days, int hour) => DateTime(now.year, now.month, now.day - days, hour).toIso8601String();
  return {
    'onboarded': true,
    'profile': {'name': 'Check', 'sex': 'male', 'age': 28, 'born': 1998, 'h': 178, 'w': 78, 'act': 1.55, 'goal': 4},
    'units': 'kg',
    'theme': 'dark',
    'sessions': [
      for (var day = 30; day > 0; day -= 3)
        {
          'd': at(day, 18),
          'dur': 2700,
          'ex': [
            {
              'id': 'EIeI8Vf',
              'n': 'Barbell Bench Press',
              'p': 'chest',
              's': [
                for (var set = 0; set < 3; set++) {'r': 8, 'w': 60 - day * 0.5},
              ],
            },
          ],
        },
    ],
  };
}
