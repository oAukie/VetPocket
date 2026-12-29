import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/vet_visit.dart';
import '../state/app_state.dart';
import '../widgets/empty_state.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';
import 'visit_form_screen.dart';

class VisitsScreen extends StatefulWidget {
  const VisitsScreen({super.key});

  @override
  State<VisitsScreen> createState() => _VisitsScreenState();
}

class _VisitsScreenState extends State<VisitsScreen> {
  bool _showUpcoming = true;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final list = _showUpcoming ? state.upcomingVisits : state.pastVisits;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vet Visits'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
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
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Visit'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: true,
                  label: Text('Upcoming (${state.upcomingVisits.length})'),
                  icon: const Icon(Icons.upcoming_rounded),
                ),
                ButtonSegment(
                  value: false,
                  label: Text('Past (${state.pastVisits.length})'),
                  icon: const Icon(Icons.history_rounded),
                ),
              ],
              selected: {_showUpcoming},
              onSelectionChanged: (sel) => setState(() => _showUpcoming = sel.first),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: EmptyStateCard(
                        icon: Icons.event_note_rounded,
                        title: _showUpcoming
                            ? 'No upcoming visits'
                            : 'No past visits yet',
                        message: _showUpcoming
                            ? 'Schedule your next checkup, vaccine appointment, or medication recheck.'
                            : 'Completed or cancelled vet visits will appear here with your notes and costs.',
                        actionLabel: state.pets.isEmpty ? null : 'Add Vet Visit',
                        onAction: state.pets.isEmpty
                            ? null
                            : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const VisitFormScreen(),
                                  ),
                                ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final visit = list[index];
                      final pet = state.petById(visit.petId);
                      final dateLabel =
                          DateFormat('EEE, MMM d, y • h:mm a').format(visit.dateTime);

                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => VisitFormScreen(existing: visit),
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
                                      PetAvatar(pet: pet, size: 44),
                                      const SizedBox(width: 12),
                                    ],
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            visit.reason.isEmpty
                                                ? 'Vet Visit'
                                                : visit.reason,
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            '${pet?.name ?? 'Pet'} • '
                                            '${visit.clinicName.isEmpty ? 'Clinic TBD' : visit.clinicName}',
                                            style: TextStyle(
                                              color: cs.onSurfaceVariant,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    StatusBadge(
                                      label: visit.status.label,
                                      tone: visit.status == VetVisitStatus.upcoming
                                          ? BadgeTone.info
                                          : visit.status == VetVisitStatus.completed
                                              ? BadgeTone.success
                                              : BadgeTone.neutral,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    StatusBadge(
                                      label: dateLabel,
                                      icon: Icons.calendar_today_rounded,
                                      tone: BadgeTone.primary,
                                    ),
                                    if (visit.vetName.isNotEmpty)
                                      StatusBadge(
                                        label: visit.vetName,
                                        icon: Icons.person_outline_rounded,
                                      ),
                                    if (visit.cost != null)
                                      StatusBadge(
                                        label: '\$${visit.cost!.toStringAsFixed(2)}',
                                        icon: Icons.payments_outlined,
                                        tone: BadgeTone.warning,
                                      ),
                                  ],
                                ),
                                if (visit.notes.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    visit.notes,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: cs.onSurfaceVariant,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                                if (visit.isUpcoming) ...[
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: () => state.updateVisitStatus(
                                        visit,
                                        VetVisitStatus.completed,
                                      ),
                                      icon: const Icon(Icons.check_rounded, size: 18),
                                      label: const Text('Mark Completed'),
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
