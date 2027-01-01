import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../models/pet.dart';
import '../models/symptom_log.dart';
import '../models/vaccination.dart';
import '../models/weight_log.dart';
import '../services/pdf_summary_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/adherence_heatmap.dart';
import '../widgets/emergency_card_sheet.dart';
import '../widgets/handoff_sheet.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';
import '../widgets/weight_trend_chart.dart';
import 'activity_timeline_screen.dart';
import 'document_vault_screen.dart';
import 'food_water_screen.dart';
import 'med_form_screen.dart';
import 'pet_form_screen.dart';
import 'visit_form_screen.dart';
import 'visit_prep_screen.dart';

class PetDetailScreen extends StatelessWidget {
  final String petId;

  const PetDetailScreen({super.key, required this.petId});

  Future<void> _showAddWeightDialog(BuildContext context, Pet pet) async {
    final state = context.read<AppState>();
    final ctrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime recordedAt = DateTime.now();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Log ${pet.name}\'s Weight'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Weight (${state.weightUnitLabel}) *',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Note (opt.)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final kg = state.weightInputToKg(ctrl.text);
              if (kg == null) return;
              await state.saveWeightLog(WeightLog(
                id: '',
                petId: pet.id,
                weightKg: kg,
                recordedAt: recordedAt,
                note: noteCtrl.text.trim(),
              ));
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _showAddVaccineDialog(BuildContext context, Pet pet) async {
    final state = context.read<AppState>();
    final nameCtrl = TextEditingController();
    final clinicCtrl = TextEditingController(text: pet.vetClinicName);
    final lotCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    DateTime dateGiven = DateTime.now();
    DateTime? nextDue = DateTime.now().add(const Duration(days: 365));

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Add Vaccination — ${pet.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Vaccine Name *',
                    hintText: 'e.g., Rabies, DHPP, FVRCP',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final p = await showDatePicker(
                            context: ctx,
                            initialDate: dateGiven,
                            firstDate: DateTime(2005),
                            lastDate: DateTime.now(),
                          );
                          if (p != null) setLocal(() => dateGiven = p);
                        },
                        child: Text('Given: ${DateFormat('MMM d, y').format(dateGiven)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final p = await showDatePicker(
                            context: ctx,
                            initialDate: nextDue ?? DateTime.now().add(const Duration(days: 365)),
                            firstDate: DateTime(2010),
                            lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
                          );
                          if (p != null) setLocal(() => nextDue = p);
                        },
                        child: Text(
                          nextDue == null
                              ? 'Next Due: None'
                              : 'Due: ${DateFormat('MMM d, y').format(nextDue!)}',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: clinicCtrl,
                  decoration: const InputDecoration(labelText: 'Clinic (opt.)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: lotCtrl,
                  decoration: const InputDecoration(labelText: 'Lot / Tag # (opt.)'),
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
                if (nameCtrl.text.trim().isEmpty) return;
                await state.saveVaccination(Vaccination(
                  id: '',
                  petId: pet.id,
                  name: nameCtrl.text.trim(),
                  dateGiven: dateGiven,
                  nextDueDate: nextDue,
                  clinicName: clinicCtrl.text.trim(),
                  lotNumber: lotCtrl.text.trim(),
                  notes: notesCtrl.text.trim(),
                  createdAt: DateTime.now(),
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
    clinicCtrl.dispose();
    lotCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _showAddSymptomDialog(BuildContext context, Pet pet) async {
    final state = context.read<AppState>();
    final notesCtrl = TextEditingController();
    final selectedTags = <String>{};
    double severity = 2;
    String photoPath = '';

    Future<String> persistPickedFile(XFile? picked) async {
      if (picked == null) return '';
      final docs = await getApplicationDocumentsDirectory();
      final photosDir = Directory(p.join(docs.path, 'symptom_photos'));
      if (!await photosDir.exists()) {
        await photosDir.create(recursive: true);
      }
      final dest = p.join(
        photosDir.path,
        'symptom_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}',
      );
      await File(picked.path).copy(dest);
      PetAvatar.invalidatePath(dest);
      return dest;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Log Symptom — ${pet.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: SymptomLog.presetTags.map((tag) {
                    final active = selectedTags.contains(tag);
                    return FilterChip(
                      label: Text(tag, style: const TextStyle(fontSize: 12)),
                      selected: active,
                      onSelected: (val) => setLocal(() {
                        if (val) {
                          selectedTags.add(tag);
                        } else {
                          selectedTags.remove(tag);
                        }
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Text(
                  'Severity: ${severity.round()}/5',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Slider(
                  min: 1,
                  max: 5,
                  divisions: 4,
                  value: severity,
                  onChanged: (v) => setLocal(() => severity = v),
                ),
                TextField(
                  controller: notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'What did you notice?',
                    hintText: 'Time started, triggers, duration...',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          try {
                            final picker = ImagePicker();
                            final x = await picker.pickImage(
                              source: ImageSource.gallery,
                              imageQuality: 80,
                            );
                            final saved = await persistPickedFile(x);
                            if (saved.isNotEmpty) {
                              setLocal(() => photoPath = saved);
                            }
                          } catch (_) {}
                        },
                        icon: const Icon(Icons.photo_library_outlined, size: 17),
                        label: const Text('Gallery'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          try {
                            final picker = ImagePicker();
                            final x = await picker.pickImage(
                              source: ImageSource.camera,
                              imageQuality: 80,
                            );
                            final saved = await persistPickedFile(x);
                            if (saved.isNotEmpty) {
                              setLocal(() => photoPath = saved);
                            }
                          } catch (_) {}
                        },
                        icon: const Icon(Icons.camera_alt_outlined, size: 17),
                        label: const Text('Camera'),
                      ),
                    ),
                  ],
                ),
                if (PetAvatar.fileExistsCached(photoPath)) ...[
                  const SizedBox(height: 8),
                  Builder(
                    builder: (previewCtx) {
                      final dpr = MediaQuery.devicePixelRatioOf(previewCtx);
                      final cacheW = (280 * dpr).round().clamp(280, 960);
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(photoPath),
                          height: 110,
                          width: double.infinity,
                          cacheWidth: cacheW,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      );
                    },
                  ),
                ],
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
                if (selectedTags.isEmpty && notesCtrl.text.trim().isEmpty) return;
                await state.saveSymptomLog(SymptomLog(
                  id: '',
                  petId: pet.id,
                  tags: selectedTags.isEmpty ? ['Observation'] : selectedTags.toList(),
                  severity: severity.round(),
                  notes: notesCtrl.text.trim(),
                  photoPath: photoPath,
                  recordedAt: DateTime.now(),
                ));
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    notesCtrl.dispose();
  }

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
    final upcomingVisits = visits.where((v) => v.isUpcoming).toList();
    final logs = state.doseLogsForPet(pet.id).take(12).toList();
    final vaccines = state.vaccinationsForPet(pet.id);
    final weightLogs = state.weightLogsForPet(pet.id);
    final symptoms = state.symptomLogsForPet(pet.id);
    final dosageAlerts = state.dosageAlertsForPet(pet);
    final feedings = state.feedingLogsForPet(pet.id);
    final waters = state.waterLogsForPet(pet.id);
    final supplies = state.foodSuppliesForPet(pet.id);
    final feedingGoal = state.feedingGoalForPet(pet.id);
    final careLogs = state.careLogsForPet(pet.id);

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(pet.name),
          actions: [
            IconButton(
              tooltip: 'Export PDF Summary',
              icon: const Icon(Icons.picture_as_pdf_outlined),
              onPressed: () async {
                try {
                  await PdfSummaryService.shareOrPrintPetSummary(
                    pet: pet,
                    ownerName: state.ownerName,
                    formatWeight: state.formatWeight,
                    medications: meds,
                    doseLogs: state.doseLogsForPet(pet.id),
                    vaccinations: vaccines,
                    weightLogs: weightLogs,
                    symptoms: symptoms,
                    visits: visits,
                    dosageAlerts: dosageAlerts.map((a) => a.message).toList(),
                    feedings: feedings,
                    waters: waters,
                    foodSupplies: supplies,
                    feedingGoal: feedingGoal,
                    careLogs: careLogs,
                  );
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('PDF export failed: $e')),
                    );
                  }
                }
              },
            ),
            IconButton(
              tooltip: 'Pet Sitter Handoff',
              icon: const Icon(Icons.share_outlined),
              onPressed: () {
                final lastMeal = state.lastFeedingForPet(pet.id);
                final lowSup = supplies.where((s) => s.isLow).toList();
                final goalParts = <String>[
                  if (feedingGoal.hasFoodGoal)
                    '${feedingGoal.dailyFoodAmount} ${feedingGoal.dailyFoodUnit}/day',
                  if (feedingGoal.hasWaterGoal)
                    '${feedingGoal.dailyWaterRefills} water refills/day',
                  if (feedingGoal.mealReminderTimes.isNotEmpty)
                    'at ${feedingGoal.mealReminderTimes.join(', ')}',
                ];
                final lastCare = careLogs.isNotEmpty ? careLogs.first : null;
                showHandoffSheet(
                  context,
                  pet: pet,
                  medications: meds,
                  upcomingVisits: upcomingVisits,
                  ownerName: state.ownerName,
                  formattedWeight: state.formatWeight(state.currentWeightKgForPet(pet)),
                  feedingSummary: lastMeal != null
                      ? '${lastMeal.foodName} — ${lastMeal.amountLabel} (${lastMeal.mealType.label})'
                      : '',
                  feedingGoalLine: goalParts.join(' • '),
                  pantryAlertLine: lowSup.isNotEmpty
                      ? 'Low on ${lowSup.map((s) => s.name).join(', ')}'
                      : '',
                  careNotesLine: lastCare != null
                      ? 'Last: ${lastCare.category.label} — ${lastCare.summary}'
                      : '',
                );
              },
            ),
            IconButton(
              tooltip: 'Edit Pet',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PetFormScreen(existing: pet)),
              ),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Health'),
              Tab(text: 'Food'),
              Tab(text: 'Diary'),
              Tab(text: 'Visits'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // ---- TAB 1: OVERVIEW ----
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            PetAvatar(pet: pet, size: 60),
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
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      StatusBadge(label: pet.ageLabel),
                                      if (state.currentWeightKgForPet(pet) != null)
                                        StatusBadge(
                                          label: state.formatWeight(
                                            state.currentWeightKgForPet(pet),
                                          ),
                                          tone: BadgeTone.info,
                                        ),
                                      if (pet.notificationsMuted)
                                        const StatusBadge(
                                          icon: Icons.notifications_off_outlined,
                                          label: 'Muted',
                                          tone: BadgeTone.neutral,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: pet.notificationsMuted
                                  ? 'Unmute reminders'
                                  : 'Mute reminders',
                              icon: Icon(
                                pet.notificationsMuted
                                    ? Icons.notifications_off_rounded
                                    : Icons.notifications_active_outlined,
                                color: pet.notificationsMuted
                                    ? cs.onSurfaceVariant
                                    : cs.primary,
                              ),
                              onPressed: () =>
                                  state.togglePetNotificationsMuted(pet),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.coralAlert,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () => showEmergencyCardSheet(
                                  context,
                                  pet: pet,
                                  activeMedications: activeMeds,
                                ),
                                icon: const Icon(Icons.medical_services_rounded, size: 17),
                                label: const Text('Emergency'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => showHandoffSheet(
                                  context,
                                  pet: pet,
                                  medications: meds,
                                  upcomingVisits: upcomingVisits,
                                  ownerName: state.ownerName,
                                  formattedWeight: state.formatWeight(
                                    state.currentWeightKgForPet(pet),
                                  ),
                                ),
                                icon: const Icon(Icons.badge_outlined, size: 17),
                                label: const Text('Sitter Card'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        DocumentVaultScreen(petId: pet.id),
                                  ),
                                ),
                                icon: const Icon(Icons.folder_outlined, size: 17),
                                label: Text(
                                  'Vault (${state.documentsForPet(pet.id).length})',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ActivityTimelineScreen(petId: pet.id),
                                  ),
                                ),
                                icon: const Icon(Icons.timeline_rounded, size: 17),
                                label: const Text('Timeline'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (dosageAlerts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Builder(
                    builder: (ctx) {
                      final isDark = Theme.of(ctx).brightness == Brightness.dark;
                      final titleColor =
                          isDark ? const Color(0xFFF6BE7D) : const Color(0xFF8C4C0E);
                      final bodyColor =
                          isDark ? const Color(0xFFF4D1A6) : const Color(0xFF7D4510);
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF3E2D16) : AppColors.amberSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.amberWarn.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.scale_rounded,
                                  color: AppColors.amberWarn,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Weight-Change Dosage Alert',
                                  style: TextStyle(
                                    color: titleColor,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ...dosageAlerts.map((a) => Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text(
                                    '• ${a.message}',
                                    style: TextStyle(
                                      color: bodyColor,
                                      fontSize: 13,
                                    ),
                                  ),
                                )),
                          ],
                        ),
                      );
                    },
                  ),
                ],
                if (pet.hasSafetyFlags) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Wrap(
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
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                AdherenceHeatmap(
                  countsByDay: state.doseCountsByDay(days: 28, petId: pet.id),
                  title: '${pet.name}\'s 28-Day Dose Activity',
                ),
                const SizedBox(height: 16),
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
                      padding: const EdgeInsets.all(14),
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
                if (logs.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Recent Dose History',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        for (int i = 0; i < logs.length; i++) ...[
                          ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.mintSuccess,
                              size: 19,
                            ),
                            title: Text(
                              state.medicationById(logs[i].medicationId)?.name ??
                                  'Medication',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              'Slot ${logs[i].scheduledSlot} • ${DateFormat('MMM d, h:mm a').format(logs[i].givenAt)}',
                            ),
                          ),
                          if (i < logs.length - 1) const Divider(),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),

            // ---- TAB 2: HEALTH (WEIGHT CHART + VACCINES) ----
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Row(
                  children: [
                    Text(
                      'Weight Trend',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _showAddWeightDialog(context, pet),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Log Weight'),
                    ),
                  ],
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: WeightTrendChart(
                      logs: weightLogs,
                      usePounds: state.usePounds,
                    ),
                  ),
                ),
                if (weightLogs.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        for (final w in weightLogs.reversed.take(6))
                          ListTile(
                            dense: true,
                            leading: Icon(Icons.monitor_weight_outlined, color: cs.primary, size: 20),
                            title: Text(
                              state.formatWeight(w.weightKg),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${DateFormat('MMM d, y').format(w.recordedAt)}'
                              '${w.note.isNotEmpty ? ' • ${w.note}' : ''}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, size: 18),
                              onPressed: () => state.deleteWeightLog(w.id),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Text(
                      'Vaccinations (${vaccines.length})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _showAddVaccineDialog(context, pet),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Vaccine'),
                    ),
                  ],
                ),
                if (vaccines.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No vaccinations logged yet for ${pet.name}.',
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  ...vaccines.map((v) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: Icon(Icons.vaccines_outlined, color: cs.primary),
                            title: Text(
                              v.name,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              'Given ${DateFormat('MMM d, y').format(v.dateGiven)}'
                              '${v.nextDueDate != null ? '\nNext due ${DateFormat('MMM d, y').format(v.nextDueDate!)}' : ''}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusBadge(
                                  label: v.dueStatusLabel,
                                  tone: v.isOverdue
                                      ? BadgeTone.danger
                                      : v.isDueSoon
                                          ? BadgeTone.warning
                                          : BadgeTone.success,
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                                  onPressed: () => state.deleteVaccination(v.id),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )),
              ],
            ),

            // ---- TAB 3: FOOD & WATER ----
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => showLogFeedingDialog(
                          context,
                          initialPetId: pet.id,
                        ),
                        icon: const Icon(Icons.restaurant_rounded, size: 17),
                        label: const Text('Log Meal'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showLogWaterDialog(
                          context,
                          initialPetId: pet.id,
                        ),
                        icon: const Icon(Icons.water_drop_rounded, size: 17),
                        label: const Text('Log Water'),
                      ),
                    ),
                  ],
                ),
                if (state.lastFeedingForPet(pet.id) != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await state.repeatLastMeal(pet.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Repeated last meal for ${pet.name}!')),
                        );
                      }
                    },
                    icon: const Icon(Icons.replay_rounded, size: 17),
                    label: Text(
                      'Repeat: ${state.lastFeedingForPet(pet.id)!.foodName} '
                      '(${state.lastFeedingForPet(pet.id)!.amountLabel})',
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      'Pantry Supplies (${supplies.length})',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => showFoodSupplyDialog(
                        context,
                        initialPetId: pet.id,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('Add'),
                    ),
                  ],
                ),
                if (supplies.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'No food bags or cans tracked yet.',
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  ...supplies.map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: Icon(
                              Icons.inventory_2_outlined,
                              color: s.isLow ? AppColors.amberWarn : cs.primary,
                            ),
                            title: Text(
                              s.name,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(s.remainingLabel),
                            trailing: StatusBadge(
                              label: s.isLow ? 'Low' : 'Stocked',
                              tone: s.isLow ? BadgeTone.warning : BadgeTone.success,
                            ),
                            onTap: () => showFoodSupplyDialog(context, existing: s),
                          ),
                        ),
                      )),
                const SizedBox(height: 16),
                Text(
                  'Recent Feedings (${feedings.length})',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                if (feedings.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'No meals logged yet for ${pet.name}.',
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  ...feedings.take(15).map((f) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            dense: true,
                            leading: Icon(Icons.restaurant_rounded, color: cs.primary, size: 20),
                            title: Text(
                              '${f.foodName} • ${f.amountLabel}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${f.mealType.label} • ${DateFormat('MMM d, h:mm a').format(f.fedAt)}',
                            ),
                            trailing: StatusBadge(
                              label: f.appetite.label,
                              tone: f.appetite.name == 'refused'
                                  ? BadgeTone.danger
                                  : BadgeTone.success,
                            ),
                          ),
                        ),
                      )),
                const SizedBox(height: 16),
                Text(
                  'Recent Water Refills (${waters.length})',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                if (waters.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'No water refills logged yet for ${pet.name}.',
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  ...waters.take(15).map((w) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.water_drop_rounded,
                              color: AppColors.skyInfo,
                              size: 20,
                            ),
                            title: Text(
                              '${w.action}${w.amountLabel.isNotEmpty ? ' • ${w.amountLabel}' : ''}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${DateFormat('MMM d, h:mm a').format(w.loggedAt)}'
                              '${w.bowlCleaned ? ' • Bowl washed' : ''}',
                            ),
                          ),
                        ),
                      )),
              ],
            ),

            // ---- TAB 4: SYMPTOM DIARY ----
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                FilledButton.icon(
                  onPressed: () => _showAddSymptomDialog(context, pet),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Log Symptom or Behavior Note'),
                ),
                const SizedBox(height: 12),
                if (symptoms.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        'Track appetite changes, coughing, shedding, lethargy, or photos to share with your vet.',
                        style: TextStyle(color: cs.onSurfaceVariant, height: 1.4),
                      ),
                    ),
                  )
                else
                  ...symptoms.map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          ...s.tags.map((t) => StatusBadge(
                                                label: t,
                                                tone: BadgeTone.info,
                                              )),
                                          StatusBadge(
                                            label: 'Severity ${s.severity}/5',
                                            tone: s.severity >= 4
                                                ? BadgeTone.danger
                                                : s.severity == 3
                                                    ? BadgeTone.warning
                                                    : BadgeTone.neutral,
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded, size: 19),
                                      onPressed: () => state.deleteSymptomLog(s.id),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  DateFormat('EEE, MMM d, y • h:mm a').format(s.recordedAt),
                                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                                ),
                                if (s.notes.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(s.notes, style: const TextStyle(height: 1.35)),
                                ],
                                if (PetAvatar.fileExistsCached(s.photoPath)) ...[
                                  const SizedBox(height: 10),
                                  Builder(
                                    builder: (thumbCtx) {
                                      final dpr = MediaQuery.devicePixelRatioOf(thumbCtx);
                                      final cardW = (MediaQuery.sizeOf(thumbCtx).width - 60)
                                          .clamp(160.0, 1200.0);
                                      final cacheW = (cardW * dpr).round().clamp(160, 1080);
                                      return ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.file(
                                          File(s.photoPath),
                                          height: 160,
                                          width: double.infinity,
                                          cacheWidth: cacheW,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      )),
              ],
            ),

            // ---- TAB 4: VET VISITS + PREP CHECKLIST ----
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => VisitFormScreen(initialPetId: pet.id),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add Vet Visit'),
                ),
                const SizedBox(height: 12),
                if (visits.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        'No vet visits logged yet for ${pet.name}.',
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  ...visits.map((v) {
                    final prepCount = state.prepItemsForVisit(v.id).length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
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
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => VisitPrepScreen(visitId: v.id),
                                    ),
                                  ),
                                  icon: const Icon(Icons.fact_check_outlined, size: 17),
                                  label: Text(
                                    prepCount > 0
                                        ? 'Prep Checklist ($prepCount)'
                                        : 'Open Prep Checklist',
                                  ),
                                ),
                              ),
                            ],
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
    );
  }
}
