import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/pet.dart';
import '../models/pet_document.dart';
import '../models/symptom_log.dart';

/// Disk usage and orphan summary for a single managed media subfolder.
class FolderStorageStats {
  final String folderName;
  final int fileCount;
  final int totalBytes;
  final int orphanedCount;
  final int orphanedBytes;

  const FolderStorageStats({
    required this.folderName,
    required this.fileCount,
    required this.totalBytes,
    required this.orphanedCount,
    required this.orphanedBytes,
  });

  String get totalSizeLabel => StorageHealthService.formatBytes(totalBytes);
  String get orphanedSizeLabel =>
      StorageHealthService.formatBytes(orphanedBytes);
}

/// Metadata for a single file inside app-owned media folders that is no longer
/// referenced by any saved pet, symptom log, or document record.
class OrphanedFile {
  final String path;
  final String folderName;
  final int sizeBytes;

  const OrphanedFile({
    required this.path,
    required this.folderName,
    required this.sizeBytes,
  });

  String get fileName => p.basename(path);
  String get sizeLabel => StorageHealthService.formatBytes(sizeBytes);
}

/// Snapshot of local app-owned media storage health.
class StorageHealthReport {
  final int totalFiles;
  final int totalBytes;
  final List<FolderStorageStats> folders;
  final List<OrphanedFile> orphanedFiles;

  const StorageHealthReport({
    required this.totalFiles,
    required this.totalBytes,
    required this.folders,
    required this.orphanedFiles,
  });

  int get orphanedCount => orphanedFiles.length;

  int get orphanedBytes =>
      orphanedFiles.fold<int>(0, (sum, file) => sum + file.sizeBytes);

  bool get hasOrphans => orphanedFiles.isNotEmpty;

  String get totalSizeLabel => StorageHealthService.formatBytes(totalBytes);

  String get orphanedSizeLabel =>
      StorageHealthService.formatBytes(orphanedBytes);
}

/// Outcome of deleting orphaned local media files.
class StorageCleanupResult {
  final int deletedCount;
  final int bytesFreed;
  final int failedCount;

  const StorageCleanupResult({
    required this.deletedCount,
    required this.bytesFreed,
    this.failedCount = 0,
  });

  String get bytesFreedLabel => StorageHealthService.formatBytes(bytesFreed);
}

/// Scans app-owned media subfolders, computes disk usage, identifies orphaned
/// files not referenced by current records, and safely cleans them up.
class StorageHealthService {
  static const String petPhotosFolder = 'pet_photos';
  static const String symptomPhotosFolder = 'symptom_photos';
  static const String petDocumentsFolder = 'pet_documents';

  static const List<String> managedFolders = [
    petPhotosFolder,
    symptomPhotosFolder,
    petDocumentsFolder,
  ];

  /// Formats a byte count into a human-readable label (B, KB, MB, GB).
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    if (mb < 1024) return '${mb.toStringAsFixed(1)} MB';
    final gb = mb / 1024;
    return '${gb.toStringAsFixed(2)} GB';
  }

  /// Collects normalized paths currently referenced by pets, symptom logs,
  /// and vault documents.
  static Set<String> collectReferencedPaths({
    required Iterable<Pet> pets,
    required Iterable<SymptomLog> symptomLogs,
    required Iterable<PetDocument> documents,
  }) {
    final referenced = <String>{};

    void addIfPresent(String rawPath) {
      final trimmed = rawPath.trim();
      if (trimmed.isEmpty) return;
      referenced.add(p.normalize(trimmed));
    }

    for (final pet in pets) {
      addIfPresent(pet.photoPath);
    }
    for (final log in symptomLogs) {
      addIfPresent(log.photoPath);
    }
    for (final doc in documents) {
      addIfPresent(doc.filePath);
    }

    return referenced;
  }

  /// Scans `pet_photos`, `symptom_photos`, and `pet_documents` under the
  /// application documents directory (or [baseDir] when supplied).
  static Future<StorageHealthReport> scan({
    required Iterable<Pet> pets,
    required Iterable<SymptomLog> symptomLogs,
    required Iterable<PetDocument> documents,
    Directory? baseDir,
  }) async {
    final rootDir = baseDir ?? await getApplicationDocumentsDirectory();
    final referencedPaths = collectReferencedPaths(
      pets: pets,
      symptomLogs: symptomLogs,
      documents: documents,
    );

    int totalFiles = 0;
    int totalBytes = 0;
    final folderStats = <FolderStorageStats>[];
    final orphanedFiles = <OrphanedFile>[];

    for (final folderName in managedFolders) {
      final folderDir = Directory(p.join(rootDir.path, folderName));
      final normalizedFolder = p.normalize(folderDir.path);
      int folderFiles = 0;
      int folderBytes = 0;
      int folderOrphanCount = 0;
      int folderOrphanBytes = 0;

      if (await folderDir.exists()) {
        try {
          await for (final entity in folderDir.list(
            recursive: true,
            followLinks: false,
          )) {
            if (entity is! File) continue;
            final normalizedPath = p.normalize(entity.path);
            if (!p.isWithin(normalizedFolder, normalizedPath)) continue;

            int size = 0;
            try {
              size = (await entity.stat()).size;
            } catch (_) {
              continue;
            }

            folderFiles++;
            folderBytes += size;

            if (!referencedPaths.contains(normalizedPath)) {
              folderOrphanCount++;
              folderOrphanBytes += size;
              orphanedFiles.add(
                OrphanedFile(
                  path: normalizedPath,
                  folderName: folderName,
                  sizeBytes: size,
                ),
              );
            }
          }
        } catch (_) {
          // Ignore unreadable folders and keep partial stats for remaining dirs.
        }
      }

      totalFiles += folderFiles;
      totalBytes += folderBytes;
      folderStats.add(
        FolderStorageStats(
          folderName: folderName,
          fileCount: folderFiles,
          totalBytes: folderBytes,
          orphanedCount: folderOrphanCount,
          orphanedBytes: folderOrphanBytes,
        ),
      );
    }

    return StorageHealthReport(
      totalFiles: totalFiles,
      totalBytes: totalBytes,
      folders: folderStats,
      orphanedFiles: orphanedFiles,
    );
  }

  /// Safely deletes orphaned files inside managed app subfolders after
  /// re-verifying against current [pets], [symptomLogs], and [documents].
  static Future<StorageCleanupResult> cleanOrphanedFiles({
    required Iterable<Pet> pets,
    required Iterable<SymptomLog> symptomLogs,
    required Iterable<PetDocument> documents,
    Directory? baseDir,
  }) async {
    final rootDir = baseDir ?? await getApplicationDocumentsDirectory();
    final report = await scan(
      pets: pets,
      symptomLogs: symptomLogs,
      documents: documents,
      baseDir: rootDir,
    );

    final allowedRoots = managedFolders
        .map((folder) => p.normalize(p.join(rootDir.path, folder)))
        .toList();

    int deletedCount = 0;
    int bytesFreed = 0;
    int failedCount = 0;

    for (final orphan in report.orphanedFiles) {
      final normalizedPath = p.normalize(orphan.path);
      final isManaged =
          allowedRoots.any((root) => p.isWithin(root, normalizedPath));
      if (!isManaged) continue;

      try {
        final file = File(normalizedPath);
        if (!await file.exists()) continue;
        final size = (await file.stat()).size;
        await file.delete();
        deletedCount++;
        bytesFreed += size;
      } catch (_) {
        failedCount++;
      }
    }

    return StorageCleanupResult(
      deletedCount: deletedCount,
      bytesFreed: bytesFreed,
      failedCount: failedCount,
    );
  }
}
