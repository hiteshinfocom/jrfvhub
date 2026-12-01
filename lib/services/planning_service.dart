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
  // GET PLANNING
  // ==========================================================

  static Future<List<PlanningModel>> getPlanning({
  String search = '',
  String status = 'All',
  String month = '',
  String week = '',
}) async {
  try {
    final queryParameters = <String, dynamic>{};

    if (search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }

    if (status.trim().isNotEmpty &&
        status.trim().toLowerCase() != 'all') {
      queryParameters['status'] = status.trim();
    }

    if (month.trim().isNotEmpty) {
      queryParameters['month'] = month.trim();
    }

    if (week.trim().isNotEmpty) {
      queryParameters['week'] = week.trim();
    }

    final response = await _api.get(
      ApiEndpoints.planning,
      queryParameters: queryParameters.isEmpty
          ? null
          : queryParameters,
    );

    final data = response.data;

    if (data is Map<String, dynamic>) {
      if (data['success'] != true) {
        debugPrint(
          'GET PLANNING FAILED: ${data['message']}',
        );
        return [];
      }

      final result = data['data'];

      if (result is List) {
        return result
            .map(
              (e) => PlanningModel.fromJson(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList();
      }
    }

    return [];
  } catch (e) {
    debugPrint(
      'GET PLANNING ERROR: $e',
    );

    return [];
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
      final response = await _api.post(
        ApiEndpoints.planningAccept,
        data: {
          'id': planningId,
          'completion_date': completionDate,
          'reason': reason,

          // Keep this because your existing Flutter flow
          // may still use this value.
          'is_extended': isExtended ? '1' : '0',
        },
      );

      if (response.data is Map<String, dynamic>) {
        return Map<String, dynamic>.from(
          response.data,
        );
      }

      return {
        'success': false,
        'message': 'Invalid server response',
      };
    } catch (e) {
      debugPrint(
        'ACCEPT PLANNING ERROR: $e',
      );

      return {
        'success': false,
        'message': e.toString(),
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
      final response = await _api.post(
        ApiEndpoints.planningReject,
        data: {
          'id': planningId,
        },
      );

      if (response.data is Map<String, dynamic>) {
        return Map<String, dynamic>.from(
          response.data,
        );
      }

      return {
        'success': false,
        'message': 'Invalid server response',
      };
    } catch (e) {
      debugPrint(
        'REJECT PLANNING ERROR: $e',
      );

      return {
        'success': false,
        'message': e.toString(),
      };
    }
  }

  // ==========================================================
  // DOWNLOAD PLANNING EXCEL
  // ==========================================================

  static Future<String> downloadExcel() async {
    final tempDir = await getTemporaryDirectory();

    final now = DateFormat(
      'yyyyMMdd_HHmmss',
    ).format(DateTime.now());

    final fileName =
        'Planning_$now.xlsx';

    final tempFile =
        '${tempDir.path}/$fileName';

    try {
      await _api.download(
        ApiEndpoints.planningExcel,
        tempFile,
      );

      final savedPath =
          await FlutterFileDialog.saveFile(
        params: SaveFileDialogParams(
          sourceFilePath: tempFile,
          fileName: fileName,
        ),
      );

      if (savedPath == null) {
        throw Exception(
          'Download cancelled.',
        );
      }

      await OpenFilex.open(savedPath);

      return savedPath;
    } catch (e) {
      throw Exception(
        'Excel download failed: $e',
      );
    }
  }

  // ==========================================================
  // OPEN DRAWING PDF
  // ==========================================================

  static Future<void> openDrawingPdf({
    required String pdfUrl,
    required String drawingNo,
  }) async {
    if (pdfUrl.isEmpty) {
      Get.snackbar(
        'Error',
        'PDF not available',
      );
      return;
    }

    Get.dialog(
      const Center(
        child: CircularProgressIndicator(),
      ),
      barrierDismissible: false,
    );

    try {
      final tempDir =
          await getTemporaryDirectory();

      final safeDrawingNo =
          drawingNo.replaceAll(
        RegExp(r'[\\/:*?"<>|]'),
        '_',
      );

      final filePath =
          '${tempDir.path}/$safeDrawingNo.pdf';

      await _api.download(
        pdfUrl,
        filePath,
      );

      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      final file = File(filePath);

      if (!await file.exists()) {
        throw Exception(
          'PDF download failed.',
        );
      }

      final result =
          await OpenFilex.open(filePath);

      if (result.type != ResultType.done) {
        Get.snackbar(
          'Error',
          result.message,
        );
      }
    } catch (e) {
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      Get.snackbar(
        'Download Failed',
        e.toString(),
      );
    }
  }
}