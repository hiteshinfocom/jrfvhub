import 'package:dio/dio.dart';
import 'package:jrfvhub/core/api_client.dart';

class ApiService {
  ApiService._();

  static final ApiClient _client = ApiClient();

  // ==========================================================
  // GET
  // ==========================================================

  static Future<dynamic> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await _client.get(
      endpoint,
      queryParameters: queryParameters,
    );

    return response.data;
  }

  // ==========================================================
  // POST
  // ==========================================================

  static Future<dynamic> post(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    final response = await _client.post(
      endpoint,
      data: data,
    );

    return response.data;
  }

  // ==========================================================
  // PUT
  // ==========================================================

  static Future<dynamic> put(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    final response = await _client.put(
      endpoint,
      data: data,
    );

    return response.data;
  }

  // ==========================================================
  // DELETE
  // ==========================================================

  static Future<dynamic> delete(
    String endpoint, {
    dynamic data,
  }) async {
    final response = await _client.delete(
      endpoint,
      data: data,
    );

    return response.data;
  }

  // ==========================================================
  // DOWNLOAD
  // ==========================================================

  static Future<dynamic> download(
    String url,
    String savePath, {
    ProgressCallback? onReceiveProgress,
  }) async {
    final response = await _client.download(
      url,
      savePath,
      onReceiveProgress: onReceiveProgress,
    );

    return response.data;
  }
}