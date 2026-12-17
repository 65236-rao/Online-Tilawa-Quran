import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/api_config.dart';

class ApiProgressService {
  static final ApiProgressService _instance = ApiProgressService._internal();
  factory ApiProgressService() => _instance;
  ApiProgressService._internal();

  Future<Map<String, String>> _getHeaders({bool requiresAuth = true}) async {
    final headers = {'Content-Type': 'application/json'};
    if (requiresAuth) {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<Map<String, dynamic>> _handleResponse(http.Response response) async {
    final data = json.decode(response.body);
    if (response.statusCode >= 400) {
      throw Exception(data['message'] ?? 'Request failed with status ${response.statusCode}');
    }
    return data;
  }

  // POST /api/progress - Update lesson progress (student)
  Future<Map<String, dynamic>> updateProgress({
    required int lessonId,
    required String status, // 'not_started', 'in_progress', 'completed'
  }) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/progress'),
      headers: headers,
      body: json.encode({
        'lesson_id': lessonId,
        'status': status,
      }),
    );
    return _handleResponse(response);
  }

  // GET /api/progress/my - Get student's progress for all courses
  Future<Map<String, dynamic>> getMyProgress() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/progress/my'),
      headers: headers,
    );
    return _handleResponse(response);
  }

  // GET /api/progress/course/:courseId - Get student's progress for a specific course
  Future<Map<String, dynamic>> getCourseProgress(int courseId) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/progress/course/$courseId'),
      headers: headers,
    );
    return _handleResponse(response);
  }

  // GET /api/progress/teacher/course/:courseId - Get all students' progress for a course (teacher)
  Future<Map<String, dynamic>> getTeacherCourseProgress(int courseId) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/progress/teacher/course/$courseId'),
      headers: headers,
    );
    return _handleResponse(response);
  }

  // GET /api/progress/admin/overview - Admin-wide progress statistics
  Future<Map<String, dynamic>> getAdminOverview() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/progress/admin/overview'),
      headers: headers,
    );
    return _handleResponse(response);
  }

  // GET /api/progress/resume/:courseId - Get next lesson to continue for a course
  Future<Map<String, dynamic>> getNextLesson(int courseId) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/progress/resume/$courseId'),
      headers: headers,
    );
    return _handleResponse(response);
  }

  // Convenience methods for common student actions
  Future<Map<String, dynamic>> markLessonInProgress(int lessonId) async {
    return updateProgress(lessonId: lessonId, status: 'in_progress');
  }

  Future<Map<String, dynamic>> markLessonCompleted(int lessonId) async {
    return updateProgress(lessonId: lessonId, status: 'completed');
  }

  Future<Map<String, dynamic>> markLessonNotStarted(int lessonId) async {
    return updateProgress(lessonId: lessonId, status: 'not_started');
  }
}

final apiProgressService = ApiProgressService();