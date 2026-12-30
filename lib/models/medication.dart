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
  final List<int> weekdays; // v0.4.2-beta: 1=Mon..7=Sun (empty = all days)
  final int intervalDays; // v0.4.2-beta: 0 = use frequency, 2 = every other day, etc.
  final String taperNote; // v0.4.2-beta: optional tapering / step-down note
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
    this.weekdays = const [],
    this.intervalDays = 0,
    this.taperNote = '',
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

  /// Pure schedule helper used by Today checklist and Dose Calendar (v0.4.2-beta).
  bool isDueOn(DateTime date) {
    if (!isActive) return false;
    if (frequency == 'As needed') return false;
    final target = DateTime(date.year, date.month, date.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    if (target.isBefore(start)) return false;
    if (endDate != null) {
      final end = DateTime(endDate!.year, endDate!.month, endDate!.day);
      if (target.isAfter(end)) return false;
    }
    if (weekdays.isNotEmpty && !weekdays.contains(target.weekday)) {
      return false;
    }
    final daysSinceStart = target.difference(start).inDays;
    if (intervalDays > 0) {
      return daysSinceStart % intervalDays == 0;
    }
    if (frequency == 'Every other day') {
      return daysSinceStart % 2 == 0;
    }
    if (frequency == 'Weekly' && weekdays.isEmpty) {
      return daysSinceStart % 7 == 0;
    }
    if (frequency == 'Monthly') {
      return target.day == start.day;
    }
    return true;
  }

  bool get isDueToday => isDueOn(DateTime.now());

  bool get isLowRefill {
    if (!isActive || remainingDoses == null) return false;
    final threshold = refillThreshold ?? 5;
    return remainingDoses! <= threshold;
  }

  String get scheduleBadgeLabel {
    if (intervalDays > 1) return 'Every ${intervalDays}d';
    if (weekdays.isNotEmpty) {
      const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return weekdays
          .where((d) => d >= 1 && d <= 7)
          .map((d) => names[d - 1])
          .join('/');
    }
    return frequency;
  }

  int? get estimatedDaysLeft {
    if (remainingDoses == null || remainingDoses! < 0) return null;
    final dosesPerSlot = scheduleTimes.isEmpty ? 1 : scheduleTimes.length;
    if (frequency == 'As needed') return null;
    if (intervalDays > 0) {
      return ((remainingDoses! / dosesPerSlot) * intervalDays).floor();
    }
    if (weekdays.isNotEmpty) {
      final perWeek = weekdays.length * dosesPerSlot;
      return ((remainingDoses! / perWeek) * 7).floor();
    }
    if (frequency == 'Every other day') {
      return ((remainingDoses! / dosesPerSlot) * 2).floor();
    }
    if (frequency == 'Weekly') return (remainingDoses! * 7).floor();
    if (frequency == 'Monthly') return (remainingDoses! * 30).floor();
    return (remainingDoses! / dosesPerSlot).floor();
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
    List<int>? weekdays,
    int? intervalDays,
    String? taperNote,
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
      weekdays: weekdays ?? this.weekdays,
      intervalDays: intervalDays ?? this.intervalDays,
      taperNote: taperNote ?? this.taperNote,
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
        'weekdays': weekdays.join(','),
        'interval_days': intervalDays,
        'taper_note': taperNote,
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
    final rawDays = (map['weekdays'] as String?) ?? '';
    final parsedDays = rawDays
        .split(',')
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .where((d) => d >= 1 && d <= 7)
        .toList();

    return Medication(
      id: map['id'] as String,
      petId: map['pet_id'] as String,
      name: map['name'] as String,
      dosage: map['dosage'] as String,
      frequency: map['frequency'] as String,
      scheduleTimes: times.isEmpty ? const ['08:00'] : times,
      weekdays: parsedDays,
      intervalDays: (map['interval_days'] as num?)?.toInt() ?? 0,
      taperNote: (map['taper_note'] as String?) ?? '',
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
