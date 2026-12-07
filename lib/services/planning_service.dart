import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/api_endpoints.dart';
import '../models/planning_model.dart';

class PlanningService {
  PlanningService._();

  static final ApiClient _api = ApiClient();

  // ==========================================================
  // COMMON HELPERS
  // ==========================================================

  static String _normalizeType(String type) {
    return type.trim().toLowerCase() == 'delay'
        ? 'delay'
        : 'regular';
  }

  static Map<String, dynamic> _buildQueryParameters({
    String search = '',
    String status = 'All',
    String month = '',
    String week = '',
    String priority = '',
    String type = 'regular',
  }) {
    final query = <String, dynamic>{
      'type': _normalizeType(type),
    };

    if (search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }

    if (status.trim().isNotEmpty &&
        status.trim().toLowerCase() != 'all') {
      query['status'] = status.trim();
    }

    if (month.trim().isNotEmpty) {
      query['month'] = month.trim();
    }

    if (week.trim().isNotEmpty) {
      query['week'] = week.trim();
    }

    if (priority.trim().isNotEmpty &&
        priority.trim().toLowerCase() != 'all') {
      query['priority'] = priority.trim();
    }

    return query;
  }

  static bool _isSuccess(dynamic value) {
    return value == true ||
        value == 1 ||
        value?.toString().toLowerCase() == 'true' ||
        value?.toString() == '1';
  }

  static String _getErrorMessage(dynamic error) {
    try {
      dynamic responseData;

      try {
        responseData = error.response?.data;
      } catch (_) {}

      if (responseData is Map) {
        final message = responseData['message'] ??
            responseData['error'];

        if (message != null &&
            message.toString().trim().isNotEmpty) {
          return message.toString().trim();
        }
      }

      String errorType = '';
      String errorMessage = '';

      try {
        errorType = error.type.toString();
      } catch (_) {}

      try {
        errorMessage = error.message?.toString() ?? '';
      } catch (_) {}

      if (errorType.contains('connectionTimeout')) {
        return 'Connection timeout. Please try again.';
      }

      if (errorType.contains('sendTimeout')) {
        return 'Request timeout. Please try again.';
      }

      if (errorType.contains('receiveTimeout')) {
        return 'Server response timeout. Please try again.';
      }

      if (errorType.contains('connectionError')) {
        return 'Unable to connect to server. Check your internet connection.';
      }

      if (error is SocketException) {
        return 'Network connection unavailable.';
      }

      if (errorMessage.isNotEmpty) {
        return errorMessage;
      }

      final result = error.toString();

      return result.startsWith('Exception: ')
          ? result.substring('Exception: '.length)
          : result;
    } catch (_) {
      return error.toString();
    }
  }

  static Map<String, dynamic> _parseApiResponse(dynamic responseData) {
    if (responseData is! Map) {
      throw Exception('Invalid server response.');
    }

    return Map<String, dynamic>.from(responseData);
  }

  // ==========================================================
  // GET PLANNING
  // ==========================================================

  static Future<List<PlanningModel>> getPlanning({
    String search = '',
    String status = 'All',
    String month = '',
    String week = '',
    String priority = '',
    String type = 'regular',
  }) async {
    try {
      final queryParameters = _buildQueryParameters(
        search: search,
        status: status,
        month: month,
        week: week,
        priority: priority,
        type: type,
      );

      final response = await _api.get(
        ApiEndpoints.planning,
        queryParameters: queryParameters,
      );

      final data = _parseApiResponse(response.data);

      if (!_isSuccess(data['success'])) {
        throw Exception(
          data['message']?.toString() ??
              'Unable to load planning.',
        );
      }

      final result = data['data'];

      if (result == null) return [];

      if (result is! List) {
        throw Exception('Invalid planning data format.');
      }

      return result.map((item) {
        if (item is! Map) {
          throw Exception('Invalid planning record.');
        }

        return PlanningModel.fromJson(
          Map<String, dynamic>.from(item),
        );
      }).toList();
    } catch (e, stackTrace) {
      debugPrint('GET PLANNING ERROR: ${_getErrorMessage(e)}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ==========================================================
  // ACCEPT PLANNING
  // ==========================================================

  static Future<Map<String, dynamic>> acceptPlanning({
    required int planningId,
    required String completionDate,
    required String reason,
    required bool isExtended,
  }) async {
    try {
      if (planningId <= 0) {
        throw Exception('Invalid planning ID.');
      }

      if (completionDate.trim().isEmpty) {
        throw Exception('Please select completion date.');
      }

      final response = await _api.post(
        ApiEndpoints.planningAccept,
        data: {
          'id': planningId,
          'completion_date': completionDate.trim(),
          'reason': reason.trim(),
        },
      );

      return _parseApiResponse(response.data);
    } catch (e) {
      debugPrint('ACCEPT PLANNING ERROR: ${_getErrorMessage(e)}');

      return {
        'success': false,
        'message': _getErrorMessage(e),
      };
    }
  }

  // ==========================================================
  // REJECT PLANNING
  // ==========================================================

  static Future<Map<String, dynamic>> rejectPlanning({
    required int planningId,
  }) async {
    try {
      if (planningId <= 0) {
        throw Exception('Invalid planning ID.');
      }

      final response = await _api.post(
        ApiEndpoints.planningReject,
        data: {
          'id': planningId,
        },
      );

      return _parseApiResponse(response.data);
    } catch (e) {
      debugPrint('REJECT PLANNING ERROR: ${_getErrorMessage(e)}');

      return {
        'success': false,
        'message': _getErrorMessage(e),
      };
    }
  }

  // ==========================================================
  // DOWNLOAD PLANNING EXCEL
  // ==========================================================

  static Future<String> downloadExcel({
    String type = 'regular',
    String search = '',
    String status = 'All',
    String month = '',
    String week = '',
    String priority = '',
  }) async {
    String? tempFile;

    try {
      final normalizedType = _normalizeType(type);

      // Delay Excel requires a specific priority.
      if (normalizedType == 'delay' &&
          (priority.trim().isEmpty ||
              priority.trim().toLowerCase() == 'all')) {
        throw Exception(
          'Please select a delay priority before downloading Excel.',
        );
      }

      final tempDir = await getTemporaryDirectory();

      final now = DateFormat('yyyyMMdd_HHmmss')
          .format(DateTime.now());

      final safePriority = priority
          .trim()
          .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

      final prefix = normalizedType == 'delay'
          ? 'Delay_Planning_$safePriority'
          : 'Planning';

      final fileName = '${prefix}_$now.xlsx';

      tempFile = '${tempDir.path}/$fileName';

      final queryParameters = _buildQueryParameters(
        type: normalizedType,
        search: search,
        status: status,
        month: month,
        week: week,
        priority: priority,
      );

      await _api.download(
        ApiEndpoints.planningExcel,
        tempFile,
        queryParameters: queryParameters,
      );

      final file = File(tempFile);

      if (!await file.exists() || await file.length() == 0) {
        throw Exception('Excel file is empty or unavailable.');
      }

      final savedPath = await FlutterFileDialog.saveFile(
        params: SaveFileDialogParams(
          sourceFilePath: tempFile,
          fileName: fileName,
        ),
      );

      if (savedPath == null || savedPath.trim().isEmpty) {
        throw Exception('Download cancelled.');
      }

      await OpenFilex.open(savedPath);

      return savedPath;
    } catch (e) {
      debugPrint('EXCEL DOWNLOAD ERROR: ${_getErrorMessage(e)}');

      throw Exception(_getErrorMessage(e));
    } finally {
      if (tempFile != null) {
        try {
          final file = File(tempFile);

          if (await file.exists()) {
            await file.delete();
          }
        } catch (e) {
          debugPrint('TEMP FILE CLEANUP ERROR: $e');
        }
      }
    }
  }

  // ==========================================================
  // OPEN DRAWING PDF
  // ==========================================================

  static Future<void> openDrawingPdf({
    required String pdfUrl,
    required String drawingNo,
  }) async {
    if (pdfUrl.trim().isEmpty) {
      Get.snackbar('Error', 'PDF not available');
      return;
    }

    final safeDrawingNo = drawingNo.trim().replaceAll(
      RegExp(r'[\\/:*?"<>|]'),
      '_',
    );

    Get.dialog(
      const Center(
        child: CircularProgressIndicator(),
      ),
      barrierDismissible: false,
    );

    try {
      final tempDir = await getTemporaryDirectory();

      final fileName = safeDrawingNo.isEmpty
          ? 'drawing_${DateTime.now().millisecondsSinceEpoch}'
          : safeDrawingNo;

      final filePath = '${tempDir.path}/$fileName.pdf';

      await _api.download(
        pdfUrl.trim(),
        filePath,
      );

      final file = File(filePath);

      if (!await file.exists() || await file.length() == 0) {
        throw Exception('PDF download failed.');
      }

      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      final result = await OpenFilex.open(filePath);

      if (result.type != ResultType.done) {
        Get.snackbar('Error', result.message);
      }
    } catch (e) {
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      Get.snackbar(
        'Download Failed',
        _getErrorMessage(e),
      );
    }
  }
}
