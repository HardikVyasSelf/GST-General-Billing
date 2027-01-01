import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/billing_models.dart';
import '../../data/repositories/billing_repository.dart';
import '../../state/billing_providers.dart';

class MastersScreen extends ConsumerWidget {
  const MastersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Customers & Products'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.people_outline), text: 'Customers'),
              Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Products / HSN'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _CustomersTab(),
            _ProductsTab(),
          ],
        ),
      ),
    );
  }
}

class _CustomersTab extends ConsumerWidget {
  const _CustomersTab();

  Future<void> _showCustomerDialog(
    BuildContext context,
    WidgetRef ref, {
    Customer? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final distCtrl = TextEditingController(text: existing?.district ?? '');
    final stateCtrl =
        TextEditingController(text: existing?.state ?? 'GUJARAT');
    final pinCtrl = TextEditingController(text: existing?.pincode ?? '');
    final gstCtrl = TextEditingController(text: existing?.gstin ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Customer' : 'Edit Customer'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Customer / Company Name *',
                    hintText: 'e.g. M/s. KAVYON ENTERPRISE',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addrCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Address',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: distCtrl,
                        decoration: const InputDecoration(
                          labelText: 'District',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: stateCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'State',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: pinCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Pincode',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: gstCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'GSTIN NO',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await BillingRepository.instance.saveCustomer(
                Customer(
                  id: existing?.id,
                  name: nameCtrl.text.trim(),
                  address: addrCtrl.text.trim(),
                  district: distCtrl.text.trim().toUpperCase(),
                  state: stateCtrl.text.trim().toUpperCase(),
                  pincode: pinCtrl.text.trim(),
                  gstin: gstCtrl.text.trim().toUpperCase(),
                  phone: phoneCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      ref.invalidate(customersProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customersAsync = ref.watch(customersProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search by customer name, GSTIN, or district...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) =>
                      ref.read(customerSearchProvider.notifier).state = v,
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () => _showCustomerDialog(context, ref),
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Add Customer'),
              ),
            ],
          ),
        ),
        Expanded(
          child: customersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Error: $err')),
            data: (customers) {
              if (customers.isEmpty) {
                return const Center(
                  child: Text('No customers saved yet. Tap Add Customer.'),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                itemCount: customers.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final c = customers[index];
                  return Card(
                    child: ListTile(
                      title: Text(
                        c.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        [
                          if (c.address.isNotEmpty) c.address,
                          if (c.district.isNotEmpty || c.state.isNotEmpty)
                            '${c.district} ${c.state}'.trim(),
                          if (c.gstin.isNotEmpty) 'GSTIN: ${c.gstin}',
                        ].join(' • '),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _showCustomerDialog(
                              context,
                              ref,
                              existing: c,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await BillingRepository.instance
                                  .deleteCustomer(c.id!);
                              ref.invalidate(customersProvider);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ProductsTab extends ConsumerWidget {
  const _ProductsTab();

  Future<void> _showProductDialog(
    BuildContext context,
    WidgetRef ref, {
    ProductItem? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final hsnCtrl = TextEditingController(text: existing?.hsnCode ?? '');
    final rateCtrl = TextEditingController(
      text: existing != null ? existing.rate.toString() : '',
    );
    final cgstCtrl = TextEditingController(
      text: (existing?.cgstRate ?? 9).toString(),
    );
    final sgstCtrl = TextEditingController(
      text: (existing?.sgstRate ?? 9).toString(),
    );
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'PCS');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Product / Item' : 'Edit Product'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Particulars / Item Name *',
                    hintText: 'e.g. TV FLOOR STAND',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: hsnCtrl,
                        decoration: const InputDecoration(
                          labelText: 'HSN / SAC Code',
                          hintText: 'e.g. 83024900',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: unitCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Unit',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rateCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Default Rate',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: cgstCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'CGST %',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: sgstCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'SGST %',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await BillingRepository.instance.saveProduct(
                ProductItem(
                  id: existing?.id,
                  name: nameCtrl.text.trim(),
                  hsnCode: hsnCtrl.text.trim(),
                  rate: double.tryParse(rateCtrl.text.trim()) ?? 0,
                  cgstRate: double.tryParse(cgstCtrl.text.trim()) ?? 9,
                  sgstRate: double.tryParse(sgstCtrl.text.trim()) ?? 9,
                  unit: unitCtrl.text.trim().isEmpty
                      ? 'PCS'
                      : unitCtrl.text.trim().toUpperCase(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      ref.invalidate(productsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search by item name or HSN code...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) =>
                      ref.read(productSearchProvider.notifier).state = v,
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () => _showProductDialog(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('Add Product'),
              ),
            ],
          ),
        ),
        Expanded(
          child: productsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Error: $err')),
            data: (products) {
              if (products.isEmpty) {
                return const Center(
                  child: Text('No products saved yet. Tap Add Product.'),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                itemCount: products.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final p = products[index];
                  return Card(
                    child: ListTile(
                      title: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'HSN: ${p.hsnCode.isEmpty ? '-' : p.hsnCode} • Rate: ₹${p.rate.toStringAsFixed(2)} • GST: ${p.cgstRate + p.sgstRate}%',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _showProductDialog(
                              context,
                              ref,
                              existing: p,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await BillingRepository.instance
                                  .deleteProduct(p.id!);
                              ref.invalidate(productsProvider);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
