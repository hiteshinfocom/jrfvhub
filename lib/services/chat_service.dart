import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../core/api_endpoints.dart';

class ChatService {
  final ApiClient _api = ApiClient();

  // ----------------------------------------------------------
  // RESPONSE HELPER
  // ----------------------------------------------------------

  dynamic _payload(dynamic response) {
    if (response is Map) {
      return response['data'] ?? response;
    }
    return response;
  }

  List<dynamic> _getList(dynamic response, String key) {
    final payload = _payload(response);

    if (payload is List) return payload;

    if (payload is Map && payload[key] is List) {
      return List<dynamic>.from(payload[key]);
    }

    return [];
  }

  // ----------------------------------------------------------
  // DEPARTMENTS
  // ----------------------------------------------------------

  Future<List<dynamic>> getDepartments() async {
    final response = await _api.get(
      ApiEndpoints.chatDepartments,
    );

    return _getList(response.data, 'departments');
  }

  // ----------------------------------------------------------
  // CREATE / OPEN ROOM
  // ----------------------------------------------------------

  Future<int> createRoom({
    required String department,
  }) async {
    final response = await _api.post(
      ApiEndpoints.chatCreateRoom,
      data: {
        'department': department,
      },
    );

    debugPrint('CREATE ROOM: ${response.data}');

    final payload = _payload(response.data);

    if (payload is! Map) {
      throw Exception('Invalid room response');
    }

    final room = payload['room'] is Map
        ? payload['room']
        : payload;

    final id = room['id'] ?? room['room_id'];

    if (id == null) {
      throw Exception('Room ID missing: ${response.data}');
    }

    return int.parse(id.toString());
  }

  // ----------------------------------------------------------
  // VENDOR ROOMS
  // ----------------------------------------------------------

  Future<List<dynamic>> getRooms() async {
    final response = await _api.get(
      ApiEndpoints.chatRooms,
    );

    return _getList(response.data, 'rooms');
  }

  // ----------------------------------------------------------
  // GET MESSAGES
  // ----------------------------------------------------------

  Future<List<dynamic>> getMessages(
    int roomId, {
    int afterId = 0,
  }) async {
    String endpoint = ApiEndpoints.chatMessages(roomId);

    if (afterId > 0) {
      endpoint += '?after_id=$afterId';
    }

    final response = await _api.get(endpoint);

    return _getList(response.data, 'messages');
  }

  // ----------------------------------------------------------
  // SEND MESSAGE
  // ----------------------------------------------------------

  Future<void> sendMessage({
    required int roomId,
    required String message,
  }) async {
    await _api.post(
      ApiEndpoints.chatMessages(roomId),
      data: {
        'message': message,
        'message_type': 'text',
      },
    );
  }

  // ----------------------------------------------------------
  // MARK READ
  // ----------------------------------------------------------

  Future<void> markRead(int roomId) async {
    await _api.post(
      ApiEndpoints.chatRead(roomId),
    );
  }

  // ----------------------------------------------------------
  // UNREAD MESSAGE COUNT
  // ----------------------------------------------------------

  Future<int> getUnreadCount() async {
    try {
      final rooms = await getRooms();

      int totalUnread = 0;

      for (final room in rooms) {
        if (room is! Map) continue;

        final count = room['unread_count'] ??
            room['unread_vendor'] ??
            room['unread'] ??
            0;

        totalUnread +=
            int.tryParse(count.toString()) ?? 0;
      }

      return totalUnread;
    } catch (e) {
      debugPrint('CHAT UNREAD COUNT ERROR: $e');
      return 0;
    }
  }
}

