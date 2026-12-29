class FeedingGoal {
  final String petId;
  final double dailyFoodAmount;
  final String dailyFoodUnit;
  final int dailyWaterRefills;
  final List<String> mealReminderTimes; // e.g., ["08:00", "18:00"]

  const FeedingGoal({
    required this.petId,
    this.dailyFoodAmount = 0,
    this.dailyFoodUnit = 'cups',
    this.dailyWaterRefills = 0,
    this.mealReminderTimes = const [],
  });

  bool get hasFoodGoal => dailyFoodAmount > 0;
  bool get hasWaterGoal => dailyWaterRefills > 0;

  FeedingGoal copyWith({
    String? petId,
    double? dailyFoodAmount,
    String? dailyFoodUnit,
    int? dailyWaterRefills,
    List<String>? mealReminderTimes,
  }) =>
      FeedingGoal(
        petId: petId ?? this.petId,
        dailyFoodAmount: dailyFoodAmount ?? this.dailyFoodAmount,
        dailyFoodUnit: dailyFoodUnit ?? this.dailyFoodUnit,
        dailyWaterRefills: dailyWaterRefills ?? this.dailyWaterRefills,
        mealReminderTimes: mealReminderTimes ?? this.mealReminderTimes,
      );

  Map<String, dynamic> toMap() => {
        'pet_id': petId,
        'daily_food_amount': dailyFoodAmount,
        'daily_food_unit': dailyFoodUnit,
        'daily_water_refills': dailyWaterRefills,
        'meal_reminder_times': mealReminderTimes.join(','),
      };

  static FeedingGoal fromMap(Map<String, dynamic> map) {
    final rawTimes = (map['meal_reminder_times'] as String?) ?? '';
    final times = rawTimes
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return FeedingGoal(
      petId: map['pet_id'] as String,
      dailyFoodAmount: (map['daily_food_amount'] as num?)?.toDouble() ?? 0.0,
      dailyFoodUnit: (map['daily_food_unit'] as String?) ?? 'cups',
      dailyWaterRefills: (map['daily_water_refills'] as num?)?.toInt() ?? 0,
      mealReminderTimes: times,
    );
  }
}
