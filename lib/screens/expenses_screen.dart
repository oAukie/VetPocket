import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/expense_entry.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String? _petFilterId;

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
      appBar: AppBar(title: const Text('Pet Expenses')),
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
