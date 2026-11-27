import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_constants.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';

enum _SplashState { checking, landing, error }

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  _SplashState _state = _SplashState.checking;

  late final AnimationController _fadeCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final Animation<double> _fadeAnim = CurvedAnimation(
    parent: _fadeCtrl,
    curve: Curves.easeOut,
  );

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
    _init();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(ApiConstants.tokenKey);

      // Tidak ada token → langsung tampilkan landing
      if (token == null || token.isEmpty) {
        _showLanding();
        return;
      }

      // Ada token — verifikasi ke GET /user (dengan timeout agar tidak menggantung)
      final res = await ApiService.instance
          .get<User>(
            ApiConstants.user,
            dataParser: (v) => User.fromJson(
              v == null ? {} : Map<String, dynamic>.from(v as Map),
            ),
          )
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (res.statusCode == 200 && res.success && res.data != null) {
        // Set user ke AuthProvider agar seluruh app tahu siapa yang login.
        // setTokenFromSplash juga mematikan flag `initializing`.
        context.read<AuthProvider>()
          ..updateUser(res.data!)
          ..setTokenFromSplash(token);
        context.go('/home');
      } else if (res.statusCode == 401) {
        await ApiService.instance.clearToken();
        _showLanding();
      } else {
        _showError();
      }
    } catch (e, st) {
      debugPrint('Splash error: $e\n$st');
      _showError();
    }
  }

  void _showLanding() {
    if (!mounted) return;
    // Penting: matikan `initializing` supaya router tidak memaksa balik ke /splash
    context.read<AuthProvider>().finishInitializing();
    setState(() => _state = _SplashState.landing);
    _fadeCtrl.forward(from: 0);
  }

  void _showError() {
    if (!mounted) return;
    // Penting: supaya tombol "Lanjutkan tanpa akun" bisa pindah ke /login
    context.read<AuthProvider>().finishInitializing();
    setState(() => _state = _SplashState.error);
    _fadeCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Latar foto ───────────────────────────────────────────────────
          Image.asset(
            'assets/images/bg_semeru.jpg',
            fit: BoxFit.cover,
          ),

          // ── Gradasi gelap dari bawah ─────────────────────────────────────
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  const Color(0xFF14342A).withValues(alpha: 0.55),
                  const Color(0xFF14342A).withValues(alpha: 0.92),
                  const Color(0xFF14342A),
                ],
                stops: const [0.0, 0.35, 0.65, 1.0],
              ),
            ),
          ),

          // ── Konten ───────────────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),

                  Text(
                    'PENDAKI NUSANTARA',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.7),
                          letterSpacing: 3.5,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    'Temukan puncak,\nrencanakan\npendakianmu.',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    'Catat gunung yang sudah kamu taklukkan\n'
                    'dan rencanakan petualangan berikutnya.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.75),
                          height: 1.55,
                        ),
                  ),

                  const SizedBox(height: 48),

                  // CTA — fade in saat state berubah dari checking
                  FadeTransition(
                    opacity: _state == _SplashState.checking
                        ? const AlwaysStoppedAnimation(1.0)
                        : _fadeAnim,
                    child: _buildCta(context),
                  ),

                  const SizedBox(height: 36),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCta(BuildContext context) {
    switch (_state) {
      case _SplashState.checking:
        return const _CheckingWidget();

      case _SplashState.error:
        return _ErrorWidget(
          onRetry: () {
            setState(() => _state = _SplashState.checking);
            _init();
          },
          onLogin: () => context.go('/login'),
        );

      case _SplashState.landing:
        return _LandingButtons(
          onStart: () => context.go('/register'), // ← Daftar dulu
          onLogin: () => context.go('/login'), // ← Sudah punya akun
        );
    }
  }
}

// ── Sub-widgets ──────────────────────────────────────────────────────────────

class _CheckingWidget extends StatelessWidget {
  const _CheckingWidget();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2.5,
          ),
        ),
        SizedBox(width: 14),
        Text(
          'Memeriksa sesi...',
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
      ],
    );
  }
}

class _LandingButtons extends StatelessWidget {
  const _LandingButtons({
    required this.onStart,
    required this.onLogin,
  });
  final VoidCallback onStart;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tombol utama — putih solid
        _SplashButton(
          label: 'Mulai Sekarang',
          onPressed: onStart,
        ),
        const SizedBox(height: 16),

        // Link sekunder
        GestureDetector(
          onTap: onLogin,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                text: 'Sudah punya akun? ',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontFamily: 'Poppins',
                ),
                children: [
                  TextSpan(
                    text: 'Masuk',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.95),
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Poppins',
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.white54,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorWidget extends StatelessWidget {
  const _ErrorWidget({
    required this.onRetry,
    required this.onLogin,
  });
  final VoidCallback onRetry;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.white60, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Tidak bisa terhubung ke server.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _SplashButton(
          label: 'Coba Lagi',
          onPressed: onRetry,
        ),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: onLogin,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Lanjutkan tanpa akun',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 13,
                decoration: TextDecoration.underline,
                decorationColor: Colors.white38,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tombol pill putih solid — dipakai di SplashScreen.
class _SplashButton extends StatelessWidget {
  const _SplashButton({
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF14342A),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
        child: Text(label),
      ),
    );
  }
}