import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';

class ApiAssignmentService {
  ApiAssignmentService._();

  static final ApiAssignmentService instance = ApiAssignmentService._();

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');
    if (token == null || token.isEmpty) {
      throw Exception('Please log in again.');
    }
    return token;
  }

  Future<Map<String, dynamic>> createAssignment({
    required int courseId,
    required String title,
    String instructions = '',
    String? dueDate,
  }) async {
    final token = await _getToken();
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/assignments'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'course_id': courseId,
            'title': title,
            'instructions': instructions,
            'due_date': dueDate,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 201 && data['success'] == true) {
      return Map<String, dynamic>.from(data);
    }
    throw Exception(data['message'] ?? 'Failed to create assignment.');
  }

  Future<List<Map<String, dynamic>>> getForCourse(int courseId) async {
    final token = await _getToken();
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/assignments/course/$courseId'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['assignments']);
    }
    throw Exception(data['message'] ?? 'Unable to load assignments.');
  }

  Future<Map<String, dynamic>?> mySubmission(int assignmentId) async {
    final token = await _getToken();
    final response = await http
        .get(
          Uri.parse(
              '${ApiConfig.baseUrl}/api/assignments/$assignmentId/my-submission'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['success'] == true) {
      final sub = data['submission'];
      return sub != null ? Map<String, dynamic>.from(sub) : null;
    }
    return null;
  }

  Future<void> submitAssignment({
    required int assignmentId,
    required String submissionText,
    String? fileUrl,
  }) async {
    final token = await _getToken();
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/assignments/$assignmentId/submissions'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'submission_text': submissionText,
            'file_url': fileUrl,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (!(response.statusCode == 201 && data['success'] == true)) {
      throw Exception(data['message'] ?? 'Failed to submit assignment.');
    }
  }

  Future<void> gradeSubmission({
    required int submissionId,
    required double grade,
    String feedback = '',
  }) async {
    final token = await _getToken();
    final response = await http
        .patch(
          Uri.parse(
              '${ApiConfig.baseUrl}/api/assignments/submissions/$submissionId/grade'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'grade': grade, 'feedback': feedback}),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (!(response.statusCode == 200 && data['success'] == true)) {
      throw Exception(data['message'] ?? 'Failed to grade submission.');
    }
  }

  Future<List<Map<String, dynamic>>> getSubmissions(int assignmentId) async {
    final token = await _getToken();
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/assignments/$assignmentId/submissions'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['submissions']);
    }
    throw Exception(data['message'] ?? 'Unable to load submissions.');
  }
}
