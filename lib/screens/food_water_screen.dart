import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/feeding_log.dart';
import '../models/food_supply.dart';
import '../models/water_log.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';

/// Quick modal dialog to log a pet feeding with exact amount, unit, appetite,
/// and optional auto-deduction from a pantry FoodSupply.
Future<void> showLogFeedingDialog(
  BuildContext context, {
  String? initialPetId,
  FeedingLog? existing,
}) async {
  final state = context.read<AppState>();
  if (state.pets.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Add a pet first before logging a meal.')),
    );
    return;
  }

  String petId = existing?.petId ?? initialPetId ?? state.pets.first.id;
  MealType mealType = existing?.mealType ?? _defaultMealTypeForNow();
  final foodCtrl = TextEditingController(text: existing?.foodName ?? '');
  final amountCtrl = TextEditingController(
    text: existing != null
        ? (existing.amount % 1 == 0
            ? existing.amount.toInt().toString()
            : existing.amount.toString())
        : '1',
  );
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');
  String unit = existing?.unit ?? 'cups';
  AppetiteStatus appetite = existing?.appetite ?? AppetiteStatus.ateAll;
  String supplyId = existing?.supplyId ?? '';
  DateTime fedAt = existing?.fedAt ?? DateTime.now();

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) {
        final supplies = state.foodSuppliesForPet(petId);
        return AlertDialog(
          title: Text(existing == null ? 'Log Feeding' : 'Edit Feeding'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: petId,
                  decoration: const InputDecoration(labelText: 'Pet'),
                  items: state.pets
                      .map((p) => DropdownMenuItem(
                            value: p.id,
                            child: Text('${p.species.emoji} ${p.name}'),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setLocal(() {
                        petId = v;
                        if (!state.foodSuppliesForPet(v).any((s) => s.id == supplyId)) {
                          supplyId = '';
                        }
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<MealType>(
                  initialValue: mealType,
                  decoration: const InputDecoration(labelText: 'Meal Type'),
                  items: MealType.values
                      .map((m) => DropdownMenuItem(value: m, child: Text(m.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => mealType = v);
                  },
                ),
                if (supplies.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: supplyId,
                    decoration: const InputDecoration(
                      labelText: 'From Pantry Supply (auto-subtracts)',
                    ),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('None / Manual')),
                      ...supplies.map((s) => DropdownMenuItem(
                            value: s.id,
                            child: Text('${s.name} (${s.remainingLabel})'),
                          )),
                    ],
                    onChanged: (v) {
                      setLocal(() {
                        supplyId = v ?? '';
                        if (supplyId.isNotEmpty) {
                          final selected = state.foodSupplyById(supplyId);
                          if (selected != null) {
                            if (foodCtrl.text.trim().isEmpty) {
                              foodCtrl.text = selected.name;
                            }
                            unit = selected.unit;
                          }
                        }
                      });
                    },
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: foodCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Food Name / Brand',
                    hintText: 'e.g., Salmon Kibble, Wet Pate',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Amount *',
                          hintText: 'e.g., 1.5',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        initialValue: FeedingLog.commonUnits.contains(unit) ? unit : 'cups',
                        decoration: const InputDecoration(labelText: 'Unit'),
                        items: FeedingLog.commonUnits
                            .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setLocal(() => unit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<AppetiteStatus>(
                  initialValue: appetite,
                  decoration: const InputDecoration(labelText: 'How much eaten?'),
                  items: AppetiteStatus.values
                      .map((a) => DropdownMenuItem(value: a, child: Text(a.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => appetite = v);
                  },
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: ctx,
                      initialDate: fedAt,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (date == null || !ctx.mounted) return;
                    final time = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay.fromDateTime(fedAt),
                    );
                    setLocal(() {
                      fedAt = DateTime(
                        date.year,
                        date.month,
                        date.day,
                        time?.hour ?? fedAt.hour,
                        time?.minute ?? fedAt.minute,
                      );
                    });
                  },
                  icon: const Icon(Icons.schedule_rounded, size: 17),
                  label: Text(DateFormat('MMM d • h:mm a').format(fedAt)),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes (opt.)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amount <= 0) return;
                await state.saveFeedingLog(FeedingLog(
                  id: existing?.id ?? '',
                  petId: petId,
                  mealType: mealType,
                  foodName: foodCtrl.text.trim().isEmpty
                      ? mealType.label
                      : foodCtrl.text.trim(),
                  amount: amount,
                  unit: unit,
                  appetite: appetite,
                  supplyId: supplyId,
                  fedAt: fedAt,
                  notes: notesCtrl.text.trim(),
                ));
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    ),
  );
  foodCtrl.dispose();
  amountCtrl.dispose();
  notesCtrl.dispose();
}

MealType _defaultMealTypeForNow() {
  final h = DateTime.now().hour;
  if (h < 11) return MealType.breakfast;
  if (h < 15) return MealType.lunch;
  if (h < 21) return MealType.dinner;
  return MealType.snack;
}

/// Quick modal dialog to log a water refill, fresh bowl wash, or misting.
Future<void> showLogWaterDialog(
  BuildContext context, {
  String? initialPetId,
}) async {
  final state = context.read<AppState>();
  if (state.pets.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Add a pet first before logging water refills.')),
    );
    return;
  }

  String petId = initialPetId ?? state.pets.first.id;
  String action = WaterLog.commonActions.first;
  final ozCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  bool bowlCleaned = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: const Text('Log Water Refill'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: petId,
                decoration: const InputDecoration(labelText: 'Pet'),
                items: state.pets
                    .map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.species.emoji} ${p.name}'),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setLocal(() => petId = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: action,
                decoration: const InputDecoration(labelText: 'Action'),
                items: WaterLog.commonActions
                    .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setLocal(() {
                      action = v;
                      if (v == 'Fresh bowl & washed') bowlCleaned = true;
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ozCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Water Amount (oz, opt.)',
                  hintText: 'e.g., 16',
                ),
              ),
              const SizedBox(height: 6),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: bowlCleaned,
                onChanged: (v) => setLocal(() => bowlCleaned = v ?? false),
                title: const Text('Bowl cleaned / rinsed'),
              ),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes (opt.)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await state.saveWaterLog(WaterLog(
                id: '',
                petId: petId,
                action: action,
                amountOz: double.tryParse(ozCtrl.text.trim()),
                bowlCleaned: bowlCleaned,
                loggedAt: DateTime.now(),
                notes: notesCtrl.text.trim(),
              ));
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  ozCtrl.dispose();
  notesCtrl.dispose();
}

/// Modal dialog to add or edit a pantry FoodSupply bag/can/bin.
Future<void> showFoodSupplyDialog(
  BuildContext context, {
  String? initialPetId,
  FoodSupply? existing,
}) async {
  final state = context.read<AppState>();
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final remCtrl = TextEditingController(
    text: existing != null ? existing.remainingAmount.toString() : '20',
  );
  final totCtrl = TextEditingController(
    text: existing != null ? existing.totalAmount.toString() : '20',
  );
  final lowCtrl = TextEditingController(
    text: existing != null ? existing.lowThreshold.toString() : '4',
  );
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');
  String petId = existing?.petId ?? initialPetId ?? '';
  String unit = existing?.unit ?? 'cups';

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: Text(existing == null ? 'Add Food Supply' : 'Edit Food Supply'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: state.pets.any((p) => p.id == petId) ? petId : '',
                decoration: const InputDecoration(labelText: 'For Pet'),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Shared across pets')),
                  ...state.pets.map((p) => DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.species.emoji} ${p.name}'),
                      )),
                ],
                onChanged: (v) => setLocal(() => petId = v ?? ''),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Food / Treat Name *',
                  hintText: 'e.g., Chicken & Rice Kibble Bag',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: remCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Remaining *'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: totCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Full Size *'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: FeedingLog.commonUnits.contains(unit) ? unit : 'cups',
                      decoration: const InputDecoration(labelText: 'Unit'),
                      items: FeedingLog.commonUnits
                          .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setLocal(() => unit = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: lowCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Low Alert At'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes (opt.)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final rem = double.tryParse(remCtrl.text.trim()) ?? 0;
              final tot = double.tryParse(totCtrl.text.trim()) ?? rem;
              final low = double.tryParse(lowCtrl.text.trim()) ?? 4;
              if (name.isEmpty || tot <= 0) return;
              await state.saveFoodSupply(FoodSupply(
                id: existing?.id ?? '',
                petId: petId,
                name: name,
                remainingAmount: rem.clamp(0.0, 999999.0),
                totalAmount: tot,
                unit: unit,
                lowThreshold: low,
                lastRefilledAt: existing?.lastRefilledAt ?? DateTime.now(),
                notes: notesCtrl.text.trim(),
                createdAt: existing?.createdAt ?? DateTime.now(),
              ));
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  nameCtrl.dispose();
  remCtrl.dispose();
  totCtrl.dispose();
  lowCtrl.dispose();
  notesCtrl.dispose();
}

class FoodWaterScreen extends StatefulWidget {
  final int initialTab;

  const FoodWaterScreen({super.key, this.initialTab = 0});

  @override
  State<FoodWaterScreen> createState() => _FoodWaterScreenState();
}

class _FoodWaterScreenState extends State<FoodWaterScreen> {
  String? _petFilterId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;

    final feedings = _petFilterId == null
        ? state.feedingLogs
        : state.feedingLogsForPet(_petFilterId!);
    final waters = _petFilterId == null
        ? state.waterLogs
        : state.waterLogsForPet(_petFilterId!);
    final supplies = _petFilterId == null
        ? state.foodSupplies
        : state.foodSuppliesForPet(_petFilterId!);

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Food & Water'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Feedings', icon: Icon(Icons.restaurant_rounded, size: 18)),
              Tab(text: 'Water', icon: Icon(Icons.water_drop_rounded, size: 18)),
              Tab(text: 'Supplies', icon: Icon(Icons.inventory_2_outlined, size: 18)),
            ],
          ),
        ),
        body: Column(
          children: [
            if (state.pets.length > 1)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('All Pets'),
                      selected: _petFilterId == null,
                      onSelected: (_) => setState(() => _petFilterId = null),
                    ),
                    const SizedBox(width: 8),
                    ...state.pets.map((p) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text('${p.species.emoji} ${p.name}'),
                            selected: _petFilterId == p.id,
                            onSelected: (_) => setState(() => _petFilterId = p.id),
                          ),
                        )),
                  ],
                ),
              ),
            Expanded(
              child: TabBarView(
                children: [
                  // ---- FEEDINGS ----
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => showLogFeedingDialog(
                                context,
                                initialPetId: _petFilterId,
                              ),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Log Feeding'),
                            ),
                          ),
                          if (state.pets.isNotEmpty &&
                              state.lastFeedingForPet(
                                    _petFilterId ?? state.pets.first.id,
                                  ) !=
                                  null) ...[
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final targetPet = _petFilterId ?? state.pets.first.id;
                                await state.repeatLastMeal(targetPet);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Repeated last meal!')),
                                  );
                                }
                              },
                              icon: const Icon(Icons.replay_rounded, size: 18),
                              label: const Text('Repeat'),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (feedings.isEmpty)
                        EmptyStateCard(
                          icon: Icons.restaurant_rounded,
                          title: 'No meals logged yet',
                          message:
                              'Track exact amounts fed (cups, oz, g, cans, pellets) and link pantry bags to auto-track refills.',
                          actionLabel: 'Log First Meal',
                          onAction: () => showLogFeedingDialog(
                            context,
                            initialPetId: _petFilterId,
                          ),
                        )
                      else
                        ...feedings.map((f) {
                          final pet = state.petById(f.petId);
                          final tone = f.appetite == AppetiteStatus.refused
                              ? BadgeTone.danger
                              : (f.appetite == AppetiteStatus.ateSome
                                  ? BadgeTone.warning
                                  : BadgeTone.success);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                leading: pet != null
                                    ? PetAvatar(pet: pet, size: 42)
                                    : Icon(Icons.restaurant_rounded, color: cs.primary),
                                title: Text(
                                  '${f.foodName} • ${f.amountLabel}',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                subtitle: Text(
                                  '${pet?.name ?? 'Pet'} • ${f.mealType.label} • '
                                  '${DateFormat('MMM d, h:mm a').format(f.fedAt)}'
                                  '${f.notes.isNotEmpty ? '\n${f.notes}' : ''}',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    StatusBadge(label: f.appetite.label, tone: tone),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded, size: 19),
                                      onPressed: () => state.deleteFeedingLog(f.id),
                                    ),
                                  ],
                                ),
                                onTap: () => showLogFeedingDialog(
                                  context,
                                  existing: f,
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),

                  // ---- WATER ----
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                    children: [
                      FilledButton.icon(
                        onPressed: () => showLogWaterDialog(
                          context,
                          initialPetId: _petFilterId,
                        ),
                        icon: const Icon(Icons.water_drop_rounded),
                        label: const Text('Log Water Refill'),
                      ),
                      const SizedBox(height: 12),
                      if (waters.isEmpty)
                        EmptyStateCard(
                          icon: Icons.water_drop_outlined,
                          title: 'No water refills logged yet',
                          message:
                              'Log bowl refills, fresh bowl washes, filter changes, or reptile misting.',
                          actionLabel: 'Log Water Refill',
                          onAction: () => showLogWaterDialog(
                            context,
                            initialPetId: _petFilterId,
                          ),
                        )
                      else
                        ...waters.map((w) {
                          final pet = state.petById(w.petId);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: AppColors.skySoft,
                                  child: Icon(Icons.water_drop_rounded, color: AppColors.skyInfo),
                                ),
                                title: Text(
                                  '${w.action}${w.amountLabel.isNotEmpty ? ' • ${w.amountLabel}' : ''}',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                subtitle: Text(
                                  '${pet?.name ?? 'Pet'} • '
                                  '${DateFormat('MMM d, h:mm a').format(w.loggedAt)}'
                                  '${w.bowlCleaned ? ' • Bowl washed' : ''}'
                                  '${w.notes.isNotEmpty ? '\n${w.notes}' : ''}',
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, size: 19),
                                  onPressed: () => state.deleteWaterLog(w.id),
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),

                  // ---- PANTRY SUPPLIES ----
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                    children: [
                      FilledButton.icon(
                        onPressed: () => showFoodSupplyDialog(
                          context,
                          initialPetId: _petFilterId,
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add Food / Treat Supply'),
                      ),
                      const SizedBox(height: 12),
                      if (supplies.isEmpty)
                        EmptyStateCard(
                          icon: Icons.inventory_2_outlined,
                          title: 'No food supplies tracked yet',
                          message:
                              'Add kibble bags, cans, or treats to see low-stock alerts and auto-deduct when you log a meal.',
                          actionLabel: 'Add Supply',
                          onAction: () => showFoodSupplyDialog(
                            context,
                            initialPetId: _petFilterId,
                          ),
                        )
                      else
                        ...supplies.map((s) {
                          final pet = s.petId.isEmpty ? null : state.petById(s.petId);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () => showFoodSupplyDialog(context, existing: s),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  s.name,
                                                  style: const TextStyle(
                                                    fontSize: 15.5,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                                Text(
                                                  '${pet != null ? pet.name : 'Shared'} • ${s.remainingLabel}',
                                                  style: TextStyle(
                                                    color: cs.onSurfaceVariant,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          StatusBadge(
                                            label: s.isLow ? 'Low Stock' : 'Stocked',
                                            tone: s.isLow
                                                ? BadgeTone.warning
                                                : BadgeTone.success,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(99),
                                        child: LinearProgressIndicator(
                                          value: s.stockRatio,
                                          minHeight: 7,
                                          backgroundColor: cs.surfaceContainerHighest
                                              .withValues(alpha: 0.6),
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            s.isLow ? AppColors.amberWarn : cs.primary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          TextButton.icon(
                                            onPressed: () async {
                                              await state.restockFoodSupply(s);
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text('Restocked ${s.name}!')),
                                                );
                                              }
                                            },
                                            icon: const Icon(Icons.refresh_rounded, size: 17),
                                            label: const Text('Refill to Full'),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline_rounded, size: 19),
                                            onPressed: () => state.deleteFoodSupply(s.id),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
