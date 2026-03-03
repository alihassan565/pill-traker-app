import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'; // for Colors

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:logging/logging.dart';


import 'package:firebase_auth/firebase_auth.dart';
import 'firestore_service.dart';

class NotificationService {
  static final NotificationService _notificationServiceInstance = NotificationService._internal();
  factory NotificationService() => _notificationServiceInstance;
  NotificationService._internal();


  final Logger _logger = Logger('NotificationService');
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();


  Future<void> initialize({Function(String?)? onNotificationTap}) async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (onNotificationTap != null) {
          onNotificationTap(response.payload);
        }
      },
    );

    // Explicitly create the channel to ensure sound works
    // Using v3 to force update on devices where older channel exists
    final AndroidNotificationChannel channel = AndroidNotificationChannel(
      'medicine_alarm_channel_v3', // id
      'Medicine Alarms', // title
      description: 'Critical medicine reminders',
      importance: Importance.max,
      sound: const RawResourceAndroidNotificationSound('alarm_sound'),
      playSound: true,
      enableVibration: true,
      vibrationPattern: kIsWeb ? null : Int64List.fromList([0, 1200, 500, 1200]),
      ledColor: Colors.red,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    );

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
        
    _logger.info('Notification Channel created: ${channel.id}');
  }

  Future<void> scheduleNotification(
    String id,
    String title,
    String body,
    DateTime scheduledTime,
    List<int> daysOfWeek,
  ) async {
    final now = DateTime.now();
    for (final day in daysOfWeek) {
      final scheduledDate = _getNextScheduledDate(scheduledTime, day, now);
      if (scheduledDate.isAfter(now)) {
        // Generate safe notification ID using hash
        final notificationId = (id.hashCode.abs() + day) % 2147483647;
        
        await _flutterLocalNotificationsPlugin.zonedSchedule(
          notificationId,
          title,
          body,
          tz.TZDateTime.from(scheduledDate, tz.local),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'medicine_channel',
              'Medicine Reminders',
              channelDescription: 'Reminders to take medicine',
              importance: Importance.max,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
    }
  }

  Future<void> scheduleAlarm(
    String medicineId,
    String recordId,
    String title,
    String body,
    DateTime scheduledTime, {
    String? soundUri,
  }) async {
    final alarmId = _generateAlarmId(medicineId, recordId, 'initial');
    
    // Cancel existing alarm first to prevent duplicates
    await _flutterLocalNotificationsPlugin.cancel(alarmId);
    
    // Safety check: if time is in the past, add 1 day
    // This prevents "silent failures" where Android ignores past times
    DateTime finalScheduledTime = scheduledTime;
    if (finalScheduledTime.isBefore(DateTime.now())) {
      finalScheduledTime = finalScheduledTime.add(const Duration(days: 1));
      _logger.info('Scheduled time passed, expecting for tomorrow: $finalScheduledTime');
    }

    try {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        alarmId,
        title,
        body,
        tz.TZDateTime.from(finalScheduledTime, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'medicine_alarm_channel_v3',
            'Medicine Alarms',
            channelDescription: 'Critical medicine reminders',
            importance: Importance.max,
            priority: Priority.max,
            fullScreenIntent: true,
            visibility: NotificationVisibility.public,
            category: AndroidNotificationCategory.alarm,
            ongoing: true,
            autoCancel: false,
            vibrationPattern: kIsWeb ? null : Int64List.fromList([0, 1200, 500, 1200]),
            sound: soundUri != null
                ? UriAndroidNotificationSound(soundUri)
                : const RawResourceAndroidNotificationSound('alarm_sound'),
            playSound: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        ),


        androidScheduleMode: AndroidScheduleMode.alarmClock, // More precise than exactAllowWhileIdle
        payload: jsonEncode({
          'type': 'alarm',
          'medicineId': medicineId,
          'recordId': recordId,
          'alarmType': 'initial',
        }),
      );
      _logger.info('Alarm scheduled: $alarmId at $finalScheduledTime');
    } catch (e) {
      _logger.severe('Error scheduling alarm: $e');
    }

  }

  Future<void> scheduleRepeatAlarm(
    String medicineId,
    String recordId,
    String title,
    String body,
    DateTime scheduledTime, {
    String? soundUri,
  }) async {
    final alarmId = _generateAlarmId(medicineId, recordId, 'repeat');
    
    // Cancel existing repeat alarm first to prevent duplicates
    await _flutterLocalNotificationsPlugin.cancel(alarmId);
    
    final nextTime = scheduledTime.add(const Duration(minutes: 5));

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      alarmId,
      title,
      'Repeat: $body',
      tz.TZDateTime.from(nextTime, tz.local),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'medicine_alarm_channel_v3',
          'Medicine Alarms',
          channelDescription: 'Critical medicine reminders',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          fullScreenIntent: true,
          visibility: NotificationVisibility.public,
          ongoing: true,
          autoCancel: false,
          vibrationPattern: kIsWeb ? null : Int64List.fromList([0, 1200, 500, 1200]),
          sound: soundUri != null
              ? UriAndroidNotificationSound(soundUri)
              : const RawResourceAndroidNotificationSound('alarm_sound'),
          playSound: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      ),

      androidScheduleMode: AndroidScheduleMode.alarmClock,
      payload: jsonEncode({
        'type': 'alarm',
        'medicineId': medicineId,
        'recordId': recordId,
        'alarmType': 'repeat',
      }),
    );
  }

  Future<void> schedulePreReminder(
    String medicineId,
    String recordId,
    String title,
    String body,
    DateTime scheduledTime,
  ) async {
    final alarmId = _generateAlarmId(medicineId, recordId, 'pre_reminder');
    
    // Cancel existing pre-reminder first to prevent duplicates
    await _flutterLocalNotificationsPlugin.cancel(alarmId);

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      alarmId,
      title,
      body,
      tz.TZDateTime.from(scheduledTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'medicine_channel',
          'Medicine Reminders',
          channelDescription: 'Reminders to take medicine',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: jsonEncode({
        'type': 'pre_reminder',
        'medicineId': medicineId,
        'recordId': recordId,
      }),
    );
  }

  int generateAlarmId(String medicineId, String recordId, String alarmType) {
    // Create a unique ID based on medicine, record, and alarm type
    // Ensure positive value within 32-bit integer range
    final baseId = medicineId.hashCode + recordId.hashCode;
    int typeMultiplier = 0;
    if (alarmType == 'repeat') {
      typeMultiplier = 1000000;
    } else if (alarmType == 'pre_reminder') {
      typeMultiplier = 2000000;
    }
    return ((baseId.abs() + typeMultiplier) % 2147483647);
  }

  int _generateAlarmId(String medicineId, String recordId, String alarmType) {
    return generateAlarmId(medicineId, recordId, alarmType);
  }

  DateTime _getNextScheduledDate(DateTime time, int dayOfWeek, DateTime now) {
    final currentDay = now.weekday;
    final daysUntilNext = (dayOfWeek - currentDay + 7) % 7;
    final nextDate = now.add(Duration(days: daysUntilNext));
    return DateTime(
      nextDate.year,
      nextDate.month,
      nextDate.day,
      time.hour,
      time.minute,
    );
  }

  Future<void> cancelAllNotifications() async {
    try {
      await _flutterLocalNotificationsPlugin.cancelAll();
    } catch (e) {
      _logger.warning('Error canceling all notifications: $e');
    }
  }

  Future<void> cancelNotification(String id) async {
    try {
      await _flutterLocalNotificationsPlugin.cancel(int.parse(id));
    } catch (e) {
      _logger.warning('Error canceling notification $id: $e');
    }
  }


  Future<void> snoozeNotification(String id, int minutes) async {
    // Cancel the current notification
    await cancelNotification(id);

    // Schedule a new notification after the snooze period
    final snoozeTime = DateTime.now().add(Duration(minutes: minutes));
    await _flutterLocalNotificationsPlugin.zonedSchedule(
      int.parse('${id}_snooze'),
      'Snoozed Reminder',
      'Time to take your medicine',
      tz.TZDateTime.from(snoozeTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'medicine_channel',
          'Medicine Reminders',
          channelDescription: 'Reminders to take medicine',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  static Future<void> rescheduleAll() async {
    final notificationService = NotificationService();
    try {
      await notificationService._flutterLocalNotificationsPlugin.cancelAll();
      
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final firestoreService = FirestoreService();
        final records = await firestoreService.getFutureUntakenRecords(user.uid);
        
        final medicines = await firestoreService.getMedicines(user.uid);
        final medicineMap = {for (var m in medicines) m.id: m};

        for (final record in records) {
           final medicine = medicineMap[record.medicineId];
           if (medicine != null) {
              await notificationService.scheduleAlarm(
                record.medicineId,
                record.id!,
                medicine.name,
                'Time to take ${medicine.name} (${medicine.dosage})',
                record.scheduledTime,
                soundUri: null, 
              );
           }
        }
      }
    } catch (e) {
      notificationService._logger.severe('Error rescheduling notifications: $e');
    }
  }
  
  static Future<void> scheduleTestAlarm() async {
    final notificationService = NotificationService();
    final now = DateTime.now();
    final scheduledTime = now.add(const Duration(seconds: 30));

    await notificationService._flutterLocalNotificationsPlugin.zonedSchedule(
      999999,
      "Test Alarm",
      "If you see this full screen, alarms work",
      tz.TZDateTime.from(scheduledTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'medicine_alarm_channel_v3',
          'Medicine Alarms',
          channelDescription: 'Critical medicine reminders',
          importance: Importance.max,
          priority: Priority.max,
          fullScreenIntent: true,
          visibility: NotificationVisibility.public,
          category: AndroidNotificationCategory.alarm,
          sound: RawResourceAndroidNotificationSound('alarm_sound'),
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      payload: jsonEncode({'type':'test'}),
    );
  }
}
