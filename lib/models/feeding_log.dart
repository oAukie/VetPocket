enum MealType {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner'),
  snack('Snack / Treat'),
  supplement('Supplement'),
  other('Other');

  const MealType(this.label);
  final String label;

  static MealType fromName(String? raw) {
    return MealType.values.firstWhere(
      (m) => m.name == raw,
      orElse: () => MealType.other,
    );
  }
}

enum AppetiteStatus {
  ateAll('Ate all'),
  ateSome('Ate some'),
  refused('Refused');

  const AppetiteStatus(this.label);
  final String label;

  static AppetiteStatus fromName(String? raw) {
    return AppetiteStatus.values.firstWhere(
      (a) => a.name == raw,
      orElse: () => AppetiteStatus.ateAll,
    );
  }
}

class FeedingLog {
  static const List<String> commonUnits = [
    'cups',
    'oz',
    'g',
    'tbsp',
    'tsp',
    'cans',
    'scoops',
    'pouches',
    'pellets',
    'crickets',
    'pinches',
  ];

  final String id;
  final String petId;
  final MealType mealType;
  final String foodName;
  final double amount;
  final String unit;
  final AppetiteStatus appetite;
  final String supplyId; // Optional link to FoodSupply to auto-deduct stock
  final DateTime fedAt;
  final String notes;

  const FeedingLog({
    required this.id,
    required this.petId,
    required this.mealType,
    required this.foodName,
    required this.amount,
    required this.unit,
    this.appetite = AppetiteStatus.ateAll,
    this.supplyId = '',
    required this.fedAt,
    this.notes = '',
  });

  String get amountLabel {
    final numStr =
        amount % 1 == 0 ? amount.toInt().toString() : amount.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    return '$numStr $unit';
  }

  FeedingLog copyWith({
    String? id,
    String? petId,
    MealType? mealType,
    String? foodName,
    double? amount,
    String? unit,
    AppetiteStatus? appetite,
    String? supplyId,
    DateTime? fedAt,
    String? notes,
  }) =>
      FeedingLog(
        id: id ?? this.id,
        petId: petId ?? this.petId,
        mealType: mealType ?? this.mealType,
        foodName: foodName ?? this.foodName,
        amount: amount ?? this.amount,
        unit: unit ?? this.unit,
        appetite: appetite ?? this.appetite,
        supplyId: supplyId ?? this.supplyId,
        fedAt: fedAt ?? this.fedAt,
        notes: notes ?? this.notes,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'pet_id': petId,
        'meal_type': mealType.name,
        'food_name': foodName,
        'amount': amount,
        'unit': unit,
        'appetite': appetite.name,
        'supply_id': supplyId,
        'fed_at': fedAt.toIso8601String(),
        'notes': notes,
      };

  static FeedingLog fromMap(Map<String, dynamic> map) => FeedingLog(
        id: map['id'] as String,
        petId: map['pet_id'] as String,
        mealType: MealType.fromName(map['meal_type'] as String?),
        foodName: (map['food_name'] as String?) ?? '',
        amount: (map['amount'] as num?)?.toDouble() ?? 1.0,
        unit: (map['unit'] as String?) ?? 'cups',
        appetite: AppetiteStatus.fromName(map['appetite'] as String?),
        supplyId: (map['supply_id'] as String?) ?? '',
        fedAt: DateTime.tryParse((map['fed_at'] as String?) ?? '') ??
            DateTime.now(),
        notes: (map['notes'] as String?) ?? '',
      );
}
