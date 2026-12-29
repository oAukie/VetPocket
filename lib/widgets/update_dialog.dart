import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/update_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'status_badge.dart';

String formatReleaseNotes(String raw) {
  return raw
      .replaceAll('**', '')
      .replaceAll('`', '')
      .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
      .trim();
}

Future<void> showUpdateDialog(BuildContext context, UpdateInfo update) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _UpdateDialog(update: update),
  );
}

class _UpdateDialog extends StatefulWidget {
  final UpdateInfo update;

  const _UpdateDialog({required this.update});

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _downloading = false;
  double? _progress;
  String _statusText = '';
  String? _error;

  Future<void> _downloadAndInstall() async {
    if (_downloading) return;
    final state = context.read<AppState>();
    setState(() {
      _downloading = true;
      _progress = 0;
      _error = null;
      _statusText = 'Starting download...';
    });

    try {
      await state.downloadAndInstallUpdate(
        widget.update,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            if (total > 0) {
              _progress = (received / total).clamp(0.0, 1.0);
              final pct = (_progress! * 100).round();
              final recMb = (received / (1024 * 1024)).toStringAsFixed(1);
              final totMb = (total / (1024 * 1024)).toStringAsFixed(1);
              _statusText = 'Downloading... $pct% ($recMb / $totMb MB)';
            } else {
              _progress = null;
              final recMb = (received / (1024 * 1024)).toStringAsFixed(1);
              _statusText = 'Downloading... $recMb MB';
            }
          });
        },
      );
      if (mounted) {
        setState(() {
          _downloading = false;
          _statusText = 'Installer opened. Follow the prompt to update.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _downloading = false;
          _error = e.toString();
          _statusText = '';
        });
      }
    }
  }

  Future<void> _openInBrowser() async {
    final url = widget.update.htmlUrl.isNotEmpty
        ? widget.update.htmlUrl
        : widget.update.apkDownloadUrl;
    if (url.isEmpty) return;
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final u = widget.update;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.system_update_rounded, color: cs.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Update Available',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                StatusBadge(
                  label: 'v${AppConstants.appVersion} → ${u.tagName}',
                  tone: BadgeTone.primary,
                ),
                if (u.formattedSize.isNotEmpty)
                  StatusBadge(
                    label: u.formattedSize,
                    tone: BadgeTone.info,
                  ),
                if (u.isPreRelease)
                  const StatusBadge(
                    label: 'Beta',
                    tone: BadgeTone.warning,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              u.title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            if (u.notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  formatReleaseNotes(u.notes),
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ),
            ],
            if (_downloading || _statusText.isNotEmpty) ...[
              const SizedBox(height: 14),
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 6),
              Text(
                _statusText,
                style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(
                  color: AppColors.coralAlert,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (!_downloading)
          TextButton(
            onPressed: _openInBrowser,
            child: const Text('Open Page'),
          ),
        if (!_downloading)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Later'),
          ),
        FilledButton.icon(
          onPressed: _downloading ? null : _downloadAndInstall,
          icon: const Icon(Icons.download_rounded, size: 18),
          label: Text(_downloading ? 'Downloading...' : 'Download & Install'),
        ),
      ],
    );
  }
}
