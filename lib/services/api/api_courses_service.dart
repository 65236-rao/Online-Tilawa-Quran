import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/api_config.dart';

class ApiCoursesService {
  ApiCoursesService._();

  static final ApiCoursesService instance = ApiCoursesService._();

  Future<List<Map<String, dynamic>>> getPublishedCourses() async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/courses'),
          headers: {'Content-Type': 'application/json'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['courses']);
    }

    throw Exception(data['message'] ?? 'Unable to load courses.');
  }

  Future<void> deleteCourse(int id) async {
    final response = await http
        .delete(
          Uri.parse('${ApiConfig.baseUrl}/api/courses/$id'),
          headers: {'Content-Type': 'application/json'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return;
    }

    throw Exception(data['message'] ?? 'Unable to delete course.');
  }
}
