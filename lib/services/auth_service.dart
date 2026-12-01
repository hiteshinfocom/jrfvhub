import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api_client.dart';
import '../../core/api_endpoints.dart';

class AuthService {
  AuthService._();

  static final ApiClient _api = ApiClient();

  // ==========================================================
  // LOCATION
  // ==========================================================

  static Future<Map<String, dynamic>> getLocationData() async {
    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        return {};
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission =
            await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return {};
      }

      final position =
          await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final placemarks =
          await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      final place = placemarks.isNotEmpty
          ? placemarks.first
          : null;

      return {
        'latitude': position.latitude.toString(),
        'longitude': position.longitude.toString(),
        'city': place?.locality ?? '',
        'state': place?.administrativeArea ?? '',
        'country': place?.country ?? '',
      };
    } catch (e) {
      debugPrint('LOCATION ERROR: $e');
      return {};
    }
  }

  // ==========================================================
  // LOGIN
  // ==========================================================

  static Future<dynamic> login({
    required String vendorCode,
    required String password,
  }) async {
    try {
      String firebaseToken = '';

      try {
        firebaseToken =
            await FirebaseMessaging.instance.getToken() ?? '';
      } catch (e) {
        debugPrint('FCM TOKEN ERROR: $e');
      }

      final deviceInfo = DeviceInfoPlugin();

      String deviceType = '';
      String deviceName = '';
      String androidVersion = '';
      String appVersion = '';

      try {
        if (Platform.isAndroid) {
          final androidInfo =
              await deviceInfo.androidInfo;

          deviceType = 'Android';

          deviceName =
              '${androidInfo.brand} ${androidInfo.model}';

          androidVersion =
              androidInfo.version.release;
        }

        final packageInfo =
            await PackageInfo.fromPlatform();

        appVersion = packageInfo.version;
      } catch (e) {
        debugPrint('DEVICE INFO ERROR: $e');
      }

      final locationData =
          await getLocationData();

      final response = await _api.post(
        ApiEndpoints.login,
        data: {
          'partycode': vendorCode.trim(),
          'password': password.trim(),
          'firebase_token': firebaseToken,
          'device_type': deviceType,
          'device_name': deviceName,
          'app_version': appVersion,
          'android_version': androidVersion,
          'latitude':
              locationData['latitude'] ?? '',
          'longitude':
              locationData['longitude'] ?? '',
          'city':
              locationData['city'] ?? '',
          'state':
              locationData['state'] ?? '',
          'country':
              locationData['country'] ?? '',
        },
      );

      final result = response.data;

      debugPrint('================ LOGIN RESULT ================');
      debugPrint(result.toString());
      debugPrint('==============================================');

      if (result is Map<String, dynamic>) {
        if (result['success'] == true &&
            result['data'] != null) {
          await _saveLoginData(
            result['data'],
          );
        }

        return result;
      }

      return {
        'success': false,
        'message': 'Invalid server response',
      };
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');

      return {
        'success': false,
        'message': e.toString(),
      };
    }
  }

  // ==========================================================
  // SAVE LOGIN DATA
  // ==========================================================

  static Future<void> _saveLoginData(
  Map<String, dynamic> data,
) async {
  final prefs =
      await SharedPreferences.getInstance();

  // New API response:
  // data contains partycode, partyid, username, etc. directly.

  await prefs.setBool(
    'logged_in',
    true,
  );

  await prefs.setString(
    'token',
    data['token']?.toString() ?? '',
  );

  await prefs.setInt(
    'login_history_id',
    _toInt(data['login_history_id']),
  );

  await prefs.setInt(
    'vendorid',
    _toInt(data['vendorid']),
  );

  await prefs.setInt(
    'partyid',
    _toInt(data['partyid']),
  );

  await prefs.setString(
    'partycode',
    data['partycode']?.toString() ?? '',
  );

  await prefs.setString(
    'company_name',
    data['company_name']?.toString() ?? '',
  );

  await prefs.setString(
    'username',
    data['username']?.toString() ?? '',
  );

  await prefs.setString(
    'mobileno',
    data['mobileno']?.toString() ?? '',
  );

  await prefs.setString(
    'contact_person',
    data['contact_person']?.toString() ?? '',
  );

  await prefs.setString(
    'email',
    data['email']?.toString() ?? '',
  );

  await prefs.setString(
    'gst_no',
    data['gst_no']?.toString() ?? '',
  );

  await prefs.setString(
    'address',
    data['address']?.toString() ?? '',
  );

  await prefs.setString(
    'pan_no',
    data['pan_no']?.toString() ?? '',
  );

  await prefs.setString(
    'last_login',
    data['last_login']?.toString() ?? '',
  );
}

  // ==========================================================
  // INT HELPER
  // ==========================================================

  static int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  // ==========================================================
  // CHECK LOGIN
  // ==========================================================

  static Future<bool> isLoggedIn() async {
    final prefs =
        await SharedPreferences.getInstance();

    return prefs.getBool('logged_in') ?? false;
  }

  // ==========================================================
  // LOGOUT
  // ==========================================================

  static Future<void> logout() async {
    final prefs =
        await SharedPreferences.getInstance();

    final loginHistoryId =
        prefs.getInt('login_history_id') ?? 0;

    try {
      await _api.post(
        ApiEndpoints.logout,
        data: {
          'login_history_id':
              loginHistoryId,
        },
      );
    } catch (_) {
      // Logout should continue locally
      // even if server is unavailable.
    }

    await prefs.clear();
  }

  // ==========================================================
  // GET VENDOR
  // ==========================================================

  static Future<Map<String, dynamic>>
      getVendor() async {
    final prefs =
        await SharedPreferences.getInstance();

    return {
      'partycode':
          prefs.getString('partycode') ?? '',
      'usertype':
          prefs.getString('usertype') ?? 'Vendor',
    };
  }

  // ==========================================================
  // GET USER
  // ==========================================================

  static Future<Map<String, dynamic>>
      getUser() async {
    final prefs =
        await SharedPreferences.getInstance();

    return {
      'vendorid':
          prefs.getInt('vendorid') ?? 0,

      'partyid':
          prefs.getInt('partyid') ?? 0,

      'partycode':
          prefs.getString('partycode') ?? '',

      'company_name':
          prefs.getString('company_name') ?? '',

      'contact_person':
          prefs.getString('contact_person') ?? '',

      'address':
          prefs.getString('address') ?? '',

      'gst_no':
          prefs.getString('gst_no') ?? '',

      'pan_no':
          prefs.getString('pan_no') ?? '',

      'username':
          prefs.getString('username') ?? '',

      'mobileno':
          prefs.getString('mobileno') ?? '',

      'email':
          prefs.getString('email') ?? '',

      'last_login':
          prefs.getString('last_login') ?? '',

      'token':
          prefs.getString('token') ?? '',

      'login_history_id':
          prefs.getInt('login_history_id') ?? 0,
    };
  }

  // ==========================================================
  // CHANGE PASSWORD
  // ==========================================================

  static Future<Map<String, dynamic>>
      changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final user = await getUser();

      final response = await _api.post(
        ApiEndpoints.changePassword,
        data: {
          'partycode':
              user['partycode'] ?? '',
          'old_password':
              oldPassword,
          'new_password':
              newPassword,
        },
      );

      if (response.data is Map<String, dynamic>) {
        return response.data;
      }

      return {
        'success': false,
        'message': 'Invalid server response',
      };
    } catch (e) {
      return {
        'success': false,
        'message': e.toString(),
      };
    }
  }

  // ==========================================================
  // GET TOKEN
  // ==========================================================

  static Future<String> getToken() async {
    final prefs =
        await SharedPreferences.getInstance();

    return prefs.getString('token') ?? '';
  }

  // ==========================================================
  // GET USERNAME
  // ==========================================================

  static Future<String> getUsername() async {
    final prefs =
        await SharedPreferences.getInstance();

    return prefs.getString('username') ?? '';
  }

  // ==========================================================
  // GET VENDOR ID
  // ==========================================================

  static Future<int> getVendorId() async {
    final prefs =
        await SharedPreferences.getInstance();

    return prefs.getInt('vendorid') ?? 0;
  }
}