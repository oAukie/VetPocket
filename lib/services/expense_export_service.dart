import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/expense_entry.dart';

class ExpenseExportService {
  static String _escapeCsv(String raw) {
    if (raw.contains(',') ||
        raw.contains('"') ||
        raw.contains('\n') ||
        raw.contains('\r')) {
      return '"${raw.replaceAll('"', '""')}"';
    }
    return raw;
  }

  static String buildCsv({
    required List<ExpenseEntry> expenses,
    required String Function(String petId) petNameFor,
  }) {
    final dateFmt = DateFormat('yyyy-MM-dd');
    final buffer = StringBuffer()
      ..writeln('Date,Pet,Category,Title,Amount,Notes,Source');

    for (final e in expenses) {
      final source = e.id.startsWith('visit-') ? 'Vet Visit' : 'Manual';
      buffer.writeln([
        dateFmt.format(e.date),
        _escapeCsv(petNameFor(e.petId)),
        _escapeCsv(e.category.label),
        _escapeCsv(e.title),
        e.amount.toStringAsFixed(2),
        _escapeCsv(e.notes),
        source,
      ].join(','));
    }
    return buffer.toString();
  }

  static Future<String> exportAndShareCsv({
    required List<ExpenseEntry> expenses,
    required String Function(String petId) petNameFor,
  }) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().split('T').first;
    final path = p.join(dir.path, 'vetpocket-expenses-$stamp.csv');
    final csv = buildCsv(expenses: expenses, petNameFor: petNameFor);
    await File(path).writeAsString(csv);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'text/csv')],
        subject: 'VetPocket Expenses ($stamp)',
        text: 'VetPocket expense export (${expenses.length} entries).',
      ),
    );
    return path;
  }
}
