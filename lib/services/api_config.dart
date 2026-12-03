import 'package:flutter/foundation.dart';

class ApiConfig {
  static const int port = 5001;

  // true  : Android (HP asli atau emulator) memakai lanHost di bawah.
  // false : Android Emulator memakai 10.0.2.2.
  static const bool useRealDevice = true;

  // Default 'localhost'. Di Android, jalankan dulu:
  //   adb reverse tcp:5001 tcp:5001
  // supaya localhost di HP/emulator diteruskan ke laptop.
  // Untuk tes lewat IP tanpa edit file:
  //   flutter run --dart-define=API_HOST=192.168.1.23
  static const String lanHost =
      String.fromEnvironment('API_HOST', defaultValue: 'localhost');

  static String get baseUrl {
    // Chrome / browser: pakai host dari alamat web yang dibuka
    // (localhost kalau dibuka di laptop yang menjalankan backend).
    if (kIsWeb) {
      final host = Uri.base.host.isEmpty ? 'localhost' : Uri.base.host;
      return 'http://$host:$port/api';
    }

    // Android (HP asli / emulator) dengan lanHost
    if (useRealDevice) {
      return 'http://$lanHost:$port/api';
    }

    // Android Emulator tanpa adb reverse
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:$port/api';
    }

    // Windows, macOS, dan platform lainnya
    return 'http://localhost:$port/api';
  }
}