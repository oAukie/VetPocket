import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/feeding_log.dart';
import '../models/pet.dart';
import '../models/routine_bundle.dart';
import '../state/app_state.dart';
import '../widgets/empty_state.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';

class RoutinesScreen extends StatelessWidget {
  const RoutinesScreen({super.key});

  (String, IconData, BadgeTone) _timeMeta(String timeOfDay) {
    return switch (timeOfDay) {
      'morning' => ('Morning', Icons.wb_sunny_outlined, BadgeTone.warning),
      'evening' => ('Evening', Icons.nights_stay_outlined, BadgeTone.info),
      _ => ('Custom', Icons.schedule_rounded, BadgeTone.primary),
    };
  }

  String _formatAmount(double amount) {
    if (amount % 1 == 0) return amount.toInt().toString();
    return amount
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  Future<void> _openEditor(
    BuildContext context,
    AppState state, {
    RoutineBundle? existing,
  }) async {
    if (state.pets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a pet before creating a routine.')),
      );
      return;
    }

    final saved = await showDialog<RoutineBundle>(
      context: context,
      builder: (_) => _RoutineBundleDialog(
        state: state,
        existing: existing,
      ),
    );
    if (saved == null || !context.mounted) return;
    await state.saveRoutineBundle(saved);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          existing == null
              ? 'Saved routine "${saved.name}".'
              : 'Updated routine "${saved.name}".',
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppState state,
    RoutineBundle bundle,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Routine?'),
        content: Text('Remove "${bundle.name}" from your saved routines?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await state.deleteRoutineBundle(bundle.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Deleted "${bundle.name}".')),
    );
  }

  Future<void> _runBundle(
    BuildContext context,
    AppState state,
    RoutineBundle bundle,
    Pet? pet,
  ) async {
    final count = await state.runRoutineBundle(bundle);
    if (!context.mounted) return;
    final petLabel = pet?.name ?? 'pet';
    final msg = count == 0
        ? 'No pending items left to log for $petLabel.'
        : 'Logged $count ${count == 1 ? 'item' : 'items'} for $petLabel!';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final bundles = state.routineBundles;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Care Routines'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, state),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Routine'),
      ),
      body: bundles.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: EmptyStateCard(
                  icon: Icons.bolt_rounded,
                  title: 'No routine bundles yet',
                  message:
                      'Create one-tap morning or evening routines to log due meds, meals, water refills, and care notes together.',
                  actionLabel:
                      state.pets.isNotEmpty ? 'Create First Routine' : null,
                  onAction: state.pets.isNotEmpty
                      ? () => _openEditor(context, state)
                      : null,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: bundles.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final bundle = bundles[index];
                final pet = state.petById(bundle.petId);
                final (timeLabel, timeIcon, timeTone) =
                    _timeMeta(bundle.timeOfDay);

                final includedLines = <_SummaryLine>[];
                if (bundle.medicationIds.isNotEmpty) {
                  final medNames = bundle.medicationIds
                      .map((id) => state.medicationById(id)?.name)
                      .whereType<String>()
                      .toList();
                  final medLabel = medNames.isNotEmpty
                      ? medNames.join(', ')
                      : '${bundle.medicationIds.length} medication${bundle.medicationIds.length == 1 ? '' : 's'}';
                  includedLines.add(
                    _SummaryLine(Icons.medication_outlined, medLabel),
                  );
                }
                if (bundle.includeMeal) {
                  final amt = _formatAmount(bundle.defaultFoodAmount);
                  final food = bundle.defaultFoodName.trim().isNotEmpty
                      ? bundle.defaultFoodName.trim()
                      : 'Meal';
                  includedLines.add(
                    _SummaryLine(
                      Icons.restaurant_outlined,
                      '$food ($amt ${bundle.defaultFoodUnit})',
                    ),
                  );
                }
                if (bundle.includeWater) {
                  includedLines.add(
                    const _SummaryLine(
                      Icons.water_drop_outlined,
                      'Fresh water refill',
                    ),
                  );
                }
                if (bundle.includeCare) {
                  final note = bundle.careSummary.trim().isNotEmpty
                      ? bundle.careSummary.trim()
                      : 'Care note';
                  includedLines.add(
                    _SummaryLine(Icons.cleaning_services_outlined, note),
                  );
                }

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (pet != null)
                              PetAvatar(pet: pet, size: 46)
                            else
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: cs.primaryContainer,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Icon(
                                  Icons.pets_rounded,
                                  color: cs.primary,
                                ),
                              ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    bundle.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      if (pet != null)
                                        Text(
                                          pet.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: cs.onSurfaceVariant,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      StatusBadge(
                                        label: timeLabel,
                                        icon: timeIcon,
                                        tone: timeTone,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit routine',
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _openEditor(
                                context,
                                state,
                                existing: bundle,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete routine',
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: cs.error,
                              ),
                              onPressed: () =>
                                  _confirmDelete(context, state, bundle),
                            ),
                          ],
                        ),
                        if (includedLines.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: includedLines
                                .map(
                                  (line) => Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          line.icon,
                                          size: 16,
                                          color: cs.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            line.text,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ] else ...[
                          const SizedBox(height: 10),
                          Text(
                            'No actions selected yet.',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: cs.onSurfaceVariant,
                                      fontStyle: FontStyle.italic,
                                    ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () =>
                                _runBundle(context, state, bundle, pet),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Run Now'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _SummaryLine {
  final IconData icon;
  final String text;
  const _SummaryLine(this.icon, this.text);
}

class _RoutineBundleDialog extends StatefulWidget {
  final AppState state;
  final RoutineBundle? existing;

  const _RoutineBundleDialog({
    required this.state,
    this.existing,
  });

  @override
  State<_RoutineBundleDialog> createState() => _RoutineBundleDialogState();
}

class _RoutineBundleDialogState extends State<_RoutineBundleDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _foodNameController;
  late final TextEditingController _foodAmountController;
  late final TextEditingController _careSummaryController;

  late String _selectedPetId;
  late String _timeOfDay;
  late Set<String> _selectedMedIds;
  late bool _includeMeal;
  late String _foodUnit;
  late bool _includeWater;
  late bool _includeCare;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    final pets = widget.state.pets;
    final hasMatchingPet = b != null && pets.any((p) => p.id == b.petId);
    _selectedPetId = hasMatchingPet
        ? b.petId
        : (pets.isNotEmpty ? pets.first.id : '');
    _timeOfDay = b?.timeOfDay ?? 'morning';
    _selectedMedIds = Set<String>.from(b?.medicationIds ?? const []);
    _includeMeal = b?.includeMeal ?? true;
    _foodUnit = b?.defaultFoodUnit ?? 'cups';
    _includeWater = b?.includeWater ?? true;
    _includeCare = b?.includeCare ?? false;

    _nameController = TextEditingController(text: b?.name ?? '');
    _foodNameController = TextEditingController(text: b?.defaultFoodName ?? '');
    _foodAmountController = TextEditingController(
      text: b != null
          ? (b.defaultFoodAmount % 1 == 0
              ? b.defaultFoodAmount.toInt().toString()
              : b.defaultFoodAmount.toString())
          : '1',
    );
    _careSummaryController = TextEditingController(text: b?.careSummary ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _foodNameController.dispose();
    _foodAmountController.dispose();
    _careSummaryController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'Please enter a routine name.');
      return;
    }
    final parsedAmount =
        double.tryParse(_foodAmountController.text.trim()) ?? 1.0;
    final bundle = RoutineBundle(
      id: widget.existing?.id ?? '',
      name: name,
      petId: _selectedPetId,
      timeOfDay: _timeOfDay,
      medicationIds: _selectedMedIds.toList(),
      includeMeal: _includeMeal,
      defaultFoodName: _foodNameController.text.trim(),
      defaultFoodAmount: parsedAmount > 0 ? parsedAmount : 1.0,
      defaultFoodUnit: _foodUnit,
      includeWater: _includeWater,
      includeCare: _includeCare,
      careSummary: _careSummaryController.text.trim(),
    );
    Navigator.of(context).pop(bundle);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final activeMeds = state
        .medicationsForPet(_selectedPetId)
        .where((m) => m.isActive)
        .toList();
    final unitOptions = FeedingLog.commonUnits.contains(_foodUnit)
        ? FeedingLog.commonUnits
        : [_foodUnit, ...FeedingLog.commonUnits];

    return AlertDialog(
      title: Text(widget.existing == null ? 'New Routine' : 'Edit Routine'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Routine Name',
                  hintText: 'e.g., Morning Care',
                  errorText: _errorText,
                ),
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedPetId,
                decoration: const InputDecoration(labelText: 'Pet'),
                items: state.pets
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.species.emoji} ${p.name}'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null || value == _selectedPetId) return;
                  final validIds = state
                      .medicationsForPet(value)
                      .where((m) => m.isActive)
                      .map((m) => m.id)
                      .toSet();
                  setState(() {
                    _selectedPetId = value;
                    _selectedMedIds =
                        _selectedMedIds.where(validIds.contains).toSet();
                  });
                },
              ),
              const SizedBox(height: 12),
              Text(
                'Time of Day',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final option in const [
                    ('morning', 'Morning', Icons.wb_sunny_outlined),
                    ('evening', 'Evening', Icons.nights_stay_outlined),
                    ('custom', 'Custom', Icons.schedule_rounded),
                  ])
                    ChoiceChip(
                      label: Text(option.$2),
                      avatar: Icon(option.$3, size: 16),
                      selected: _timeOfDay == option.$1,
                      onSelected: (_) => setState(() => _timeOfDay = option.$1),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Active Medications',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              if (activeMeds.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No active medications for this pet.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                )
              else
                ...activeMeds.map(
                  (med) => CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: _selectedMedIds.contains(med.id),
                    title: Text(med.name),
                    subtitle: Text('${med.dosage} • ${med.frequency}'),
                    onChanged: (checked) {
                      setState(() {
                        if (checked == true) {
                          _selectedMedIds.add(med.id);
                        } else {
                          _selectedMedIds.remove(med.id);
                        }
                      });
                    },
                  ),
                ),
              const Divider(height: 20),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Log Meal'),
                value: _includeMeal,
                onChanged: (v) => setState(() => _includeMeal = v),
              ),
              if (_includeMeal) ...[
                TextField(
                  controller: _foodNameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Default Food Name',
                    hintText: 'e.g., Salmon Kibble',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _foodAmountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Amount'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _foodUnit,
                        decoration: const InputDecoration(labelText: 'Unit'),
                        items: unitOptions
                            .map(
                              (u) => DropdownMenuItem(value: u, child: Text(u)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _foodUnit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Log Water Refill'),
                value: _includeWater,
                onChanged: (v) => setState(() => _includeWater = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Log Care Note'),
                value: _includeCare,
                onChanged: (v) => setState(() => _includeCare = v),
              ),
              if (_includeCare)
                TextField(
                  controller: _careSummaryController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Care Summary',
                    hintText: 'e.g., Morning walk & paw wipe',
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(widget.existing == null ? 'Save' : 'Update'),
        ),
      ],
    );
  }
}
