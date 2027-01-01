import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../services/license_service.dart';
import '../../state/billing_providers.dart';

Future<void> showRenewLicenseDialog(
  BuildContext context,
  WidgetRef ref,
  LicenseInfo info,
) {
  final keyCtrl = TextEditingController();
  String? error;
  bool saving = false;

  return showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        Future<void> submitRenewal() async {
          if (saving) return;
          setModalState(() {
            saving = true;
            error = null;
          });
          final ok = await LicenseService.instance.activate(
            activationKey: keyCtrl.text,
          );
          if (!ctx.mounted) return;
          if (ok) {
            ref.invalidate(licenseStatusProvider);
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('License renewed successfully!')),
            );
          } else {
            setModalState(() {
              saving = false;
              error =
                  'Invalid or expired key for this device. Please check and try again.';
            });
          }
        }

        return AlertDialog(
          title: const Text('Renew Software License'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Call / WhatsApp ${LicenseService.vendorSupportPhone} with your System Request Code to get a new 1-year Activation Key.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          info.requestCode,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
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
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text('Request Code copied'),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: keyCtrl,
                  decoration: const InputDecoration(
                    labelText: 'New 1-Year Activation Key',
                    hintText: 'ACT-YYYYMMDD-XXXX-XXXX-XXXX-XXXX',
                  ),
                  autofocus: true,
                  onSubmitted: (_) => submitRenewal(),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: TextStyle(color: Colors.red.shade700, fontSize: 12.5),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: saving ? null : submitRenewal,
              icon: const Icon(Icons.verified_user_outlined),
              label: Text(saving ? 'Checking...' : 'Activate Renewal'),
            ),
          ],
        );
      },
    ),
  );
}

class ActivationScreen extends ConsumerStatefulWidget {
  const ActivationScreen({
    super.key,
    required this.licenseInfo,
  });

  final LicenseInfo licenseInfo;

  @override
  ConsumerState<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends ConsumerState<ActivationScreen> {
  final _customerCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  String? _error;
  bool _activating = false;

  @override
  void initState() {
    super.initState();
    _customerCtrl.text = widget.licenseInfo.customerName;
  }

  @override
  void dispose() {
    _customerCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _activating = true;
    });
    try {
      final ok = await LicenseService.instance.activate(
        activationKey: _keyCtrl.text,
        customerName: _customerCtrl.text,
      );
      if (!mounted) return;
      if (ok) {
        ref.invalidate(licenseStatusProvider);
      } else {
        setState(() {
          _error =
              'Invalid or expired Activation Key for this device. Please contact ${LicenseService.vendorSupportPhone}.';
        });
      }
    } finally {
      if (mounted) setState(() => _activating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.licenseInfo;
    final expiredDateText = info.expiryDate != null
        ? DateFormat('dd MMM yyyy').format(info.expiryDate!)
        : null;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Card(
              margin: const EdgeInsets.all(24),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: info.isExpired
                                ? Colors.red.shade50
                                : const Color(0xFF5B9BD5).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            info.isExpired
                                ? Icons.event_busy
                                : Icons.lock_outline,
                            color: info.isExpired
                                ? Colors.red.shade700
                                : const Color(0xFF2B6CB0),
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                info.isExpired
                                    ? 'Software License Expired'
                                    : 'Activate Billing Software',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                info.isExpired
                                    ? 'Your 1-year license expired${expiredDateText != null ? ' on $expiredDateText' : ''}.'
                                    : 'Enter your Activation Key to unlock GST Tax Invoice Billing.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'System Request Code',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: SelectableText(
                              info.requestCode,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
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
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Request Code copied'),
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Share this Request Code with ${LicenseService.vendorSupportPhone} to receive your Activation Key.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _customerCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Business / Customer Name (Optional)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.business_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _keyCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Activation Key',
                        hintText: 'ACT-YYYYMMDD-XXXX-XXXX-XXXX-XXXX',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.vpn_key_outlined),
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Colors.red.shade800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _activating ? null : _submit,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.verified_user_outlined),
                      label: Text(
                        _activating ? 'Activating...' : 'Activate Software',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
