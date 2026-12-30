import 'package:material_ui/material_ui.dart';

enum PetSpecies {
  dog('Dog', Icons.pets_rounded, '🐕'),
  cat('Cat', Icons.pets_rounded, '🐈'),
  bird('Bird', Icons.flutter_dash_rounded, '🦜'),
  reptile('Reptile', Icons.bug_report_rounded, '🦎'),
  smallPet('Small Pet', Icons.cruelty_free_rounded, '🐇'),
  fish('Fish', Icons.water_rounded, '🐠'),
  horse('Horse', Icons.nature_rounded, '🐴'),
  other('Other', Icons.favorite_rounded, '🐾');

  const PetSpecies(this.label, this.icon, this.emoji);
  final String label;
  final IconData icon;
  final String emoji;

  static PetSpecies fromName(String? value) {
    return PetSpecies.values.firstWhere(
      (s) => s.name == value,
      orElse: () => PetSpecies.other,
    );
  }
}

class Pet {
  final String id;
  final String name;
  final PetSpecies species;
  final String breed;
  final DateTime? birthDate;
  final double? weightKg;
  final String microchipId;
  final List<String> allergies;
  final List<String> doNotGive;
  final String vetClinicName;
  final String vetPhone;
  final String emergencyVetName;
  final String emergencyVetPhone;
  final String notes;
  final int colorValue;
  final String photoPath;
  final bool notificationsMuted;
  final DateTime createdAt;

  const Pet({
    required this.id,
    required this.name,
    required this.species,
    this.breed = '',
    this.birthDate,
    this.weightKg,
    this.microchipId = '',
    this.allergies = const [],
    this.doNotGive = const [],
    this.vetClinicName = '',
    this.vetPhone = '',
    this.emergencyVetName = '',
    this.emergencyVetPhone = '',
    this.notes = '',
    required this.colorValue,
    this.photoPath = '',
    this.notificationsMuted = false,
    required this.createdAt,
  });

  Color get color => Color(colorValue);

  bool get hasSafetyFlags => allergies.isNotEmpty || doNotGive.isNotEmpty;

  String get ageLabel {
    if (birthDate == null) return 'Age not set';
    final now = DateTime.now();
    int years = now.year - birthDate!.year;
    int months = now.month - birthDate!.month;
    if (now.day < birthDate!.day) months--;
    if (months < 0) {
      years--;
      months += 12;
    }
    if (years <= 0) {
      return months <= 0 ? 'Less than 1 mo' : '$months mo';
    }
    if (months == 0) {
      return years == 1 ? '1 yr' : '$years yrs';
    }
    return '${years}y ${months}m';
  }

  Pet copyWith({
    String? id,
    String? name,
    PetSpecies? species,
    String? breed,
    DateTime? birthDate,
    bool clearBirthDate = false,
    double? weightKg,
    bool clearWeight = false,
    String? microchipId,
    List<String>? allergies,
    List<String>? doNotGive,
    String? vetClinicName,
    String? vetPhone,
    String? emergencyVetName,
    String? emergencyVetPhone,
    String? notes,
    int? colorValue,
    String? photoPath,
    bool? notificationsMuted,
    DateTime? createdAt,
  }) {
    return Pet(
      id: id ?? this.id,
      name: name ?? this.name,
      species: species ?? this.species,
      breed: breed ?? this.breed,
      birthDate: clearBirthDate ? null : (birthDate ?? this.birthDate),
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
      microchipId: microchipId ?? this.microchipId,
      allergies: allergies ?? this.allergies,
      doNotGive: doNotGive ?? this.doNotGive,
      vetClinicName: vetClinicName ?? this.vetClinicName,
      vetPhone: vetPhone ?? this.vetPhone,
      emergencyVetName: emergencyVetName ?? this.emergencyVetName,
      emergencyVetPhone: emergencyVetPhone ?? this.emergencyVetPhone,
      notes: notes ?? this.notes,
      colorValue: colorValue ?? this.colorValue,
      photoPath: photoPath ?? this.photoPath,
      notificationsMuted: notificationsMuted ?? this.notificationsMuted,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'species': species.name,
        'breed': breed,
        'birth_date': birthDate?.toIso8601String(),
        'weight_kg': weightKg,
        'microchip_id': microchipId,
        'allergies': allergies.join('||'),
        'do_not_give': doNotGive.join('||'),
        'vet_clinic_name': vetClinicName,
        'vet_phone': vetPhone,
        'emergency_vet_name': emergencyVetName,
        'emergency_vet_phone': emergencyVetPhone,
        'notes': notes,
        'color_value': colorValue,
        'photo_path': photoPath,
        'notifications_muted': notificationsMuted ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  static Pet fromMap(Map<String, dynamic> map) {
    List<String> splitList(dynamic raw) {
      final str = (raw as String?)?.trim() ?? '';
      if (str.isEmpty) return [];
      return str.split('||').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }

    return Pet(
      id: map['id'] as String,
      name: map['name'] as String,
      species: PetSpecies.fromName(map['species'] as String?),
      breed: (map['breed'] as String?) ?? '',
      birthDate: map['birth_date'] != null
          ? DateTime.tryParse(map['birth_date'] as String)
          : null,
      weightKg: (map['weight_kg'] as num?)?.toDouble(),
      microchipId: (map['microchip_id'] as String?) ?? '',
      allergies: splitList(map['allergies']),
      doNotGive: splitList(map['do_not_give']),
      vetClinicName: (map['vet_clinic_name'] as String?) ?? '',
      vetPhone: (map['vet_phone'] as String?) ?? '',
      emergencyVetName: (map['emergency_vet_name'] as String?) ?? '',
      emergencyVetPhone: (map['emergency_vet_phone'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      colorValue: (map['color_value'] as int?) ?? 0xFF2A7B76,
      photoPath: (map['photo_path'] as String?) ?? '',
      notificationsMuted: (map['notifications_muted'] as num?)?.toInt() == 1 ||
          map['notifications_muted'] == true,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
