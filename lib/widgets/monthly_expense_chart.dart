import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/expense_entry.dart';
import '../theme/app_theme.dart';

class _MonthBucket {
  final DateTime month;
  final Map<ExpenseCategory, double> byCategory;
  final double total;

  const _MonthBucket({
    required this.month,
    required this.byCategory,
    required this.total,
  });
}

class MonthlyExpenseChart extends StatelessWidget {
  final List<ExpenseEntry> expenses;
  final int months;

  const MonthlyExpenseChart({
    super.key,
    required this.expenses,
    this.months = 6,
  });

  static Color _categoryColor(ExpenseCategory category, bool isDark) {
    return switch (category) {
      ExpenseCategory.vetVisit =>
        isDark ? const Color(0xFF5FC0AE) : AppColors.tealPrimary,
      ExpenseCategory.medicine =>
        isDark ? const Color(0xFF6AAFD8) : AppColors.skyInfo,
      ExpenseCategory.vaccine =>
        isDark ? const Color(0xFF5EBA92) : AppColors.mintSuccess,
      ExpenseCategory.labWork =>
        isDark ? const Color(0xFFB394D6) : const Color(0xFF8C6BB1),
      ExpenseCategory.supplies =>
        isDark ? const Color(0xFFE7A95E) : AppColors.amberWarn,
      ExpenseCategory.other =>
        isDark ? const Color(0xFF8AA29E) : const Color(0xFF6A7E7B),
    };
  }

  static String _formatShortAmount(double amount) {
    if (amount >= 1000) {
      final k = amount / 1000;
      return k >= 10 ? '\$${k.toStringAsFixed(0)}k' : '\$${k.toStringAsFixed(1)}k';
    }
    if (amount < 10 && (amount - amount.roundToDouble()).abs() > 0.05) {
      return '\$${amount.toStringAsFixed(1)}';
    }
    return '\$${amount.toStringAsFixed(0)}';
  }

  List<_MonthBucket> _buildBuckets(DateTime now) {
    final count = months < 1 ? 1 : months;
    final keys = List<DateTime>.generate(
      count,
      (i) => DateTime(now.year, now.month - (count - 1 - i)),
    );
    final maps = List<Map<ExpenseCategory, double>>.generate(
      count,
      (_) => <ExpenseCategory, double>{},
    );

    final start = keys.first;
    final endExclusive = DateTime(now.year, now.month + 1);

    for (final e in expenses) {
      if (e.amount <= 0) continue;
      final d = e.date;
      if (d.isBefore(start) || !d.isBefore(endExclusive)) continue;
      final idx = (d.year - start.year) * 12 + (d.month - start.month);
      if (idx < 0 || idx >= count) continue;
      maps[idx][e.category] = (maps[idx][e.category] ?? 0) + e.amount;
    }

    return List<_MonthBucket>.generate(count, (i) {
      final total = maps[i].values.fold(0.0, (s, v) => s + v);
      return _MonthBucket(
        month: keys[i],
        byCategory: maps[i],
        total: total,
      );
    });
  }

  String _tooltipFor(_MonthBucket bucket) {
    final label = DateFormat('MMM y').format(bucket.month);
    if (bucket.total <= 0) {
      return '$label: \$0.00';
    }
    final lines = <String>['$label: \$${bucket.total.toStringAsFixed(2)}'];
    for (final category in ExpenseCategory.values) {
      final amount = bucket.byCategory[category] ?? 0;
      if (amount > 0) {
        lines.add('${category.label}: \$${amount.toStringAsFixed(2)}');
      }
    }
    return lines.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final buckets = _buildBuckets(now);

    final windowTotal = buckets.fold(0.0, (s, b) => s + b.total);
    final maxTotal = buckets.fold(0.0, (m, b) => b.total > m ? b.total : m);

    final activeCategories = ExpenseCategory.values
        .where((c) => buckets.any((b) => (b.byCategory[c] ?? 0) > 0))
        .toList();

    final monthFmt = DateFormat('MMM');
    final gridColor = cs.outlineVariant.withValues(alpha: isDark ? 0.25 : 0.45);
    final emptyTrackColor =
        isDark ? const Color(0xFF233331) : const Color(0xFFEBF1EF);

    const double maxBarHeight = 112.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Monthly Trend',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Last ${buckets.length} mo • \$${windowTotal.toStringAsFixed(2)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: maxBarHeight + 46,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 22,
                    child: Container(height: 1, color: gridColor),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 22 + maxBarHeight / 2,
                    child: Container(height: 1, color: gridColor),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 22 + maxBarHeight,
                    child: Container(
                      height: 1,
                      color: cs.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.7),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: buckets.map((bucket) {
                      final isCurrentMonth = bucket.month.year == now.year &&
                          bucket.month.month == now.month;
                      final ratio =
                          maxTotal <= 0 ? 0.0 : (bucket.total / maxTotal);
                      final barHeight = bucket.total <= 0
                          ? 0.0
                          : (ratio * maxBarHeight).clamp(8.0, maxBarHeight);

                      final segments = ExpenseCategory.values
                          .where((c) => (bucket.byCategory[c] ?? 0) > 0)
                          .toList();

                      return Expanded(
                        child: Tooltip(
                          message: _tooltipFor(bucket),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SizedBox(
                                height: 18,
                                child: bucket.total > 0
                                    ? FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          _formatShortAmount(bucket.total),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: isCurrentMonth
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            color: isCurrentMonth
                                                ? cs.primary
                                                : cs.onSurfaceVariant,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(height: 4),
                              SizedBox(
                                height: maxBarHeight,
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: bucket.total <= 0
                                      ? Container(
                                          width: 24,
                                          height: 4,
                                          decoration: BoxDecoration(
                                            color: emptyTrackColor,
                                            borderRadius:
                                                BorderRadius.circular(99),
                                          ),
                                        )
                                      : ClipRRect(
                                          borderRadius:
                                              const BorderRadius.vertical(
                                            top: Radius.circular(7),
                                            bottom: Radius.circular(3),
                                          ),
                                          child: SizedBox(
                                            width: 26,
                                            height: barHeight,
                                            child: Column(
                                              children: segments.reversed
                                                  .map((category) {
                                                final value = bucket
                                                        .byCategory[category] ??
                                                    0;
                                                final segWeight = (value * 1000)
                                                    .round()
                                                    .clamp(1, 100000000);
                                                return Expanded(
                                                  flex: segWeight,
                                                  child: Container(
                                                    color: _categoryColor(
                                                      category,
                                                      isDark,
                                                    ),
                                                  ),
                                                );
                                              }).toList(),
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                height: 18,
                                child: Text(
                                  monthFmt.format(bucket.month),
                                  maxLines: 1,
                                  overflow: TextOverflow.fade,
                                  softWrap: false,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: isCurrentMonth
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: isCurrentMonth
                                        ? cs.primary
                                        : cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            if (activeCategories.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: activeCategories.map((category) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _categoryColor(category, isDark),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        category.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
