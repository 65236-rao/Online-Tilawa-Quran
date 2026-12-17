import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';
import '../../services/api/api_enrollment_service.dart';

class ApiQuizService {
  ApiQuizService._();

  static final ApiQuizService instance = ApiQuizService._();

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');
    if (token == null || token.isEmpty) {
      throw Exception('Please log in again.');
    }
    return token;
  }

  Future<List<Map<String, dynamic>>> getForCourse(int courseId) async {
    final token = await _getToken();
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/quizzes/course/$courseId'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['quizzes']);
    }
    throw Exception(data['message'] ?? 'Unable to load quizzes.');
  }

  Future<List<Map<String, dynamic>>> forCourses(List<int> courseIds) async {
    final token = await _getToken();
    final all = <Map<String, dynamic>>[];
    for (final cid in courseIds) {
      try {
        final qs = await getForCourse(cid);
        all.addAll(qs);
      } catch (_) {}
    }
    return all;
  }

  Future<Map<String, dynamic>> createQuiz({
    required int courseId,
    required String title,
    String description = '',
    List<Map<String, dynamic>> questions = const [],
  }) async {
    final token = await _getToken();
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/quizzes'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'course_id': courseId,
            'title': title,
            'description': description,
            'questions': questions,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 201 && data['success'] == true) {
      return Map<String, dynamic>.from(data);
    }
    throw Exception(data['message'] ?? 'Failed to create quiz.');
  }

  Future<Map<String, dynamic>> saveAttempt({
    required int quizId,
    required double score,
    required double totalMarks,
    dynamic answers,
  }) async {
    final token = await _getToken();
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/quizzes/$quizId/attempts'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'score': score,
            'total_marks': totalMarks,
            'answers': answers,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 201 && data['success'] == true) {
      return Map<String, dynamic>.from(data);
    }
    throw Exception(data['message'] ?? 'Failed to save attempt.');
  }

  Future<List<Map<String, dynamic>>> getAttempts(int quizId,
      {bool myAttempts = true}) async {
    final token = await _getToken();
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/quizzes/$quizId/attempts'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['attempts']);
    }
    throw Exception(data['message'] ?? 'Unable to load attempts.');
  }

  Future<Map<String, Map<String, dynamic>>> myAttemptsMap() async {
    final token = await _getToken();
    // Get all enrollments to find course IDs, then get quizzes for those courses,
    // then get attempts for each quiz
    final prefs = await SharedPreferences.getInstance();
    final enrollments = await ApiEnrollmentService.instance.getMyEnrollments();
    final approved = enrollments.where(
      (e) =>
          ['approved', 'enrolled', 'in_progress', 'completed']
              .contains(e['status']) ||
          e['status'] == null,
    );
    final courseIds = [for (final e in approved) e['course_id']]
        .whereType<int>()
        .toSet()
        .toList();

    final result = <String, Map<String, dynamic>>{};
    for (final cid in courseIds) {
      try {
        final quizzes = await getForCourse(cid);
        for (final q in quizzes) {
          final quizId = q['id'];
          if (quizId == null) continue;
          try {
            final attempts = await getAttempts(quizId);
            final mine = attempts
                .where((a) => a['student_id'] ==
                    prefs.getString('api_user_id'))
                .toList();
            if (mine.isNotEmpty) {
              // Find best attempt
              mine.sort((a, b) {
                final sa = (a['score'] as num?)?.toDouble() ?? 0;
                final sb = (b['score'] as num?)?.toDouble() ?? 0;
                return sb.compareTo(sa);
              });
              result[quizId.toString()] = mine.first;
            }
          } catch (_) {}
        }
      } catch (_) {}
    }
    return result;
  }

  Future<void> deleteQuiz(int quizId) async {
    final token = await _getToken();
    final response = await http
        .delete(
          Uri.parse('${ApiConfig.baseUrl}/api/quizzes/$quizId'),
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
    throw Exception(data['message'] ?? 'Failed to delete quiz.');
  }
}
