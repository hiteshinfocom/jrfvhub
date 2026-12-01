import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import 'auth_service.dart';
import 'notification_api.dart';

import '../screens/planning/planning_screen.dart';
import '../screens/jobwork/job_work_screen.dart';
import '../screens/dispatch/dispatch_screen.dart';
import '../screens/ready_items/ready_stock_screen.dart';
import '../screens/chat/chat_screen.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  StreamSubscription<String>? _tokenSubscription;

  static const String _channelId = 'vendor_notification_channel';
  static const String _channelName = 'Vendor Notifications';

  //----------------------------------------------------------
  // INITIALIZE
  //----------------------------------------------------------

  Future<void> initialize() async {
    if (_initialized) return;

    await _requestPermission();
    await _initializeLocalNotification();
    await _setupForeground();
    await _setupTapEvents();

    // This may fail if initialize() is called before login.
    // Call syncToken() again after successful login.
    await syncToken();

    _tokenSubscription ??= _messaging.onTokenRefresh.listen((token) async {
      await _saveToken(token);
    });

    _initialized = true;
  }

  //----------------------------------------------------------
  // PERMISSION
  //----------------------------------------------------------

  Future<void> _requestPermission() async {
  final settings = await _messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
    provisional: false,
  );

  debugPrint(
    'FCM Permission Status: ${settings.authorizationStatus}',
  );

  final android = _local.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();

  final granted = await android?.requestNotificationsPermission();

  debugPrint('Android Notification Permission: $granted');
}

  //----------------------------------------------------------
  // LOCAL NOTIFICATION
  //----------------------------------------------------------

  Future<void> _initializeLocalNotification() async {
    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: 'Vendor Portal and Chat Notifications',
      importance: Importance.max,
    );

    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');

    const darwin = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: android,
      iOS: darwin,
    );

    await _local.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null || payload.isEmpty) return;

        try {
          final decoded = jsonDecode(payload);
          if (decoded is Map) {
            unawaited(_navigate(Map<String, dynamic>.from(decoded)));
          }
        } catch (e) {
          debugPrint('Notification payload error: $e');
        }
      },
    );
  }

  //----------------------------------------------------------
  // FOREGROUND
  //----------------------------------------------------------

  Future<void> _setupForeground() async {
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    debugPrint('========== FCM RECEIVED ==========');
    debugPrint('Message ID: ${message.messageId}');
    debugPrint('Title: ${message.notification?.title}');
    debugPrint('Body: ${message.notification?.body}');
    debugPrint('Data: ${message.data}');

    try {
      await _showLocalNotification(message);
      debugPrint('LOCAL NOTIFICATION DISPLAY REQUEST SENT');
    } catch (e, s) {
      debugPrint('LOCAL NOTIFICATION ERROR: $e');
      debugPrintStack(stackTrace: s);
    }
  });
}

  //----------------------------------------------------------
  // TAP EVENTS
  //----------------------------------------------------------

  Future<void> _setupTapEvents() async {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      unawaited(_navigate(message.data));
    });

    final initial = await _messaging.getInitialMessage();
    if (initial != null) {
      // Let the app's first frame/navigation stack initialize.
      await Future<void>.delayed(const Duration(milliseconds: 350));
      await _navigate(initial.data);
    }
  }

  //----------------------------------------------------------
  // SHOW LOCAL (FOREGROUND ONLY)
  //----------------------------------------------------------

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final data = message.data;

    final title = message.notification?.title ??
        data['title']?.toString() ??
        'Jupiter Notification';

    final body = message.notification?.body ??
        data['body']?.toString() ??
        data['message']?.toString() ??
        'You have a new update';

    const android = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Vendor Portal and Chat Notifications',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const darwin = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: android,
      iOS: darwin,
    );

    final notificationId =
        (message.messageId?.hashCode ?? DateTime.now().microsecondsSinceEpoch)
            .abs() %
        2147483647;

    await _local.show(
      notificationId,
      title,
      body,
      details,
      payload: jsonEncode(data),
    );
  }

  //----------------------------------------------------------
  // GET / SAVE FIREBASE TOKEN
  //----------------------------------------------------------

  Future<String?> getToken() async {
    return _messaging.getToken();
  }

  /// Call after successful vendor login as well as during initialize().
  Future<void> syncToken() async {
  try {
    final token = await _messaging.getToken();

    debugPrint('========== FIREBASE TOKEN ==========');
    debugPrint('CURRENT FCM TOKEN: $token');

    if (token == null || token.isEmpty) {
      debugPrint('FCM TOKEN IS EMPTY');
      return;
    }

    await _saveToken(token);
  } catch (e, s) {
    debugPrint('FIREBASE TOKEN SYNC ERROR: $e');
    debugPrintStack(stackTrace: s);
  }
}

  Future<void> _saveToken(String token) async {
    try {
      await NotificationApi.saveFirebaseToken(token);
      debugPrint('Firebase token saved for vendor.');
    } catch (e) {
      // A token save attempted before login may fail. syncToken() is called
      // again after login, so do not block app startup.
      debugPrint('SAVE FIREBASE TOKEN ERROR: $e');
    }
  }

  /// Kept for compatibility with existing callers.
  void onRefresh(Function(String token) callback) {
    _messaging.onTokenRefresh.listen((token) async {
      await _saveToken(token);
      callback(token);
    });
  }

  //----------------------------------------------------------
  // NAVIGATION
  //----------------------------------------------------------

  Future<void> _navigate(Map<String, dynamic> data) async {
    final screen = data['screen']?.toString();

    switch (screen) {
      case 'planning':
        Get.to(() => const PlanningScreen());
        return;

      case 'jobwork':
        Get.to(() => const JobWorkScreen());
        return;

      case 'dispatch':
        Get.to(() => const DispatchScreen());
        return;

      case 'ready_stock':
        Get.to(() => const ReadyStockScreen());
        return;

      case 'chat':
        final roomId = int.tryParse(
          (data['room_id'] ?? '').toString(),
        );

        if (roomId == null || roomId < 1) {
          debugPrint('Chat notification has invalid room_id.');
          return;
        }

        var vendorId = int.tryParse(
              (data['vendor_id'] ?? '').toString(),
            ) ??
            0;

        if (vendorId < 1) {
          try {
            final user = await AuthService.getUser();
            vendorId = int.tryParse(
                  (user['vendorid'] ?? '').toString(),
                ) ??
                0;
          } catch (e) {
            debugPrint('Unable to load vendor for chat notification: $e');
          }
        }

        if (vendorId < 1) {
          debugPrint('Chat notification has no valid vendor_id.');
          return;
        }

        final title = (data['department'] ??
                data['title'] ??
                'Department Chat')
            .toString();

        Get.to(
          () => ChatScreen(
            title: title,
            roomId: roomId,
            vendorId: vendorId,
          ),
        );
        return;

      default:
        debugPrint('Unknown notification screen: $screen');
        return;
    }
  }

  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    _tokenSubscription = null;
    _initialized = false;
  }
}
