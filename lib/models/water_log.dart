class WaterLog {
  final String id;
  final String petId;
  final String action; // 'Refilled', 'Fresh bowl & washed', 'Filter replaced', 'Misted / top-up'
  final double? amountOz;
  final bool bowlCleaned;
  final DateTime loggedAt;
  final String notes;

  const WaterLog({
    required this.id,
    required this.petId,
    this.action = 'Refilled',
    this.amountOz,
    this.bowlCleaned = false,
    required this.loggedAt,
    this.notes = '',
  });

  static const List<String> commonActions = [
    'Refilled',
    'Fresh bowl & washed',
    'Filter replaced',
    'Misted / top-up',
  ];

  String get amountLabel {
    if (amountOz == null || amountOz! <= 0) return '';
    final n = amountOz! % 1 == 0
        ? amountOz!.toInt().toString()
        : amountOz!.toStringAsFixed(1);
    return '$n oz';
  }

  WaterLog copyWith({
    String? id,
    String? petId,
    String? action,
    double? amountOz,
    bool? bowlCleaned,
    DateTime? loggedAt,
    String? notes,
  }) =>
      WaterLog(
        id: id ?? this.id,
        petId: petId ?? this.petId,
        action: action ?? this.action,
        amountOz: amountOz ?? this.amountOz,
        bowlCleaned: bowlCleaned ?? this.bowlCleaned,
        loggedAt: loggedAt ?? this.loggedAt,
        notes: notes ?? this.notes,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'pet_id': petId,
        'action': action,
        'amount_oz': amountOz,
        'bowl_cleaned': bowlCleaned ? 1 : 0,
        'logged_at': loggedAt.toIso8601String(),
        'notes': notes,
      };

  static WaterLog fromMap(Map<String, dynamic> map) => WaterLog(
        id: map['id'] as String,
        petId: map['pet_id'] as String,
        action: (map['action'] as String?) ?? 'Refilled',
        amountOz: (map['amount_oz'] as num?)?.toDouble(),
        bowlCleaned: (map['bowl_cleaned'] as num?)?.toInt() == 1,
        loggedAt: DateTime.tryParse((map['logged_at'] as String?) ?? '') ??
            DateTime.now(),
        notes: (map['notes'] as String?) ?? '',
      );
}
