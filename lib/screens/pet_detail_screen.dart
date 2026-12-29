import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/emergency_card_sheet.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';
import 'med_form_screen.dart';
import 'pet_form_screen.dart';
import 'visit_form_screen.dart';

class PetDetailScreen extends StatelessWidget {
  final String petId;

  const PetDetailScreen({super.key, required this.petId});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pet = state.petById(petId);
    if (pet == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Pet not found')),
      );
    }

    final cs = Theme.of(context).colorScheme;
    final meds = state.medicationsForPet(pet.id);
    final activeMeds = meds.where((m) => m.isActive).toList();
    final visits = state.visitsForPet(pet.id)
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    final logs = state.doseLogsForPet(pet.id).take(12).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(pet.name),
        actions: [
          IconButton(
            tooltip: 'Emergency Card',
            icon: const Icon(Icons.medical_services_rounded, color: AppColors.coralAlert),
            onPressed: () => showEmergencyCardSheet(
              context,
              pet: pet,
              activeMedications: activeMeds,
            ),
          ),
          IconButton(
            tooltip: 'Edit Pet',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PetFormScreen(existing: pet)),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      PetAvatar(pet: pet, size: 64),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pet.name,
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${pet.species.label}'
                              '${pet.breed.isNotEmpty ? ' • ${pet.breed}' : ''}',
                              style: TextStyle(color: cs.onSurfaceVariant),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                StatusBadge(label: pet.ageLabel),
                                if (pet.weightKg != null)
                                  StatusBadge(
                                    label:
                                        '${pet.weightKg!.toStringAsFixed(pet.weightKg! < 1 ? 3 : 1)} kg',
                                    tone: BadgeTone.info,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (pet.microchipId.isNotEmpty || pet.notes.isNotEmpty) ...[
                    const Divider(height: 22),
                    if (pet.microchipId.isNotEmpty)
                      Row(
                        children: [
                          Icon(Icons.badge_outlined, size: 18, color: cs.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Microchip: ${pet.microchipId}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    if (pet.notes.isNotEmpty) ...[
                      if (pet.microchipId.isNotEmpty) const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          pet.notes,
                          style: TextStyle(color: cs.onSurfaceVariant, height: 1.35),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.coralAlert,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(44),
                    ),
                    onPressed: () => showEmergencyCardSheet(
                      context,
                      pet: pet,
                      activeMedications: activeMeds,
                    ),
                    icon: const Icon(Icons.medical_services_rounded, size: 18),
                    label: const Text('Open Emergency Card'),
                  ),
                ],
              ),
            ),
          ),
          if (pet.hasSafetyFlags) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded,
                            color: AppColors.coralAlert, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Allergies & Safety Flags',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ...pet.allergies.map((a) => StatusBadge(
                              label: 'Allergy: $a',
                              tone: BadgeTone.danger,
                            )),
                        ...pet.doNotGive.map((d) => StatusBadge(
                              label: 'No: $d',
                              icon: Icons.block_rounded,
                              tone: BadgeTone.danger,
                            )),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                'Medications (${meds.length})',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MedFormScreen(initialPetId: pet.id),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),
          if (meds.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No medications logged for ${pet.name}.',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ),
            )
          else
            ...meds.map((m) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: Icon(Icons.medication_rounded, color: cs.primary),
                      title: Text(
                        m.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('${m.dosage} • ${m.frequency} • ${m.remainingLabel}'),
                      trailing: StatusBadge(
                        label: m.isLowRefill ? 'Low' : m.status.label,
                        tone: m.isLowRefill
                            ? BadgeTone.warning
                            : (m.isActive ? BadgeTone.success : BadgeTone.neutral),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MedFormScreen(existing: m),
                        ),
                      ),
                    ),
                  ),
                )),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                'Vet Visits (${visits.length})',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => VisitFormScreen(initialPetId: pet.id),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),
          if (visits.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No vet visits logged for ${pet.name}.',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ),
            )
          else
            ...visits.map((v) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: Icon(Icons.event_note_rounded, color: cs.primary),
                      title: Text(
                        v.reason.isEmpty ? 'Vet Visit' : v.reason,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${DateFormat('MMM d, y • h:mm a').format(v.dateTime)}'
                        '${v.clinicName.isNotEmpty ? '\n${v.clinicName}' : ''}',
                      ),
                      trailing: StatusBadge(
                        label: v.status.label,
                        tone: v.isUpcoming ? BadgeTone.info : BadgeTone.neutral,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => VisitFormScreen(existing: v),
                        ),
                      ),
                    ),
                  ),
                )),
          const SizedBox(height: 16),
          Text(
            'Recent Dose History',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          if (logs.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No doses logged yet.',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (int i = 0; i < logs.length; i++) ...[
                    ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.mintSuccess,
                        size: 20,
                      ),
                      title: Text(
                        state.medicationById(logs[i].medicationId)?.name ??
                            'Medication',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Slot ${logs[i].scheduledSlot} • Given ${DateFormat('MMM d, h:mm a').format(logs[i].givenAt)}',
                      ),
                    ),
                    if (i < logs.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
