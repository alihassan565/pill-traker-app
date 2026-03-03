import 'dart:convert';
import 'package:http/http.dart' as http;
import 'secure_key_store.dart';

class OneSignalRestService {
  static const _appId = 'dee09aa1-25db-4a52-bd5d-b34e4ad7575d';
  static const _baseUrl = 'https://onesignal.com/api/v1';

  /// Send a push notification to a specific player (user)
  static Future<bool> sendNotificationToPlayer({
    required String playerId,
    required String title,
    required String message,
    Map<String, dynamic>? data,
  }) async {
    final restApiKey = await SecureKeyStore.getRestKey();
    if (restApiKey == null) {
      throw Exception('OneSignal REST API key not found. Call SecureKeyStore.saveRestKeyOnce() first.');
    }

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/notifications'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Basic $restApiKey',
        },
        body: jsonEncode({
          'app_id': _appId,
          'include_player_ids': [playerId],
          'headings': {'en': title},
          'contents': {'en': message},
          if (data != null) 'data': data,
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error sending OneSignal notification: $e');
      return false;
    }
  }

  /// Send a push notification to all users
  static Future<bool> sendNotificationToAll({
    required String title,
    required String message,
    Map<String, dynamic>? data,
  }) async {
    final restApiKey = await SecureKeyStore.getRestKey();
    if (restApiKey == null) {
      throw Exception('OneSignal REST API key not found. Call SecureKeyStore.saveRestKeyOnce() first.');
    }

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/notifications'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Basic $restApiKey',
        },
        body: jsonEncode({
          'app_id': _appId,
          'included_segments': ['All'],
          'headings': {'en': title},
          'contents': {'en': message},
          if (data != null) 'data': data,
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error sending OneSignal notification: $e');
      return false;
    }
  }
}
