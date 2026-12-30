import 'package:material_ui/material_ui.dart';

enum DocumentCategory {
  labResult('Lab Result', Icons.biotech_outlined),
  vaccineRecord('Vaccine Record', Icons.vaccines_outlined),
  prescription('Prescription', Icons.medication_outlined),
  receipt('Receipt', Icons.receipt_long_outlined),
  imaging('X-Ray / Imaging', Icons.image_outlined),
  other('Other', Icons.description_outlined);

  const DocumentCategory(this.label, this.icon);
  final String label;
  final IconData icon;

  static DocumentCategory fromName(String? value) {
    return DocumentCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => DocumentCategory.other,
    );
  }
}

class PetDocument {
  final String id;
  final String petId;
  final String title;
  final DocumentCategory category;
  final String filePath;
  final String fileName;
  final String mimeType;
  final int fileSizeBytes;
  final String notes;
  final DateTime addedAt;

  const PetDocument({
    required this.id,
    required this.petId,
    required this.title,
    this.category = DocumentCategory.other,
    required this.filePath,
    required this.fileName,
    this.mimeType = 'application/octet-stream',
    this.fileSizeBytes = 0,
    this.notes = '',
    required this.addedAt,
  });

  bool get isImage => mimeType.startsWith('image/');
  bool get isPdf =>
      mimeType == 'application/pdf' || fileName.toLowerCase().endsWith('.pdf');

  String get fileSizeLabel {
    if (fileSizeBytes <= 0) return '';
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  PetDocument copyWith({
    String? id,
    String? petId,
    String? title,
    DocumentCategory? category,
    String? filePath,
    String? fileName,
    String? mimeType,
    int? fileSizeBytes,
    String? notes,
    DateTime? addedAt,
  }) {
    return PetDocument(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      title: title ?? this.title,
      category: category ?? this.category,
      filePath: filePath ?? this.filePath,
      fileName: fileName ?? this.fileName,
      mimeType: mimeType ?? this.mimeType,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      notes: notes ?? this.notes,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'pet_id': petId,
        'title': title,
        'category': category.name,
        'file_path': filePath,
        'file_name': fileName,
        'mime_type': mimeType,
        'file_size_bytes': fileSizeBytes,
        'notes': notes,
        'added_at': addedAt.toIso8601String(),
      };

  static PetDocument fromMap(Map<String, dynamic> map) => PetDocument(
        id: map['id'] as String,
        petId: map['pet_id'] as String,
        title: (map['title'] as String?) ?? 'Document',
        category: DocumentCategory.fromName(map['category'] as String?),
        filePath: (map['file_path'] as String?) ?? '',
        fileName: (map['file_name'] as String?) ?? '',
        mimeType: (map['mime_type'] as String?) ?? 'application/octet-stream',
        fileSizeBytes: (map['file_size_bytes'] as num?)?.toInt() ?? 0,
        notes: (map['notes'] as String?) ?? '',
        addedAt: DateTime.tryParse((map['added_at'] as String?) ?? '') ??
            DateTime.now(),
      );
}
