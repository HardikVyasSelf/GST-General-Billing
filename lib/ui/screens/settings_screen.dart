import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/billing_models.dart';
import '../../data/repositories/billing_repository.dart';
import '../../state/billing_providers.dart';
import 'activation_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _companyNameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _gstNoCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();

  final _bankNameCtrl = TextEditingController();
  final _accountNoCtrl = TextEditingController();
  final _ifscCtrl = TextEditingController();

  final _prefixCtrl = TextEditingController();
  final _nextInvoiceNoCtrl = TextEditingController();
  final _cgstCtrl = TextEditingController();
  final _sgstCtrl = TextEditingController();
  final _memoTypeCtrl = TextEditingController();
  final _copyLabelCtrl = TextEditingController();
  final _termsCtrl = TextEditingController();

  String _logoPath = '';
  String _stampPath = '';
  int _accentColorHex = 0xFF5B9BD5;
  bool _loaded = false;
  bool _saving = false;

  static const _accentPalette = <int, String>{
    0xFF5B9BD5: 'Classic Blue',
    0xFF2B6CB0: 'Deep Blue',
    0xFF0F766E: 'Teal',
    0xFF2E7D32: 'Emerald',
    0xFF334155: 'Slate',
  };

  @override
  void dispose() {
    _companyNameCtrl.dispose();
    _addressCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _gstNoCtrl.dispose();
    _stateCtrl.dispose();
    _bankNameCtrl.dispose();
    _accountNoCtrl.dispose();
    _ifscCtrl.dispose();
    _prefixCtrl.dispose();
    _nextInvoiceNoCtrl.dispose();
    _cgstCtrl.dispose();
    _sgstCtrl.dispose();
    _memoTypeCtrl.dispose();
    _copyLabelCtrl.dispose();
    _termsCtrl.dispose();
    super.dispose();
  }

  void _populateFields(CompanySettings s) {
    if (_loaded) return;
    _loaded = true;
    _companyNameCtrl.text = s.companyName;
    _addressCtrl.text = s.address;
    _emailCtrl.text = s.email;
    _phoneCtrl.text = s.phone;
    _gstNoCtrl.text = s.gstNo;
    _stateCtrl.text = s.stateName;
    _bankNameCtrl.text = s.bankNameBranch;
    _accountNoCtrl.text = s.accountNo;
    _ifscCtrl.text = s.ifscCode;
    _prefixCtrl.text = s.invoicePrefix;
    _nextInvoiceNoCtrl.text = s.nextInvoiceNo.toString();
    _cgstCtrl.text = s.defaultCgstRate.toString();
    _sgstCtrl.text = s.defaultSgstRate.toString();
    _memoTypeCtrl.text = s.defaultMemoType;
    _copyLabelCtrl.text = s.defaultCopyLabel;
    _termsCtrl.text = s.termsAndConditions;
    _logoPath = s.logoPath;
    _stampPath = s.stampPath;
    _accentColorHex = s.accentColorHex;
  }

  Future<void> _pickImage(bool isLogo) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    final pickedPath = result?.files.single.path;
    if (pickedPath == null || pickedPath.isEmpty) return;

    final storedPath = await BillingRepository.instance.storeBrandImage(
      pickedPath,
      isLogo ? 'logo' : 'stamp',
    );
    if (!mounted) return;
    setState(() {
      if (isLogo) {
        _logoPath = storedPath;
      } else {
        _stampPath = storedPath;
      }
    });
  }

  Future<void> _saveSettings() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final updated = CompanySettings(
        companyName: _companyNameCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        gstNo: _gstNoCtrl.text.trim().toUpperCase(),
        stateName: _stateCtrl.text.trim().toUpperCase(),
        logoPath: _logoPath,
        stampPath: _stampPath,
        bankNameBranch: _bankNameCtrl.text.trim(),
        accountNo: _accountNoCtrl.text.trim(),
        ifscCode: _ifscCtrl.text.trim().toUpperCase(),
        termsAndConditions: _termsCtrl.text.trim(),
        invoicePrefix: _prefixCtrl.text.trim(),
        nextInvoiceNo: int.tryParse(_nextInvoiceNoCtrl.text.trim()) ?? 1,
        defaultCgstRate: double.tryParse(_cgstCtrl.text.trim()) ?? 9.0,
        defaultSgstRate: double.tryParse(_sgstCtrl.text.trim()) ?? 9.0,
        defaultMemoType: _memoTypeCtrl.text.trim().isEmpty
            ? 'Cash/Debit Memo'
            : _memoTypeCtrl.text.trim(),
        defaultCopyLabel: _copyLabelCtrl.text.trim().isEmpty
            ? 'Original/ Duplicate/ Triplicate'
            : _copyLabelCtrl.text.trim(),
        accentColorHex: _accentColorHex,
      );
      await BillingRepository.instance.saveCompanySettings(updated);
      ref.invalidate(companySettingsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Company settings saved')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildImagePickerCard({
    required String title,
    required String subtitle,
    required String path,
    required VoidCallback onPick,
    required VoidCallback onClear,
  }) {
    final hasFile = path.isNotEmpty && File(path).existsSync();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasFile
                ? Image.file(File(path), fit: BoxFit.contain)
                : Icon(Icons.image_outlined, color: Colors.grey.shade500),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onPick,
                      icon: const Icon(Icons.upload_file, size: 16),
                      label: Text(hasFile ? 'Change' : 'Upload'),
                    ),
                    if (hasFile)
                      TextButton.icon(
                        onPressed: onClear,
                        icon: const Icon(Icons.delete_outline, size: 16),
                        label: const Text('Remove'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(companySettingsProvider);
    final licenseAsync = ref.watch(licenseStatusProvider);

    return settingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Failed to load settings: $err')),
      data: (settings) {
        _populateFields(settings);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Company & Invoice Settings'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.icon(
                  onPressed: _saving ? null : _saveSettings,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Saving...' : 'Save Settings'),
                ),
              ),
            ],
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 1. Company Identity & Logo
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Company Details',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final isWide = constraints.maxWidth >= 650;
                              final logoCard = _buildImagePickerCard(
                                title: 'Company Logo',
                                subtitle: 'Shown at top-left of Tax Invoice',
                                path: _logoPath,
                                onPick: () => _pickImage(true),
                                onClear: () => setState(() => _logoPath = ''),
                              );
                              final stampCard = _buildImagePickerCard(
                                title: 'Company Stamp / Seal',
                                subtitle: 'Shown above Authorised Signatory',
                                path: _stampPath,
                                onPick: () => _pickImage(false),
                                onClear: () => setState(() => _stampPath = ''),
                              );
                              if (isWide) {
                                return Row(
                                  children: [
                                    Expanded(child: logoCard),
                                    const SizedBox(width: 12),
                                    Expanded(child: stampCard),
                                  ],
                                );
                              }
                              return Column(
                                children: [
                                  logoCard,
                                  const SizedBox(height: 12),
                                  stampCard,
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _companyNameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Company Name',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _addressCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Company Address',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              SizedBox(
                                width: 260,
                                child: TextField(
                                  controller: _emailCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Email',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 200,
                                child: TextField(
                                  controller: _phoneCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Phone (Optional)',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 240,
                                child: TextField(
                                  controller: _gstNoCtrl,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  decoration: const InputDecoration(
                                    labelText: 'GST NO',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 180,
                                child: TextField(
                                  controller: _stateCtrl,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  decoration: const InputDecoration(
                                    labelText: 'State',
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
                  const SizedBox(height: 14),

                  // 2. Bank Account Details
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Bank Account Details',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _bankNameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Bank Name & Branch',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              SizedBox(
                                width: 280,
                                child: TextField(
                                  controller: _accountNoCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Account Number (ACC NO)',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 220,
                                child: TextField(
                                  controller: _ifscCtrl,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  decoration: const InputDecoration(
                                    labelText: 'IFSC Code',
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
                  const SizedBox(height: 14),

                  // 3. Invoice Defaults & Terms
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Invoice Defaults & Terms',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              SizedBox(
                                width: 150,
                                child: TextField(
                                  controller: _prefixCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Invoice Prefix',
                                    hintText: 'e.g. AE/',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 150,
                                child: TextField(
                                  controller: _nextInvoiceNoCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Next Invoice No.',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 140,
                                child: TextField(
                                  controller: _cgstCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: const InputDecoration(
                                    labelText: 'Default CGST %',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 140,
                                child: TextField(
                                  controller: _sgstCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: const InputDecoration(
                                    labelText: 'Default SGST %',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 220,
                                child: TextField(
                                  controller: _memoTypeCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Default Memo Label',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 260,
                                child: TextField(
                                  controller: _copyLabelCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Default Copy Label',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Invoice Accent Color',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: _accentPalette.entries.map((entry) {
                              final selected = _accentColorHex == entry.key;
                              return ChoiceChip(
                                selected: selected,
                                label: Text(entry.value),
                                avatar: CircleAvatar(
                                  backgroundColor: Color(entry.key),
                                ),
                                onSelected: (_) =>
                                    setState(() => _accentColorHex = entry.key),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _termsCtrl,
                            maxLines: 5,
                            decoration: const InputDecoration(
                              labelText: 'Terms & Conditions (one per line)',
                              border: OutlineInputBorder(),
                              alignLabelWithHint: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 4. Software License & Activation
                  licenseAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (info) {
                      final expiryText = info.expiryDate != null
                          ? DateFormat('dd MMM yyyy').format(info.expiryDate!)
                          : 'N/A';
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.verified_user_outlined),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Software License & Activation',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => showRenewLicenseDialog(
                                      context,
                                      ref,
                                      info,
                                    ),
                                    icon: const Icon(Icons.vpn_key_outlined),
                                    label: const Text('Renew Key'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: SelectableText(
                                      'Request Code: ${info.requestCode}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Copy Request Code',
                                    icon: const Icon(Icons.copy, size: 18),
                                    onPressed: () async {
                                      await Clipboard.setData(
                                        ClipboardData(text: info.requestCode),
                                      );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content:
                                                Text('Request Code copied'),
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                              if (info.customerName.isNotEmpty)
                                Text('Licensed To: ${info.customerName}'),
                              Text(
                                'Valid Until: $expiryText (${info.daysRemaining ?? 0} days remaining)',
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
