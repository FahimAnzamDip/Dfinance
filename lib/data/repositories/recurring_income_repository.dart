import 'package:sqflite/sqflite.dart';
import '../db/database_helper.dart';
import '../models/recurring_income_model.dart';

class RecurringIncomeRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<Database> get _db async => _dbHelper.database;

  static const String _joinQuery = '''
    SELECT r.*, a.name as account_name
    FROM recurring_income r
    JOIN accounts a ON r.account_id = a.id
  ''';

  Future<int> createRecurringIncome(RecurringIncomeModel item) async {
    final db = await _db;
    return db.insert('recurring_income', item.toMap());
  }

  Future<List<RecurringIncomeModel>> getRecurringIncomes() async {
    final db = await _db;
    final maps = await db.rawQuery(
      '$_joinQuery ORDER BY r.next_date ASC',
    );
    return maps.map(RecurringIncomeModel.fromMap).toList();
  }

  Future<List<RecurringIncomeModel>> getActiveRecurringIncomes() async {
    final db = await _db;
    final maps = await db.rawQuery(
      '$_joinQuery WHERE r.is_active = 1 ORDER BY r.next_date ASC',
    );
    return maps.map(RecurringIncomeModel.fromMap).toList();
  }

  Future<List<RecurringIncomeModel>> getDueRecurringIncomes(String today) async {
    final db = await _db;
    final maps = await db.rawQuery(
      '$_joinQuery WHERE r.is_active = 1 AND r.next_date <= ? ORDER BY r.next_date ASC',
      [today],
    );
    return maps.map(RecurringIncomeModel.fromMap).toList();
  }

  Future<int> updateRecurringIncome(RecurringIncomeModel item) async {
    final db = await _db;
    return db.update(
      'recurring_income',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteRecurringIncome(int id) async {
    final db = await _db;
    return db.delete('recurring_income', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateNextDate(int id, String nextDate) async {
    final db = await _db;
    await db.update(
      'recurring_income',
      {'next_date': nextDate, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
