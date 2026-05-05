import 'package:sqflite/sqflite.dart';
import '../db/database_helper.dart';
import '../models/bill_model.dart';
import '../models/transaction_model.dart';
import '../../core/utils/date_helper.dart';

class BillRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<Database> get _db async => _dbHelper.database;

  Future<int> createBill(BillModel bill) async {
    final db = await _db;
    return db.insert('bills', bill.toMap());
  }

  Future<List<BillModel>> getBills() async {
    final db = await _db;
    final maps = await db.query('bills', orderBy: 'due_date ASC');
    return maps.map(BillModel.fromMap).toList();
  }

  Future<List<BillModel>> getUnpaidBills() async {
    final db = await _db;
    final maps = await db.query(
      'bills',
      where: "status = 'unpaid'",
      orderBy: 'due_date ASC',
    );
    return maps.map(BillModel.fromMap).toList();
  }

  Future<List<BillModel>> getPaidBills() async {
    final db = await _db;
    final maps = await db.query(
      'bills',
      where: "status = 'paid'",
      orderBy: 'due_date DESC',
    );
    return maps.map(BillModel.fromMap).toList();
  }

  Future<List<BillModel>> getBillsDueToday(String today) async {
    final db = await _db;
    final maps = await db.query(
      'bills',
      where: "status = 'unpaid' AND due_date = ?",
      whereArgs: [today],
      orderBy: 'due_date ASC',
    );
    return maps.map(BillModel.fromMap).toList();
  }

  Future<List<BillModel>> getUpcomingBills(String today) async {
    final db = await _db;
    final maps = await db.query(
      'bills',
      where: "status = 'unpaid' AND due_date > ?",
      whereArgs: [today],
      orderBy: 'due_date ASC',
    );
    return maps.map(BillModel.fromMap).toList();
  }

  Future<List<BillModel>> getOverdueBills(String today) async {
    final db = await _db;
    final maps = await db.query(
      'bills',
      where: "status = 'unpaid' AND due_date < ?",
      whereArgs: [today],
      orderBy: 'due_date ASC',
    );
    return maps.map(BillModel.fromMap).toList();
  }

  Future<int> updateBill(BillModel bill) async {
    final db = await _db;
    return db.update(
      'bills',
      bill.toMap(),
      where: 'id = ?',
      whereArgs: [bill.id],
    );
  }

  Future<int> deleteBill(int id) async {
    final db = await _db;
    return db.delete('bills', where: 'id = ?', whereArgs: [id]);
  }

  /// Marks bill as paid and creates an expense transaction.
  /// Caller must also update account balance.
  /// For recurring bills (repeatType != 'none'), automatically creates
  /// the next occurrence with the computed next due date.
  Future<TransactionModel?> markBillAsPaid(int billId, int accountId) async {
    final db = await _db;
    final maps = await db.query('bills', where: 'id = ?', whereArgs: [billId]);
    if (maps.isEmpty) return null;
    final bill = BillModel.fromMap(maps.first);

    final now = DateTime.now().toIso8601String();
    final today = DateHelper.todayIso();
    final time = DateHelper.currentTimeHm();

    final transaction = TransactionModel(
      type: 'expense',
      amount: bill.amount,
      accountId: accountId,
      category: bill.category ?? 'Bills',
      note: 'Paid bill: ${bill.name}',
      transactionDate: today,
      transactionTime: time,
      createdAt: now,
    );

    await db.insert('transactions', transaction.toMap());
    await db.update(
      'bills',
      {'status': 'paid', 'account_id': accountId, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [billId],
    );

    // Auto-schedule next occurrence for recurring bills
    if (bill.repeatType != 'none') {
      final nextDueDate = DateHelper.addFrequencyToDate(bill.dueDate, bill.repeatType);
      final nextBill = BillModel(
        name: bill.name,
        amount: bill.amount,
        accountId: bill.accountId,
        category: bill.category,
        dueDate: nextDueDate,
        status: 'unpaid',
        repeatType: bill.repeatType,
        note: bill.note,
        createdAt: now,
      );
      await db.insert('bills', nextBill.toMap());
    }

    return transaction;
  }

  Future<Map<String, int>> getBillStatusCounts(String today) async {
    final db = await _db;
    final result = await db.rawQuery('''
      SELECT
        SUM(CASE WHEN status = 'unpaid' AND due_date = ? THEN 1 ELSE 0 END) AS due_today,
        SUM(CASE WHEN status = 'unpaid' AND due_date > ? THEN 1 ELSE 0 END) AS upcoming,
        SUM(CASE WHEN status = 'unpaid' AND due_date < ? THEN 1 ELSE 0 END) AS overdue,
        SUM(CASE WHEN status = 'paid' THEN 1 ELSE 0 END) AS paid
      FROM bills
    ''', [today, today, today]);

    if (result.isEmpty) return {'due_today': 0, 'upcoming': 0, 'overdue': 0, 'paid': 0};
    final row = result.first;
    return {
      'due_today': (row['due_today'] as int?) ?? 0,
      'upcoming': (row['upcoming'] as int?) ?? 0,
      'overdue': (row['overdue'] as int?) ?? 0,
      'paid': (row['paid'] as int?) ?? 0,
    };
  }
}
