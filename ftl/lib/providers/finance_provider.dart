import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/finance_entry.dart';
import '../services/finance_repository.dart';
import 'auth_provider.dart';
import 'firestore_provider.dart';

final financeRepositoryProvider = Provider<FinanceRepository?>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return null;
  return FinanceRepository(ref.watch(firestoreProvider), uid);
});

final financeEntriesProvider = StreamProvider<List<FinanceEntry>>((ref) {
  final repo = ref.watch(financeRepositoryProvider);
  if (repo == null) return Stream.value(const <FinanceEntry>[]);
  return repo.watchAll();
});

final monthlyEntriesProvider =
    StreamProvider.family<List<FinanceEntry>, ({int year, int month})>(
        (ref, period) {
  final repo = ref.watch(financeRepositoryProvider);
  if (repo == null) return Stream.value(const <FinanceEntry>[]);
  return repo.watchMonth(period.year, period.month);
});

final monthlySummaryProvider = Provider<_MonthlySummary>((ref) {
  final now = DateTime.now();
  final entries = ref
      .watch(monthlyEntriesProvider((year: now.year, month: now.month)))
      .asData
      ?.value ?? const <FinanceEntry>[];
  double income = 0;
  double expenses = 0;
  for (final e in entries) {
    if (e.isIncome) {
      income += e.amount;
    } else {
      expenses += e.amount;
    }
  }
  return _MonthlySummary(income: income, expenses: expenses);
});

class _MonthlySummary {
  final double income;
  final double expenses;
  double get balance => income - expenses;
  const _MonthlySummary({required this.income, required this.expenses});
}
