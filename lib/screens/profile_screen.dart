import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/app_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/mountain_illustration.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final name = user?.name ?? 'John Doe';
    final username = user?.username ?? 'johndoe';
    final bio = user?.bio ?? 'Pendaki akhir pekan';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Scaffold(
      backgroundColor: const Color(0xFFF0EBE0),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Header ilustrasi + avatar ─────────────────────────────
            SizedBox(
              height: 240,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const MountainIllustration(height: 240),
                  SafeArea(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 20),
                        // Avatar
                        Container(
                          width: 90,
                          height: 90,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4C9A6E), Color(0xFF1E4D35)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Center(
                            child: user?.avatar != null
                                ? ClipOval(child: Image.network(user!.avatar!, fit: BoxFit.cover))
                                : Text(initial, style: const TextStyle(
                                    color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(name, style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700, fontSize: 20)),
                        const SizedBox(height: 4),
                        Text('@$username · $bio',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Stats ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const _StatItem(value: '-', label: 'Koleksi'),
                        _Divider(),
                        const _StatItem(value: '-', label: 'Wishlist'),
                        _Divider(),
                        const _StatItem(value: '-', label: 'Sudah didaki'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Menu list
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(children: [
                      _MenuItem(
                        label: 'Edit Profil',
                        onTap: () => context.push('/settings/edit-profile'),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFFEEEEEE)),
                      _MenuItem(
                        label: 'Ganti Password',
                        onTap: () => context.push('/settings'),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFFEEEEEE)),
                      _MenuItem(
                        label: 'Pengaturan',
                        onTap: () => context.push('/settings'),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFFEEEEEE)),
                      _MenuItem(
                        label: 'Keluar',
                        textColor: const Color(0xFFB22222),
                        showChevron: false,
                        onTap: () async {
                          await context.read<AuthProvider>().logout();
                          if (context.mounted) context.go('/login');
                        },
                      ),
                    ]),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(children: [
        Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.charcoal)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 12, color: AppColors.charcoal.withValues(alpha: 0.5))),
      ]),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 36, color: const Color(0xFFEEEEEE));
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.label,
    required this.onTap,
    this.textColor,
    this.showChevron = true,
  });
  final String label;
  final VoidCallback onTap;
  final Color? textColor;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(children: [
          Expanded(child: Text(label, style: TextStyle(
            fontSize: 15,
            color: textColor ?? AppColors.charcoal,
            fontWeight: FontWeight.w500,
          ))),
          if (showChevron)
            Icon(Icons.chevron_right, color: AppColors.charcoal.withValues(alpha: 0.4), size: 20),
        ]),
      ),
    );
  }
}
