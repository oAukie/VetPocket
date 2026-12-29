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
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(
          color: tint.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        pet.species.emoji,
        style: TextStyle(fontSize: size * 0.50),
      ),
    );
  }
}
