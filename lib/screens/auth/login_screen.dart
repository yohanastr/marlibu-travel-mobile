import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import 'lupa_password_screen.dart';

class LoginScreen extends StatefulWidget {
  final Future<void> Function(Map<String, String> data)? onLogin;
  final Future<void> Function()? onGoogleSignIn;
  final VoidCallback? onForgotPasswordTap;

  const LoginScreen({
    super.key,
    this.onLogin,
    this.onGoogleSignIn,
    this.onForgotPasswordTap,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocusNode = FocusNode();

  bool _isLoading = false;
  bool _obscurePassword = true;

  bool _usernameHasError = false;
  bool _passwordHasError = false;

  static const Color primaryBlue = Color(0xFF0077CC);
  static const Color lightBlue = Color(0xFFEBF3FC);
  static const Color orange = Color(0xFFFF852D);

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  // VALIDASI INPUT

  bool _validateInputs() {
    setState(() {
      _usernameHasError = _usernameController.text.trim().isEmpty;
      _passwordHasError = _passwordController.text.isEmpty;
    });

    if (_usernameHasError || _passwordHasError) {
      String message;

      if (_usernameHasError && _passwordHasError) {
        message = 'Email/username dan kata sandi wajib diisi';
      } else if (_usernameHasError) {
        message = 'Email atau username wajib diisi';
      } else {
        message = 'Kata sandi wajib diisi';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.poppins(fontSize: 12),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );

      return false;
    }

    return true;
  }

  // PROSES LOGIN

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();

    if (!_validateInputs()) return;

    setState(() => _isLoading = true);

    try {
      if (widget.onLogin != null) {
        await widget.onLogin!({
          'username': _usernameController.text.trim(),
          'password': _passwordController.text,
        });
      } else {
        final auth = context.read<AuthProvider>();
        final ok = await auth.login(
          _usernameController.text.trim(),
          _passwordController.text,
        );

        if (!mounted) return;

        if (ok) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/main',
            (route) => false,
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(auth.errorMessage ?? 'Login gagal'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login gagal: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // LOGIN GOOGLE

  Future<void> _handleGoogleSignIn() async {
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      if (widget.onGoogleSignIn != null) {
        await widget.onGoogleSignIn!();
      } else {
        final auth = context.read<AuthProvider>();
        final ok = await auth.loginWithGoogle();

        if (!mounted) return;

        if (ok) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/main',
            (route) => false,
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(auth.errorMessage ?? 'Login Google gagal'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login Google gagal: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // INPUT FIELD

  Widget _buildInput({
    required String label,
    required TextEditingController controller,
    required bool hasError,
    required ValueChanged<String> onChanged,
    String? hint,
    bool obscureText = false,
    VoidCallback? onVisibilityToggle,
    TextInputAction textInputAction = TextInputAction.next,
    FocusNode? focusNode,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        // Shadow lembut di sekitar kolom input
        Container(
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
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
            focusNode: focusNode,
            obscureText: obscureText,
            textInputAction: textInputAction,
            onChanged: onChanged,
            onSubmitted: textInputAction == TextInputAction.next
                ? (_) => _passwordFocusNode.requestFocus()
                : (_) => _handleLogin(),
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              color: Colors.black87,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.poppins(
                fontSize: 11.5,
                color: Colors.grey.shade600,
              ),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              suffixIcon: onVisibilityToggle == null
                  ? null
                  : IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 35,
                        height: 35,
                      ),
                      icon: Icon(
                        obscureText
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 17,
                        color: Colors.grey.shade700,
                      ),
                      onPressed: onVisibilityToggle,
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: Colors.grey.shade400,
                  width: 1.0,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: hasError ? AppColors.error : Colors.grey.shade400,
                  width: 1.0,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: hasError ? AppColors.error : primaryBlue,
                  width: 1.2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // TOMBOL GOOGLE

  Widget _googleButton() {
    return Container(
      width: double.infinity,
      height: 40,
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
      child: OutlinedButton(
        onPressed: _isLoading ? null : _handleGoogleSignIn,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          side: BorderSide(
            color: Colors.grey.shade400,
            width: 1.0,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: EdgeInsets.zero,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'G',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4285F4),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Masuk dengan Google',
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // LINK REGISTER

  Widget _registerLink() {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Belum punya akun? ',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: Colors.grey.shade700,
            ),
          ),
          GestureDetector(
            onTap: _isLoading
                ? null
                : () => Navigator.pushReplacementNamed(
                      context,
                      '/register',
                    ),
            child: Text(
              'Daftar di sini',
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: primaryBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // HALAMAN LOGIN

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double contentWidth =
                (constraints.maxWidth * 0.78).clamp(250.0, 360.0);

            final double sidePadding =
                ((constraints.maxWidth - contentWidth) / 2)
                    .clamp(0.0, 999.0);

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: SizedBox(
                  width: constraints.maxWidth,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sidePadding,
                      vertical: 14,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // LOGO MARLIBU
                        Center(
                          child: Image.asset(
                            'assets/images/marlibu_logo.png',
                            height: 70,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // CARD LOGIN
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(
                            16,
                            14,
                            16,
                            14,
                          ),
                          decoration: BoxDecoration(
                            color: lightBlue,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: primaryBlue.withValues(alpha: 0.20),
                              width: 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // EMAIL / USERNAME
                              _buildInput(
                                label: 'Email / Username',
                                controller: _usernameController,
                                hasError: _usernameHasError,
                                hint: 'Masukkan email atau username',
                                onChanged: (value) {
                                  if (value.trim().isNotEmpty &&
                                      _usernameHasError) {
                                    setState(
                                      () => _usernameHasError = false,
                                    );
                                  }
                                },
                              ),

                              const SizedBox(height: 8),

                              // KATA SANDI
                              _buildInput(
                                label: 'Kata Sandi',
                                controller: _passwordController,
                                hasError: _passwordHasError,
                                hint: 'Masukkan kata sandi',
                                obscureText: _obscurePassword,
                                focusNode: _passwordFocusNode,
                                textInputAction: TextInputAction.done,
                                onChanged: (value) {
                                  if (value.isNotEmpty && _passwordHasError) {
                                    setState(
                                      () => _passwordHasError = false,
                                    );
                                  }
                                },
                                onVisibilityToggle: () {
                                  setState(
                                    () => _obscurePassword =
                                        !_obscurePassword,
                                  );
                                },
                              ),

                              const SizedBox(height: 7),

                              // LUPA KATA SANDI
                              Align(
                                alignment: Alignment.centerRight,
                                child: GestureDetector(
                                  onTap: () {
                                    if (widget.onForgotPasswordTap != null) {
                                      widget.onForgotPasswordTap!();
                                    } else {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const LupaPasswordScreen(),
                                        ),
                                      );
                                    }
                                  },
                                  child: Text(
                                    'Lupa kata sandi?',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey.shade700,
                                      decoration: TextDecoration.underline,
                                      decorationColor: Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 14),

                              // TOMBOL MASUK
                              SizedBox(
                                width: double.infinity,
                                height: 40,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _handleLogin,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: orange,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor:
                                        orange.withValues(alpha: 0.6),
                                    elevation: 4,
                                    shadowColor:
                                        orange.withValues(alpha: 0.45),
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(
                                          'Masuk',
                                          style: GoogleFonts.poppins(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                ),
                              ),

                              const SizedBox(height: 8),

                              // PEMBATAS ATAU
                              Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    child: Text(
                                      'ATAU',
                                      style: GoogleFonts.poppins(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 8),

                              // LOGIN GOOGLE
                              _googleButton(),

                              const SizedBox(height: 10),

                              // LINK REGISTER
                              _registerLink(),
                            ],
                          ),
                        ),
                      ],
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