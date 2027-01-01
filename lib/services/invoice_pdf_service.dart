import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../data/models/billing_models.dart';

class InvoicePdfService {
  InvoicePdfService._();

  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  static String _fmtNum(double v) {
    if ((v - v.roundToDouble()).abs() < 0.001) {
      return v.round().toString();
    }
    return v.toStringAsFixed(2);
  }

  static String _fmtRateLabel(double? rate) {
    if (rate == null) return '';
    return rate == rate.roundToDouble()
        ? '${rate.round()}%'
        : '${rate.toStringAsFixed(1)}%';
  }

  static Future<pw.MemoryImage?> _loadImage(String path) async {
    if (path.trim().isEmpty) return null;
    try {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        return pw.MemoryImage(bytes);
      }
    } catch (_) {
      // Ignore unreadable image files and fall back cleanly.
    }
    return null;
  }

  static Future<Uint8List> generateInvoicePdf({
    required Invoice invoice,
    required CompanySettings settings,
  }) async {
    final doc = pw.Document(
      title: 'Tax Invoice ${invoice.invoiceNo}',
      author: settings.companyName,
    );

    final logoImage = await _loadImage(settings.logoPath);
    final stampImage = await _loadImage(settings.stampPath);
    final accentColor = PdfColor.fromInt(settings.accentColorHex);
    final borderSide = const pw.BorderSide(color: PdfColors.black, width: 0.8);
    final thinBorder = const pw.BorderSide(color: PdfColors.black, width: 0.6);

    const minBodyRows = 16;
    final emptyRowCount =
        invoice.items.length < minBodyRows ? minBodyRows - invoice.items.length : 0;

    final cgstRateLabel = _fmtRateLabel(invoice.uniformCgstRate);
    final sgstRateLabel = _fmtRateLabel(invoice.uniformSgstRate);

    if (invoice.items.length <= 22) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(22),
          build: (context) {
            return pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 1.1),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _buildCompanyHeader(settings, logoImage),
                  pw.Container(
                    height: 13,
                    decoration: pw.BoxDecoration(
                      color: accentColor,
                      border: pw.Border(top: borderSide, bottom: borderSide),
                    ),
                  ),
                  _buildTitleStrip(invoice, borderSide),
                  _buildMetaGrid(invoice, borderSide),
                  pw.Expanded(
                    child: _buildItemsTable(
                      invoice: invoice,
                      emptyRowCount: emptyRowCount,
                      thinBorder: thinBorder,
                    ),
                  ),
                  _buildTotalsAndBankSection(
                    invoice: invoice,
                    settings: settings,
                    accentColor: accentColor,
                    borderSide: borderSide,
                    cgstRateLabel: cgstRateLabel,
                    sgstRateLabel: sgstRateLabel,
                  ),
                  _buildFooterSection(
                    settings: settings,
                    stampImage: stampImage,
                    borderSide: borderSide,
                  ),
                ],
              ),
            );
          },
        ),
      );
    } else {
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(22),
          build: (context) => [
            pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 1.1),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _buildCompanyHeader(settings, logoImage),
                  pw.Container(
                    height: 13,
                    decoration: pw.BoxDecoration(
                      color: accentColor,
                      border: pw.Border(top: borderSide, bottom: borderSide),
                    ),
                  ),
                  _buildTitleStrip(invoice, borderSide),
                  _buildMetaGrid(invoice, borderSide),
                ],
              ),
            ),
            _buildItemsTable(
              invoice: invoice,
              emptyRowCount: 0,
              thinBorder: thinBorder,
            ),
            pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 1.1),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _buildTotalsAndBankSection(
                    invoice: invoice,
                    settings: settings,
                    accentColor: accentColor,
                    borderSide: borderSide,
                    cgstRateLabel: cgstRateLabel,
                    sgstRateLabel: sgstRateLabel,
                  ),
                  _buildFooterSection(
                    settings: settings,
                    stampImage: stampImage,
                    borderSide: borderSide,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return doc.save();
  }

  static pw.Widget _buildTitleStrip(
    Invoice invoice,
    pw.BorderSide borderSide,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: borderSide),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Expanded(
            flex: 3,
            child: pw.Text(
              invoice.memoType,
              style: const pw.TextStyle(fontSize: 8.5),
            ),
          ),
          pw.Expanded(
            flex: 4,
            child: pw.Center(
              child: pw.Text(
                'TAX INVOICE',
                style: pw.TextStyle(
                  fontSize: 10.5,
                  fontWeight: pw.FontWeight.bold,
                  decoration: pw.TextDecoration.underline,
                ),
              ),
            ),
          ),
          pw.Expanded(
            flex: 3,
            child: pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                invoice.copyLabel,
                style: const pw.TextStyle(fontSize: 8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildCompanyHeader(
    CompanySettings settings,
    pw.MemoryImage? logoImage,
  ) {
    final initials = settings.companyName
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Container(
            width: 66,
            height: 54,
            alignment: pw.Alignment.center,
            child: logoImage != null
                ? pw.Image(logoImage, fit: pw.BoxFit.contain)
                : pw.Container(
                    width: 50,
                    height: 50,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      border: pw.Border.all(
                        color: PdfColor.fromInt(settings.accentColorHex),
                        width: 2.5,
                      ),
                    ),
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      initials.isEmpty ? 'CO' : initials,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey800,
                      ),
                    ),
                  ),
          ),
          pw.SizedBox(width: 8),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  settings.companyName,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 19,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 3),
                if (settings.address.trim().isNotEmpty)
                  pw.Text(
                    settings.address.trim(),
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                pw.SizedBox(height: 2),
                pw.Text(
                  [
                    if (settings.email.trim().isNotEmpty)
                      'Email : ${settings.email.trim()}',
                    if (settings.phone.trim().isNotEmpty)
                      'Ph : ${settings.phone.trim()}',
                    if (settings.gstNo.trim().isNotEmpty)
                      'GST NO : ${settings.gstNo.trim()}',
                  ].join('  '),
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 8.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildMetaGrid(Invoice invoice, pw.BorderSide borderSide) {
    pw.Widget metaRow(String label, String value) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: 72,
              child: pw.Text(
                label,
                style: const pw.TextStyle(fontSize: 8.5),
              ),
            ),
            pw.Expanded(
              child: pw.Text(
                value,
                style: const pw.TextStyle(fontSize: 8.5),
              ),
            ),
          ],
        ),
      );
    }

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: borderSide),
      ),
      child: pw.Table(
        border: pw.TableBorder(verticalInside: borderSide),
        columnWidths: const {
          0: pw.FlexColumnWidth(60),
          1: pw.FlexColumnWidth(40),
        },
        children: [
          pw.TableRow(
            children: [
              // Left: Customer & Transport Details
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.fromLTRB(6, 4, 6, 4),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          invoice.customerName,
                          style: pw.TextStyle(
                            fontSize: 9.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        if (invoice.customerAddress.trim().isNotEmpty)
                          pw.Text(
                            invoice.customerAddress.trim(),
                            style: const pw.TextStyle(fontSize: 8.2),
                          ),
                        pw.SizedBox(height: 3),
                        pw.Row(
                          children: [
                            pw.Expanded(
                              child: pw.Text(
                                'District: ${invoice.customerDistrict}',
                                style: const pw.TextStyle(fontSize: 8.5),
                              ),
                            ),
                            pw.Expanded(
                              child: pw.Text(
                                'State:${invoice.customerState}',
                                style: const pw.TextStyle(fontSize: 8.5),
                              ),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'GSTIN NO: ${invoice.customerGstin}',
                          style: const pw.TextStyle(fontSize: 8.5),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.fromLTRB(6, 3, 6, 3),
                    decoration: pw.BoxDecoration(
                      border: pw.Border(top: borderSide),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Transporter Name: ${invoice.transporterName}',
                          style: const pw.TextStyle(fontSize: 8.5),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Row(
                          children: [
                            pw.Expanded(
                              child: pw.Text(
                                'L. R. No.: ${invoice.lrNo}',
                                style: const pw.TextStyle(fontSize: 8.5),
                              ),
                            ),
                            pw.Expanded(
                              child: pw.Text(
                                'Date: ${invoice.lrDate}',
                                style: const pw.TextStyle(fontSize: 8.5),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Right: Invoice / Challan / Order Details
              pw.Padding(
                padding: const pw.EdgeInsets.fromLTRB(6, 4, 6, 4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    metaRow('Invoice No. :', invoice.invoiceNo),
                    metaRow(
                      'Invoice Date :',
                      _dateFormat.format(invoice.invoiceDate),
                    ),
                    metaRow('Challan No. :', invoice.challanNo),
                    metaRow('Challan Date :', invoice.challanDate),
                    metaRow('Order No. :', invoice.orderNo),
                    metaRow('Order Date :', invoice.orderDate),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildItemsTable({
    required Invoice invoice,
    required int emptyRowCount,
    required pw.BorderSide thinBorder,
  }) {
    final columnWidths = <int, pw.TableColumnWidth>{
      0: const pw.FixedColumnWidth(26),
      1: const pw.FlexColumnWidth(3.5),
      2: const pw.FixedColumnWidth(52),
      3: const pw.FixedColumnWidth(28),
      4: const pw.FixedColumnWidth(42),
      5: const pw.FixedColumnWidth(50),
      6: const pw.FixedColumnWidth(42),
      7: const pw.FixedColumnWidth(42),
      8: const pw.FixedColumnWidth(54),
    };

    pw.Widget headerCell(String text) => pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
          alignment: pw.Alignment.center,
          child: pw.Text(
            text,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        );

    pw.Widget dataCell(
      String text, {
      pw.Alignment alignment = pw.Alignment.centerRight,
      bool bold = false,
    }) =>
        pw.Container(
          height: 17,
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          alignment: alignment,
          child: pw.Text(
            text,
            maxLines: 1,
            style: pw.TextStyle(
              fontSize: 8.2,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        );

    final rows = <pw.TableRow>[
      pw.TableRow(
        children: [
          headerCell('No.'),
          headerCell('Particulars'),
          headerCell('HSN'),
          headerCell('Qty'),
          headerCell('Rate'),
          headerCell('Amount'),
          headerCell('CGST'),
          headerCell('SGST'),
          headerCell('Amount'),
        ],
      ),
      for (var i = 0; i < invoice.items.length; i++)
        pw.TableRow(
          children: [
            dataCell('${i + 1}', alignment: pw.Alignment.center),
            dataCell(
              invoice.items[i].particulars,
              alignment: pw.Alignment.centerLeft,
            ),
            dataCell(
              invoice.items[i].hsnCode,
              alignment: pw.Alignment.center,
            ),
            dataCell(_fmtNum(invoice.items[i].qty)),
            dataCell(_fmtNum(invoice.items[i].rate)),
            dataCell(_fmtNum(invoice.items[i].taxableAmount)),
            dataCell(_fmtNum(invoice.items[i].cgstAmount)),
            dataCell(_fmtNum(invoice.items[i].sgstAmount)),
            dataCell(_fmtNum(invoice.items[i].totalAmount)),
          ],
        ),
      for (var i = 0; i < emptyRowCount; i++)
        pw.TableRow(
          children: List.generate(9, (_) => dataCell('')),
        ),
    ];

    return pw.Table(
      border: pw.TableBorder(
        horizontalInside: thinBorder,
        verticalInside: thinBorder,
        bottom: thinBorder,
      ),
      columnWidths: columnWidths,
      children: rows,
    );
  }

  static pw.Widget _buildTotalsAndBankSection({
    required Invoice invoice,
    required CompanySettings settings,
    required PdfColor accentColor,
    required pw.BorderSide borderSide,
    required String cgstRateLabel,
    required String sgstRateLabel,
  }) {
    pw.Widget totalRow(
      String label,
      String value, {
      bool shaded = false,
      bool bold = false,
    }) {
      return pw.Container(
        decoration: pw.BoxDecoration(
          color: shaded ? accentColor : null,
          border: pw.Border(bottom: borderSide),
        ),
        child: pw.Row(
          children: [
            pw.Expanded(
              flex: 52,
              child: pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 3,
                ),
                decoration: pw.BoxDecoration(
                  border: pw.Border(right: borderSide),
                ),
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  label,
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                  ),
                ),
              ),
            ),
            pw.Expanded(
              flex: 48,
              child: pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 3,
                ),
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  value,
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final roundOffText = invoice.effectiveRoundOff.abs() < 0.005
        ? ''
        : invoice.effectiveRoundOff.toStringAsFixed(2);

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border(top: borderSide, bottom: borderSide),
      ),
      child: pw.Table(
        border: pw.TableBorder(verticalInside: borderSide),
        columnWidths: const {
          0: pw.FlexColumnWidth(65),
          1: pw.FlexColumnWidth(35),
        },
        children: [
          pw.TableRow(
            children: [
              // Left: Bank Account Details
              pw.Padding(
                padding: const pw.EdgeInsets.fromLTRB(6, 5, 6, 5),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'BANK ACCOUNT DETAILS :',
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                        decoration: pw.TextDecoration.underline,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    if (settings.bankNameBranch.trim().isNotEmpty)
                      pw.Text(
                        settings.bankNameBranch.trim(),
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    if (settings.accountNo.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'ACC NO :  ${settings.accountNo.trim()}',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                    if (settings.ifscCode.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'IFSC CODE: ${settings.ifscCode.trim()}',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Right: Totals Table
              pw.Column(
                children: [
                  totalRow('Sub Total :', invoice.subTotal.toStringAsFixed(2)),
                  totalRow(
                    'CGST ${cgstRateLabel.isEmpty ? '' : '$cgstRateLabel '}:',
                    invoice.cgstTotal.toStringAsFixed(2),
                  ),
                  totalRow(
                    'SGST ${sgstRateLabel.isEmpty ? '' : '$sgstRateLabel '}:',
                    invoice.sgstTotal.toStringAsFixed(2),
                  ),
                  totalRow('ROUND OFF', roundOffText),
                  pw.Container(
                    color: accentColor,
                    child: pw.Row(
                      children: [
                        pw.Expanded(
                          flex: 52,
                          child: pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            decoration: pw.BoxDecoration(
                              border: pw.Border(right: borderSide),
                            ),
                            alignment: pw.Alignment.centerRight,
                            child: pw.Text(
                              'Grand Total :',
                              style: pw.TextStyle(
                                fontSize: 9,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        pw.Expanded(
                          flex: 48,
                          child: pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            alignment: pw.Alignment.centerRight,
                            child: pw.Text(
                              invoice.grandTotal.toStringAsFixed(2),
                              style: pw.TextStyle(
                                fontSize: 9,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildFooterSection({
    required CompanySettings settings,
    required pw.MemoryImage? stampImage,
    required pw.BorderSide borderSide,
  }) {
    final termsLines = settings.termsAndConditions
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(6, 6, 10, 6),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            flex: 65,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Terms & Conditions:',
                  style: const pw.TextStyle(fontSize: 8),
                ),
                pw.SizedBox(height: 2),
                for (final line in termsLines)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 1.5),
                    child: pw.Text(
                      line,
                      style: const pw.TextStyle(fontSize: 7.5),
                    ),
                  ),
                pw.SizedBox(height: 16),
                pw.Text(
                  "Receiver's Signature",
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          pw.Expanded(
            flex: 35,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  settings.companyName,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                if (stampImage != null)
                  pw.SizedBox(
                    height: 52,
                    width: 80,
                    child: pw.Image(stampImage, fit: pw.BoxFit.contain),
                  )
                else
                  pw.SizedBox(height: 44),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Authorised Signatory',
                  style: const pw.TextStyle(fontSize: 8.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> printOrPreview({
    required Invoice invoice,
    required CompanySettings settings,
  }) async {
    final bytes = await generateInvoicePdf(
      invoice: invoice,
      settings: settings,
    );
    await Printing.layoutPdf(
      name: 'Invoice_${invoice.invoiceNo}',
      onLayout: (_) async => bytes,
    );
  }

  static Future<void> sharePdf({
    required Invoice invoice,
    required CompanySettings settings,
  }) async {
    final bytes = await generateInvoicePdf(
      invoice: invoice,
      settings: settings,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'Tax_Invoice_${invoice.invoiceNo}.pdf',
    );
  }
}
