import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

enum BadgeTone { neutral, primary, success, warning, danger, info }

class StatusBadge extends StatelessWidget {
  final String label;
  final IconData? icon;
  final BadgeTone tone;

  const StatusBadge({
    super.key,
    required this.label,
    this.icon,
    this.tone = BadgeTone.neutral,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (Color bg, Color fg) = switch (tone) {
      BadgeTone.primary => (
          isDark ? const Color(0xFF1E3E3A) : AppColors.sageSoft,
          isDark ? const Color(0xFF9EE0D3) : AppColors.tealDeep,
        ),
      BadgeTone.success => (
          isDark ? const Color(0xFF1B3B2B) : AppColors.mintSoft,
          isDark ? const Color(0xFF8BE0B5) : const Color(0xFF1D6B4A),
        ),
      BadgeTone.warning => (
          isDark ? const Color(0xFF3E2D16) : AppColors.amberSoft,
          isDark ? const Color(0xFFF6BE7D) : const Color(0xFF9C5712),
        ),
      BadgeTone.danger => (
          isDark ? const Color(0xFF422020) : AppColors.coralSoft,
          isDark ? const Color(0xFFF5A0A0) : const Color(0xFFA02E2E),
        ),
      BadgeTone.info => (
          isDark ? const Color(0xFF1A3142) : AppColors.skySoft,
          isDark ? const Color(0xFF9ACBEF) : const Color(0xFF235B80),
        ),
      BadgeTone.neutral => (
          isDark ? const Color(0xFF243432) : const Color(0xFFEDF2F0),
          isDark ? const Color(0xFFB3C7C3) : const Color(0xFF4D625F),
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
