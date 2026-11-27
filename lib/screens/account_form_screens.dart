import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/mountain_illustration.dart';

class AccountPageHeader extends StatelessWidget {
  const AccountPageHeader({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => MountainIllustration(
        height: 130,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 24, 0),
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/home');
                    }
                  },
                  icon: const Icon(Icons.arrow_back_rounded,
                      color: Colors.white),
                  tooltip: 'Kembali',
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _name.text = user?.name ?? '';
    _username.text = user?.username ?? '';
    _bio.text = user?.bio ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final res = await ApiService.instance.put<Map<String, dynamic>>(
      ApiConstants.updateProfile,
      body: {
        'name': _name.text.trim(),
        'username': _username.text.trim(),
        'bio': _bio.text.trim(),
      },
      dataParser: (raw) {
        if (raw is! Map) return <String, dynamic>{};
        final user = raw['user'];
        return Map<String, dynamic>.from(user is Map ? user : raw);
      },
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (res.success && res.data != null) {
      context.read<AuthProvider>().updateUser(User.fromJson(res.data!));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message ?? 'Profil berhasil diperbarui')),
      );
      context.pop();
    } else {
      _showError(res.firstError ?? res.message ?? 'Gagal memperbarui profil');
    }
  }

  void _showError(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => _AccountFormScaffold(
        title: 'Edit Profil',
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AccountField(
                controller: _name,
                label: 'Nama',
                icon: Icons.person_outline_rounded,
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Nama wajib diisi'
                    : null,
              ),
              const SizedBox(height: 16),
              _AccountField(
                controller: _username,
                label: 'Username',
                icon: Icons.alternate_email_rounded,
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Username wajib diisi'
                    : null,
              ),
              const SizedBox(height: 16),
              _AccountField(
                controller: _bio,
                label: 'Bio',
                icon: Icons.notes_rounded,
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              _SaveButton(label: 'Simpan Profil', saving: _saving, onTap: _save),
            ],
          ),
        ),
      );
}

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _saving = false;
  bool _obscure = true;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final res = await ApiService.instance.put(
      ApiConstants.updatePassword,
      body: {
        'current_password': _current.text,
        'password': _password.text,
        'password_confirmation': _confirmation.text,
      },
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message ?? 'Kata sandi berhasil diganti')),
      );
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res.firstError ?? res.message ?? 'Gagal mengganti kata sandi'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) => _AccountFormScaffold(
        title: 'Ganti Kata Sandi',
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AccountField(
                controller: _current,
                label: 'Kata sandi saat ini',
                icon: Icons.lock_outline_rounded,
                obscure: _obscure,
                validator: (v) => v == null || v.isEmpty
                    ? 'Kata sandi saat ini wajib diisi'
                    : null,
              ),
              const SizedBox(height: 16),
              _AccountField(
                controller: _password,
                label: 'Kata sandi baru',
                icon: Icons.lock_reset_rounded,
                obscure: _obscure,
                validator: (v) => v == null || v.length < 8
                    ? 'Minimal 8 karakter'
                    : null,
              ),
              const SizedBox(height: 16),
              _AccountField(
                controller: _confirmation,
                label: 'Ulangi kata sandi baru',
                icon: Icons.check_circle_outline_rounded,
                obscure: _obscure,
                validator: (v) => v != _password.text
                    ? 'Kata sandi belum sama'
                    : null,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(_obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  label: Text(_obscure ? 'Tampilkan sandi' : 'Sembunyikan sandi'),
                ),
              ),
              const SizedBox(height: 12),
              _SaveButton(label: 'Simpan Kata Sandi', saving: _saving, onTap: _save),
            ],
          ),
        ),
      );
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    final res = await ApiService.instance.post(
      ApiConstants.forgotPassword,
      body: {'email': _email.text.trim()},
    );
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res.success
          ? (res.message ?? 'Instruksi pemulihan dikirim ke email kamu')
          : (res.firstError ?? res.message ?? 'Gagal mengirim instruksi pemulihan')),
    ));
  }

  @override
  Widget build(BuildContext context) => _AccountFormScaffold(
        title: 'Lupa Kata Sandi',
        intro: 'Masukkan email akunmu. Kami akan mengirim instruksi pemulihan.',
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AccountField(
                controller: _email,
                label: 'Email',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                validator: (v) => v == null ||
                        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())
                    ? 'Masukkan email yang valid'
                    : null,
              ),
              const SizedBox(height: 24),
              _SaveButton(
                label: 'Kirim Instruksi',
                saving: _sending,
                onTap: _send,
              ),
            ],
          ),
        ),
      );
}

class _AccountFormScaffold extends StatelessWidget {
  const _AccountFormScaffold({
    required this.title,
    required this.child,
    this.intro,
  });
  final String title;
  final Widget child;
  final String? intro;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF0EBE0),
        body: Column(
          children: [
            AccountPageHeader(title: title),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (intro != null) ...[
                            Text(intro!, style: Theme.of(context).textTheme.bodyMedium),
                            const SizedBox(height: 20),
                          ],
                          child,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

class _AccountField extends StatelessWidget {
  const _AccountField({
    required this.controller,
    required this.label,
    required this.icon,
    this.validator,
    this.keyboardType,
    this.obscure = false,
    this.maxLines = 1,
  });
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscure;
  final int maxLines;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        obscureText: obscure,
        maxLines: obscure ? 1 : maxLines,
        minLines: maxLines > 1 ? maxLines : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20),
        ),
      );
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.label, required this.saving, required this.onTap});
  final String label;
  final bool saving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        child: ElevatedButton(
          onPressed: saving ? null : onTap,
          child: saving
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(label),
        ),
      );
}
