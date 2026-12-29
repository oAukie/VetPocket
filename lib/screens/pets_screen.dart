import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/emergency_card_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';
import 'pet_detail_screen.dart';
import 'pet_form_screen.dart';

class PetsScreen extends StatelessWidget {
  const PetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Pets'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PetFormScreen()),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Pet'),
      ),
      body: state.pets.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: EmptyStateCard(
                  icon: Icons.pets_rounded,
                  title: 'No pets added yet',
                  message:
                      'Add dogs, cats, birds, reptiles, small pets, or any companion to start tracking their care.',
                  actionLabel: 'Add Your First Pet',
                  onAction: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PetFormScreen()),
                  ),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: state.pets.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final pet = state.pets[index];
                final activeMeds = state
                    .medicationsForPet(pet.id)
                    .where((m) => m.isActive)
                    .toList();
                final upcomingCount = state
                    .visitsForPet(pet.id)
                    .where((v) => v.isUpcoming)
                    .length;

                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PetDetailScreen(petId: pet.id),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              PetAvatar(pet: pet, size: 54),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pet.name,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${pet.species.label}'
                                      '${pet.breed.isNotEmpty ? ' • ${pet.breed}' : ''}',
                                      style: TextStyle(
                                        color: cs.onSurfaceVariant,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        StatusBadge(
                                          label: pet.ageLabel,
                                          tone: BadgeTone.neutral,
                                        ),
                                        if (pet.weightKg != null)
                                          StatusBadge(
                                            label:
                                                '${pet.weightKg!.toStringAsFixed(pet.weightKg! < 1 ? 3 : 1)} kg',
                                            tone: BadgeTone.info,
                                          ),
                                        StatusBadge(
                                          label:
                                              '${activeMeds.length} active med${activeMeds.length == 1 ? '' : 's'}',
                                          tone: BadgeTone.primary,
                                        ),
                                        if (upcomingCount > 0)
                                          StatusBadge(
                                            label:
                                                '$upcomingCount visit${upcomingCount == 1 ? '' : 's'}',
                                            tone: BadgeTone.success,
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Emergency Card',
                                icon: const Icon(Icons.medical_services_outlined),
                                onPressed: () => showEmergencyCardSheet(
                                  context,
                                  pet: pet,
                                  activeMedications: activeMeds,
                                ),
                              ),
                            ],
                          ),
                          if (pet.hasSafetyFlags) ...[
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: StatusBadge(
                                icon: Icons.warning_amber_rounded,
                                tone: BadgeTone.danger,
                                label:
                                    'Safety alert: ${[...pet.allergies, ...pet.doNotGive].take(2).join(', ')}'
                                    '${(pet.allergies.length + pet.doNotGive.length) > 2 ? ' +' : ''}',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
