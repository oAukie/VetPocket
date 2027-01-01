import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../screens/food_water_screen.dart';
import '../screens/med_form_screen.dart';
import '../screens/visit_form_screen.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'emergency_card_sheet.dart';
import 'food_care_dialogs.dart';
import 'pet_avatar.dart';
import 'status_badge.dart';

class TodaySpeedDial extends StatefulWidget {
  const TodaySpeedDial({super.key});

  @override
  State<TodaySpeedDial> createState() => _TodaySpeedDialState();
}

class _TodaySpeedDialState extends State<TodaySpeedDial> {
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

class AdherenceHeroCard extends StatelessWidget {
  final int given;
  final int total;
  final int petCount;
  final int upcomingCount;
  final int alertCount;
  final int streakDays;

  const AdherenceHeroCard({
    super.key,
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

class QuickActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const QuickActionChip({
    super.key,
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

class TodayDoseTile extends StatelessWidget {
  final TodayDoseItem item;
  final VoidCallback onSkip;

  const TodayDoseTile({super.key, required this.item, required this.onSkip});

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

class NextVisitCard extends StatelessWidget {
  final dynamic visit;
  final VoidCallback onTap;

  const NextVisitCard({super.key, required this.visit, required this.onTap});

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
