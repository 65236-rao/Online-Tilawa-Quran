import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_auth_service.dart';

class ApiLessonService {
  ApiLessonService._();

  static final ApiLessonService instance = ApiLessonService._();

  Future<List<Map<String, dynamic>>> getLessons(int courseId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to view lessons.');
    }

    final response = await http
        .get(
          Uri.parse('${ApiAuthService.baseUrl}/api/lessons/course/$courseId'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      final lessons = data['lessons'] as List<dynamic>;

      return lessons
          .map((lesson) => Map<String, dynamic>.from(lesson))
          .toList();
    }

    throw Exception(data['message'] ?? 'Unable to load lessons.');
  }

  Future<Map<String, dynamic>> addLesson({
    required int courseId,
    required String title,
    String? description,
    String? content,
    required int lessonOrder,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in first.');
    }

    final response = await http
        .post(
          Uri.parse('${ApiAuthService.baseUrl}/api/lessons'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'course_id': courseId,
            'title': title,
            'description': description,
            'content': content,
            'lesson_order': lessonOrder,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 201 && data['success'] == true) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Unable to add lesson.');
  }
}
