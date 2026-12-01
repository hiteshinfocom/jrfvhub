import 'api_service.dart';
import '../core/api_endpoints.dart';

class DashboardService {
  DashboardService._();

  static Future<Map<String, dynamic>> getDashboard(
    String vendorCode,
  ) async {
    try {
      print('Dashboard vendorCode: [$vendorCode]');

      final response = await ApiService.get(
        ApiEndpoints.dashboard,
        queryParameters: {
          'partycode': vendorCode,
        },
      );

      print('Dashboard Response: $response');

      if (response is Map &&
          response["success"] == true) {
        return Map<String, dynamic>.from(
          response["data"] ?? {},
        );
      }

      return {};
    } catch (e) {
      print('Dashboard Error: $e');
      return {};
    }
  }
}