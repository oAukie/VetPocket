import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/symptom_log.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/adherence_heatmap.dart';
import '../widgets/emergency_card_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/food_care_dialogs.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';
import '../widgets/today_customize_sheet.dart';
import 'activity_timeline_screen.dart';
import 'care_tasks_screen.dart';
import 'document_vault_screen.dart';
import 'expenses_screen.dart';
import 'food_water_screen.dart';
import 'global_search_screen.dart';
import 'med_form_screen.dart';
import 'pet_detail_screen.dart';
import 'pet_form_screen.dart';
import 'routines_screen.dart';
import 'sitter_mode_screen.dart';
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

  Future<void> _showSkipDialog(BuildContext context, TodayDoseItem item) async {
    final state = context.read<AppState>();
    final reasonCtrl = TextEditingController();
    const presets = ['Vet said pause', 'Ate elsewhere', 'Already gave earlier', 'Refused / spat out'];
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Skip ${item.medication.name}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: presets
                  .map((p) => ActionChip(
                        label: Text(p, style: const TextStyle(fontSize: 12)),
                        onPressed: () => reasonCtrl.text = p,
                      ))
                  .toList(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                hintText: 'e.g., Vet advised skipping tonight',
              ),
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
              await state.skipDoseToday(item, reason: reasonCtrl.text);
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                  ..clearSnackBars()
                  ..showSnackBar(
                    SnackBar(
                      content: Text('Skipped ${item.medication.name} for today'),
                      action: SnackBarAction(
                        label: 'Undo',
                        onPressed: () => state.toggleDoseGiven(item),
                      ),
                    ),
                  );
              }
            },
            child: const Text('Skip Today'),
          ),
        ],
      ),
    );
    reasonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final activePetId = state.activePetFilterId;
    bool matchesPet(String petId) => activePetId == null || petId == activePetId;

    final todayItems = state.todaySchedule.where((i) => matchesPet(i.pet.id)).toList();
    final lowRefills = state.lowRefillMedications.where((m) => matchesPet(m.petId)).toList();
    final upcoming = state.upcomingVisits.where((v) => matchesPet(v.petId)).toList();
    final dosageAlerts = state.allDosageAlerts.where((a) => matchesPet(a.medication.petId)).toList();
    final dueVaccines = state.overdueVaccinations.where((v) => matchesPet(v.petId)).toList();
    final nutritionAlerts = state.allNutritionAlerts.where((n) => matchesPet(n.petId)).toList();
    final routines = state.routineBundles.where((r) => matchesPet(r.petId)).toList();
    final dueTasks = state.dueOrOverdueCareTasks.where((t) => matchesPet(t.petId)).toList();
    final digest = state.buildWeeklyDigest(petId: activePetId);
    final handledCount = todayItems.where((i) => i.isHandled).length;
    final streakDays = state.streakDaysForPet(activePetId);
    final dateLabel = DateFormat('EEEE, MMM d').format(DateTime.now());
    final hidden = state.hiddenTodayCards;

    Widget buildSection(String key) {
      if (hidden.contains(key)) return const SizedBox.shrink();
      switch (key) {
        case 'hero':
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _AdherenceHeroCard(
              given: handledCount,
              total: todayItems.length,
              petCount: state.pets.length,
              upcomingCount: upcoming.length,
              alertCount: lowRefills.length + dueVaccines.length + dosageAlerts.length + dueTasks.length,
              streakDays: streakDays,
            ),
          );
        case 'pet_switcher':
          if (state.pets.length <= 1) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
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
                          selectedColor: p.color.withValues(alpha: 0.22),
                          onSelected: (_) => state.setActivePetFilter(
                            activePetId == p.id ? null : p.id,
                          ),
                        ),
                      )),
                ],
              ),
            ),
          );
        case 'quick_actions':
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              children: [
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
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => DocumentVaultScreen(petId: activePetId),
                          ),
                        ),
                        icon: const Icon(Icons.folder_outlined, size: 15),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Vault (${state.documents.length})',
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ActivityTimelineScreen(petId: activePetId),
                          ),
                        ),
                        icon: const Icon(Icons.timeline_rounded, size: 15),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Timeline', maxLines: 1),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SitterModeScreen(petId: activePetId),
                          ),
                        ),
                        icon: const Icon(Icons.badge_outlined, size: 15),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Sitter', maxLines: 1),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        case 'routines':
          if (state.pets.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.playlist_add_check_rounded, color: cs.primary, size: 20),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'One-Tap Routines',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const RoutinesScreen()),
                          ),
                          child: Text(routines.isEmpty ? 'Create' : 'Manage'),
                        ),
                      ],
                    ),
                    if (routines.isEmpty)
                      Text(
                        'Bundle morning meds, breakfast & fresh water into one tap.',
                        style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: routines.take(4).map((b) {
                          final pet = state.petById(b.petId);
                          return FilledButton.tonalIcon(
                            onPressed: () async {
                              final n = await state.runRoutineBundle(b);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Done! Logged $n item${n == 1 ? '' : 's'} for ${pet?.name ?? 'pet'}.'),
                                  ),
                                );
                              }
                            },
                            icon: Icon(
                              b.timeOfDay == 'evening'
                                  ? Icons.nights_stay_outlined
                                  : Icons.wb_sunny_outlined,
                              size: 16,
                            ),
                            label: Text(b.name),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
            ),
          );
        case 'food_water':
          final feedCount = state.todayFeedings.where((f) => matchesPet(f.petId)).length;
          final waterCount = state.todayWaterRefills.where((w) => matchesPet(w.petId)).length;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.restaurant_rounded, color: cs.primary, size: 20),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Food & Water Today',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                        ),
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
                          label: '$feedCount meal${feedCount == 1 ? '' : 's'}',
                          tone: BadgeTone.primary,
                        ),
                        StatusBadge(
                          icon: Icons.water_drop_rounded,
                          label: '$waterCount water refill${waterCount == 1 ? '' : 's'}',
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
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Log Meal', maxLines: 1),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => showLogWaterDialog(context),
                            icon: const Icon(Icons.water_drop_rounded, size: 17),
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Log Water', maxLines: 1),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (state.pets.isNotEmpty) ...[
                      Builder(
                        builder: (ctx) {
                          final targetPetId = activePetId ?? state.pets.first.id;
                          final lastMeal = state.lastFeedingForPet(targetPetId);
                          if (lastMeal == null) return const SizedBox.shrink();
                          final targetPet = state.petById(targetPetId);
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: SizedBox(
                              width: double.infinity,
                              child: TextButton.icon(
                                onPressed: () async {
                                  await state.repeatLastMeal(targetPetId);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Repeated ${lastMeal.foodName} (${lastMeal.amountLabel}) for ${targetPet?.name ?? 'pet'}',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.replay_rounded, size: 17),
                                label: Text(
                                  'Repeat: ${lastMeal.foodName} (${lastMeal.amountLabel})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        case 'meds':
          final pendingItems = todayItems.where((i) => !i.isHandled).toList();
          final doneItems = todayItems.where((i) => i.isHandled).toList();
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Today's Medicines",
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    if (todayItems.isNotEmpty)
                      Text(
                        '$handledCount/${todayItems.length} done',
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
                        'Add a daily, every-other-day, weekly, or monthly medicine to see your unified checklist here.',
                    actionLabel: 'Add Medicine',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MedFormScreen()),
                    ),
                  )
                else ...[
                  ...pendingItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _TodayDoseTile(
                        item: item,
                        onSkip: () => _showSkipDialog(context, item),
                      ),
                    ),
                  ),
                  if (doneItems.isNotEmpty)
                    Card(
                      child: Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          initiallyExpanded: pendingItems.isEmpty,
                          leading: const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.mintSuccess,
                            size: 20,
                          ),
                          title: Text(
                            'Done today (${doneItems.length})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                          children: doneItems
                              .map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _TodayDoseTile(
                                    item: item,
                                    onSkip: () => _showSkipDialog(context, item),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          );
        case 'tasks':
          if (state.pets.isEmpty || dueTasks.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Due Care Tasks',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CareTasksScreen(petId: activePetId),
                        ),
                      ),
                      child: const Text('All tasks'),
                    ),
                  ],
                ),
                ...dueTasks.take(3).map((t) {
                  final pet = state.petById(t.petId);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: Icon(
                          t.category.icon,
                          color: t.isOverdue ? AppColors.coralAlert : AppColors.amberWarn,
                        ),
                        title: Text(
                          '${pet?.name ?? 'Pet'} • ${t.title}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(t.dueStatusLabel),
                        trailing: FilledButton.tonal(
                          onPressed: () => state.markCareTaskDone(t),
                          child: const Text('Done'),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        case 'digest':
          if (state.pets.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.insights_rounded, color: cs.primary, size: 20),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Weekly Care Digest (7d)',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        StatusBadge(
                          icon: Icons.medication_rounded,
                          label: '${digest.dosesGiven} doses',
                          tone: BadgeTone.success,
                        ),
                        if (digest.dosesSkipped > 0)
                          StatusBadge(
                            icon: Icons.skip_next_rounded,
                            label: '${digest.dosesSkipped} skipped',
                            tone: BadgeTone.neutral,
                          ),
                        StatusBadge(
                          icon: Icons.restaurant_rounded,
                          label: '${digest.mealsLogged} meals',
                          tone: BadgeTone.primary,
                        ),
                        StatusBadge(
                          icon: Icons.water_drop_rounded,
                          label: '${digest.waterRefills} water',
                          tone: BadgeTone.info,
                        ),
                        StatusBadge(
                          icon: Icons.cleaning_services_outlined,
                          label: '${digest.careEntries} care',
                          tone: BadgeTone.neutral,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        case 'alerts':
          final hasBudgetAlert = state.monthlyBudget > 0 &&
              state.currentMonthSpending >= state.monthlyBudget * 0.8;
          if (!hasBudgetAlert &&
              !state.isBackupOverdue &&
              dosageAlerts.isEmpty &&
              dueVaccines.isEmpty &&
              nutritionAlerts.isEmpty &&
              lowRefills.isEmpty) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alerts & Reminders',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                if (hasBudgetAlert)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Builder(
                      builder: (ctx) {
                        final isDark = Theme.of(ctx).brightness == Brightness.dark;
                        final exceeded = state.currentMonthSpending >= state.monthlyBudget;
                        final bg = exceeded
                            ? (isDark ? const Color(0xFF3E1F1F) : AppColors.coralSoft)
                            : (isDark ? const Color(0xFF3E2D16) : AppColors.amberSoft);
                        final fg = exceeded
                            ? (isDark ? const Color(0xFFF6A6A6) : const Color(0xFF9C2929))
                            : (isDark ? const Color(0xFFF6BE7D) : const Color(0xFF8C4C0E));
                        return Card(
                          color: bg,
                          child: ListTile(
                            dense: true,
                            leading: Icon(
                              Icons.account_balance_wallet_outlined,
                              color: exceeded
                                  ? AppColors.coralAlert
                                  : AppColors.amberWarn,
                            ),
                            title: Text(
                              exceeded
                                  ? 'Monthly budget exceeded'
                                  : 'Approaching monthly budget',
                              style: TextStyle(fontWeight: FontWeight.w700, color: fg),
                            ),
                            subtitle: Text(
                              '\$${state.currentMonthSpending.toStringAsFixed(2)} of \$${state.monthlyBudget.toStringAsFixed(2)} this month',
                              style: TextStyle(color: fg),
                            ),
                            trailing: Icon(Icons.chevron_right_rounded, color: fg),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                if (state.isBackupOverdue)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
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
                              ? 'No backup exported yet — save a .zip or .json copy.'
                              : 'Last backup: ${DateFormat('MMM d, y').format(state.lastBackupAt!)}',
                        ),
                        trailing: TextButton(
                          onPressed: () => onNavigateTab(4),
                          child: const Text('Backup'),
                        ),
                      ),
                    ),
                  ),
                ...nutritionAlerts.map((n) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: const Icon(Icons.restaurant_rounded, color: AppColors.amberWarn),
                          title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700)),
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
                                  const SnackBar(content: Text('Logged to Symptom Diary!')),
                                );
                              }
                            },
                            child: const Text('Log'),
                          ),
                        ),
                      ),
                    )),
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
            ),
          );
        case 'heatmap':
          if (state.pets.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: AdherenceHeatmap(
              countsByDay: state.doseCountsByDay(days: 28, petId: activePetId),
            ),
          );
        default:
          return const SizedBox.shrink();
      }
    }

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
          IconButton(
            tooltip: 'Search all records',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const GlobalSearchScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Customize Today',
            icon: const Icon(Icons.dashboard_customize_outlined),
            onPressed: () => showTodayCustomizeSheet(context),
          ),
        ],
      ),
      floatingActionButton: const _TodaySpeedDial(),
      body: RefreshIndicator(
        onRefresh: state.reloadAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
          children: [
            ...state.todayCardOrder.map(buildSection),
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

class _TodaySpeedDial extends StatefulWidget {
  const _TodaySpeedDial();

  @override
  State<_TodaySpeedDial> createState() => _TodaySpeedDialState();
}

class _TodaySpeedDialState extends State<_TodaySpeedDial> {
  bool _open = false;

  void _toggle() => setState(() => _open = !_open);

  @override
  Widget build(BuildContext context) {
    final activePetId = context.select<AppState, String?>((s) => s.activePetFilterId);
    final hasPets = context.select<AppState, bool>((s) => s.pets.isNotEmpty);

    Widget miniItem(IconData icon, String label, VoidCallback onTap) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: FloatingActionButton.extended(
          heroTag: 'speed_dial_$label',
          extendedPadding: const EdgeInsets.symmetric(horizontal: 14),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onPressed: () {
            _toggle();
            onTap();
          },
          icon: Icon(icon, size: 18),
          label: Text(label, style: const TextStyle(fontSize: 13)),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (_open) ...[
          miniItem(
            Icons.restaurant_rounded,
            'Meal',
            () => showLogFeedingDialog(context, initialPetId: activePetId),
          ),
          miniItem(
            Icons.water_drop_rounded,
            'Water',
            () => showLogWaterDialog(context, initialPetId: activePetId),
          ),
          miniItem(
            Icons.cleaning_services_outlined,
            'Care',
            () => showLogCareDialog(context, initialPetId: activePetId),
          ),
          miniItem(
            Icons.medication_rounded,
            'Med',
            () {
              if (!hasPets) {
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
          miniItem(
            Icons.event_rounded,
            'Visit',
            () {
              if (!hasPets) {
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
        ],
        FloatingActionButton(
          heroTag: 'today_speed_dial_main',
          tooltip: _open ? 'Close quick log' : 'Quick log',
          onPressed: _toggle,
          child: AnimatedRotation(
            duration: const Duration(milliseconds: 180),
            turns: _open ? 0.125 : 0,
            child: const Icon(Icons.add_rounded, size: 28),
          ),
        ),
      ],
    );
  }
}

class _AdherenceHeroCard extends StatelessWidget {
  final int given;
  final int total;
  final int petCount;
  final int upcomingCount;
  final int alertCount;
  final int streakDays;

  const _AdherenceHeroCard({
    required this.given,
    required this.total,
    required this.petCount,
    required this.upcomingCount,
    required this.alertCount,
    this.streakDays = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final ratio = total == 0 ? 1.0 : given / total;
    final percent = (ratio * 100).round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF1D4340), Color(0xFF17312E)]
              : [cs.primary, Color.lerp(cs.primary, Colors.black, 0.24)!],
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
                          ? 'All doses handled today!'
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
                    if (streakDays > 0)
                      _MiniMetric(label: 'day streak', value: '🔥 $streakDays'),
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
  final VoidCallback onSkip;

  const _TodayDoseTile({required this.item, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final cs = Theme.of(context).colorScheme;
    final given = item.isGiven;
    final skipped = item.isSkipped;
    final handled = item.isHandled;
    final timeLabel = handled ? DateFormat('h:mm a').format(item.log!.givenAt) : null;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () async {
          final wasHandled = item.isHandled;
          await state.toggleDoseGiven(item);
          if (context.mounted) {
            ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    wasHandled
                        ? 'Undid ${item.medication.name}'
                        : 'Logged ${item.medication.name} for ${item.pet.name}',
                  ),
                  action: SnackBarAction(
                    label: 'Undo',
                    onPressed: () {
                      final refreshed = state.todaySchedule.where(
                        (x) =>
                            x.medication.id == item.medication.id &&
                            x.scheduledSlot == item.scheduledSlot,
                      );
                      if (refreshed.isNotEmpty) {
                        state.toggleDoseGiven(refreshed.first);
                      }
                    },
                  ),
                ),
              );
          }
        },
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
                              decoration: handled ? TextDecoration.lineThrough : null,
                              color: handled ? cs.onSurfaceVariant : null,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(
                          label: item.scheduledSlot,
                          tone: given
                              ? BadgeTone.success
                              : (skipped ? BadgeTone.warning : BadgeTone.neutral),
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
                          'Given at $timeLabel (tap to undo)',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.mintSuccess,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else if (skipped)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          'Skipped${item.log!.skipReason.isNotEmpty ? ' • ${item.log!.skipReason}' : ''} (tap to undo)',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.amberWarn,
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
              if (!handled)
                IconButton(
                  tooltip: 'Skip today',
                  icon: const Icon(Icons.skip_next_rounded, size: 22),
                  onPressed: onSkip,
                ),
              const SizedBox(width: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: given
                      ? AppColors.mintSuccess
                      : (skipped ? AppColors.amberWarn : Colors.transparent),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: given
                        ? AppColors.mintSuccess
                        : (skipped
                            ? AppColors.amberWarn
                            : cs.outline.withValues(alpha: 0.6)),
                    width: 2,
                  ),
                ),
                child: given
                    ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                    : (skipped
                        ? const Icon(Icons.remove_rounded, color: Colors.white, size: 20)
                        : null),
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
