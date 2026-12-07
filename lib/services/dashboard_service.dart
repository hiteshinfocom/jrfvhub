import 'api_service.dart';
import '../core/api_endpoints.dart';

class DashboardService {
  DashboardService._();

  // ==========================================================
  // COMMON HELPERS
  // ==========================================================

  static bool _isSuccess(dynamic value) {
    return value == true ||
        value == 1 ||
        value.toString().toLowerCase() == 'true' ||
        value.toString() == '1';
  }

  static Map<String, dynamic> _getData(dynamic response) {
    if (response is! Map) return {};

    if (!_isSuccess(response['success'])) {
      return {};
    }

    final data = response['data'];

    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }

    return {};
  }

  // ==========================================================
  // DASHBOARD
  // ==========================================================

  static Future<Map<String, dynamic>> getDashboard(
    String vendorCode,
  ) async {
    try {
      final code = vendorCode.trim();

      if (code.isEmpty) {
        return {};
      }

      final response = await ApiService.get(
        ApiEndpoints.dashboard,
        queryParameters: {
          'partycode': code,
        },
      );

      return _getData(response);
    } catch (e) {
      print('Dashboard Error: $e');
      return {};
    }
  }

  // ==========================================================
  // PLANNING DELAY PRIORITY SUMMARY
  // ==========================================================

  static Future<Map<String, dynamic>> getDelayPrioritySummary(
    String vendorCode,
  ) async {
    try {
      final code = vendorCode.trim();

      if (code.isEmpty) {
        return {};
      }

      final response = await ApiService.get(
        ApiEndpoints.planningDelayPrioritySummary,
        queryParameters: {
          'partycode': code,
        },
      );

      return _getData(response);
    } catch (e) {
      print('Delay Priority Summary Error: $e');
      return {};
    }
  }
}
