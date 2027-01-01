import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../data/models/billing_models.dart';
import '../../services/invoice_pdf_service.dart';

class PdfPreviewScreen extends StatelessWidget {
  const PdfPreviewScreen({
    super.key,
    required this.invoice,
    required this.settings,
  });

  final Invoice invoice;
  final CompanySettings settings;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Tax Invoice #${invoice.invoiceNo}'),
        actions: [
          IconButton(
            tooltip: 'Share / Save PDF',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => InvoicePdfService.sharePdf(
              invoice: invoice,
              settings: settings,
            ),
          ),
        ],
      ),
      body: PdfPreview(
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        pdfFileName: 'Tax_Invoice_${invoice.invoiceNo}.pdf',
        build: (_) => InvoicePdfService.generateInvoicePdf(
          invoice: invoice,
          settings: settings,
        ),
      ),
    );
  }
}
