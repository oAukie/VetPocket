import 'package:material_ui/material_ui.dart';

enum ContactCategory {
  primaryVet('Primary Vet', Icons.local_hospital_outlined),
  emergency('24h Emergency', Icons.emergency_outlined),
  specialist('Specialist', Icons.medical_information_outlined),
  groomer('Groomer', Icons.content_cut_rounded),
  boarding('Boarding / Sitter', Icons.home_outlined),
  poisonControl('Poison Control', Icons.warning_amber_rounded),
  other('Other', Icons.contact_phone_outlined);

  const ContactCategory(this.label, this.icon);
  final String label;
  final IconData icon;

  static ContactCategory fromName(String? value) {
    return ContactCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => ContactCategory.other,
    );
  }
}

class VetContact {
  final String id;
  final String name;
  final ContactCategory category;
  final String phone;
  final String email;
  final String address;
  final String hours;
  final String notes;

  const VetContact({
    required this.id,
    required this.name,
    this.category = ContactCategory.primaryVet,
    this.phone = '',
    this.email = '',
    this.address = '',
    this.hours = '',
    this.notes = '',
  });

  VetContact copyWith({
    String? id,
    String? name,
    ContactCategory? category,
    String? phone,
    String? email,
    String? address,
    String? hours,
    String? notes,
  }) {
    return VetContact(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      hours: hours ?? this.hours,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category.name,
        'phone': phone,
        'email': email,
        'address': address,
        'hours': hours,
        'notes': notes,
      };

  static VetContact fromMap(Map<String, dynamic> map) => VetContact(
        id: map['id'] as String,
        name: (map['name'] as String?) ?? '',
        category: ContactCategory.fromName(map['category'] as String?),
        phone: (map['phone'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        address: (map['address'] as String?) ?? '',
        hours: (map['hours'] as String?) ?? '',
        notes: (map['notes'] as String?) ?? '',
      );
}
