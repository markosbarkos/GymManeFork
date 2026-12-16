import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
  });

  group('equilibrio de fuerza', () {
    void lift(String id, double kg) {
      final n = DateTime.now();
      fit.sessions.add(LoggedSession(DateTime(n.year, n.month, n.day - 3, 18), 3600, [
        LoggedExercise(id, id, 'chest', [LoggedSet(1, kg)]),
      ]));
    }

    test('con menos de tres básicos no dice nada', () {
      fit.sessions.clear();
      lift('qXTaZnJ', 100);
      lift('EIeI8Vf', 75);
      expect(fit.structuralBalance, isNull);
    });

    test('señala el que va atrasado y cuánto le falta', () {
      fit.sessions.clear();
      lift('qXTaZnJ', 100);
      lift('ila4NZS', 120);
      lift('EIeI8Vf', 75);
      lift('kTbSH9h', 30);
      final b = fit.structuralBalance!;
      expect(b.behind, 'Kyd9Rz5');
      final ohp = b.lifts.firstWhere((l) => l.id == 'Kyd9Rz5');
      final squat = b.lifts.firstWhere((l) => l.id == 'qXTaZnJ');
      expect(ohp.target, closeTo(squat.kg * 0.45, 0.01));
      expect(b.lifts.firstWhere((l) => l.id == 'qXTaZnJ').score, closeTo(1, 0.01));
    });

    test('todo en proporción no marca a nadie', () {
      fit.sessions.clear();
      lift('qXTaZnJ', 100);
      lift('ila4NZS', 118);
      lift('EIeI8Vf', 76);
      expect(fit.structuralBalance!.behind, isNull);
    });
  });
}
