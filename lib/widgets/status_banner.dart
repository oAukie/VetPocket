import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

enum BannerTone {
  warning,
  danger,
  info,
  success,
}

/// Theme-aware alert banner guaranteeing accessible contrast in both light and dark modes.
class StatusBanner extends StatelessWidget {
  final BannerTone tone;
  final IconData icon;
  final String title;
  final String? message;
  final List<String> bullets;
  final Widget? trailing;

  const StatusBanner({
    super.key,
    required this.tone,
    required this.icon,
    required this.title,
    this.message,
    this.bullets = const [],
    this.trailing,
  });

  static ({Color bg, Color fg, Color iconColor, Color border}) palette(
    BuildContext context,
    BannerTone tone,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (tone) {
      BannerTone.warning => (
          bg: isDark ? const Color(0xFF3E2D16) : AppColors.amberSoft,
          fg: isDark ? const Color(0xFFF6BE7D) : const Color(0xFF8C4C0E),
          iconColor: AppColors.amberWarn,
          border: AppColors.amberWarn.withValues(alpha: 0.45),
        ),
      BannerTone.danger => (
          bg: isDark ? const Color(0xFF3E1F1F) : AppColors.coralSoft,
          fg: isDark ? const Color(0xFFF6A6A6) : const Color(0xFF9C2929),
          iconColor: AppColors.coralAlert,
          border: AppColors.coralAlert.withValues(alpha: 0.45),
        ),
      BannerTone.info => (
          bg: isDark ? const Color(0xFF1A3040) : AppColors.skySoft,
          fg: isDark ? const Color(0xFF9ECBF0) : const Color(0xFF1F5475),
          iconColor: AppColors.skyInfo,
          border: AppColors.skyInfo.withValues(alpha: 0.4),
        ),
      BannerTone.success => (
          bg: isDark ? const Color(0xFF163829) : AppColors.mintSoft,
          fg: isDark ? const Color(0xFF9EE0C0) : const Color(0xFF1C5F42),
          iconColor: AppColors.mintSuccess,
          border: AppColors.mintSuccess.withValues(alpha: 0.4),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = palette(context, tone);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: p.iconColor, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: p.fg,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          if (message != null && message!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              message!,
              style: TextStyle(
                color: p.fg,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ],
          for (final b in bullets)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '• $b',
                style: TextStyle(
                  color: p.fg,
                  fontSize: 12.5,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
