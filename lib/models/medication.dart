enum MedicationStatus {
  active('Active'),
  paused('Paused'),
  completed('Completed');

  const MedicationStatus(this.label);
  final String label;

  static MedicationStatus fromName(String? value) {
    return MedicationStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => MedicationStatus.active,
    );
  }
}

class Medication {
  final String id;
  final String petId;
  final String name;
  final String dosage; // e.g., "10 mg", "1.5 mL", "1 tablet"
  final String frequency; // e.g., "Once daily", "Twice daily", "Weekly", "Monthly", "As needed"
  final List<String> scheduleTimes; // e.g., ["08:00", "20:00"]
  final DateTime startDate;
  final DateTime? endDate;
  final double? remainingDoses;
  final double? refillThreshold; // Alert when remainingDoses <= refillThreshold
  final double? prescribedWeightKg; // Stored for v0.1.2 Weight-Change Dosage Alert
  final String instructions;
  final MedicationStatus status;
  final DateTime createdAt;

  const Medication({
    required this.id,
    required this.petId,
    required this.name,
    required this.dosage,
    required this.frequency,
    this.scheduleTimes = const ['08:00'],
    required this.startDate,
    this.endDate,
    this.remainingDoses,
    this.refillThreshold,
    this.prescribedWeightKg,
    this.instructions = '',
    this.status = MedicationStatus.active,
    required this.createdAt,
  });

  bool get isActive => status == MedicationStatus.active;

  bool get isDueToday {
    if (!isActive) return false;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    if (todayDate.isBefore(start)) return false;
    if (endDate != null) {
      final end = DateTime(endDate!.year, endDate!.month, endDate!.day);
      if (todayDate.isAfter(end)) return false;
    }
    if (frequency == 'As needed') return false;
    return true;
  }

  bool get isLowRefill {
    if (!isActive || remainingDoses == null) return false;
    final threshold = refillThreshold ?? 5;
    return remainingDoses! <= threshold;
  }

  int? get estimatedDaysLeft {
    if (remainingDoses == null || remainingDoses! < 0) return null;
    final dosesPerDay = scheduleTimes.isEmpty ? 1 : scheduleTimes.length;
    if (frequency == 'Weekly') return (remainingDoses! * 7).floor();
    if (frequency == 'Monthly') return (remainingDoses! * 30).floor();
    if (frequency == 'As needed') return null;
    return (remainingDoses! / dosesPerDay).floor();
  }

  String get remainingLabel {
    if (remainingDoses == null) return 'Refill count not set';
    final val = remainingDoses! % 1 == 0
        ? remainingDoses!.toInt().toString()
        : remainingDoses!.toStringAsFixed(1);
    final days = estimatedDaysLeft;
    if (days != null) {
      return '$val left (~$days d)';
    }
    return '$val doses left';
  }

  Medication copyWith({
    String? id,
    String? petId,
    String? name,
    String? dosage,
    String? frequency,
    List<String>? scheduleTimes,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    double? remainingDoses,
    bool clearRemainingDoses = false,
    double? refillThreshold,
    double? prescribedWeightKg,
    String? instructions,
    MedicationStatus? status,
    DateTime? createdAt,
  }) {
    return Medication(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      scheduleTimes: scheduleTimes ?? this.scheduleTimes,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      remainingDoses: clearRemainingDoses
          ? null
          : (remainingDoses ?? this.remainingDoses),
      refillThreshold: refillThreshold ?? this.refillThreshold,
      prescribedWeightKg: prescribedWeightKg ?? this.prescribedWeightKg,
      instructions: instructions ?? this.instructions,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'pet_id': petId,
        'name': name,
        'dosage': dosage,
        'frequency': frequency,
        'schedule_times': scheduleTimes.join(','),
        'start_date': startDate.toIso8601String(),
        'end_date': endDate?.toIso8601String(),
        'remaining_doses': remainingDoses,
        'refill_threshold': refillThreshold,
        'prescribed_weight_kg': prescribedWeightKg,
        'instructions': instructions,
        'status': status.name,
        'created_at': createdAt.toIso8601String(),
      };

  static Medication fromMap(Map<String, dynamic> map) {
    final rawTimes = (map['schedule_times'] as String?) ?? '';
    final times = rawTimes
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return Medication(
      id: map['id'] as String,
      petId: map['pet_id'] as String,
      name: map['name'] as String,
      dosage: map['dosage'] as String,
      frequency: map['frequency'] as String,
      scheduleTimes: times.isEmpty ? const ['08:00'] : times,
      startDate: DateTime.tryParse((map['start_date'] as String?) ?? '') ??
          DateTime.now(),
      endDate: map['end_date'] != null
          ? DateTime.tryParse(map['end_date'] as String)
          : null,
      remainingDoses: (map['remaining_doses'] as num?)?.toDouble(),
      refillThreshold: (map['refill_threshold'] as num?)?.toDouble(),
      prescribedWeightKg: (map['prescribed_weight_kg'] as num?)?.toDouble(),
      instructions: (map['instructions'] as String?) ?? '',
      status: MedicationStatus.fromName(map['status'] as String?),
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
