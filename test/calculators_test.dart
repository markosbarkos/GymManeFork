import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/state/fit_state.dart';

void main() {
  group('Calories (Mifflin-St Jeor)', () {
    test('male 28y, 175 cm, 75 kg, moderate → 2649 kcal', () {
      fit.calSex = 'male';
      fit.calAge = 28;
      fit.calHeight = 175;
      fit.calWeight = 75;
      fit.calActivity = 1.55;

      expect(fit.tdee, 2649);
    });

    test('female uses the -161 constant, not -5', () {
      fit.calSex = 'female';
      fit.calAge = 28;
      fit.calHeight = 175;
      fit.calWeight = 75;
      fit.calActivity = 1.0;
      expect(fit.tdee, 1543);
    });
  });

  test('the activity level is suggested from the last four weeks of workouts', () {
    fit.sessions.clear();
    expect(fit.suggestedActivity, isNull);
    final now = DateTime.now();
    void log(int n) {
      fit.sessions.clear();
      for (var i = 0; i < n; i++) {
        fit.sessions.add(LoggedSession(now.subtract(Duration(days: i * 27 ~/ n.clamp(1, 99) + 1)), 1800, []));
      }
    }

    fit.sessions.add(LoggedSession(now.subtract(const Duration(days: 60)), 1800, []));
    expect(fit.suggestedActivity, 1.2);
    log(6);
    expect(fit.suggestedActivity, 1.375);
    log(16);
    expect(fit.suggestedActivity, 1.55);
    log(24);
    expect(fit.suggestedActivity, 1.725);
    fit.sessions.clear();
  });
}
