import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/care_log.dart';
import '../models/dose_log.dart';
import '../models/feeding_goal.dart';
import '../models/feeding_log.dart';
import '../models/food_supply.dart';
import '../models/medication.dart';
import '../models/pet.dart';
import '../models/symptom_log.dart';
import '../models/vaccination.dart';
import '../models/vet_visit.dart';
import '../models/water_log.dart';
import '../models/weight_log.dart';
import '../theme/app_theme.dart';

class PdfSummaryService {
  static Future<void> shareOrPrintPetSummary({
    required Pet pet,
    required String ownerName,
    required String Function(double?) formatWeight,
    required List<Medication> medications,
    required List<DoseLog> doseLogs,
    required List<Vaccination> vaccinations,
    required List<WeightLog> weightLogs,
    required List<SymptomLog> symptoms,
    required List<VetVisit> visits,
    required List<String> dosageAlerts,
    List<FeedingLog> feedings = const [],
    List<WaterLog> waters = const [],
    List<FoodSupply> foodSupplies = const [],
    FeedingGoal? feedingGoal,
    List<CareLog> careLogs = const [],
  }) async {
    final doc = pw.Document();
    final dateFmt = DateFormat('MMM d, y');
    final generated = DateFormat('MMM d, y • h:mm a').format(DateTime.now());
    final teal = PdfColor.fromInt(0xFF2A7B76);
    final coral = PdfColor.fromInt(0xFFC94A4A);
    final softBg = PdfColor.fromInt(0xFFF2F6F4);
    final softAlert = PdfColor.fromInt(0xFFFDEAEA);

    final activeMeds = medications.where((m) => m.isActive).toList();
    final recentSymptoms = symptoms.take(10).toList();
    final recentWeights = weightLogs.reversed.take(10).toList();
    final recentVisits = [...visits]..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    final doses30d = doseLogs.where((d) => d.givenAt.isAfter(thirtyDaysAgo)).length;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(28),
        header: (ctx) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 10),
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: teal, width: 1.5)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'VetPocket Health Summary',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: teal,
                    ),
                  ),
                  pw.Text(
                    '${pet.name} • ${pet.species.label}'
                    '${pet.breed.isNotEmpty ? ' (${pet.breed})' : ''}',
                    style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Generated $generated', style: const pw.TextStyle(fontSize: 9)),
                  if (ownerName.isNotEmpty)
                    pw.Text('Parent: $ownerName', style: const pw.TextStyle(fontSize: 9)),
                  pw.Text(
                    'VetPocket v${AppConstants.appVersion}',
                    style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                  ),
                ],
              ),
            ],
          ),
        ),
        build: (ctx) => [
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: softBg,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _stat('Age', pet.ageLabel),
                _stat('Weight', formatWeight(pet.weightKg)),
                _stat('Microchip', pet.microchipId.isEmpty ? 'None' : pet.microchipId),
                _stat('Doses (30d)', '$doses30d logged'),
              ],
            ),
          ),
          if (pet.hasSafetyFlags || dosageAlerts.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: softAlert,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: coral, width: 0.8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'SAFETY & DOSAGE ALERTS',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: coral,
                    ),
                  ),
                  if (pet.allergies.isNotEmpty)
                    pw.Text('Allergies: ${pet.allergies.join(', ')}', style: const pw.TextStyle(fontSize: 10)),
                  if (pet.doNotGive.isNotEmpty)
                    pw.Text('DO NOT GIVE: ${pet.doNotGive.join(', ')}', style: const pw.TextStyle(fontSize: 10)),
                  for (final alert in dosageAlerts)
                    pw.Text('• $alert', style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ),
          ],
          _sectionTitle('Active Medications (${activeMeds.length})', teal),
          if (activeMeds.isEmpty)
            pw.Text('No active medications recorded.', style: const pw.TextStyle(fontSize: 10))
          else
            pw.TableHelper.fromTextArray(
              headers: ['Medicine', 'Dosage', 'Frequency', 'Times', 'Remaining'],
              data: activeMeds
                  .map((m) => [
                        m.name,
                        m.dosage,
                        m.frequency,
                        m.scheduleTimes.join(', '),
                        m.remainingLabel,
                      ])
                  .toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: pw.BoxDecoration(color: teal),
              cellStyle: const pw.TextStyle(fontSize: 9),
            ),
          if (feedingGoal != null &&
              (feedingGoal.hasFoodGoal || feedingGoal.hasWaterGoal || feedings.isNotEmpty || waters.isNotEmpty)) ...[
            _sectionTitle('Nutrition & Hydration Summary', teal),
            if (feedingGoal.hasFoodGoal || feedingGoal.hasWaterGoal)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Text(
                  'Daily Targets: '
                  '${feedingGoal.hasFoodGoal ? '${feedingGoal.dailyFoodAmount} ${feedingGoal.dailyFoodUnit}/day' : 'No food target'}'
                  ' • '
                  '${feedingGoal.hasWaterGoal ? '${feedingGoal.dailyWaterRefills} water refills/day' : 'No water target'}',
                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                ),
              ),
            if (feedings.isNotEmpty)
              pw.TableHelper.fromTextArray(
                headers: ['Date', 'Meal', 'Food', 'Amount', 'Appetite'],
                data: feedings
                    .take(8)
                    .map((f) => [
                          dateFmt.format(f.fedAt),
                          f.mealType.label,
                          f.foodName,
                          f.amountLabel,
                          f.appetite.label,
                        ])
                    .toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
                headerDecoration: pw.BoxDecoration(color: teal),
                cellStyle: const pw.TextStyle(fontSize: 9),
              ),
            if (waters.isNotEmpty)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 5),
                child: pw.Text(
                  'Recent Water Refills (${waters.length}): Last logged ${dateFmt.format(waters.first.loggedAt)} — ${waters.first.action}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
            if (foodSupplies.isNotEmpty)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 3),
                child: pw.Text(
                  'Pantry Stock: ${foodSupplies.map((s) => '${s.name} (${s.remainingLabel})').join(', ')}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
          ],
          _sectionTitle('Vaccinations (${vaccinations.length})', teal),
          if (vaccinations.isEmpty)
            pw.Text('No vaccination records logged.', style: const pw.TextStyle(fontSize: 10))
          else
            pw.TableHelper.fromTextArray(
              headers: ['Vaccine', 'Date Given', 'Next Due', 'Status', 'Clinic'],
              data: vaccinations
                  .map((v) => [
                        v.name,
                        dateFmt.format(v.dateGiven),
                        v.nextDueDate != null ? dateFmt.format(v.nextDueDate!) : '—',
                        v.dueStatusLabel,
                        v.clinicName,
                      ])
                  .toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: pw.BoxDecoration(color: teal),
              cellStyle: const pw.TextStyle(fontSize: 9),
            ),
          if (recentWeights.isNotEmpty) ...[
            _sectionTitle('Recent Weight History', teal),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Weight', 'Notes'],
              data: recentWeights
                  .map((w) => [
                        dateFmt.format(w.recordedAt),
                        formatWeight(w.weightKg),
                        w.note,
                      ])
                  .toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: pw.BoxDecoration(color: teal),
              cellStyle: const pw.TextStyle(fontSize: 9),
            ),
          ],
          if (recentSymptoms.isNotEmpty) ...[
            _sectionTitle('Recent Symptom Diary', teal),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Tags', 'Severity', 'Notes'],
              data: recentSymptoms
                  .map((s) => [
                        dateFmt.format(s.recordedAt),
                        s.tags.join(', '),
                        '${s.severity}/5 (${s.severityLabel})',
                        s.notes,
                      ])
                  .toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: pw.BoxDecoration(color: teal),
              cellStyle: const pw.TextStyle(fontSize: 9),
            ),
          ],
          if (careLogs.isNotEmpty) ...[
            _sectionTitle('Care & Maintenance Log', teal),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Category', 'Summary', 'Notes'],
              data: careLogs
                  .take(8)
                  .map((c) => [
                        dateFmt.format(c.loggedAt),
                        c.category.label,
                        c.summary,
                        c.notes,
                      ])
                  .toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: pw.BoxDecoration(color: teal),
              cellStyle: const pw.TextStyle(fontSize: 9),
            ),
          ],
          _sectionTitle('Vet Visits (${recentVisits.length})', teal),
          if (recentVisits.isEmpty)
            pw.Text('No vet visits logged.', style: const pw.TextStyle(fontSize: 10))
          else
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Reason', 'Clinic / Vet', 'Status', 'Cost'],
              data: recentVisits
                  .take(10)
                  .map((v) => [
                        dateFmt.format(v.dateTime),
                        v.reason,
                        '${v.clinicName}${v.vetName.isNotEmpty ? ' (${v.vetName})' : ''}',
                        v.status.label,
                        v.cost != null ? '\$${v.cost!.toStringAsFixed(2)}' : '—',
                      ])
                  .toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: pw.BoxDecoration(color: teal),
              cellStyle: const pw.TextStyle(fontSize: 9),
            ),
          _sectionTitle('Vet & Emergency Contacts', teal),
          pw.Text(
            'Primary Vet: ${pet.vetClinicName.isEmpty ? 'Not recorded' : pet.vetClinicName} ${pet.vetPhone}',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.Text(
            'Emergency ER: ${pet.emergencyVetName.isEmpty ? 'Not recorded' : pet.emergencyVetName} ${pet.emergencyVetPhone}',
            style: const pw.TextStyle(fontSize: 10),
          ),
          if (pet.notes.isNotEmpty) ...[
            _sectionTitle('Care Notes', teal),
            pw.Text(pet.notes, style: const pw.TextStyle(fontSize: 10)),
          ],
        ],
      ),
    );

    final bytes = await doc.save();
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'VetPocket-${pet.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}-Summary.pdf',
    );
  }

  static pw.Widget _stat(String label, String value) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
          pw.Text(value, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
        ],
      );

  static pw.Widget _sectionTitle(String title, PdfColor color) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14, bottom: 5),
        child: pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: color,
          ),
        ),
      );
}
