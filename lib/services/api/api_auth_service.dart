import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiAuthResult {
  final bool ok;
  final String message;

  ApiAuthResult({required this.ok, required this.message});
}

class ApiAuthService {
  ApiAuthService._();

  static final ApiAuthService instance = ApiAuthService._();

  static const String baseUrl = 'http://localhost:5000';

  Future<ApiAuthResult> register({
    required String name,
    required String email,
    required String password,
    String role = 'student',
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'full_name': name.trim(),
              'email': email.trim(),
              'password': password,
              'role': role,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      return ApiAuthResult(
        ok: response.statusCode == 201 || response.statusCode == 200,
        message: data['message'] ?? 'Registration failed.',
      );
    } catch (e) {
      return ApiAuthResult(
        ok: false,
        message: 'Could not connect to the server. Check that the backend is running.',
      );
    }
  }

  Future<ApiAuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email.trim(), 'password': password}),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final prefs = await SharedPreferences.getInstance();

        final user = data['user'] is Map
            ? Map<String, dynamic>.from(data['user'])
            : <String, dynamic>{};

        final role = (user['role'] ?? data['role'] ?? 'student')
            .toString()
            .toLowerCase();

        await prefs.setString('api_token', data['token']);
        await prefs.setString('api_role', role);

        return ApiAuthResult(
          ok: true,
          message: data['message'] ?? 'Login successful.',
        );
      }

      return ApiAuthResult(
        ok: false,
        message: data['message'] ?? 'Login failed.',
      );
    } catch (e) {
      return ApiAuthResult(
        ok: false,
        message: 'Could not connect to the server. Check that the backend is running.',
      );
    }
  }

  Future<String?> getCurrentRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_role');
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('api_token');
    await prefs.remove('api_role');
  }
}
