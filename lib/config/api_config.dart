import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

// Centralized API configuration for TILAWA Flutter app.
// All API calls go through this single source of truth.
// No hardcoded URLs anywhere else in the application.
//
// Android (emulator & physical device): http://<PC_LAN_IP>/tilawa-api
//                    (e.g. http://192.168.1.42/tilawa-api)
// Flutter Web:       http://localhost/tilawa-api
class ApiConfig {
  // PC LAN IP — the phone reaches the XAMPP API through this address.
  // (Emulator can also reach the host via this IP.)
  static const String _lanIp = '192.168.100.42';

  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost/tilawa-api';
    }
    if (Platform.isAndroid) {
      return 'http://$_lanIp/tilawa-api';
    }
    // iOS, Windows, Linux, macOS
    return 'http://$_lanIp/tilawa-api';
  }

  static const Duration requestTimeout = Duration(seconds: 15);
}
