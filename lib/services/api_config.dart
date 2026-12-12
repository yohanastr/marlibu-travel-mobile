class ApiConfig {
  // Alamat backend (tanpa "/" di akhir dan tanpa "/api").
  // Default: backend di Railway. Untuk tes ke backend lokal tanpa edit file:
  //   flutter run --dart-define=API_BASE_URL=http://192.168.1.23:5001
  static const String serverUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://marlibu-admin-backend-production.up.railway.app',
  );

  // Dipakai semua service: https://.../api
  static String get baseUrl => '$serverUrl/api';
}