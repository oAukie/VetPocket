import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../models/medication.dart';
import '../models/pet.dart';
import '../models/symptom_log.dart';
import '../models/vet_visit.dart';

/// Pre-filled SMS/email message generator for fast vet & refill communication.
class MessageTemplateService {
  static String buildRefillRequest({
    required Pet pet,
    required Medication medication,
    required String ownerName,
    required String formattedWeight,
  }) {
    final sender = ownerName.trim().isNotEmpty ? ownerName.trim() : 'Pet parent';
    final clinic = pet.vetClinicName.isNotEmpty ? pet.vetClinicName : 'your clinic';
    final weightPart = formattedWeight != 'Not recorded' ? ' ($formattedWeight)' : '';
    final remPart = medication.remainingDoses != null
        ? ' (${medication.remainingLabel})'
        : '';
    return 'Hi $clinic,\n\n'
        'I would like to request a refill for ${pet.name} '
        '(${pet.species.label}${pet.breed.isNotEmpty ? ', ${pet.breed}' : ''}$weightPart):\n'
        '• Medication: ${medication.name} — ${medication.dosage} (${medication.frequency})$remPart\n'
        '${pet.allergies.isNotEmpty ? '• Allergies: ${pet.allergies.join(', ')}\n' : ''}\n'
        'Please let me know when it will be ready and the estimated cost. Thank you!\n'
        '— $sender';
  }

  static String buildAppointmentRequest({
    required Pet pet,
    required String ownerName,
    required String reason,
    required String formattedWeight,
    List<SymptomLog> recentSymptoms = const [],
  }) {
    final sender = ownerName.trim().isNotEmpty ? ownerName.trim() : 'Pet parent';
    final weightPart = formattedWeight != 'Not recorded' ? ' • $formattedWeight' : '';
    final symLines = recentSymptoms.take(3).map((s) {
      final date = DateFormat('MMM d').format(s.recordedAt);
      final tags = s.tags.isEmpty ? 'Symptom' : s.tags.join(', ');
      return '  - $date: $tags (severity ${s.severity}/5)';
    }).join('\n');

    return 'Hi ${pet.vetClinicName.isNotEmpty ? pet.vetClinicName : 'Clinic'},\n\n'
        'I would like to schedule an appointment for ${pet.name} (${pet.species.label}$weightPart).\n'
        '• Reason: ${reason.trim().isEmpty ? 'Checkup / follow-up' : reason.trim()}\n'
        '${symLines.isNotEmpty ? '• Recent symptoms:\n$symLines\n' : ''}\n'
        'Could you share your next available times? Thank you!\n'
        '— $sender';
  }

  static String buildPostVisitFollowUp({
    required Pet pet,
    required VetVisit visit,
    required String ownerName,
  }) {
    final sender = ownerName.trim().isNotEmpty ? ownerName.trim() : 'Pet parent';
    final date = DateFormat('MMM d, y').format(visit.dateTime);
    return 'Hi ${visit.clinicName.isNotEmpty ? visit.clinicName : 'Clinic'},\n\n'
        'Following up on ${pet.name}\'s visit on $date (${visit.reason.isEmpty ? 'appointment' : visit.reason}). '
        'I have a quick question about aftercare/medication.\n\n'
        'Thank you!\n— $sender';
  }

  static Future<void> copy(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  static Future<void> share(String text, {String subject = 'VetPocket Message'}) =>
      SharePlus.instance.share(ShareParams(text: text, subject: subject));
}
