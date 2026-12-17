import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';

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
          Uri.parse('${ApiConfig.baseUrl}/api/lessons/course/$courseId'),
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
          Uri.parse('${ApiConfig.baseUrl}/api/lessons'),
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

  Future<Map<String, dynamic>> updateLesson({
    required int lessonId,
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
        .put(
          Uri.parse('${ApiConfig.baseUrl}/api/lessons/$lessonId'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'title': title,
            'description': description,
            'content': content,
            'lesson_order': lessonOrder,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Unable to update lesson.');
  }

  Future<void> deleteLesson(int lessonId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in first.');
    }

    final response = await http
        .delete(
          Uri.parse('${ApiConfig.baseUrl}/api/lessons/$lessonId'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return;
    }

    throw Exception(data['message'] ?? 'Unable to delete lesson.');
  }

  // Lesson Materials

  Future<List<Map<String, dynamic>>> getLessonMaterials(int lessonId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in first.');
    }

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/lessons/$lessonId/materials'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      final materials = data['materials'] as List<dynamic>;
      return materials
          .map((material) => Map<String, dynamic>.from(material))
          .toList();
    }

    throw Exception(data['message'] ?? 'Unable to load lesson materials.');
  }

  Future<Map<String, dynamic>> addLessonMaterial({
    required int lessonId,
    required String type,
    required String title,
    String? url,
    String? filePath,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in first.');
    }

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/lessons/$lessonId/materials'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'type': type,
            'title': title,
            'url': url,
            'file_path': filePath,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 201 && data['success'] == true) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Unable to add lesson material.');
  }

  Future<void> deleteLessonMaterial(int materialId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in first.');
    }

    final response = await http
        .delete(
          Uri.parse('${ApiConfig.baseUrl}/api/lessons/materials/$materialId'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return;
    }

    throw Exception(data['message'] ?? 'Unable to delete lesson material.');
  }
}
