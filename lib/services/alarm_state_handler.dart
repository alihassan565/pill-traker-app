import 'dart:async';
import '../providers/medicine_provider.dart';

class AlarmStateHandler {
  static bool _isResponded = false;

  static void onNotificationTap(String? payload) {
    _isResponded = true;
    // navigate to Alarm Screen (handled in main.dart)
  }

  static Future<void> evaluate(
    MedicineProvider provider,
    String recordId,
  ) async {
    await Future.delayed(const Duration(minutes: 6));

    if (_isResponded) {
      await provider.markDoseAsTakenFromAlarm(recordId);
    } else {
      await provider.markDoseAsMissedFromAlarm(recordId);
    }
    _isResponded = false;
  }
}
