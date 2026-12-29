class SymptomLog {
  static const List<String> presetTags = [
    'Vomiting',
    'Diarrhea',
    'Appetite change',
    'Lethargy',
    'Coughing',
    'Sneezing',
    'Limping',
    'Scratching',
    'Skin / rash',
    'Eye / ear issue',
    'Shedding issue',
    'Water change',
    'Behavior change',
    'Other',
  ];

  final String id;
  final String petId;
  final List<String> tags;
  final int severity; // 1 (mild) to 5 (severe)
  final String notes;
  final String photoPath; // Local file path in app documents dir
  final DateTime recordedAt;

  const SymptomLog({
    required this.id,
    required this.petId,
    required this.tags,
    this.severity = 2,
    this.notes = '',
    this.photoPath = '',
    required this.recordedAt,
  });

  String get severityLabel => switch (severity) {
        1 => 'Mild',
        2 => 'Noticeable',
        3 => 'Moderate',
        4 => 'High',
        5 => 'Severe',
        _ => 'Moderate',
      };

  SymptomLog copyWith({
    String? id,
    String? petId,
    List<String>? tags,
    int? severity,
    String? notes,
    String? photoPath,
    DateTime? recordedAt,
  }) =>
      SymptomLog(
        id: id ?? this.id,
        petId: petId ?? this.petId,
        tags: tags ?? this.tags,
        severity: severity ?? this.severity,
        notes: notes ?? this.notes,
        photoPath: photoPath ?? this.photoPath,
        recordedAt: recordedAt ?? this.recordedAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'pet_id': petId,
        'tags': tags.join('||'),
        'severity': severity,
        'notes': notes,
        'photo_path': photoPath,
        'recorded_at': recordedAt.toIso8601String(),
      };

  static SymptomLog fromMap(Map<String, dynamic> map) {
    final raw = (map['tags'] as String?) ?? '';
    final tags = raw
        .split('||')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return SymptomLog(
      id: map['id'] as String,
      petId: map['pet_id'] as String,
      tags: tags,
      severity: ((map['severity'] as num?)?.toInt() ?? 2).clamp(1, 5),
      notes: (map['notes'] as String?) ?? '',
      photoPath: (map['photo_path'] as String?) ?? '',
      recordedAt: DateTime.tryParse((map['recorded_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
