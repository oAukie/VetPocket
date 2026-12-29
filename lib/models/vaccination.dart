class Vaccination {
  final String id;
  final String petId;
  final String name;
  final DateTime dateGiven;
  final DateTime? nextDueDate;
  final String clinicName;
  final String lotNumber;
  final String notes;
  final DateTime createdAt;

  const Vaccination({
    required this.id,
    required this.petId,
    required this.name,
    required this.dateGiven,
    this.nextDueDate,
    this.clinicName = '',
    this.lotNumber = '',
    this.notes = '',
    required this.createdAt,
  });

  bool get isOverdue {
    if (nextDueDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate!.year, nextDueDate!.month, nextDueDate!.day);
    return due.isBefore(today);
  }

  bool get isDueSoon {
    if (nextDueDate == null || isOverdue) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate!.year, nextDueDate!.month, nextDueDate!.day);
    return due.difference(today).inDays <= 30;
  }

  String get dueStatusLabel {
    if (nextDueDate == null) return 'Recorded';
    if (isOverdue) return 'Overdue';
    if (isDueSoon) return 'Due soon';
    return 'Up to date';
  }

  Vaccination copyWith({
    String? id,
    String? petId,
    String? name,
    DateTime? dateGiven,
    DateTime? nextDueDate,
    bool clearNextDueDate = false,
    String? clinicName,
    String? lotNumber,
    String? notes,
    DateTime? createdAt,
  }) =>
      Vaccination(
        id: id ?? this.id,
        petId: petId ?? this.petId,
        name: name ?? this.name,
        dateGiven: dateGiven ?? this.dateGiven,
        nextDueDate: clearNextDueDate ? null : (nextDueDate ?? this.nextDueDate),
        clinicName: clinicName ?? this.clinicName,
        lotNumber: lotNumber ?? this.lotNumber,
        notes: notes ?? this.notes,
        createdAt: createdAt ?? this.createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'pet_id': petId,
        'name': name,
        'date_given': dateGiven.toIso8601String(),
        'next_due_date': nextDueDate?.toIso8601String(),
        'clinic_name': clinicName,
        'lot_number': lotNumber,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
      };

  static Vaccination fromMap(Map<String, dynamic> map) => Vaccination(
        id: map['id'] as String,
        petId: map['pet_id'] as String,
        name: (map['name'] as String?) ?? '',
        dateGiven: DateTime.tryParse((map['date_given'] as String?) ?? '') ??
            DateTime.now(),
        nextDueDate: map['next_due_date'] != null
            ? DateTime.tryParse(map['next_due_date'] as String)
            : null,
        clinicName: (map['clinic_name'] as String?) ?? '',
        lotNumber: (map['lot_number'] as String?) ?? '',
        notes: (map['notes'] as String?) ?? '',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
            DateTime.now(),
      );
}
