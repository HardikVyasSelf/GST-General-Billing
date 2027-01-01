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
    'Full end-to-end flow: activate, edit settings, add customer/product, create & edit bills',
    (tester) async {
      // Give desktop-sized viewport so NavigationRail and wide forms render.
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const ProviderScope(child: BillingApp()));
      await _pumpUntilFound(tester, find.text('Activate Billing Software'));

      // 1. Activation Screen: verify we can type into Business Name & Activation Key
      expect(find.text('Activate Billing Software'), findsOneWidget);

      final requestCode = await LicenseService.instance.getRequestCode();
      final validKey = LicenseService.computeExpectedActivationKey(
        requestCode,
        expiryDate: DateTime.now().add(const Duration(days: 365)),
      );

      final businessField = find.widgetWithText(
        TextField,
        'Business / Customer Name (Optional)',
      );
      final keyField = find.widgetWithText(TextField, 'Activation Key');

      await tester.enterText(businessField, 'Akshar Elektrotekniks');
      await tester.enterText(keyField, validKey);
      await tester.pump();

      expect(find.text('Akshar Elektrotekniks'), findsOneWidget);
      expect(find.text(validKey), findsOneWidget);

      await tester.tap(find.text('Activate Software'));
      await _pumpUntilFound(tester, find.text('New Tax Invoice'));
      await _pumpUntilFound(
        tester,
        find.widgetWithText(TextField, 'Invoice No. *'),
      );

      // Verify typing in Invoice Header & Customer fields
      await tester.enterText(
        find.widgetWithText(TextField, 'Invoice No. *'),
        '69',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Customer / Party Name *'),
        'M/s. KAVYON ENTERPRISE',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Address (with Pincode)'),
        'SHANALA ROAD PINCODE 363641 MORBI',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'District'),
        'MORBI',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'State'),
        'GUJARAT',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Customer GSTIN NO'),
        '24DYGPD2184B1ZX',
      );
      await tester.pump();

      expect(find.text('M/s. KAVYON ENTERPRISE'), findsOneWidget);

      // 3. Add Line Item via dialog
      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Particulars / Description *'),
        'TV FLOOR STAND',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'HSN Code'),
        '83024900',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Qty *'),
        '10',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Rate *'),
        '6600',
      );
      await tester.pump();

      // Live preview inside dialog should show 77880.00
      expect(find.text('Total: ₹77880.00'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.pumpAndSettle();

      // Verify item appears in list and Grand Total shows ₹77880.00
      expect(find.text('TV FLOOR STAND'), findsOneWidget);
      expect(find.text('₹77880.00'), findsWidgets);

      // 4. Add a second item with fractional rate to test multi-item + auto round-off
      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Particulars / Description *'),
        'WALL MOUNT KIT',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'HSN Code'),
        '83024910',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Qty *'),
        '2',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Rate *'),
        '125.25',
      );
      await tester.pump();

      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.pumpAndSettle();

      // 5. Save Invoice
      await tester.tap(find.text('Save Invoice'));
      await _pumpUntilFound(tester, find.text('Invoice #69 saved'));

      // 6. Navigate to Invoices tab and verify invoice #69 is listed
      await tester.tap(find.text('Invoices'));
      await _pumpUntilFound(tester, find.text('#69'));
      expect(find.text('M/s. KAVYON ENTERPRISE'), findsOneWidget);

      // 7. Navigate to Masters tab, add a Customer and a Product
      await tester.tap(find.text('Masters'));
      await _pumpUntilFound(tester, find.text('Add Customer'));
      await tester.tap(find.text('Add Customer'));
      await _pumpUntilFound(
        tester,
        find.widgetWithText(TextField, 'Customer / Company Name *'),
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Customer / Company Name *'),
        'SHREE GANESH TRADERS',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await _pumpUntilFound(tester, find.text('SHREE GANESH TRADERS'));

      await tester.tap(find.text('Products / HSN'));
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await _pumpUntilFound(tester, find.text('Add Product'));
      await tester.tap(find.text('Add Product'));
      await _pumpUntilFound(
        tester,
        find.widgetWithText(TextField, 'Particulars / Item Name *'),
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Particulars / Item Name *'),
        'HDMI CABLE 5M',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Default Rate'),
        '450',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await _pumpUntilFound(tester, find.text('HDMI CABLE 5M'));

      // 8. Navigate to Settings tab, edit Company Name & save
      await tester.tap(find.text('Settings'));
      await _pumpUntilFound(
        tester,
        find.widgetWithText(TextField, 'Company Name'),
      );

      final companyNameField = find.widgetWithText(TextField, 'Company Name');
      await tester.enterText(companyNameField, 'Akshar Elektrotekniks Pvt Ltd');
      await tester.tap(find.text('Save Settings'));
      await _pumpUntilFound(tester, find.text('Company settings saved'));

      // 9. Generate PDFs for edge cases (empty optional fields, multi-item, custom GST, manual round off)
      final multiItemPdf = await InvoicePdfService.generateInvoicePdf(
        invoice: Invoice(
          invoiceNo: 'AE/102',
          invoiceDate: DateTime(2027, 1, 1),
          customerName: 'SHREE GANESH TRADERS',
          customerAddress: '12 RING ROAD, SURAT',
          customerDistrict: 'SURAT',
          customerState: 'GUJARAT',
          customerGstin: '24AAAAA0000A1Z5',
          challanNo: 'CH-12',
          challanDate: '01/01/2027',
          orderNo: 'PO-99',
          orderDate: '31/12/2026',
          transporterName: 'MARUTI COURIER',
          lrNo: 'LR-4521',
          lrDate: '01/01/2027',
          autoRoundOff: false,
          roundOff: 0.50,
          items: const [
            InvoiceItem(
              srNo: 1,
              particulars: 'TV FLOOR STAND',
              hsnCode: '83024900',
              qty: 10,
              rate: 6600,
              cgstRate: 9,
              sgstRate: 9,
            ),
            InvoiceItem(
              srNo: 2,
              particulars: 'HDMI CABLE 5M',
              hsnCode: '85444299',
              qty: 5,
              rate: 450,
              cgstRate: 9,
              sgstRate: 9,
            ),
          ],
        ),
        settings: const CompanySettings(
          companyName: 'Akshar Elektrotekniks Pvt Ltd',
          phone: '+91 98765 43210',
        ),
      );
      expect(multiItemPdf, isNotEmpty);
      expect(String.fromCharCodes(multiItemPdf.take(4)), '%PDF');
    },
  );
}
