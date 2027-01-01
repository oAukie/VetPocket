import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/species_presets.dart';
import '../models/care_task.dart';
import '../models/pet.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';

class CareTasksScreen extends StatefulWidget {
  final String? petId;

  const CareTasksScreen({super.key, this.petId});

  @override
  State<CareTasksScreen> createState() => _CareTasksScreenState();
}

class _CareTasksScreenState extends State<CareTasksScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String? _selectedPetFilterId;

  static const List<int> _quickIntervals = [7, 14, 30, 90, 180, 365, 0];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String? get _effectivePetId => widget.petId ?? _selectedPetFilterId;

  Future<void> _openTaskDialog({
    CareTask? existing,
    bool defaultMilestone = false,
  }) async {
    final state = context.read<AppState>();
    if (state.pets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a pet first before creating tasks.')),
      );
      return;
    }

    final initialPetId = existing?.petId ??
        (_effectivePetId != null &&
                state.pets.any((p) => p.id == _effectivePetId)
            ? _effectivePetId!
            : state.pets.first.id);

    String petId = state.pets.any((p) => p.id == initialPetId)
        ? initialPetId
        : state.pets.first.id;
    CareTaskCategory category = existing?.category ??
        (defaultMilestone
            ? CareTaskCategory.milestone
            : CareTaskCategory.fleaTick);
    int intervalDays =
        existing?.intervalDays ?? (defaultMilestone ? 0 : 30);
    DateTime? nextDueAt = existing?.nextDueAt ??
        (defaultMilestone
            ? DateTime.now()
            : DateTime.now().add(Duration(days: intervalDays > 0 ? intervalDays : 30)));

    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final intervalCtrl =
        TextEditingController(text: intervalDays.toString());
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String? titleError;

    final saved = await showDialog<CareTask>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final isOneTime =
              category == CareTaskCategory.milestone || intervalDays <= 0;
          final dateLabel = nextDueAt == null
              ? 'Not set'
              : DateFormat.yMMMd().format(nextDueAt!);

          return AlertDialog(
            title: Text(
              existing != null
                  ? 'Edit Care Task'
                  : (defaultMilestone ? 'New Milestone' : 'New Care Task'),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: petId,
                    decoration: const InputDecoration(labelText: 'Pet'),
                    items: state.pets
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text('${p.species.emoji} ${p.name}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setLocal(() => petId = v);
                    },
                  ),
                  if (existing == null && !defaultMilestone) ...[
                    const SizedBox(height: 10),
                    Builder(
                      builder: (_) {
                        final pet = state.petById(petId);
                        if (pet == null) return const SizedBox.shrink();
                        final presets = SpeciesPresets.forSpecies(pet.species).careTaskPresets;
                        if (presets.isEmpty) return const SizedBox.shrink();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${pet.species.emoji} Quick presets for ${pet.species.label}',
                              style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final preset in presets)
                                  ActionChip(
                                    visualDensity: VisualDensity.compact,
                                    avatar: Icon(preset.category.icon, size: 15),
                                    label: Text(
                                      preset.title,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    onPressed: () {
                                      setLocal(() {
                                        titleCtrl.text = preset.title;
                                        category = preset.category;
                                        intervalDays = preset.intervalDays;
                                        intervalCtrl.text = '${preset.intervalDays}';
                                        nextDueAt = DateTime.now()
                                            .add(Duration(days: preset.intervalDays));
                                        titleError = null;
                                      });
                                    },
                                  ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  DropdownButtonFormField<CareTaskCategory>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: CareTaskCategory.values
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(c.icon, size: 18),
                                const SizedBox(width: 8),
                                Text(c.label),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setLocal(() {
                        category = v;
                        if (v == CareTaskCategory.milestone) {
                          intervalDays = 0;
                          intervalCtrl.text = '0';
                        } else if (intervalDays == 0 && existing == null) {
                          intervalDays = 30;
                          intervalCtrl.text = '30';
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    autofocus: existing == null,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: 'Title *',
                      hintText: isOneTime
                          ? 'e.g., Gotcha day, First walk'
                          : 'e.g., Flea & tick chew',
                      errorText: titleError,
                    ),
                    onChanged: (_) {
                      if (titleError != null) {
                        setLocal(() => titleError = null);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Repeat Interval',
                    style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _quickIntervals.map((days) {
                      final selected = intervalDays == days;
                      final label = days == 0 ? 'One-time' : '${days}d';
                      return ChoiceChip(
                        label: Text(label),
                        selected: selected,
                        onSelected: (_) {
                          setLocal(() {
                            intervalDays = days;
                            intervalCtrl.text = days.toString();
                            if (days == 0 &&
                                existing == null &&
                                category != CareTaskCategory.milestone) {
                              category = CareTaskCategory.milestone;
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: intervalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Interval (days, 0 = one-time)',
                    ),
                    onChanged: (raw) {
                      final parsed = int.tryParse(raw.trim());
                      if (parsed != null && parsed >= 0) {
                        setLocal(() => intervalDays = parsed);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: nextDueAt ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate:
                            DateTime.now().add(const Duration(days: 365 * 20)),
                      );
                      if (picked != null) {
                        setLocal(() => nextDueAt = picked);
                      }
                    },
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: Text(
                      isOneTime
                          ? 'Date: $dateLabel'
                          : 'Next due: $dateLabel',
                    ),
                  ),
                  if (nextDueAt != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => setLocal(() => nextDueAt = null),
                        child: const Text('Clear date'),
                      ),
                    ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 3,
                    minLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      hintText: 'Dosage, brand, groomer info...',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              if (existing != null)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(ctx).colorScheme.error,
                  ),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: ctx,
                      builder: (dCtx) => AlertDialog(
                        title: const Text('Delete task?'),
                        content: Text('Remove "${existing.title}"?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dCtx, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  Theme.of(dCtx).colorScheme.error,
                            ),
                            onPressed: () => Navigator.pop(dCtx, true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true && ctx.mounted) {
                      await state.deleteCareTask(existing.id);
                      if (ctx.mounted) Navigator.pop(ctx);
                    }
                  },
                  child: const Text('Delete'),
                ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final title = titleCtrl.text.trim();
                  if (title.isEmpty) {
                    setLocal(() => titleError = 'Please enter a title');
                    return;
                  }
                  final parsedInterval =
                      int.tryParse(intervalCtrl.text.trim()) ?? intervalDays;
                  final finalInterval =
                      category == CareTaskCategory.milestone
                          ? 0
                          : (parsedInterval < 0 ? 0 : parsedInterval);
                  Navigator.pop(
                    ctx,
                    CareTask(
                      id: existing?.id ?? '',
                      petId: petId,
                      title: title,
                      category: category,
                      intervalDays: finalInterval,
                      lastDoneAt: existing?.lastDoneAt,
                      nextDueAt: nextDueAt,
                      notes: notesCtrl.text.trim(),
                    ),
                  );
                },
                child: Text(existing != null ? 'Save' : 'Add'),
              ),
            ],
          );
        },
      ),
    );

    titleCtrl.dispose();
    intervalCtrl.dispose();
    notesCtrl.dispose();

    if (saved != null && mounted) {
      await state.saveCareTask(saved);
    }
  }

  Future<void> _confirmDelete(CareTask task) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('Remove "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<AppState>().deleteCareTask(task.id);
    }
  }

  Future<void> _markDone(CareTask task) async {
    await context.read<AppState>().markCareTaskDone(task);
    if (!mounted) return;
    final nextText = task.isMilestone
        ? 'Marked "${task.title}" as celebrated!'
        : 'Marked "${task.title}" done — next due ${DateFormat.MMMd().format(DateTime.now().add(Duration(days: task.intervalDays)))}';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nextText)),
    );
  }

  List<CareTask> _sortRecurring(List<CareTask> tasks) {
    final sorted = List<CareTask>.from(tasks);
    sorted.sort((a, b) {
      int rank(CareTask t) {
        if (t.isOverdue) return 0;
        if (t.isDueSoon) return 1;
        if (t.nextDueAt != null) return 2;
        return 3;
      }

      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      if (a.nextDueAt != null && b.nextDueAt != null) {
        return a.nextDueAt!.compareTo(b.nextDueAt!);
      }
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return sorted;
  }

  _BirthdayInfo? _computeNextBirthday(Pet pet) {
    final bd = pet.birthDate;
    if (bd == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    DateTime birthdayInYear(int year) {
      final isLeap = (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
      final day = (bd.month == 2 && bd.day == 29 && !isLeap) ? 28 : bd.day;
      return DateTime(year, bd.month, day);
    }

    var next = birthdayInYear(today.year);
    if (next.isBefore(today)) {
      next = birthdayInYear(today.year + 1);
    }
    final daysUntil = next.difference(today).inDays;
    final turningAge = next.year - bd.year;
    return _BirthdayInfo(
      pet: pet,
      nextDate: next,
      daysUntil: daysUntil,
      turningAge: turningAge,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final effectivePetId = _effectivePetId;
    final lockedPet = widget.petId != null ? state.petById(widget.petId!) : null;

    final filteredTasks = state.careTasks
        .where((t) => effectivePetId == null || t.petId == effectivePetId)
        .toList();
    final recurringTasks =
        _sortRecurring(filteredTasks.where((t) => !t.isMilestone).toList());
    final milestoneTasks = filteredTasks.where((t) => t.isMilestone).toList()
      ..sort((a, b) {
        final aDate = a.nextDueAt ?? DateTime(9999);
        final bDate = b.nextDueAt ?? DateTime(9999);
        return aDate.compareTo(bDate);
      });

    final birthdayPets = state.pets
        .where((p) => effectivePetId == null || p.id == effectivePetId)
        .map(_computeNextBirthday)
        .whereType<_BirthdayInfo>()
        .toList()
      ..sort((a, b) => a.daysUntil.compareTo(b.daysUntil));

    final showPetChips = widget.petId == null && state.pets.length > 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          lockedPet != null ? '${lockedPet.name} • Care Tasks' : 'Care Tasks',
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'Recurring (${recurringTasks.length})'),
            Tab(
              text:
                  'Milestones (${birthdayPets.length + milestoneTasks.length})',
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openTaskDialog(
          defaultMilestone: _tabController.index == 1,
        ),
        icon: const Icon(Icons.add_rounded),
        label: AnimatedBuilder(
          animation: _tabController,
          builder: (_, _) => Text(
            _tabController.index == 1 ? 'Add Milestone' : 'Add Task',
          ),
        ),
      ),
      body: Column(
        children: [
          if (showPetChips)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All pets'),
                    selected: _selectedPetFilterId == null,
                    onSelected: (_) =>
                        setState(() => _selectedPetFilterId = null),
                  ),
                  const SizedBox(width: 8),
                  for (final pet in state.pets) ...[
                    ChoiceChip(
                      label: Text('${pet.species.emoji} ${pet.name}'),
                      selected: _selectedPetFilterId == pet.id,
                      onSelected: (_) =>
                          setState(() => _selectedPetFilterId = pet.id),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildRecurringTab(context, state, recurringTasks),
                _buildMilestonesTab(
                  context,
                  state,
                  birthdayPets,
                  milestoneTasks,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecurringTab(
    BuildContext context,
    AppState state,
    List<CareTask> tasks,
  ) {
    if (tasks.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
        children: [
          EmptyStateCard(
            icon: Icons.task_alt_rounded,
            title: 'No recurring care tasks',
            message:
                'Track flea & tick doses, heartworm, nail trims, grooming, dental cleans, and filter swaps.',
            actionLabel: 'Add Care Task',
            onAction: () => _openTaskDialog(defaultMilestone: false),
          ),
        ],
      );
    }

    final overdueCount = tasks.where((t) => t.isOverdue).length;
    final dueSoonCount = tasks.where((t) => t.isDueSoon).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        if (overdueCount > 0 || dueSoonCount > 0) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (overdueCount > 0)
                StatusBadge(
                  label: '$overdueCount overdue',
                  icon: Icons.warning_amber_rounded,
                  tone: BadgeTone.danger,
                ),
              if (dueSoonCount > 0)
                StatusBadge(
                  label: '$dueSoonCount due soon',
                  icon: Icons.schedule_rounded,
                  tone: BadgeTone.warning,
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        for (final task in tasks) ...[
          _RecurringTaskCard(
            task: task,
            pet: state.petById(task.petId),
            showPetName: widget.petId == null,
            onMarkDone: () => _markDone(task),
            onEdit: () => _openTaskDialog(existing: task),
            onDelete: () => _confirmDelete(task),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildMilestonesTab(
    BuildContext context,
    AppState state,
    List<_BirthdayInfo> birthdays,
    List<CareTask> milestones,
  ) {
    final cs = Theme.of(context).colorScheme;
    if (birthdays.isEmpty && milestones.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
        children: [
          EmptyStateCard(
            icon: Icons.celebration_outlined,
            title: 'No birthdays or milestones yet',
            message:
                'Add birth dates to pet profiles for countdowns, or save custom gotcha days and milestones here.',
            actionLabel: 'Add Milestone',
            onAction: () => _openTaskDialog(defaultMilestone: true),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        if (birthdays.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 2),
            child: Text(
              'Upcoming Birthdays',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurfaceVariant,
                  ),
            ),
          ),
          for (final info in birthdays) ...[
            _BirthdayCard(info: info),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
        ],
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 2),
          child: Text(
            'Custom Milestones',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurfaceVariant,
                ),
          ),
        ),
        if (milestones.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(Icons.celebration_outlined, color: cs.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No custom milestones yet. Tap "Add Milestone" to save gotcha days or special moments.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          for (final milestone in milestones) ...[
            _MilestoneCard(
              task: milestone,
              pet: state.petById(milestone.petId),
              showPetName: widget.petId == null,
              onMarkDone: () => _markDone(milestone),
              onEdit: () => _openTaskDialog(
                existing: milestone,
                defaultMilestone: true,
              ),
              onDelete: () => _confirmDelete(milestone),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _BirthdayInfo {
  final Pet pet;
  final DateTime nextDate;
  final int daysUntil;
  final int turningAge;

  const _BirthdayInfo({
    required this.pet,
    required this.nextDate,
    required this.daysUntil,
    required this.turningAge,
  });
}

class _BirthdayCard extends StatelessWidget {
  final _BirthdayInfo info;

  const _BirthdayCard({required this.info});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final countdownLabel = switch (info.daysUntil) {
      0 => 'Today!',
      1 => 'Tomorrow',
      _ => 'In ${info.daysUntil}d',
    };
    final tone = info.daysUntil <= 7
        ? BadgeTone.success
        : (info.daysUntil <= 30 ? BadgeTone.primary : BadgeTone.info);
    final ageText = info.turningAge <= 0
        ? 'Birth date coming up'
        : 'Turning ${info.turningAge} ${info.turningAge == 1 ? 'yr' : 'yrs'}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            PetAvatar(pet: info.pet, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "${info.pet.name}'s Birthday",
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$ageText • ${DateFormat.MMMd().format(info.nextDate)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(
              label: countdownLabel,
              icon: Icons.cake_outlined,
              tone: tone,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecurringTaskCard extends StatelessWidget {
  final CareTask task;
  final Pet? pet;
  final bool showPetName;
  final VoidCallback onMarkDone;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RecurringTaskCard({
    required this.task,
    required this.pet,
    required this.showPetName,
    required this.onMarkDone,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final BadgeTone tone = task.isOverdue
        ? BadgeTone.danger
        : (task.isDueSoon ? BadgeTone.warning : BadgeTone.primary);
    final Color iconBg = task.isOverdue
        ? (isDark ? const Color(0xFF422020) : AppColors.coralSoft)
        : (task.isDueSoon
            ? (isDark ? const Color(0xFF3E2D16) : AppColors.amberSoft)
            : cs.primaryContainer);
    final Color iconFg = task.isOverdue
        ? (isDark ? const Color(0xFFF5A0A0) : AppColors.coralAlert)
        : (task.isDueSoon
            ? (isDark ? const Color(0xFFF6BE7D) : AppColors.amberWarn)
            : cs.primary);

    final metaParts = <String>[
      if (showPetName && pet != null) '${pet!.species.emoji} ${pet!.name}',
      task.category.label,
      'Every ${task.intervalDays}d',
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(task.category.icon, color: iconFg, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                task.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(
                              label: task.dueStatusLabel,
                              tone: tone,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          metaParts.join(' • '),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                        ),
                        if (task.lastDoneAt != null || task.nextDueAt != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            [
                              if (task.nextDueAt != null)
                                'Next: ${DateFormat.MMMd().format(task.nextDueAt!)}',
                              if (task.lastDoneAt != null)
                                'Last: ${DateFormat.MMMd().format(task.lastDoneAt!)}',
                            ].join(' • '),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Task actions',
                    onSelected: (v) {
                      if (v == 'edit') onEdit();
                      if (v == 'delete') onDelete();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Edit'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.delete_outline_rounded),
                          title: Text('Delete'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (task.notes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  task.notes,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                ),
              ],
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: onMarkDone,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Mark Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MilestoneCard extends StatelessWidget {
  final CareTask task;
  final Pet? pet;
  final bool showPetName;
  final VoidCallback onMarkDone;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MilestoneCard({
    required this.task,
    required this.pet,
    required this.showPetName,
    required this.onMarkDone,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dateText =
        task.nextDueAt != null ? DateFormat.yMMMd().format(task.nextDueAt!) : '';
    final metaParts = <String>[
      if (showPetName && pet != null) '${pet!.species.emoji} ${pet!.name}',
      if (dateText.isNotEmpty) dateText,
      if (task.lastDoneAt != null)
        'Done ${DateFormat.MMMd().format(task.lastDoneAt!)}',
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  task.category.icon,
                  color: cs.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            task.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 6),
                        StatusBadge(
                          label:
                              task.lastDoneAt != null ? 'Logged' : 'Milestone',
                          tone: task.lastDoneAt != null
                              ? BadgeTone.success
                              : BadgeTone.info,
                        ),
                      ],
                    ),
                    if (metaParts.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        metaParts.join(' • '),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                      ),
                    ],
                    if (task.notes.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        task.notes,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                      ),
                    ],
                    if (task.lastDoneAt == null) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: onMarkDone,
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Mark Celebrated'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Milestone actions',
                onSelected: (v) {
                  if (v == 'edit') onEdit();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Edit'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.delete_outline_rounded),
                      title: Text('Delete'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
