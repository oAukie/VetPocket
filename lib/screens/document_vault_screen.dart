import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/pet_document.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/pet_avatar.dart';
import '../widgets/status_badge.dart';

class DocumentVaultScreen extends StatefulWidget {
  final String? petId;

  const DocumentVaultScreen({super.key, this.petId});

  @override
  State<DocumentVaultScreen> createState() => _DocumentVaultScreenState();
}

class _DocumentVaultScreenState extends State<DocumentVaultScreen> {
  static const List<String> _allowedExtensions = [
    'pdf',
    'png',
    'jpg',
    'jpeg',
    'webp',
    'txt',
  ];

  DocumentCategory? _categoryFilter;
  String? _petFilterId;
  bool _isBusy = false;

  String? get _effectivePetId => widget.petId ?? _petFilterId;

  String _mimeTypeForPath(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    return switch (ext) {
      '.pdf' => 'application/pdf',
      '.png' => 'image/png',
      '.jpg' || '.jpeg' => 'image/jpeg',
      '.webp' => 'image/webp',
      '.txt' => 'text/plain',
      _ => 'application/octet-stream',
    };
  }

  String _formatTotalBytes(int bytes) {
    if (bytes <= 0) return '0 KB';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  BadgeTone _badgeToneForCategory(DocumentCategory category) => switch (category) {
        DocumentCategory.labResult => BadgeTone.info,
        DocumentCategory.vaccineRecord => BadgeTone.success,
        DocumentCategory.prescription => BadgeTone.primary,
        DocumentCategory.receipt => BadgeTone.warning,
        DocumentCategory.imaging => BadgeTone.neutral,
        DocumentCategory.other => BadgeTone.neutral,
      };

  Future<File> _copyIntoVault(String sourcePath) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final vaultDir = Directory(p.join(docsDir.path, 'pet_documents'));
    if (!await vaultDir.exists()) {
      await vaultDir.create(recursive: true);
    }
    final rawExt = p.extension(sourcePath).toLowerCase();
    final ext = rawExt.isNotEmpty ? rawExt : '';
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final destPath = p.join(vaultDir.path, 'doc_$stamp$ext');
    final copied = await File(sourcePath).copy(destPath);
    PetAvatar.invalidatePath(copied.path);
    return copied;
  }

  Future<void> _showAddDocumentSheet() async {
    final state = context.read<AppState>();
    if (state.pets.isEmpty) {
      _showSnack('Add a pet first before saving documents.');
      return;
    }

    final source = await showModalBottomSheet<_DocumentSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add to Document Vault',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Files are copied locally to your device for offline access.',
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 14),
                _SourceTile(
                  icon: Icons.upload_file_rounded,
                  title: 'Pick PDF / File',
                  subtitle: 'PDF, PNG, JPG, WEBP, or TXT',
                  onTap: () => Navigator.of(ctx).pop(_DocumentSource.file),
                ),
                const SizedBox(height: 8),
                _SourceTile(
                  icon: Icons.camera_alt_outlined,
                  title: 'Take Photo',
                  subtitle: 'Scan a lab report, Rx label, or receipt',
                  onTap: () => Navigator.of(ctx).pop(_DocumentSource.camera),
                ),
                const SizedBox(height: 8),
                _SourceTile(
                  icon: Icons.photo_library_outlined,
                  title: 'Gallery Photo',
                  subtitle: 'Import an existing image from photos',
                  onTap: () => Navigator.of(ctx).pop(_DocumentSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null || !mounted) return;
    await _pickAndSaveFromSource(source);
  }

  Future<void> _pickAndSaveFromSource(_DocumentSource source) async {
    setState(() => _isBusy = true);
    String? sourcePath;
    String? originalName;

    try {
      switch (source) {
        case _DocumentSource.file:
          final files = await FilePicker.pickFiles(
            type: FileType.custom,
            allowedExtensions: _allowedExtensions,
          );
          if (files.isEmpty) return;
          final picked = files.first;
          sourcePath = picked.path;
          originalName = picked.name;
        case _DocumentSource.camera:
          final xFile = await ImagePicker().pickImage(
            source: ImageSource.camera,
            imageQuality: 85,
          );
          if (xFile == null) return;
          sourcePath = xFile.path;
          originalName = xFile.name;
        case _DocumentSource.gallery:
          final xFile = await ImagePicker().pickImage(
            source: ImageSource.gallery,
            imageQuality: 85,
          );
          if (xFile == null) return;
          sourcePath = xFile.path;
          originalName = xFile.name;
      }

      if (sourcePath == null || sourcePath.isEmpty) {
        _showSnack('Could not access the selected file.');
        return;
      }

      final copiedFile = await _copyIntoVault(sourcePath);
      final fileSize = await _safeFileLength(copiedFile);
      final fileName = p.basename(copiedFile.path);
      final mimeType = _mimeTypeForPath(
        (originalName.isNotEmpty) ? originalName : fileName,
      );
      final defaultTitle = _deriveDefaultTitle(
        originalName.isNotEmpty ? originalName : fileName,
        source,
      );

      if (!mounted) {
        await _safeDeleteFile(copiedFile.path);
        return;
      }

      setState(() => _isBusy = false);

      final saved = await _showDocumentMetadataDialog(
        filePath: copiedFile.path,
        fileName: fileName,
        originalName: originalName.isNotEmpty ? originalName : fileName,
        mimeType: mimeType,
        fileSizeBytes: fileSize,
        defaultTitle: defaultTitle,
      );

      if (!saved) {
        await _safeDeleteFile(copiedFile.path);
      }
    } catch (e) {
      _showSnack('Could not add document: $e');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  String _deriveDefaultTitle(String rawName, _DocumentSource source) {
    final base = p.basenameWithoutExtension(rawName).trim();
    if (source == _DocumentSource.camera &&
        (base.isEmpty || base.startsWith('image_picker') || base.startsWith('CAP'))) {
      return 'Scanned Document';
    }
    if (base.isEmpty) return 'Document';
    return base.replaceAll('_', ' ').replaceAll('-', ' ');
  }

  Future<int> _safeFileLength(File file) async {
    try {
      return await file.length();
    } catch (_) {
      return 0;
    }
  }

  Future<void> _safeDeleteFile(String path) async {
    if (path.isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
    PetAvatar.invalidatePath(path);
  }

  Future<bool> _showDocumentMetadataDialog({
    required String filePath,
    required String fileName,
    required String originalName,
    required String mimeType,
    required int fileSizeBytes,
    required String defaultTitle,
  }) async {
    final state = context.read<AppState>();
    if (state.pets.isEmpty) return false;
    final titleCtrl = TextEditingController(text: defaultTitle);
    final notesCtrl = TextEditingController();
    DocumentCategory category = _categoryFilter ?? DocumentCategory.other;
    String selectedPetId =
        widget.petId ?? _petFilterId ?? state.pets.first.id;
    if (!state.pets.any((p) => p.id == selectedPetId)) {
      selectedPetId = state.pets.first.id;
    }
    bool didSave = false;

    final isImage = mimeType.startsWith('image/');

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final cs = Theme.of(ctx).colorScheme;
          final dpr = MediaQuery.devicePixelRatioOf(ctx);
          final previewW = (280 * dpr).round().clamp(280, 960);
          return AlertDialog(
            title: const Text('Save Document'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isImage)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(
                          File(filePath),
                          height: 130,
                          width: double.infinity,
                          cacheWidth: previewW,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    )
                  else
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: cs.primaryContainer.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            mimeType == 'application/pdf'
                                ? Icons.picture_as_pdf_rounded
                                : Icons.insert_drive_file_outlined,
                            color: cs.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  originalName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                if (fileSizeBytes > 0)
                                  Text(
                                    _formatTotalBytes(fileSizeBytes),
                                    style: TextStyle(
                                      color: cs.onSurfaceVariant,
                                      fontSize: 11.5,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  TextField(
                    controller: titleCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Document Title *',
                      hintText: 'e.g., Annual Bloodwork Panel',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<DocumentCategory>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: DocumentCategory.values
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(c.icon, size: 18),
                                const SizedBox(width: 8),
                                Text(c.label),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setLocal(() => category = v);
                    },
                  ),
                  if (widget.petId == null) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedPetId,
                      decoration: const InputDecoration(labelText: 'Pet'),
                      items: state.pets
                          .map(
                            (pet) => DropdownMenuItem(
                              value: pet.id,
                              child: Text('${pet.species.emoji} ${pet.name}'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setLocal(() => selectedPetId = v);
                      },
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Notes (opt.)',
                      hintText: 'Clinic name, follow-up instructions...',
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
                  final title = titleCtrl.text.trim();
                  if (title.isEmpty) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        content: Text('Please enter a document title.'),
                      ),
                    );
                    return;
                  }
                  final doc = PetDocument(
                    id: '',
                    petId: selectedPetId,
                    title: title,
                    category: category,
                    filePath: filePath,
                    fileName: fileName,
                    mimeType: mimeType,
                    fileSizeBytes: fileSizeBytes,
                    notes: notesCtrl.text.trim(),
                    addedAt: DateTime.now(),
                  );
                  await state.saveDocument(doc);
                  didSave = true;
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );

    titleCtrl.dispose();
    notesCtrl.dispose();

    if (didSave && mounted) {
      _showSnack('Saved offline to Document Vault.');
    }
    return didSave;
  }

  Future<void> _openDocument(PetDocument doc) async {
    final file = File(doc.filePath);
    if (doc.filePath.isEmpty || !file.existsSync()) {
      _showSnack('Local file not found on this device.');
      return;
    }

    if (doc.isImage) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          insetPadding: const EdgeInsets.all(16),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                title: Text(
                  doc.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                automaticallyImplyLeading: false,
                actions: [
                  IconButton(
                    tooltip: 'Share',
                    icon: const Icon(Icons.share_outlined),
                    onPressed: () => _shareDocument(doc),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              Flexible(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: Image.file(
                    file,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Padding(
                      padding: EdgeInsets.all(32),
                      child: Icon(Icons.broken_image_outlined, size: 48),
                    ),
                  ),
                ),
              ),
              if (doc.notes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  child: Text(
                    doc.notes,
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      );
      return;
    }

    try {
      final result = await OpenFilex.open(
        doc.filePath,
        type: doc.mimeType != 'application/octet-stream' ? doc.mimeType : null,
      );
      if (result.type != ResultType.done) {
        _showSnack(
          result.message.isNotEmpty
              ? result.message
              : 'No app available to open this file.',
        );
      }
    } catch (e) {
      _showSnack('Could not open document: $e');
    }
  }

  Future<void> _shareDocument(PetDocument doc) async {
    final file = File(doc.filePath);
    if (doc.filePath.isEmpty || !file.existsSync()) {
      _showSnack('Local file not found on this device.');
      return;
    }
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(doc.filePath, mimeType: doc.mimeType)],
          subject: doc.title,
        ),
      );
    } catch (e) {
      _showSnack('Could not share document: $e');
    }
  }

  Future<void> _confirmDeleteDocument(PetDocument doc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Document?'),
        content: Text(
          'Remove "${doc.title}" from VetPocket and delete its offline copy on this device?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.coralAlert,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _safeDeleteFile(doc.filePath);
    if (!mounted) return;
    await context.read<AppState>().deleteDocument(doc.id);
    if (mounted) {
      _showSnack('Deleted "${doc.title}".');
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final scopedPet = widget.petId != null ? state.petById(widget.petId!) : null;

    final baseDocs = widget.petId != null
        ? state.documentsForPet(widget.petId!)
        : state.documents;

    final effectivePetId = _effectivePetId;
    final filtered = baseDocs.where((doc) {
      if (widget.petId == null &&
          effectivePetId != null &&
          doc.petId != effectivePetId) {
        return false;
      }
      if (_categoryFilter != null && doc.category != _categoryFilter) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));

    final totalBytes = filtered.fold<int>(0, (sum, d) => sum + d.fileSizeBytes);
    final hasActiveFilter =
        _categoryFilter != null || (widget.petId == null && _petFilterId != null);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          scopedPet != null ? "${scopedPet.name}'s Documents" : 'Document Vault',
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isBusy ? null : _showAddDocumentSheet,
        icon: _isBusy
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              )
            : const Icon(Icons.add_rounded),
        label: Text(_isBusy ? 'Importing…' : 'Add Document'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.tealPrimary, AppColors.tealDeep],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'OFFLINE DOCUMENT VAULT',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${filtered.length} ${filtered.length == 1 ? 'document' : 'documents'}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Stored privately on device • ${_formatTotalBytes(totalBytes)}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.84),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.folder_special_outlined,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ],
            ),
          ),
          if (widget.petId == null && state.pets.length > 1) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All Pets'),
                    selected: _petFilterId == null,
                    onSelected: (_) => setState(() => _petFilterId = null),
                  ),
                  const SizedBox(width: 8),
                  ...state.pets.map(
                    (pet) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text('${pet.species.emoji} ${pet.name}'),
                        selected: _petFilterId == pet.id,
                        onSelected: (_) => setState(() => _petFilterId = pet.id),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _categoryFilter == null,
                  onSelected: (_) => setState(() => _categoryFilter = null),
                ),
                const SizedBox(width: 8),
                ...DocumentCategory.values.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      avatar: Icon(category.icon, size: 16),
                      label: Text(category.label),
                      selected: _categoryFilter == category,
                      onSelected: (_) => setState(
                        () => _categoryFilter =
                            _categoryFilter == category ? null : category,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            EmptyStateCard(
              icon: Icons.folder_open_outlined,
              title: hasActiveFilter
                  ? 'No matching documents'
                  : 'Your document vault is empty',
              message: hasActiveFilter
                  ? 'Try clearing a filter to see all saved records.'
                  : 'Save lab results, vaccine certificates, prescriptions, imaging, and vet receipts offline.',
              actionLabel: hasActiveFilter ? null : 'Add Document',
              onAction: hasActiveFilter ? null : _showAddDocumentSheet,
            )
          else
            ...filtered.map((doc) {
              final pet = state.petById(doc.petId);
              final fileExists = PetAvatar.fileExistsCached(doc.filePath);
              final showThumb = doc.isImage && fileExists;
              final dpr = MediaQuery.devicePixelRatioOf(context);
              final thumbPx = (56 * dpr).round().clamp(56, 256);

              final metaParts = <String>[
                if (widget.petId == null && pet != null)
                  '${pet.species.emoji} ${pet.name}',
                if (doc.fileSizeLabel.isNotEmpty) doc.fileSizeLabel,
                DateFormat('MMM d, y').format(doc.addedAt),
              ];

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _openDocument(doc),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: cs.primaryContainer,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: showThumb
                                    ? Image.file(
                                        File(doc.filePath),
                                        width: 56,
                                        height: 56,
                                        cacheWidth: thumbPx,
                                        cacheHeight: thumbPx,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Icon(
                                          doc.category.icon,
                                          color: cs.primary,
                                          size: 26,
                                        ),
                                      )
                                    : Icon(
                                        doc.isPdf
                                            ? Icons.picture_as_pdf_outlined
                                            : doc.category.icon,
                                        color: cs.primary,
                                        size: 26,
                                      ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      doc.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        StatusBadge(
                                          label: doc.category.label,
                                          icon: doc.category.icon,
                                          tone: _badgeToneForCategory(
                                            doc.category,
                                          ),
                                        ),
                                        if (!fileExists)
                                          const StatusBadge(
                                            label: 'File missing',
                                            icon: Icons.warning_amber_rounded,
                                            tone: BadgeTone.danger,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      metaParts.join(' • '),
                                      style: TextStyle(
                                        color: cs.onSurfaceVariant,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (doc.notes.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              doc.notes,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: cs.onSurfaceVariant,
                                fontSize: 13,
                                height: 1.35,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          const Divider(),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              TextButton.icon(
                                onPressed: () => _openDocument(doc),
                                icon: Icon(
                                  doc.isImage
                                      ? Icons.visibility_outlined
                                      : Icons.open_in_new_rounded,
                                  size: 18,
                                ),
                                label: const Text('Open'),
                              ),
                              TextButton.icon(
                                onPressed: () => _shareDocument(doc),
                                icon: const Icon(
                                  Icons.share_outlined,
                                  size: 18,
                                ),
                                label: const Text('Share'),
                              ),
                              const Spacer(),
                              IconButton(
                                tooltip: 'Delete document',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: AppColors.coralAlert,
                                ),
                                onPressed: () => _confirmDeleteDocument(doc),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

enum _DocumentSource { file, camera, gallery }

class _SourceTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SourceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: cs.primary, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
