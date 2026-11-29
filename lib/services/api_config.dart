
import 'package:flutter/foundation.dart';

class ApiConfig {
  static const int port = 5001;

  // true untuk HP Android asli yang satu jaringan Wi-Fi dengan laptop.
  // false untuk Android Emulator.
  static const bool useRealDevice = true;

  // IP Wi-Fi laptop berdasarkan hasil ipconfig.
  static const String lanHost = '10.143.49.66';

  static String get baseUrl {
    // Flutter Web
    if (kIsWeb) {
      return 'http://localhost:$port/api';
    }

    // HP Android asli
    if (useRealDevice) {
      return 'http://$lanHost:$port/api';
    }

    // Android Emulator
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:$port/api';
    }

    // Windows, macOS, dan platform lainnya
    return 'http://localhost:$port/api';
  }
}
