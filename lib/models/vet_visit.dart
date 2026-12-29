enum VetVisitStatus {
  upcoming('Upcoming'),
  completed('Completed'),
  cancelled('Cancelled');

  const VetVisitStatus(this.label);
  final String label;

  static VetVisitStatus fromName(String? value) {
    return VetVisitStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => VetVisitStatus.upcoming,
    );
  }
}

class VetVisit {
  final String id;
  final String petId;
  final String clinicName;
  final String vetName;
  final String reason;
  final DateTime dateTime;
  final double? cost;
  final String notes;
  final VetVisitStatus status;
  final DateTime createdAt;

  const VetVisit({
    required this.id,
    required this.petId,
    required this.clinicName,
    this.vetName = '',
    required this.reason,
    required this.dateTime,
    this.cost,
    this.notes = '',
    this.status = VetVisitStatus.upcoming,
    required this.createdAt,
  });

  bool get isUpcoming =>
      status == VetVisitStatus.upcoming &&
      dateTime.isAfter(DateTime.now().subtract(const Duration(hours: 2)));

  VetVisit copyWith({
    String? id,
    String? petId,
    String? clinicName,
    String? vetName,
    String? reason,
    DateTime? dateTime,
    double? cost,
    bool clearCost = false,
    String? notes,
    VetVisitStatus? status,
    DateTime? createdAt,
  }) {
    return VetVisit(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      clinicName: clinicName ?? this.clinicName,
      vetName: vetName ?? this.vetName,
      reason: reason ?? this.reason,
      dateTime: dateTime ?? this.dateTime,
      cost: clearCost ? null : (cost ?? this.cost),
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'pet_id': petId,
        'clinic_name': clinicName,
        'vet_name': vetName,
        'reason': reason,
        'date_time': dateTime.toIso8601String(),
        'cost': cost,
        'notes': notes,
        'status': status.name,
        'created_at': createdAt.toIso8601String(),
      };

  static VetVisit fromMap(Map<String, dynamic> map) => VetVisit(
        id: map['id'] as String,
        petId: map['pet_id'] as String,
        clinicName: (map['clinic_name'] as String?) ?? '',
        vetName: (map['vet_name'] as String?) ?? '',
        reason: (map['reason'] as String?) ?? '',
        dateTime: DateTime.tryParse((map['date_time'] as String?) ?? '') ??
            DateTime.now(),
        cost: (map['cost'] as num?)?.toDouble(),
        notes: (map['notes'] as String?) ?? '',
        status: VetVisitStatus.fromName(map['status'] as String?),
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
            DateTime.now(),
      );
}
