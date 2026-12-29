class WeightLog {
  final String id;
  final String petId;
  final double weightKg;
  final DateTime recordedAt;
  final String note;

  const WeightLog({
    required this.id,
    required this.petId,
    required this.weightKg,
    required this.recordedAt,
    this.note = '',
  });

  WeightLog copyWith({
    String? id,
    String? petId,
    double? weightKg,
    DateTime? recordedAt,
    String? note,
  }) =>
      WeightLog(
        id: id ?? this.id,
        petId: petId ?? this.petId,
        weightKg: weightKg ?? this.weightKg,
        recordedAt: recordedAt ?? this.recordedAt,
        note: note ?? this.note,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'pet_id': petId,
        'weight_kg': weightKg,
        'recorded_at': recordedAt.toIso8601String(),
        'note': note,
      };

  static WeightLog fromMap(Map<String, dynamic> map) => WeightLog(
        id: map['id'] as String,
        petId: map['pet_id'] as String,
        weightKg: (map['weight_kg'] as num).toDouble(),
        recordedAt: DateTime.tryParse((map['recorded_at'] as String?) ?? '') ??
            DateTime.now(),
        note: (map['note'] as String?) ?? '',
      );
}
