import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _db;

  // ─── Bump this ONLY when you add new migrations in _onUpgrade ───────────────
  static const int _currentVersion = 2;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'dfinance.db');
    return openDatabase(
      path,
      version: _currentVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // ── Called only on FIRST INSTALL (fresh database) ───────────────────────────
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        opening_balance REAL NOT NULL DEFAULT 0,
        current_balance REAL NOT NULL DEFAULT 0,
        icon TEXT,
        color TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        account_id INTEGER NOT NULL,
        category TEXT NOT NULL,
        note TEXT,
        transaction_date TEXT NOT NULL,
        transaction_time TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT,
        FOREIGN KEY (account_id) REFERENCES accounts(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE bills (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        amount REAL NOT NULL,
        account_id INTEGER,
        category TEXT,
        due_date TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'unpaid',
        repeat_type TEXT NOT NULL DEFAULT 'none',
        note TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT,
        FOREIGN KEY (account_id) REFERENCES accounts(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE recurring_income (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        amount REAL NOT NULL,
        account_id INTEGER NOT NULL,
        category TEXT NOT NULL,
        start_date TEXT NOT NULL,
        next_date TEXT NOT NULL,
        frequency TEXT NOT NULL DEFAULT 'monthly',
        is_active INTEGER NOT NULL DEFAULT 1,
        note TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT,
        FOREIGN KEY (account_id) REFERENCES accounts(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE settings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        key TEXT NOT NULL UNIQUE,
        value TEXT NOT NULL
      )
    ''');

    // Insert default settings
    await db.insert('settings', {'key': 'currency_symbol', 'value': '৳'});
    await db.insert('settings', {'key': 'currency_code', 'value': 'BDT'});
    await db.insert('settings', {'key': 'username', 'value': 'admin'});
    // TODO: Replace plain-text password with secure storage/hash in a future version.
    await db.insert('settings', {'key': 'password', 'value': '123456'});
  }

  // ── Called on EXISTING INSTALLS when _currentVersion increases ──────────────
  // RULES:
  //  • Never DROP tables — always ADD or ALTER.
  //  • Wrap every ALTER TABLE in _safeAlter (SQLite has no IF NOT EXISTS for columns).
  //  • Each version block is cumulative: use  if (oldVersion < X) { ... }
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // ── v1 → v2: reserved – add real migrations below as the schema evolves ──
    // Example (uncomment and fill in when you need a new column):
    //
    //   if (oldVersion < 2) {
    //     await _safeAlter(
    //       db, 'ALTER TABLE transactions ADD COLUMN tag TEXT',
    //     );
    //   }
  }

  /// Runs an ALTER TABLE statement and silently swallows "duplicate column"
  /// errors, so it is safe to re-run on a DB that already has the column.
  Future<void> _safeAlter(Database db, String sql) async {
    try {
      await db.execute(sql);
    } catch (_) {
      // Column already exists or other non-fatal schema issue — skip.
    }
  }

  /// Deletes all user data (accounts, transactions, bills, recurring income)
  /// while preserving app settings.  Only called from the user-facing
  /// "Reset all data" button in the More screen.
  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('transactions');
    await db.delete('bills');
    await db.delete('recurring_income');
    await db.delete('accounts');
  }
}
