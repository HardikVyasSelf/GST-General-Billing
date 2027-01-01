import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/billing_models.dart';
import '../../data/repositories/billing_repository.dart';
import '../../services/invoice_pdf_service.dart';
import '../../state/billing_providers.dart';
import 'pdf_preview_screen.dart';

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({
    super.key,
    this.initialInvoice,
    this.onSaved,
  });

  final Invoice? initialInvoice;
  final VoidCallback? onSaved;

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  final _invoiceNoCtrl = TextEditingController();
  final _memoTypeCtrl = TextEditingController();
  final _copyLabelCtrl = TextEditingController();

  final _custNameCtrl = TextEditingController();
  final _custAddrCtrl = TextEditingController();
  final _custDistCtrl = TextEditingController();
  final _custStateCtrl = TextEditingController();
  final _custGstinCtrl = TextEditingController();

  final _challanNoCtrl = TextEditingController();
  final _challanDateCtrl = TextEditingController();
  final _orderNoCtrl = TextEditingController();
  final _orderDateCtrl = TextEditingController();
  final _transporterCtrl = TextEditingController();
  final _lrNoCtrl = TextEditingController();
  final _lrDateCtrl = TextEditingController();
  final _roundOffCtrl = TextEditingController(text: '0.00');

  DateTime _invoiceDate = DateTime.now();
  int? _editingInvoiceId;
  int? _selectedCustomerId;
  bool _autoRoundOff = true;
  bool _initialized = false;
  bool _saving = false;
  List<InvoiceItem> _items = [];

  final _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void didUpdateWidget(covariant BillingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialInvoice != oldWidget.initialInvoice &&
        widget.initialInvoice != null) {
      _loadInvoice(widget.initialInvoice!);
    }
  }

  @override
  void dispose() {
    _invoiceNoCtrl.dispose();
    _memoTypeCtrl.dispose();
    _copyLabelCtrl.dispose();
    _custNameCtrl.dispose();
    _custAddrCtrl.dispose();
    _custDistCtrl.dispose();
    _custStateCtrl.dispose();
    _custGstinCtrl.dispose();
    _challanNoCtrl.dispose();
    _challanDateCtrl.dispose();
    _orderNoCtrl.dispose();
    _orderDateCtrl.dispose();
    _transporterCtrl.dispose();
    _lrNoCtrl.dispose();
    _lrDateCtrl.dispose();
    _roundOffCtrl.dispose();
    super.dispose();
  }

  void _initFromSettings(CompanySettings settings) {
    if (_initialized) return;
    _initialized = true;
    if (widget.initialInvoice != null) {
      _loadInvoice(widget.initialInvoice!);
      return;
    }
    _resetForNew(settings);
  }

  void _loadInvoice(Invoice inv) {
    _editingInvoiceId = inv.id;
    _invoiceNoCtrl.text = inv.invoiceNo;
    _invoiceDate = inv.invoiceDate;
    _memoTypeCtrl.text = inv.memoType;
    _copyLabelCtrl.text = inv.copyLabel;
    _selectedCustomerId = inv.customerId;
    _custNameCtrl.text = inv.customerName;
    _custAddrCtrl.text = inv.customerAddress;
    _custDistCtrl.text = inv.customerDistrict;
    _custStateCtrl.text = inv.customerState;
    _custGstinCtrl.text = inv.customerGstin;
    _challanNoCtrl.text = inv.challanNo;
    _challanDateCtrl.text = inv.challanDate;
    _orderNoCtrl.text = inv.orderNo;
    _orderDateCtrl.text = inv.orderDate;
    _transporterCtrl.text = inv.transporterName;
    _lrNoCtrl.text = inv.lrNo;
    _lrDateCtrl.text = inv.lrDate;
    _autoRoundOff = inv.autoRoundOff;
    _roundOffCtrl.text = inv.roundOff.toStringAsFixed(2);
    _items = List<InvoiceItem>.from(inv.items);
  }

  void _resetForNew(CompanySettings settings) {
    _editingInvoiceId = null;
    _invoiceNoCtrl.text = '${settings.invoicePrefix}${settings.nextInvoiceNo}';
    _invoiceDate = DateTime.now();
    _memoTypeCtrl.text = settings.defaultMemoType;
    _copyLabelCtrl.text = settings.defaultCopyLabel;
    _selectedCustomerId = null;
    _custNameCtrl.clear();
    _custAddrCtrl.clear();
    _custDistCtrl.clear();
    _custStateCtrl.text = settings.stateName;
    _custGstinCtrl.clear();
    _challanNoCtrl.clear();
    _challanDateCtrl.clear();
    _orderNoCtrl.clear();
    _orderDateCtrl.clear();
    _transporterCtrl.clear();
    _lrNoCtrl.clear();
    _lrDateCtrl.clear();
    _autoRoundOff = true;
    _roundOffCtrl.text = '0.00';
    _items = [];
  }

  Invoice _buildCurrentInvoice() {
    return Invoice(
      id: _editingInvoiceId,
      invoiceNo: _invoiceNoCtrl.text.trim(),
      invoiceDate: _invoiceDate,
      memoType: _memoTypeCtrl.text.trim().isEmpty
          ? 'Cash/Debit Memo'
          : _memoTypeCtrl.text.trim(),
      copyLabel: _copyLabelCtrl.text.trim().isEmpty
          ? 'Original/ Duplicate/ Triplicate'
          : _copyLabelCtrl.text.trim(),
      customerId: _selectedCustomerId,
      customerName: _custNameCtrl.text.trim(),
      customerAddress: _custAddrCtrl.text.trim(),
      customerDistrict: _custDistCtrl.text.trim().toUpperCase(),
      customerState: _custStateCtrl.text.trim().toUpperCase(),
      customerGstin: _custGstinCtrl.text.trim().toUpperCase(),
      challanNo: _challanNoCtrl.text.trim(),
      challanDate: _challanDateCtrl.text.trim(),
      orderNo: _orderNoCtrl.text.trim(),
      orderDate: _orderDateCtrl.text.trim(),
      transporterName: _transporterCtrl.text.trim(),
      lrNo: _lrNoCtrl.text.trim(),
      lrDate: _lrDateCtrl.text.trim(),
      roundOff: double.tryParse(_roundOffCtrl.text.trim()) ?? 0,
      autoRoundOff: _autoRoundOff,
      items: [
        for (var i = 0; i < _items.length; i++) _items[i].copyWith(srNo: i + 1),
      ],
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _invoiceDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _invoiceDate = picked);
    }
  }

  Future<void> _pickSavedCustomer() async {
    final customers = await BillingRepository.instance.getCustomers();
    if (!mounted) return;
    if (customers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No saved customers yet. Add one in Customers tab.'),
        ),
      );
      return;
    }

    final searchCtrl = TextEditingController();
    final selected = await showDialog<Customer>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final q = searchCtrl.text.trim().toLowerCase();
          final filtered = q.isEmpty
              ? customers
              : customers
                  .where((c) =>
                      c.name.toLowerCase().contains(q) ||
                      c.gstin.toLowerCase().contains(q) ||
                      c.district.toLowerCase().contains(q))
                  .toList();
          return AlertDialog(
            title: const Text('Select Customer'),
            content: SizedBox(
              width: 460,
              height: 380,
              child: Column(
                children: [
                  TextField(
                    controller: searchCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Search customer...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final c = filtered[i];
                        return ListTile(
                          title: Text(c.name),
                          subtitle: Text(
                            '${c.district} ${c.state} • ${c.gstin}'.trim(),
                          ),
                          onTap: () => Navigator.pop(ctx, c),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );

    if (selected != null) {
      setState(() {
        _selectedCustomerId = selected.id;
        _custNameCtrl.text = selected.name;
        _custAddrCtrl.text = [
          selected.address,
          if (selected.pincode.isNotEmpty) 'PINCODE ${selected.pincode}',
        ].where((s) => s.trim().isNotEmpty).join(' ');
        _custDistCtrl.text = selected.district;
        _custStateCtrl.text = selected.state;
        _custGstinCtrl.text = selected.gstin;
      });
    }
  }

  Future<void> _saveCurrentCustomerToMaster() async {
    final name = _custNameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter Customer Name first')),
      );
      return;
    }
    final id = await BillingRepository.instance.saveCustomer(
      Customer(
        name: name,
        address: _custAddrCtrl.text.trim(),
        district: _custDistCtrl.text.trim().toUpperCase(),
        state: _custStateCtrl.text.trim().toUpperCase(),
        gstin: _custGstinCtrl.text.trim().toUpperCase(),
      ),
    );
    ref.invalidate(customersProvider);
    if (mounted) {
      setState(() => _selectedCustomerId = id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved "$name" to Customers')),
      );
    }
  }

  Future<void> _pickSavedProduct(CompanySettings settings) async {
    final products = await BillingRepository.instance.getProducts();
    if (!mounted) return;
    if (products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No saved products yet. Use Add Item or Products tab.'),
        ),
      );
      return;
    }

    final searchCtrl = TextEditingController();
    final selected = await showDialog<ProductItem>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final q = searchCtrl.text.trim().toLowerCase();
          final filtered = q.isEmpty
              ? products
              : products
                  .where((p) =>
                      p.name.toLowerCase().contains(q) ||
                      p.hsnCode.toLowerCase().contains(q))
                  .toList();
          return AlertDialog(
            title: const Text('Pick Saved Product'),
            content: SizedBox(
              width: 460,
              height: 360,
              child: Column(
                children: [
                  TextField(
                    controller: searchCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Search product or HSN...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final p = filtered[i];
                        return ListTile(
                          title: Text(p.name),
                          subtitle: Text(
                            'HSN: ${p.hsnCode} • Rate: ₹${p.rate} • GST: ${p.cgstRate + p.sgstRate}%',
                          ),
                          onTap: () => Navigator.pop(ctx, p),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );

    if (selected != null && mounted) {
      await _showItemDialog(
        settings,
        prefill: InvoiceItem(
          srNo: _items.length + 1,
          particulars: selected.name,
          hsnCode: selected.hsnCode,
          qty: 1,
          rate: selected.rate,
          cgstRate: selected.cgstRate,
          sgstRate: selected.sgstRate,
        ),
      );
    }
  }

  Future<void> _showItemDialog(
    CompanySettings settings, {
    InvoiceItem? prefill,
    int? editIndex,
  }) async {
    final nameCtrl = TextEditingController(text: prefill?.particulars ?? '');
    final hsnCtrl = TextEditingController(text: prefill?.hsnCode ?? '');
    final qtyCtrl = TextEditingController(
      text: prefill != null ? prefill.qty.toString() : '1',
    );
    final rateCtrl = TextEditingController(
      text: prefill != null ? prefill.rate.toString() : '',
    );
    final cgstCtrl = TextEditingController(
      text: (prefill?.cgstRate ?? settings.defaultCgstRate).toString(),
    );
    final sgstCtrl = TextEditingController(
      text: (prefill?.sgstRate ?? settings.defaultSgstRate).toString(),
    );
    bool saveToMaster = false;

    final result = await showDialog<InvoiceItem>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final qty = double.tryParse(qtyCtrl.text) ?? 0;
          final rate = double.tryParse(rateCtrl.text) ?? 0;
          final cgstR = double.tryParse(cgstCtrl.text) ?? 0;
          final sgstR = double.tryParse(sgstCtrl.text) ?? 0;
          final previewItem = InvoiceItem(
            srNo: 1,
            particulars: nameCtrl.text,
            hsnCode: hsnCtrl.text,
            qty: qty,
            rate: rate,
            cgstRate: cgstR,
            sgstRate: sgstR,
          );

          return AlertDialog(
            title: Text(editIndex == null ? 'Add Line Item' : 'Edit Line Item'),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Particulars / Description *',
                        hintText: 'e.g. TV FLOOR STAND',
                        border: OutlineInputBorder(),
                      ),
                      autofocus: true,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: hsnCtrl,
                            decoration: const InputDecoration(
                              labelText: 'HSN Code',
                              hintText: '83024900',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Qty *',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (_) => setModalState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: rateCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Rate *',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (_) => setModalState(() {}),
                          ),
                        ),
                      ],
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
                            onChanged: (_) => setModalState(() {}),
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
                            onChanged: (_) => setModalState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Text(
                            'Taxable: ₹${previewItem.taxableAmount.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          Text(
                            'GST: ₹${(previewItem.cgstAmount + previewItem.sgstAmount).toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          Text(
                            'Total: ₹${previewItem.totalAmount.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (editIndex == null)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: saveToMaster,
                        onChanged: (v) =>
                            setModalState(() => saveToMaster = v ?? false),
                        title: const Text(
                          'Also save to Products Master',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final parsedQty = double.tryParse(qtyCtrl.text.trim()) ?? 1;
                  final parsedRate = double.tryParse(rateCtrl.text.trim()) ?? 0;
                  final parsedCgst = double.tryParse(cgstCtrl.text.trim()) ?? 0;
                  final parsedSgst = double.tryParse(sgstCtrl.text.trim()) ?? 0;
                  final item = InvoiceItem(
                    srNo: (editIndex ?? _items.length) + 1,
                    particulars: nameCtrl.text.trim(),
                    hsnCode: hsnCtrl.text.trim(),
                    qty: parsedQty <= 0 ? 1 : parsedQty,
                    rate: parsedRate < 0 ? 0 : parsedRate,
                    cgstRate: parsedCgst < 0 ? 0 : parsedCgst,
                    sgstRate: parsedSgst < 0 ? 0 : parsedSgst,
                  );
                  if (saveToMaster) {
                    await BillingRepository.instance.saveProduct(
                      ProductItem(
                        name: item.particulars,
                        hsnCode: item.hsnCode,
                        rate: item.rate,
                        cgstRate: item.cgstRate,
                        sgstRate: item.sgstRate,
                      ),
                    );
                    ref.invalidate(productsProvider);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, item);
                },
                child: Text(editIndex == null ? 'Add' : 'Update'),
              ),
            ],
          );
        },
      ),
    );

    if (result != null) {
      setState(() {
        if (editIndex != null) {
          _items[editIndex] = result;
        } else {
          _items.add(result);
        }
      });
    }
  }

  bool _validateBeforeSave() {
    if (_invoiceNoCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter Invoice No.')),
      );
      return false;
    }
    if (_custNameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter Customer Name')),
      );
      return false;
    }
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one line item')),
      );
      return false;
    }
    return true;
  }

  Future<Invoice?> _saveInvoice() async {
    if (!_validateBeforeSave() || _saving) return null;
    setState(() => _saving = true);
    try {
      final saved = await BillingRepository.instance.saveInvoice(
        _buildCurrentInvoice(),
        incrementInvoiceCounter: _editingInvoiceId == null,
      );
      ref.invalidate(invoicesProvider);
      final _ = await ref.refresh(companySettingsProvider.future);
      if (mounted) {
        setState(() => _editingInvoiceId = saved.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invoice #${saved.invoiceNo} saved')),
        );
      }
      widget.onSaved?.call();
      return saved;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _previewPdf(CompanySettings settings) async {
    if (!_validateBeforeSave()) return;
    final invoice = _buildCurrentInvoice();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PdfPreviewScreen(invoice: invoice, settings: settings),
      ),
    );
  }

  Future<void> _sharePdf(CompanySettings settings) async {
    if (!_validateBeforeSave()) return;
    await InvoicePdfService.sharePdf(
      invoice: _buildCurrentInvoice(),
      settings: settings,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(companySettingsProvider);

    return settingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading settings: $err')),
      data: (settings) {
        _initFromSettings(settings);
        final invoice = _buildCurrentInvoice();

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _editingInvoiceId == null
                  ? 'New Tax Invoice'
                  : 'Edit Invoice #${invoice.invoiceNo}',
            ),
            actions: [
              IconButton(
                tooltip: 'New Blank Invoice',
                icon: const Icon(Icons.note_add_outlined),
                onPressed: () => setState(() => _resetForNew(settings)),
              ),
              IconButton(
                tooltip: 'Preview & Print PDF',
                icon: const Icon(Icons.picture_as_pdf_outlined),
                onPressed: () => _previewPdf(settings),
              ),
              IconButton(
                tooltip: 'Share / Save PDF',
                icon: const Icon(Icons.share_outlined),
                onPressed: () => _sharePdf(settings),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.icon(
                  onPressed: _saving ? null : _saveInvoice,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Saving...' : 'Save'),
                ),
              ),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 960;
              final formSection = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildInvoiceMetaCard(),
                  const SizedBox(height: 12),
                  _buildCustomerCard(),
                  const SizedBox(height: 12),
                  _buildTransportOrderCard(),
                  const SizedBox(height: 12),
                  _buildItemsCard(settings),
                ],
              );
              final summaryCard = _buildSummaryCard(invoice, settings);

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: formSection,
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                        child: summaryCard,
                      ),
                    ),
                  ],
                );
              }

              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  formSection,
                  const SizedBox(height: 12),
                  summaryCard,
                  const SizedBox(height: 24),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildInvoiceMetaCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Invoice Header',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 150,
                  child: TextField(
                    controller: _invoiceNoCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Invoice No. *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  width: 170,
                  child: InkWell(
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Invoice Date',
                        border: OutlineInputBorder(),
                        isDense: true,
                        suffixIcon: Icon(Icons.calendar_today, size: 18),
                      ),
                      child: Text(_dateFormat.format(_invoiceDate)),
                    ),
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: TextField(
                    controller: _memoTypeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Memo Type',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  width: 240,
                  child: TextField(
                    controller: _copyLabelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Copy Label',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                const Text(
                  'Bill To (Customer Details)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _pickSavedCustomer,
                      icon: const Icon(Icons.people_outline, size: 18),
                      label: const Text('Select Customer'),
                    ),
                    TextButton.icon(
                      onPressed: _saveCurrentCustomerToMaster,
                      icon: const Icon(Icons.person_add_alt_1, size: 18),
                      label: const Text('Save Party'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _custNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Customer / Party Name *',
                hintText: 'e.g. M/s. KAVYON ENTERPRISE',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _custAddrCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Address (with Pincode)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: 180,
                  child: TextField(
                    controller: _custDistCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'District',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: TextField(
                    controller: _custStateCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'State',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  width: 230,
                  child: TextField(
                    controller: _custGstinCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Customer GSTIN NO',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransportOrderCard() {
    return Card(
      child: ExpansionTile(
        title: const Text(
          'Challan, Order & Transport Details (Optional)',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 160,
                child: TextField(
                  controller: _challanNoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Challan No.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: 160,
                child: TextField(
                  controller: _challanDateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Challan Date',
                    hintText: 'dd/MM/yyyy',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: 160,
                child: TextField(
                  controller: _orderNoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Order No.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: 160,
                child: TextField(
                  controller: _orderDateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Order Date',
                    hintText: 'dd/MM/yyyy',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: 240,
                child: TextField(
                  controller: _transporterCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Transporter Name',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: 150,
                child: TextField(
                  controller: _lrNoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'L. R. No.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: 150,
                child: TextField(
                  controller: _lrDateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'L. R. Date',
                    hintText: 'dd/MM/yyyy',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemsCard(CompanySettings settings) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  'Line Items (${_items.length})',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _pickSavedProduct(settings),
                      icon: const Icon(Icons.inventory_2_outlined, size: 18),
                      label: const Text('Pick Product'),
                    ),
                    FilledButton.icon(
                      onPressed: () => _showItemDialog(settings),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Item'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_items.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 28),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: const Text(
                  'No items added yet. Tap "Add Item" or "Pick Product".',
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 14,
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    title: Text(
                      item.particulars,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'HSN: ${item.hsnCode.isEmpty ? '-' : item.hsnCode} • Qty: ${item.qty} × ₹${item.rate.toStringAsFixed(2)} • CGST ${item.cgstRate}% (₹${item.cgstAmount.toStringAsFixed(2)}) + SGST ${item.sgstRate}% (₹${item.sgstAmount.toStringAsFixed(2)})',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '₹${item.totalAmount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit Item',
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _showItemDialog(
                            settings,
                            prefill: item,
                            editIndex: index,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove Item',
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () =>
                              setState(() => _items.removeAt(index)),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(Invoice invoice, CompanySettings settings) {
    Widget row(String label, String value, {bool bold = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                  fontSize: bold ? 15 : 13.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  value,
                  style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                    fontSize: bold ? 15 : 13.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Bill Summary',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            row('Sub Total', '₹${invoice.subTotal.toStringAsFixed(2)}'),
            row('CGST Total', '₹${invoice.cgstTotal.toStringAsFixed(2)}'),
            row('SGST Total', '₹${invoice.sgstTotal.toStringAsFixed(2)}'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto Round Off', style: TextStyle(fontSize: 13.5)),
              value: _autoRoundOff,
              onChanged: (v) => setState(() => _autoRoundOff = v),
            ),
            if (!_autoRoundOff)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: _roundOffCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Manual Round Off',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              )
            else
              row(
                'Round Off',
                '₹${invoice.effectiveRoundOff.toStringAsFixed(2)}',
              ),
            const Divider(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Color(settings.accentColorHex).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
              ),
              child: row(
                'Grand Total',
                '₹${invoice.grandTotal.toStringAsFixed(2)}',
                bold: true,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _saving ? null : _saveInvoice,
              icon: const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving...' : 'Save Invoice'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _previewPdf(settings),
              icon: const Icon(Icons.print_outlined),
              label: const Text('Preview & Print PDF'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _sharePdf(settings),
              icon: const Icon(Icons.share_outlined),
              label: const Text('Share / Export PDF'),
            ),
          ],
        ),
      ),
    );
  }
}
