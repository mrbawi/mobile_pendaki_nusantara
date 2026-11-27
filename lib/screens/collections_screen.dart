import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/island_collection.dart';
import '../services/api_service.dart';
import '../widgets/mountain_illustration.dart';

/// Info tambahan per koleksi yang diambil dari data wishlist:
/// gunung apa saja yang ada di koleksi itu + (kalau ada) url fotonya.
class _CollectionMeta {
  final List<int> mountainIds = [];
  String? imageUrl;
  int get count => mountainIds.length;
}

class CollectionsScreen extends StatefulWidget {
  const CollectionsScreen({super.key});

  @override
  State<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends State<CollectionsScreen> {
  bool _loading = true;
  String? _error;
  List<IslandCollection> _items = [];
  Map<int, _CollectionMeta> _meta = {};
  Map<int, String> _covers = {}; // foto cover milik koleksi (image_url)

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  // ── Helpers ────────────────────────────────────────────────────────────

  static int? _toInt(dynamic v) => v == null ? null : int.tryParse('$v');

  static String? _validUrl(dynamic value) {
    if (value is! String) return null;
    final v = value.trim();
    if (v.isEmpty) return null;
    final uri = Uri.tryParse(v);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    return v;
  }

  /// Cari url foto yang mungkin sudah ikut di dalam objek `mountain`
  /// pada response wishlist.
  static String? _embeddedImage(Map<String, dynamic> wishlist) {
    final mountain = wishlist['mountain'];
    if (mountain is! Map) return null;
    for (final key in const [
      'image_url',
      'imageUrl',
      'image_thumb_url',
      'image_thumbnail_url',
      'thumbnail_url',
    ]) {
      final url = _validUrl(mountain[key]);
      if (url != null) return url;
    }
    final image = mountain['image'];
    if (image is Map) {
      return _validUrl(image['url']) ?? _validUrl(image['thumbnail_url']);
    }
    return null;
  }

  /// Ambil semua halaman wishlist. Return null kalau gagal.
  Future<List<Map<String, dynamic>>?> _fetchAllWishlists() async {
    final items = <Map<String, dynamic>>[];
    var page = 1;
    var lastPage = 1;
    do {
      final res = await ApiService.instance.get<List<Map<String, dynamic>>>(
        ApiConstants.wishlists,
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

  // ── Data ───────────────────────────────────────────────────────────────

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    // Dua request jalan paralel
    final collectionsFuture =
        ApiService.instance.get<List<Map<String, dynamic>>>(
      ApiConstants.collections,
      dataParser: (v) {
        if (v is! List) return <Map<String, dynamic>>[];
        return v
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      },
    );
    final wishlistsFuture = _fetchAllWishlists();

    final res = await collectionsFuture;
    final wishlists = await wishlistsFuture;
    if (!mounted) return;

    if (res.success) {
      final rawItems = res.data ?? const <Map<String, dynamic>>[];
      _items = rawItems.map(IslandCollection.fromJson).toList();
      _covers = {
        for (final raw in rawItems)
          if (_toInt(raw['id']) != null && _validUrl(raw['image_url']) != null)
            _toInt(raw['id'])!: _validUrl(raw['image_url'])!,
      };

      // Kelompokkan gunung per koleksi (gagal fetch wishlist = tanpa foto,
      // daftar koleksi tetap tampil).
      final meta = <int, _CollectionMeta>{};
      for (final w in wishlists ?? const <Map<String, dynamic>>[]) {
        final collectionId = _toInt(w['island_collection_id']);
        final mountainId = _toInt(w['mountain_id']) ??
            (w['mountain'] is Map
                ? _toInt((w['mountain'] as Map)['id'])
                : null);
        if (collectionId == null) continue;
        final m = meta.putIfAbsent(collectionId, () => _CollectionMeta());
        if (mountainId != null && !m.mountainIds.contains(mountainId)) {
          m.mountainIds.add(mountainId);
        }
        m.imageUrl ??= _validUrl(w['image_url']) ?? _embeddedImage(w);
      }
      _meta = meta;
    } else {
      _error = res.message ?? 'Gagal memuat koleksi';
    }
    setState(() => _loading = false);
  }

  Future<void> _delete(IslandCollection item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus koleksi?'),
        content: Text('"${item.title}" akan dihapus permanen.'),
        actions: [
          TextButton(
              onPressed: () => ctx.pop(false), child: const Text('Batal')),
          TextButton(
              onPressed: () => ctx.pop(true),
              child: const Text('Hapus',
                  style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (confirm != true) return;
    final res = await ApiService.instance
        .delete('${ApiConstants.collections}/${item.id}');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res.success
            ? (res.message ?? 'Koleksi dihapus')
            : (res.message ?? 'Gagal menghapus'))));
    if (res.success) _fetch();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0EBE0),
      body: Column(
        children: [
          // ── Header ───────────────────────────────────────────────────
          MountainIllustration(
            height: 160,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      onPressed: () => context.go('/home'),
                      tooltip: 'Kembali ke beranda',
                      icon: const Icon(Icons.arrow_back_rounded,
                          color: Colors.white),
                    ),
                    Expanded(
                      child: Text('Koleksi Saya',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700)),
                    ),
                    GestureDetector(
                      onTap: () async {
                        final result =
                            await context.push<bool>('/collections/form');
                        if (result == true) _fetch();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: const Text('+ Tambah',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: AppColors.charcoal)),
                      ),
                    ),
                  ],
                ),
              ),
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
                            onPressed: _fetch, child: const Text('Coba lagi')),
                      ]))
                    : _items.isEmpty
                        ? Center(
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                const Icon(Icons.auto_stories,
                                    size: 56, color: AppColors.sage),
                                const SizedBox(height: 12),
                                const Text('Belum ada koleksi'),
                                const SizedBox(height: 4),
                                Text('Tap + Tambah untuk memulai',
                                    style: TextStyle(
                                        color: AppColors.charcoal
                                            .withValues(alpha: 0.5),
                                        fontSize: 12)),
                              ]))
                        : RefreshIndicator(
                            onRefresh: _fetch,
                            color: AppColors.green,
                            child: ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding:
                                  const EdgeInsets.fromLTRB(16, 8, 16, 100),
                              itemCount: _items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, i) {
                                final item = _items[i];
                                final meta = _meta[item.id];
                                return _CollectionCard(
                                  key: ValueKey(item.id),
                                  item: item,
                                  mountainIds: meta?.mountainIds ?? const [],
                                  embeddedImageUrl:
                                      _covers[item.id] ?? meta?.imageUrl,
                                  onEdit: () async {
                                    final result = await context.push<bool>(
                                        '/collections/form',
                                        extra: item);
                                    if (result == true) _fetch();
                                  },
                                  onDelete: () => _delete(item),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

// ── Card koleksi dengan foto cover ────────────────────────────────────────────

class _CollectionCard extends StatefulWidget {
  const _CollectionCard({
    super.key,
    required this.item,
    required this.mountainIds,
    required this.embeddedImageUrl,
    required this.onEdit,
    required this.onDelete,
  });
  final IslandCollection item;
  final List<int> mountainIds;
  final String? embeddedImageUrl;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_CollectionCard> createState() => _CollectionCardState();
}

class _CollectionCardState extends State<_CollectionCard> {
  // Cache per id gunung, biar nggak fetch ulang saat refresh / scroll
  static final Map<int, Future<String?>> _imageCache = {};
  String? _imageUrl;

  @override
  void initState() {
    super.initState();
    _imageUrl = widget.embeddedImageUrl;
    if (_imageUrl == null && widget.mountainIds.isNotEmpty) _loadImage();
  }

  Future<String?> _fetchMountainImage(int id) {
    return _imageCache.putIfAbsent(id, () async {
      try {
        final res = await ApiService.instance.get<Map<String, dynamic>>(
          ApiConstants.mountainContent(id),
          dataParser: (v) => Map<String, dynamic>.from(v as Map),
        );
        final image = res.data?['image'];
        if (image is Map) {
          return _CollectionsScreenState._validUrl(
              image['url'] ?? image['thumbnail_url']);
        }
      } catch (_) {}
      return null;
    });
  }

  /// Coba gunung-gunung di koleksi (maks 3) sampai ketemu yang punya foto.
  Future<void> _loadImage() async {
    for (final id in widget.mountainIds.take(3)) {
      final url = await _fetchMountainImage(id);
      if (url != null) {
        if (!mounted) return;
        setState(() => _imageUrl = url);
        return;
      }
      _imageCache.remove(id); // biar bisa dicoba lagi nanti
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final count = widget.mountainIds.length;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Foto cover
          SizedBox(
            height: 160,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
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
                  bottom: 12,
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
                          count == 0 ? 'Kosong' : '$count gunung',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800),
                      ),
                      Text(
                        item.island?.name ?? '-',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Catatan + tombol
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.notes != null && item.notes!.isNotEmpty) ...[
                  Text(item.notes!,
                      style: TextStyle(
                          fontSize: 13,
                          color: AppColors.charcoal.withValues(alpha: 0.6))),
                  const SizedBox(height: 14),
                ],
                Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                          label: 'Edit',
                          filled: true,
                          onPressed: widget.onEdit),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActionButton(
                          label: 'Hapus',
                          filled: false,
                          onPressed: widget.onDelete),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton(
      {required this.label, required this.filled, required this.onPressed});
  final String label;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 36,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: filled ? AppColors.charcoal : Colors.white,
          foregroundColor: filled ? Colors.white : AppColors.charcoal,
          elevation: 0,
          side: filled
              ? BorderSide.none
              : const BorderSide(color: Color(0xFFDDDDDD)),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      ),
    );
  }
}
