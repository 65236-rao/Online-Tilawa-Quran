import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_auth_service.dart';

class ApiCoursesService {
  ApiCoursesService._();

  static final ApiCoursesService instance = ApiCoursesService._();

  Future<List<Map<String, dynamic>>> getPublishedCourses() async {
    final response = await http
        .get(
          Uri.parse('${ApiAuthService.baseUrl}/api/courses'),
          headers: {'Content-Type': 'application/json'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['courses']);
    }

    throw Exception(data['message'] ?? 'Unable to load courses.');
  }
}
