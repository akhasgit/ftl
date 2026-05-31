import 'package:cloud_firestore/cloud_firestore.dart';

enum FinanceType { income, expense }

class FinanceEntry {
  final String id;
  final FinanceType type;
  final double amount;
  final String currency;
  final String category;
  final String description;
  final DateTime date;
  final bool recurring;
  final String? recurringInterval;
  final String source; // "user" or "hermes"
  final String? hermesSessionId;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const FinanceEntry({
    required this.id,
    required this.type,
    required this.amount,
    this.currency = 'USD',
    required this.category,
    required this.description,
    required this.date,
    this.recurring = false,
    this.recurringInterval,
    this.source = 'user',
    this.hermesSessionId,
    required this.createdAt,
    this.updatedAt,
  });

  bool get isIncome => type == FinanceType.income;

  Map<String, dynamic> toMap() => {
        'type': type.name,
        'amount': amount,
        'currency': currency,
        'category': category,
        'description': description,
        'date': Timestamp.fromDate(date),
        'recurring': recurring,
        'recurringInterval': recurringInterval,
        'source': source,
        'hermesSessionId': hermesSessionId,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
      };

  static DateTime? _ts(dynamic v) =>
      v is Timestamp ? v.toDate() : (v is DateTime ? v : null);

  factory FinanceEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    return FinanceEntry(
      id: doc.id,
      type: m['type'] == 'income' ? FinanceType.income : FinanceType.expense,
      amount: ((m['amount'] ?? 0) as num).toDouble(),
      currency: (m['currency'] ?? 'USD') as String,
      category: (m['category'] ?? 'Other') as String,
      description: (m['description'] ?? '') as String,
      date: _ts(m['date']) ?? DateTime.now(),
      recurring: (m['recurring'] ?? false) as bool,
      recurringInterval: m['recurringInterval'] as String?,
      source: (m['source'] ?? 'user') as String,
      hermesSessionId: m['hermesSessionId'] as String?,
      createdAt: _ts(m['createdAt']) ?? DateTime.now(),
      updatedAt: _ts(m['updatedAt']),
    );
  }
}
