import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_auth_service.dart';

class ApiTeacherCourseService {
  ApiTeacherCourseService._();

  static final instance = ApiTeacherCourseService._();

  Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in again.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<List<Map<String, dynamic>>> getMine() async {
    final response = await http
        .get(
          Uri.parse('${ApiAuthService.baseUrl}/api/courses/mine'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['courses']);
    }

    throw Exception(data['message'] ?? 'Could not load courses.');
  }

  Future<void> create({
    required String title,
    required String description,
    required String level,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiAuthService.baseUrl}/api/courses'),
          headers: await _headers(),
          body: jsonEncode({
            'title': title,
            'description': description,
            'level': level,
            'teacher_id': null,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        data['success'] != true) {
      throw Exception(data['message'] ?? 'Could not create course.');
    }
  }

  Future<void> update({
    required int id,
    required String title,
    required String description,
    required String level,
    required String status,
  }) async {
    final response = await http
        .put(
          Uri.parse('${ApiAuthService.baseUrl}/api/courses/$id'),
          headers: await _headers(),
          body: jsonEncode({
            'title': title,
            'description': description,
            'level': level,
            'status': status,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        data['success'] != true) {
      throw Exception(data['message'] ?? 'Could not update course.');
    }
  }
}
