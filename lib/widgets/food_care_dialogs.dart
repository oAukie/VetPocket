import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/species_presets.dart';
import '../models/care_log.dart';
import '../models/feeding_goal.dart';
import '../models/feeding_log.dart';
import '../state/app_state.dart';

/// Modal to configure per-pet daily food target, water refill target,
/// and meal/water reminder times (v0.2.2).
Future<void> showFeedingGoalDialog(
  BuildContext context, {
  required String petId,
}) async {
  final state = context.read<AppState>();
  final pet = state.petById(petId);
  final existing = state.feedingGoalForPet(petId);

  final foodCtrl = TextEditingController(
    text: existing.dailyFoodAmount > 0 ? existing.dailyFoodAmount.toString() : '',
  );
  final waterCtrl = TextEditingController(
    text: existing.dailyWaterRefills > 0 ? existing.dailyWaterRefills.toString() : '',
  );
  final speciesDefaultUnit =
      pet != null ? SpeciesPresets.forSpecies(pet.species).typicalFeedingUnit : 'cups';
  String unit = existing.dailyFoodAmount > 0 &&
          FeedingLog.commonUnits.contains(existing.dailyFoodUnit)
      ? existing.dailyFoodUnit
      : (FeedingLog.commonUnits.contains(speciesDefaultUnit)
          ? speciesDefaultUnit
          : 'cups');
  final times = List<String>.from(existing.mealReminderTimes);

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: Text('Daily Goals — ${pet?.name ?? 'Pet'}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: foodCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Daily Food',
                        hintText: 'e.g., 2',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      initialValue: unit,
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
              TextField(
                controller: waterCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Daily Water Refills',
                  hintText: 'e.g., 2',
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text(
                    'Meal Reminders',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: const TimeOfDay(hour: 8, minute: 0),
                      );
                      if (picked == null) return;
                      final formatted =
                          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                      if (!times.contains(formatted)) {
                        setLocal(() => times.add(formatted));
                      }
                    },
                    icon: const Icon(Icons.add_alarm_rounded, size: 17),
                    label: const Text('Add'),
                  ),
                ],
              ),
              if (times.isEmpty)
                Text(
                  'No meal reminder times set.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: times
                      .map((t) => InputChip(
                            label: Text(t),
                            onDeleted: () => setLocal(() => times.remove(t)),
                          ))
                      .toList(),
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
              final goal = FeedingGoal(
                petId: petId,
                dailyFoodAmount: double.tryParse(foodCtrl.text.trim()) ?? 0,
                dailyFoodUnit: unit,
                dailyWaterRefills: int.tryParse(waterCtrl.text.trim()) ?? 0,
                mealReminderTimes: times..sort(),
              );
              await state.saveFeedingGoal(goal);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  foodCtrl.dispose();
  waterCtrl.dispose();
}

/// Modal to quickly log potty/walk, litter box, misting, aquarium water,
/// enclosure clean, or grooming (v0.2.5).
Future<void> showLogCareDialog(
  BuildContext context, {
  String? initialPetId,
  CareLog? existing,
}) async {
  final state = context.read<AppState>();
  if (state.pets.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Add a pet first before logging care.')),
    );
    return;
  }

  String petId = existing?.petId ?? initialPetId ?? state.pets.first.id;
  if (!state.pets.any((p) => p.id == petId)) {
    petId = state.pets.first.id;
  }
  CareCategory category = existing?.category ?? CareCategory.pottyWalk;
  final summaryCtrl = TextEditingController(text: existing?.summary ?? '');
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');
  DateTime loggedAt = existing?.loggedAt ?? DateTime.now();

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: Text(
          existing == null ? 'Log Care / Maintenance' : 'Edit Care Log',
        ),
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
                  if (v != null) setLocal(() => petId = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<CareCategory>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: CareCategory.values
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setLocal(() => category = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: summaryCtrl,
                decoration: const InputDecoration(
                  labelText: 'Summary',
                  hintText: 'e.g., Normal walk, Full litter swap, 25% water change',
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final date = await showDatePicker(
                    context: ctx,
                    initialDate: loggedAt,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                  );
                  if (date == null || !ctx.mounted) return;
                  final time = await showTimePicker(
                    context: ctx,
                    initialTime: TimeOfDay.fromDateTime(loggedAt),
                  );
                  setLocal(() {
                    loggedAt = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      time?.hour ?? loggedAt.hour,
                      time?.minute ?? loggedAt.minute,
                    );
                  });
                },
                icon: const Icon(Icons.schedule_rounded, size: 17),
                label: Text(DateFormat('MMM d • h:mm a').format(loggedAt)),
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
              final summary = summaryCtrl.text.trim().isEmpty
                  ? category.label
                  : summaryCtrl.text.trim();
              await state.saveCareLog(CareLog(
                id: existing?.id ?? '',
                petId: petId,
                category: category,
                summary: summary,
                loggedAt: loggedAt,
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
  summaryCtrl.dispose();
  notesCtrl.dispose();
}
