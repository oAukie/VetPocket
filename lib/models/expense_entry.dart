enum ExpenseCategory {
  vetVisit('Vet Visit'),
  medicine('Medicine / Refill'),
  vaccine('Vaccination'),
  labWork('Labs / Imaging'),
  supplies('Care Supplies'),
  other('Other');

  const ExpenseCategory(this.label);
  final String label;

  static ExpenseCategory fromName(String? raw) {
    return ExpenseCategory.values.firstWhere(
      (c) => c.name == raw,
      orElse: () => ExpenseCategory.other,
    );
  }
}

class ExpenseEntry {
  final String id;
  final String petId;
  final ExpenseCategory category;
  final String title;
  final double amount;
  final DateTime date;
  final String notes;

  const ExpenseEntry({
    required this.id,
    required this.petId,
    required this.category,
    required this.title,
    required this.amount,
    required this.date,
    this.notes = '',
  });

  ExpenseEntry copyWith({
    String? id,
    String? petId,
    ExpenseCategory? category,
    String? title,
    double? amount,
    DateTime? date,
    String? notes,
  }) =>
      ExpenseEntry(
        id: id ?? this.id,
        petId: petId ?? this.petId,
        category: category ?? this.category,
        title: title ?? this.title,
        amount: amount ?? this.amount,
        date: date ?? this.date,
        notes: notes ?? this.notes,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'pet_id': petId,
        'category': category.name,
        'title': title,
        'amount': amount,
        'date': date.toIso8601String(),
        'notes': notes,
      };

  static ExpenseEntry fromMap(Map<String, dynamic> map) => ExpenseEntry(
        id: map['id'] as String,
        petId: map['pet_id'] as String,
        category: ExpenseCategory.fromName(map['category'] as String?),
        title: (map['title'] as String?) ?? '',
        amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
        date: DateTime.tryParse((map['date'] as String?) ?? '') ??
            DateTime.now(),
        notes: (map['notes'] as String?) ?? '',
      );
}
