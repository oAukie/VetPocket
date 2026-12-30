import 'dart:io';

/// Safely removes local app-owned media files when replaced or deleted.
class MediaCleanupService {
  static Future<void> deleteFileIfExists(String path) async {
    if (path.trim().isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
  }

  static Future<void> deleteFilesIfExist(Iterable<String> paths) async {
    for (final path in paths) {
      await deleteFileIfExists(path);
    }
  }
}
