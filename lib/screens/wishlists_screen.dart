import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/wishlist.dart';
import '../services/api_service.dart';
import '../widgets/mountain_illustration.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

int? _toInt(dynamic v) => v == null ? null : int.tryParse('$v');

String? _validUrl(dynamic value) {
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

String _fmtHeight(double v) => v.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

// ── Screen ────────────────────────────────────────────────────────────────────

class WishlistsScreen extends StatefulWidget {
  const WishlistsScreen({super.key});

  @override
  State<WishlistsScreen> createState() => _WishlistsScreenState();
}

class _WishlistsScreenState extends State<WishlistsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  final _statuses = const ['planned', 'visited', 'cancelled'];
  final _labels = const ['Rencana', 'Sudah didaki', 'Batal'];
  Map<String, int> _counts = {};

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _statuses.length, vsync: this);
    _fetchCounts();
    _tab.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _fetchCounts() async {
    final res = await ApiService.instance.get<Map<String, dynamic>>(
      ApiConstants.wishlistCount,
      dataParser: (v) => Map<String, dynamic>.from(v as Map),
    );
    if (!mounted) return;
    if (res.success && res.data != null) {
      setState(() {
        _counts = res.data!.map((k, v) => MapEntry(k, (v as num).toInt()));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0EBE0),
      body: Column(
        children: [
          // ── Header ───────────────────────────────────────────────────
          MountainIllustration(
            height: 190,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => context.go('/home'),
                          tooltip: 'Kembali ke beranda',
                          icon: const Icon(Icons.arrow_back_rounded,
                              color: Colors.white),
                        ),
                        Expanded(
                          child: Text('Wishlist Pendakian',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Chip tabs
                    Row(
                        children: List.generate(_statuses.length, (i) {
                      final count = _counts[_statuses[i]] ?? 0;
                      final selected = _tab.index == i;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => _tab.animateTo(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.charcoal
                                  : Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(
                                  color: selected
                                      ? AppColors.charcoal
                                      : Colors.white.withValues(alpha: 0.5)),
                            ),
                            child: Text(
                              count > 0 ? '${_labels[i]} $count' : _labels[i],
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: selected ? Colors.white : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      );
                    })),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: TabBarView(
              controller: _tab,
              children: _statuses
                  .map((status) => _WishlistTab(
                        status: status,
                        onChanged: _fetchCounts,
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _WishlistTab extends StatefulWidget {
  const _WishlistTab({required this.status, required this.onChanged});
  final String status;
  final VoidCallback onChanged;

  @override
  State<_WishlistTab> createState() => _WishlistTabState();
}

class _WishlistTabState extends State<_WishlistTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  bool _loading = true;
  String? _error;
  List<Wishlist> _items = [];
  Map<int, String> _images = {}; // wishlist id -> image_url yang tersimpan

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await ApiService.instance.get<List<Map<String, dynamic>>>(
      ApiConstants.wishlists,
      query: {'status': widget.status, 'per_page': '100'},
      dataParser: (v) {
        if (v is! List) return <Map<String, dynamic>>[];
        return v
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      },
    );
    if (!mounted) return;
    if (res.success) {
      final raw = res.data ?? const <Map<String, dynamic>>[];
      _items = raw.map(Wishlist.fromJson).toList();
      _images = {
        for (final r in raw)
          if (_toInt(r['id']) != null && _validUrl(r['image_url']) != null)
            _toInt(r['id'])!: _validUrl(r['image_url'])!,
      };
    } else {
      _error = res.message ?? 'Gagal memuat wishlist';
    }
    setState(() => _loading = false);
  }

  Future<void> _delete(Wishlist item) async {
    final res = await ApiService.instance
        .delete('${ApiConstants.wishlists}/${item.id}');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res.success
            ? (res.message ?? 'Dihapus')
            : (res.message ?? 'Gagal menghapus'))));
    if (res.success) {
      _fetch();
      widget.onChanged();
    }
  }

  Future<void> _edit(Wishlist item) async {
    final notesController = TextEditingController(text: item.notes ?? '');
    var selectedStatus = item.status;
    final update = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit wishlist'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedStatus,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'planned', child: Text('Rencana')),
                  DropdownMenuItem(
                      value: 'visited', child: Text('Sudah didaki')),
                  DropdownMenuItem(value: 'cancelled', child: Text('Batal')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => selectedStatus = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Catatan'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, {
                'status': selectedStatus,
                'notes': notesController.text.trim(),
              }),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    notesController.dispose();
    if (update == null || !mounted) return;

    final res = await ApiService.instance.put(
      '${ApiConstants.wishlists}/${item.id}',
      body: {
        'mountain_id': item.mountainId,
        'status': update['status'],
        'notes': update['notes'],
        if (item.islandCollectionId != null)
          'island_collection_id': item.islandCollectionId,
      },
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res.success
          ? (res.message ?? 'Wishlist diperbarui')
          : (res.firstError ?? res.message ?? 'Gagal memperbarui wishlist')),
    ));
    if (res.success) {
      await _fetch();
      widget.onChanged();
    }
  }

  final _statusColor = const {
    'planned': Color(0xFF2E7D32),
    'visited': Color(0xFF1565C0),
    'cancelled': Color(0xFFC62828),
  };
  final _statusLabel = const {
    'planned': 'Rencana',
    'visited': 'Sudah didaki',
    'cancelled': 'Batal',
  };

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.green));
    }
    if (_error != null) {
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.cloud_off, size: 48, color: AppColors.sage),
        const SizedBox(height: 12),
        Text(_error!),
        TextButton(onPressed: _fetch, child: const Text('Coba lagi')),
      ]));
    }
    if (_items.isEmpty) {
      return const Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.bookmark_border, size: 56, color: AppColors.sage),
        SizedBox(height: 12),
        Text('Belum ada wishlist di kategori ini'),
      ]));
    }

    return RefreshIndicator(
      onRefresh: _fetch,
      color: AppColors.green,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final item = _items[i];
          return _WishlistCard(
            key: ValueKey(item.id),
            item: item,
            savedImageUrl: _images[item.id],
            color: _statusColor[item.status] ?? AppColors.green,
            label: _statusLabel[item.status] ?? item.status,
            onEdit: () => _edit(item),
            onDelete: () => _delete(item),
          );
        },
      ),
    );
  }
}

// ── Card wishlist dengan foto ─────────────────────────────────────────────────

class _WishlistCard extends StatefulWidget {
  const _WishlistCard({
    super.key,
    required this.item,
    required this.savedImageUrl,
    required this.color,
    required this.label,
    required this.onEdit,
    required this.onDelete,
  });
  final Wishlist item;
  final String? savedImageUrl;
  final Color color;
  final String label;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_WishlistCard> createState() => _WishlistCardState();
}

class _WishlistCardState extends State<_WishlistCard> {
  // Cache per id gunung, biar nggak fetch ulang saat refresh / pindah tab
  static final Map<int, Future<String?>> _imageCache = {};
  String? _imageUrl;

  @override
  void initState() {
    super.initState();
    final m = widget.item.mountain;
    _imageUrl = widget.savedImageUrl ??
        _validUrl(m?.imageUrl) ??
        _validUrl(m?.imageThumbUrl);
    if (_imageUrl == null) _loadImage();
  }

  Future<void> _loadImage() async {
    final id = widget.item.mountainId;
    final future = _imageCache.putIfAbsent(id, () async {
      try {
        final res = await ApiService.instance.get<Map<String, dynamic>>(
          ApiConstants.mountainContent(id),
          dataParser: (v) => Map<String, dynamic>.from(v as Map),
        );
        final image = res.data?['image'];
        if (image is Map) {
          return _validUrl(image['url'] ?? image['thumbnail_url']);
        }
      } catch (_) {}
      return null;
    });

    final url = await future;
    if (url == null) _imageCache.remove(id); // biar bisa dicoba lagi nanti
    if (!mounted || url == null) return;
    setState(() => _imageUrl = url);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final m = item.mountain;
    final name = m?.name ?? 'Gunung #${item.mountainId}';
    final heightText = m == null ? '-' : '${_fmtHeight(m.heightMeters)} mdpl';
    final islandName = m?.island?.name;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Foto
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
                          color: widget.color,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          widget.label,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800),
                      ),
                      Text(
                        islandName == null
                            ? heightText
                            : '$heightText · $islandName',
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
                      child: _Btn(
                          label: 'Edit',
                          filled: true,
                          onPressed: widget.onEdit),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Btn(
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

class _Btn extends StatelessWidget {
  const _Btn(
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