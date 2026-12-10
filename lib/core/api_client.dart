import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_exception.dart';
import 'api_endpoints.dart';
import '../config/server_config.dart';

class ApiClient {
  late final Dio _dio;

  // Prevent multiple refresh calls at the same time.
  static Future<bool>? _refreshFuture;

  static const String _retryKey = '_token_refresh_retry';

  ApiClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ServerConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        responseType: ResponseType.json,
      ),
    );

    _setupInterceptors();
  }

  // ==========================================================
  // INTERCEPTORS
  // ==========================================================

  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final prefs = await SharedPreferences.getInstance();

            final token = prefs.getString('token') ?? '';

            if (token.isNotEmpty &&
                !_isAuthEndpoint(options.path)) {
              options.headers['Authorization'] = 'Bearer $token';
            }

            debugPrint('API REQUEST: ${options.method} ${options.uri}');
          } catch (e) {
            debugPrint('TOKEN ERROR: $e');
          }

          handler.next(options);
        },

        onResponse: (response, handler) {
          debugPrint(
            'API RESPONSE: ${response.statusCode} '
            '${response.requestOptions.uri}',
          );

          handler.next(response);
        },

        onError: (error, handler) async {
          debugPrint(
            'API ERROR: ${error.response?.statusCode} '
            '${error.requestOptions.uri}',
          );

          final request = error.requestOptions;

          // Only refresh when access token has expired.
          if (error.response?.statusCode != 401 ||
              request.extra[_retryKey] == true ||
              _isAuthEndpoint(request.path)) {
            handler.next(error);
            return;
          }

          try {
            final refreshed = await _refreshAccessToken();

            if (!refreshed) {
              handler.next(error);
              return;
            }

            final prefs = await SharedPreferences.getInstance();
            final newToken = prefs.getString('token') ?? '';

            if (newToken.isEmpty) {
              handler.next(error);
              return;
            }

            // Mark request so it cannot refresh repeatedly.
            request.extra[_retryKey] = true;

            request.headers['Authorization'] = 'Bearer $newToken';

            // Recreate FormData for retry if needed.
            if (request.data is FormData) {
              request.data = (request.data as FormData).clone();
            }

            debugPrint('RETRYING API WITH NEW ACCESS TOKEN');

            final response = await _dio.fetch(request);

            handler.resolve(response);
          } on DioException catch (e) {
            handler.next(e);
          } catch (e) {
            debugPrint('API RETRY ERROR: $e');
            handler.next(error);
          }
        },
      ),
    );
  }

  // ==========================================================
  // AUTH ENDPOINT CHECK
  // ==========================================================

  bool _isAuthEndpoint(String path) {
    final normalized = path.split('?').first;

    return normalized == ApiEndpoints.login ||
        normalized == ApiEndpoints.refresh ||
        normalized == ApiEndpoints.logout;
  }

  // ==========================================================
  // REFRESH ACCESS TOKEN
  // ==========================================================

  Future<bool> _refreshAccessToken() async {
    // Share one refresh request across concurrent API failures.
    if (_refreshFuture != null) {
      return _refreshFuture!;
    }

    final future = _performTokenRefresh();
    _refreshFuture = future;

    try {
      return await future;
    } finally {
      if (identical(_refreshFuture, future)) {
        _refreshFuture = null;
      }
    }
  }

  Future<bool> _performTokenRefresh() async {
    final prefs = await SharedPreferences.getInstance();

    final refreshToken = prefs.getString('refresh_token') ?? '';

    if (refreshToken.isEmpty) {
      debugPrint('REFRESH TOKEN NOT FOUND');
      return false;
    }

    try {
      // Separate Dio instance prevents interceptor recursion.
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: ServerConfig.baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          responseType: ResponseType.json,
        ),
      );

      final response = await refreshDio.post(
        ApiEndpoints.refresh,
        data: {
          'refresh_token': refreshToken,
        },
      );

      final responseData = response.data;

      if (responseData is! Map ||
          responseData['success'] != true) {
        debugPrint('TOKEN REFRESH FAILED');
        return false;
      }

      final data = responseData['data'];

      if (data is! Map) {
        debugPrint('INVALID REFRESH RESPONSE');
        return false;
      }

      final newAccessToken = data['token']?.toString() ?? '';
      final newRefreshToken =
          data['refresh_token']?.toString() ?? '';

      if (newAccessToken.isEmpty || newRefreshToken.isEmpty) {
        debugPrint('NEW TOKENS MISSING');
        return false;
      }

      await prefs.setString('token', newAccessToken);
      await prefs.setString('refresh_token', newRefreshToken);

      debugPrint('ACCESS TOKEN REFRESH SUCCESSFUL');

      return true;
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;

      debugPrint('REFRESH API ERROR: $statusCode');

      // Clear session only when server confirms refresh token
      // is invalid or expired. Keep session on network/server errors.
      if (statusCode == 401 || statusCode == 422) {
        await prefs.clear();
        debugPrint('SESSION CLEARED: REFRESH TOKEN INVALID');
      }

      return false;
    } catch (e) {
      debugPrint('REFRESH ERROR: $e');
      return false;
    }
  }

  // ==========================================================
  // GET
  // ==========================================================

  Future<Response> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get(
        endpoint,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ==========================================================
  // POST
  // ==========================================================

  Future<Response> post(
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.post(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ==========================================================
  // PUT
  // ==========================================================

  Future<Response> put(
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.put(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ==========================================================
  // DELETE
  // ==========================================================

  Future<Response> delete(
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.delete(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ==========================================================
  // DOWNLOAD
  // ==========================================================

  Future<Response> download(
    String url,
    String savePath, {
    ProgressCallback? onReceiveProgress,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.download(
        url,
        savePath,
        queryParameters: queryParameters,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
