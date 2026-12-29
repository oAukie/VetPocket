class DoseLog {
  final String id;
  final String medicationId;
  final String petId;
  final String dateKey; // YYYY-MM-DD
  final String scheduledSlot; // e.g., "08:00"
  final DateTime givenAt;
  final String note;

  const DoseLog({
    required this.id,
    required this.medicationId,
    required this.petId,
    required this.dateKey,
    required this.scheduledSlot,
    required this.givenAt,
    this.note = '',
  });

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'medication_id': medicationId,
        'pet_id': petId,
        'date_key': dateKey,
        'scheduled_slot': scheduledSlot,
        'given_at': givenAt.toIso8601String(),
        'note': note,
      };

  static DoseLog fromMap(Map<String, dynamic> map) => DoseLog(
        id: map['id'] as String,
        medicationId: map['medication_id'] as String,
        petId: map['pet_id'] as String,
        dateKey: map['date_key'] as String,
        scheduledSlot: map['scheduled_slot'] as String,
        givenAt: DateTime.tryParse((map['given_at'] as String?) ?? '') ??
            DateTime.now(),
        note: (map['note'] as String?) ?? '',
      );
}
