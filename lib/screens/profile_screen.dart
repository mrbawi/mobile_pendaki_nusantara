import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/mountain_illustration.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loadingStats = true;
  String? _statsError;
  int _collectionCount = 0;
  int _wishlistCount = 0;
  int _climbedCount = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  /// Ambil semua halaman dari endpoint list (per_page 100).
  /// Return null kalau request gagal.
  Future<List<Map<String, dynamic>>?> _fetchAll(String path) async {
    final items = <Map<String, dynamic>>[];
    var page = 1;
    var lastPage = 1;

    do {
      final res = await ApiService.instance.get<List<Map<String, dynamic>>>(
        path,
        query: {'page': '$page', 'per_page': '100'},
        dataParser: (v) {
          if (v is! List) return <Map<String, dynamic>>[];
          return v
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        },
      );

      if (!res.success) return null;
      items.addAll(res.data ?? const <Map<String, dynamic>>[]);
      lastPage = res.meta?.lastPage ?? page;
      page++;
    } while (page <= lastPage);

    return items;
  }

  Future<void> _loadStats() async {
    if (!mounted) return;
    setState(() {
      _loadingStats = true;
      _statsError = null;
    });

    try {
      final results = await Future.wait([
        _fetchAll(ApiConstants.collections),
        _fetchAll(ApiConstants.wishlists),
      ]);
      if (!mounted) return;

      final collections = results[0];
      final wishlists = results[1];

      if (collections == null || wishlists == null) {
        setState(() {
          _loadingStats = false;
          _statsError = 'Statistik gagal dimuat';
        });
        return;
      }

      // Status valid di backend: planned, visited, cancelled
      var planned = 0;
      var visited = 0;
      for (final item in wishlists) {
        final status = item['status']?.toString().trim().toLowerCase();
        if (status == 'visited') {
          visited++;
        } else if (status == 'planned') {
          planned++;
        }
      }

      setState(() {
        _collectionCount = collections.length;
        _wishlistCount = planned;
        _climbedCount = visited;
        _loadingStats = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingStats = false;
        _statsError = 'Statistik gagal dimuat';
      });
    }
  }

  String _fmt(int value) => _loadingStats || _statsError != null ? '-' : '$value';

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final name = user?.name ?? 'John Doe';
    final username = user?.username ?? 'johndoe';
    final bio = user?.bio ?? 'Pendaki akhir pekan';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Scaffold(
      backgroundColor: const Color(0xFFF0EBE0),
      body: RefreshIndicator(
        color: AppColors.green,
        onRefresh: _loadStats,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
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
                                  ? ClipOval(
                                      child: Image.network(
                                        user!.avatar!,
                                        width: 84,
                                        height: 84,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Text(
                                          initial,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 32,
                                              fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    )
                                  : Text(initial,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 32,
                                          fontWeight: FontWeight.w700)),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(name,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 20)),
                          const SizedBox(height: 4),
                          Text('@$username · $bio',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 13)),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 4,
                      left: 8,
                      child: SafeArea(
                        child: IconButton(
                          onPressed: () => context.go('/home'),
                          tooltip: 'Kembali ke beranda',
                          icon: const Icon(Icons.arrow_back_rounded,
                              color: Colors.white),
                        ),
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
                      child: Column(
                        children: [
                          Row(
                            children: [
                              _StatItem(
                                  value: _fmt(_collectionCount),
                                  label: 'Koleksi'),
                              const _StatDivider(),
                              _StatItem(
                                  value: _fmt(_wishlistCount),
                                  label: 'Wishlist'),
                              const _StatDivider(),
                              _StatItem(
                                  value: _fmt(_climbedCount),
                                  label: 'Sudah didaki'),
                            ],
                          ),
                          if (_statsError != null) ...[
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: _loadStats,
                              icon: const Icon(Icons.refresh, size: 16),
                              label: Text('$_statsError. Coba lagi'),
                              style: TextButton.styleFrom(
                                textStyle: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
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
                        const Divider(
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                            color: Color(0xFFEEEEEE)),
                        _MenuItem(
                          label: 'Ganti Password',
                          onTap: () => context.push('/settings/password'),
                        ),
                        const Divider(
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                            color: Color(0xFFEEEEEE)),
                        _MenuItem(
                          label: 'Pengaturan',
                          onTap: () => context.push('/settings'),
                        ),
                        const Divider(
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                            color: Color(0xFFEEEEEE)),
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
        Text(value,
            style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.charcoal)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
                fontSize: 12,
                color: AppColors.charcoal.withValues(alpha: 0.5))),
      ]),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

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
          Expanded(
              child: Text(label,
                  style: TextStyle(
                    fontSize: 15,
                    color: textColor ?? AppColors.charcoal,
                    fontWeight: FontWeight.w500,
                  ))),
          if (showChevron)
            Icon(Icons.chevron_right,
                color: AppColors.charcoal.withValues(alpha: 0.4), size: 20),
        ]),
      ),
    );
  }
}