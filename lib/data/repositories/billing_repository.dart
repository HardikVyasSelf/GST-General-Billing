import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../db/database_helper.dart';
import '../models/billing_models.dart';

class BillingRepository {
  BillingRepository._();

  static final BillingRepository instance = BillingRepository._();

  Future<Database> get _db => DatabaseHelper.instance.database;

  // ── Company Settings ──────────────────────────────────────────────────────

  Future<CompanySettings> getCompanySettings() async {
    final db = await _db;
    final rows = await db.query('settings');
    final map = <String, String>{
      for (final r in rows) r['key'] as String: r['value'] as String,
    };
    return CompanySettings.fromSettingsMap(map);
  }

  Future<void> saveCompanySettings(CompanySettings settings) async {
    final db = await _db;
    final entries = settings.toSettingsMap();
    await db.transaction((txn) async {
      for (final entry in entries.entries) {
        await txn.rawInsert(
          'INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)',
          [entry.key, entry.value],
        );
      }
    });
  }

  /// Copies a picked image (logo or stamp) into app support storage so it persists.
  Future<String> storeBrandImage(String sourcePath, String kind) async {
    final dir = await getApplicationSupportDirectory();
    final brandDir = Directory(p.join(dir.path, 'brand_assets'));
    await brandDir.create(recursive: true);
    final ext = p.extension(sourcePath).toLowerCase();
    final safeExt = ext.isEmpty ? '.png' : ext;
    final destPath = p.join(
      brandDir.path,
      '${kind}_${DateTime.now().millisecondsSinceEpoch}$safeExt',
    );
    await File(sourcePath).copy(destPath);
    return destPath;
  }

  // ── Customers ─────────────────────────────────────────────────────────────

  Future<List<Customer>> getCustomers({String query = ''}) async {
    final db = await _db;
    final trimmed = query.trim();
    final rows = trimmed.isEmpty
        ? await db.query('customers', orderBy: 'name COLLATE NOCASE ASC')
        : await db.query(
            'customers',
            where: 'name LIKE ? OR gstin LIKE ? OR district LIKE ?',
            whereArgs: ['%$trimmed%', '%$trimmed%', '%$trimmed%'],
            orderBy: 'name COLLATE NOCASE ASC',
          );
    return rows.map(Customer.fromMap).toList();
  }

  Future<int> saveCustomer(Customer customer) async {
    final db = await _db;
    if (customer.id == null) {
      return db.insert('customers', customer.toMap());
    }
    await db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
    return customer.id!;
  }

  Future<void> deleteCustomer(int id) async {
    final db = await _db;
    await db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }

  // ── Products ──────────────────────────────────────────────────────────────

  Future<List<ProductItem>> getProducts({String query = ''}) async {
    final db = await _db;
    final trimmed = query.trim();
    final rows = trimmed.isEmpty
        ? await db.query('products', orderBy: 'name COLLATE NOCASE ASC')
        : await db.query(
            'products',
            where: 'name LIKE ? OR hsn_code LIKE ?',
            whereArgs: ['%$trimmed%', '%$trimmed%'],
            orderBy: 'name COLLATE NOCASE ASC',
          );
    return rows.map(ProductItem.fromMap).toList();
  }

  Future<int> saveProduct(ProductItem product) async {
    final db = await _db;
    if (product.id == null) {
      return db.insert('products', product.toMap());
    }
    await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
    return product.id!;
  }

  Future<void> deleteProduct(int id) async {
    final db = await _db;
    await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  // ── Invoices ──────────────────────────────────────────────────────────────

  Future<List<Invoice>> getInvoices({String query = ''}) async {
    final db = await _db;
    final trimmed = query.trim();
    final invoiceRows = trimmed.isEmpty
        ? await db.query('invoices', orderBy: 'invoice_date DESC, id DESC')
        : await db.query(
            'invoices',
            where:
                'invoice_no LIKE ? OR customer_name LIKE ? OR customer_gstin LIKE ?',
            whereArgs: ['%$trimmed%', '%$trimmed%', '%$trimmed%'],
            orderBy: 'invoice_date DESC, id DESC',
          );

    if (invoiceRows.isEmpty) return [];

    final ids = invoiceRows.map((r) => r['id'] as int).toList();
    final placeholders = List.filled(ids.length, '?').join(',');
    final itemRows = await db.query(
      'invoice_items',
      where: 'invoice_id IN ($placeholders)',
      whereArgs: ids,
      orderBy: 'sr_no ASC',
    );

    final itemsByInvoice = <int, List<InvoiceItem>>{};
    for (final row in itemRows) {
      final item = InvoiceItem.fromMap(row);
      itemsByInvoice.putIfAbsent(item.invoiceId!, () => []).add(item);
    }

    return invoiceRows.map((row) {
      final id = row['id'] as int;
      return Invoice.fromMap(row, items: itemsByInvoice[id] ?? const []);
    }).toList();
  }

  Future<Invoice> saveInvoice(
    Invoice invoice, {
    bool incrementInvoiceCounter = true,
  }) async {
    final db = await _db;
    final savedId = await db.transaction((txn) async {
      int invoiceId;
      if (invoice.id == null) {
        invoiceId = await txn.insert('invoices', invoice.toMap());
        if (incrementInvoiceCounter) {
          final rows = await txn.query(
            'settings',
            where: 'key = ?',
            whereArgs: ['next_invoice_no'],
          );
          final currentNext = rows.isEmpty
              ? 1
              : (int.tryParse(rows.first['value'] as String) ?? 1);
          final trailingMatch =
              RegExp(r'(\d+)$').firstMatch(invoice.invoiceNo.trim());
          final numericPart = trailingMatch != null
              ? int.tryParse(trailingMatch.group(1)!)
              : null;
          final nextVal = (numericPart != null && numericPart >= currentNext)
              ? numericPart + 1
              : currentNext + 1;
          await txn.rawInsert(
            'INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)',
            ['next_invoice_no', nextVal.toString()],
          );
        }
      } else {
        invoiceId = invoice.id!;
        await txn.update(
          'invoices',
          invoice.toMap(),
          where: 'id = ?',
          whereArgs: [invoiceId],
        );
        await txn.delete(
          'invoice_items',
          where: 'invoice_id = ?',
          whereArgs: [invoiceId],
        );
      }

      for (var i = 0; i < invoice.items.length; i++) {
        final item = invoice.items[i].copyWith(srNo: i + 1);
        await txn.insert(
          'invoice_items',
          item.copyWith(id: null).toMap(invoiceId),
        );
      }
      return invoiceId;
    });

    final rows = await db.query(
      'invoices',
      where: 'id = ?',
      whereArgs: [savedId],
    );
    final itemRows = await db.query(
      'invoice_items',
      where: 'invoice_id = ?',
      whereArgs: [savedId],
      orderBy: 'sr_no ASC',
    );
    return Invoice.fromMap(
      rows.first,
      items: itemRows.map(InvoiceItem.fromMap).toList(),
    );
  }

  Future<void> deleteInvoice(int id) async {
    final db = await _db;
    await db.delete('invoices', where: 'id = ?', whereArgs: [id]);
  }
}
