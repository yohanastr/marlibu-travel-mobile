import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/auth_service.dart';

class KataSandiBaruScreen extends StatefulWidget {
  final String email;
  final String resetToken;

  const KataSandiBaruScreen({
    super.key,
    required this.email,
    required this.resetToken,
  });

  @override
  State<KataSandiBaruScreen> createState() => _KataSandiBaruScreenState();
}

class _KataSandiBaruScreenState extends State<KataSandiBaruScreen> {
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _authService = AuthService();

  bool _isPasswordObscured = true;
  bool _isConfirmPasswordObscured = true;
  bool _isLoading = false;

  // null = tidak ada error
  String? _passwordError;
  String? _confirmError;

  static const Color primaryBlue = Color(0xFF0874B9);
  static const Color orange = Color(0xFFFF914D);
  static const Color textColor = Color(0xFF71829F);
  static const Color cardColor = Color(0xFFF5F5F5);

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validatePassword(String value) {
    if (value.isEmpty) {
      return 'Kata sandi tidak boleh kosong';
    }
    if (value.length < 8) {
      return 'Minimal 8 karakter';
    }
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Harus mengandung huruf kecil (a-z)';
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Harus mengandung huruf besar (A-Z)';
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Harus mengandung angka (0-9)';
    }
    return null;
  }

  String? _validateConfirm(String value) {
    if (value.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi';
    }
    if (value != _passwordController.text) {
      return 'Kata sandi tidak cocok';
    }
    return null;
  }

  Future<void> _handleResetPassword() async {
    FocusScope.of(context).unfocus();

    final passwordError = _validatePassword(_passwordController.text);
    final confirmError = _validateConfirm(_confirmPasswordController.text);

    setState(() {
      _passwordError = passwordError;
      _confirmError = confirmError;
    });

    if (passwordError != null || confirmError != null) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _authService.resetPassword(
        email: widget.email,
        resetToken: widget.resetToken,
        newPassword: _passwordController.text,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kata sandi berhasil diubah! Silakan login.'),
          ),
        );

        // Hapus semua halaman sebelumnya, lalu ke login
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/login',
          (route) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ?? 'Gagal memperbarui kata sandi',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Kolom kata sandi tanpa stroke; garis merah hanya muncul saat error.
  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hint,
    required bool obscured,
    required VoidCallback onToggle,
    required ValueChanged<String> onChanged,
    required String? error,
  }) {
    final OutlineInputBorder tanpaGaris = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    );

    final OutlineInputBorder garisError = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Colors.red, width: 1.2),
    );

    final OutlineInputBorder border = error != null ? garisError : tanpaGaris;

    // Shadow lembut di sekitar kolom input
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscured,
        onChanged: onChanged,
        style: GoogleFonts.poppins(fontSize: 12),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.poppins(
            fontSize: 12,
            color: const Color(0xFFB0B8C1),
          ),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          suffixIconConstraints: const BoxConstraints(
            minWidth: 36,
            minHeight: 36,
          ),
          suffixIcon: IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            icon: Icon(
              obscured ? Icons.visibility_off : Icons.visibility,
              size: 18,
              color: const Color(0xFF71829F),
            ),
            onPressed: onToggle,
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final screenHeight = constraints.maxHeight;

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: screenHeight,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 420,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: screenHeight * 0.15),

                          Text(
                            'Kata Sandi Baru',
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: primaryBlue,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            'Buat kata sandi baru yang kuat dan mudah Anda ingat',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              height: 1.4,
                              fontWeight: FontWeight.w400,
                              color: textColor,
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Kartu tanpa stroke, hanya shadow
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 4,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kata Sandi Baru',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF4B5870),
                                  ),
                                ),
                                const SizedBox(height: 8),

                                _buildPasswordField(
                                  controller: _passwordController,
                                  hint: 'Buat password',
                                  obscured: _isPasswordObscured,
                                  error: _passwordError,
                                  onToggle: () {
                                    setState(() {
                                      _isPasswordObscured =
                                          !_isPasswordObscured;
                                    });
                                  },
                                  onChanged: (value) {
                                    setState(() {
                                      _passwordError = _validatePassword(value);

                                      // Cek ulang konfirmasi kalau sudah diisi
                                      final konfirmasi =
                                          _confirmPasswordController.text;
                                      if (konfirmasi.isNotEmpty) {
                                        _confirmError =
                                            _validateConfirm(konfirmasi);
                                      }
                                    });
                                  },
                                ),

                                const SizedBox(height: 6),

                                // Pesan error menggantikan petunjuk saat ada error
                                Text(
                                  _passwordError ??
                                      'Minimal 8 karakter, huruf besar, kecil, dan angka.',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    color: _passwordError != null
                                        ? Colors.red
                                        : const Color(0xFF71829F),
                                  ),
                                ),

                                const SizedBox(height: 16),

                                Text(
                                  'Ulangi Kata Sandi Baru',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF4B5870),
                                  ),
                                ),
                                const SizedBox(height: 8),

                                _buildPasswordField(
                                  controller: _confirmPasswordController,
                                  hint: '',
                                  obscured: _isConfirmPasswordObscured,
                                  error: _confirmError,
                                  onToggle: () {
                                    setState(() {
                                      _isConfirmPasswordObscured =
                                          !_isConfirmPasswordObscured;
                                    });
                                  },
                                  onChanged: (value) {
                                    setState(() {
                                      _confirmError = _validateConfirm(value);
                                    });
                                  },
                                ),

                                if (_confirmError != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    _confirmError!,
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      color: Colors.red,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          const SizedBox(height: 32),

                          SizedBox(
                            width: double.infinity,
                            height: 45,
                            child: ElevatedButton(
                              onPressed:
                                  _isLoading ? null : _handleResetPassword,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: orange,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      'Atur Ulang Kata Sandi',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),

                          const SizedBox(height: 30),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}