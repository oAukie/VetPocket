class FoodSupply {
  final String id;
  final String petId; // Empty string means shared across pets
  final String name;
  final double remainingAmount;
  final double totalAmount;
  final String unit; // e.g., 'cups', 'cans', 'lb', 'kg', 'g'
  final double lowThreshold;
  final double? bagCost; // v0.2.4 cost-per-day tracking
  final DateTime? openedAt; // v0.2.4 open date tracking
  final DateTime? lastRefilledAt;
  final String notes;
  final DateTime createdAt;

  const FoodSupply({
    required this.id,
    this.petId = '',
    required this.name,
    required this.remainingAmount,
    required this.totalAmount,
    required this.unit,
    this.lowThreshold = 4.0,
    this.bagCost,
    this.openedAt,
    this.lastRefilledAt,
    this.notes = '',
    required this.createdAt,
  });

  bool get isLow => remainingAmount <= lowThreshold;

  double get stockRatio =>
      totalAmount <= 0 ? 0.0 : (remainingAmount / totalAmount).clamp(0.0, 1.0);

  String get remainingLabel {
    final rem = remainingAmount % 1 == 0
        ? remainingAmount.toInt().toString()
        : remainingAmount.toStringAsFixed(1);
    final tot = totalAmount % 1 == 0
        ? totalAmount.toInt().toString()
        : totalAmount.toStringAsFixed(1);
    return '$rem / $tot $unit';
  }

  /// Estimated days remaining given a [dailyUsage] in the same unit.
  int? estimatedDaysLeft(double dailyUsage) {
    if (dailyUsage <= 0 || remainingAmount < 0) return null;
    return (remainingAmount / dailyUsage).floor();
  }

  /// Estimated cost per day given [bagCost] and [dailyUsage] in the same unit.
  double? costPerDay(double dailyUsage) {
    if (bagCost == null || bagCost! <= 0 || totalAmount <= 0 || dailyUsage <= 0) {
      return null;
    }
    return (bagCost! / totalAmount) * dailyUsage;
  }

  FoodSupply copyWith({
    String? id,
    String? petId,
    String? name,
    double? remainingAmount,
    double? totalAmount,
    String? unit,
    double? lowThreshold,
    double? bagCost,
    bool clearBagCost = false,
    DateTime? openedAt,
    DateTime? lastRefilledAt,
    String? notes,
    DateTime? createdAt,
  }) =>
      FoodSupply(
        id: id ?? this.id,
        petId: petId ?? this.petId,
        name: name ?? this.name,
        remainingAmount: remainingAmount ?? this.remainingAmount,
        totalAmount: totalAmount ?? this.totalAmount,
        unit: unit ?? this.unit,
        lowThreshold: lowThreshold ?? this.lowThreshold,
        bagCost: clearBagCost ? null : (bagCost ?? this.bagCost),
        openedAt: openedAt ?? this.openedAt,
        lastRefilledAt: lastRefilledAt ?? this.lastRefilledAt,
        notes: notes ?? this.notes,
        createdAt: createdAt ?? this.createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'pet_id': petId,
        'name': name,
        'remaining_amount': remainingAmount,
        'total_amount': totalAmount,
        'unit': unit,
        'low_threshold': lowThreshold,
        'bag_cost': bagCost,
        'opened_at': openedAt?.toIso8601String(),
        'last_refilled_at': lastRefilledAt?.toIso8601String(),
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
      };

  static FoodSupply fromMap(Map<String, dynamic> map) => FoodSupply(
        id: map['id'] as String,
        petId: (map['pet_id'] as String?) ?? '',
        name: (map['name'] as String?) ?? '',
        remainingAmount: (map['remaining_amount'] as num?)?.toDouble() ?? 0.0,
        totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0.0,
        unit: (map['unit'] as String?) ?? 'cups',
        lowThreshold: (map['low_threshold'] as num?)?.toDouble() ?? 4.0,
        bagCost: (map['bag_cost'] as num?)?.toDouble(),
        openedAt: map['opened_at'] != null
            ? DateTime.tryParse(map['opened_at'] as String)
            : null,
        lastRefilledAt: map['last_refilled_at'] != null
            ? DateTime.tryParse(map['last_refilled_at'] as String)
            : null,
        notes: (map['notes'] as String?) ?? '',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
            DateTime.now(),
      );
}
