class VisitPrepItem {
  final String id;
  final String visitId;
  final String text;
  final String sourceType; // 'question', 'symptom', 'vaccine', 'refill', 'dosage'
  final bool isChecked;
  final String vetAnswer;
  final DateTime createdAt;

  const VisitPrepItem({
    required this.id,
    required this.visitId,
    required this.text,
    this.sourceType = 'question',
    this.isChecked = false,
    this.vetAnswer = '',
    required this.createdAt,
  });

  String get sourceLabel => switch (sourceType) {
        'symptom' => 'Symptom',
        'vaccine' => 'Vaccine',
        'refill' => 'Refill',
        'dosage' => 'Dosage Check',
        _ => 'Question',
      };

  VisitPrepItem copyWith({
    String? id,
    String? visitId,
    String? text,
    String? sourceType,
    bool? isChecked,
    String? vetAnswer,
    DateTime? createdAt,
  }) =>
      VisitPrepItem(
        id: id ?? this.id,
        visitId: visitId ?? this.visitId,
        text: text ?? this.text,
        sourceType: sourceType ?? this.sourceType,
        isChecked: isChecked ?? this.isChecked,
        vetAnswer: vetAnswer ?? this.vetAnswer,
        createdAt: createdAt ?? this.createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'visit_id': visitId,
        'text': text,
        'source_type': sourceType,
        'is_checked': isChecked ? 1 : 0,
        'vet_answer': vetAnswer,
        'created_at': createdAt.toIso8601String(),
      };

  static VisitPrepItem fromMap(Map<String, dynamic> map) => VisitPrepItem(
        id: map['id'] as String,
        visitId: map['visit_id'] as String,
        text: (map['text'] as String?) ?? '',
        sourceType: (map['source_type'] as String?) ?? 'question',
        isChecked: (map['is_checked'] as num?)?.toInt() == 1,
        vetAnswer: (map['vet_answer'] as String?) ?? '',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
            DateTime.now(),
      );
}
