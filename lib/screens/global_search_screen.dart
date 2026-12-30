import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/pet.dart';
import '../models/vet_contact.dart';
import '../state/app_state.dart';
import '../widgets/empty_state.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';
import 'care_tasks_screen.dart';
import 'document_vault_screen.dart';
import 'pet_detail_screen.dart';

enum _SearchCategory {
  all('All', Icons.search_rounded),
  pets('Pets', Icons.pets_rounded),
  meds('Meds', Icons.medication_outlined),
  visits('Visits', Icons.local_hospital_outlined),
  health('Health', Icons.monitor_heart_outlined),
  care('Care', Icons.cleaning_services_outlined),
  tasks('Tasks', Icons.task_alt_rounded),
  contacts('Contacts', Icons.contact_phone_outlined),
  docs('Docs', Icons.folder_outlined);

  const _SearchCategory(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _SearchResultItem {
  final _SearchCategory category;
  final String title;
  final String subtitle;
  final String? badge;
  final BadgeTone badgeTone;
  final IconData icon;
  final Pet? pet;
  final VoidCallback onTap;

  const _SearchResultItem({
    required this.category,
    required this.title,
    required this.subtitle,
    this.badge,
    this.badgeTone = BadgeTone.neutral,
    required this.icon,
    this.pet,
    required this.onTap,
  });
}

class GlobalSearchScreen extends StatefulWidget {
  final String initialQuery;

  const GlobalSearchScreen({super.key, this.initialQuery = ''});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  late final TextEditingController _queryCtrl;
  _SearchCategory _selectedCategory = _SearchCategory.all;

  @override
  void initState() {
    super.initState();
    _queryCtrl = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  bool _matches(String q, Iterable<String?> fields) {
    if (q.isEmpty) return true;
    for (final field in fields) {
      if (field != null && field.toLowerCase().contains(q)) {
        return true;
      }
    }
    return false;
  }

  void _openPet(String petId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PetDetailScreen(petId: petId),
      ),
    );
  }

  void _openVault(String petId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DocumentVaultScreen(petId: petId),
      ),
    );
  }

  void _openCareTasks(String petId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CareTasksScreen(petId: petId),
      ),
    );
  }

  void _showContactSheet(VetContact contact) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(contact.category.icon, color: cs.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          contact.name,
                          style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        Text(
                          contact.category.label,
                          style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (contact.phone.isNotEmpty)
                _ContactDetailRow(
                  icon: Icons.phone_outlined,
                  label: contact.phone,
                  onCopy: () {
                    Clipboard.setData(ClipboardData(text: contact.phone));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Phone number copied')),
                    );
                  },
                ),
              if (contact.email.isNotEmpty)
                _ContactDetailRow(
                  icon: Icons.email_outlined,
                  label: contact.email,
                  onCopy: () {
                    Clipboard.setData(ClipboardData(text: contact.email));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Email copied')),
                    );
                  },
                ),
              if (contact.address.isNotEmpty)
                _ContactDetailRow(
                  icon: Icons.location_on_outlined,
                  label: contact.address,
                ),
              if (contact.hours.isNotEmpty)
                _ContactDetailRow(
                  icon: Icons.schedule_rounded,
                  label: contact.hours,
                ),
              if (contact.notes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  contact.notes,
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Map<_SearchCategory, List<_SearchResultItem>> _buildGroupedResults(
    AppState state,
    String rawQuery,
  ) {
    final q = rawQuery.trim().toLowerCase();
    final grouped = <_SearchCategory, List<_SearchResultItem>>{};

    void addItem(_SearchResultItem item) {
      grouped.putIfAbsent(item.category, () => []).add(item);
    }

    // Pets
    for (final pet in state.pets) {
      if (_matches(q, [
        pet.name,
        pet.breed,
        pet.species.label,
        pet.microchipId,
        pet.vetClinicName,
        pet.emergencyVetName,
        pet.notes,
        ...pet.allergies,
        ...pet.doNotGive,
      ])) {
        addItem(_SearchResultItem(
          category: _SearchCategory.pets,
          title: pet.name,
          subtitle: [
            pet.species.label,
            if (pet.breed.isNotEmpty) pet.breed,
            if (pet.birthDate != null) pet.ageLabel,
          ].join(' • '),
          badge: pet.hasSafetyFlags ? 'Safety alert' : null,
          badgeTone: BadgeTone.warning,
          icon: pet.species.icon,
          pet: pet,
          onTap: () => _openPet(pet.id),
        ));
      }
    }

    // Medications
    for (final med in state.medications) {
      final pet = state.petById(med.petId);
      if (_matches(q, [
        med.name,
        med.dosage,
        med.frequency,
        med.instructions,
        med.taperNote,
        med.status.label,
        pet?.name,
      ])) {
        addItem(_SearchResultItem(
          category: _SearchCategory.meds,
          title: med.name,
          subtitle: [
            if (pet != null) pet.name,
            med.dosage,
            med.scheduleBadgeLabel,
          ].join(' • '),
          badge: med.isLowRefill ? 'Low refill' : med.status.label,
          badgeTone: med.isLowRefill
              ? BadgeTone.warning
              : (med.isActive ? BadgeTone.success : BadgeTone.neutral),
          icon: Icons.medication_outlined,
          onTap: () => _openPet(med.petId),
        ));
      }
    }

    // Vet Visits
    for (final visit in state.vetVisits) {
      final pet = state.petById(visit.petId);
      if (_matches(q, [
        visit.reason,
        visit.clinicName,
        visit.vetName,
        visit.notes,
        visit.status.label,
        pet?.name,
      ])) {
        addItem(_SearchResultItem(
          category: _SearchCategory.visits,
          title: visit.reason.isNotEmpty ? visit.reason : 'Vet Visit',
          subtitle: [
            if (pet != null) pet.name,
            if (visit.clinicName.isNotEmpty) visit.clinicName,
            DateFormat.yMMMd().format(visit.dateTime),
          ].join(' • '),
          badge: visit.status.label,
          badgeTone: visit.isUpcoming ? BadgeTone.info : BadgeTone.neutral,
          icon: Icons.local_hospital_outlined,
          onTap: () => _openPet(visit.petId),
        ));
      }
    }

    // Symptoms / Health
    for (final symptom in state.symptomLogs) {
      final pet = state.petById(symptom.petId);
      if (_matches(q, [
        ...symptom.tags,
        symptom.notes,
        symptom.severityLabel,
        pet?.name,
      ])) {
        addItem(_SearchResultItem(
          category: _SearchCategory.health,
          title: symptom.tags.isNotEmpty
              ? symptom.tags.join(', ')
              : 'Health Log',
          subtitle: [
            if (pet != null) pet.name,
            DateFormat.yMMMd().format(symptom.recordedAt),
            if (symptom.notes.isNotEmpty) symptom.notes,
          ].join(' • '),
          badge: symptom.severityLabel,
          badgeTone: symptom.severity >= 4
              ? BadgeTone.danger
              : (symptom.severity == 3 ? BadgeTone.warning : BadgeTone.neutral),
          icon: Icons.monitor_heart_outlined,
          onTap: () => _openPet(symptom.petId),
        ));
      }
    }

    // Care Logs
    for (final log in state.careLogs) {
      final pet = state.petById(log.petId);
      if (_matches(q, [
        log.summary,
        log.category.label,
        log.notes,
        pet?.name,
      ])) {
        addItem(_SearchResultItem(
          category: _SearchCategory.care,
          title: log.summary.isNotEmpty ? log.summary : log.category.label,
          subtitle: [
            if (pet != null) pet.name,
            log.category.label,
            DateFormat.MMMd().format(log.loggedAt),
          ].join(' • '),
          icon: Icons.cleaning_services_outlined,
          onTap: () => _openPet(log.petId),
        ));
      }
    }

    // Care Tasks
    for (final task in state.careTasks) {
      final pet = state.petById(task.petId);
      if (_matches(q, [
        task.title,
        task.category.label,
        task.notes,
        pet?.name,
      ])) {
        addItem(_SearchResultItem(
          category: _SearchCategory.tasks,
          title: task.title,
          subtitle: [
            if (pet != null) pet.name,
            task.category.label,
            if (!task.isMilestone) 'Every ${task.intervalDays}d',
          ].join(' • '),
          badge: task.dueStatusLabel,
          badgeTone: task.isOverdue
              ? BadgeTone.danger
              : (task.isDueSoon ? BadgeTone.warning : BadgeTone.primary),
          icon: task.category.icon,
          onTap: () => _openCareTasks(task.petId),
        ));
      }
    }

    // Vet Contacts
    for (final contact in state.vetContacts) {
      if (_matches(q, [
        contact.name,
        contact.category.label,
        contact.phone,
        contact.email,
        contact.address,
        contact.hours,
        contact.notes,
      ])) {
        addItem(_SearchResultItem(
          category: _SearchCategory.contacts,
          title: contact.name,
          subtitle: [
            contact.category.label,
            if (contact.phone.isNotEmpty) contact.phone,
            if (contact.address.isNotEmpty) contact.address,
          ].join(' • '),
          icon: contact.category.icon,
          onTap: () => _showContactSheet(contact),
        ));
      }
    }

    // Vault Documents
    for (final doc in state.documents) {
      final pet = state.petById(doc.petId);
      if (_matches(q, [
        doc.title,
        doc.fileName,
        doc.category.label,
        doc.notes,
        pet?.name,
      ])) {
        addItem(_SearchResultItem(
          category: _SearchCategory.docs,
          title: doc.title,
          subtitle: [
            if (pet != null) pet.name,
            doc.category.label,
            if (doc.fileSizeLabel.isNotEmpty) doc.fileSizeLabel,
          ].join(' • '),
          icon: doc.category.icon,
          onTap: () => _openVault(doc.petId),
        ));
      }
    }

    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final query = _queryCtrl.text;
    final hasQuery = query.trim().isNotEmpty;
    final grouped = _buildGroupedResults(state, query);

    final totalMatches = grouped.values.fold<int>(
      0,
      (sum, items) => sum + items.length,
    );

    final visibleCategories = _SearchCategory.values
        .where((c) => c != _SearchCategory.all)
        .where((c) => _selectedCategory == _SearchCategory.all || _selectedCategory == c)
        .where((c) => (grouped[c]?.isNotEmpty ?? false))
        .toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextField(
            controller: _queryCtrl,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search pets, meds, visits, docs...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: hasQuery
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _queryCtrl.clear();
                        setState(() {});
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: _SearchCategory.values.map((cat) {
                final count = cat == _SearchCategory.all
                    ? totalMatches
                    : (grouped[cat]?.length ?? 0);
                final selected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    selected: selected,
                    label: Text(
                      hasQuery || cat != _SearchCategory.all
                          ? '${cat.label} ($count)'
                          : cat.label,
                    ),
                    onSelected: (_) =>
                        setState(() => _selectedCategory = cat),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: visibleCategories.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      EmptyStateCard(
                        icon: Icons.search_off_rounded,
                        title: hasQuery
                            ? 'No matches found'
                            : 'Nothing to search yet',
                        message: hasQuery
                            ? 'Try a different keyword or switch the category filter above.'
                            : 'Add pets, medications, visits, contacts, or documents to search across everything offline.',
                        actionLabel: hasQuery ? 'Clear Filters' : null,
                        onAction: hasQuery
                            ? () {
                                _queryCtrl.clear();
                                setState(() {
                                  _selectedCategory = _SearchCategory.all;
                                });
                              }
                            : null,
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: visibleCategories.length,
                    itemBuilder: (ctx, index) {
                      final cat = visibleCategories[index];
                      final items = grouped[cat]!;
                      return _CategorySection(
                        category: cat,
                        items: items,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  final _SearchCategory category;
  final List<_SearchResultItem> items;

  const _CategorySection({
    required this.category,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Row(
              children: [
                Icon(category.icon, size: 17, color: cs.primary),
                const SizedBox(width: 6),
                Text(
                  category.label,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(width: 8),
                StatusBadge(
                  label: '${items.length}',
                  tone: BadgeTone.primary,
                ),
              ],
            ),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  _SearchResultTile(item: items[i]),
                  if (i < items.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  final _SearchResultItem item;

  const _SearchResultTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      onTap: item.onTap,
      leading: item.pet != null
          ? PetAvatar(pet: item.pet!, size: 40)
          : Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(item.icon, size: 20, color: cs.primary),
            ),
      title: Text(
        item.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: item.subtitle.isNotEmpty
          ? Text(
              item.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            )
          : null,
      trailing: item.badge != null
          ? StatusBadge(label: item.badge!, tone: item.badgeTone)
          : Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
    );
  }
}

class _ContactDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onCopy;

  const _ContactDetailRow({
    required this.icon,
    required this.label,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: cs.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          if (onCopy != null)
            IconButton(
              tooltip: 'Copy',
              icon: const Icon(Icons.copy_rounded, size: 18),
              onPressed: onCopy,
            ),
        ],
      ),
    );
  }
}
