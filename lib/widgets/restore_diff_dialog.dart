import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/backup_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'status_badge.dart';

class _DiffRow {
  final String label;
  final int current;
  final int backup;

  const _DiffRow({
    required this.label,
    required this.current,
    required this.backup,
  });
}

/// Shows a side-by-side record count comparison between current device data and
/// [bundle]. Returns `true` to Replace, `false` to Merge, or `null` to Cancel.
Future<bool?> showRestoreDiffDialog(
  BuildContext context, {
  required BackupBundle bundle,
}) {
  final state = context.read<AppState>();
  final rows = <_DiffRow>[
    _DiffRow(
      label: 'Pets',
      current: state.pets.length,
      backup: bundle.pets.length,
    ),
    _DiffRow(
      label: 'Meds',
      current: state.medications.length,
      backup: bundle.medications.length,
    ),
    _DiffRow(
      label: 'Doses',
      current: state.doseLogs.length,
      backup: bundle.doseLogs.length,
    ),
    _DiffRow(
      label: 'Visits',
      current: state.vetVisits.length,
      backup: bundle.vetVisits.length,
    ),
    _DiffRow(
      label: 'Food Logs',
      current: state.feedingLogs.length,
      backup: bundle.feedingLogs.length,
    ),
    _DiffRow(
      label: 'Water Logs',
      current: state.waterLogs.length,
      backup: bundle.waterLogs.length,
    ),
    _DiffRow(
      label: 'Care Logs',
      current: state.careLogs.length,
      backup: bundle.careLogs.length,
    ),
    _DiffRow(
      label: 'Docs',
      current: state.documents.length,
      backup: bundle.documents.length,
    ),
    _DiffRow(
      label: 'Contacts',
      current: state.vetContacts.length,
      backup: bundle.vetContacts.length,
    ),
    _DiffRow(
      label: 'Tasks',
      current: state.careTasks.length,
      backup: bundle.careTasks.length,
    ),
    _DiffRow(
      label: 'Routines',
      current: state.routineBundles.length,
      backup: bundle.routineBundles.length,
    ),
  ];

  final hasExistingData = state.pets.isNotEmpty ||
      state.medications.isNotEmpty ||
      state.doseLogs.isNotEmpty ||
      state.vetVisits.isNotEmpty ||
      state.vaccinations.isNotEmpty ||
      state.weightLogs.isNotEmpty ||
      state.symptomLogs.isNotEmpty ||
      state.visitPrepItems.isNotEmpty ||
      state.expenses.isNotEmpty ||
      state.feedingLogs.isNotEmpty ||
      state.waterLogs.isNotEmpty ||
      state.foodSupplies.isNotEmpty ||
      state.feedingGoals.isNotEmpty ||
      state.careLogs.isNotEmpty ||
      state.documents.isNotEmpty ||
      state.vetContacts.isNotEmpty ||
      state.careTasks.isNotEmpty ||
      state.routineBundles.isNotEmpty;

  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => _RestoreDiffDialog(
      bundle: bundle,
      rows: rows,
      hasExistingData: hasExistingData,
    ),
  );
}

class _RestoreDiffDialog extends StatelessWidget {
  final BackupBundle bundle;
  final List<_DiffRow> rows;
  final bool hasExistingData;

  const _RestoreDiffDialog({
    required this.bundle,
    required this.rows,
    required this.hasExistingData,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final dateText =
        DateFormat('MMM d, y • h:mm a').format(bundle.exportedAt.toLocal());

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.compare_arrows_rounded, color: cs.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Restore Backup Preview',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(
                    label: 'v${bundle.appVersion}',
                    icon: Icons.inventory_2_outlined,
                    tone: BadgeTone.info,
                  ),
                  StatusBadge(
                    label: dateText,
                    icon: Icons.schedule_rounded,
                    tone: BadgeTone.neutral,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.65),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Record',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 64,
                            child: Text(
                              'Current',
                              textAlign: TextAlign.end,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 64,
                            child: Text(
                              'Backup',
                              textAlign: TextAlign.end,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    for (var i = 0; i < rows.length; i++) ...[
                      _DiffTableRow(row: rows[i]),
                      if (i < rows.length - 1) const Divider(height: 1),
                    ],
                  ],
                ),
              ),
              if (hasExistingData) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF3E1F1F)
                        : AppColors.coralSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: isDark
                            ? const Color(0xFFF5A0A0)
                            : AppColors.coralAlert,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Replace overwrites your current local data. Merge keeps existing records and adds items from the backup.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? const Color(0xFFF5C2C2)
                                : const Color(0xFF8E2929),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Merge'),
        ),
        FilledButton(
          style: hasExistingData
              ? FilledButton.styleFrom(
                  backgroundColor: AppColors.coralAlert,
                  foregroundColor: Colors.white,
                )
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Replace'),
        ),
      ],
    );
  }
}

class _DiffTableRow extends StatelessWidget {
  final _DiffRow row;

  const _DiffTableRow({required this.row});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final diff = row.backup - row.current;
    final Color backupColor = diff > 0
        ? cs.primary
        : (diff < 0 ? AppColors.coralAlert : cs.onSurface);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              row.label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(
            width: 64,
            child: Text(
              '${row.current}',
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          SizedBox(
            width: 64,
            child: Text(
              '${row.backup}',
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: backupColor,
                fontWeight: diff != 0 ? FontWeight.w700 : FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
