import 'package:package_info_plus/package_info_plus.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';

/// Service to handle notification and alarm permissions
class PermissionService {
  /// Request notification permission (Android 13+)
  static Future<bool> requestNotificationPermission() async {
    if (await Permission.notification.isGranted) {
      return true;
    }
    
    final status = await Permission.notification.request();
    return status.isGranted;
  }
  
  /// Request exact alarm permission (Android 12+)
  static Future<bool> requestExactAlarmPermission() async {
    // Exact alarm permission is Android-specific and not supported/needed on web
    if (kIsWeb) return true;

    // Check Android version, only needed for Android 12+ (API 31+)
    // But since we can't easily check version here without device_info, 
    // we rely on the permission check which handles it gracefully.
    
    try {
      if (await Permission.scheduleExactAlarm.isGranted) {
        return true;
      }
      
      // Some devices might require opening settings for this
      final status = await Permission.scheduleExactAlarm.request();
      if (status.isGranted) return true;
      
      // If denied, we might need to open settings manually
      // But typically request() handles the system dialog or redirect
      return status.isGranted;
    } catch (e) {
      return true; 
    }
  }

  /// Request to ignore battery optimizations (Android)
  static Future<void> requestBatteryOptimization() async {
    if (kIsWeb) return;

    try {
      // Check if already ignored
      if (await Permission.ignoreBatteryOptimizations.isGranted) {
        return;
      }

      // Use Intent to open specific settings
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      final intent = AndroidIntent(
        action: 'android.settings.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS',
        data: 'package:${packageInfo.packageName}',
      );
      await intent.launch();
    } catch (e) {
      debugPrint('Error requesting battery optimization: $e');
    }
  }

  static Future<bool> isIgnoringBatteryOptimizations() async {
    if (kIsWeb) return true;
    return await Permission.ignoreBatteryOptimizations.isGranted;
  }

  
  /// Request all required permissions
  static Future<Map<String, bool>> requestAllPermissions() async {
    final results = <String, bool>{};
    
    // Request notification permission
    results['notification'] = await requestNotificationPermission();
    
    // Request exact alarm permission
    results['exactAlarm'] = await requestExactAlarmPermission();
    
    return results;
  }
  
  /// Check if all permissions are granted
  static Future<bool> checkAllPermissions() async {
    final notificationGranted = await Permission.notification.isGranted;
    
    // Skip alarm check on web
    final alarmGranted = kIsWeb ? true : await Permission.scheduleExactAlarm.isGranted;
    
    return notificationGranted && alarmGranted;
  }
  
  /// Show settings dialog if permission was permanently denied
  static Future<void> openAppSettings() async {
    await openAppSettings();
  }

}
