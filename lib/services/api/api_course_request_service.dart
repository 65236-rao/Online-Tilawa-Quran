import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_auth_service.dart';

class ApiCourseRequestService {
  ApiCourseRequestService._();

  static final instance = ApiCourseRequestService._();

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in again.');
    }

    return token;
  }

  Future<Map<String, String>> _headers() async {
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${await _getToken()}',
    };
  }

  // Teacher submits a new course request
  Future<String> submitRequest({
    required String title,
    required String description,
    required String level,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiAuthService.baseUrl}/api/course-requests'),
          headers: await _headers(),
          body: jsonEncode({
            'title': title,
            'description': description,
            'level': level,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 201 && data['success'] == true) {
      return data['message'] ?? 'Request submitted successfully.';
    }

    throw Exception(data['message'] ?? 'Could not submit request.');
  }

  // Teacher views own requests
  Future<List<Map<String, dynamic>>> getMine() async {
    final response = await http
        .get(
          Uri.parse('${ApiAuthService.baseUrl}/api/course-requests/mine'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['requests']);
    }

    throw Exception(data['message'] ?? 'Could not load requests.');
  }

  // Admin views all requests
  Future<List<Map<String, dynamic>>> getAllRequests() async {
    final response = await http
        .get(
          Uri.parse('${ApiAuthService.baseUrl}/api/course-requests/admin/all'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['requests']);
    }

    throw Exception(data['message'] ?? 'Could not load course requests.');
  }

  // Admin approves or rejects
  Future<String> updateStatus({
    required int requestId,
    required String status,
  }) async {
    if (!['approved', 'rejected'].contains(status)) {
      throw Exception('Invalid request status.');
    }

    final response = await http
        .patch(
          Uri.parse(
            '${ApiAuthService.baseUrl}/api/course-requests/admin/$requestId/status',
          ),
          headers: await _headers(),
          body: jsonEncode({'status': status}),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return data['message'] ?? 'Request updated successfully.';
    }

    throw Exception(data['message'] ?? 'Could not update request.');
  }
}
