import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static bool _ffiInitialized = false;
  Database? _db;
  String? _overridePath;

  static bool get _isDesktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  static void ensureInitialized() {
    if (_ffiInitialized) return;
    if (_isDesktop) {
      sqfliteFfiInit();
      sqflite.databaseFactory = databaseFactoryFfi;
    }
    _ffiInitialized = true;
  }

  /// Allows tests to point to an isolated or in-memory SQLite database.
  void configureForTesting(String dbPath) {
    _overridePath = dbPath;
  }

  Future<String> getDatabasePath() async {
    if (_overridePath != null) return _overridePath!;
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    return p.join(dir.path, 'gst_billing_system.db');
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    ensureInitialized();
    final dbPath = await getDatabasePath();
    _db = await sqflite.openDatabase(
      dbPath,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
        await db.rawQuery('PRAGMA busy_timeout = 5000;');
        if (dbPath != inMemoryDatabasePath) {
          await db.rawQuery('PRAGMA journal_mode = WAL;');
          await db.rawQuery('PRAGMA synchronous = NORMAL;');
        }
      },
      onCreate: _onCreate,
    );
    return _db!;
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        address TEXT NOT NULL DEFAULT '',
        district TEXT NOT NULL DEFAULT '',
        state TEXT NOT NULL DEFAULT 'GUJARAT',
        pincode TEXT NOT NULL DEFAULT '',
        gstin TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL DEFAULT ''
      );
    ''');

    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        hsn_code TEXT NOT NULL DEFAULT '',
        rate REAL NOT NULL DEFAULT 0,
        cgst_rate REAL NOT NULL DEFAULT 9,
        sgst_rate REAL NOT NULL DEFAULT 9,
        unit TEXT NOT NULL DEFAULT 'PCS'
      );
    ''');

    await db.execute('''
      CREATE TABLE invoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_no TEXT NOT NULL,
        invoice_date TEXT NOT NULL,
        memo_type TEXT NOT NULL DEFAULT 'Cash/Debit Memo',
        copy_label TEXT NOT NULL DEFAULT 'Original/ Duplicate/ Triplicate',
        customer_id INTEGER,
        customer_name TEXT NOT NULL,
        customer_address TEXT NOT NULL DEFAULT '',
        customer_district TEXT NOT NULL DEFAULT '',
        customer_state TEXT NOT NULL DEFAULT '',
        customer_gstin TEXT NOT NULL DEFAULT '',
        challan_no TEXT NOT NULL DEFAULT '',
        challan_date TEXT NOT NULL DEFAULT '',
        order_no TEXT NOT NULL DEFAULT '',
        order_date TEXT NOT NULL DEFAULT '',
        transporter_name TEXT NOT NULL DEFAULT '',
        lr_no TEXT NOT NULL DEFAULT '',
        lr_date TEXT NOT NULL DEFAULT '',
        sub_total REAL NOT NULL DEFAULT 0,
        cgst_total REAL NOT NULL DEFAULT 0,
        sgst_total REAL NOT NULL DEFAULT 0,
        round_off REAL NOT NULL DEFAULT 0,
        auto_round_off INTEGER NOT NULL DEFAULT 1,
        grand_total REAL NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE invoice_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_id INTEGER NOT NULL,
        sr_no INTEGER NOT NULL,
        particulars TEXT NOT NULL,
        hsn_code TEXT NOT NULL DEFAULT '',
        qty REAL NOT NULL DEFAULT 1,
        rate REAL NOT NULL DEFAULT 0,
        cgst_rate REAL NOT NULL DEFAULT 9,
        sgst_rate REAL NOT NULL DEFAULT 9,
        taxable_amount REAL NOT NULL DEFAULT 0,
        cgst_amount REAL NOT NULL DEFAULT 0,
        sgst_amount REAL NOT NULL DEFAULT 0,
        total_amount REAL NOT NULL DEFAULT 0,
        FOREIGN KEY (invoice_id) REFERENCES invoices(id) ON DELETE CASCADE
      );
    ''');
  }
}
