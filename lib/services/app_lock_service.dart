import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Pure offline PIN hashing & verification helper using salted SHA-256.
class AppLockService {
  static String generateSalt({int byteLength = 16}) {
    final rng = Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String hashPin(String pin, String salt) {
    final normalized = pin.trim();
    final bytes = utf8.encode('$salt::$normalized');
    return sha256.convert(bytes).toString();
  }

  static bool verifyPin({
    required String pin,
    required String salt,
    required String expectedHash,
  }) {
    if (salt.isEmpty || expectedHash.isEmpty) return false;
    final actual = hashPin(pin, salt);
    if (actual.length != expectedHash.length) return false;
    // Constant-time comparison
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return diff == 0;
  }

  static bool isValidPin(String pin) {
    final trimmed = pin.trim();
    return RegExp(r'^\d{4,8}$').hasMatch(trimmed);
  }
}
