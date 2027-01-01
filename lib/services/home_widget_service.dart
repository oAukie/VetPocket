import 'package:flutter/services.dart';

/// Thin Dart bridge pushing today's summary & progress bar to VetPocketWidgetProvider.
class HomeWidgetService {
  static const MethodChannel _channel =
      MethodChannel('com.vetpocket.vet_pocket/widget');

  static Future<void> updateSummary({
    required String title,
    required String dosesSummary,
    required String mealsSummary,
    required String nextItem,
    required String updatedAt,
    int progressPercent = 100,
  }) async {
    try {
      await _channel.invokeMethod<bool>('updateWidget', {
        'title': title,
        'doses_summary': dosesSummary,
        'meals_summary': mealsSummary,
        'next_item': nextItem,
        'updated_at': updatedAt,
        'progress_percent': progressPercent.clamp(0, 100),
      });
    } catch (_) {
      // Safely ignored on non-Android platforms and widget tests.
    }
  }

  static Future<String?> consumePendingShortcut() async {
    try {
      return await _channel.invokeMethod<String>('consumeShortcut');
    } catch (_) {
      return null;
    }
  }
}
