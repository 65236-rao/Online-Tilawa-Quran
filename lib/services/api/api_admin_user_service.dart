import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';

class ApiAdminUserService {
  ApiAdminUserService._();

  static final ApiAdminUserService instance = ApiAdminUserService._();

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');

    if (token == null || token.isEmpty) {
      throw Exception('Please log in again.');
    }

    return token;
  }

  // GET ALL STUDENTS AND TEACHERS
  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final token = await _getToken();

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/users'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['users']);
    }

    throw Exception(data['message'] ?? 'Unable to load users.');
  }

  // CREATE TEACHER
  Future<String> createTeacher({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final token = await _getToken();

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/auth/create-teacher'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'full_name': fullName,
            'email': email,
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 201 && data['success'] == true) {
      return data['message'] ?? 'Teacher created successfully.';
    }

    throw Exception(data['message'] ?? 'Unable to create teacher.');
  }

  // ACTIVATE OR DEACTIVATE USER
  Future<String> updateUserStatus({
    required int userId,
    required String status,
  }) async {
    if (!['active', 'inactive', 'pending'].contains(status)) {
      throw Exception('Invalid account status.');
    }

    final token = await _getToken();

    final response = await http
        .patch(
          Uri.parse('${ApiConfig.baseUrl}/api/users/$userId/status'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'status': status}),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return data['message'] ?? 'Account updated successfully.';
    }

    throw Exception(data['message'] ?? 'Unable to update account.');
  }

  // UPDATE USER PROFILE (admin: name, email, role, status)
  Future<String> updateUser({
    required int userId,
    required String fullName,
    required String email,
    String? role,
    String? status,
  }) async {
    final token = await _getToken();

    final body = <String, dynamic>{
      'full_name': fullName,
      'email': email,
    };
    if (role != null) body['role'] = role;
    if (status != null) body['status'] = status;

    final response = await http
        .patch(
          Uri.parse('${ApiConfig.baseUrl}/api/users/$userId'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return data['message'] ?? 'User updated successfully.';
    }

    throw Exception(data['message'] ?? 'Unable to update user.');
  }
}
