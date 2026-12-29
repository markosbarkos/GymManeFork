part of 'fit_state.dart';

const double _cmPerInch = 2.54;

mixin MeasuresState on FitCore {
  bool get isInches => lengthUnits.isEmpty ? units == 'lb' : lengthUnits == 'in';

  String heightLabel(double cm) {
    if (!isInches) return '${fmt(cm.round())} cm';
    final inches = (cm / _cmPerInch).round();
    return '${inches ~/ 12}′ ${inches % 12}″';
  }

  double get heightStep => isInches ? _cmPerInch : 1;

  String bodyfatLabel(double percent) => '${fmt(_round1(percent))} %';

  String pressureLabel(BodyMeasure m) {
    final bp = '${m.value.round()}/${(m.low ?? 0).round()} mmHg';
    return m.pulse == null ? bp : '$bp · ${m.pulse} ${t.healthBpm}';
  }

  List<BodyMeasure> measureHistory(String key) =>
      measures.where((m) => m.key == key).toList()..sort((a, b) => b.date.compareTo(a.date));

  void addPressure(int high, int low, {int? pulse, String note = '', DateTime? date}) {
    if (high <= 0 || low <= 0) return;
    final when = date ?? DateTime.now();
    measures.removeWhere((m) => m.key == 'bp' && m.date.difference(when).inMinutes.abs() < 1);
    measures.add(BodyMeasure(when, 'bp', high.toDouble(),
        low: low.toDouble(), pulse: pulse != null && pulse > 0 ? pulse : null, note: _cut(note.trim(), 200)));
    _persist();
    notifyListeners();
  }

  void deleteMeasure(BodyMeasure m) {
    measures.remove(m);
    _persist();
    notifyListeners();
  }

  String _cut(String v, int max) => v.length > max ? v.substring(0, max) : v;
}
