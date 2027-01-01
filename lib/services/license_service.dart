import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/db/database_helper.dart';

class LicenseInfo {
  const LicenseInfo({
    required this.isActivated,
    required this.requestCode,
    this.customerName = '',
    this.expiryDate,
    this.daysRemaining,
    this.isExpired = false,
  });

  final bool isActivated;
  final String requestCode;
  final String customerName;
  final DateTime? expiryDate;
  final int? daysRemaining;
  final bool isExpired;

  /// True during the final 14 days (2 weeks) before expiry.
  bool get isExpiringSoon =>
      isActivated && daysRemaining != null && daysRemaining! <= 14;
}

/// Offline hardware-bound activation service matching Tadka POS licensing logic.
class LicenseService {
  LicenseService._();

  static final LicenseService instance = LicenseService._();

  static const String _fingerprintSalt = 'RPOS-HW-FP-2026-V1';
  static const String _hmacSecret = 'RPOS-OFFLINE-LICENSE-SECRET-2026-9F4A';
  static const String _keySetting = 'license_key';
  static const String _customerSetting = 'license_customer';
  static const String _activatedAtSetting = 'license_activated_at';
  static const String _lastSeenSetting = 'license_last_seen';

  static const int defaultValidityDays = 365;
  static const int reminderWindowDays = 14;
  static const String vendorSupportPhone = '+91 94264 77743';

  String? _cachedRequestCode;

  Future<String> getRequestCode() async {
    if (_cachedRequestCode != null) return _cachedRequestCode!;
    final rawId = await _readHardwareId();
    final digest = sha256
        .convert(utf8.encode('$_fingerprintSalt:$rawId'))
        .toString()
        .toUpperCase();
    final short = digest.substring(0, 12);
    _cachedRequestCode =
        'POS-${short.substring(0, 4)}-${short.substring(4, 8)}-${short.substring(8, 12)}';
    return _cachedRequestCode!;
  }

  static String _formatYmd(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }

  static DateTime? _parseYmd(String ymd) {
    if (!RegExp(r'^\d{8}$').hasMatch(ymd)) return null;
    final y = int.parse(ymd.substring(0, 4));
    final m = int.parse(ymd.substring(4, 6));
    final d = int.parse(ymd.substring(6, 8));
    final dt = DateTime(y, m, d, 23, 59, 59);
    if (dt.year != y || dt.month != m || dt.day != d) return null;
    return dt;
  }

  /// Generates a 1-year (or custom expiry) signed activation key:
  /// `ACT-YYYYMMDD-XXXX-XXXX-XXXX-XXXX`
  static String computeExpectedActivationKey(
    String requestCode, {
    DateTime? expiryDate,
  }) {
    final normalized = requestCode.trim().toUpperCase();
    final exp =
        expiryDate ?? DateTime.now().add(const Duration(days: defaultValidityDays));
    final ymd = _formatYmd(exp);
    final hmac = Hmac(sha256, utf8.encode(_hmacSecret));
    final digest =
        hmac.convert(utf8.encode('$normalized|$ymd')).toString().toUpperCase();
    final short = digest.substring(0, 16);
    return 'ACT-$ymd-${short.substring(0, 4)}-${short.substring(4, 8)}-${short.substring(8, 12)}-${short.substring(12, 16)}';
  }

  /// Legacy (undated) key computation kept for backwards compatibility.
  static String _computeLegacyActivationKey(String requestCode) {
    final normalized = requestCode.trim().toUpperCase();
    final hmac = Hmac(sha256, utf8.encode(_hmacSecret));
    final digest =
        hmac.convert(utf8.encode(normalized)).toString().toUpperCase();
    final short = digest.substring(0, 16);
    return 'ACT-${short.substring(0, 4)}-${short.substring(4, 8)}-${short.substring(8, 12)}-${short.substring(12, 16)}';
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Extracts expiry date if [key] is a valid dated key for [requestCode].
  static DateTime? parseValidDatedKeyExpiry(
    String key, {
    required String requestCode,
  }) {
    final actual = key.trim().toUpperCase();
    final parts = actual.split('-');
    // Expected: ACT-YYYYMMDD-XXXX-XXXX-XXXX-XXXX (6 parts)
    if (parts.length != 6 || parts[0] != 'ACT') return null;
    final expiry = _parseYmd(parts[1]);
    if (expiry == null) return null;
    final expected =
        computeExpectedActivationKey(requestCode, expiryDate: expiry);
    if (!_constantTimeEquals(expected, actual)) return null;
    return expiry;
  }

  static bool verifyActivationKey(
    String key, {
    required String requestCode,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final datedExpiry = parseValidDatedKeyExpiry(key, requestCode: requestCode);
    if (datedExpiry != null) {
      return !referenceNow.isAfter(datedExpiry);
    }
    final legacyExpected = _computeLegacyActivationKey(requestCode);
    return _constantTimeEquals(legacyExpected, key.trim().toUpperCase());
  }

  Future<LicenseInfo> checkLicense({DateTime? now}) async {
    final requestCode = await getRequestCode();
    final currentNow = now ?? DateTime.now();
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'settings',
      where: 'key IN (?, ?, ?, ?)',
      whereArgs: [
        _keySetting,
        _customerSetting,
        _activatedAtSetting,
        _lastSeenSetting,
      ],
    );
    final map = <String, String>{
      for (final r in rows) r['key'] as String: r['value'] as String,
    };

    // Track latest seen timestamp to protect against simple clock rollback.
    final lastSeenRaw = map[_lastSeenSetting];
    final lastSeen =
        lastSeenRaw != null ? DateTime.tryParse(lastSeenRaw) : null;
    final effectiveNow =
        (lastSeen != null && lastSeen.isAfter(currentNow)) ? lastSeen : currentNow;

    if (lastSeen == null || currentNow.isAfter(lastSeen)) {
      await db.rawInsert(
        'INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)',
        [_lastSeenSetting, currentNow.toIso8601String()],
      );
    }

    final savedKey = map[_keySetting] ?? '';
    final customer = map[_customerSetting] ?? '';
    if (savedKey.isEmpty) {
      return LicenseInfo(
        isActivated: false,
        requestCode: requestCode,
        customerName: customer,
      );
    }

    // 1. Check dated key format (ACT-YYYYMMDD-XXXX-XXXX-XXXX-XXXX)
    DateTime? expiry =
        parseValidDatedKeyExpiry(savedKey, requestCode: requestCode);

    // 2. Fallback for legacy undated keys: valid 365 days from activation date
    if (expiry == null) {
      final legacyExpected = _computeLegacyActivationKey(requestCode);
      if (!_constantTimeEquals(
          legacyExpected, savedKey.trim().toUpperCase())) {
        return LicenseInfo(
          isActivated: false,
          requestCode: requestCode,
          customerName: customer,
        );
      }
      final activatedAt =
          DateTime.tryParse(map[_activatedAtSetting] ?? '') ?? currentNow;
      if (map[_activatedAtSetting] == null) {
        await db.rawInsert(
          'INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)',
          [_activatedAtSetting, activatedAt.toIso8601String()],
        );
      }
      expiry = activatedAt.add(const Duration(days: defaultValidityDays));
    }

    final todayDate =
        DateTime(effectiveNow.year, effectiveNow.month, effectiveNow.day);
    final expiryDateOnly = DateTime(expiry.year, expiry.month, expiry.day);
    final daysRemaining = expiryDateOnly.difference(todayDate).inDays;

    if (daysRemaining < 0) {
      return LicenseInfo(
        isActivated: false,
        requestCode: requestCode,
        customerName: customer,
        expiryDate: expiry,
        daysRemaining: 0,
        isExpired: true,
      );
    }

    return LicenseInfo(
      isActivated: true,
      requestCode: requestCode,
      customerName: customer,
      expiryDate: expiry,
      daysRemaining: daysRemaining,
      isExpired: false,
    );
  }

  Future<bool> activate({
    required String activationKey,
    String customerName = '',
    DateTime? now,
  }) async {
    final requestCode = await getRequestCode();
    final referenceNow = now ?? DateTime.now();
    if (!verifyActivationKey(
      activationKey,
      requestCode: requestCode,
      now: referenceNow,
    )) {
      return false;
    }
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      await txn.rawInsert(
        'INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)',
        [_keySetting, activationKey.trim().toUpperCase()],
      );
      if (customerName.trim().isNotEmpty) {
        await txn.rawInsert(
          'INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)',
          [_customerSetting, customerName.trim()],
        );
      }
      await txn.rawInsert(
        'INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)',
        [_activatedAtSetting, referenceNow.toIso8601String()],
      );
      await txn.rawInsert(
        'INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)',
        [_lastSeenSetting, referenceNow.toIso8601String()],
      );
    });
    return true;
  }

  Future<String> _readHardwareId() async {
    try {
      if (Platform.isWindows) {
        final reg = await Process.run(
          'reg',
          ['query', r'HKLM\SOFTWARE\Microsoft\Cryptography', '/v', 'MachineGuid'],
        );
        if (reg.exitCode == 0) {
          final match = RegExp(r'MachineGuid\s+REG_SZ\s+([^\r\n]+)')
              .firstMatch(reg.stdout.toString());
          if (match != null && match.group(1)!.trim().isNotEmpty) {
            return match.group(1)!.trim();
          }
        }
        final wmic = await Process.run('wmic', ['csproduct', 'get', 'uuid']);
        if (wmic.exitCode == 0) {
          final lines = wmic.stdout
              .toString()
              .split(RegExp(r'\r?\n'))
              .map((l) => l.trim())
              .where((l) => l.isNotEmpty && l.toUpperCase() != 'UUID')
              .toList();
          if (lines.isNotEmpty) return lines.first;
        }
      } else if (Platform.isMacOS) {
        final ioreg = await Process.run(
          'ioreg',
          ['-rd1', '-c', 'IOPlatformExpertDevice'],
        );
        if (ioreg.exitCode == 0) {
          final match = RegExp(r'"IOPlatformUUID"\s*=\s*"([^"]+)"')
              .firstMatch(ioreg.stdout.toString());
          if (match != null && match.group(1)!.trim().isNotEmpty) {
            return match.group(1)!.trim();
          }
        }
      } else if (Platform.isLinux) {
        final machineIdFile = File('/etc/machine-id');
        if (await machineIdFile.exists()) {
          final content = (await machineIdFile.readAsString()).trim();
          if (content.isNotEmpty) return content;
        }
      } else if (Platform.isAndroid || Platform.isIOS) {
        // Persist a stable per-install device ID on mobile platforms.
        final dir = await getApplicationSupportDirectory();
        await dir.create(recursive: true);
        final fpFile = File(p.join(dir.path, '.device_fp'));
        if (await fpFile.exists()) {
          final content = (await fpFile.readAsString()).trim();
          if (content.isNotEmpty) return content;
        }
        final rand = Random.secure();
        final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
        final id =
            'MOB-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase()}';
        await fpFile.writeAsString(id, flush: true);
        return id;
      }
    } catch (_) {
      // Fall back to OS/hostname identifier below
    }
    return '${Platform.operatingSystem}:${Platform.localHostname}';
  }
}
