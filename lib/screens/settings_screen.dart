import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/update_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';
import '../widgets/update_dialog.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _roadmap = [
    ('0.1.0-beta.2', 'Foundation: Fresh Personalization Setup, Pets, Meds, Visits, Emergency Card, Auto-Update', true),
    ('0.1.1', 'Local dose & vet appointment notification reminders', false),
    ('0.1.2', 'Vaccinations, weight chart & 10% weight-change dosage alert', false),
    ('0.1.3', 'Symptom & behavior diary with photo notes', false),
    ('0.1.4', 'Vet Visit Prep Checklist & expense tracking breakdown', false),
    ('0.1.5', 'Pet Sitter Handoff Card & local JSON backup/restore', false),
    ('0.2.0', 'Major update: PDF vet health summary & full polish', false),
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
                          'Offline-first Android pet health tracker',
                          style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const StatusBadge(
                    label: 'v${AppConstants.appVersion}',
                    tone: BadgeTone.primary,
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
                    subtitle: Text(
                      availableUpdate.formattedSize.isNotEmpty
                          ? '${availableUpdate.title} • ${availableUpdate.formattedSize}'
                          : availableUpdate.title,
                    ),
                    trailing: FilledButton(
                      onPressed: () => showUpdateDialog(context, availableUpdate),
                      child: const Text('Update'),
                    ),
                  ),
                  const Divider(),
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
                  onTap: state.checkingUpdates
                      ? null
                      : () => _handleCheckUpdates(context),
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
                  subtitle: const Text('Notify for 0.1.x-beta builds as well as stable'),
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
                  subtitle: const Text('Walk through the 5-step intro guide again'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => state.reopenOnboarding(),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.explore_outlined, color: cs.primary),
                  title: const Text('Load Sample Pets'),
                  subtitle: const Text('Adds Milo (dog), Cleo (cat), and Pip (gecko)'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    await state.loadDemoData();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Sample pets, meds, and visits loaded.'),
                        ),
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
                          'This permanently deletes all pets, medications, dose history, and vet visits on this device.',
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
            'Release Roadmap (0.1.0-beta → 0.2.0)',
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
                        color: _roadmap[i].$3 ? cs.primary : null,
                      ),
                    ),
                    subtitle: Text(_roadmap[i].$2),
                    trailing: _roadmap[i].$3
                        ? const StatusBadge(
                            label: 'Current',
                            tone: BadgeTone.success,
                          )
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
