import 'package:flutter/services.dart';

/// Lightweight native Android BiometricPrompt wrapper (API 28+, zero plugins).
class BiometricService {
  static const MethodChannel _channel =
      MethodChannel('com.vetpocket.vet_pocket/biometric');

  static Future<bool> canAuthenticate() async {
    try {
      final ok = await _channel.invokeMethod<bool>('canAuthenticate');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticate({
    String title = 'Unlock VetPocket',
    String subtitle = 'Confirm your identity to access your pets',
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('authenticate', {
        'title': title,
        'subtitle': subtitle,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
