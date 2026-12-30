import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/care_log.dart';
import '../models/feeding_log.dart';
import '../models/vet_visit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';

enum _TimelineFilter {
  all('All', Icons.dynamic_feed_outlined),
  meds('Meds', Icons.medication_outlined),
  foodWater('Food & Water', Icons.restaurant_outlined),
  care('Care', Icons.cleaning_services_outlined),
  health('Health', Icons.favorite_outline_rounded),
  visits('Visits', Icons.local_hospital_outlined),
  docs('Docs', Icons.folder_outlined);

  const _TimelineFilter(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _TimelineEntry {
  final String id;
  final String petId;
  final _TimelineFilter category;
  final DateTime timestamp;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String? badgeLabel;
  final BadgeTone badgeTone;

  const _TimelineEntry({
    required this.id,
    required this.petId,
    required this.category,
    required this.timestamp,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.badgeLabel,
    this.badgeTone = BadgeTone.neutral,
  });
}

class ActivityTimelineScreen extends StatefulWidget {
  final String? petId;

  const ActivityTimelineScreen({super.key, this.petId});

  @override
  State<ActivityTimelineScreen> createState() => _ActivityTimelineScreenState();
}

class _ActivityTimelineScreenState extends State<ActivityTimelineScreen> {
  _TimelineFilter _filter = _TimelineFilter.all;
  String? _petFilterId;

  IconData _iconForCare(CareCategory category) => switch (category) {
        CareCategory.pottyWalk => Icons.pets_rounded,
        CareCategory.litterBox => Icons.cleaning_services_outlined,
        CareCategory.misting => Icons.water_outlined,
        CareCategory.aquariumWater => Icons.waves_rounded,
        CareCategory.enclosureClean => Icons.home_work_outlined,
        CareCategory.grooming => Icons.content_cut_rounded,
        CareCategory.other => Icons.check_circle_outline_rounded,
      };

  List<_TimelineEntry> _buildEntries(AppState state) {
    final scopedPetId = widget.petId ?? _petFilterId;
    final showPetName = widget.petId == null && state.pets.length > 1;
    final entries = <_TimelineEntry>[];

    String? petLabel(String petId) {
      if (!showPetName) return null;
      final pet = state.petById(petId);
      return pet != null ? '${pet.species.emoji} ${pet.name}' : null;
    }

    String joinParts(List<String?> parts) =>
        parts.whereType<String>().map((s) => s.trim()).where((s) => s.isNotEmpty).join(' • ');

    bool matchesPet(String petId) => scopedPetId == null || petId == scopedPetId;

    // 1. Doses
    for (final log in state.doseLogs) {
      if (!matchesPet(log.petId)) continue;
      final med = state.medicationById(log.medicationId);
      entries.add(
        _TimelineEntry(
          id: 'dose-${log.id}',
          petId: log.petId,
          category: _TimelineFilter.meds,
          timestamp: log.givenAt,
          icon: Icons.medication_rounded,
          color: AppColors.tealPrimary,
          title: med != null ? med.name : 'Medication dose',
          subtitle: joinParts([
            petLabel(log.petId),
            med?.dosage,
            if (log.scheduledSlot.isNotEmpty) 'Slot ${log.scheduledSlot}',
            log.note,
          ]),
          badgeLabel: 'Given',
          badgeTone: BadgeTone.primary,
        ),
      );
    }

    // 2. Meals
    for (final log in state.feedingLogs) {
      if (!matchesPet(log.petId)) continue;
      final (Color color, BadgeTone tone) = switch (log.appetite) {
        AppetiteStatus.ateAll => (AppColors.amberWarn, BadgeTone.success),
        AppetiteStatus.ateSome => (AppColors.amberWarn, BadgeTone.warning),
        AppetiteStatus.refused => (AppColors.coralAlert, BadgeTone.danger),
      };
      entries.add(
        _TimelineEntry(
          id: 'feed-${log.id}',
          petId: log.petId,
          category: _TimelineFilter.foodWater,
          timestamp: log.fedAt,
          icon: Icons.restaurant_rounded,
          color: color,
          title: log.foodName.isNotEmpty ? log.foodName : log.mealType.label,
          subtitle: joinParts([
            petLabel(log.petId),
            log.mealType.label,
            log.amountLabel,
            log.notes,
          ]),
          badgeLabel: log.appetite.label,
          badgeTone: tone,
        ),
      );
    }

    // 3. Water
    for (final log in state.waterLogs) {
      if (!matchesPet(log.petId)) continue;
      entries.add(
        _TimelineEntry(
          id: 'water-${log.id}',
          petId: log.petId,
          category: _TimelineFilter.foodWater,
          timestamp: log.loggedAt,
          icon: Icons.water_drop_rounded,
          color: AppColors.skyInfo,
          title: log.action,
          subtitle: joinParts([
            petLabel(log.petId),
            log.amountLabel,
            log.bowlCleaned ? 'Bowl cleaned' : null,
            log.notes,
          ]),
          badgeLabel: log.amountLabel.isNotEmpty ? log.amountLabel : null,
          badgeTone: BadgeTone.info,
        ),
      );
    }

    // 4. Care / Habitat
    for (final log in state.careLogs) {
      if (!matchesPet(log.petId)) continue;
      entries.add(
        _TimelineEntry(
          id: 'care-${log.id}',
          petId: log.petId,
          category: _TimelineFilter.care,
          timestamp: log.loggedAt,
          icon: _iconForCare(log.category),
          color: AppColors.sageAccent,
          title: log.summary.isNotEmpty ? log.summary : log.category.label,
          subtitle: joinParts([
            petLabel(log.petId),
            if (log.summary.isNotEmpty) log.category.label,
            log.notes,
          ]),
        ),
      );
    }

    // 5. Symptoms
    for (final log in state.symptomLogs) {
      if (!matchesPet(log.petId)) continue;
      final isSevere = log.severity >= 4;
      entries.add(
        _TimelineEntry(
          id: 'symptom-${log.id}',
          petId: log.petId,
          category: _TimelineFilter.health,
          timestamp: log.recordedAt,
          icon: Icons.healing_rounded,
          color: isSevere ? AppColors.coralAlert : AppColors.amberWarn,
          title: log.tags.isNotEmpty ? log.tags.join(', ') : 'Symptom logged',
          subtitle: joinParts([
            petLabel(log.petId),
            log.severityLabel,
            log.notes,
          ]),
          badgeLabel: '${log.severity}/5',
          badgeTone: isSevere ? BadgeTone.danger : BadgeTone.warning,
        ),
      );
    }

    // 6. Weights
    for (final log in state.weightLogs) {
      if (!matchesPet(log.petId)) continue;
      entries.add(
        _TimelineEntry(
          id: 'weight-${log.id}',
          petId: log.petId,
          category: _TimelineFilter.health,
          timestamp: log.recordedAt,
          icon: Icons.monitor_weight_outlined,
          color: AppColors.mintSuccess,
          title: 'Weight: ${state.formatWeight(log.weightKg)}',
          subtitle: joinParts([
            petLabel(log.petId),
            log.note.isNotEmpty ? log.note : 'Weight check-in',
          ]),
        ),
      );
    }

    // 7. Vaccinations
    for (final v in state.vaccinations) {
      if (!matchesPet(v.petId)) continue;
      final (Color color, BadgeTone tone) = v.isOverdue
          ? (AppColors.coralAlert, BadgeTone.danger)
          : v.isDueSoon
              ? (AppColors.amberWarn, BadgeTone.warning)
              : (AppColors.mintSuccess, BadgeTone.success);
      entries.add(
        _TimelineEntry(
          id: 'vaccine-${v.id}',
          petId: v.petId,
          category: _TimelineFilter.health,
          timestamp: v.dateGiven,
          icon: Icons.vaccines_outlined,
          color: color,
          title: 'Vaccine: ${v.name}',
          subtitle: joinParts([
            petLabel(v.petId),
            v.clinicName,
            if (v.nextDueDate != null)
              'Next due ${DateFormat('MMM d, y').format(v.nextDueDate!)}',
            v.notes,
          ]),
          badgeLabel: v.dueStatusLabel,
          badgeTone: tone,
        ),
      );
    }

    // 8. Vet Visits
    for (final v in state.vetVisits) {
      if (!matchesPet(v.petId)) continue;
      final BadgeTone tone = switch (v.status) {
        VetVisitStatus.upcoming => BadgeTone.info,
        VetVisitStatus.completed => BadgeTone.success,
        VetVisitStatus.cancelled => BadgeTone.neutral,
      };
      entries.add(
        _TimelineEntry(
          id: 'visit-${v.id}',
          petId: v.petId,
          category: _TimelineFilter.visits,
          timestamp: v.dateTime,
          icon: Icons.local_hospital_outlined,
          color: v.status == VetVisitStatus.cancelled
              ? const Color(0xFF7D908D)
              : AppColors.skyInfo,
          title: v.reason.isNotEmpty ? v.reason : 'Vet visit',
          subtitle: joinParts([
            petLabel(v.petId),
            v.clinicName,
            v.vetName,
            if (v.cost != null) '\$${v.cost!.toStringAsFixed(2)}',
            v.notes,
          ]),
          badgeLabel: v.status.label,
          badgeTone: tone,
        ),
      );
    }

    // 9. Documents
    for (final doc in state.documents) {
      if (!matchesPet(doc.petId)) continue;
      entries.add(
        _TimelineEntry(
          id: 'doc-${doc.id}',
          petId: doc.petId,
          category: _TimelineFilter.docs,
          timestamp: doc.addedAt,
          icon: doc.category.icon,
          color: const Color(0xFF8C6BB1),
          title: doc.title,
          subtitle: joinParts([
            petLabel(doc.petId),
            doc.category.label,
            doc.fileSizeLabel,
            doc.notes,
          ]),
          badgeLabel: doc.isPdf
              ? 'PDF'
              : doc.isImage
                  ? 'Image'
                  : 'File',
          badgeTone: BadgeTone.neutral,
        ),
      );
    }

    final filtered = _filter == _TimelineFilter.all
        ? entries
        : entries.where((e) => e.category == _filter).toList();

    filtered.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return filtered;
  }

  String _dateHeaderFor(DateTime dt, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final day = DateTime(dt.year, dt.month, dt.day);
    if (day == today) return 'Today';
    if (day == yesterday) return 'Yesterday';
    return DateFormat('EEE, MMM d, y').format(day);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final scopedPet = widget.petId != null ? state.petById(widget.petId!) : null;
    final entries = _buildEntries(state);
    final now = DateTime.now();

    // Group entries by date key while preserving reverse-chronological order.
    final groups = <String, List<_TimelineEntry>>{};
    for (final entry in entries) {
      final header = _dateHeaderFor(entry.timestamp, now);
      groups.putIfAbsent(header, () => []).add(entry);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          scopedPet != null ? "${scopedPet.name}'s Timeline" : 'Activity Timeline',
        ),
      ),
      body: Column(
        children: [
          if (widget.petId == null && state.pets.length > 1)
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: const Text('All Pets'),
                      selected: _petFilterId == null,
                      onSelected: (_) => setState(() => _petFilterId = null),
                    ),
                  ),
                  ...state.pets.map(
                    (pet) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text('${pet.species.emoji} ${pet.name}'),
                        selected: _petFilterId == pet.id,
                        onSelected: (_) => setState(() => _petFilterId = pet.id),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              children: _TimelineFilter.values.map((filter) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    avatar: Icon(filter.icon, size: 16),
                    label: Text(filter.label),
                    selected: _filter == filter,
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: entries.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                    children: [
                      EmptyStateCard(
                        icon: Icons.timeline_rounded,
                        title: _filter == _TimelineFilter.all
                            ? 'No activity yet'
                            : 'No ${_filter.label.toLowerCase()} events',
                        message: _filter == _TimelineFilter.all
                            ? 'Doses, meals, water refills, care logs, health records, visits, and documents will appear here chronologically.'
                            : 'Try switching filters or log a new entry to see it on the timeline.',
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    itemCount: groups.length,
                    itemBuilder: (ctx, index) {
                      final header = groups.keys.elementAt(index);
                      final groupEntries = groups[header]!;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 2,
                                bottom: 10,
                                top: 4,
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    header,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: cs.onSurface,
                                        ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cs.surfaceContainerHighest
                                          .withValues(alpha: 0.6),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '${groupEntries.length}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ...List.generate(groupEntries.length, (i) {
                              final entry = groupEntries[i];
                              final isLast = i == groupEntries.length - 1;
                              return _TimelineTile(
                                entry: entry,
                                isLast: isLast,
                              );
                            }),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  final _TimelineEntry entry;
  final bool isLast;

  const _TimelineTile({
    required this.entry,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final timeLabel = DateFormat.jm().format(entry.timestamp);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: entry.color.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: entry.color.withValues(alpha: 0.5),
                      width: 1.4,
                    ),
                  ),
                  child: Icon(entry.icon, size: 16, color: entry.color),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: cs.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              entry.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            timeLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      if (entry.subtitle.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          entry.subtitle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                      if (entry.badgeLabel != null) ...[
                        const SizedBox(height: 6),
                        StatusBadge(
                          label: entry.badgeLabel!,
                          tone: entry.badgeTone,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
