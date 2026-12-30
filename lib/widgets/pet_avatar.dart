import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/pet.dart';

class PetAvatar extends StatelessWidget {
  final Pet pet;
  final double size;

  const PetAvatar({
    super.key,
    required this.pet,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    final tint = pet.color;
    final radius = BorderRadius.circular(size * 0.34);
    final hasPhoto = pet.photoPath.isNotEmpty && File(pet.photoPath).existsSync();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.16),
        borderRadius: radius,
        border: Border.all(
          color: tint.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasPhoto
          ? Image.file(
              File(pet.photoPath),
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Text(
                pet.species.emoji,
                style: TextStyle(fontSize: size * 0.50),
              ),
            )
          : Text(
              pet.species.emoji,
              style: TextStyle(fontSize: size * 0.50),
            ),
    );
  }
}
