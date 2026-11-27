import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/app_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/mountain_illustration.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notif = true;
  bool _darkMode = false;

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (mounted) context.go('/login');
  }

  Future<void> _logoutAll() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout semua perangkat?'),
        content: const Text('Semua sesi aktif akan dihentikan.'),
        actions: [
          TextButton(onPressed: () => ctx.pop(false), child: const Text('Batal')),
          TextButton(onPressed: () => ctx.pop(true),
            child: const Text('Logout semua', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await context.read<AuthProvider>().logoutAll();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      backgroundColor: const Color(0xFFF0EBE0),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Header ───────────────────────────────────────────────────
            MountainIllustration(
              height: 140,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Text('Pengaturan',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w700)),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(children: [
                // ── AKUN ─────────────────────────────────────────────────
                _SectionCard(
                  label: 'AKUN',
                  children: [
                    _SettingRow(title: 'Edit profil', onTap: () => context.push('/settings/edit-profile')),
                    const _Divider(),
                    _SettingRow(title: 'Email', trailing: Text(user?.email ?? '-',
                      style: TextStyle(fontSize: 13, color: AppColors.charcoal.withValues(alpha: 0.55)))),
                    const _Divider(),
                    _SettingRow(title: 'Ganti password', onTap: () => context.push('/settings/password')),
                  ],
                ),
                const SizedBox(height: 14),

                // ── PREFERENSI ────────────────────────────────────────────
                _SectionCard(
                  label: 'PREFERENSI',
                  children: [
                    _SettingRow(
                      title: 'Notifikasi',
                      trailing: _Checkbox(value: _notif, onChanged: (v) => setState(() => _notif = v)),
                    ),
                    const _Divider(),
                    _SettingRow(
                      title: 'Mode gelap',
                      trailing: _Checkbox(value: _darkMode, onChanged: (v) => setState(() => _darkMode = v)),
                    ),
                    const _Divider(),
                    _SettingRow(title: 'Bahasa',
                      trailing: Text('Indonesia', style: TextStyle(fontSize: 13, color: AppColors.charcoal.withValues(alpha: 0.55)))),
                  ],
                ),
                const SizedBox(height: 14),

                // ── SESI ──────────────────────────────────────────────────
                _SectionCard(
                  label: 'SESI',
                  children: [
                    _SettingRow(title: 'Logout semua perangkat', onTap: _logoutAll),
                    const _Divider(),
                    _SettingRow(
                      title: 'Keluar',
                      onTap: _logout,
                      titleColor: const Color(0xFFB22222),
                      showChevron: false,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                Text('Pendaki Nusantara v1.0.0',
                  style: TextStyle(fontSize: 12, color: AppColors.charcoal.withValues(alpha: 0.4))),
                const SizedBox(height: 100),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.label, required this.children});
  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Text(label, style: const TextStyle(
            fontSize: 11, fontWeight: FontWeight.w700,
            color: AppColors.green, letterSpacing: 1.2)),
        ),
        ...children,
        const SizedBox(height: 4),
      ]),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    this.onTap,
    this.trailing,
    this.titleColor,
    this.showChevron = true,
  });
  final String title;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? titleColor;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Expanded(child: Text(title, style: TextStyle(
            fontSize: 14, color: titleColor ?? AppColors.charcoal))),
          if (trailing != null) trailing!
          else if (showChevron && onTap != null)
            Icon(Icons.chevron_right, size: 18, color: AppColors.charcoal.withValues(alpha: 0.4)),
        ]),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFFEEEEEE));
}

class _Checkbox extends StatelessWidget {
  const _Checkbox({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        width: 24, height: 24,
        decoration: BoxDecoration(
          color: value ? AppColors.green : Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: value ? AppColors.green : const Color(0xFFBBBBBB), width: 1.5),
        ),
        child: value ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
      ),
    );
  }
}
