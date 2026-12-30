import 'package:flutter/services.dart';

/// Bridges today's pet care summary to the native Android home screen widget
/// and consumes pending Android long-press launcher shortcut actions.
class HomeWidgetService {
  static const MethodChannel _channel =
      MethodChannel('com.vetpocket.vet_pocket/widget');

  static Future<void> updateSummary({
    required String title,
    required String dosesSummary,
    required String mealsSummary,
    required String nextItem,
    required String updatedAt,
  }) async {
    try {
      await _channel.invokeMethod<bool>('updateWidget', <String, String>{
        'title': title,
        'doses_summary': dosesSummary,
        'meals_summary': mealsSummary,
        'next_item': nextItem,
        'updated_at': updatedAt,
      });
    } catch (_) {
      // Safe no-op on non-Android platforms or tests without plugin bindings.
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
