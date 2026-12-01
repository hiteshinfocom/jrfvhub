import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'api_exception.dart';
import '../config/server_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  late final Dio _dio;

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
          final prefs =
              await SharedPreferences.getInstance();

          final token = prefs.getString('token') ?? '';

          debugPrint('TOKEN EXISTS: ${token.isNotEmpty}');
          debugPrint('TOKEN LENGTH: ${token.length}');
          debugPrint('TOKEN: $token');

          if (token.isNotEmpty) {
            options.headers['Authorization'] =
                'Bearer $token';
          }
        } catch (e) {
          debugPrint('TOKEN ERROR: $e');
        }

        debugPrint('================ API REQUEST ================');
        debugPrint('URL: ${options.uri}');
        debugPrint('METHOD: ${options.method}');
        debugPrint('HEADERS: ${options.headers}');
        debugPrint('DATA: ${options.data}');
        debugPrint('==============================================');

        handler.next(options);
      },

      onResponse: (response, handler) {
        debugPrint('================ API RESPONSE ================');
        debugPrint('URL: ${response.requestOptions.uri}');
        debugPrint('STATUS: ${response.statusCode}');
        debugPrint('DATA: ${response.data}');
        debugPrint('==============================================');

        handler.next(response);
      },

      onError: (DioException error, handler) {
        debugPrint('================ API ERROR ===================');
        debugPrint('URL: ${error.requestOptions.uri}');
        debugPrint('TYPE: ${error.type}');
        debugPrint('MESSAGE: ${error.message}');
        debugPrint('STATUS: ${error.response?.statusCode}');
        debugPrint('DATA: ${error.response?.data}');
        debugPrint('==============================================');

        handler.next(error);
      },
    ),
  );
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