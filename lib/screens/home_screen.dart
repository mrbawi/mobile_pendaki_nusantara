import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/mountain.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/mountain_thumb.dart';

// ── Palet warna lokal ─────────────────────────────────────────────────────────
const _cream  = Color(0xFFF3EFE4);
const _deep   = Color(0xFF14342A);
const _forest = Color(0xFF2E6B4F);
const _muted  = Color(0xFF7A8A82);

// ── Model lokal dari GET /home ────────────────────────────────────────────────
class _HomeData {
  const _HomeData({
    required this.totalMountains,
    required this.totalIslands,
    this.highest,
    this.latest = const [],
  });

  final int totalMountains;
  final int totalIslands;
  final Mountain? highest;
  final List<Mountain> latest;

  factory _HomeData.fromJson(Map<String, dynamic> json) {
    final statistics = json['statistics'] is Map
        ? Map<String, dynamic>.from(json['statistics'] as Map)
        : json;
    final featured = json['featured'] is Map
        ? Map<String, dynamic>.from(json['featured'] as Map)
        : json;

    Mountain? highest;
    final rawHighest = json['highest_mountain'] ?? featured['highest_mountains'];
    final hm = rawHighest is List && rawHighest.isNotEmpty
        ? rawHighest.first
        : rawHighest;
    if (hm is Map) {
      highest = Mountain.fromJson(Map<String, dynamic>.from(hm));
    }

    final latest = <Mountain>[];
    final lm = json['latest_mountains'] ?? featured['latest_mountains'];
    if (lm is List) {
      for (final item in lm) {
        if (item is Map) {
          latest.add(Mountain.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return _HomeData(
      totalMountains: (statistics['total_mountains'] as num?)?.toInt() ?? 0,
      totalIslands:   (statistics['total_islands'] as num?)?.toInt() ?? 0,
      highest: highest,
      latest:  latest,
    );
  }
}

String _fmt(double v) => v
    .toStringAsFixed(0)
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

// ── Screen ────────────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  _HomeData? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() { _loading = true; _error = null; });

    final res = await ApiService.instance.get<_HomeData>(
      ApiConstants.home,
      dataParser: (v) =>
          _HomeData.fromJson(Map<String, dynamic>.from(v as Map)),
    );

    if (!mounted) return;
    if (res.success && res.data != null) {
      _data = res.data;
    } else {
      _error = res.message ?? 'Gagal memuat data beranda';
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final user       = context.watch<AuthProvider>().user;
    final name       = user?.name.trim() ?? '';
    final firstName  = name.isNotEmpty ? name.split(' ').first : 'Pendaki';
    final initial    = name.isNotEmpty ? name[0].toUpperCase() : 'P';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _cream,
        body: RefreshIndicator(
          onRefresh: _fetchData,
          color: _forest,
          displacement: 60,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Latar ilustrasi — LayoutBuilder memberi lebar pasti ──
                LayoutBuilder(
                  builder: (_, box) => SizedBox(
                    width: box.maxWidth,
                    height: 360,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Painter mendapat ukuran nyata dari SizedBox
                        RepaintBoundary(
                          child: CustomPaint(
                            painter: _ScenePainter(box.maxWidth, 360),
                            size:    Size(box.maxWidth, 360),
                          ),
                        ),

                        // Konten teks + search di atas ilustrasi
                        SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Sapaan + avatar
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Selamat datang',
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withValues(alpha: 0.85),
                                              fontSize: 13,
                                            ),
                                          ),
                                          Text(
                                            'Halo, $firstName',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 26,
                                              fontWeight: FontWeight.w700,
                                              height: 1.2,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    _Avatar(initial: initial),
                                  ],
                                ),
                                const SizedBox(height: 22),

                                // Search bar pill
                                _SearchBar(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Body krem (di bawah ilustrasi, tidak overlap) ──────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                  child: _loading
                      ? const _Loader()
                      : _error != null
                          ? _ErrorState(message: _error!, onRetry: _fetchData)
                          : _data != null
                              ? _Body(data: _data!)
                              : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Avatar ────────────────────────────────────────────────────────────────────
class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial});
  final String initial;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final avatarUrl = auth.user?.avatar;

    return Container(
      width: 44, height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end:   Alignment.bottomRight,
          colors: [Color(0xFFA8D5A2), _forest],
        ),
        image: avatarUrl != null
            ? DecorationImage(
                image: NetworkImage(avatarUrl), fit: BoxFit.cover)
            : null,
      ),
      alignment: Alignment.center,
      child: avatarUrl == null
          ? Text(initial,
              style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17))
          : null,
    );
  }
}

// ── Search bar (hanya tap) ────────────────────────────────────────────────────
class _SearchBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/explore'),
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(100),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.search_rounded,
                color: AppColors.charcoal.withValues(alpha: 0.4), size: 20),
            const SizedBox(width: 10),
            Text(
              'Cari gunung atau pulau',
              style: TextStyle(
                color: AppColors.charcoal.withValues(alpha: 0.45),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Body utama ────────────────────────────────────────────────────────────────
class _Body extends StatelessWidget {
  const _Body({required this.data});
  final _HomeData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),

        // Statistik
        Row(children: [
          Expanded(child: _StatCard(value: '${data.totalMountains}', label: 'Gunung')),
          const SizedBox(width: 12),
          Expanded(child: _StatCard(value: '${data.totalIslands}',   label: 'Pulau')),
        ]),

        // Hero Gunung Tertinggi
        if (data.highest != null) ...[
          const SizedBox(height: 16),
          _HighestCard(mountain: data.highest!),
        ],

        // Daftar terbaru
        if (data.latest.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text('Gunung Terbaru',
              style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700,
                color: AppColors.charcoal)),
          const SizedBox(height: 10),
          _LatestCard(mountains: data.latest),
        ],
      ],
    );
  }
}

// ── Stat card ─────────────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  const _StatCard({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(
                fontSize: 28, fontWeight: FontWeight.w700,
                color: AppColors.charcoal, height: 1.1)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 13, color: _muted)),
        ],
      ),
    );
  }
}

// ── Hero: Gunung Tertinggi ────────────────────────────────────────────────────
class _HighestCard extends StatelessWidget {
  const _HighestCard({required this.mountain});
  final Mountain mountain;

  @override
  Widget build(BuildContext context) {
    final island = mountain.island?.name;
    final sub = '${_fmt(mountain.heightMeters)} mdpl'
        '${island != null ? ' · $island' : ''}';

    return GestureDetector(
      onTap: () => context.push('/explore/${mountain.id}', extra: mountain),
      child: Container(
        height: 140,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end:   Alignment.bottomRight,
            colors: [_deep, _forest],
          ),
        ),
        child: Row(
          children: [
            // Teks
            Expanded(
              flex: 55,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 6, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Gunung Tertinggi',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 12)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(mountain.name,
                          style: const TextStyle(
                            color: Colors.white, fontSize: 22,
                            fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(height: 6),
                    Text(sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.80),
                          fontSize: 13)),
                  ],
                ),
              ),
            ),
            // Ilustrasi kanan
            Expanded(
              flex: 45,
              child: LayoutBuilder(
                builder: (_, box) => CustomPaint(
                  painter: _CardMtnPainter(),
                  size: Size(box.maxWidth, 140),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Latest mountain list ──────────────────────────────────────────────────────
class _LatestCard extends StatelessWidget {
  const _LatestCard({required this.mountains});
  final List<Mountain> mountains;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < mountains.length; i++) ...[
            InkWell(
              onTap: () =>
                  context.push('/explore/${mountains[i].id}', extra: mountains[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(children: [
                  const MountainThumb(size: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(mountains[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: AppColors.charcoal)),
                        const SizedBox(height: 2),
                        Text(mountains[i].island?.name ?? '-',
                            style: const TextStyle(
                              fontSize: 12, color: _muted)),
                      ],
                    ),
                  ),
                  Text(
                    '${_fmt(mountains[i].heightMeters)} m',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AppColors.charcoal),
                  ),
                ]),
              ),
            ),
            if (i < mountains.length - 1)
              const Divider(
                  height: 1, indent: 84, endIndent: 16,
                  color: Color(0xFFECECE8)),
          ],
        ],
      ),
    );
  }
}

// ── Loading ───────────────────────────────────────────────────────────────────
class _Loader extends StatelessWidget {
  const _Loader();
  @override
  Widget build(BuildContext context) => const Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Center(
          child: CircularProgressIndicator(color: _forest)));
}

// ── Error ─────────────────────────────────────────────────────────────────────
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off_rounded, size: 48, color: _muted),
          const SizedBox(height: 12),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 14)),
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ]),
      ),
    );
  }
}

// ── Painter: Latar gunung (scene penuh 360px) ─────────────────────────────────
//
// Pakai koordinat ABSOLUT yang dihitung dari lebar & tinggi aktual (w, h)
// sehingga tidak bergantung pada scale transform — tidak ada peluang
// gambar nol/kosong akibat size (0, 0).

class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.canvasW, this.canvasH);
  final double canvasW;
  final double canvasH;

  @override
  void paint(Canvas canvas, Size size) {
    // Gunakan ukuran aktual dari parameter (bukan dari `size` yang bisa nol)
    final w = canvasW;
    final h = canvasH;
    final full = Rect.fromLTWH(0, 0, w, h);

    // Langit: hijau tua → hijau → emas
    canvas.drawRect(
      full,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [_deep, Color(0xFF3A7A58), Color(0xFFD4A843)],
          stops: const [0.0, 0.5, 0.82],
        ).createShader(full),
    );

    // Matahari kuning
    canvas.drawCircle(
        Offset(w * 0.80, h * 0.26), 28,
        Paint()..color = const Color(0xFFF6C94E));

    // Elips/awan abu tengah-atas
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.48, h * 0.17),
            width: w * 0.22, height: h * 0.055),
        Paint()..color = const Color(0xFF5A8A6E).withValues(alpha: 0.55));

    // Lingkaran hijau kecil kanan (dekorasi)
    canvas.drawCircle(
        Offset(w * 0.84, h * 0.17), 18,
        Paint()..color = const Color(0xFF4A8060).withValues(alpha: 0.65));

    // Punggung bukit jauh (layer 1)
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.70)
        ..lineTo(w * 0.15, h * 0.57)
        ..lineTo(w * 0.32, h * 0.65)
        ..lineTo(w * 0.50, h * 0.52)
        ..lineTo(w * 0.68, h * 0.63)
        ..lineTo(w * 0.84, h * 0.55)
        ..lineTo(w, h * 0.68)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = const Color(0xFF7BAA8C),
    );

    // Kerucut utama (gunung tengah)
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.12, h * 0.88)
        ..lineTo(w * 0.48, h * 0.28)
        ..quadraticBezierTo(w * 0.50, h * 0.23, w * 0.52, h * 0.28)
        ..lineTo(w * 0.90, h * 0.88)
        ..close(),
      Paint()..color = const Color(0xFF2C5A44),
    );

    // Kilau lava / puncak aktif
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.50, h * 0.22)
        ..lineTo(w * 0.455, h * 0.36)
        ..lineTo(w * 0.49, h * 0.30)
        ..lineTo(w * 0.51, h * 0.38)
        ..lineTo(w * 0.545, h * 0.30)
        ..close(),
      Paint()..color = const Color(0xFFDD7733).withValues(alpha: 0.80),
    );

    // Asap putih di puncak
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.50, h * 0.195),
            width: w * 0.21, height: h * 0.058),
        Paint()..color = Colors.white.withValues(alpha: 0.50));
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.57, h * 0.165),
            width: w * 0.13, height: h * 0.042),
        Paint()..color = Colors.white.withValues(alpha: 0.38));

    // Kabut horisontal
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.50, h * 0.74),
            width: w * 1.3, height: h * 0.065),
        Paint()..color = Colors.white.withValues(alpha: 0.22));

    // Pohon cemara kiri
    _drawTrees(canvas, w, h, startFrac: 0.03, count: 5, stepFrac: 0.055);
    // Pohon cemara kanan
    _drawTrees(canvas, w, h, startFrac: 0.63, count: 5, stepFrac: 0.055);

    // Fade krem di bawah
    final fadeR = Rect.fromLTWH(0, h * 0.65, w, h * 0.35);
    canvas.drawRect(
      fadeR,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, _cream],
        ).createShader(fadeR),
    );
  }

  void _drawTrees(Canvas c, double w, double h,
      {required double startFrac,
      required int count,
      required double stepFrac}) {
    final p = Paint()..color = _deep;
    for (int i = 0; i < count; i++) {
      final tx = w * (startFrac + i * stepFrac);
      final th = h * 0.11;
      final ty = h * 0.76;
      c.drawPath(
        Path()
          ..moveTo(tx, ty - th)
          ..lineTo(tx - 7, ty)
          ..lineTo(tx + 7, ty)
          ..close(),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.canvasW != canvasW || old.canvasH != canvasH;
}

// ── Painter: ilustrasi gunung di kartu hero ───────────────────────────────────
class _CardMtnPainter extends CustomPainter {
  const _CardMtnPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;

    canvas.drawPath(
      Path()
        ..moveTo(0, h)
        ..lineTo(w * 0.3, h * 0.42)
        ..lineTo(w * 0.6, h * 0.68)
        ..lineTo(w, h * 0.32)
        ..lineTo(w, h)
        ..close(),
      Paint()..color = const Color(0xFF3D7A58).withValues(alpha: 0.55),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.1, h)
        ..lineTo(w * 0.52, h * 0.12)
        ..lineTo(w * 1.0, h)
        ..close(),
      Paint()..color = const Color(0xFF2C5A44),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.52, h * 0.12)
        ..lineTo(w * 0.44, h * 0.32)
        ..lineTo(w * 0.52, h * 0.26)
        ..lineTo(w * 0.60, h * 0.32)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(_CardMtnPainter o) => false;
}
