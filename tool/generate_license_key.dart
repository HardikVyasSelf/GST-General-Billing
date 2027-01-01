import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

const String _hmacSecret = 'RPOS-OFFLINE-LICENSE-SECRET-2026-9F4A';

String _formatYmd(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y$m$d';
}

String computeDatedActivationKey(String requestCode, DateTime expiryDate) {
  final normalized = requestCode.trim().toUpperCase();
  final ymd = _formatYmd(expiryDate);
  final hmac = Hmac(sha256, utf8.encode(_hmacSecret));
  final digest =
      hmac.convert(utf8.encode('$normalized|$ymd')).toString().toUpperCase();
  final short = digest.substring(0, 16);
  return 'ACT-$ymd-${short.substring(0, 4)}-${short.substring(4, 8)}-${short.substring(8, 12)}-${short.substring(12, 16)}';
}

/// Vendor CLI tool to generate a 1-year (or custom days) hardware-bound Activation Key.
///
/// Usage:
///   dart run tool/generate_license_key.dart POS-XXXX-XXXX-XXXX [validity_days]
void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln(
        'Usage: dart run tool/generate_license_key.dart <REQUEST_CODE> [validity_days]');
    stderr.writeln(
        'Example: dart run tool/generate_license_key.dart POS-1A2B-3C4D-5E6F');
    exitCode = 64;
    return;
  }

  final requestCode = args.first.trim().toUpperCase();
  if (!requestCode.startsWith('POS-')) {
    stderr.writeln(
        'Error: Request code must start with POS- (got "$requestCode")');
    exitCode = 64;
    return;
  }

  final validityDays = args.length >= 2 ? (int.tryParse(args[1]) ?? 365) : 365;
  final expiryDate = DateTime.now().add(Duration(days: validityDays));
  final activationKey = computeDatedActivationKey(requestCode, expiryDate);

  stdout.writeln('Request Code   : $requestCode');
  stdout.writeln('Valid For      : $validityDays days');
  stdout.writeln('Expires On     : ${_formatYmd(expiryDate)} (YYYYMMDD)');
  stdout.writeln('Activation Key : $activationKey');
}
