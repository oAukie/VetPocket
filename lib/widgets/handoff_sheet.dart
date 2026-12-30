import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/medication.dart';
import '../models/pet.dart';
import '../models/vet_visit.dart';
import '../screens/sitter_mode_screen.dart';
import '../services/handoff_service.dart';

Future<void> showHandoffSheet(
  BuildContext context, {
  required Pet pet,
  required List<Medication> medications,
  required List<VetVisit> upcomingVisits,
  required String ownerName,
  required String formattedWeight,
  String feedingSummary = '',
  String feedingGoalLine = '',
  String pantryAlertLine = '',
  String careNotesLine = '',
}) {
  final summary = HandoffService.buildCareSummary(
    pet: pet,
    medications: medications,
    upcomingVisits: upcomingVisits,
    ownerName: ownerName,
    formattedWeight: formattedWeight,
    feedingSummary: feedingSummary,
    feedingGoalLine: feedingGoalLine,
    pantryAlertLine: pantryAlertLine,
    careNotesLine: careNotesLine,
  );

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.badge_outlined, color: Theme.of(ctx).colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Pet Sitter Handoff — ${pet.name}',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: SingleChildScrollView(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(ctx)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SelectableText(
                  summary,
                  style: const TextStyle(fontSize: 13, height: 1.45),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SitterModeScreen(petId: pet.id),
                  ),
                );
              },
              icon: const Icon(Icons.visibility_outlined, size: 18),
              label: const Text('Open Full Sitter Mode'),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: summary));
                    if (ctx.mounted) {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Care summary copied!')),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => HandoffService.shareSummary(
                    summary,
                    '${pet.name} Care Handoff — VetPocket',
                  ),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Share'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
