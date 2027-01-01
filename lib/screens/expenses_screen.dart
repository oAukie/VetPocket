import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/expense_entry.dart';
import '../services/expense_export_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/monthly_expense_chart.dart';
import '../widgets/status_badge.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String? _petFilterId;
  bool _isExporting = false;

  Future<void> _exportCsv(List<ExpenseEntry> expenses) async {
    if (_isExporting) return;
    if (expenses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No expenses to export yet.')),
      );
      return;
    }

    final state = context.read<AppState>();
    setState(() => _isExporting = true);
    try {
      await ExpenseExportService.exportAndShareCsv(
        expenses: expenses,
        petNameFor: (petId) => state.petById(petId)?.name ?? 'Pet',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Exported ${expenses.length} expense${expenses.length == 1 ? '' : 's'} to CSV.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to export CSV: $e')),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _showBudgetDialog() async {
    final state = context.read<AppState>();
    final current = state.monthlyBudget;
    final budgetCtrl = TextEditingController(
      text: current > 0
          ? (current == current.roundToDouble()
              ? current.toStringAsFixed(0)
              : current.toStringAsFixed(2))
          : '',
    );
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(current > 0 ? 'Edit Monthly Budget' : 'Set Monthly Budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Get alerted when your spending for the current month reaches 80% or exceeds your budget.',
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: budgetCtrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Monthly Budget (\$)',
                  hintText: 'e.g., 250.00',
                  errorText: errorText,
                ),
                onChanged: (_) {
                  if (errorText != null) setLocal(() => errorText = null);
                },
              ),
            ],
          ),
          actions: [
            if (current > 0)
              TextButton(
                onPressed: () async {
                  await state.setMonthlyBudget(0);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(ctx).colorScheme.error,
                ),
                child: const Text('Clear'),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final raw = budgetCtrl.text.trim();
                final parsed = double.tryParse(raw);
                if (raw.isEmpty || parsed == null || parsed < 0) {
                  setLocal(
                    () => errorText = 'Enter a valid amount (0 to clear).',
                  );
                  return;
                }
                await state.setMonthlyBudget(parsed);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    budgetCtrl.dispose();
  }

  Widget _buildMonthlyBudgetCard(BuildContext context, AppState state) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final spent = state.currentMonthSpending;
    final budget = state.monthlyBudget;
    final monthLabel = DateFormat('MMMM').format(DateTime.now());

    if (budget <= 0) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: cs.primaryContainer,
                child: Icon(
                  Icons.account_balance_wallet_outlined,
                  color: cs.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$monthLabel Budget',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '\$${spent.toStringAsFixed(2)} spent this month • No limit set',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _showBudgetDialog,
                child: const Text('Set'),
              ),
            ],
          ),
        ),
      );
    }

    final rawRatio = spent / budget;
    final percent = (rawRatio * 100).round();
    final isOver = rawRatio >= 1.0;
    final isWarn = !isOver && rawRatio >= 0.8;

    final barColor = isOver
        ? (isDark ? const Color(0xFFEF7E7E) : AppColors.coralAlert)
        : (isWarn ? AppColors.amberWarn : cs.primary);

    final coralBg = isDark ? const Color(0xFF422020) : AppColors.coralSoft;
    final coralFg = isDark ? const Color(0xFFF5A0A0) : const Color(0xFFA02E2E);
    final amberBg = isDark ? const Color(0xFF3E2D16) : AppColors.amberSoft;
    final amberFg = isDark ? const Color(0xFFF6BE7D) : const Color(0xFF9C5712);

    final overBy = spent - budget;
    final remaining = budget - spent;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '$monthLabel Budget',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      if (isOver)
                        const StatusBadge(
                          label: 'Over Budget',
                          icon: Icons.error_outline_rounded,
                          tone: BadgeTone.danger,
                        )
                      else if (isWarn)
                        StatusBadge(
                          label: '$percent% Used',
                          icon: Icons.warning_amber_rounded,
                          tone: BadgeTone.warning,
                        ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _showBudgetDialog,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                  child: const Text('Edit'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '\$${spent.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: isOver
                              ? coralFg
                              : (isWarn ? amberFg : cs.onSurface),
                        ),
                      ),
                      Text(
                        'of \$${budget.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$percent%',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isOver
                        ? coralFg
                        : (isWarn ? amberFg : cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: rawRatio.clamp(0.0, 1.0),
                minHeight: 8,
                color: barColor,
                backgroundColor:
                    cs.surfaceContainerHighest.withValues(alpha: 0.65),
              ),
            ),
            if (isOver) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: coralBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline_rounded, size: 18, color: coralFg),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Over budget by \$${overBy.toStringAsFixed(2)} this month.',
                        style: TextStyle(
                          color: coralFg,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (isWarn) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: amberBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 18, color: amberFg),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Approaching budget limit — \$${remaining.toStringAsFixed(2)} remaining.',
                        style: TextStyle(
                          color: amberFg,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const SizedBox(height: 6),
              Text(
                '\$${remaining.toStringAsFixed(2)} remaining for $monthLabel',
                style: TextStyle(
                  fontSize: 12,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showAddExpenseDialog() async {
    final state = context.read<AppState>();
    if (state.pets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a pet first before logging expenses.')),
      );
      return;
    }

    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String petId = _petFilterId ?? state.pets.first.id;
    ExpenseCategory category = ExpenseCategory.medicine;
    DateTime date = DateTime.now();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Expense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: petId,
                  decoration: const InputDecoration(labelText: 'Pet'),
                  items: state.pets
                      .map((p) => DropdownMenuItem(
                            value: p.id,
                            child: Text('${p.species.emoji} ${p.name}'),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => petId = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<ExpenseCategory>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: ExpenseCategory.values
                      .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => category = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Item / Description *',
                    hintText: 'e.g., Apoquel 30-day refill',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount (\$) *',
                    hintText: 'e.g., 64.50',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes (opt.)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (titleCtrl.text.trim().isEmpty || amount <= 0) return;
                await state.saveExpense(ExpenseEntry(
                  id: '',
                  petId: petId,
                  category: category,
                  title: titleCtrl.text.trim(),
                  amount: amount,
                  date: date,
                  notes: notesCtrl.text.trim(),
                ));
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();
    amountCtrl.dispose();
    notesCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final all = state.combinedExpenses;
    final filtered = _petFilterId == null
        ? all
        : all.where((e) => e.petId == _petFilterId).toList();
    final total = filtered.fold(0.0, (s, e) => s + e.amount);

    final byCategory = <ExpenseCategory, double>{};
    for (final e in filtered) {
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pet Expenses'),
        actions: [
          IconButton(
            tooltip: 'Export CSV',
            onPressed: _isExporting ? null : () => _exportCsv(filtered),
            icon: _isExporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.file_download_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddExpenseDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Expense'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.tealPrimary, AppColors.tealDeep],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TOTAL TRACKED SPEND',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Includes vet visit costs + logged medicine & care expenses',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildMonthlyBudgetCard(context, state),
          if (state.pets.length > 1) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All Pets'),
                    selected: _petFilterId == null,
                    onSelected: (_) => setState(() => _petFilterId = null),
                  ),
                  const SizedBox(width: 8),
                  ...state.pets.map((p) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text('${p.species.emoji} ${p.name}'),
                          selected: _petFilterId == p.id,
                          onSelected: (_) => setState(() => _petFilterId = p.id),
                        ),
                      )),
                ],
              ),
            ),
          ],
          if (filtered.isNotEmpty) ...[
            const SizedBox(height: 16),
            MonthlyExpenseChart(expenses: filtered),
          ],
          if (byCategory.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'By Category',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: byCategory.entries.map((entry) {
                    final ratio = total <= 0 ? 0.0 : (entry.value / total);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Text(
                                entry.key.label,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const Spacer(),
                              Text(
                                '\$${entry.value.toStringAsFixed(2)}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 6,
                              backgroundColor:
                                  cs.surfaceContainerHighest.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Text(
            'History (${filtered.length})',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          if (filtered.isEmpty)
            EmptyStateCard(
              icon: Icons.payments_outlined,
              title: 'No expenses recorded yet',
              message:
                  'Costs saved on Vet Visits appear automatically here. Tap Add Expense to log refills, vaccines, or supplies.',
              actionLabel: 'Add Expense',
              onAction: _showAddExpenseDialog,
            )
          else
            ...filtered.map((e) {
              final pet = state.petById(e.petId);
              final isFromVisit = e.id.startsWith('visit-');
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: cs.primaryContainer,
                      child: Icon(
                        isFromVisit
                            ? Icons.local_hospital_outlined
                            : Icons.receipt_long_outlined,
                        color: cs.primary,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      e.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${pet?.name ?? 'Pet'} • ${DateFormat('MMM d, y').format(e.date)}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StatusBadge(
                          label: '\$${e.amount.toStringAsFixed(2)}',
                          tone: BadgeTone.warning,
                        ),
                        if (!isFromVisit)
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 19),
                            onPressed: () => state.deleteExpense(e.id),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
