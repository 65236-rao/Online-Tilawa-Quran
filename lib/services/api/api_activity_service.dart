import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';

class ApiActivityService {
  ApiActivityService._();

  static final ApiActivityService instance = ApiActivityService._();

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');
    if (token == null || token.isEmpty) {
      throw Exception('Please log in again.');
    }
    return token;
  }

  Future<void> recordReading({
    required int surah,
    required int ayahCount,
    int ayahFrom = 1,
    int ayahTo = 1,
    double duration = 0,
    String? date,
  }) async {
    final token = await _getToken();
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/activity/reading'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'surah': surah,
            'ayah_from': ayahFrom,
            'ayah_to': ayahTo,
            'ayah_count': ayahCount,
            'duration': duration,
            'date': date,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (!(response.statusCode == 201 && data['success'] == true)) {
      throw Exception(data['message'] ?? 'Failed to record reading session.');
    }
  }

  Future<void> recordListening({
    required int surah,
    int ayahFrom = 1,
    int ayahTo = 1,
    String reciter = '',
    double duration = 0,
    String? date,
  }) async {
    final token = await _getToken();
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/activity/listening'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'surah': surah,
            'ayah_from': ayahFrom,
            'ayah_to': ayahTo,
            'reciter': reciter,
            'duration': duration,
            'date': date,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (!(response.statusCode == 201 && data['success'] == true)) {
      throw Exception(data['message'] ?? 'Failed to record listening session.');
    }
  }

  Future<Map<String, dynamic>> getSummary() async {
    final token = await _getToken();
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/activity/summary'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['success'] == true) {
      return Map<String, dynamic>.from(data['summary']);
    }
    throw Exception(data['message'] ?? 'Unable to load activity summary.');
  }
}
