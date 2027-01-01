import 'package:flutter_test/flutter_test.dart';
import 'package:gst_billing_system/data/db/database_helper.dart';
import 'package:gst_billing_system/data/models/billing_models.dart';
import 'package:gst_billing_system/data/repositories/billing_repository.dart';
import 'package:gst_billing_system/services/invoice_pdf_service.dart';
import 'package:gst_billing_system/services/license_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    DatabaseHelper.ensureInitialized();
    DatabaseHelper.instance.configureForTesting(inMemoryDatabasePath);
  });

  tearDownAll(() async {
    await DatabaseHelper.instance.close();
  });

  group('Invoice GST Calculations', () {
    test('matches Akshar Elektrotekniks sample bill totals', () {
      final invoice = Invoice(
        invoiceNo: '69',
        invoiceDate: DateTime(2026, 12, 10),
        customerName: 'M/s. KAVYON ENTERPRISE',
        customerAddress: 'SHANALA ROAD PINCODE 363641 MORBI',
        customerDistrict: 'MORBI',
        customerState: 'GUJARAT',
        customerGstin: '24DYGPD2184B1ZX',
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
        ],
      );

      expect(invoice.subTotal, 66000.00);
      expect(invoice.cgstTotal, 5940.00);
      expect(invoice.sgstTotal, 5940.00);
      expect(invoice.effectiveRoundOff, 0.00);
      expect(invoice.grandTotal, 77880.00);
    });

    test('auto round-off rounds fractional grand total to nearest rupee', () {
      final invoice = Invoice(
        invoiceNo: '70',
        invoiceDate: DateTime(2026, 12, 11),
        customerName: 'TEST PARTY',
        items: const [
          InvoiceItem(
            srNo: 1,
            particulars: 'BRACKET',
            hsnCode: '8302',
            qty: 1,
            rate: 100,
            cgstRate: 9.2,
            sgstRate: 9.2,
          ),
        ],
      );

      // 100 + 9.20 + 9.20 = 118.40 -> rounds to 118.00 (-0.40)
      expect(invoice.rawTotal, 118.40);
      expect(invoice.effectiveRoundOff, -0.40);
      expect(invoice.grandTotal, 118.00);
    });
  });

  group('InvoicePdfService', () {
    test('generates valid A4 PDF bytes', () async {
      final invoice = Invoice(
        invoiceNo: '69',
        invoiceDate: DateTime(2026, 12, 10),
        customerName: 'M/s. KAVYON ENTERPRISE',
        customerAddress: 'SHANALA ROAD PINCODE 363641 MORBI',
        customerDistrict: 'MORBI',
        customerState: 'GUJARAT',
        customerGstin: '24DYGPD2184B1ZX',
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
        ],
      );

      const settings = CompanySettings();
      final bytes = await InvoicePdfService.generateInvoicePdf(
        invoice: invoice,
        settings: settings,
      );

      expect(bytes, isNotEmpty);
      // PDF magic header "%PDF"
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });

  group('LicenseService (Tadka POS logic)', () {
    test('verifies dated activation key and rejects wrong/expired keys', () {
      const requestCode = 'POS-1A2B-3C4D-5E6F';
      final now = DateTime(2027, 1, 1);
      final expiry = DateTime(2028, 1, 1);
      final validKey = LicenseService.computeExpectedActivationKey(
        requestCode,
        expiryDate: expiry,
      );

      expect(
        LicenseService.verifyActivationKey(
          validKey,
          requestCode: requestCode,
          now: now,
        ),
        isTrue,
      );

      // Wrong request code
      expect(
        LicenseService.verifyActivationKey(
          validKey,
          requestCode: 'POS-9999-8888-7777',
          now: now,
        ),
        isFalse,
      );

      // Expired key
      expect(
        LicenseService.verifyActivationKey(
          validKey,
          requestCode: requestCode,
          now: DateTime(2028, 1, 2),
        ),
        isFalse,
      );
    });

    test('activates and persists license in SQLite', () async {
      final requestCode = await LicenseService.instance.getRequestCode();
      expect(requestCode, startsWith('POS-'));

      final initial = await LicenseService.instance.checkLicense();
      expect(initial.isActivated, isFalse);

      final now = DateTime(2027, 1, 1);
      final key = LicenseService.computeExpectedActivationKey(
        requestCode,
        expiryDate: DateTime(2028, 1, 1),
      );

      final ok = await LicenseService.instance.activate(
        activationKey: key,
        customerName: 'Akshar Elektrotekniks',
        now: now,
      );
      expect(ok, isTrue);

      final after = await LicenseService.instance.checkLicense(now: now);
      expect(after.isActivated, isTrue);
      expect(after.customerName, 'Akshar Elektrotekniks');
      expect(after.daysRemaining, 365);
    });

    test('protects against clock rollback and flags 14-day expiry window',
        () async {
      final requestCode = await LicenseService.instance.getRequestCode();
      final start = DateTime(2027, 1, 1);
      final expiry = DateTime(2027, 1, 15); // 14 days
      final key = LicenseService.computeExpectedActivationKey(
        requestCode,
        expiryDate: expiry,
      );
      await LicenseService.instance.activate(
        activationKey: key,
        now: start,
      );

      final info = await LicenseService.instance.checkLicense(now: start);
      expect(info.isActivated, isTrue);
      expect(info.isExpiringSoon, isTrue);

      // Advance time past expiry
      final afterExpiry =
          await LicenseService.instance.checkLicense(now: DateTime(2027, 1, 20));
      expect(afterExpiry.isActivated, isFalse);
      expect(afterExpiry.isExpired, isTrue);

      // Roll clock back to before expiry: last_seen blocks rollback
      final rolledBack =
          await LicenseService.instance.checkLicense(now: DateTime(2027, 1, 5));
      expect(rolledBack.isActivated, isFalse);
      expect(rolledBack.isExpired, isTrue);
    });
  });

  group('Repository & Multi-Page PDF Edge Cases', () {
    test('increments nextInvoiceNo cleanly even with digits in prefix',
        () async {
      await BillingRepository.instance.saveInvoice(
        Invoice(
          invoiceNo: 'FY26/69',
          invoiceDate: DateTime(2027, 1, 1),
          customerName: 'PREFIX TEST',
          items: const [
            InvoiceItem(
              srNo: 1,
              particulars: 'ITEM',
              qty: 1,
              rate: 100,
            ),
          ],
        ),
      );
      final settings = await BillingRepository.instance.getCompanySettings();
      expect(settings.nextInvoiceNo, 70);
    });

    test('generates multi-page PDF for 35 line items without overflow',
        () async {
      final items = List.generate(
        35,
        (i) => InvoiceItem(
          srNo: i + 1,
          particulars: 'BULK ITEM ${i + 1}',
          hsnCode: '83024900',
          qty: 2,
          rate: 500,
          cgstRate: 9,
          sgstRate: 9,
        ),
      );
      final bytes = await InvoicePdfService.generateInvoicePdf(
        invoice: Invoice(
          invoiceNo: 'MULTI-35',
          invoiceDate: DateTime(2027, 1, 1),
          customerName: 'BULK CORP',
          items: items,
        ),
        settings: const CompanySettings(),
      );
      expect(bytes, isNotEmpty);
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });
}
