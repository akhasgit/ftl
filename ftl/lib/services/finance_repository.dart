import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/finance_entry.dart';

class FinanceRepository {
  final FirebaseFirestore _db;
  final String uid;

  FinanceRepository(this._db, this.uid);

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('users').doc(uid).collection('finance');

  Stream<List<FinanceEntry>> watchAll() {
    return _col
        .orderBy('date', descending: true)
        .snapshots()
        .map((s) => s.docs.map(FinanceEntry.fromDoc).toList());
  }

  Stream<List<FinanceEntry>> watchMonth(int year, int month) {
    final start = DateTime(year, month);
    final end = DateTime(year, month + 1);
    return _col
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThan: Timestamp.fromDate(end))
        .orderBy('date', descending: true)
        .snapshots()
        .map((s) => s.docs.map(FinanceEntry.fromDoc).toList());
  }

  Future<String> createEntry({
    required FinanceType type,
    required double amount,
    String currency = 'USD',
    required String category,
    required String description,
    required DateTime date,
    bool recurring = false,
    String? recurringInterval,
    String source = 'user',
    String? hermesSessionId,
  }) async {
    final doc = _col.doc();
    final now = DateTime.now();
    final entry = FinanceEntry(
      id: doc.id,
      type: type,
      amount: amount,
      currency: currency,
      category: category,
      description: description,
      date: date,
      recurring: recurring,
      recurringInterval: recurringInterval,
      source: source,
      hermesSessionId: hermesSessionId,
      createdAt: now,
    );
    await doc.set(entry.toMap());
    return doc.id;
  }

  Future<void> updateEntry(String id, Map<String, dynamic> patch) async {
    patch['updatedAt'] = Timestamp.fromDate(DateTime.now());
    await _col.doc(id).update(patch);
  }

  Future<void> deleteEntry(String id) => _col.doc(id).delete();
}
