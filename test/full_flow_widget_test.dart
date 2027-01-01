import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gst_billing_system/data/db/database_helper.dart';
import 'package:gst_billing_system/data/models/billing_models.dart';
import 'package:gst_billing_system/main.dart';
import 'package:gst_billing_system/services/invoice_pdf_service.dart';
import 'package:gst_billing_system/services/license_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timed out waiting for $finder');
}

Future<void> _pumpFrames(WidgetTester tester, {int count = 10}) async {
  for (var i = 0; i < count; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
}

void main() {
  setUpAll(() async {
    DatabaseHelper.ensureInitialized();
    DatabaseHelper.instance.configureForTesting(inMemoryDatabasePath);
    await LicenseService.instance.getRequestCode();
  });

  tearDownAll(() async {
    await DatabaseHelper.instance.close();
  });

  testWidgets(
    'Detailed full flow: activation, masters, all bill types, edit, delete, search, and PDFs',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 950);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const ProviderScope(child: BillingApp()));
      await _pumpUntilFound(tester, find.text('Activate Billing Software'));

      // 1. Activate Software
      final requestCode = await LicenseService.instance.getRequestCode();
      final validKey = LicenseService.computeExpectedActivationKey(
        requestCode,
        expiryDate: DateTime.now().add(const Duration(days: 365)),
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Business / Customer Name (Optional)'),
        'Akshar Elektrotekniks',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Activation Key'),
        validKey,
      );
      await tester.tap(find.text('Activate Software'));
      await _pumpUntilFound(tester, find.text('New Tax Invoice'));
      await _pumpUntilFound(
        tester,
        find.widgetWithText(TextField, 'Invoice No. *'),
      );

      // 2. Add Customer & Product in Masters first so we can test pickers
      await tester.tap(find.text('Masters'));
      await _pumpUntilFound(tester, find.text('Add Customer'));
      await tester.tap(find.text('Add Customer'));
      await _pumpUntilFound(
        tester,
        find.widgetWithText(TextField, 'Customer / Company Name *'),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Customer / Company Name *'),
        'M/s. KAVYON ENTERPRISE',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Address'),
        'SHANALA ROAD',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'District'),
        'MORBI',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Pincode'),
        '363641',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'GSTIN NO'),
        '24DYGPD2184B1ZX',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await _pumpUntilFound(tester, find.text('M/s. KAVYON ENTERPRISE'));

      await tester.tap(find.text('Products / HSN'));
      await _pumpFrames(tester);
      await _pumpUntilFound(tester, find.text('Add Product'));
      await tester.tap(find.text('Add Product'));
      await _pumpUntilFound(
        tester,
        find.widgetWithText(TextField, 'Particulars / Item Name *'),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Particulars / Item Name *'),
        'TV FLOOR STAND',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'HSN / SAC Code'),
        '83024900',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Default Rate'),
        '6600',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await _pumpUntilFound(tester, find.text('TV FLOOR STAND'));

      // 3. Bill Type A: Standard 18% GST Bill using Customer & Product Pickers + Challan/Transport
      await tester.tap(find.text('New Bill'));
      await _pumpUntilFound(tester, find.text('Select Customer'));

      await tester.enterText(
        find.widgetWithText(TextField, 'Invoice No. *'),
        '69',
      );
      await tester.tap(find.text('Select Customer'));
      await _pumpUntilFound(tester, find.text('M/s. KAVYON ENTERPRISE'));
      await tester.tap(find.text('M/s. KAVYON ENTERPRISE'));
      await _pumpFrames(tester);

      // Expand Challan, Order & Transport Details and type in them
      await tester.tap(
        find.text('Challan, Order & Transport Details (Optional)'),
      );
      await _pumpFrames(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'Challan No.'),
        'CH-101',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Order No.'),
        'ORD-202',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Transporter Name'),
        'SHREE MARUTI',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'L. R. No.'),
        'LR-889',
      );

      // Pick Product from Master
      await tester.tap(find.text('Pick Product'));
      await _pumpUntilFound(tester, find.text('TV FLOOR STAND'));
      await tester.tap(find.text('TV FLOOR STAND'));
      await _pumpUntilFound(
        tester,
        find.widgetWithText(TextField, 'Qty *'),
      );
      await tester.enterText(find.widgetWithText(TextField, 'Qty *'), '10');
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await _pumpUntilFound(tester, find.text('₹77880.00'));

      // Save Bill #69
      await tester.tap(find.text('Save Invoice'));
      await _pumpUntilFound(tester, find.text('Invoice #69 saved'));

      // 4. Bill Type B: Mixed GST + Manual Round-Off + Custom Memo Type
      await tester.tap(find.byTooltip('New Blank Invoice'));
      await _pumpFrames(tester);
      // Auto-incremented to 70
      expect(find.text('70'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Memo Type'),
        'Credit Memo',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Customer / Party Name *'),
        'PATEL ELECTRONICS',
      );

      // Add 5% GST item
      await tester.tap(find.text('Add Item'));
      await _pumpUntilFound(
        tester,
        find.widgetWithText(TextField, 'Particulars / Description *'),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Particulars / Description *'),
        'ADAPTER 12V',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Qty *'), '3');
      await tester.enterText(find.widgetWithText(TextField, 'Rate *'), '100.33');
      await tester.enterText(find.widgetWithText(TextField, 'CGST %'), '2.5');
      await tester.enterText(find.widgetWithText(TextField, 'SGST %'), '2.5');
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await _pumpFrames(tester);

      // Add 28% GST item
      await tester.tap(find.text('Add Item'));
      await _pumpUntilFound(
        tester,
        find.widgetWithText(TextField, 'Particulars / Description *'),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Particulars / Description *'),
        'PREMIUM MOUNT',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Qty *'), '1');
      await tester.enterText(find.widgetWithText(TextField, 'Rate *'), '1000');
      await tester.enterText(find.widgetWithText(TextField, 'CGST %'), '14');
      await tester.enterText(find.widgetWithText(TextField, 'SGST %'), '14');
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await _pumpFrames(tester);

      // Toggle Manual Round Off and enter custom value
      await tester.tap(find.text('Auto Round Off'));
      await _pumpUntilFound(
        tester,
        find.widgetWithText(TextField, 'Manual Round Off'),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Manual Round Off'),
        '-0.50',
      );
      await tester.pump();

      await tester.tap(find.text('Save Invoice'));
      await _pumpUntilFound(tester, find.text('Invoice #70 saved'));

      // 5. Invoices Screen: Search, Edit, and Delete
      await tester.tap(find.text('Invoices'));
      await _pumpUntilFound(tester, find.text('#69'));
      expect(find.text('#70'), findsOneWidget);

      // Search for 70
      await tester.enterText(
        find.widgetWithText(
          TextField,
          'Search by Invoice No., Customer Name, or GSTIN...',
        ),
        'PATEL',
      );
      await _pumpFrames(tester);
      expect(find.text('#70'), findsOneWidget);
      expect(find.text('#69'), findsNothing);

      // Clear search
      await tester.enterText(
        find.widgetWithText(
          TextField,
          'Search by Invoice No., Customer Name, or GSTIN...',
        ),
        '',
      );
      await _pumpUntilFound(tester, find.text('#69'));

      // Edit Invoice #70
      final menus = find.byType(PopupMenuButton<String>);
      await tester.tap(menus.first);
      await _pumpFrames(tester, count: 8);
      await _pumpUntilFound(tester, find.text('Edit Invoice'));
      await tester.tap(find.text('Edit Invoice'));
      await _pumpUntilFound(tester, find.text('Edit Invoice #70'));

      await tester.enterText(
        find.widgetWithText(TextField, 'Customer / Party Name *').last,
        'PATEL ELECTRONICS UPDATED',
      );
      await _pumpFrames(tester, count: 4);
      await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
      await _pumpUntilFound(tester, find.text('Saved Invoices'));
      await _pumpUntilFound(tester, find.text('PATEL ELECTRONICS UPDATED'));
      await _pumpFrames(tester, count: 10);

      // Delete Invoice #70
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await _pumpFrames(tester, count: 8);
      await _pumpUntilFound(tester, find.text('Delete Invoice'));
      await tester.tap(find.text('Delete Invoice'));
      await _pumpFrames(tester, count: 8);
      await _pumpUntilFound(tester, find.widgetWithText(FilledButton, 'Delete'));
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await _pumpFrames(tester);
      expect(find.text('#70'), findsNothing);

      // 6. Settings Screen: edit Bank, GST, Terms, and Save
      await tester.tap(find.text('Settings'));
      await _pumpUntilFound(
        tester,
        find.widgetWithText(TextField, 'Company Name'),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Company Name'),
        'Akshar Elektrotekniks Pvt Ltd',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'IFSC Code'),
        'UTIB0009999',
      );
      await tester.tap(find.text('Save Settings'));
      await _pumpUntilFound(tester, find.text('Company settings saved'));

      // 7. PDF Generation Edge Cases
      // 7a. 0% GST Exempt Bill
      final zeroGstInv = Invoice(
        invoiceNo: 'EX-01',
        invoiceDate: DateTime(2027, 1, 1),
        memoType: 'Cash/Debit Memo',
        copyLabel: 'Original for Recipient',
        customerName: 'EXEMPT BUYER',
        items: const [
          InvoiceItem(
            srNo: 1,
            particulars: 'EXEMPT ITEM',
            hsnCode: '0000',
            qty: 5,
            rate: 200,
            cgstRate: 0,
            sgstRate: 0,
          ),
        ],
      );
      expect(zeroGstInv.grandTotal, 1000.0);
      final zeroPdf = await InvoicePdfService.generateInvoicePdf(
        invoice: zeroGstInv,
        settings: const CompanySettings(),
      );
      expect(String.fromCharCodes(zeroPdf.take(4)), '%PDF');

      // 7b. 18-item long bill (exceeds 16-row minBodyRows) + mixed GST rates
      final manyItems = List.generate(
        18,
        (i) => InvoiceItem(
          srNo: i + 1,
          particulars: 'ITEM ${i + 1}',
          hsnCode: '83024900',
          qty: i + 1,
          rate: 150,
          cgstRate: i.isEven ? 9 : 6,
          sgstRate: i.isEven ? 9 : 6,
        ),
      );
      final longInv = Invoice(
        invoiceNo: 'LONG-18',
        invoiceDate: DateTime(2027, 1, 1),
        customerName: 'BULK BUYER',
        items: manyItems,
      );
      expect(longInv.uniformCgstRate, isNull);
      final longPdf = await InvoicePdfService.generateInvoicePdf(
        invoice: longInv,
        settings: const CompanySettings(),
      );
      expect(String.fromCharCodes(longPdf.take(4)), '%PDF');
    },
  );
}
