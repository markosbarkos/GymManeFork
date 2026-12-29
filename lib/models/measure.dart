class BodyMeasure {
  const BodyMeasure(this.date, this.key, this.value, {this.note = '', this.low, this.pulse});

  final DateTime date;
  final String key;
  final double value;
  final String note;
  final double? low;
  final int? pulse;

  Map<String, dynamic> toJson() => {
        'd': date.toIso8601String(),
        'k': key,
        'v': value,
        if (note.isNotEmpty) 'n': note,
        if (low != null) 'lo': low,
        if (pulse != null) 'p': pulse,
      };

  factory BodyMeasure.fromJson(Map<String, dynamic> j) => BodyMeasure(
        DateTime.tryParse((j['d'] ?? '') as String) ?? DateTime.now(),
        (j['k'] ?? '') as String,
        ((j['v'] ?? 0) as num).toDouble(),
        note: (j['n'] as String?) ?? '',
        low: (j['lo'] as num?)?.toDouble(),
        pulse: (j['p'] as num?)?.toInt(),
      );
}
