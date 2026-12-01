import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException({
    required this.message,
    this.statusCode,
  });

  // ==========================================================
  // CREATE EXCEPTION FROM DIO ERROR
  // ==========================================================

  factory ApiException.fromDioException(
    DioException error,
  ) {
    String message;

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        message = 'Connection timeout';
        break;

      case DioExceptionType.sendTimeout:
        message = 'Request timeout';
        break;

      case DioExceptionType.receiveTimeout:
        message = 'Server response timeout';
        break;

      case DioExceptionType.transformTimeout:
        message = 'Response processing timeout';
        break;

      case DioExceptionType.connectionError:
        // Chrome / Web ma CORS, SSL, DNS, server connection
        // issues pan aa type ma avi shake chhe.
        if (error.response != null) {
          message = _getServerMessage(error);
        } else {
          message = 'Unable to connect to server';
        }
        break;

      case DioExceptionType.badCertificate:
        message = 'SSL certificate error';
        break;

      case DioExceptionType.cancel:
        message = 'Request cancelled';
        break;

      case DioExceptionType.badResponse:
        message = _getServerMessage(error);
        break;

      case DioExceptionType.unknown:
        message = _getUnknownMessage(error);
        break;
    }

    return ApiException(
      message: message,
      statusCode: error.response?.statusCode,
    );
  }

  // ==========================================================
  // UNKNOWN ERROR
  // ==========================================================

  static String _getUnknownMessage(
    DioException error,
  ) {
    final errorMessage = error.message?.toLowerCase() ?? '';

    if (errorMessage.contains('cors')) {
      return 'CORS error. Please check server configuration.';
    }

    if (errorMessage.contains('certificate') ||
        errorMessage.contains('ssl')) {
      return 'SSL certificate error';
    }

    if (errorMessage.contains('network')) {
      return 'Network error';
    }

    return error.message ?? 'Unable to connect to server';
  }

  // ==========================================================
  // SERVER ERROR MESSAGE
  // ==========================================================

  static String _getServerMessage(
    DioException error,
  ) {
    final response = error.response;

    if (response?.data is Map) {
      final data = response!.data as Map;

      if (data['message'] != null) {
        return data['message'].toString();
      }

      if (data['error'] != null) {
        return data['error'].toString();
      }
    }

    switch (response?.statusCode) {
      case 400:
        return 'Bad request';

      case 401:
        return 'Unauthorized';

      case 403:
        return 'Access denied';

      case 404:
        return 'API not found';

      case 405:
        return 'Method not allowed';

      case 422:
        return 'Validation error';

      case 429:
        return 'Too many requests';

      case 500:
        return 'Server error';

      case 502:
        return 'Bad gateway';

      case 503:
        return 'Service unavailable';

      default:
        return 'Unable to connect to server';
    }
  }

  // ==========================================================
  // TO STRING
  // ==========================================================

  @override
  String toString() {
    return message;
  }
}