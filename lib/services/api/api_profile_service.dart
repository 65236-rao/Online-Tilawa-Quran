import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';

class ApiProfileService {
  ApiProfileService._();

  static final ApiProfileService instance = ApiProfileService._();

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');
    if (token == null || token.isEmpty) {
      throw Exception('Please log in again.');
    }
    return token;
  }

  Future<Map<String, dynamic>> getProfile(String userId) async {
    final token = await _getToken();
    // Use the users list endpoint and find the user
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/users'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['success'] == true) {
      final users = List<Map<String, dynamic>>.from(data['users']);
      final user = users.firstWhere(
        (u) => u['id'].toString() == userId,
        orElse: () => <String, dynamic>{},
      );
      return user;
    }
    throw Exception(data['message'] ?? 'Unable to load profile.');
  }

  Future<void> updateProfile({
    required String userId,
    required String fullName,
    String? email,
  }) async {
    final token = await _getToken();
    final response = await http
        .patch(
          Uri.parse('${ApiConfig.baseUrl}/api/users/$userId'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'full_name': fullName,
            if (email != null) 'email': email,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['success'] == true) {
      return;
    }
    throw Exception(data['message'] ?? 'Unable to update profile.');
  }
}
