import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/vet_visit.dart';
import '../models/visit_prep_item.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';

class VisitPrepScreen extends StatefulWidget {
  final String visitId;

  const VisitPrepScreen({super.key, required this.visitId});

  @override
  State<VisitPrepScreen> createState() => _VisitPrepScreenState();
}

class _VisitPrepScreenState extends State<VisitPrepScreen> {
  final TextEditingController _questionCtrl = TextEditingController();

  @override
  void dispose() {
    _questionCtrl.dispose();
    super.dispose();
  }

  Future<void> _addQuestion(VetVisit visit) async {
    final text = _questionCtrl.text.trim();
    if (text.isEmpty) return;
    _questionCtrl.clear();
    await context.read<AppState>().saveVisitPrepItem(VisitPrepItem(
      id: '',
      visitId: visit.id,
      text: text,
      sourceType: 'question',
      createdAt: DateTime.now(),
    ));
  }

  Future<void> _editAnswer(VisitPrepItem item) async {
    final ctrl = TextEditingController(text: item.vetAnswer);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Vet\'s Answer / Notes'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.text,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 4,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Answer from vet',
                hintText: 'Record diagnosis, dosage change, or follow-up...',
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
              await context.read<AppState>().saveVisitPrepItem(
                    item.copyWith(vetAnswer: ctrl.text.trim(), isChecked: true),
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    VetVisit? visit;
    for (final v in state.vetVisits) {
      if (v.id == widget.visitId) {
        visit = v;
        break;
      }
    }
    if (visit == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Visit not found')),
      );
    }

    final pet = state.petById(visit.petId);
    final items = state.prepItemsForVisit(visit.id);
    final doneCount = items.where((i) => i.isChecked).length;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Visit Prep Checklist'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final added = await state.autoPopulatePrepChecklist(visit!);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      added > 0
                          ? 'Added $added item${added == 1 ? '' : 's'} from ${pet?.name ?? 'pet'}\'s health records.'
                          : 'Everything up to date — no new alerts to add.',
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: const Text('Auto-fill'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.event_note_rounded, color: cs.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${pet?.name ?? 'Pet'} • ${visit.reason}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            DateFormat('EEE, MMM d • h:mm a').format(visit.dateTime),
                            style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(
                      label: '$doneCount/${items.length}',
                      tone: items.isNotEmpty && doneCount == items.length
                          ? BadgeTone.success
                          : BadgeTone.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _questionCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Add a question to ask the vet...',
                      prefixIcon: Icon(Icons.help_outline_rounded),
                    ),
                    onSubmitted: (_) => _addQuestion(visit!),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => _addQuestion(visit!),
                  child: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: EmptyStateCard(
                        icon: Icons.fact_check_outlined,
                        title: 'Build your vet checklist',
                        message:
                            'Tap "Auto-fill" above to pull overdue vaccines, low refills, dosage alerts, and recent symptoms — or type your own questions.',
                        actionLabel: 'Auto-fill from Records',
                        onAction: () => state.autoPopulatePrepChecklist(visit!),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final item = items[i];
                      final tone = switch (item.sourceType) {
                        'dosage' => BadgeTone.danger,
                        'vaccine' => BadgeTone.warning,
                        'refill' => BadgeTone.warning,
                        'symptom' => BadgeTone.info,
                        _ => BadgeTone.neutral,
                      };
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(6, 6, 8, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Checkbox(
                                    value: item.isChecked,
                                    onChanged: (v) => state.saveVisitPrepItem(
                                      item.copyWith(isChecked: v ?? false),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      item.text,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        decoration: item.isChecked
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete item',
                                    icon: const Icon(Icons.close_rounded, size: 18),
                                    onPressed: () =>
                                        state.deleteVisitPrepItem(item.id),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(left: 14, right: 6),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    StatusBadge(
                                      label: item.sourceLabel,
                                      tone: tone,
                                    ),
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () => _editAnswer(item),
                                      icon: const Icon(Icons.notes_rounded, size: 16),
                                      label: Text(
                                        item.vetAnswer.isEmpty
                                            ? 'Add vet answer'
                                            : 'Edit answer',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (item.vetAnswer.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(14, 6, 12, 2),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? cs.surfaceContainerHighest
                                          : AppColors.sageSoft.withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'Vet: ${item.vetAnswer}',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                ),
                            ],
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
