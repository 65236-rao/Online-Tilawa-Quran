import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';

class ApiEnrollmentService {
  ApiEnrollmentService._();

  static final ApiEnrollmentService instance =
      ApiEnrollmentService._();

  Future<Map<String, dynamic>> enroll(int courseId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in first.');
    }

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/enrollments'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'course_id': courseId}),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 201 && data['success'] == true) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      data['message'] ?? 'Enrollment request failed.',
    );
  }

  Future<List<Map<String, dynamic>>> getMyEnrollments() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in first.');
    }

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/enrollments/my'),
          headers: {
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['enrollments']);
    }

    throw Exception(
      data['message'] ?? 'Unable to load enrollments.',
    );
  }

  Future<List<Map<String, dynamic>>> getEnrollmentsForTeacher() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in first.');
    }

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/enrollments/teacher/mine'),
          headers: {
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['enrollments']);
    }

    throw Exception(
      data['message'] ?? 'Unable to load enrollments.',
    );
  }
}
