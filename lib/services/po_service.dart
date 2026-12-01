import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/api_endpoints.dart';

class PurchaseOrderService {
  PurchaseOrderService._();

  static final ApiClient _api = ApiClient();

  // ==========================================================
  // PURCHASE ORDER LIST
  // GET /purchase-orders
  // ==========================================================

  static Future<List<dynamic>> getPurchaseOrders(
    String vendorCode,
  ) async {
    try {
      final code = vendorCode.trim();

      if (code.isEmpty) {
        debugPrint('PURCHASE ORDER ERROR: Vendor code is empty');
        return [];
      }

      final response = await _api.get(
        ApiEndpoints.purchaseOrders(code),
      );

      debugPrint(
        'PURCHASE ORDER LIST RESPONSE: ${response.data}',
      );

      final data = response.data;

      // Direct List response
      if (data is List) {
        return List<dynamic>.from(data);
      }

      // Standard API response
      if (data is Map) {
        final result = data['data'];

        if (result is List) {
          return List<dynamic>.from(result);
        }
      }

      return [];
    } catch (e) {
      debugPrint(
        'PURCHASE ORDER LIST ERROR: $e',
      );

      return [];
    }
  }

  // ==========================================================
  // PURCHASE ORDER DETAIL
  // GET /purchase-orders/{issueId}
  // ==========================================================

  static Future<Map<String, dynamic>> getPurchaseOrderDetail(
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
        ApiEndpoints.purchaseOrderDetail(issueId),
      );

      debugPrint(
        'PURCHASE ORDER DETAIL RESPONSE: ${response.data}',
      );

      final data = response.data;

      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }

      return {
        'success': false,
        'message': 'Invalid API response',
        'data': [],
      };
    } catch (e) {
      debugPrint(
        'PURCHASE ORDER DETAIL ERROR: $e',
      );

      return {
        'success': false,
        'message': e.toString(),
        'data': [],
      };
    }
  }

  // ==========================================================
  // APPROVE PURCHASE ORDER
  // POST /purchase-orders/approve
  // ==========================================================

  static Future<Map<String, dynamic>> approvePurchaseOrder({
    required int issueId,
    required String returnDate,
    String remark = '',
  }) async {
    try {
      final response = await _api.post(
        ApiEndpoints.approvePurchaseOrder,
        data: {
          'issue_id': issueId,
          'return_date': returnDate,
          'remark': remark,
        },
      );

      debugPrint(
        'APPROVE PURCHASE ORDER RESPONSE: ${response.data}',
      );

      final data = response.data;

      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }

      return {
        'success': false,
        'message': 'Invalid API response',
        'data': [],
      };
    } catch (e) {
      debugPrint(
        'APPROVE PURCHASE ORDER ERROR: $e',
      );

      return {
        'success': false,
        'message': e.toString(),
        'data': [],
      };
    }
  }

  // ==========================================================
  // START PURCHASE ORDER
  // POST /purchase-orders/start
  // ==========================================================

  static Future<Map<String, dynamic>> startPurchaseOrder({
    required int issueId,
  }) async {
    try {
      final response = await _api.post(
        ApiEndpoints.startPurchaseOrder,
        data: {
          'issue_id': issueId,
        },
      );

      debugPrint(
        'START PURCHASE ORDER RESPONSE: ${response.data}',
      );

      final data = response.data;

      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }

      return {
        'success': false,
        'message': 'Invalid API response',
        'data': [],
      };
    } catch (e) {
      debugPrint(
        'START PURCHASE ORDER ERROR: $e',
      );

      return {
        'success': false,
        'message': e.toString(),
        'data': [],
      };
    }
  }

  // ==========================================================
  // COMPLETE PURCHASE ORDER
  // POST /purchase-orders/complete
  // ==========================================================

  static Future<Map<String, dynamic>> completePurchaseOrder({
    required int issueId,
    required String finishQty,
    String challanNo = '',
    String remarks = '',
  }) async {
    try {
      final response = await _api.post(
        ApiEndpoints.completePurchaseOrder,
        data: {
          'issue_id': issueId,
          'qty': finishQty,
          'challan_no': challanNo,
          'remark': remarks,
        },
      );

      debugPrint(
        'COMPLETE PURCHASE ORDER RESPONSE: ${response.data}',
      );

      final data = response.data;

      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }

      return {
        'success': false,
        'message': 'Invalid API response',
        'data': [],
      };
    } catch (e) {
      debugPrint(
        'COMPLETE PURCHASE ORDER ERROR: $e',
      );

      return {
        'success': false,
        'message': e.toString(),
        'data': [],
      };
    }
  }

  // ==========================================================
  // DISPATCH PURCHASE ORDER
  // POST /purchase-orders/dispatch
  // ==========================================================

  static Future<Map<String, dynamic>> dispatchPurchaseOrder({
    required int issueId,
    required String qty,
    required String challanNo,
    String vehicleNo = '',
    String driverName = '',
  }) async {
    try {
      final response = await _api.post(
        ApiEndpoints.dispatchPurchaseOrder,
        data: {
          'issue_id': issueId,
          'qty': qty,
          'challan_no': challanNo,
          'vehicle_no': vehicleNo,
          'driver_name': driverName,
        },
      );

      debugPrint(
        'DISPATCH PURCHASE ORDER RESPONSE: ${response.data}',
      );

      final data = response.data;

      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }

      return {
        'success': false,
        'message': 'Invalid API response',
        'data': [],
      };
    } catch (e) {
      debugPrint(
        'DISPATCH PURCHASE ORDER ERROR: $e',
      );

      return {
        'success': false,
        'message': e.toString(),
        'data': [],
      };
    }
  }

  // ==========================================================
  // OLD METHOD COMPATIBILITY
  // ==========================================================
  //
  // જો PurchaseOrderScreen માં હજી completePO() call થતું હોય
  // તો compile error ન આવે એ માટે આ રાખી શકીએ.
  //
  // પછી Screen migrate કર્યા પછી આ method delete કરી શકીએ.
  // ==========================================================

  static Future<Map<String, dynamic>> completePO({
    required String issueId,
    required String finishQty,
    String remarks = '',
  }) async {
    return completePurchaseOrder(
      issueId: int.tryParse(issueId) ?? 0,
      finishQty: finishQty,
      challanNo: '',
      remarks: remarks,
    );
  }
}