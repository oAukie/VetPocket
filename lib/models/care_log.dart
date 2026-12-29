enum CareCategory {
  pottyWalk('Potty / Walk'),
  litterBox('Litter Box'),
  misting('Mist / Humidity'),
  aquariumWater('Aquarium Water'),
  enclosureClean('Habitat Clean'),
  grooming('Grooming / Nails'),
  other('Other Care');

  const CareCategory(this.label);
  final String label;

  static CareCategory fromName(String? raw) {
    return CareCategory.values.firstWhere(
      (c) => c.name == raw,
      orElse: () => CareCategory.other,
    );
  }
}

class CareLog {
  final String id;
  final String petId;
  final CareCategory category;
  final String summary; // e.g., "Normal stool", "Full litter swap"
  final DateTime loggedAt;
  final String notes;

  const CareLog({
    required this.id,
    required this.petId,
    required this.category,
    required this.summary,
    required this.loggedAt,
    this.notes = '',
  });

  CareLog copyWith({
    String? id,
    String? petId,
    CareCategory? category,
    String? summary,
    DateTime? loggedAt,
    String? notes,
  }) =>
      CareLog(
        id: id ?? this.id,
        petId: petId ?? this.petId,
        category: category ?? this.category,
        summary: summary ?? this.summary,
        loggedAt: loggedAt ?? this.loggedAt,
        notes: notes ?? this.notes,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'pet_id': petId,
        'category': category.name,
        'summary': summary,
        'logged_at': loggedAt.toIso8601String(),
        'notes': notes,
      };

  static CareLog fromMap(Map<String, dynamic> map) => CareLog(
        id: map['id'] as String,
        petId: map['pet_id'] as String,
        category: CareCategory.fromName(map['category'] as String?),
        summary: (map['summary'] as String?) ?? '',
        loggedAt: DateTime.tryParse((map['logged_at'] as String?) ?? '') ??
            DateTime.now(),
        notes: (map['notes'] as String?) ?? '',
      );
}
