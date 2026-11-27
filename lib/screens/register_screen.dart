import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/device_info.dart';
import '../widgets/mountain_illustration.dart';
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _obscure = true;
  bool _obscureConfirm = true;
  bool _loading = false;

  /// Errors 422 per field dari Laravel
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _fieldErrors = {});
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    final deviceName = await getDeviceName();
    final res = await ApiService.instance.post<Map<String, dynamic>>(
      ApiConstants.register,
      body: {
        'name': _nameCtrl.text.trim(),
        'username': _usernameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'password': _passCtrl.text,
        'password_confirmation': _confirmCtrl.text,
        'device_name': deviceName,
      },
      dataParser: (v) => Map<String, dynamic>.from(v as Map),
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (res.statusCode == 201 || (res.statusCode == 200 && res.success)) {
      if (res.data != null) {
        await _onRegisterSuccess(res.data!);
      } else {
        // Register berhasil tapi tidak ada token — arahkan ke login
        _snack(res.message ?? 'Akun berhasil dibuat. Silakan masuk.');
        context.go('/login');
      }
    } else if (res.statusCode == 422) {
      setState(() {
        _fieldErrors = res.errors.map(
          (k, v) => MapEntry(k, v.isNotEmpty ? v.first : 'Tidak valid'),
        );
      });
      _formKey.currentState!.validate();
    } else {
      _snack(res.message ?? 'Tidak bisa terhubung ke server');
    }
  }

  Future<void> _onRegisterSuccess(Map<String, dynamic> data) async {
    final token = data['token'] as String?;
    final rawUser = data['user'];

    if (token == null || rawUser is! Map) {
      // Backend tidak kirim token — langsung ke login
      _snack('Akun berhasil dibuat. Silakan masuk.');
      if (mounted) context.go('/login');
      return;
    }

    await ApiService.instance.saveToken(token);

    if (mounted) {
      final user = User.fromJson(Map<String, dynamic>.from(rawUser));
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

  // ── Validasi ───────────────────────────────────────────────────────────

  String? _validateName(String? v) {
    if (v == null || v.trim().isEmpty) return 'Nama wajib diisi';
    if (_fieldErrors.containsKey('name')) return '';
    return null;
  }

  String? _validateUsername(String? v) {
    if (v == null || v.trim().isEmpty) return 'Username wajib diisi';
    if (_fieldErrors.containsKey('username')) return '';
    return null;
  }

  String? _validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
      return 'Format email tidak valid';
    }
    if (_fieldErrors.containsKey('email')) return '';
    return null;
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Password wajib diisi';
    if (v.length < 8) return 'Minimal 8 karakter';
    if (_fieldErrors.containsKey('password')) return '';
    return null;
  }

  String? _validateConfirm(String? v) {
    if (v != _passCtrl.text) return 'Password tidak cocok';
    return null;
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0EBE0),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Header ilustrasi ──────────────────────────────────────
            MountainIllustration(
              height: 200,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        onPressed: () => context.go('/login'),
                        tooltip: 'Kembali ke masuk',
                        icon: const Icon(Icons.arrow_back_rounded,
                            color: Colors.white),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Buat akun baru',
                            style: Theme.of(context)
                                .textTheme
                                .headlineLarge
                                ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Form card ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Field(controller: _nameCtrl, label: 'Nama', hint: 'John Doe',
                        icon: Icons.person_outline_rounded, validator: _validateName, serverError: _fieldErrors['name']),
                      const SizedBox(height: 14),
                      _Field(controller: _emailCtrl, label: 'Email', hint: 'john@example.com',
                        icon: Icons.mail_outline_rounded, keyboardType: TextInputType.emailAddress,
                        validator: _validateEmail, serverError: _fieldErrors['email']),
                      const SizedBox(height: 14),
                      _Field(controller: _usernameCtrl, label: 'Username', hint: 'johndoe',
                        icon: Icons.alternate_email_rounded, validator: _validateUsername, serverError: _fieldErrors['username']),
                      const SizedBox(height: 14),
                      _Field(controller: _passCtrl, label: 'Kata sandi', hint: 'Minimal 8 karakter',
                        icon: Icons.lock_outline_rounded, obscureText: _obscure,
                        validator: _validatePassword, serverError: _fieldErrors['password'],
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: AppColors.sage),
                          onPressed: () => setState(() => _obscure = !_obscure))),
                      const SizedBox(height: 14),
                      _Field(controller: _confirmCtrl, label: 'Konfirmasi kata sandi', hint: '',
                        icon: Icons.lock_outline_rounded, obscureText: _obscureConfirm,
                        validator: _validateConfirm,
                        suffixIcon: IconButton(
                          icon: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: AppColors.sage),
                          onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm))),
                      const SizedBox(height: 24),

                      // Tombol Daftar
                      SizedBox(
                        width: double.infinity, height: 52,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.charcoal,
                            disabledBackgroundColor: AppColors.charcoal.withValues(alpha: 0.55),
                            elevation: 0, shape: const StadiumBorder()),
                          child: _loading
                              ? const SizedBox(width: 22, height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                              : const Text('Daftar', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Pemisah
                      Row(children: [
                        const Expanded(child: Divider(color: AppColors.sage)),
                        Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text('atau', style: TextStyle(fontSize: 13, color: AppColors.charcoal.withValues(alpha: 0.45)))),
                        const Expanded(child: Divider(color: AppColors.sage)),
                      ]),
                      const SizedBox(height: 16),

                      // Google button (disabled)
                      SizedBox(
                        width: double.infinity, height: 52,
                        child: OutlinedButton.icon(
                          onPressed: null,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.sage),
                            shape: const StadiumBorder()),
                          icon: const _GoogleG(),
                          label: const Text('Daftar dengan Google',
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: AppColors.charcoal)),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Link masuk
                      Center(
                        child: GestureDetector(
                          onTap: _loading ? null : () => context.pop(),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: RichText(
                              text: TextSpan(
                                text: 'Sudah punya akun? ',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppColors.charcoal.withValues(alpha: 0.65)),
                                children: const [TextSpan(
                                  text: 'Masuk',
                                  style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.underline, decorationColor: AppColors.green))],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ── Field dengan error server ─────────────────────────────────────────────────

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
    this.validator,
    this.serverError,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final String? serverError;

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
          validator: validator,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            prefixIcon: Icon(icon, size: 20),
            suffixIcon: suffixIcon,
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
                    style: const TextStyle(
                        color: AppColors.error, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Logo G Google 4-warna — tidak butuh aset atau internet.
class _GoogleG extends StatelessWidget {
  const _GoogleG();
  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 20, height: 20, child: CustomPaint(painter: _GPainter()));
  }
}

class _GPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..style = PaintingStyle.stroke..strokeWidth = s.width * 0.15..strokeCap = StrokeCap.round;
    final r = Rect.fromCircle(center: Offset(s.width / 2, s.height / 2), radius: s.width * 0.38);
    p.color = const Color(0xFFDB4437);
    canvas.drawArc(r, -1.1, 2.0, false, p);
    p.color = const Color(0xFFF4B400);
    canvas.drawArc(r, 0.9, 0.85, false, p);
    p.color = const Color(0xFF0F9D58);
    canvas.drawArc(r, 1.75, 1.6, false, p);
    p.color = const Color(0xFF4285F4);
    canvas.drawArc(r, 3.35, 1.0, false, p);
    p.color = const Color(0xFF4285F4);
    canvas.drawLine(Offset(s.width / 2, s.height / 2), Offset(s.width / 2 + s.width * 0.38, s.height / 2), p);
  }
  @override
  bool shouldRepaint(_GPainter o) => false;
}
