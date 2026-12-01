import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:jrfvhub/core/api_client.dart';
import 'package:jrfvhub/core/api_endpoints.dart';

class JobWorkService {
  JobWorkService._();

  static final ApiClient _api = ApiClient();

  // ==========================================================
  // GET JOB WORK LIST
  // ==========================================================

  static Future<List<dynamic>> getJobWorkList(
    String vendorCode,
  ) async {
    try {
      final code = vendorCode.trim();

      if (code.isEmpty) {
        debugPrint('JOBWORK ERROR: Vendor code is empty');
        return [];
      }

      final response = await _api.get(
        ApiEndpoints.jobWorkList(code),
      );

      debugPrint('JOBWORK LIST RESPONSE: ${response.data}');

      final responseData = response.data;

      if (responseData is Map) {
        if (responseData['success'] == true) {
          final data = responseData['data'];

          if (data is List) {
            return List<dynamic>.from(data);
          }
        }

        return [];
      }

      if (responseData is List) {
        return List<dynamic>.from(responseData);
      }

      return [];
    } catch (e) {
      debugPrint('JOBWORK LIST ERROR: $e');
      return [];
    }
  }

  // ==========================================================
  // GET JOB WORK DETAIL
  // ==========================================================

  static Future<Map<String, dynamic>> getJobWorkDetail(
    int issueId,
  ) async {
    try {
      if (issueId <= 0) {
        return {
          'success': false,
          'message': 'Invalid Issue ID',
          'data': [],
        };
      }

      final response = await _api.get(
        ApiEndpoints.jobWorkDetail(issueId),
      );

      debugPrint('JOBWORK DETAIL RESPONSE: ${response.data}');

      final responseData = response.data;

      if (responseData is Map) {
        return Map<String, dynamic>.from(responseData);
      }

      return {
        'success': false,
        'message': 'Invalid API response',
        'data': [],
      };
    } catch (e) {
      debugPrint('JOBWORK DETAIL ERROR: $e');

      return {
        'success': false,
        'message': e.toString(),
        'data': [],
      };
    }
  }

  // ==========================================================
  // APPROVE JOB WORK
  // ==========================================================

  static Future<Map<String, dynamic>> approveJobWork({
    required int issueId,
    required String returnDate,
    String remark = '',
  }) async {
    try {
      final response = await _api.post(
        ApiEndpoints.approveJobWork,
        data: {
          'issue_id': issueId,
          'return_date': returnDate,
          'remark': remark,
        },
      );

      debugPrint('APPROVE JOBWORK RESPONSE: ${response.data}');

      final responseData = response.data;

      if (responseData is Map) {
        return Map<String, dynamic>.from(responseData);
      }

      return {
        'success': false,
        'message': 'Invalid API response',
        'data': [],
      };
    } catch (e) {
      debugPrint('APPROVE JOBWORK ERROR: $e');

      return {
        'success': false,
        'message': e.toString(),
        'data': [],
      };
    }
  }

  // ==========================================================
  // START JOB WORK
  // ==========================================================

  static Future<Map<String, dynamic>> startJobWork({
  required int issueId,
}) async {
  try {
    if (issueId <= 0) {
      return {
        'success': false,
        'message': 'Invalid Issue ID',
      };
    }

    debugPrint('START JOBWORK ISSUE ID: $issueId');
    debugPrint('START JOBWORK URL: ${ApiEndpoints.startJobWork}');

    final response = await _api.post(
      ApiEndpoints.startJobWork,
      data: {
        'issue_id': issueId,
      },
    );

    debugPrint('START JOBWORK STATUS: ${response.statusCode}');
    debugPrint('START JOBWORK RESPONSE: ${response.data}');

    if (response.data is Map) {
      return Map<String, dynamic>.from(response.data);
    }

    return {
      'success': false,
      'message': 'Invalid API response',
    };
  } catch (e) {
    debugPrint('START JOBWORK ERROR: $e');

    return {
      'success': false,
      'message': e.toString(),
    };
  }
}

  // ==========================================================
// LEGACY COMPATIBILITY - UPDATE JOB WORK STATUS
// ==========================================================

static Future<Map<String, dynamic>> updateJobWorkStatus({
  required String action,
  required String issueId,
  String remark = '',
  String returnDate = '',
  String challanNo = '',
  String qty = '',
  String vehicleNo = '',
  String driverName = '',
}) async {
  try {
    final int id = int.tryParse(issueId) ?? 0;

    if (id <= 0) {
      return {
        'success': false,
        'message': 'Invalid Issue ID',
        'data': [],
      };
    }

    switch (action.toLowerCase()) {
      case 'approve':
        return await approveJobWork(
          issueId: id,
          returnDate: returnDate,
          remark: remark,
        );

      case 'start':
        return await startJobWork(
          issueId: id,
        );

      case 'complete':
        return await completeJobWork(
          issueId: id,
          finishQty: qty,
          challanNo: challanNo,
          remarks: remark,
        );

      case 'dispatch':
        return await dispatchJobWork(
          issueId: id,
          qty: qty,
          challanNo: challanNo,
          vehicleNo: vehicleNo,
          driverName: driverName,
        );

      default:
        return {
          'success': false,
          'message': 'Invalid Jobwork action: $action',
          'data': [],
        };
    }
  } catch (e) {
    debugPrint('UPDATE JOBWORK STATUS ERROR: $e');

    return {
      'success': false,
      'message': e.toString(),
      'data': [],
    };
  }
}

  // ==========================================================
  // COMPLETE JOB WORK
  // ==========================================================

  static Future<Map<String, dynamic>> completeJobWork({
  required int issueId,
  required String finishQty,
  required String challanNo,
  String remarks = '',
}) async {
  try {
    // ================= VALIDATION =================

    if (issueId <= 0) {
      return {
        'success': false,
        'message': 'Invalid Issue ID',
      };
    }

    final qty = double.tryParse(finishQty.trim());

    if (qty == null || qty <= 0) {
      return {
        'success': false,
        'message': 'Please enter valid Finish Quantity',
      };
    }

    // ================= REQUEST DATA =================

    final Map<String, dynamic> requestData = {
      'issue_id': issueId,
      'qty': finishQty.trim(),
      'challan_no': challanNo.trim(),
      'remark': remarks.trim(),
    };

    debugPrint('======================================');
    debugPrint('       COMPLETE JOB WORK API');
    debugPrint('======================================');
    debugPrint('API URL       : ${ApiEndpoints.completeJobWork}');
    debugPrint('ISSUE ID      : $issueId');
    debugPrint('FINISH QTY    : $finishQty');
    debugPrint('CHALLAN NO    : $challanNo');
    debugPrint('REMARK        : $remarks');
    debugPrint('REQUEST DATA  : $requestData');

    // ================= API CALL =================

    final response = await _api.post(
      ApiEndpoints.completeJobWork,
      data: requestData,
    );

    debugPrint('HTTP STATUS   : ${response.statusCode}');
    debugPrint('API RESPONSE  : ${response.data}');

    // ================= RESPONSE =================

    if (response.data is Map) {
      final result = Map<String, dynamic>.from(response.data);

      debugPrint('SUCCESS       : ${result['success']}');
      debugPrint('MESSAGE       : ${result['message']}');

      return result;
    }

    return {
      'success': false,
      'message': 'Invalid API response format',
    };

  } on DioException catch (e) {
    debugPrint('======================================');
    debugPrint('COMPLETE JOBWORK DIO ERROR');
    debugPrint('======================================');
    debugPrint('ERROR         : ${e.message}');
    debugPrint('STATUS CODE   : ${e.response?.statusCode}');
    debugPrint('SERVER DATA   : ${e.response?.data}');

    final serverData = e.response?.data;

    String errorMessage = 'Unable to Complete Job Work';

    if (serverData is Map) {
      errorMessage =
          serverData['message']?.toString() ??
          serverData['error']?.toString() ??
          errorMessage;
    } else if (serverData is String && serverData.isNotEmpty) {
      errorMessage = serverData;
    } else {
      errorMessage = e.message ?? errorMessage;
    }

    return {
      'success': false,
      'message': errorMessage,
      'status_code': e.response?.statusCode,
      'data': serverData,
    };

  } catch (e, stackTrace) {
    debugPrint('======================================');
    debugPrint('COMPLETE JOBWORK UNKNOWN ERROR');
    debugPrint('======================================');
    debugPrint('ERROR: $e');
    debugPrint('STACK TRACE: $stackTrace');

    return {
      'success': false,
      'message': e.toString(),
    };
  }
}

  // ==========================================================
// LEGACY COMPATIBILITY - DISPATCH MATERIAL
// ==========================================================

static Future<Map<String, dynamic>> dispatchMaterial(
  Map<String, dynamic> data,
) async {
  try {
    final issueId = int.tryParse(
      data['issue_id']?.toString() ?? '',
    );

    if (issueId == null || issueId <= 0) {
      return {
        'success': false,
        'message': 'Invalid Issue ID',
        'data': [],
      };
    }

    final response = await dispatchJobWork(
      issueId: issueId,
      qty: data['qty']?.toString() ?? '0',
      challanNo: data['challan_no']?.toString() ?? '',
      vehicleNo: data['vehicle_no']?.toString() ?? '',
      driverName: data['driver_name']?.toString() ?? '',
    );

    return response;
  } catch (e) {
    debugPrint('DISPATCH MATERIAL ERROR: $e');

    return {
      'success': false,
      'message': e.toString(),
      'data': [],
    };
  }
}

  // ==========================================================
  // DISPATCH JOB WORK
  // ==========================================================

  static Future<Map<String, dynamic>> dispatchJobWork({
    required int issueId,
    required String qty,
    required String challanNo,
    String vehicleNo = '',
    String driverName = '',
  }) async {
    try {
      final response = await _api.post(
        ApiEndpoints.dispatchJobWork,
        data: {
          'issue_id': issueId,
          'qty': qty,
          'challan_no': challanNo,
          'vehicle_no': vehicleNo,
          'driver_name': driverName,
        },
      );

      debugPrint('DISPATCH JOBWORK RESPONSE: ${response.data}');

      final responseData = response.data;

      if (responseData is Map) {
        return Map<String, dynamic>.from(responseData);
      }

      return {
        'success': false,
        'message': 'Invalid API response',
        'data': [],
      };
    } catch (e) {
      debugPrint('DISPATCH JOBWORK ERROR: $e');

      return {
        'success': false,
        'message': e.toString(),
        'data': [],
      };
    }
  }
}