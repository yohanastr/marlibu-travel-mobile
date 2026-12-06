import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/auth_service.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;
  final VoidCallback? onVerify;
  final void Function(String resetToken)? onVerifiedWithToken;
  final VoidCallback? onResend;

  const OtpVerificationScreen({
    super.key,
    required this.email,
    this.onVerify,
    this.onVerifiedWithToken,
    this.onResend,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  static const Color primaryBlue = Color(0xFF0874B9);
  static const Color orange = Color(0xFFFF914D);
  static const Color textColor = Color(0xFF71829F);

  final _authService = AuthService();
  final List<TextEditingController> _controllers =
      List.generate(4, (_) => TextEditingController());

  // Backspace di kotak kosong -> mundur ke kotak sebelumnya
  late final List<FocusNode> _focusNodes = List.generate(4, (i) {
    return FocusNode(
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace &&
            _controllers[i].text.isEmpty &&
            i > 0) {
          _controllers[i - 1].clear();
          _focusNodes[i - 1].requestFocus();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
    );
  });

  Timer? _timer;
  int _start = 59;
  bool _canResend = false;
  bool _isVerifying = false;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
    for (var node in _focusNodes) {
      node.addListener(() {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _start = 59;
    _canResend = false;
    if (mounted) setState(() {});

    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_start == 0) {
        setState(() {
          timer.cancel();
          _canResend = true;
        });
      } else {
        setState(() {
          _start--;
        });
      }
    });
  }

  void _clearFields() {
    for (final c in _controllers) {
      c.clear();
    }
  }

  void _focusFirstField() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes[0].requestFocus();
    });
  }

  Future<void> _handleResend() async {
    if (!_canResend || _isVerifying || _isResending) return;

    if (widget.onResend != null) {
      widget.onResend!();
      _startTimer();
      return;
    }

    setState(() => _isResending = true);

    try {
      final result = await _authService.sendForgotPasswordOtp(widget.email);
      if (!mounted) return;

      if (result['success'] == true) {
        _clearFields();
        _focusFirstField();
        _startTimer();

        final devOtp = result['data']?['dev_otp'];
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 8),
            content: Text(
              devOtp != null
                  ? 'Kode OTP baru dikirim: $devOtp'
                  : 'Kode OTP baru telah dikirim.',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Gagal mengirim ulang OTP'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  Future<void> _submitOtp() async {
    final otp = _controllers.map((c) => c.text.trim()).join();
    if (otp.length < 4 || _isVerifying) return;

    setState(() => _isVerifying = true);

    bool success = false;
    String? errorMessage;
    String resetToken = '';

    try {
      final result = await _authService.verifyForgotPasswordOtp(
        email: widget.email,
        otp: otp,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        success = true;
        resetToken = result['data']?['resetToken']?.toString() ?? '';
      } else {
        errorMessage = result['message']?.toString() ?? 'Kode OTP salah';
      }
    } catch (e) {
      errorMessage = 'Terjadi kesalahan: $e';
    }

    if (!mounted) return;

    // Matikan loading DULU, supaya kotak OTP aktif lagi sebelum diberi fokus
    setState(() => _isVerifying = false);

    if (success) {
      if (widget.onVerifiedWithToken != null) {
        widget.onVerifiedWithToken!(resetToken);
      } else if (widget.onVerify != null) {
        widget.onVerify!();
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage ?? 'Kode OTP salah')),
      );
      _clearFields();
      _focusFirstField();
    }
  }

  void _onOtpChanged(String value, int index) {
    if (value.isNotEmpty) {
      if (index < 3) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
        _submitOtp();
      }
    } else {
      if (index > 0) {
        _focusNodes[index - 1].requestFocus();
      }
    }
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
                            'Verifikasi OTP',
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: primaryBlue,
                            ),
                          ),

                          const SizedBox(height: 8),

                          RichText(
                            text: TextSpan(
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                height: 1.5,
                                fontWeight: FontWeight.w400,
                                color: textColor,
                              ),
                              children: [
                                const TextSpan(
                                  text:
                                      'Kami telah mengirimkan 4-digit kode keamanan ke email ',
                                ),
                                TextSpan(
                                  text: widget.email,
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF4B5870),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 32),

                          // Kotak OTP tanpa stroke: kotak aktif/terisi ditandai
                          // lewat shadow bernuansa biru.
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(4, (index) {
                              final bool isActive =
                                  _focusNodes[index].hasFocus ||
                                      _controllers[index].text.isNotEmpty;

                              return Container(
                                width: 55,
                                height: 65,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: isActive
                                          ? primaryBlue.withValues(alpha: 0.28)
                                          : Colors.black.withValues(alpha: 0.10),
                                      blurRadius: isActive ? 10 : 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: TextFormField(
                                    controller: _controllers[index],
                                    focusNode: _focusNodes[index],
                                    enabled: !_isVerifying,
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    maxLength: 1,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    style: GoogleFonts.poppins(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: primaryBlue,
                                    ),
                                    decoration: const InputDecoration(
                                      counterText: '',
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                    ),
                                    onChanged: (value) =>
                                        _onOtpChanged(value, index),
                                  ),
                                ),
                              );
                            }),
                          ),

                          if (_isVerifying) ...[
                            const SizedBox(height: 20),
                            const Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: primaryBlue,
                                  strokeWidth: 2.2,
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 32),

                          Center(
                            child: GestureDetector(
                              onTap: _handleResend,
                              child: RichText(
                                text: TextSpan(
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: textColor,
                                  ),
                                  children: [
                                    const TextSpan(
                                        text: 'Belum menerima kode? '),
                                    TextSpan(
                                      text: _canResend
                                          ? 'Kirim ulang'
                                          : 'Kirim ulang (${_start}s)',
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.bold,
                                        color:
                                            _canResend ? primaryBlue : orange,
                                      ),
                                    ),
                                  ],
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