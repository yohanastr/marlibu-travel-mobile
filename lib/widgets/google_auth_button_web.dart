import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

import '../services/auth_service.dart';

class GoogleAuthButton extends StatefulWidget {
  final String label; // tidak dipakai: teks tombol ditentukan Google
  final bool loading;
  final VoidCallback onPressed; // tidak dipakai di web
  final Future<void> Function(String idToken) onIdToken;

  const GoogleAuthButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
    required this.onIdToken,
  });

  @override
  State<GoogleAuthButton> createState() => _GoogleAuthButtonState();
}

class _GoogleAuthButtonState extends State<GoogleAuthButton> {
  StreamSubscription<GoogleSignInAuthenticationEvent>? _sub;
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    try {
      await AuthService.ensureGoogleInitialized();
      if (!mounted) return;

      _sub = GoogleSignIn.instance.authenticationEvents.listen(
        _onEvent,
        onError: (Object e) => debugPrint('Google auth event error: $e'),
      );

      setState(() => _ready = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Google Sign-In gagal dimuat: $e');
    }
  }

  void _onEvent(GoogleSignInAuthenticationEvent event) {
    if (event is! GoogleSignInAuthenticationEventSignIn) return;

    final idToken = event.user.authentication.idToken;
    if (idToken == null || idToken.isEmpty) return;

    unawaited(widget.onIdToken(idToken));
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Text(
        _error!,
        style: const TextStyle(fontSize: 11, color: Colors.red),
      );
    }

    if (!_ready) {
      return const SizedBox(
        height: 40,
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    return IgnorePointer(
      ignoring: widget.loading,
      child: Opacity(
        opacity: widget.loading ? 0.5 : 1,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Center(
              child: web.renderButton(
                configuration: web.GSIButtonConfiguration(
                  type: web.GSIButtonType.standard,
                  theme: web.GSIButtonTheme.outline,
                  size: web.GSIButtonSize.large,
                  text: web.GSIButtonText.continueWith,
                  shape: web.GSIButtonShape.rectangular,
                  locale: 'id',
                  minimumWidth:
                      constraints.maxWidth.clamp(200.0, 400.0).toDouble(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}