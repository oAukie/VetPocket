import 'package:material_ui/material_ui.dart';

enum CareTaskCategory {
  fleaTick('Flea & Tick', Icons.bug_report_outlined),
  heartworm('Heartworm', Icons.favorite_outline_rounded),
  deworming('Deworming', Icons.healing_outlined),
  nailTrim('Nail Trim', Icons.content_cut_rounded),
  grooming('Grooming / Bath', Icons.bathtub_outlined),
  dental('Dental Clean', Icons.clean_hands_outlined),
  habitat('Habitat / Filter', Icons.cleaning_services_outlined),
  milestone('Milestone', Icons.celebration_outlined),
  other('Other', Icons.task_alt_rounded);

  const CareTaskCategory(this.label, this.icon);
  final String label;
  final IconData icon;

  static CareTaskCategory fromName(String? value) {
    return CareTaskCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => CareTaskCategory.other,
    );
  }
}

class CareTask {
  final String id;
  final String petId;
  final String title;
  final CareTaskCategory category;
  final int intervalDays; // 0 = one-time milestone
  final DateTime? lastDoneAt;
  final DateTime? nextDueAt;
  final String notes;

  const CareTask({
    required this.id,
    required this.petId,
    required this.title,
    this.category = CareTaskCategory.other,
    this.intervalDays = 30,
    this.lastDoneAt,
    this.nextDueAt,
    this.notes = '',
  });

  bool get isMilestone =>
      category == CareTaskCategory.milestone || intervalDays <= 0;

  bool get isOverdue {
    if (isMilestone || nextDueAt == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueAt!.year, nextDueAt!.month, nextDueAt!.day);
    return due.isBefore(today);
  }

  bool get isDueSoon {
    if (isMilestone || nextDueAt == null || isOverdue) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueAt!.year, nextDueAt!.month, nextDueAt!.day);
    return due.difference(today).inDays <= 7;
  }

  String get dueStatusLabel {
    if (isMilestone) return 'Milestone';
    if (nextDueAt == null) return 'No due date';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueAt!.year, nextDueAt!.month, nextDueAt!.day);
    final diff = due.difference(today).inDays;
    if (diff < 0) return 'Overdue ${diff.abs()}d';
    if (diff == 0) return 'Due today';
    if (diff == 1) return 'Due tomorrow';
    return 'Due in ${diff}d';
  }

  CareTask copyWith({
    String? id,
    String? petId,
    String? title,
    CareTaskCategory? category,
    int? intervalDays,
    DateTime? lastDoneAt,
    bool clearLastDone = false,
    DateTime? nextDueAt,
    bool clearNextDue = false,
    String? notes,
  }) {
    return CareTask(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      title: title ?? this.title,
      category: category ?? this.category,
      intervalDays: intervalDays ?? this.intervalDays,
      lastDoneAt: clearLastDone ? null : (lastDoneAt ?? this.lastDoneAt),
      nextDueAt: clearNextDue ? null : (nextDueAt ?? this.nextDueAt),
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'pet_id': petId,
        'title': title,
        'category': category.name,
        'interval_days': intervalDays,
        'last_done_at': lastDoneAt?.toIso8601String(),
        'next_due_at': nextDueAt?.toIso8601String(),
        'notes': notes,
      };

  static CareTask fromMap(Map<String, dynamic> map) => CareTask(
        id: map['id'] as String,
        petId: map['pet_id'] as String,
        title: (map['title'] as String?) ?? '',
        category: CareTaskCategory.fromName(map['category'] as String?),
        intervalDays: (map['interval_days'] as num?)?.toInt() ?? 30,
        lastDoneAt: map['last_done_at'] != null
            ? DateTime.tryParse(map['last_done_at'] as String)
            : null,
        nextDueAt: map['next_due_at'] != null
            ? DateTime.tryParse(map['next_due_at'] as String)
            : null,
        notes: (map['notes'] as String?) ?? '',
      );
}
