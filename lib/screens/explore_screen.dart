import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/island.dart';
import '../models/mountain.dart';
import '../services/api_service.dart';
import '../widgets/mountain_illustration.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  bool _loading = true;
  String? _error;
  List<Mountain> _mountains = [];
  int _page = 1;
  bool _hasMore = true;
  bool _loadingMore = false;
  bool _loadingIslands = true;
  String? _islandFilterError;
  List<Island> _islands = [];
  final _searchCtrl = TextEditingController();
  final _scroll = ScrollController();
  int? _selectedIslandId;

  @override
  void initState() {
    super.initState();
    _fetchMountains();
    _fetchIslands();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200 &&
        !_loadingMore &&
        _hasMore) {
      _fetchMore();
    }
  }

  Future<void> _fetchIslands() async {
    final islandsById = <int, Island>{};
    String? error;
    var page = 1;
    var lastPage = 1;

    do {
      final res = await ApiService.instance.get<List<Mountain>>(
        ApiConstants.mountains,
        query: {'page': '$page', 'per_page': '100'},
        dataParser: (value) {
          if (value is! List) return <Mountain>[];
          return value
              .whereType<Map>()
              .map((item) => Mountain.fromJson(Map<String, dynamic>.from(item)))
              .toList();
        },
      );

      if (!res.success) {
        error = res.message ?? 'Daftar pulau tidak tersedia';
        break;
      }

      for (final mountain in res.data ?? const <Mountain>[]) {
        final island = mountain.island;
        if (island != null && island.id > 0 && island.name.trim().isNotEmpty) {
          islandsById.putIfAbsent(island.id, () => island);
        }
      }

      lastPage = res.meta?.lastPage ?? page;
      page++;
    } while (page <= lastPage);

    if (!mounted) return;
    setState(() {
      _loadingIslands = false;
      if (islandsById.isNotEmpty) {
        _islands = islandsById.values.toList()
          ..sort((a, b) => a.name.compareTo(b.name));
        _islandFilterError = null;
      } else {
        _islands = [];
        _islandFilterError = error ?? 'Pulau tidak ditemukan pada data gunung';
      }
    });
  }

  Future<void> _fetchMountains({bool reset = false}) async {
    if (reset) {
      setState(() {
        _page = 1;
        _hasMore = true;
        _mountains = [];
        _loading = true;
        _error = null;
      });
    }
    final query = <String, String>{'page': '$_page'};
    if (_searchCtrl.text.isNotEmpty) query['search'] = _searchCtrl.text;
    if (_selectedIslandId != null) {
      query['island_id'] = '$_selectedIslandId';
    }

    final res = await ApiService.instance.get<List<Mountain>>(
      ApiConstants.mountains,
      query: query,
      dataParser: (v) {
        if (v is List) {
          return v
              .map(
                  (e) => Mountain.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
        return <Mountain>[];
      },
    );
    if (!mounted) return;
    if (res.success) {
      final fetched = res.data ?? <Mountain>[];
      _mountains = reset ? fetched : [..._mountains, ...fetched];
      _hasMore = (res.meta?.currentPage ?? 1) < (res.meta?.lastPage ?? 1);
    } else {
      _error = res.message ?? 'Gagal memuat gunung';
    }
    setState(() => _loading = false);
  }

  Future<void> _fetchMore() async {
    if (!_hasMore || _loadingMore) return;
    setState(() => _loadingMore = true);
    _page++;
    await _fetchMountains();
    if (!mounted) return;
    setState(() => _loadingMore = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0EBE0),
      body: Column(
        children: [
          // ── Header ───────────────────────────────────────────────────
          MountainIllustration(
            height: 200,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Jelajah Gunung',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700)),
                    const SizedBox(height: 14),
                    // Search bar
                    TextField(
                      controller: _searchCtrl,
                      onSubmitted: (_) => _fetchMountains(reset: true),
                      decoration: InputDecoration(
                        hintText: 'Cari nama gunung',
                        hintStyle: TextStyle(
                            color: AppColors.charcoal.withValues(alpha: 0.4),
                            fontSize: 14),
                        prefixIcon: const Icon(Icons.search,
                            color: Colors.grey, size: 20),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(100),
                            borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(100),
                            borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(100),
                            borderSide: BorderSide.none),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Filter chips ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 0, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_loadingIslands)
                  const Padding(
                    padding: EdgeInsets.only(right: 16, bottom: 8),
                    child: Text(
                      'Memuat daftar pulau dari API…',
                      style: TextStyle(fontSize: 12, color: AppColors.charcoal),
                    ),
                  ),
                if (_islandFilterError != null)
                  const Padding(
                    padding: EdgeInsets.only(right: 16, bottom: 8),
                    child: Text(
                      'Filter pulau tidak tersedia dari API. Daftar gunung tetap dapat digunakan.',
                      style: TextStyle(fontSize: 12, color: AppColors.charcoal),
                    ),
                  ),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _islands.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final island = i == 0 ? null : _islands[i - 1];
                      final id = island?.id;
                      final label = island?.name ?? 'Semua';
                      final selected = id == _selectedIslandId;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _selectedIslandId = id);
                          _fetchMountains(reset: true);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.charcoal : Colors.white,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          alignment: Alignment.center,
                          child: Text(label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? Colors.white
                                    : AppColors.charcoal,
                              )),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // ── List ─────────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.green))
                : _error != null
                    ? Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.cloud_off,
                            size: 48, color: AppColors.sage),
                        const SizedBox(height: 12),
                        Text(_error!),
                        TextButton(
                            onPressed: () => _fetchMountains(reset: true),
                            child: const Text('Coba lagi')),
                      ]))
                    : _mountains.isEmpty
                        ? const Center(
                            child: Text('Tidak ada gunung ditemukan'))
                        : ListView.separated(
                            controller: _scroll,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                            itemCount:
                                _mountains.length + (_loadingMore ? 1 : 0),
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, i) {
                              if (i == _mountains.length) {
                                return const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                        color: AppColors.green),
                                  ),
                                );
                              }
                              final m = _mountains[i];
                              return _MountainCard(
                                key: ValueKey(m.id),
                                mountain: m,
                                onTap: () =>
                                    context.push('/explore/${m.id}', extra: m),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

// ── Card gunung dengan foto ───────────────────────────────────────────────────

class _MountainCard extends StatefulWidget {
  const _MountainCard({super.key, required this.mountain, required this.onTap});
  final Mountain mountain;
  final VoidCallback onTap;

  @override
  State<_MountainCard> createState() => _MountainCardState();
}

class _MountainCardState extends State<_MountainCard> {
  // Cache per id gunung, biar nggak fetch ulang saat scroll / refilter
  static final Map<int, Future<String?>> _imageCache = {};
  String? _imageUrl;

  @override
  void initState() {
    super.initState();
    _imageUrl =
        _validUrl(widget.mountain.imageUrl) ?? _validUrl(widget.mountain.imageThumbUrl);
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

  String get _heightText =>
      '${widget.mountain.heightMeters.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')} mdpl';

  @override
  Widget build(BuildContext context) {
    final m = widget.mountain;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 190,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Fallback gradient (sama seperti di detail)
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFB8860B),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(_heightText,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    m.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800),
                  ),
                  Text(
                    m.island?.name ?? 'Pulau belum diketahui',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12),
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
    );
  }
}