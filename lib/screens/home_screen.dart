import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/mountain.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/weather_card.dart';

// ── Palet warna lokal ──────────────────────────────────────────────
const _cream = Color(0xFFF3EFE4);
const _deep = Color(0xFF14342A);
const _forest = Color(0xFF2E6B4F);
const _muted = Color(0xFF7A8A82);

// ── Model lokal dari GET /home ─────────────────────────────────────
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

    final rawHighest =
        json['highest_mountain'] ?? featured['highest_mountains'];

    final hm = rawHighest is List && rawHighest.isNotEmpty
        ? rawHighest.first
        : rawHighest;

    if (hm is Map) {
      highest = Mountain.fromJson(
        Map<String, dynamic>.from(hm),
      );
    }

    final latest = <Mountain>[];

    final lm = json['latest_mountains'] ?? featured['latest_mountains'];

    if (lm is List) {
      for (final item in lm) {
        if (item is Map) {
          latest.add(
            Mountain.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    }

    return _HomeData(
      totalMountains: (statistics['total_mountains'] as num?)?.toInt() ?? 0,
      totalIslands: (statistics['total_islands'] as num?)?.toInt() ?? 0,
      highest: highest,
      latest: latest,
    );
  }
}

// ── Format angka ──────────────────────────────────────────────────
String _fmt(double v) => v.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

// ── Home Screen ────────────────────────────────────────────────────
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
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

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
    final user = context.watch<AuthProvider>().user;

    final name = user?.name.trim() ?? '';
    final firstName = name.isNotEmpty ? name.split(' ').first : 'Pendaki';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'P';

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
                // ── Header ilustrasi ─────────────────────────────
                LayoutBuilder(
                  builder: (_, box) => SizedBox(
                    width: box.maxWidth,
                    height: 360,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        RepaintBoundary(
                          child: CustomPaint(
                            painter: _ScenePainter(
                              box.maxWidth,
                              360,
                            ),
                            size: Size(box.maxWidth, 360),
                          ),
                        ),
                        SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              20,
                              14,
                              20,
                              0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Sapaan dan avatar
                                Row(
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

                                // Search bar
                                const _SearchBar(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Konten utama ─────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    110,
                  ),
                  child: _loading
                      ? const _Loader()
                      : _error != null
                          ? _ErrorState(
                              message: _error!,
                              onRetry: _fetchData,
                            )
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

// ── Avatar ─────────────────────────────────────────────────────────
class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final avatarUrl = auth.user?.avatar;

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.7),
          width: 2,
        ),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFA8D5A2),
            _forest,
          ],
        ),
        image: avatarUrl != null && avatarUrl.isNotEmpty
            ? DecorationImage(
                image: NetworkImage(avatarUrl),
                fit: BoxFit.cover,
              )
            : null,
      ),
      alignment: Alignment.center,
      child: avatarUrl == null || avatarUrl.isEmpty
          ? Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 17,
              ),
            )
          : null,
    );
  }
}

// ── Search bar ────────────────────────────────────────────────────
class _SearchBar extends StatelessWidget {
  const _SearchBar();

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
            Icon(
              Icons.search_rounded,
              color: AppColors.charcoal.withValues(alpha: 0.4),
              size: 20,
            ),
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

// ── Body utama ────────────────────────────────────────────────────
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
        Row(
          children: [
            Expanded(
              child: _StatCard(
                value: '${data.totalMountains}',
                label: 'Gunung',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                value: '${data.totalIslands}',
                label: 'Pulau',
              ),
            ),
          ],
        ),

        // Cuaca
        const SizedBox(height: 20),
        const WeatherCard(),

        // Kompas
        const SizedBox(height: 16),
        const _CompassCard(),

        // Gunung terbaru (dengan foto)
        if (data.latest.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text(
            'Gunung Terbaru',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < data.latest.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _MountainPhotoCard(
              key: ValueKey(data.latest[i].id),
              mountain: data.latest[i],
              onTap: () => context.push(
                '/explore/${data.latest[i].id}',
                extra: data.latest[i],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

// ── Statistik card ─────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
  });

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
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: _muted,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Card gunung dengan foto ────────────────────────────────────────
class _MountainPhotoCard extends StatefulWidget {
  const _MountainPhotoCard({
    super.key,
    required this.mountain,
    required this.onTap,
  });

  final Mountain mountain;
  final VoidCallback onTap;

  @override
  State<_MountainPhotoCard> createState() => _MountainPhotoCardState();
}

class _MountainPhotoCardState extends State<_MountainPhotoCard> {
  // Cache per id gunung, biar nggak fetch ulang saat refresh
  static final Map<int, Future<String?>> _imageCache = {};
  String? _imageUrl;

  @override
  void initState() {
    super.initState();
    _imageUrl = _validUrl(widget.mountain.imageUrl) ??
        _validUrl(widget.mountain.imageThumbUrl);
    if (_imageUrl == null) _loadImage();
  }

  String? _validUrl(String? value) {
    final v = value?.trim();
    if (v == null || v.isEmpty) return null;
    final uri = Uri.tryParse(v);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    return v;
  }

  Future<void> _loadImage() async {
    final id = widget.mountain.id;
    final future = _imageCache.putIfAbsent(id, () async {
      try {
        final res = await ApiService.instance.get<Map<String, dynamic>>(
          ApiConstants.mountainContent(id),
          dataParser: (v) => Map<String, dynamic>.from(v as Map),
        );
        final image = res.data?['image'];
        if (image is Map) {
          return (image['url'] ?? image['thumbnail_url']) as String?;
        }
      } catch (_) {}
      return null;
    });

    final url = _validUrl(await future);
    if (url == null) _imageCache.remove(id); // biar bisa dicoba lagi nanti
    if (!mounted || url == null) return;
    setState(() => _imageUrl = url);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.mountain;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 180,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Fallback gradient
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF4C9A6E), Color(0xFF1E4D35)],
                  ),
                ),
              ),
              if (_imageUrl != null)
                Image.network(
                  _imageUrl!,
                  fit: BoxFit.cover,
                  cacheWidth: 800,
                  loadingBuilder: (context, child, progress) =>
                      progress == null ? child : const SizedBox.expand(),
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.expand(),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x11000000), Color(0xCC000000)],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFB8860B),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '${_fmt(m.heightMeters)} mdpl',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      m.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      m.island?.name ?? 'Pulau belum diketahui',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              // Ripple saat di-tap
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(onTap: widget.onTap),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Kompas ─────────────────────────────────────────────────────────
class _CompassCard extends StatefulWidget {
  const _CompassCard();

  @override
  State<_CompassCard> createState() => _CompassCardState();
}

class _CompassCardState extends State<_CompassCard> {
  static const _directions = [
    'Utara',
    'Timur Laut',
    'Timur',
    'Tenggara',
    'Selatan',
    'Barat Daya',
    'Barat',
    'Barat Laut',
  ];

  StreamSubscription<CompassEvent>? _sub;
  double? _heading; // 0..360, arah hadap perangkat
  double _accumulated = 0; // derajat kumulatif supaya rotasi nggak "muter balik"
  bool _unavailable = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _unavailable = true;
      return;
    }
    try {
      final stream = FlutterCompass.events;
      if (stream == null) {
        _unavailable = true;
        return;
      }
      _sub = stream.listen(
        _onEvent,
        onError: (_) {
          if (mounted) setState(() => _unavailable = true);
        },
      );
    } catch (_) {
      _unavailable = true;
    }
  }

  void _onEvent(CompassEvent event) {
    final raw = event.heading;
    if (raw == null) {
      if (mounted && _heading == null) setState(() => _unavailable = true);
      return;
    }
    final h = ((raw % 360) + 360) % 360;

    if (_heading == null) {
      _accumulated = h;
    } else {
      // Selisih terpendek (-180..180) supaya 359° -> 1° nggak muter jauh
      final delta = ((h - _heading! + 540) % 360) - 180;
      if (delta.abs() < 1) return; // abaikan getaran kecil
      _accumulated += delta;
    }
    _heading = h;
    if (mounted) setState(() => _unavailable = false);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  String get _directionName {
    final h = _heading ?? 0;
    return _directions[((h + 22.5) ~/ 45) % 8];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kompas',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
          const SizedBox(height: 12),
          if (_unavailable)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.explore_off_outlined,
                      size: 40,
                      color: _muted.withValues(alpha: 0.8),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sensor kompas tidak tersedia di perangkat ini',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: _muted),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Center(
              child: SizedBox(
                width: 190,
                height: 196,
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    // Dial berputar berlawanan arah hadap, jadi "N" selalu
                    // menunjuk ke utara sebenarnya.
                    Padding(
                      padding: const EdgeInsets.only(top: 22),
                      child: RepaintBoundary(
                        child: AnimatedRotation(
                          turns: -_accumulated / 360,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                          child: const SizedBox(
                            width: 174,
                            height: 174,
                            child: CustomPaint(painter: _CompassDialPainter()),
                          ),
                        ),
                      ),
                    ),
                    // Penanda arah hadap (tetap)
                    const Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 40,
                      color: Color(0xFFB22222),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Column(
                children: [
                  Text(
                    _heading == null ? '--°' : '${_heading!.round()}°',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _heading == null ? 'Mengkalibrasi…' : _directionName,
                    style: const TextStyle(fontSize: 13, color: _muted),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompassDialPainter extends CustomPainter {
  const _CompassDialPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2;

    // Piringan
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFFF7F4EA));
    canvas.drawCircle(
      center,
      r - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _deep.withValues(alpha: 0.85),
    );

    // Garis skala tiap 10°, mayor tiap 30°
    final tickPaint = Paint()..strokeCap = StrokeCap.round;
    for (int deg = 0; deg < 360; deg += 10) {
      final major = deg % 30 == 0;
      tickPaint
        ..strokeWidth = major ? 2 : 1
        ..color = _deep.withValues(alpha: major ? 0.8 : 0.35);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(deg * math.pi / 180);
      canvas.drawLine(
        Offset(0, -r + 6),
        Offset(0, -r + (major ? 16 : 11)),
        tickPaint,
      );
      canvas.restore();
    }

    // Huruf mata angin
    _label(canvas, 'N', 0, center, r - 30, const Color(0xFFB22222));
    _label(canvas, 'E', 90, center, r - 30, _deep);
    _label(canvas, 'S', 180, center, r - 30, _deep);
    _label(canvas, 'W', 270, center, r - 30, _deep);

    // Jarum utara-selatan
    final north = Path()
      ..moveTo(center.dx, center.dy - r * 0.46)
      ..lineTo(center.dx - 6, center.dy)
      ..lineTo(center.dx + 6, center.dy)
      ..close();
    final south = Path()
      ..moveTo(center.dx, center.dy + r * 0.46)
      ..lineTo(center.dx - 6, center.dy)
      ..lineTo(center.dx + 6, center.dy)
      ..close();
    canvas.drawPath(north, Paint()..color = const Color(0xFFB22222));
    canvas.drawPath(south, Paint()..color = _deep.withValues(alpha: 0.55));
    canvas.drawCircle(center, 4, Paint()..color = _deep);
  }

  void _label(Canvas canvas, String text, double deg, Offset center,
      double radius, Color color) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(deg * math.pi / 180);
    canvas.translate(0, -radius);
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Loading ────────────────────────────────────────────────────────
class _Loader extends StatelessWidget {
  const _Loader();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Center(
        child: CircularProgressIndicator(
          color: _forest,
        ),
      ),
    );
  }
}

// ── Error ──────────────────────────────────────────────────────────
class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: _muted,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _muted,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetry,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Painter: Latar gunung ──────────────────────────────────────────
class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.canvasW, this.canvasH);

  final double canvasW;
  final double canvasH;

  @override
  void paint(Canvas canvas, Size size) {
    final w = canvasW;
    final h = canvasH;
    final full = Rect.fromLTWH(0, 0, w, h);

    // Langit
    canvas.drawRect(
      full,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _deep,
            Color(0xFF3A7A58),
            Color(0xFFD4A843),
          ],
          stops: [0.0, 0.5, 0.82],
        ).createShader(full),
    );

    // Matahari
    canvas.drawCircle(
      Offset(w * 0.80, h * 0.26),
      28,
      Paint()..color = const Color(0xFFF6C94E),
    );

    // Awan
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.48, h * 0.17),
        width: w * 0.22,
        height: h * 0.055,
      ),
      Paint()..color = const Color(0xFF5A8A6E).withValues(alpha: 0.55),
    );

    canvas.drawCircle(
      Offset(w * 0.84, h * 0.17),
      18,
      Paint()..color = const Color(0xFF4A8060).withValues(alpha: 0.65),
    );

    // Bukit jauh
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

    // Gunung utama
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.12, h * 0.88)
        ..lineTo(w * 0.48, h * 0.28)
        ..quadraticBezierTo(
          w * 0.50,
          h * 0.23,
          w * 0.52,
          h * 0.28,
        )
        ..lineTo(w * 0.90, h * 0.88)
        ..close(),
      Paint()..color = const Color(0xFF2C5A44),
    );

    // Detail puncak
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

    // Asap
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.195),
        width: w * 0.21,
        height: h * 0.058,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.50),
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.57, h * 0.165),
        width: w * 0.13,
        height: h * 0.042,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.38),
    );

    // Kabut
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.74),
        width: w * 1.3,
        height: h * 0.065,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );

    // Pepohonan
    _drawTrees(
      canvas,
      w,
      h,
      startFrac: 0.03,
      count: 5,
      stepFrac: 0.055,
    );

    _drawTrees(
      canvas,
      w,
      h,
      startFrac: 0.63,
      count: 5,
      stepFrac: 0.055,
    );

    // Fade krem
    final fadeR = Rect.fromLTWH(
      0,
      h * 0.65,
      w,
      h * 0.35,
    );

    canvas.drawRect(
      fadeR,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            _cream,
          ],
        ).createShader(fadeR),
    );
  }

  void _drawTrees(
    Canvas canvas,
    double w,
    double h, {
    required double startFrac,
    required int count,
    required double stepFrac,
  }) {
    final paint = Paint()..color = _deep;

    for (int i = 0; i < count; i++) {
      final tx = w * (startFrac + i * stepFrac);
      final th = h * 0.11;
      final ty = h * 0.76;

      canvas.drawPath(
        Path()
          ..moveTo(tx, ty - th)
          ..lineTo(tx - 7, ty)
          ..lineTo(tx + 7, ty)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) {
    return old.canvasW != canvasW || old.canvasH != canvasH;
  }
}