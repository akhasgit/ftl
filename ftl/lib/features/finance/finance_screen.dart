import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../models/finance_entry.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/empty_state.dart';
import '../account/account_sheet.dart';
import 'add_entry_sheet.dart';

class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(financeEntriesProvider);
    final summary = ref.watch(monthlySummaryProvider);
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final currencyFmt = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    final now = DateTime.now();
    final monthLabel = DateFormat.yMMMM().format(now);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Finance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Account',
            onPressed: () => _openAccountSheet(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddEntry(context),
        child: const Icon(Icons.add),
      ),
      body: entriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (entries) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              _SummaryCard(
                monthLabel: monthLabel,
                income: summary.income,
                expenses: summary.expenses,
                balance: summary.balance,
                currencyFmt: currencyFmt,
              ),
              const SizedBox(height: 24),
              if (entries.isEmpty)
                const EmptyState(
                  title: 'No entries yet',
                  subtitle: 'Add income or expenses, or ask Hermes.',
                  icon: Icons.account_balance_wallet_outlined,
                )
              else ...[
                Text('ALL ENTRIES',
                    style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: 8),
                for (final entry in entries)
                  _EntryTile(entry: entry, currencyFmt: currencyFmt),
              ],
            ],
          );
        },
      ),
    );
  }

  void _openAddEntry(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AddEntrySheet(),
    );
  }

  void _openAccountSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AccountSheet(),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String monthLabel;
  final double income;
  final double expenses;
  final double balance;
  final NumberFormat currencyFmt;
  const _SummaryCard({
    required this.monthLabel,
    required this.income,
    required this.expenses,
    required this.balance,
    required this.currencyFmt,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(monthLabel,
                style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 12),
            Text(
              currencyFmt.format(balance),
              style: tt.headlineMedium?.copyWith(
                color: balance >= 0
                    ? const Color(0xFF5C7A4E)
                    : cs.error,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text('Balance', style: tt.bodySmall),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _SummaryItem(
                    label: 'Income',
                    value: currencyFmt.format(income),
                    color: const Color(0xFF5C7A4E),
                    icon: Icons.arrow_downward,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryItem(
                    label: 'Expenses',
                    value: currencyFmt.format(expenses),
                    color: cs.error,
                    icon: Icons.arrow_upward,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _SummaryItem({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: tt.titleSmall?.copyWith(color: color)),
            Text(label, style: tt.bodySmall),
          ],
        ),
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  final FinanceEntry entry;
  final NumberFormat currencyFmt;
  const _EntryTile({required this.entry, required this.currencyFmt});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isIncome = entry.isIncome;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        tileColor: cs.surface,
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: (isIncome
                  ? const Color(0xFF5C7A4E)
                  : cs.error)
              .withValues(alpha: 0.12),
          child: Icon(
            isIncome ? Icons.arrow_downward : Icons.arrow_upward,
            size: 18,
            color: isIncome ? const Color(0xFF5C7A4E) : cs.error,
          ),
        ),
        title: Text(entry.description, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Row(
          children: [
            Text(entry.category, style: tt.bodySmall),
            if (entry.source == 'hermes') ...[
              const SizedBox(width: 6),
              Icon(Icons.auto_awesome, size: 12, color: cs.primary),
            ],
          ],
        ),
        trailing: Text(
          '${isIncome ? '+' : '-'}${currencyFmt.format(entry.amount)}',
          style: tt.titleSmall?.copyWith(
            color: isIncome ? const Color(0xFF5C7A4E) : cs.error,
          ),
        ),
      ),
    );
  }
}
