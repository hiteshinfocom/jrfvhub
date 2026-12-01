import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../core/api_endpoints.dart';
import '../models/notification_model.dart';

class NotificationApi {
  NotificationApi._();

  static final ApiClient _api = ApiClient();

  //==========================================================
  // SAVE / UPDATE FIREBASE TOKEN
  // POST /firebase-token
  //==========================================================

  static Future<bool> saveFirebaseToken(String token) async {
  if (token.trim().isEmpty) return false;

  try {
    final response = await _api.post(
      ApiEndpoints.saveFirebaseToken,
      data: {
        'firebase_token': token.trim(),
      },
    );

    final data = response.data;

    debugPrint('SAVE FCM TOKEN RESPONSE: $data');

    return data is Map && data['success'] == true;
  } catch (e) {
    debugPrint('SAVE FCM TOKEN API ERROR: $e');
    return false;
  }
}

  //==========================================================
  // GET NOTIFICATIONS
  //==========================================================

  static Future<List<NotificationModel>> getNotifications() async {
    try {
      final response = await _api.get(ApiEndpoints.notifications);
      final data = response.data;

      if (data is! Map<String, dynamic> || data['success'] != true) {
        return [];
      }

      final List list = data['data'] is List ? data['data'] : [];

      return list
          .map((e) => NotificationModel.fromJson(
                Map<String, dynamic>.from(e),
              ))
          .toList();
    } catch (e) {
      print('GET NOTIFICATIONS ERROR: $e');
      return [];
    }
  }

  //==========================================================
  // UNREAD COUNT
  //==========================================================

  static Future<int> getUnreadCount() async {
    try {
      final response = await _api.get(ApiEndpoints.notificationCount);
      final data = response.data;

      if (data is! Map<String, dynamic> || data['success'] != true) {
        return 0;
      }

      final notificationData = data['data'];

      if (notificationData is Map) {
        return int.tryParse(
              notificationData['unread']?.toString() ?? '0',
            ) ??
            0;
      }

      return 0;
    } catch (e) {
      print('GET NOTIFICATION COUNT ERROR: $e');
      return 0;
    }
  }

  //==========================================================
  // MARK AS READ
  //==========================================================

  static Future<bool> markAsRead(int notificationId) async {
    try {
      final response = await _api.post(
        ApiEndpoints.notificationRead,
        data: {'notification_id': notificationId},
      );

      final data = response.data;
      return data is Map<String, dynamic> && data['success'] == true;
    } catch (e) {
      print('MARK NOTIFICATION READ ERROR: $e');
      return false;
    }
  }
}
