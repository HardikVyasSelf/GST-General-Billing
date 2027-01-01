import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/billing_models.dart';
import '../../data/repositories/billing_repository.dart';
import '../../services/invoice_pdf_service.dart';
import '../../state/billing_providers.dart';
import 'billing_screen.dart';
import 'pdf_preview_screen.dart';

class InvoicesScreen extends ConsumerWidget {
  const InvoicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoicesAsync = ref.watch(invoicesProvider);
    final settingsAsync = ref.watch(companySettingsProvider);
    final dateFmt = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Invoices'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by Invoice No., Customer Name, or GSTIN...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) =>
                  ref.read(invoiceSearchProvider.notifier).state = v,
            ),
          ),
          Expanded(
            child: invoicesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (invoices) {
                if (invoices.isEmpty) {
                  return const Center(
                    child: Text(
                      'No invoices found. Create your first bill in New Bill.',
                    ),
                  );
                }

                final totalAmount = invoices.fold<double>(
                  0,
                  (sum, inv) => sum + inv.grandTotal,
                );
                final totalGst = invoices.fold<double>(
                  0,
                  (sum, inv) => sum + inv.cgstTotal + inv.sgstTotal,
                );

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _StatChip(
                            label: 'Total Bills',
                            value: '${invoices.length}',
                          ),
                          _StatChip(
                            label: 'Total GST',
                            value: '₹${totalGst.toStringAsFixed(2)}',
                          ),
                          _StatChip(
                            label: 'Total Value',
                            value: '₹${totalAmount.toStringAsFixed(2)}',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: invoices.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final inv = invoices[index];
                          final settings = settingsAsync.valueOrNull ??
                              const CompanySettings();

                          return Card(
                            child: ListTile(
                              title: Row(
                                children: [
                                  Text(
                                    '#${inv.invoiceNo}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      inv.customerName,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Text(
                                '${dateFmt.format(inv.invoiceDate)} • ${inv.items.length} item(s) • GST ₹${(inv.cgstTotal + inv.sgstTotal).toStringAsFixed(2)}',
                              ),
                              trailing: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 2,
                                children: [
                                  Text(
                                    '₹${inv.grandTotal.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Preview & Print PDF',
                                    icon: const Icon(
                                      Icons.picture_as_pdf_outlined,
                                    ),
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => PdfPreviewScreen(
                                            invoice: inv,
                                            settings: settings,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  IconButton(
                                    tooltip: 'Share PDF',
                                    icon: const Icon(Icons.share_outlined),
                                    onPressed: () => InvoicePdfService.sharePdf(
                                      invoice: inv,
                                      settings: settings,
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (action) async {
                                      if (action == 'edit') {
                                        await Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => BillingScreen(
                                              initialInvoice: inv,
                                              onSaved: () =>
                                                  Navigator.pop(context),
                                            ),
                                          ),
                                        );
                                      } else if (action == 'delete') {
                                        final confirmed =
                                            await showDialog<bool>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            title: const Text('Delete Invoice'),
                                            content: Text(
                                              'Delete Invoice #${inv.invoiceNo}?',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx, false),
                                                child: const Text('Cancel'),
                                              ),
                                              FilledButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx, true),
                                                child: const Text('Delete'),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirmed == true) {
                                          await BillingRepository.instance
                                              .deleteInvoice(inv.id!);
                                          ref.invalidate(invoicesProvider);
                                        }
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Edit Invoice'),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete Invoice'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
