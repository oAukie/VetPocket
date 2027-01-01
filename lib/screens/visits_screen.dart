import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/vet_visit.dart';
import '../state/app_state.dart';
import '../widgets/empty_state.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';
import 'expenses_screen.dart';
import 'visit_form_screen.dart';
import 'visit_prep_screen.dart';

class VisitsScreen extends StatefulWidget {
  const VisitsScreen({super.key});

  @override
  State<VisitsScreen> createState() => _VisitsScreenState();
}

class _VisitsScreenState extends State<VisitsScreen> {
  bool _showUpcoming = true;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final baseList = _showUpcoming ? state.upcomingVisits : state.pastVisits;
    final q = _query.trim().toLowerCase();
    final list = q.isEmpty
        ? baseList
        : baseList.where((v) {
            final petName = (state.petById(v.petId)?.name ?? '').toLowerCase();
            return v.reason.toLowerCase().contains(q) ||
                v.clinicName.toLowerCase().contains(q) ||
                v.vetName.toLowerCase().contains(q) ||
                petName.contains(q);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vet Visits'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ExpensesScreen()),
            ),
            icon: const Icon(Icons.payments_outlined, size: 18),
            label: Text('\$${state.totalSpending.toStringAsFixed(0)}'),
          ),
          const SizedBox(width: 4),
        ],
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search visits, clinics, or pets...',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
                      final prepCount = state.prepItemsForVisit(visit.id).length;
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
                                const SizedBox(height: 6),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Wrap(
                                    alignment: WrapAlignment.end,
                                    spacing: 4,
                                    runSpacing: 2,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => VisitPrepScreen(visitId: visit.id),
                                          ),
                                        ),
                                        icon: const Icon(Icons.fact_check_outlined, size: 17),
                                        label: Text(
                                          prepCount > 0 ? 'Prep ($prepCount)' : 'Prep Checklist',
                                        ),
                                      ),
                                      if (visit.isUpcoming)
                                        TextButton.icon(
                                          onPressed: () => state.updateVisitStatus(
                                            visit,
                                            VetVisitStatus.completed,
                                          ),
                                          icon: const Icon(Icons.check_rounded, size: 17),
                                          label: const Text('Complete'),
                                        ),
                                    ],
                                  ),
                                ),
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
