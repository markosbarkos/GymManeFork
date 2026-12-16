import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/state/fit_state.dart';

void main() {
  final now = DateTime.now();

  test('what the band shared is read with its time and its app', () {
    final found = HealthMetrics.parseSources({
      'steps': {'at': now.millisecondsSinceEpoch, 'app': 'Mi Fitness', 'band': true},
      'restingHr': {'at': null, 'app': null, 'band': false},
      'junk': 3,
    });
    expect(found.keys, ['steps', 'restingHr']);
    expect(found['steps']!.app, 'Mi Fitness');
    expect(found['steps']!.at!.difference(now).inSeconds, 0);
    expect(found['restingHr']!.at, isNull);
  });

  test('the last band data ignores other apps, and goes quiet after three hours', () {
    BandSource from(Duration ago, {bool band = true}) => (at: now.subtract(ago), app: 'x', band: band);
    addTearDown(() => fit.bandSources = {});
    fit.bandSources = {
      'steps': from(const Duration(minutes: 1), band: false),
      'heartRate': from(const Duration(minutes: 20)),
      'sleep': from(const Duration(hours: 9)),
    };
    expect(now.difference(fit.bandLastAt!).inMinutes, 20);
    expect(fit.bandQuiet, isFalse);
    fit.bandSources = {'sleep': from(const Duration(hours: 9))};
    expect(fit.bandQuiet, isTrue);
  });
}
