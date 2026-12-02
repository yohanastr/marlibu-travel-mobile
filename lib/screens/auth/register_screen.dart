import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  final Future<void> Function(Map<String, String> data)? onRegister;
  final Future<void> Function()? onGoogleSignIn;
  final VoidCallback? onLoginTap;

  const RegisterScreen({
    super.key,
    this.onRegister,
    this.onGoogleSignIn,
    this.onLoginTap,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Palet warna, disamakan dengan HomeScreen
  static const Color _biru = Color(0xFF0077CC);
  static const Color _biruMuda = Color(0xFFEBF3FC);
  static const Color _oranye = Color(0xFFFF852D);

  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _loading = false;
  bool _submitted = false;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  TextStyle get labelStyle => GoogleFonts.poppins(
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        color: Colors.black87,
      );

  String? requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Wajib diisi';
    }
    return null;
  }

  String? usernameValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Wajib diisi';
    }

    if (!RegExp(r'^[a-zA-Z0-9._]{3,30}$').hasMatch(value.trim())) {
      return 'Username tidak valid';
    }

    return null;
  }

  String? emailValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Wajib diisi';
    }

    if (!RegExp(r'^[a-zA-Z0-9._%+-]+@gmail\.com$').hasMatch(value.trim())) {
      return 'Email tidak valid';
    }

    return null;
  }

  String? passwordValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Wajib diisi';
    }

    if (value.length < 8 ||
        !RegExp(r'[A-Z]').hasMatch(value) ||
        !RegExp(r'[a-z]').hasMatch(value) ||
        !RegExp(r'[0-9]').hasMatch(value)) {
      return 'Password tidak memenuhi kriteria';
    }

    return null;
  }

  String? confirmValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Wajib diisi';
    }

    if (value != _password.text) {
      return 'Password tidak sama';
    }

    return null;
  }

  InputDecoration decoration({
    String? hint,
    Widget? suffix,
  }) {
    return InputDecoration(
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
      suffixIcon: suffix,
      suffixIconConstraints: const BoxConstraints(
        minWidth: 35,
        minHeight: 35,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: Colors.grey.shade400,
          width: 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: _biru,
          width: 1.2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.error,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.error,
          width: 1.2,
        ),
      ),
      errorStyle: const TextStyle(
        fontSize: 0,
        height: 0,
      ),
    );
  }

  Widget buildField({
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validator,
    required String hint,
    String? helper,
    TextInputType keyboard = TextInputType.text,
    bool obscure = false,
    VoidCallback? toggle,
  }) {
    final invalid = _submitted && validator(controller.text) != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: labelStyle),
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
          child: TextFormField(
            controller: controller,
            keyboardType: keyboard,
            obscureText: obscure,
            validator: validator,
            onChanged: (_) {
              if (_submitted) {
                setState(() {});
              }
            },
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              color: Colors.black87,
            ),
            decoration: decoration(
              hint: hint,
              suffix: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (invalid)
                    const Icon(
                      Icons.error_outline,
                      color: AppColors.error,
                      size: 17,
                    ),
                  if (toggle != null)
                    IconButton(
                      onPressed: toggle,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 35,
                        height: 35,
                      ),
                      visualDensity: VisualDensity.compact,
                      splashRadius: 16,
                      icon: Icon(
                        obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 17,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  if (invalid && toggle == null) const SizedBox(width: 8),
                ],
              ),
            ),
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 3),
          Text(
            helper,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> goToLogin() async {
    if (widget.onLoginTap != null) {
      widget.onLoginTap!();
      return;
    }

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  Future<void> handleRegister() async {
    FocusScope.of(context).unfocus();

    setState(() => _submitted = true);

    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      if (widget.onRegister != null) {
        await widget.onRegister!({
          'name': _name.text.trim(),
          'username': _username.text.trim(),
          'email': _email.text.trim(),
          'password': _password.text,
          'password_confirmation': _confirm.text,
        });
      } else {
        final auth = context.read<AuthProvider>();
        final ok = await auth.register(
          name: _name.text.trim(),
          username: _username.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
        );

        if (!mounted) return;

        if (!ok) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(auth.errorMessage ?? 'Registrasi gagal'),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }

        // Backend mengembalikan token, jadi user langsung masuk.
        Navigator.pushNamedAndRemoveUntil(context, '/main', (route) => false);
        return;
      }

      if (!mounted) return;
      await goToLogin();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Registrasi gagal: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> handleGoogleSignIn() async {
    // Kalau parent memberi callback sendiri, pakai itu.
    if (widget.onGoogleSignIn != null) {
      try {
        await widget.onGoogleSignIn!();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Google Sign-In gagal: $e')),
        );
      }
      return;
    }

    // Default: login/daftar lewat AuthProvider (sama seperti di LoginScreen).
    final auth = context.read<AuthProvider>();

    setState(() => _loading = true);
    final ok = await auth.loginWithGoogle();

    if (!mounted) return;
    setState(() => _loading = false);

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Google Sign-In gagal'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    Navigator.pushNamedAndRemoveUntil(context, '/main', (route) => false);
  }

  Widget googleButton() {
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
        onPressed: _loading ? null : handleGoogleSignIn,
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
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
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
            Flexible(
              child: Text(
                'Daftar dengan Google',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      // true: body menyesuaikan diri saat keyboard muncul,
      // sehingga field yang sedang diisi tidak tertutup keyboard.
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Lebar konten disamakan dengan card di LoginScreen
            // (78% lebar layar, minimal 250, maksimal 360).
            final double contentWidth =
                (constraints.maxWidth * 0.78).clamp(250.0, 360.0);
            final double sidePadding =
                ((constraints.maxWidth - contentWidth) / 2).clamp(0.0, 999.0);

            const double verticalPadding = 14;

            return SingleChildScrollView(
              // Keyboard menutup saat layar digeser
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: sidePadding,
                vertical: verticalPadding,
              ),
              child: ConstrainedBox(
                // Kalau keyboard tertutup dan isi muat, tetap di tengah layar.
                // Kalau keyboard terbuka, isi bisa di-scroll.
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - (verticalPadding * 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. JUDUL & SUBJUDUL
                    Text(
                      'Daftar Akun',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Bergabung dengan Marlibu dan rencanakan liburanmu',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 2. LOGO DI TENGAH (tinggi sama dengan logo di Home)
                    Center(
                      child: Image.asset(
                        'assets/images/marlibu_logo.png',
                        height: 60,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 3. CARD FORM BIRU MUDA (gaya kartu promo di Home)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      decoration: BoxDecoration(
                        color: _biruMuda,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _biru.withValues(alpha: 0.20),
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
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            buildField(
                              label: 'Nama Lengkap',
                              controller: _name,
                              hint: 'Masukkan nama lengkap',
                              validator: requiredValidator,
                            ),
                            const SizedBox(height: 8),

                            buildField(
                              label: 'Username',
                              controller: _username,
                              hint: 'Buat username',
                              validator: usernameValidator,
                              helper:
                                  'Huruf, angka, titik, underscore. Minimal 3 karakter.',
                            ),
                            const SizedBox(height: 8),

                            buildField(
                              label: 'Email',
                              controller: _email,
                              hint: 'contoh@gmail.com',
                              keyboard: TextInputType.emailAddress,
                              validator: emailValidator,
                            ),
                            const SizedBox(height: 8),

                            buildField(
                              label: 'Password',
                              controller: _password,
                              hint: 'Buat password',
                              obscure: _hidePassword,
                              validator: passwordValidator,
                              helper:
                                  'Minimal 8 karakter, huruf besar, kecil, dan angka.',
                              toggle: () => setState(
                                () => _hidePassword = !_hidePassword,
                              ),
                            ),
                            const SizedBox(height: 8),

                            buildField(
                              label: 'Konfirmasi Password',
                              controller: _confirm,
                              hint: 'Ulangi password',
                              obscure: _hideConfirm,
                              validator: confirmValidator,
                              helper: 'Masukkan kembali password yang sama.',
                              toggle: () => setState(
                                () => _hideConfirm = !_hideConfirm,
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Tombol oranye (sama dengan "Cari Keberangkatan")
                            SizedBox(
                              width: double.infinity,
                              height: 40,
                              child: ElevatedButton(
                                onPressed: _loading ? null : handleRegister,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _oranye,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor:
                                      _oranye.withValues(alpha: 0.6),
                                  elevation: 4,
                                  shadowColor: _oranye.withValues(alpha: 0.45),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: _loading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        'Daftar Sekarang',
                                        style: GoogleFonts.poppins(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 8),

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

                            googleButton(),
                            const SizedBox(height: 10),

                            Center(
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Sudah punya akun? ',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: goToLogin,
                                    child: Text(
                                      'Masuk di sini',
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: _biru,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}