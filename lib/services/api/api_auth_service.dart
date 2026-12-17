import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';

class ApiAuthResult {
  final bool ok;
  final String message;

  ApiAuthResult({required this.ok, required this.message});
}

class ApiAuthService {
  ApiAuthService._();

  static final ApiAuthService instance = ApiAuthService._();

  Future<ApiAuthResult> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String role = 'student',
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/api/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'full_name': name.trim(),
              'email': email.trim(),
              'password': password,
              'phone': phone?.trim(),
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
    String expectedRole = 'student',
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/api/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email.trim(), 'password': password}),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      print('🔐 [ApiAuthService] Login response: success=${data['success']}, user=${data['user']}');

      if (response.statusCode == 200 && data['success'] == true) {
        final prefs = await SharedPreferences.getInstance();

        final user = data['user'] is Map
            ? Map<String, dynamic>.from(data['user'])
            : <String, dynamic>{};

        final role = (user['role'] ?? data['role'] ?? 'student')
            .toString()
            .toLowerCase();

        print('🔐 [ApiAuthService] API returned role: $role, expectedRole: $expectedRole');

        if (role != expectedRole) {
          await prefs.remove('api_token');
          await prefs.remove('api_role');
          await prefs.remove('api_user_id');
          print('🔐 [ApiAuthService] Role mismatch! Rejecting login.');
          return ApiAuthResult(
            ok: false,
            message:
                'This account is registered as ${role[0].toUpperCase()}${role.substring(1)}. Choose that account type and try again.',
          );
        }

        await prefs.setString('api_token', data['token']);
        await prefs.setString('api_role', role);
        await prefs.setString('api_user_id', user['id']?.toString() ?? '');

        print('🔐 [ApiAuthService] Saved to SharedPreferences: api_role=$role, api_user_id=${user['id']}');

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
    await prefs.reload();
    return prefs.getString('api_role');
  }

  Future<String?> getCurrentToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_token');
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('api_token');
    await prefs.remove('api_role');
    await prefs.remove('api_user_id');
  }
}
