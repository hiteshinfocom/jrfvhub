import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';
import 'config/routes.dart';
import 'config/app_theme.dart';
import 'services/notification_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    'Background notification received: ${message.messageId}',
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseReady = false;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Background handler registration for Android/iOS.
    // Web background messages require Firebase service worker.
    if (!kIsWeb) {
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );
    }

    firebaseReady = true;

    debugPrint('Firebase Initialized Successfully');
  } catch (e, s) {
    debugPrint('Firebase Startup Error: $e');
    debugPrintStack(stackTrace: s);
  }

  runApp(const VendorPortalApp());

  if (firebaseReady && !kIsWeb) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initializeNotifications());
    });
  }
}

Future<void> _initializeNotifications() async {
  try {
    await NotificationService.instance.initialize();

    debugPrint('Notification Service Initialized');
  } catch (e, s) {
    debugPrint('Notification Initialization Error: $e');
    debugPrintStack(stackTrace: s);
  }
}

class VendorPortalApp extends StatelessWidget {
  const VendorPortalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Jupiter Vendor Portal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: Routes.splash,
      getPages: AppRoutes.pages,
    );
  }
}