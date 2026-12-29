import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class AdherenceHeatmap extends StatelessWidget {
  final Map<String, int> countsByDay;
  final String title;

  const AdherenceHeatmap({
    super.key,
    required this.countsByDay,
    this.title = '28-Day Dose Activity',
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final entries = countsByDay.entries.toList();
    final totalDoses = entries.fold(0, (s, e) => s + e.value);
    final activeDays = entries.where((e) => e.value > 0).length;

    Color colorForCount(int count) {
      if (count <= 0) {
        return isDark ? const Color(0xFF233331) : const Color(0xFFEDF2F0);
      }
      if (count == 1) return AppColors.sageAccent.withValues(alpha: 0.45);
      if (count == 2) return AppColors.sageAccent.withValues(alpha: 0.78);
      return AppColors.tealPrimary;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const Spacer(),
                Text(
                  '$totalDoses doses • $activeDays active d',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1.5,
              ),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                final parsedDate = DateTime.tryParse(entry.key);
                final tip = parsedDate != null
                    ? '${DateFormat('MMM d').format(parsedDate)}: ${entry.value} dose${entry.value == 1 ? '' : 's'}'
                    : '${entry.key}: ${entry.value}';
                return Tooltip(
                  message: tip,
                  child: Container(
                    decoration: BoxDecoration(
                      color: colorForCount(entry.value),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: entry.value > 0
                        ? Text(
                            '${entry.value}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: entry.value >= 2 ? Colors.white : cs.onSurface,
                            ),
                          )
                        : null,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
