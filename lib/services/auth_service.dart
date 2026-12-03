import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class AuthService {
  static const String _webClientId =
      '1045705851612-74p7jeshlrmcqvc9oh8qir63r6n6e4to.apps.googleusercontent.com';

  static Future<void>? _googleInitFuture;

  /// Aman dipanggil berulang dari mana saja (login Android maupun tombol web).
  static Future<void> ensureGoogleInitialized() {
    return _googleInitFuture ??= GoogleSignIn.instance
        .initialize(
      // Web wajib clientId; Android cukup serverClientId.
      clientId: kIsWeb ? _webClientId : null,
      serverClientId: kIsWeb ? null : _webClientId,
    )
        .catchError((Object e) {
      _googleInitFuture = null;
      throw e;
    });
  }

  Future<Map<String, dynamic>> _post(
      String path, Map<String, dynamic> body) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');

    try {
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data};
      }
      return {
        'success': false,
        'message': (data is Map ? data['message'] : null) ?? 'Permintaan gagal',
      };
    } on TimeoutException {
      return {'success': false, 'message': 'Server tidak merespons. Coba lagi.'};
    } catch (e) {
      debugPrint('AuthService error [$url]: $e');
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server ($e)',
      };
    }
  }

  // identifier = email ATAU username
  Future<Map<String, dynamic>> login(String identifier, String password) {
    return _post('/auth/mobile/login', {
      'identifier': identifier,
      'password': password,
    });
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String username,
    required String email,
    required String password,
    String? phone,
  }) {
    return _post('/auth/register', {
      'name': name,
      'username': username,
      'email': email,
      'password': password,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
  }

  /// Dipakai di web: idToken didapat dari tombol resmi Google (GoogleAuthButton).
  Future<Map<String, dynamic>> loginWithGoogleIdToken(String idToken) {
    return _post('/auth/mobile/google', {'idToken': idToken});
  }

  /// Dipakai di Android (tombol buatan sendiri).
  Future<Map<String, dynamic>> loginWithGoogle() async {
    // Di web, login dipicu tombol resmi Google, bukan method ini.
    if (kIsWeb) {
      return {
        'success': false,
        'message': 'Gunakan tombol Google pada halaman ini.',
      };
    }

    try {
      await ensureGoogleInitialized();
      await GoogleSignIn.instance.signOut();

      final GoogleSignInAccount account =
          await GoogleSignIn.instance.authenticate(
        scopeHint: ['email', 'profile'],
      );

      final String? idToken = account.authentication.idToken;

      if (idToken == null || idToken.isEmpty) {
        return {
          'success': false,
          'message': 'Gagal mendapatkan token Google (idToken kosong).',
        };
      }

      return await loginWithGoogleIdToken(idToken);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return {'success': false, 'message': 'Login Google dibatalkan.'};
      }
      debugPrint('GoogleSignInException: ${e.code} - ${e.description}');
      return {
        'success': false,
        'message': 'Gagal masuk dengan Google (${e.description ?? e.code.name})',
      };
    } catch (e) {
      debugPrint('Google Sign-In error: $e');
      return {
        'success': false,
        'message': 'Gagal masuk dengan Google ($e)',
      };
    }
  }

  /// Membersihkan status Google Sign-In milik plugin saat logout.
  /// Aman dipanggil kapan saja; kegagalan diabaikan supaya logout tidak macet.
  Future<void> signOutGoogle() async {
    try {
      await Future(() async {
        await ensureGoogleInitialized();
        await GoogleSignIn.instance.signOut();
      }).timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('Google signOut diabaikan: $e');
    }
  }

  // 1. Kirim OTP 4 digit ke email terdaftar
  Future<Map<String, dynamic>> sendForgotPasswordOtp(String email) {
    return _post('/auth/mobile/forgot-password', {'email': email});
  }

  // 2. Verifikasi OTP 4 digit
  Future<Map<String, dynamic>> verifyForgotPasswordOtp({
    required String email,
    required String otp,
  }) {
    return _post('/auth/mobile/verify-otp', {
      'email': email,
      'otp': otp,
    });
  }

  // 3. Simpan kata sandi baru
  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
  }) {
    return _post('/auth/mobile/reset-password', {
      'email': email,
      'resetToken': resetToken,
      'newPassword': newPassword,
    });
  }
}