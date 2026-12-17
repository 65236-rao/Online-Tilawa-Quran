import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

// Centralized API configuration for TILAWA Flutter app.
// All API calls go through this single source of truth.
// No hardcoded URLs anywhere else in the application.
//
// Android Emulator:  http://10.0.2.2/tilawa-api
// Flutter Web:       http://localhost/tilawa-api
// Physical device:   http://<YOUR_COMPUTER_LAN_IP>/tilawa-api
//                    (e.g. http://192.168.1.42/tilawa-api)
class ApiConfig {
  // Change this to your computer's LAN IP for physical device testing.
  static const String _lanIp = 'localhost';

  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost/tilawa-api';
    }
    if (Platform.isAndroid) {
      return 'http://10.0.2.2/tilawa-api';
    }
    // iOS, Windows, Linux, macOS
    return 'http://$_lanIp/tilawa-api';
  }

  static const Duration requestTimeout = Duration(seconds: 15);
}
