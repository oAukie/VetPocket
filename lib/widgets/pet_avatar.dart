import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/pet.dart';

/// Optimized PetAvatar: caches file existence checks and downscales bitmaps
/// using `cacheWidth`/`cacheHeight` so lists scroll smoothly on low-end phones.
class PetAvatar extends StatelessWidget {
  static final Map<String, bool> _existsCache = {};

  final Pet pet;
  final double size;

  const PetAvatar({
    super.key,
    required this.pet,
    this.size = 48,
  });

  static void invalidatePath(String path) {
    _existsCache.remove(path);
  }

  static void clearCache() {
    _existsCache.clear();
  }

  static bool fileExistsCached(String path) {
    if (path.isEmpty) return false;
    return _existsCache.putIfAbsent(path, () => File(path).existsSync());
  }

  @override
  Widget build(BuildContext context) {
    final tint = pet.color;
    final radius = BorderRadius.circular(size * 0.34);
    final hasPhoto = fileExistsCached(pet.photoPath);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final targetPx = (size * dpr).round().clamp(48, 512);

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
              cacheWidth: targetPx,
              cacheHeight: targetPx,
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
