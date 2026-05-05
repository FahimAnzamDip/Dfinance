import 'package:sqflite/sqflite.dart';
import '../db/database_helper.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<Database> get _db async => _dbHelper.database;

  static const String _joinQuery = '''
    SELECT t.*, a.name as account_name
    FROM transactions t
    JOIN accounts a ON t.account_id = a.id
  ''';

  Future<int> createTransaction(TransactionModel transaction) async {
    final db = await _db;
    return db.insert('transactions', transaction.toMap());
  }

  Future<List<TransactionModel>> getTransactions() async {
    final db = await _db;
    final maps = await db.rawQuery(
      '$_joinQuery ORDER BY t.transaction_date DESC, t.transaction_time DESC',
    );
    return maps.map(TransactionModel.fromMap).toList();
  }

  Future<List<TransactionModel>> getTransactionsByDate(String date) async {
    final db = await _db;
    final maps = await db.rawQuery(
      '$_joinQuery WHERE t.transaction_date = ? ORDER BY t.transaction_time DESC',
      [date],
    );
    return maps.map(TransactionModel.fromMap).toList();
  }

  Future<List<TransactionModel>> getTransactionsBetweenDates(
    String startDate,
    String endDate,
  ) async {
    final db = await _db;
    final maps = await db.rawQuery(
      '$_joinQuery WHERE t.transaction_date BETWEEN ? AND ? ORDER BY t.transaction_date DESC, t.transaction_time DESC',
      [startDate, endDate],
    );
    return maps.map(TransactionModel.fromMap).toList();
  }

  Future<List<TransactionModel>> getTransactionsByType(String type) async {
    final db = await _db;
    final maps = await db.rawQuery(
      '$_joinQuery WHERE t.type = ? ORDER BY t.transaction_date DESC, t.transaction_time DESC',
      [type],
    );
    return maps.map(TransactionModel.fromMap).toList();
  }

  Future<List<TransactionModel>> getTransactionsByTypes(List<String> types) async {
    final db = await _db;
    final placeholders = List.filled(types.length, '?').join(', ');
    final maps = await db.rawQuery(
      '$_joinQuery WHERE t.type IN ($placeholders) ORDER BY t.transaction_date DESC, t.transaction_time DESC',
      types,
    );
    return maps.map(TransactionModel.fromMap).toList();
  }

  Future<int> updateTransaction(TransactionModel transaction) async {
    final db = await _db;
    return db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<int> deleteTransaction(int id) async {
    final db = await _db;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getTotalIncomeBetweenDates(
    String startDate,
    String endDate,
  ) async {
    final db = await _db;
    final result = await db.rawQuery(
      "SELECT SUM(amount) as total FROM transactions WHERE type = 'income' AND transaction_date BETWEEN ? AND ?",
      [startDate, endDate],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getTotalExpenseBetweenDates(
    String startDate,
    String endDate,
  ) async {
    final db = await _db;
    final result = await db.rawQuery(
      "SELECT SUM(amount) as total FROM transactions WHERE type = 'expense' AND transaction_date BETWEEN ? AND ?",
      [startDate, endDate],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<List<Map<String, dynamic>>> getDailyFlowBetweenDates(
    String startDate,
    String endDate,
  ) async {
    final db = await _db;
    return db.rawQuery(
      '''
      SELECT
        transaction_date,
        SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END) AS income,
        SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END) AS expense
      FROM transactions
      WHERE transaction_date BETWEEN ? AND ?
      GROUP BY transaction_date
      ORDER BY transaction_date ASC
      ''',
      [startDate, endDate],
    );
  }

  Future<TransactionModel?> getTransactionById(int id) async {
    final db = await _db;
    final maps = await db.rawQuery(
      '$_joinQuery WHERE t.id = ?',
      [id],
    );
    if (maps.isEmpty) return null;
    return TransactionModel.fromMap(maps.first);
  }
}
