import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/pet.dart';
import '../models/routine_bundle.dart';
import '../models/vet_contact.dart';
import '../services/handoff_service.dart';
import '../services/pdf_summary_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';
import 'vet_contacts_screen.dart';

/// Focused caregiver / pet-sitter view. Intentionally omits expenses,
/// budgets, and document vault receipts.
class SitterModeScreen extends StatefulWidget {
  final String? petId;

  const SitterModeScreen({super.key, this.petId});

  @override
  State<SitterModeScreen> createState() => _SitterModeScreenState();
}

class _SitterModeScreenState extends State<SitterModeScreen> {
  String? _selectedPetId;

  @override
  void initState() {
    super.initState();
    _selectedPetId = widget.petId;
  }

  Future<void> _callNumber(BuildContext context, String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return;
    final uri = Uri.parse('tel:$cleaned');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open dialer for $phone')),
      );
    }
  }

  Future<void> _runBundle(
    BuildContext context,
    AppState state,
    RoutineBundle bundle,
    Pet pet,
  ) async {
    final count = await state.runRoutineBundle(bundle);
    if (!context.mounted) return;
    final msg = count == 0
        ? 'No pending items left to log for ${pet.name}.'
        : 'Logged $count ${count == 1 ? 'item' : 'items'} for ${pet.name}!';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _sharePdf(
    BuildContext context,
    AppState state,
    Pet pet,
  ) async {
    try {
      await PdfSummaryService.shareOrPrintPetSummary(
        pet: pet,
        ownerName: state.ownerName,
        formatWeight: state.formatWeight,
        medications: state.medicationsForPet(pet.id),
        doseLogs: state.doseLogsForPet(pet.id),
        vaccinations: state.vaccinationsForPet(pet.id),
        weightLogs: state.weightLogsForPet(pet.id),
        symptoms: state.symptomLogsForPet(pet.id),
        visits: state.visitsForPet(pet.id),
        dosageAlerts:
            state.dosageAlertsForPet(pet).map((a) => a.message).toList(),
        feedings: state.feedingLogsForPet(pet.id),
        waters: state.waterLogsForPet(pet.id),
        foodSupplies: state.foodSuppliesForPet(pet.id),
        feedingGoal: state.feedingGoalForPet(pet.id),
        careLogs: state.careLogsForPet(pet.id),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share Care Pack PDF: $e')),
      );
    }
  }

  Future<void> _shareText(AppState state, Pet pet) async {
    final lastMeal = state.lastFeedingForPet(pet.id);
    final goal = state.feedingGoalForPet(pet.id);
    final lowSupplies =
        state.foodSuppliesForPet(pet.id).where((s) => s.isLow).toList();
    final recentCare = state.careLogsForPet(pet.id);
    final timeFmt = DateFormat('MMM d, h:mm a');

    final feedingSummary = lastMeal != null
        ? '${lastMeal.mealType.label}: ${lastMeal.foodName} (${lastMeal.amountLabel}, ${lastMeal.appetite.label}) at ${timeFmt.format(lastMeal.fedAt)}'
        : '';

    final goalParts = <String>[];
    if (goal.hasFoodGoal) {
      goalParts.add('${goal.dailyFoodAmount} ${goal.dailyFoodUnit} food');
    }
    if (goal.hasWaterGoal) {
      goalParts.add('${goal.dailyWaterRefills} water refills');
    }

    final pantryAlert = lowSupplies.isNotEmpty
        ? lowSupplies.map((s) => '${s.name} (${s.remainingLabel})').join(', ')
        : '';

    final careLine = recentCare.isNotEmpty
        ? '${recentCare.first.category.label}: ${recentCare.first.summary}'
        : '';

    final upcoming = state.upcomingVisits
        .where((v) => v.petId == pet.id)
        .toList();

    final summary = HandoffService.buildCareSummary(
      pet: pet,
      medications: state.medicationsForPet(pet.id),
      upcomingVisits: upcoming,
      ownerName: state.ownerName,
      formattedWeight: state.formatWeight(state.currentWeightKgForPet(pet)),
      feedingSummary: feedingSummary,
      feedingGoalLine: goalParts.join(' • '),
      pantryAlertLine: pantryAlert,
      careNotesLine: careLine,
    );

    await HandoffService.shareSummary(
      summary,
      '${pet.name} Care Pack — VetPocket',
    );
  }

  List<_CallTarget> _callTargetsForPet(Pet pet, List<VetContact> contacts) {
    final targets = <_CallTarget>[];
    final seenPhones = <String>{};

    void addTarget(String label, String name, String phone, bool isEmergency) {
      final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
      if (clean.isEmpty || seenPhones.contains(clean)) return;
      seenPhones.add(clean);
      targets.add(_CallTarget(
        label: label,
        name: name.trim().isNotEmpty ? name.trim() : label,
        phone: phone.trim(),
        isEmergency: isEmergency,
      ));
    }

    if (pet.emergencyVetPhone.trim().isNotEmpty) {
      addTarget(
        'Emergency Vet',
        pet.emergencyVetName,
        pet.emergencyVetPhone,
        true,
      );
    }
    if (pet.vetPhone.trim().isNotEmpty) {
      addTarget(
        'Primary Vet',
        pet.vetClinicName,
        pet.vetPhone,
        false,
      );
    }

    final prioritized = [...contacts]..sort((a, b) {
        int rank(ContactCategory c) => switch (c) {
              ContactCategory.emergency => 0,
              ContactCategory.poisonControl => 1,
              ContactCategory.primaryVet => 2,
              ContactCategory.specialist => 3,
              ContactCategory.boarding => 4,
              ContactCategory.groomer => 5,
              ContactCategory.other => 6,
            };
        return rank(a.category).compareTo(rank(b.category));
      });

    for (final c in prioritized) {
      addTarget(
        c.category.label,
        c.name,
        c.phone,
        c.category == ContactCategory.emergency ||
            c.category == ContactCategory.poisonControl,
      );
    }
    return targets;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final allPets = state.pets;
    final lockedPetId = widget.petId;

    String? effectiveFilterId = lockedPetId ?? _selectedPetId;
    if (effectiveFilterId != null &&
        !allPets.any((p) => p.id == effectiveFilterId)) {
      effectiveFilterId = lockedPetId;
    }

    final visiblePets = effectiveFilterId == null
        ? allPets
        : allPets.where((p) => p.id == effectiveFilterId).toList();

    final titlePet =
        lockedPetId != null ? state.petById(lockedPetId) : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titlePet != null ? 'Sitter Mode — ${titlePet.name}' : 'Sitter Mode',
        ),
        actions: [
          IconButton(
            tooltip: 'Vet & Care Contacts',
            icon: const Icon(Icons.contact_phone_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VetContactsScreen()),
            ),
          ),
        ],
      ),
      body: allPets.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: EmptyStateCard(
                  icon: Icons.badge_outlined,
                  title: 'No pets to share yet',
                  message:
                      'Add a pet profile first to open the focused sitter view and share a care pack.',
                ),
              ),
            )
          : visiblePets.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: EmptyStateCard(
                      icon: Icons.pets_rounded,
                      title: 'Pet not found',
                      message:
                          'This pet profile may have been removed. Return and select another pet.',
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    // Subtle banner confirming privacy-focused view
                    const _SitterFocusBanner(),
                    if (lockedPetId == null && allPets.length > 1) ...[
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: const Text('All Pets'),
                                selected: effectiveFilterId == null,
                                onSelected: (_) =>
                                    setState(() => _selectedPetId = null),
                              ),
                            ),
                            ...allPets.map(
                              (pet) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterChip(
                                  avatar: Text(pet.species.emoji),
                                  label: Text(pet.name),
                                  selected: effectiveFilterId == pet.id,
                                  onSelected: (_) =>
                                      setState(() => _selectedPetId = pet.id),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    for (int i = 0; i < visiblePets.length; i++) ...[
                      if (i > 0) ...[
                        const SizedBox(height: 20),
                        const Divider(),
                        const SizedBox(height: 20),
                      ],
                      _PetSitterSection(
                        pet: visiblePets[i],
                        state: state,
                        callTargets: _callTargetsForPet(
                          visiblePets[i],
                          state.vetContacts,
                        ),
                        onCall: (phone) => _callNumber(context, phone),
                        onRunBundle: (b) =>
                            _runBundle(context, state, b, visiblePets[i]),
                        onSharePdf: () =>
                            _sharePdf(context, state, visiblePets[i]),
                        onShareText: () => _shareText(state, visiblePets[i]),
                      ),
                    ],
                  ],
                ),
    );
  }
}

class _CallTarget {
  final String label;
  final String name;
  final String phone;
  final bool isEmergency;

  const _CallTarget({
    required this.label,
    required this.name,
    required this.phone,
    required this.isEmergency,
  });
}

class _SitterFocusBanner extends StatelessWidget {
  const _SitterFocusBanner();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1A2F2C) : AppColors.sageSoft;
    final fg = isDark ? const Color(0xFFA7E3D8) : AppColors.tealDeep;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.visibility_outlined, size: 18, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Focused Sitter View — care essentials only (expenses & vault receipts are hidden).',
              style: TextStyle(
                color: fg,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PetSitterSection extends StatelessWidget {
  final Pet pet;
  final AppState state;
  final List<_CallTarget> callTargets;
  final ValueChanged<String> onCall;
  final ValueChanged<RoutineBundle> onRunBundle;
  final VoidCallback onSharePdf;
  final VoidCallback onShareText;

  const _PetSitterSection({
    required this.pet,
    required this.state,
    required this.callTargets,
    required this.onCall,
    required this.onRunBundle,
    required this.onSharePdf,
    required this.onShareText,
  });

  String _formatNum(double v) => v % 1 == 0
      ? v.toInt().toString()
      : v
          .toStringAsFixed(2)
          .replaceFirst(RegExp(r'0+$'), '')
          .replaceFirst(RegExp(r'\.$'), '');

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeMeds =
        state.medicationsForPet(pet.id).where((m) => m.isActive).toList();
    final bundles = state.routineBundlesForPet(pet.id);
    final goal = state.feedingGoalForPet(pet.id);
    final lastMeal = state.lastFeedingForPet(pet.id);
    final lowSupplies =
        state.foodSuppliesForPet(pet.id).where((s) => s.isLow).toList();
    final dosageAlerts = state.dosageAlertsForPet(pet);
    final weightText = state.formatWeight(state.currentWeightKgForPet(pet));
    final dateTimeFmt = DateFormat('MMM d, h:mm a');

    final alertBg = isDark ? const Color(0xFF3E1F1F) : AppColors.coralSoft;
    final alertFg = isDark ? const Color(0xFFF6A6A6) : const Color(0xFF9C2929);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Pet Identity Card + Share Actions
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PetAvatar(pet: pet, size: 58),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pet.name,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${pet.species.label}${pet.breed.isNotEmpty ? ' • ${pet.breed}' : ''}',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              StatusBadge(label: pet.ageLabel),
                              StatusBadge(
                                label: weightText,
                                tone: BadgeTone.primary,
                              ),
                              if (pet.microchipId.isNotEmpty)
                                StatusBadge(
                                  label: 'Chip: ${pet.microchipId}',
                                  icon: Icons.memory_rounded,
                                  tone: BadgeTone.info,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onSharePdf,
                        icon: const Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 18,
                        ),
                        label: const Text('Share Care Pack PDF'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: onShareText,
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: const Text('Text'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Prominent Allergies / Do Not Give Card
        if (pet.hasSafetyFlags)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: alertBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: alertFg.withValues(alpha: 0.45),
                width: 1.4,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: alertFg, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'ALLERGIES & DO NOT GIVE',
                        style: TextStyle(
                          color: alertFg,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
                if (pet.allergies.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Allergies: ${pet.allergies.join(', ')}',
                    style: TextStyle(
                      color: alertFg,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
                if (pet.doNotGive.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'DO NOT GIVE: ${pet.doNotGive.join(', ')}',
                    style: TextStyle(
                      color: alertFg,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ],
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 18,
                    color: isDark
                        ? const Color(0xFF8BE0B5)
                        : AppColors.mintSuccess,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'No known allergies or "do not give" items listed.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),

        // Emergency & Vet One-Tap Calls
        const SizedBox(height: 14),
        const _SectionLabel(
          icon: Icons.phone_in_talk_outlined,
          label: 'Emergency & Vet Call Buttons',
        ),
        const SizedBox(height: 8),
        if (callTargets.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'No vet phone numbers saved yet. Add them in the pet profile or Vet Contacts.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: callTargets.map((target) {
              if (target.isEmergency) {
                return FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.coralAlert,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  onPressed: () => onCall(target.phone),
                  icon: const Icon(Icons.emergency_outlined, size: 18),
                  label: Text('${target.name} • ${target.phone}'),
                );
              }
              return OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                onPressed: () => onCall(target.phone),
                icon: const Icon(Icons.call_outlined, size: 18),
                label: Text('${target.name} • ${target.phone}'),
              );
            }).toList(),
          ),

        // One-Tap Routine Bundles for this pet
        if (bundles.isNotEmpty) ...[
          const SizedBox(height: 16),
          const _SectionLabel(
            icon: Icons.bolt_rounded,
            label: 'One-Tap Routine Bundles',
          ),
          const SizedBox(height: 8),
          ...bundles.map(
            (bundle) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bundle.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                StatusBadge(
                                  label: bundle.timeOfDay == 'morning'
                                      ? 'Morning'
                                      : (bundle.timeOfDay == 'evening'
                                          ? 'Evening'
                                          : 'Custom'),
                                  tone: bundle.timeOfDay == 'morning'
                                      ? BadgeTone.warning
                                      : (bundle.timeOfDay == 'evening'
                                          ? BadgeTone.info
                                          : BadgeTone.primary),
                                ),
                                if (bundle.medicationIds.isNotEmpty)
                                  StatusBadge(
                                    label:
                                        '${bundle.medicationIds.length} med${bundle.medicationIds.length == 1 ? '' : 's'}',
                                  ),
                                if (bundle.includeMeal)
                                  const StatusBadge(label: 'Meal'),
                                if (bundle.includeWater)
                                  const StatusBadge(label: 'Water'),
                                if (bundle.includeCare)
                                  const StatusBadge(label: 'Care'),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: () => onRunBundle(bundle),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: const Text('Run'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],

        // Active Medications & Instructions
        const SizedBox(height: 16),
        _SectionLabel(
          icon: Icons.medication_outlined,
          label: 'Active Medications (${activeMeds.length})',
        ),
        const SizedBox(height: 8),
        if (dosageAlerts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF3E2D16) : AppColors.amberSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: dosageAlerts
                    .map(
                      (a) => Text(
                        '• ${a.message}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFFF6BE7D)
                              : const Color(0xFF9C5712),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        if (activeMeds.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'No active medications scheduled.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (int i = 0; i < activeMeds.length; i++) ...[
                  if (i > 0) const Divider(),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                activeMeds[i].name,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            if (activeMeds[i].isLowRefill)
                              const StatusBadge(
                                label: 'Low refill',
                                tone: BadgeTone.warning,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${activeMeds[i].dosage} • ${activeMeds[i].frequency}'
                          '${activeMeds[i].frequency != 'As needed' && activeMeds[i].scheduleTimes.isNotEmpty ? ' @ ${activeMeds[i].scheduleTimes.join(', ')}' : ''}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (activeMeds[i].instructions.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Instructions: ${activeMeds[i].instructions}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                        if (activeMeds[i].taperNote.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Taper note: ${activeMeds[i].taperNote}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

        // Feeding Goals & Last Meal
        const SizedBox(height: 16),
        const _SectionLabel(
          icon: Icons.restaurant_outlined,
          label: 'Feeding & Hydration',
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (goal.hasFoodGoal || goal.hasWaterGoal) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (goal.hasFoodGoal)
                        StatusBadge(
                          icon: Icons.restaurant_rounded,
                          label:
                              'Goal: ${_formatNum(goal.dailyFoodAmount)} ${goal.dailyFoodUnit}/day',
                          tone: BadgeTone.primary,
                        ),
                      if (goal.hasWaterGoal)
                        StatusBadge(
                          icon: Icons.water_drop_rounded,
                          label:
                              'Water: ${goal.dailyWaterRefills} refill${goal.dailyWaterRefills == 1 ? '' : 's'}/day',
                          tone: BadgeTone.info,
                        ),
                    ],
                  ),
                  if (goal.mealReminderTimes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Usual meal times: ${goal.mealReminderTimes.join(', ')}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: 10),
                  const Divider(),
                  const SizedBox(height: 10),
                ],
                if (lastMeal != null)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.history_rounded, size: 18, color: cs.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Last Meal: ${lastMeal.mealType.label} — ${lastMeal.foodName}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${lastMeal.amountLabel} • ${lastMeal.appetite.label} • ${dateTimeFmt.format(lastMeal.fedAt)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    'No meals logged yet.',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                if (lowSupplies.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: lowSupplies
                        .map(
                          (s) => StatusBadge(
                            icon: Icons.inventory_2_outlined,
                            label: 'Low: ${s.name} (${s.remainingLabel})',
                            tone: BadgeTone.warning,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ),

        if (pet.notes.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          const _SectionLabel(
            icon: Icons.sticky_note_2_outlined,
            label: 'Care Notes',
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                pet.notes.trim(),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SectionLabel({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: cs.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
