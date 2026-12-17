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
    String? phone,
  }) async {
    // Profile update via user status endpoint doesn't support name/email updates
    // This is a placeholder - the PHP API would need a PATCH /api/users/:id endpoint
    // for full profile updates. For now, we save locally via UserStateService.
    throw UnsupportedError('Profile updates via API not yet implemented.');
  }
}
