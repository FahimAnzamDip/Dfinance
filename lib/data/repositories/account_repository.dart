import 'package:sqflite/sqflite.dart';
import '../db/database_helper.dart';
import '../models/account_model.dart';

class AccountRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<Database> get _db async => _dbHelper.database;

  Future<int> createAccount(AccountModel account) async {
    final db = await _db;
    return db.insert('accounts', account.toMap());
  }

  Future<List<AccountModel>> getAccounts() async {
    final db = await _db;
    final maps = await db.query('accounts', orderBy: 'created_at ASC');
    return maps.map(AccountModel.fromMap).toList();
  }

  Future<AccountModel?> getAccountById(int id) async {
    final db = await _db;
    final maps = await db.query('accounts', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return AccountModel.fromMap(maps.first);
  }

  Future<int> updateAccount(AccountModel account) async {
    final db = await _db;
    return db.update(
      'accounts',
      account.toMap(),
      where: 'id = ?',
      whereArgs: [account.id],
    );
  }

  Future<int> deleteAccount(int id) async {
    final db = await _db;
    return db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getTotalBalance() async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT SUM(current_balance) as total FROM accounts',
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<void> updateAccountBalance(int accountId, double newBalance) async {
    final db = await _db;
    await db.update(
      'accounts',
      {'current_balance': newBalance, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [accountId],
    );
  }
}
