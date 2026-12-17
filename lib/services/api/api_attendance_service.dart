import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';

class ApiAttendanceService {
  ApiAttendanceService._();

  static final ApiAttendanceService instance = ApiAttendanceService._();

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');
    if (token == null || token.isEmpty) {
      throw Exception('Please log in again.');
    }
    return token;
  }

  Future<void> markAttendance({
    required int courseId,
    required int studentId,
    required String attendanceDate,
    required String status,
    String remarks = '',
  }) async {
    final token = await _getToken();
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/attendance'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'course_id': courseId,
            'student_id': studentId,
            'attendance_date': attendanceDate,
            'status': status,
            'remarks': remarks,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (!(response.statusCode == 201 && data['success'] == true)) {
      throw Exception(data['message'] ?? 'Failed to mark attendance.');
    }
  }

  Future<List<Map<String, dynamic>>> getForCourse(int courseId) async {
    final token = await _getToken();
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/attendance/course/$courseId'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['attendance']);
    }
    throw Exception(data['message'] ?? 'Unable to load attendance.');
  }
}
