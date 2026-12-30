import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/symptom_log.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/adherence_heatmap.dart';
import '../widgets/emergency_card_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';
import 'activity_timeline_screen.dart';
import 'document_vault_screen.dart';
import 'expenses_screen.dart';
import 'food_water_screen.dart';
import 'med_form_screen.dart';
import 'pet_detail_screen.dart';
import 'pet_form_screen.dart';
import 'visit_form_screen.dart';

class TodayScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const TodayScreen({super.key, required this.onNavigateTab});

  String _greeting(String ownerName) {
    final hour = DateTime.now().hour;
    final base = hour < 12
        ? 'Good morning'
        : (hour < 17 ? 'Good afternoon' : 'Good evening');
    return ownerName.trim().isNotEmpty ? '$base, ${ownerName.trim()}' : base;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final todayItems = state.todaySchedule;
    final lowRefills = state.lowRefillMedications;
    final upcoming = state.upcomingVisits;
    final dosageAlerts = state.allDosageAlerts;
    final dueVaccines = state.overdueVaccinations;
    final nutritionAlerts = state.allNutritionAlerts;
    final dateLabel = DateFormat('EEEE, MMM d').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _greeting(state.ownerName),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
            ),
            Text(
              dateLabel,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: StatusBadge(
                label: 'v${AppConstants.appVersion}',
                tone: BadgeTone.primary,
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.reloadAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _AdherenceHeroCard(
              given: state.todayGivenCount,
              total: state.todayTotalCount,
              petCount: state.pets.length,
              upcomingCount: upcoming.length,
              alertCount: lowRefills.length + dueVaccines.length + dosageAlerts.length,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _QuickActionChip(
                    icon: Icons.pets_rounded,
                    label: 'Pet',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PetFormScreen()),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickActionChip(
                    icon: Icons.medication_rounded,
                    label: 'Med',
                    onTap: () {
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
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickActionChip(
                    icon: Icons.event_rounded,
                    label: 'Visit',
                    onTap: () {
                      if (state.pets.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Add a pet first before adding a vet visit.')),
                        );
                        return;
                      }
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const VisitFormScreen()),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickActionChip(
                    icon: Icons.payments_outlined,
                    label: 'Costs',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DocumentVaultScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.folder_outlined, size: 17),
                    label: Text('Vault (${state.documents.length})'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ActivityTimelineScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.timeline_rounded, size: 17),
                    label: const Text('Timeline'),
                  ),
                ),
              ],
            ),
            if (state.monthlyBudget > 0 &&
                state.currentMonthSpending >= state.monthlyBudget * 0.8) ...[
              const SizedBox(height: 12),
              Card(
                color: state.currentMonthSpending >= state.monthlyBudget
                    ? AppColors.coralSoft
                    : AppColors.amberSoft,
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: state.currentMonthSpending >= state.monthlyBudget
                        ? AppColors.coralAlert
                        : AppColors.amberWarn,
                  ),
                  title: Text(
                    state.currentMonthSpending >= state.monthlyBudget
                        ? 'Monthly budget exceeded'
                        : 'Approaching monthly budget',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '\$${state.currentMonthSpending.toStringAsFixed(2)} of \$${state.monthlyBudget.toStringAsFixed(2)} this month',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                  ),
                ),
              ),
            ],
            if (state.isBackupOverdue) ...[
              const SizedBox(height: 10),
              Card(
                color: cs.secondaryContainer.withValues(alpha: 0.65),
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.backup_outlined, color: cs.primary),
                  title: const Text(
                    'Local backup reminder',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    state.lastBackupAt == null
                        ? 'No JSON backup exported yet — save a copy safely.'
                        : 'Last backup: ${DateFormat('MMM d, y').format(state.lastBackupAt!)}',
                  ),
                  trailing: TextButton(
                    onPressed: () => onNavigateTab(4),
                    child: const Text('Backup'),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.restaurant_rounded, color: cs.primary, size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'Food & Water Today',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const FoodWaterScreen()),
                          ),
                          child: const Text('All logs'),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        StatusBadge(
                          icon: Icons.restaurant_rounded,
                          label:
                              '${state.todayFeedings.length} meal${state.todayFeedings.length == 1 ? '' : 's'}',
                          tone: BadgeTone.primary,
                        ),
                        StatusBadge(
                          icon: Icons.water_drop_rounded,
                          label:
                              '${state.todayWaterRefills.length} water refill${state.todayWaterRefills.length == 1 ? '' : 's'}',
                          tone: BadgeTone.info,
                        ),
                        if (state.lowFoodSupplies.isNotEmpty)
                          StatusBadge(
                            icon: Icons.warning_amber_rounded,
                            label: '${state.lowFoodSupplies.length} low supply',
                            tone: BadgeTone.warning,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => showLogFeedingDialog(context),
                            icon: const Icon(Icons.restaurant_rounded, size: 17),
                            label: const Text('Log Meal'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => showLogWaterDialog(context),
                            icon: const Icon(Icons.water_drop_rounded, size: 17),
                            label: const Text('Log Water'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Text(
                  "Today's Medicines",
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const Spacer(),
                if (todayItems.isNotEmpty)
                  Text(
                    '${state.todayGivenCount}/${state.todayTotalCount} given',
                    style: TextStyle(
                      fontSize: 13,
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (state.pets.isEmpty)
              EmptyStateCard(
                icon: Icons.pets_rounded,
                title: 'Add your first pet',
                message:
                    'Start by creating a pet profile with species, weight, allergies, and vet info.',
                actionLabel: 'Add Pet',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PetFormScreen()),
                ),
              )
            else if (todayItems.isEmpty)
              EmptyStateCard(
                icon: Icons.check_circle_outline_rounded,
                title: 'No doses scheduled today',
                message:
                    'Add a daily, weekly, or monthly medicine to see your unified checklist here.',
                actionLabel: 'Add Medicine',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MedFormScreen()),
                ),
              )
            else
              ...todayItems.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _TodayDoseTile(item: item),
                ),
              ),
            if (dosageAlerts.isNotEmpty ||
                dueVaccines.isNotEmpty ||
                nutritionAlerts.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Health Alerts',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              ...nutritionAlerts.map((n) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.restaurant_rounded, color: AppColors.amberWarn),
                      title: Text(
                        n.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(n.message),
                      trailing: TextButton(
                        onPressed: () async {
                          await state.saveSymptomLog(SymptomLog(
                            id: '',
                            petId: n.petId,
                            tags: [n.suggestedSymptomTag],
                            severity: 2,
                            notes: n.message,
                            recordedAt: DateTime.now(),
                          ));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Logged to Symptom Diary!'),
                              ),
                            );
                          }
                        },
                        child: const Text('Log'),
                      ),
                    ),
                  ),
                );
              }),
              ...dosageAlerts.map((a) {
                final pet = state.petById(a.medication.petId);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.scale_rounded, color: AppColors.amberWarn),
                      title: Text(
                        '${pet?.name ?? 'Pet'} • ${a.medication.name}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(a.message),
                      trailing: const StatusBadge(label: 'Dosage', tone: BadgeTone.warning),
                      onTap: pet == null
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => PetDetailScreen(petId: pet.id),
                                ),
                              ),
                    ),
                  ),
                );
              }),
              ...dueVaccines.take(3).map((v) {
                final pet = state.petById(v.petId);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.vaccines_outlined,
                        color: v.isOverdue ? AppColors.coralAlert : AppColors.amberWarn,
                      ),
                      title: Text(
                        '${pet?.name ?? 'Pet'} • ${v.name}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        v.nextDueDate != null
                            ? 'Due ${DateFormat('MMM d, y').format(v.nextDueDate!)}'
                            : v.dueStatusLabel,
                      ),
                      trailing: StatusBadge(
                        label: v.dueStatusLabel,
                        tone: v.isOverdue ? BadgeTone.danger : BadgeTone.warning,
                      ),
                      onTap: pet == null
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => PetDetailScreen(petId: pet.id),
                                ),
                              ),
                    ),
                  ),
                );
              }),
            ],
            if (lowRefills.isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    'Refill Alerts',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => onNavigateTab(2),
                    child: const Text('See all'),
                  ),
                ],
              ),
              ...lowRefills.take(3).map((med) {
                final pet = state.petById(med.petId);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.inventory_2_outlined, color: AppColors.amberWarn),
                      title: Text(
                        '${med.name}${pet != null ? ' • ${pet.name}' : ''}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(med.remainingLabel),
                      trailing: const StatusBadge(label: 'Low', tone: BadgeTone.warning),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MedFormScreen(existing: med),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
            if (state.pets.isNotEmpty) ...[
              const SizedBox(height: 16),
              AdherenceHeatmap(countsByDay: state.doseCountsByDay(days: 28)),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'Next Vet Visit',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => onNavigateTab(3),
                  child: const Text('All visits'),
                ),
              ],
            ),
            if (upcoming.isEmpty)
              Card(
                child: ListTile(
                  leading: Icon(Icons.event_available_outlined, color: cs.primary),
                  title: const Text('No upcoming vet visits'),
                  subtitle: const Text('Tap to schedule a checkup or refill visit.'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    if (state.pets.isEmpty) {
                      onNavigateTab(1);
                      return;
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const VisitFormScreen()),
                    );
                  },
                ),
              )
            else
              _NextVisitCard(
                visit: upcoming.first,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => VisitFormScreen(existing: upcoming.first),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AdherenceHeroCard extends StatelessWidget {
  final int given;
  final int total;
  final int petCount;
  final int upcomingCount;
  final int alertCount;

  const _AdherenceHeroCard({
    required this.given,
    required this.total,
    required this.petCount,
    required this.upcomingCount,
    required this.alertCount,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ratio = total == 0 ? 1.0 : given / total;
    final percent = (ratio * 100).round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF1D4340), Color(0xFF17312E)]
              : const [AppColors.tealPrimary, AppColors.tealDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            height: 72,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: ratio,
                  strokeWidth: 7,
                  backgroundColor: Colors.white.withValues(alpha: 0.22),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  strokeCap: StrokeCap.round,
                ),
                Center(
                  child: Text(
                    total == 0 ? '—' : '$percent%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  total == 0
                      ? 'All caught up'
                      : given == total
                          ? 'All doses done today!'
                          : '${total - given} dose${total - given == 1 ? '' : 's'} remaining today',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    _MiniMetric(label: 'Pets', value: '$petCount'),
                    _MiniMetric(label: 'Visits', value: '$upcomingCount'),
                    _MiniMetric(label: 'Alerts', value: '$alertCount'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;

  const _MiniMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$value $label',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
          child: Column(
            children: [
              Icon(icon, color: cs.primary, size: 21),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayDoseTile extends StatelessWidget {
  final TodayDoseItem item;

  const _TodayDoseTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final cs = Theme.of(context).colorScheme;
    final given = item.isGiven;
    final givenTimeLabel = given
        ? DateFormat('h:mm a').format(item.log!.givenAt)
        : null;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => state.toggleDoseGiven(item),
        onLongPress: () => showEmergencyCardSheet(
          context,
          pet: item.pet,
          activeMedications: state
              .medicationsForPet(item.pet.id)
              .where((m) => m.isActive)
              .toList(),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              PetAvatar(pet: item.pet, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.medication.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              decoration: given ? TextDecoration.lineThrough : null,
                              color: given ? cs.onSurfaceVariant : null,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(
                          label: item.scheduledSlot,
                          tone: given ? BadgeTone.success : BadgeTone.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.pet.name} • ${item.medication.dosage}',
                      style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                    ),
                    if (given)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          'Given at $givenTimeLabel (tap to undo)',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.mintSuccess,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else if (item.medication.isLowRefill)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: StatusBadge(
                          label: 'Refill soon (${item.medication.remainingLabel})',
                          icon: Icons.warning_amber_rounded,
                          tone: BadgeTone.warning,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: given ? AppColors.mintSuccess : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: given
                        ? AppColors.mintSuccess
                        : cs.outline.withValues(alpha: 0.6),
                    width: 2,
                  ),
                ),
                child: given
                    ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NextVisitCard extends StatelessWidget {
  final dynamic visit;
  final VoidCallback onTap;

  const _NextVisitCard({required this.visit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final pet = state.petById(visit.petId);
    final cs = Theme.of(context).colorScheme;
    final dateText = DateFormat('EEE, MMM d • h:mm a').format(visit.dateTime);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              if (pet != null)
                PetAvatar(pet: pet, size: 46)
              else
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.local_hospital_rounded, color: cs.primary),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visit.reason.isEmpty ? 'Vet Visit' : visit.reason,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${pet?.name ?? 'Pet'} • ${visit.clinicName.isEmpty ? 'Clinic TBD' : visit.clinicName}',
                      style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 6),
                    StatusBadge(
                      label: dateText,
                      icon: Icons.schedule_rounded,
                      tone: BadgeTone.info,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
