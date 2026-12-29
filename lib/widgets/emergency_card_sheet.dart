import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/medication.dart';
import '../models/pet.dart';
import '../theme/app_theme.dart';
import 'pet_avatar.dart';

Future<void> showEmergencyCardSheet(
  BuildContext context, {
  required Pet pet,
  required List<Medication> activeMedications,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _EmergencyCardSheet(
      pet: pet,
      activeMedications: activeMedications,
    ),
  );
}

class _EmergencyCardSheet extends StatelessWidget {
  final Pet pet;
  final List<Medication> activeMedications;

  const _EmergencyCardSheet({
    required this.pet,
    required this.activeMedications,
  });

  Future<void> _callNumber(BuildContext context, String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: cleaned);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open dialer for $phone')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final alertBg = isDark ? const Color(0xFF3E1F1F) : AppColors.coralSoft;
    final alertFg = isDark ? const Color(0xFFF6A6A6) : const Color(0xFF9C2929);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.92,
      minChildSize: 0.45,
      builder: (_, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: alertBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: alertFg.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Icon(Icons.medical_services_rounded, color: alertFg, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EMERGENCY VET CARD',
                        style: TextStyle(
                          color: alertFg,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${pet.name} • ${pet.species.label}'
                        '${pet.breed.isNotEmpty ? ' (${pet.breed})' : ''}',
                        style: TextStyle(
                          color: alertFg,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                PetAvatar(pet: pet, size: 46),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InfoRow(
                    icon: Icons.badge_outlined,
                    label: 'Microchip ID',
                    value: pet.microchipId.isEmpty ? 'Not recorded' : pet.microchipId,
                  ),
                  const Divider(height: 20),
                  _InfoRow(
                    icon: Icons.monitor_weight_outlined,
                    label: 'Weight',
                    value: pet.weightKg != null
                        ? '${pet.weightKg!.toStringAsFixed(pet.weightKg! < 1 ? 3 : 1)} kg '
                            '(${(pet.weightKg! * 2.20462).toStringAsFixed(1)} lb)'
                        : 'Not recorded',
                  ),
                  const Divider(height: 20),
                  _InfoRow(
                    icon: Icons.cake_outlined,
                    label: 'Age',
                    value: pet.ageLabel,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (pet.hasSafetyFlags)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: alertBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: alertFg, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Allergies & Safety Warnings',
                        style: TextStyle(
                          color: alertFg,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ],
                  ),
                  if (pet.allergies.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'ALLERGIES',
                      style: TextStyle(
                        color: alertFg.withValues(alpha: 0.8),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: pet.allergies
                          .map((a) => Chip(
                                label: Text(a),
                                visualDensity: VisualDensity.compact,
                                side: BorderSide(color: alertFg.withValues(alpha: 0.4)),
                              ))
                          .toList(),
                    ),
                  ],
                  if (pet.doNotGive.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'DO NOT GIVE',
                      style: TextStyle(
                        color: alertFg.withValues(alpha: 0.8),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: pet.doNotGive
                          .map((d) => Chip(
                                avatar: Icon(Icons.block_rounded, size: 15, color: alertFg),
                                label: Text(d),
                                visualDensity: VisualDensity.compact,
                                side: BorderSide(color: alertFg.withValues(alpha: 0.4)),
                              ))
                          .toList(),
                    ),
                  ],
                ],
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_outline_rounded, color: cs.primary),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text('No allergies or "Do Not Give" alerts recorded.'),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Active Medications (${activeMedications.length})',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  const SizedBox(height: 8),
                  if (activeMedications.isEmpty)
                    Text(
                      'No active medications.',
                      style: TextStyle(color: cs.onSurfaceVariant),
                    )
                  else
                    ...activeMedications.map(
                      (m) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Icon(Icons.medication_outlined, size: 18, color: cs.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${m.name} — ${m.dosage} (${m.frequency})',
                                style: const TextStyle(fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (pet.emergencyVetPhone.isNotEmpty)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.coralAlert,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: () => _callNumber(context, pet.emergencyVetPhone),
              icon: const Icon(Icons.phone_rounded),
              label: Text(
                'Call ER: ${pet.emergencyVetName.isNotEmpty ? pet.emergencyVetName : pet.emergencyVetPhone}',
              ),
            ),
          if (pet.vetPhone.isNotEmpty) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => _callNumber(context, pet.vetPhone),
              icon: const Icon(Icons.local_hospital_outlined),
              label: Text(
                'Call Primary Vet: ${pet.vetClinicName.isNotEmpty ? pet.vetClinicName : pet.vetPhone}',
              ),
            ),
          ],
          if (pet.emergencyVetPhone.isEmpty && pet.vetPhone.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Tip: Edit ${pet.name}\'s profile to add vet & emergency phone numbers for one-tap calling.',
                textAlign: TextAlign.center,
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 20, color: cs.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
