import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/medication.dart';
import '../services/message_template_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';
import 'dose_calendar_screen.dart';
import 'med_form_screen.dart';

class MedsScreen extends StatefulWidget {
  const MedsScreen({super.key});

  @override
  State<MedsScreen> createState() => _MedsScreenState();
}

class _MedsScreenState extends State<MedsScreen> {
  MedicationStatus? _filterStatus;
  String _query = '';

  Future<void> _showTravelShiftDialog(BuildContext context) async {
    final state = context.read<AppState>();
    int deltaHours = 1;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Travel Time-Zone Shift'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Shift all active scheduled medication times forward or backward when traveling across time zones.',
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: () => setLocal(() => deltaHours = (deltaHours - 1).clamp(-12, 12)),
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      '${deltaHours >= 0 ? '+' : ''}$deltaHours hr${deltaHours.abs() == 1 ? '' : 's'}',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => setLocal(() => deltaHours = (deltaHours + 1).clamp(-12, 12)),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: deltaHours == 0
                  ? null
                  : () async {
                      final count = await state.shiftAllMedicationTimes(deltaHours);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Shifted $count active medicine${count == 1 ? '' : 's'} by ${deltaHours >= 0 ? '+' : ''}${deltaHours}h.',
                            ),
                          ),
                        );
                      }
                    },
              child: const Text('Shift Times'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final activePetId = state.activePetFilterId;
    final byPet = activePetId == null
        ? state.medications
        : state.medications.where((m) => m.petId == activePetId).toList();
    final byStatus = _filterStatus == null
        ? byPet
        : byPet.where((m) => m.status == _filterStatus).toList();
    final q = _query.trim().toLowerCase();
    final meds = q.isEmpty
        ? byStatus
        : byStatus.where((m) {
            final petName = (state.petById(m.petId)?.name ?? '').toLowerCase();
            return m.name.toLowerCase().contains(q) ||
                m.dosage.toLowerCase().contains(q) ||
                petName.contains(q);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicines'),
        actions: [
          IconButton(
            tooltip: 'Dose Calendar',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DoseCalendarScreen(petId: activePetId),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Travel Time-Zone Shift',
            icon: const Icon(Icons.flight_takeoff_rounded),
            onPressed: () => _showTravelShiftDialog(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (state.pets.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Add a pet first before adding medicine.')),
            );
            return;
          }
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const MedFormScreen()),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Med'),
      ),
      body: Column(
        children: [
          if (state.pets.length > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All Pets'),
                    selected: activePetId == null,
                    onSelected: (_) => state.setActivePetFilter(null),
                  ),
                  const SizedBox(width: 8),
                  ...state.pets.map((p) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          avatar: PetAvatar(pet: p, size: 22),
                          label: Text(p.name),
                          selected: activePetId == p.id,
                          selectedColor: p.color.withValues(alpha: 0.2),
                          onSelected: (_) => state.setActivePetFilter(
                            activePetId == p.id ? null : p.id,
                          ),
                        ),
                      )),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search medicines or pets...',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _filterStatus == null,
                  onSelected: (_) => setState(() => _filterStatus = null),
                ),
                const SizedBox(width: 8),
                ...MedicationStatus.values.map((st) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(st.label),
                        selected: _filterStatus == st,
                        onSelected: (_) => setState(() => _filterStatus = st),
                      ),
                    )),
              ],
            ),
          ),
          Expanded(
            child: meds.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: EmptyStateCard(
                        icon: Icons.medication_rounded,
                        title: 'No medicines yet',
                        message:
                            'Add daily pills, drops, supplements, or preventatives to get checklists and refill countdowns.',
                        actionLabel: state.pets.isEmpty ? null : 'Add Medicine',
                        onAction: state.pets.isEmpty
                            ? null
                            : () => Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const MedFormScreen()),
                                ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: meds.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final med = meds[index];
                      final pet = state.petById(med.petId);
                      final hasDosageAlert = pet != null &&
                          state
                              .dosageAlertsForPet(pet)
                              .any((a) => a.medication.id == med.id);
                      final maxRefill = (med.refillThreshold ?? 5) * 2.5;
                      final ratio = med.remainingDoses == null
                          ? null
                          : (med.remainingDoses! / (maxRefill <= 0 ? 10 : maxRefill))
                              .clamp(0.0, 1.0);

                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => MedFormScreen(existing: med),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (pet != null) ...[
                                      PetAvatar(pet: pet, size: 42),
                                      const SizedBox(width: 12),
                                    ],
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            med.name,
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            '${pet?.name ?? 'Pet'} • ${med.dosage} • ${med.scheduleBadgeLabel}',
                                            style: TextStyle(
                                              color: cs.onSurfaceVariant,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    StatusBadge(
                                      label: med.isLowRefill ? 'Low Refill' : med.status.label,
                                      tone: med.isLowRefill
                                          ? BadgeTone.warning
                                          : (med.isActive
                                              ? BadgeTone.success
                                              : BadgeTone.neutral),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    ...med.scheduleTimes.map((t) => StatusBadge(
                                          label: t,
                                          icon: Icons.schedule_rounded,
                                          tone: BadgeTone.primary,
                                        )),
                                    if (med.taperNote.isNotEmpty)
                                      const StatusBadge(
                                        label: 'Tapering',
                                        icon: Icons.trending_down_rounded,
                                        tone: BadgeTone.info,
                                      ),
                                    if (hasDosageAlert)
                                      const StatusBadge(
                                        label: 'Check dosage w/ vet',
                                        icon: Icons.scale_rounded,
                                        tone: BadgeTone.warning,
                                      ),
                                    if (pet != null)
                                      ActionChip(
                                        avatar: const Icon(Icons.sms_outlined, size: 16),
                                        label: const Text('Refill Msg'),
                                        onPressed: () {
                                          final msg = MessageTemplateService.buildRefillRequest(
                                            pet: pet,
                                            medication: med,
                                            ownerName: state.ownerName,
                                            formattedWeight: state.formatWeight(
                                              state.currentWeightKgForPet(pet),
                                            ),
                                          );
                                          MessageTemplateService.share(
                                            msg,
                                            subject: 'Refill Request — ${pet.name}',
                                          );
                                        },
                                      ),
                                    if (med.frequency == 'As needed' && med.isActive)
                                      ActionChip(
                                        avatar: const Icon(Icons.add_task_rounded, size: 16),
                                        label: const Text('Log PRN Dose'),
                                        onPressed: () async {
                                          await state.logAsNeededDose(med);
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text('Logged dose of ${med.name}'),
                                              ),
                                            );
                                          }
                                        },
                                      ),
                                  ],
                                ),
                                if (med.taperNote.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Taper: ${med.taperNote}',
                                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                                  ),
                                ],
                                if (ratio != null) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    med.remainingLabel,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: med.isLowRefill
                                          ? AppColors.amberWarn
                                          : cs.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: ratio,
                                      minHeight: 6,
                                      backgroundColor:
                                          cs.surfaceContainerHighest.withValues(alpha: 0.7),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        med.isLowRefill
                                            ? AppColors.amberWarn
                                            : cs.primary,
                                      ),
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
          ),
        ],
      ),
    );
  }
}
