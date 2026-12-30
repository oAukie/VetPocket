class RoutineBundle {
  final String id;
  final String name;
  final String petId;
  final String timeOfDay; // 'morning', 'evening', 'custom'
  final List<String> medicationIds;
  final bool includeMeal;
  final String defaultFoodName;
  final double defaultFoodAmount;
  final String defaultFoodUnit;
  final bool includeWater;
  final bool includeCare;
  final String careSummary;

  const RoutineBundle({
    required this.id,
    required this.name,
    required this.petId,
    this.timeOfDay = 'morning',
    this.medicationIds = const [],
    this.includeMeal = true,
    this.defaultFoodName = '',
    this.defaultFoodAmount = 1.0,
    this.defaultFoodUnit = 'cups',
    this.includeWater = true,
    this.includeCare = false,
    this.careSummary = '',
  });

  RoutineBundle copyWith({
    String? id,
    String? name,
    String? petId,
    String? timeOfDay,
    List<String>? medicationIds,
    bool? includeMeal,
    String? defaultFoodName,
    double? defaultFoodAmount,
    String? defaultFoodUnit,
    bool? includeWater,
    bool? includeCare,
    String? careSummary,
  }) {
    return RoutineBundle(
      id: id ?? this.id,
      name: name ?? this.name,
      petId: petId ?? this.petId,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      medicationIds: medicationIds ?? this.medicationIds,
      includeMeal: includeMeal ?? this.includeMeal,
      defaultFoodName: defaultFoodName ?? this.defaultFoodName,
      defaultFoodAmount: defaultFoodAmount ?? this.defaultFoodAmount,
      defaultFoodUnit: defaultFoodUnit ?? this.defaultFoodUnit,
      includeWater: includeWater ?? this.includeWater,
      includeCare: includeCare ?? this.includeCare,
      careSummary: careSummary ?? this.careSummary,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'pet_id': petId,
        'time_of_day': timeOfDay,
        'medication_ids': medicationIds.join(','),
        'include_meal': includeMeal ? 1 : 0,
        'default_food_name': defaultFoodName,
        'default_food_amount': defaultFoodAmount,
        'default_food_unit': defaultFoodUnit,
        'include_water': includeWater ? 1 : 0,
        'include_care': includeCare ? 1 : 0,
        'care_summary': careSummary,
      };

  static RoutineBundle fromMap(Map<String, dynamic> map) {
    final rawIds = (map['medication_ids'] as String?) ?? '';
    return RoutineBundle(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? 'Routine',
      petId: (map['pet_id'] as String?) ?? '',
      timeOfDay: (map['time_of_day'] as String?) ?? 'morning',
      medicationIds: rawIds
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      includeMeal: (map['include_meal'] as num?)?.toInt() != 0 &&
          map['include_meal'] != false,
      defaultFoodName: (map['default_food_name'] as String?) ?? '',
      defaultFoodAmount: (map['default_food_amount'] as num?)?.toDouble() ?? 1.0,
      defaultFoodUnit: (map['default_food_unit'] as String?) ?? 'cups',
      includeWater: (map['include_water'] as num?)?.toInt() != 0 &&
          map['include_water'] != false,
      includeCare: (map['include_care'] as num?)?.toInt() == 1 ||
          map['include_care'] == true,
      careSummary: (map['care_summary'] as String?) ?? '',
    );
  }
}
