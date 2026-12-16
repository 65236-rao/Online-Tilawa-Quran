import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_auth_service.dart';

class ApiAdminEnrollmentService {
  ApiAdminEnrollmentService._();

  static final ApiAdminEnrollmentService instance =
      ApiAdminEnrollmentService._();

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in again.');
    }

    return token;
  }

  Future<List<Map<String, dynamic>>> getAllEnrollments() async {
    final token = await _getToken();

    final response = await http
        .get(
          Uri.parse('${ApiAuthService.baseUrl}/api/enrollments/admin/all'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['enrollments']);
    }

    throw Exception(data['message'] ?? 'Unable to load enrollment requests.');
  }

  Future<String> updateStatus({
    required int enrollmentId,
    required String status,
  }) async {
    if (!['approved', 'rejected'].contains(status)) {
      throw Exception('Invalid enrollment status.');
    }

    final token = await _getToken();

    final response = await http
        .patch(
          Uri.parse(
            '${ApiAuthService.baseUrl}/api/enrollments/admin/$enrollmentId/status',
          ),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'status': status}),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return data['message'] ?? 'Enrollment updated successfully.';
    }

    throw Exception(data['message'] ?? 'Unable to update enrollment.');
  }
}
