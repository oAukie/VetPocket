import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../theme/app_theme.dart';

/// Semantic version parser that correctly orders pre-release tags
/// (e.g., 0.1.0-beta < 0.1.0 < 0.1.1 < 0.1.5 < 0.2.0).
class AppVersion implements Comparable<AppVersion> {
  final int major;
  final int minor;
  final int patch;
  final String preRelease; // e.g., "beta", "beta.2", "" for stable

  const AppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.preRelease = '',
  });

  static AppVersion? tryParse(String raw) {
    var cleaned = raw.trim();
    if (cleaned.toLowerCase().startsWith('v')) {
      cleaned = cleaned.substring(1);
    }
    // Strip build metadata (+123)
    final plusIndex = cleaned.indexOf('+');
    if (plusIndex != -1) {
      cleaned = cleaned.substring(0, plusIndex);
    }
    String pre = '';
    final dashIndex = cleaned.indexOf('-');
    if (dashIndex != -1) {
      pre = cleaned.substring(dashIndex + 1).trim();
      cleaned = cleaned.substring(0, dashIndex).trim();
    }
    final parts = cleaned.split('.');
    if (parts.isEmpty || parts.length > 3) return null;
    final major = int.tryParse(parts[0]);
    final minor = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    final patch = parts.length > 2 ? int.tryParse(parts[2]) : 0;
    if (major == null || minor == null || patch == null) return null;
    return AppVersion(major: major, minor: minor, patch: patch, preRelease: pre);
  }

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    // Stable release (empty preRelease) is newer than any pre-release
    if (preRelease.isEmpty && other.preRelease.isNotEmpty) return 1;
    if (preRelease.isNotEmpty && other.preRelease.isEmpty) return -1;
    return preRelease.compareTo(other.preRelease);
  }

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  String toString() =>
      preRelease.isEmpty ? '$major.$minor.$patch' : '$major.$minor.$patch-$preRelease';
}

class UpdateInfo {
  final String tagName;
  final AppVersion version;
  final String title;
  final String notes;
  final String htmlUrl;
  final String apkDownloadUrl;
  final String apkAssetApiUrl;
  final String apkFileName;
  final int? apkSizeBytes;
  final DateTime? publishedAt;
  final bool isPreRelease;

  const UpdateInfo({
    required this.tagName,
    required this.version,
    required this.title,
    required this.notes,
    required this.htmlUrl,
    required this.apkDownloadUrl,
    required this.apkAssetApiUrl,
    required this.apkFileName,
    this.apkSizeBytes,
    this.publishedAt,
    this.isPreRelease = false,
  });

  String get formattedSize {
    if (apkSizeBytes == null || apkSizeBytes! <= 0) return '';
    final mb = apkSizeBytes! / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

enum UpdateCheckStatus {
  updateAvailable,
  upToDate,
  authRequired,
  error,
}

class UpdateCheckResult {
  final UpdateCheckStatus status;
  final UpdateInfo? update;
  final String message;
  final DateTime checkedAt;

  const UpdateCheckResult({
    required this.status,
    this.update,
    required this.message,
    required this.checkedAt,
  });
}

class UpdateService {
  final http.Client _client;

  UpdateService({http.Client? client}) : _client = client ?? http.Client();

  /// Checks GitHub Releases (default: oAukie/VetPocket) for a newer APK.
  ///
  /// For private repositories, pass an optional read-only GitHub token.
  /// Also supports a custom JSON update feed URL containing:
  /// `{ "tag_name": "v0.1.1", "name": "...", "body": "...", "apk_url": "..." }`.
  Future<UpdateCheckResult> checkForUpdates({
    String currentVersionRaw = AppConstants.appVersion,
    String githubRepo = AppConstants.githubRepo,
    String githubToken = '',
    String customFeedUrl = '',
    bool includePreReleases = true,
  }) async {
    final now = DateTime.now();
    final current = AppVersion.tryParse(currentVersionRaw) ??
        const AppVersion(major: 0, minor: 1, patch: 0, preRelease: 'beta');

    try {
      if (customFeedUrl.trim().isNotEmpty) {
        return await _checkCustomFeed(
          current: current,
          feedUrl: customFeedUrl.trim(),
          checkedAt: now,
        );
      }

      final uri = Uri.parse(
        'https://api.github.com/repos/$githubRepo/releases?per_page=10',
      );
      final headers = <String, String>{
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
        if (githubToken.trim().isNotEmpty)
          'Authorization': 'Bearer ${githubToken.trim()}',
      };

      final resp = await _client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode == 401 || resp.statusCode == 403) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.authRequired,
          message:
              'GitHub rejected the token or access is restricted. Add a valid read-only token in Settings → App Updates.',
          checkedAt: now,
        );
      }
      if (resp.statusCode == 404) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.authRequired,
          message:
              'Repository "$githubRepo" appears private or has no releases yet. Add a read-only GitHub token in Settings → App Updates (or switch the repo to public).',
          checkedAt: now,
        );
      }
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.error,
          message: 'Update server returned HTTP ${resp.statusCode}.',
          checkedAt: now,
        );
      }

      final decoded = jsonDecode(resp.body);
      if (decoded is! List) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.error,
          message: 'Unexpected response format from GitHub Releases.',
          checkedAt: now,
        );
      }

      final candidate = pickNewestRelease(
        releases: decoded.whereType<Map<String, dynamic>>().toList(),
        current: current,
        includePreReleases: includePreReleases,
      );

      if (candidate == null) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.upToDate,
          message: 'You are on the latest version (v$current).',
          checkedAt: now,
        );
      }

      return UpdateCheckResult(
        status: UpdateCheckStatus.updateAvailable,
        update: candidate,
        message: 'Update available: v${candidate.version}',
        checkedAt: now,
      );
    } on SocketException {
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        message: 'No internet connection. VetPocket still works offline!',
        checkedAt: now,
      );
    } catch (e) {
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        message: 'Could not check for updates: $e',
        checkedAt: now,
      );
    }
  }

  /// Pure helper for parsing GitHub Releases payloads and selecting the newest
  /// compatible APK release newer than [current].
  static UpdateInfo? pickNewestRelease({
    required List<Map<String, dynamic>> releases,
    required AppVersion current,
    bool includePreReleases = true,
  }) {
    UpdateInfo? best;
    for (final raw in releases) {
      if (raw['draft'] == true) continue;
      final isPre = raw['prerelease'] == true;
      if (isPre && !includePreReleases) continue;

      final tag = (raw['tag_name'] as String?)?.trim() ?? '';
      final parsed = AppVersion.tryParse(tag);
      if (parsed == null || !parsed.isNewerThan(current)) continue;

      final assets = (raw['assets'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .toList() ??
          const [];
      Map<String, dynamic>? apkAsset;
      Map<String, dynamic>? fallbackApk;
      for (final a in assets) {
        final name = ((a['name'] as String?) ?? '').toLowerCase();
        if (!name.endsWith('.apk')) continue;
        if (name.contains('arm64-v8a')) {
          apkAsset = a;
          break;
        }
        fallbackApk ??= a;
      }
      apkAsset ??= fallbackApk;
      if (apkAsset == null) continue;

      final info = UpdateInfo(
        tagName: tag,
        version: parsed,
        title: ((raw['name'] as String?)?.trim().isNotEmpty == true)
            ? (raw['name'] as String).trim()
            : 'VetPocket $tag',
        notes: ((raw['body'] as String?) ?? '').trim(),
        htmlUrl: (raw['html_url'] as String?) ?? '',
        apkDownloadUrl: (apkAsset['browser_download_url'] as String?) ?? '',
        apkAssetApiUrl: (apkAsset['url'] as String?) ?? '',
        apkFileName: (apkAsset['name'] as String?) ?? 'VetPocket-$tag.apk',
        apkSizeBytes: (apkAsset['size'] as num?)?.toInt(),
        publishedAt: raw['published_at'] != null
            ? DateTime.tryParse(raw['published_at'] as String)
            : null,
        isPreRelease: isPre,
      );

      if (best == null || info.version.isNewerThan(best.version)) {
        best = info;
      }
    }
    return best;
  }

  Future<UpdateCheckResult> _checkCustomFeed({
    required AppVersion current,
    required String feedUrl,
    required DateTime checkedAt,
  }) async {
    final resp = await _client
        .get(Uri.parse(feedUrl))
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        message: 'Custom update feed returned HTTP ${resp.statusCode}.',
        checkedAt: checkedAt,
      );
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final tag = (data['tag_name'] as String?)?.trim() ??
        (data['version'] as String?)?.trim() ??
        '';
    final parsed = AppVersion.tryParse(tag);
    final apkUrl = (data['apk_url'] as String?)?.trim() ?? '';
    if (parsed == null || apkUrl.isEmpty) {
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        message: 'Custom feed must include "version" (or "tag_name") and "apk_url".',
        checkedAt: checkedAt,
      );
    }
    if (!parsed.isNewerThan(current)) {
      return UpdateCheckResult(
        status: UpdateCheckStatus.upToDate,
        message: 'You are on the latest version (v$current).',
        checkedAt: checkedAt,
      );
    }
    return UpdateCheckResult(
      status: UpdateCheckStatus.updateAvailable,
      update: UpdateInfo(
        tagName: tag,
        version: parsed,
        title: ((data['name'] as String?)?.trim().isNotEmpty == true)
            ? (data['name'] as String).trim()
            : 'VetPocket $tag',
        notes: ((data['body'] as String?) ?? (data['notes'] as String?) ?? '').trim(),
        htmlUrl: (data['html_url'] as String?) ?? apkUrl,
        apkDownloadUrl: apkUrl,
        apkAssetApiUrl: '',
        apkFileName: 'VetPocket-$tag.apk',
        apkSizeBytes: (data['size'] as num?)?.toInt(),
        isPreRelease: parsed.preRelease.isNotEmpty,
      ),
      message: 'Update available: v$parsed',
      checkedAt: checkedAt,
    );
  }

  /// Downloads the APK with progress updates and opens Android's package installer.
  Future<String> downloadAndInstallApk({
    required UpdateInfo update,
    String githubToken = '',
    void Function(int received, int total)? onProgress,
  }) async {
    final useApiAsset =
        githubToken.trim().isNotEmpty && update.apkAssetApiUrl.isNotEmpty;
    final url = useApiAsset ? update.apkAssetApiUrl : update.apkDownloadUrl;
    if (url.isEmpty) {
      throw StateError('No APK download URL found for ${update.tagName}.');
    }

    final req = http.Request('GET', Uri.parse(url));
    if (useApiAsset) {
      req.headers['Authorization'] = 'Bearer ${githubToken.trim()}';
      req.headers['Accept'] = 'application/octet-stream';
    }

    final streamed = await _client.send(req).timeout(const Duration(minutes: 5));
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw HttpException(
        'Download failed (HTTP ${streamed.statusCode}).',
        uri: Uri.parse(url),
      );
    }

    final dir = await getTemporaryDirectory();
    final safeName = update.apkFileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final filePath = p.join(dir.path, safeName);
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }

    final sink = file.openWrite();
    final total = streamed.contentLength ?? update.apkSizeBytes ?? 0;
    int received = 0;

    try {
      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }

    final result = await OpenFilex.open(
      filePath,
      type: 'application/vnd.android.package-archive',
    );
    if (result.type != ResultType.done) {
      throw StateError(
        result.message.isNotEmpty
            ? result.message
            : 'Could not launch Android package installer.',
      );
    }
    return filePath;
  }
}
