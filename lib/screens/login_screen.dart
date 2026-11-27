import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/device_info.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;

  /// 'email' | null
  String? _loadingMode;

  /// Errors 422 per field — ditampilkan langsung di bawah input.
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ── Login email/password ───────────────────────────────────────────────

  Future<void> _submit() async {
    setState(() => _fieldErrors = {});

    // FIX: jangan pakai `!` — currentState bisa null jika Form belum terpasang.
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    setState(() => _loadingMode = 'email');

    final deviceName = await getDeviceName();
    final res = await ApiService.instance.post<Map<String, dynamic>>(
      ApiConstants.login,
      body: {
        'email': _emailCtrl.text.trim(),
        'password': _passCtrl.text,
        'device_name': deviceName,
      },
      dataParser: (v) => Map<String, dynamic>.from(v as Map),
    );

    if (!mounted) return;
    setState(() => _loadingMode = null);

    if (res.statusCode == 200 && res.success && res.data != null) {
      await _onLoginSuccess(res.data!);
    } else if (res.statusCode == 422) {
      setState(() {
        _fieldErrors = res.errors.map(
          (k, v) => MapEntry(k, v.isNotEmpty ? v.first : 'Tidak valid'),
        );
      });
      // Revalidate agar border merah tampil pada field yang error.
      _formKey.currentState?.validate();
    } else if (res.statusCode == 401) {
      _snack(res.message ?? 'Email atau kata sandi salah');
    } else {
      _snack(res.message ?? 'Tidak bisa terhubung ke server');
    }
  }

  // ── Login Google (belum aktif) ─────────────────────────────────────────
  // Fungsi akan diaktifkan setelah endpoint backend siap.
  // Tombol tetap tampil tapi disabled.

  // ── Setelah response login berhasil ────────────────────────────────────

  Future<void> _onLoginSuccess(Map<String, dynamic> data) async {
    final token = data['token'] as String?;
    final rawUser = data['user'];

    if (token == null || rawUser is! Map) {
      _snack('Response server tidak valid. Hubungi developer.');
      return;
    }

    // Simpan token ke SharedPreferences
    await ApiService.instance.saveToken(token);

    if (mounted) {
      final user = User.fromJson(Map<String, dynamic>.from(rawUser));
      // Set token DAN user ke AuthProvider agar isLoggedIn = true
      // sehingga GoRouter redirect mengizinkan masuk ke /home
      context.read<AuthProvider>()
        ..setTokenFromSplash(token)
        ..updateUser(user);
      context.go('/home');
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── Validasi ────────────────────────────────────────────────────────────

  String? _validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
      return 'Format email tidak valid';
    }
    // Tampilkan border error jika server mengembalikan error 422 untuk email
    if (_fieldErrors.containsKey('email')) return '';
    return null;
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Kata sandi wajib diisi';
    if (_fieldErrors.containsKey('password')) return '';
    return null;
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final loading = _loadingMode != null;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: LayoutBuilder(
        builder: (ctx, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              children: [
                _Header(
                  height: (constraints.maxHeight * 0.42)
                      .clamp(280.0, 360.0)
                      .toDouble(),
                ),
                _FormCard(
                  formKey: _formKey, // FIX: key diteruskan ke Form
                  emailCtrl: _emailCtrl,
                  passCtrl: _passCtrl,
                  obscure: _obscure,
                  onToggleObscure: () => setState(() => _obscure = !_obscure),
                  loading: loading,
                  loadingMode: _loadingMode,
                  fieldErrors: _fieldErrors,
                  validateEmail: _validateEmail,
                  validatePassword: _validatePassword,
                  onSubmit: loading ? null : _submit,
                  onGoogle: null, // belum aktif
                  onForgotPassword: loading ? null : () => context.push('/forgot-password'),
                  onRegister: loading ? null : () => context.push('/register'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Header (foto + gradasi + judul) ─────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({this.height = 300});
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bg_semeru.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(0, 0.38),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x660B1B25),
                  Color(0x120B1B25),
                  Color(0x000B1B25),
                  Color(0x550B1B25),
                ],
                stops: [0, 0.4, 0.68, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'PENDAKI NUSANTARA',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.6,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Selamat datang\nkembali',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                          shadows: const [
                            Shadow(
                              color: Color(0x66000000),
                              blurRadius: 12,
                              offset: Offset(0, 2),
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
    );
  }
}

// ── Kartu form ───────────────────────────────────────────────────────────────

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.formKey,
    required this.emailCtrl,
    required this.passCtrl,
    required this.obscure,
    required this.onToggleObscure,
    required this.loading,
    required this.loadingMode,
    required this.fieldErrors,
    required this.validateEmail,
    required this.validatePassword,
    required this.onSubmit,
    required this.onGoogle,
    required this.onForgotPassword,
    required this.onRegister,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailCtrl;
  final TextEditingController passCtrl;
  final bool obscure;
  final VoidCallback onToggleObscure;
  final bool loading;
  final String? loadingMode;
  final Map<String, String> fieldErrors;
  final String? Function(String?)? validateEmail;
  final String? Function(String?)? validatePassword;
  final VoidCallback? onSubmit;
  final VoidCallback? onGoogle;
  final VoidCallback? onForgotPassword;
  final VoidCallback? onRegister;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -36),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.card),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          // FIX: Form membungkus semua field + tombol, dengan key = formKey
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Email ─────────────────────────────────────────────
                _InputField(
                  controller: emailCtrl,
                  label: 'Email',
                  hint: 'name@example.com',
                  keyboardType: TextInputType.emailAddress,
                  autofillHint: AutofillHints.email,
                  prefixIcon: Icons.mail_outline_rounded,
                  validator: validateEmail,
                  serverError: fieldErrors['email'],
                ),
                const SizedBox(height: 18),

                // ── Kata sandi ────────────────────────────────────────
                _InputField(
                  controller: passCtrl,
                  label: 'Kata sandi',
                  hint: '••••••••',
                  autofillHint: AutofillHints.password,
                  prefixIcon: Icons.lock_outline_rounded,
                  validator: validatePassword,
                  serverError: fieldErrors['password'],
                  obscureText: obscure,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: fieldErrors.containsKey('password')
                          ? AppColors.error
                          : AppColors.sage,
                    ),
                    onPressed: onToggleObscure,
                  ),
                ),
                const SizedBox(height: 28),

                // ── Tombol Masuk ──────────────────────────────────────
                _SubmitButton(
                  onPressed: onSubmit,
                  loading: loadingMode == 'email',
                ),
                const SizedBox(height: 22),

                // ── Pemisah ───────────────────────────────────────────
                _OrDivider(),
                const SizedBox(height: 22),

                // ── Tombol Google ─────────────────────────────────────
                _GoogleButton(
                  onPressed: onGoogle,
                  loading: loadingMode == 'google',
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: onForgotPassword,
                    child: const Text('Lupa kata sandi?'),
                  ),
                ),
                const SizedBox(height: 8),

                // ── Link daftar ───────────────────────────────────────
                _RegisterLink(onTap: onRegister),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Komponen form ─────────────────────────────────────────────────────────────

class _InputField extends StatelessWidget {
  const _InputField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.prefixIcon,
    this.keyboardType,
    this.autofillHint,
    this.validator,
    this.serverError,
    this.obscureText = false,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData prefixIcon;
  final TextInputType? keyboardType;
  final String? autofillHint;
  final String? Function(String?)? validator;
  final String? serverError;
  final bool obscureText;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    final hasServerError = serverError != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          autofillHints: autofillHint != null ? [autofillHint!] : null,
          validator: validator,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            prefixIcon: Icon(prefixIcon, size: 20),
            suffixIcon: suffixIcon,
            // Ketika ada error server: tampilkan border merah tapi
            // errorText kosong — pesan ditampilkan manual di bawah.
            errorText: hasServerError ? '' : null,
            errorStyle: const TextStyle(height: 0, fontSize: 0),
          ),
        ),
        if (hasServerError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(Icons.error_outline_rounded,
                      size: 13, color: AppColors.error),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    serverError!,
                    style:
                        const TextStyle(color: AppColors.error, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({required this.onPressed, this.loading = false});
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.charcoal,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.charcoal.withValues(alpha: 0.55),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : const Text(
                'Masuk',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.sage)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'atau',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.charcoal.withValues(alpha: 0.45),
            ),
          ),
        ),
        const Expanded(child: Divider(color: AppColors.sage)),
      ],
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed, this.loading = false});
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.charcoal,
          disabledForegroundColor: AppColors.charcoal.withValues(alpha: 0.5),
          side: const BorderSide(color: AppColors.sage),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        child: loading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.charcoal.withValues(alpha: 0.7),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _GoogleLogo(),
                  const SizedBox(width: 10),
                  const Text(
                    'Masuk dengan Google',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.charcoal,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Logo G Google dalam 4 warna menggunakan CustomPainter.
/// Tidak butuh aset gambar atau akses internet.
class _GoogleLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final r = w / 2;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.145
      ..strokeCap = StrokeCap.round;

    final arcRect = Rect.fromCircle(center: Offset(cx, cy), radius: r * 0.78);

    // Merah (kanan atas)
    paint.color = const Color(0xFFDB4437);
    canvas.drawArc(arcRect, -1.1, 2.0, false, paint);

    // Kuning (kanan bawah)
    paint.color = const Color(0xFFF4B400);
    canvas.drawArc(arcRect, 0.9, 0.85, false, paint);

    // Hijau (bawah ke kiri)
    paint.color = const Color(0xFF0F9D58);
    canvas.drawArc(arcRect, 1.75, 1.6, false, paint);

    // Biru (kiri ke atas)
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(arcRect, 3.35, 1.0, false, paint);

    // Garis horizontal "G" (bar tengah)
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.145
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF4285F4);
    canvas.drawLine(
      Offset(cx, cy),
      Offset(cx + r * 0.78, cy),
      paint,
    );
  }

  @override
  bool shouldRepaint(_GoogleLogoPainter old) => false;
}

class _RegisterLink extends StatelessWidget {
  const _RegisterLink({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            text: 'Belum punya akun? ',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.charcoal.withValues(alpha: 0.7),
                ),
            children: const [
              TextSpan(
                text: 'Daftar',
                style: TextStyle(
                  color: AppColors.green,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.green,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
