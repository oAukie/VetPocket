import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'status_badge.dart';

class _HighlightItem {
  final IconData icon;
  final String title;
  final String subtitle;

  const _HighlightItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

const List<_HighlightItem> _betaHighlights = [
  _HighlightItem(
    icon: Icons.edit_note_rounded,
    title: 'Edit past logs & instant Undo',
    subtitle:
        'Fix any meal, water, care, symptom, or weight entry and undo accidental deletes right away.',
  ),
  _HighlightItem(
    icon: Icons.add_circle_outline_rounded,
    title: 'Floating + Speed Dial & Repeat Last Meal',
    subtitle:
        'Log faster from anywhere and repeat your pet\'s previous meal in one tap on Today.',
  ),
  _HighlightItem(
    icon: Icons.local_fire_department_rounded,
    title: 'Adherence streaks & collapsible Done list',
    subtitle:
        'Track on-track streaks while completed items neatly auto-collapse into "Done today".',
  ),
  _HighlightItem(
    icon: Icons.inventory_2_outlined,
    title: 'Pantry days-left & one-tap Restock',
    subtitle:
        'See live days-remaining chips on food supplies and log restocks straight to Expenses.',
  ),
  _HighlightItem(
    icon: Icons.palette_outlined,
    title: 'Per-pet accent themes & Compact density',
    subtitle:
        'Watch the app tint shift live for each pet and tighten lists with the Compact toggle.',
  ),
  _HighlightItem(
    icon: Icons.system_update_rounded,
    title: 'Faster updates, Widget v2 & Restore preview',
    subtitle:
        'Split arm64-v8a APKs, a Home Widget v2 progress bar, and a side-by-side Restore Diff Preview.',
  ),
];

/// Shows the VetPocket beta release highlights sheet and marks the current
/// version as seen whether dismissed via the button or by swiping away.
Future<void> showWhatsNewSheet(BuildContext context) {
  final appState = context.read<AppState>();
  var markedSeen = false;

  Future<void> markSeenOnce() async {
    if (markedSeen) return;
    markedSeen = true;
    await appState.markWhatsNewSeen();
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => _WhatsNewSheetContent(
      onGotIt: () {
        markSeenOnce();
        Navigator.of(sheetContext).pop();
      },
    ),
  ).whenComplete(() {
    markSeenOnce();
  });
}

class _WhatsNewSheetContent extends StatelessWidget {
  final VoidCallback onGotIt;

  const _WhatsNewSheetContent({required this.onGotIt});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.84;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        size: 20,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      AppConstants.appName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const StatusBadge(
                      label: 'v${AppConstants.appVersion}',
                      tone: BadgeTone.success,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  "What's New in This Beta",
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Highlights from v0.5.1-beta → v${AppConstants.appVersion}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              itemCount: _betaHighlights.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (ctx, index) {
                final item = _betaHighlights[index];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        item.icon,
                        size: 20,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: FilledButton(
              onPressed: onGotIt,
              child: const Text('Got it!'),
            ),
          ),
        ],
      ),
    );
  }
}
