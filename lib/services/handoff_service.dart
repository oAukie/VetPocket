import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../models/medication.dart';
import '../models/pet.dart';
import '../models/vet_visit.dart';

class HandoffService {
  static String buildCareSummary({
    required Pet pet,
    required List<Medication> medications,
    required List<VetVisit> upcomingVisits,
    required String ownerName,
    required String formattedWeight,
    String feedingSummary = '',
    String feedingGoalLine = '',
    String pantryAlertLine = '',
    String careNotesLine = '',
  }) {
    final buf = StringBuffer();
    final activeMeds = medications.where((m) => m.isActive).toList();
    buf.writeln('🐾 PET CARE HANDOFF — ${pet.name.toUpperCase()}');
    buf.writeln('Species: ${pet.species.label}${pet.breed.isNotEmpty ? ' (${pet.breed})' : ''}');
    buf.writeln('Age: ${pet.ageLabel} • Weight: $formattedWeight');
    if (pet.microchipId.isNotEmpty) {
      buf.writeln('Microchip: ${pet.microchipId}');
    }
    if (ownerName.isNotEmpty) {
      buf.writeln('Parent: $ownerName');
    }

    if (pet.allergies.isNotEmpty || pet.doNotGive.isNotEmpty) {
      buf.writeln('\n⚠️ SAFETY ALERTS');
      if (pet.allergies.isNotEmpty) {
        buf.writeln('• Allergies: ${pet.allergies.join(', ')}');
      }
      if (pet.doNotGive.isNotEmpty) {
        buf.writeln('• DO NOT GIVE: ${pet.doNotGive.join(', ')}');
      }
    }

    if (feedingSummary.trim().isNotEmpty ||
        feedingGoalLine.trim().isNotEmpty ||
        pantryAlertLine.trim().isNotEmpty) {
      buf.writeln('\n🍽️ FEEDING & WATER');
      if (feedingGoalLine.trim().isNotEmpty) {
        buf.writeln('• Daily Goal: ${feedingGoalLine.trim()}');
      }
      if (feedingSummary.trim().isNotEmpty) {
        buf.writeln('• Latest Meal: ${feedingSummary.trim()}');
      }
      if (pantryAlertLine.trim().isNotEmpty) {
        buf.writeln('• Pantry Alert: ${pantryAlertLine.trim()}');
      }
    }

    if (careNotesLine.trim().isNotEmpty) {
      buf.writeln('\n🧼 CARE & HABITAT');
      buf.writeln('• ${careNotesLine.trim()}');
    }

    buf.writeln('\n💊 ACTIVE MEDICATIONS (${activeMeds.length})');
    if (activeMeds.isEmpty) {
      buf.writeln('• None scheduled');
    } else {
      for (final m in activeMeds) {
        final times = m.frequency == 'As needed'
            ? 'As needed'
            : m.scheduleTimes.join(', ');
        buf.writeln('• ${m.name} — ${m.dosage} (${m.frequency} @ $times)');
        if (m.instructions.isNotEmpty) {
          buf.writeln('  Note: ${m.instructions}');
        }
      }
    }

    if (upcomingVisits.isNotEmpty) {
      buf.writeln('\n📅 UPCOMING VET VISITS');
      for (final v in upcomingVisits.take(3)) {
        final when = DateFormat('EEE, MMM d @ h:mm a').format(v.dateTime);
        buf.writeln('• $when — ${v.reason}${v.clinicName.isNotEmpty ? ' (${v.clinicName})' : ''}');
      }
    }

    if (pet.notes.isNotEmpty) {
      buf.writeln('\n📝 CARE NOTES\n${pet.notes}');
    }

    buf.writeln('\n🏥 VET CONTACTS');
    if (pet.vetClinicName.isNotEmpty || pet.vetPhone.isNotEmpty) {
      buf.writeln('• Primary Vet: ${pet.vetClinicName} ${pet.vetPhone}'.trim());
    }
    if (pet.emergencyVetName.isNotEmpty || pet.emergencyVetPhone.isNotEmpty) {
      buf.writeln('• 24/7 ER: ${pet.emergencyVetName} ${pet.emergencyVetPhone}'.trim());
    }
    if (pet.vetPhone.isEmpty && pet.emergencyVetPhone.isEmpty) {
      buf.writeln('• Add vet phone numbers in VetPocket');
    }

    buf.writeln('\nSent from VetPocket');
    return buf.toString();
  }

  static Future<void> shareSummary(String text, String subject) {
    return SharePlus.instance.share(
      ShareParams(text: text, subject: subject),
    );
  }
}
