import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/backup_service.dart';
import '../services/storage_health_service.dart';
import '../services/update_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/restore_diff_dialog.dart';
import '../widgets/status_badge.dart';
import '../widgets/today_customize_sheet.dart';
import '../widgets/update_dialog.dart';
import '../widgets/whats_new_sheet.dart';
import 'activity_timeline_screen.dart';
import 'care_tasks_screen.dart';
import 'document_vault_screen.dart';
import 'dose_calendar_screen.dart';
import 'expenses_screen.dart';
import 'food_water_screen.dart';
import 'global_search_screen.dart';
import 'lock_screen.dart';
import 'routines_screen.dart';
import 'sitter_mode_screen.dart';
import 'vet_contacts_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _roadmap = [
    ('0.1.0-beta.2', 'Fresh Personalization, Pets, Meds, Visits, Emergency Card, Auto-Update', true),
    ('0.1.1-beta', 'Local dose, vet visit & low-refill notifications with quiet hours', true),
    ('0.1.2-beta', 'Vaccinations, weight trend chart & 10% weight-change dosage alert', true),
    ('0.1.3-beta', 'Symptom & behavior diary with camera/gallery photo notes', true),
    ('0.1.4-beta', 'Vet Visit Prep Checklist & expense tracking breakdown', true),
    ('0.1.5-beta', 'Pet Sitter Handoff Card & local JSON backup/restore', true),
    ('0.2.0-beta', 'Major beta update: PDF vet health summary, heatmap, search & polish', true),
    ('0.2.1-beta', 'Food & water refill tracker, meal amounts, repeat & pantry stock', true),
    ('0.2.2-beta', 'Daily feeding & water goals + meal reminder notifications', true),
    ('0.2.3-beta', 'Appetite/hydration shift alerts & auto vet prep link', true),
    ('0.2.4-beta', 'Pantry bag cost-per-day calculator & expense auto-sync', true),
    ('0.2.5-beta', 'Potty, litter box & habitat/tank maintenance log', true),
    ('0.3.0-beta', 'Major beta update: Custom app icon, nutrition PDF & sitter meal card', true),
    ('0.3.1-beta', 'Permanent release signing for seamless in-place APK updates', true),
    ('0.3.2-beta', 'Real pet photos & avatars (camera/gallery, emoji fallback)', true),
    ('0.3.3-beta', 'Notification quick actions (Mark Given, Snooze, Fed) & pet mute', true),
    ('0.3.4-beta', 'Offline document vault for lab PDFs, vaccines & receipts', true),
    ('0.3.5-beta', 'Android home screen widget & long-press app shortcuts', true),
    ('0.3.6-beta', 'Monthly expense charts, budget alerts & CSV export', true),
    ('0.4.0-beta', 'Major beta update: Activity timeline, backup reminders & PIN lock', true),
    ('0.4.1-beta', 'Biometric unlock, auto-lock timer, instant undo & edit past logs', true),
    ('0.4.2-beta', 'Flexible med schedules, dose calendar, Skip Today & travel shift', true),
    ('0.4.3-beta', 'Sitter Mode, PDF care pack & one-tap routine bundles', true),
    ('0.4.4-beta', 'Vet clinic contacts directory & refill/vet message templates', true),
    ('0.4.5-beta', 'Recurring care tasks, milestones & interactive widget buttons', true),
    ('0.5.0-beta', 'Major beta update: Custom Today, pet switcher, ZIP backup, search & R8', true),
    ('0.5.1-beta', 'Edit any past meal, water & care log with universal Undo', true),
    ('0.5.2-beta', 'Floating + Speed Dial & one-tap Repeat Last Meal on Today', true),
    ('0.5.3-beta', 'Adherence streaks & auto-collapsing Done today list', true),
    ('0.5.4-beta', 'Live pantry days-left chip & one-tap Restock to Expenses', true),
    ('0.5.5-beta', 'Live per-pet accent color theme & Compact list density', true),
    ('0.6.0-beta', 'Major beta update: Split arm64-v8a APKs, Widget v2, Restore Diff & What\'s New', true),
    ('0.6.1-beta', 'Targeted SQLite reloads & deleteWeightLog pet weight sync fix', true),
    ('0.6.2-beta', 'O(1) lookup maps, memoized alerts & cached DPR thumbnail decoding', true),
    ('0.6.3-beta', 'Audit hardening: startup DB race, atomic restores & dark-mode fixes', true),
    ('0.6.4-beta', 'Async isolate backup codecs, SQLite VACUUM & Storage Health tool', true),
    ('0.6.5-beta', 'Species-smart care task presets & 360px narrow-phone layout polish', true),
    ('0.7.0-beta', 'Major beta update: Full light/dark screen smoke suite (69/69 tests)', true),
  ];

  Future<void> _handleCheckUpdates(BuildContext context) async {
    final state = context.read<AppState>();
    final result = await state.checkForUpdates(respectCooldown: false);
    if (!context.mounted || result == null) return;
    if (result.status == UpdateCheckStatus.updateAvailable &&
        result.update != null) {
      await showUpdateDialog(context, result.update!);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    }
  }

  Future<void> _showPersonalizeDialog(BuildContext context) async {
    final state = context.read<AppState>();
    final nameCtrl = TextEditingController(text: state.ownerName);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your Name'),
        content: TextField(
          controller: nameCtrl,
          textCapitalization: TextCapitalization.words,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'What should VetPocket call you?',
            hintText: 'e.g., Alex',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await state.setOwnerProfile(
                name: nameCtrl.text,
                usePounds: state.usePounds,
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
  }

  Future<void> _showUpdateSourceDialog(BuildContext context) async {
    final state = context.read<AppState>();
    final tokenCtrl = TextEditingController(text: state.githubUpdateToken);
    final feedCtrl = TextEditingController(text: state.customUpdateFeedUrl);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Source Settings'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Default repo: ${AppConstants.githubRepo}\n'
                'Because this repo is private, paste a read-only GitHub token (or switch the repo to public) so VetPocket can check & download APKs automatically.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: tokenCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'GitHub Read-Only Token (opt.)',
                  hintText: 'github_pat_...',
                  prefixIcon: Icon(Icons.key_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: feedCtrl,
                decoration: const InputDecoration(
                  labelText: 'Custom JSON Feed URL (opt.)',
                  hintText: 'https://.../latest.json',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await state.setUpdateSource(
                githubToken: tokenCtrl.text,
                customFeedUrl: feedCtrl.text,
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    tokenCtrl.dispose();
    feedCtrl.dispose();
  }

  Future<void> _exportBackup(BuildContext context) async {
    try {
      final state = context.read<AppState>();
      final bundle = state.buildBackupBundle();
      await BackupService.exportAndShare(bundle);
      await state.markBackupCompleted();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _exportZipBackup(BuildContext context) async {
    try {
      final state = context.read<AppState>();
      final bundle = state.buildBackupBundle();
      await BackupService.exportZipAndShare(bundle);
      await state.markBackupCompleted();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ZIP export failed: $e')),
        );
      }
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    try {
      final bundle = await BackupService.pickAndReadBackup();
      if (bundle == null || !context.mounted) return;
      final replace = await showRestoreDiffDialog(context, bundle: bundle);
      if (replace == null || !context.mounted) return;
      await context.read<AppState>().restoreFromBackup(
            bundle,
            replaceExisting: replace,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restored ${bundle.totalRecords} records!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e')),
        );
      }
    }
  }

  String _formatHour(int h) {
    final suffix = h >= 12 ? 'PM' : 'AM';
    final display = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$display:00 $suffix';
  }

  Future<void> _showStorageHealthDialog(BuildContext context) async {
    final state = context.read<AppState>();
    StorageHealthReport? report;
    int dbBytes = 0;
    bool busy = true;
    bool started = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          Future<void> load() async {
            final nextReport = await StorageHealthService.scan(
              pets: state.pets,
              symptomLogs: state.symptomLogs,
              documents: state.documents,
            );
            final nextDbBytes = await state.getDatabaseSizeBytes();
            if (ctx.mounted) {
              setLocal(() {
                report = nextReport;
                dbBytes = nextDbBytes;
                busy = false;
              });
            }
          }

          if (!started) {
            started = true;
            Future.microtask(load);
          }

          final r = report;
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.cleaning_services_outlined, size: 22),
                SizedBox(width: 8),
                Text('Storage Health'),
              ],
            ),
            content: r == null
                ? const SizedBox(
                    height: 96,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SQLite database: ${StorageHealthService.formatBytes(dbBytes)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'App media files: ${r.totalFiles} files (${r.totalSizeLabel})',
                        ),
                        const SizedBox(height: 10),
                        for (final folder in r.folders)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• ${folder.folderName}: ${folder.fileCount} files (${folder.totalSizeLabel})'
                              '${folder.orphanedCount > 0 ? ' — ${folder.orphanedCount} unused (${folder.orphanedSizeLabel})' : ''}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        const SizedBox(height: 10),
                        Text(
                          r.hasOrphans
                              ? 'Found ${r.orphanedCount} unused file${r.orphanedCount == 1 ? '' : 's'} (${r.orphanedSizeLabel}) safe to remove.'
                              : 'All media files are cleanly linked — no unused files found.',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: r.hasOrphans
                                ? AppColors.amberWarn
                                : AppColors.mintSuccess,
                          ),
                        ),
                      ],
                    ),
                  ),
            actions: [
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        setLocal(() => busy = true);
                        final freed = await state.optimizeDatabase();
                        await load();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                freed > 0
                                    ? 'Database compacted — freed ${StorageHealthService.formatBytes(freed)}.'
                                    : 'Database is already compact.',
                              ),
                            ),
                          );
                        }
                      },
                child: const Text('Optimize DB'),
              ),
              if (r != null && r.hasOrphans)
                FilledButton(
                  onPressed: busy
                      ? null
                      : () async {
                          setLocal(() => busy = true);
                          final result = await StorageHealthService.cleanOrphanedFiles(
                            pets: state.pets,
                            symptomLogs: state.symptomLogs,
                            documents: state.documents,
                          );
                          PetAvatar.clearCache();
                          await load();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Removed ${result.deletedCount} unused file${result.deletedCount == 1 ? '' : 's'} (${result.bytesFreedLabel}).',
                                ),
                              ),
                            );
                          }
                        },
                  child: const Text('Clean Unused'),
                ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final availableUpdate = state.availableUpdate;
    final lastCheckText = state.lastUpdateCheck != null
        ? 'Last checked ${DateFormat('MMM d, h:mm a').format(state.lastUpdateCheck!)}'
        : 'Not checked yet';

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.pets_rounded, color: cs.primary, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          AppConstants.appName,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Complete offline pet health companion',
                          style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const StatusBadge(
                    label: 'v${AppConstants.appVersion}',
                    tone: BadgeTone.success,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Personalization',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.person_outline_rounded, color: cs.primary),
                  title: const Text('Your Name'),
                  subtitle: Text(
                    state.ownerName.isNotEmpty
                        ? state.ownerName
                        : 'Tap to personalize your greeting',
                  ),
                  trailing: const Icon(Icons.edit_outlined, size: 20),
                  onTap: () => _showPersonalizeDialog(context),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Icon(Icons.monitor_weight_outlined, color: cs.primary),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'Weight Unit',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                        ),
                      ),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: true, label: Text('lb')),
                          ButtonSegment(value: false, label: Text('kg')),
                        ],
                        selected: {state.usePounds},
                        onSelectionChanged: (sel) => state.setOwnerProfile(
                          name: state.ownerName,
                          usePounds: sel.first,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Reminders & Notifications (v0.1.1-beta)',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: state.remindersEnabled,
                  onChanged: (v) => state.setReminderSettings(enabled: v),
                  title: const Text('Local reminders'),
                  subtitle: const Text('Daily dose times, 24h/2h vet visits & low refills'),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.bedtime_outlined, color: cs.primary),
                  title: const Text('Quiet Hours'),
                  subtitle: Text(
                    '${_formatHour(state.quietStartHour)} – ${_formatHour(state.quietEndHour)}',
                  ),
                  trailing: const Icon(Icons.schedule_rounded, size: 20),
                  onTap: () async {
                    final start = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(hour: state.quietStartHour, minute: 0),
                      helpText: 'Quiet hours start',
                    );
                    if (start == null || !context.mounted) return;
                    final end = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(hour: state.quietEndHour, minute: 0),
                      helpText: 'Quiet hours end',
                    );
                    if (end == null) return;
                    await state.setReminderSettings(
                      enabled: state.remindersEnabled,
                      quietStartHour: start.hour,
                      quietEndHour: end.hour,
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.notifications_active_outlined, color: cs.primary),
                  title: const Text('Send Test Notification'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    await state.sendTestReminder();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Test notification sent!')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'App Updates',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                if (availableUpdate != null) ...[
                  ListTile(
                    leading: const Icon(
                      Icons.system_update_rounded,
                      color: AppColors.mintSuccess,
                    ),
                    title: Text(
                      'Update Ready: ${availableUpdate.tagName}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: FilledButton(
                      onPressed: () => showUpdateDialog(context, availableUpdate),
                      child: const Text('Update'),
                    ),
                  ),
                  const Divider(),
                ],
                if (state.lastUpdateResult?.status ==
                    UpdateCheckStatus.authRequired) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                    child: Builder(
                      builder: (ctx) {
                        final isDark = Theme.of(ctx).brightness == Brightness.dark;
                        final titleColor =
                            isDark ? const Color(0xFFF6BE7D) : const Color(0xFF8C4C0E);
                        final bodyColor =
                            isDark ? const Color(0xFFF4D1A6) : const Color(0xFF7D4510);
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF3E2D16) : AppColors.amberSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.amberWarn.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.lock_outline_rounded,
                                      color: AppColors.amberWarn, size: 18),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Private GitHub Repo Setup',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: titleColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'oAukie/VetPocket is private, so GitHub blocks unauthenticated update checks. Either add a read-only fine-grained token below (Contents: Read-only), or make the repo public for zero-setup auto-updates.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: bodyColor,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: () => _showUpdateSourceDialog(context),
                                  icon: const Icon(Icons.key_rounded, size: 16),
                                  label: const Text('Set Up Token'),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
                ListTile(
                  leading: state.checkingUpdates
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : Icon(Icons.refresh_rounded, color: cs.primary),
                  title: const Text('Check for Updates'),
                  subtitle: Text(
                    state.checkingUpdates ? 'Checking GitHub Releases...' : lastCheckText,
                  ),
                  trailing: state.checkingUpdates
                      ? null
                      : const StatusBadge(
                          label: 'v${AppConstants.appVersion}',
                          tone: BadgeTone.neutral,
                        ),
                  onTap: state.checkingUpdates ? null : () => _handleCheckUpdates(context),
                ),
                const Divider(),
                SwitchListTile(
                  value: state.autoCheckUpdates,
                  onChanged: (v) => state.setAutoCheckUpdates(v),
                  title: const Text('Auto-check on launch'),
                  subtitle: const Text('Silently checks once every 6 hours'),
                ),
                const Divider(),
                SwitchListTile(
                  value: state.includePreReleases,
                  onChanged: (v) => state.setIncludePreReleases(v),
                  title: const Text('Include beta pre-releases'),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.tune_rounded, color: cs.primary),
                  title: const Text('Update Source & Private Token'),
                  subtitle: Text(
                    state.customUpdateFeedUrl.isNotEmpty
                        ? 'Custom feed configured'
                        : (state.githubUpdateToken.isNotEmpty
                            ? '${AppConstants.githubRepo} (token saved)'
                            : AppConstants.githubRepo),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showUpdateSourceDialog(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Backup, Expenses & Tools',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.search_rounded, color: cs.primary),
                  title: const Text('Global Search'),
                  subtitle: const Text('Search pets, meds, visits, notes & vault docs'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const GlobalSearchScreen()),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.dashboard_customize_outlined, color: cs.primary),
                  title: const Text('Customize Today Dashboard'),
                  subtitle: const Text('Show, hide, or reorder Today cards'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showTodayCustomizeSheet(context),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.playlist_add_check_rounded, color: cs.primary),
                  title: const Text('One-Tap Routine Bundles'),
                  subtitle: Text('${state.routineBundles.length} saved routines'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RoutinesScreen()),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.badge_outlined, color: cs.primary),
                  title: const Text('Pet Sitter Mode'),
                  subtitle: const Text('Focused care view & PDF care pack'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SitterModeScreen()),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.contact_phone_outlined, color: cs.primary),
                  title: const Text('Vet & Care Contacts'),
                  subtitle: Text('${state.vetContacts.length} saved contacts'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const VetContactsScreen()),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.task_alt_rounded, color: cs.primary),
                  title: const Text('Care Tasks & Milestones'),
                  subtitle: Text('${state.careTasks.length} tasks & milestones'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CareTasksScreen()),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.calendar_month_outlined, color: cs.primary),
                  title: const Text('Dose Calendar'),
                  subtitle: const Text('Monthly given, skipped & missed view'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const DoseCalendarScreen()),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.folder_outlined, color: cs.primary),
                  title: const Text('Offline Document Vault'),
                  subtitle: Text('${state.documents.length} saved files'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const DocumentVaultScreen()),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.timeline_rounded, color: cs.primary),
                  title: const Text('Unified Activity Timeline'),
                  subtitle: const Text('Meds, meals, care, health, visits & docs'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ActivityTimelineScreen()),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.restaurant_rounded, color: cs.primary),
                  title: const Text('Food & Water Tracker'),
                  subtitle: Text(
                    '${state.todayFeedings.length} meals • ${state.todayWaterRefills.length} water refills today',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FoodWaterScreen()),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.payments_outlined, color: cs.primary),
                  title: const Text('Expense Breakdown'),
                  subtitle: Text('Total tracked: \$${state.totalSpending.toStringAsFixed(2)}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(
                    Icons.folder_zip_outlined,
                    color: state.isBackupOverdue ? AppColors.amberWarn : cs.primary,
                  ),
                  title: const Text('Full Media Backup (.zip)'),
                  subtitle: const Text('Bundles JSON data + photos & vault files'),
                  trailing: state.isBackupOverdue
                      ? const StatusBadge(label: 'Due', tone: BadgeTone.warning)
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: () => _exportZipBackup(context),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.upload_file_outlined, color: cs.primary),
                  title: const Text('Export JSON Backup (Data Only)'),
                  subtitle: Text(
                    state.lastBackupAt == null
                        ? 'Save or share all pet records to a local file'
                        : 'Last backup: ${DateFormat('MMM d, y').format(state.lastBackupAt!)}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _exportBackup(context),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.download_for_offline_outlined, color: cs.primary),
                  title: const Text('Restore Backup (.json or .zip)'),
                  subtitle: const Text('Import records and photos from another phone'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _restoreBackup(context),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.cleaning_services_outlined, color: cs.primary),
                  title: const Text('Storage Health & Optimize'),
                  subtitle: const Text('Scan unused media files & compact SQLite database'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showStorageHealthDialog(context),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Icon(Icons.event_repeat_rounded, color: cs.primary),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'Backup Reminder',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                        ),
                      ),
                      DropdownButton<int>(
                        value: const [0, 7, 14, 30].contains(state.backupReminderDays)
                            ? state.backupReminderDays
                            : 30,
                        underline: const SizedBox.shrink(),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('Off')),
                          DropdownMenuItem(value: 7, child: Text('7 days')),
                          DropdownMenuItem(value: 14, child: Text('14 days')),
                          DropdownMenuItem(value: 30, child: Text('30 days')),
                        ],
                        onChanged: (v) {
                          if (v != null) state.setBackupReminderDays(v);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Privacy & App Lock',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: state.appLockEnabled,
                  onChanged: (enable) async {
                    if (enable) {
                      await showSetupPinDialog(context);
                    } else {
                      await state.disableAppLock();
                    }
                  },
                  secondary: Icon(Icons.lock_outline_rounded, color: cs.primary),
                  title: const Text('PIN App Lock'),
                  subtitle: const Text('Require a 4–8 digit PIN when VetPocket launches'),
                ),
                if (state.appLockEnabled) ...[
                  const Divider(),
                  SwitchListTile(
                    value: state.biometricEnabled,
                    onChanged: (v) => state.setBiometricEnabled(v),
                    secondary: Icon(Icons.fingerprint_rounded, color: cs.primary),
                    title: const Text('Biometric Unlock'),
                    subtitle: const Text('Use fingerprint or face alongside your PIN'),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        Icon(Icons.timer_outlined, color: cs.primary),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Text(
                            'Auto-Lock Timer',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                          ),
                        ),
                        DropdownButton<int>(
                          value: const [-1, 0, 60, 300].contains(state.autoLockSeconds)
                              ? state.autoLockSeconds
                              : -1,
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(value: -1, child: Text('Manual only')),
                            DropdownMenuItem(value: 0, child: Text('Immediately')),
                            DropdownMenuItem(value: 60, child: Text('1 minute')),
                            DropdownMenuItem(value: 300, child: Text('5 minutes')),
                          ],
                          onChanged: (v) {
                            if (v != null) state.setAutoLockSeconds(v);
                          },
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: Icon(Icons.password_rounded, color: cs.primary),
                    title: const Text('Change PIN'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showSetupPinDialog(context),
                  ),
                  const Divider(),
                  ListTile(
                    leading: Icon(Icons.lock_rounded, color: cs.primary),
                    title: const Text('Lock App Now'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => state.lockNow(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Appearance',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('System'),
                    icon: Icon(Icons.brightness_auto_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Dark'),
                    icon: Icon(Icons.dark_mode_rounded, size: 18),
                  ),
                ],
                selected: {state.themeMode},
                onSelectionChanged: (sel) => state.setThemeMode(sel.first),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: state.compactDensity,
                  onChanged: (v) => state.setCompactDensity(v),
                  secondary: Icon(Icons.view_agenda_outlined, color: cs.primary),
                  title: const Text('Compact list density'),
                  subtitle: const Text('Tighter spacing for multi-pet households'),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.auto_awesome_outlined, color: cs.primary),
                  title: const Text("What's New in v${AppConstants.appVersion}"),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showWhatsNewSheet(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Help & Data',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.school_outlined, color: cs.primary),
                  title: const Text('Replay Onboarding Tutorial'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => state.reopenOnboarding(),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.explore_outlined, color: cs.primary),
                  title: const Text('Load Sample Pets (Optional Demo)'),
                  subtitle: const Text('Adds demo pets Milo, Cleo & Pip for testing'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    await state.loadDemoData();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Sample pets loaded.')),
                      );
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.delete_forever_outlined,
                    color: AppColors.coralAlert,
                  ),
                  title: const Text('Clear All Local Data'),
                  subtitle: Text(
                    '${state.pets.length} pets • ${state.medications.length} meds • ${state.vetVisits.length} visits',
                  ),
                  onTap: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Clear all data?'),
                        content: const Text(
                          'This permanently deletes all pets, medications, vaccines, weights, symptoms, visits, and expenses on this device.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.coralAlert,
                            ),
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: const Text('Clear All'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true && context.mounted) {
                      await state.resetAllData();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('All local data cleared.')),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Release Roadmap (Beta: 0.1.0-beta → 0.7.0-beta)',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (int i = 0; i < _roadmap.length; i++) ...[
                  ListTile(
                    dense: true,
                    leading: Icon(
                      _roadmap[i].$3
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: _roadmap[i].$3
                          ? AppColors.mintSuccess
                          : cs.onSurfaceVariant,
                      size: 20,
                    ),
                    title: Text(
                      'v${_roadmap[i].$1}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _roadmap[i].$1 == AppConstants.appVersion
                            ? cs.primary
                            : null,
                      ),
                    ),
                    subtitle: Text(_roadmap[i].$2),
                    trailing: _roadmap[i].$1 == AppConstants.appVersion
                        ? const StatusBadge(label: 'Current', tone: BadgeTone.success)
                        : null,
                  ),
                  if (i < _roadmap.length - 1) const Divider(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
