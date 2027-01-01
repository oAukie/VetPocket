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
    icon: Icons.bolt_rounded,
    title: 'Faster taps & O(1) lookups',
    subtitle:
        'Targeted single-table SQLite reloads, O(1) lookup maps, and memoized health alerts make every log feel instant.',
  ),
  _HighlightItem(
    icon: Icons.image_outlined,
    title: 'Smooth photos & thumbnails',
    subtitle:
        'Cached file checks and DPR-scaled decoding keep pet photos, symptom pics, and vault thumbnails buttery smooth.',
  ),
  _HighlightItem(
    icon: Icons.security_rounded,
    title: 'Atomic restores & DB hardening',
    subtitle:
        'Single-transaction backup restores, startup openDatabase race fix, and off-main-thread JSON backup codecs.',
  ),
  _HighlightItem(
    icon: Icons.cleaning_services_outlined,
    title: 'Storage Health & DB Optimize',
    subtitle:
        'Scan and clean unused local media files and run SQLite VACUUM compaction right from Settings.',
  ),
  _HighlightItem(
    icon: Icons.pets_rounded,
    title: 'Species-smart care presets',
    subtitle:
        'One-tap preset chips tailored to dogs, cats, birds, reptiles, small pets, fish, and horses when adding tasks.',
  ),
  _HighlightItem(
    icon: Icons.dark_mode_outlined,
    title: 'Dark-mode & narrow-phone polish',
    subtitle:
        'Fixed contrast across alert banners, heatmaps, and FAB spinners plus 360px overflow fixes verified by 69 tests.',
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
