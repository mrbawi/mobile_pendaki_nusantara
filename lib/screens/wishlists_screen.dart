import 'package:flutter/material.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/wishlist.dart';
import '../services/api_service.dart';
import '../widgets/mountain_illustration.dart';
import '../widgets/mountain_thumb.dart';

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
                    Text('Wishlist Pendakian',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 16),
                    // Chip tabs
                    Row(children: List.generate(_statuses.length, (i) {
                      final count = _counts[_statuses[i]] ?? 0;
                      final selected = _tab.index == i;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => _tab.animateTo(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: selected ? AppColors.charcoal : Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(color: selected ? AppColors.charcoal : Colors.white.withValues(alpha: 0.5)),
                            ),
                            child: Text(
                              count > 0 ? '${_labels[i]} $count' : _labels[i],
                              style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600,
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
              children: _statuses.map((status) => _WishlistTab(
                status: status,
                onChanged: _fetchCounts,
              )).toList(),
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

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    final res = await ApiService.instance.get<List<Wishlist>>(
      ApiConstants.wishlists,
      query: {'status': widget.status},
      dataParser: (v) {
        if (v is List) return v.map((e) => Wishlist.fromJson(Map<String, dynamic>.from(e as Map))).toList();
        return <Wishlist>[];
      },
    );
    if (!mounted) return;
    if (res.success) {
      _items = res.data ?? [];
    } else {
      _error = res.message ?? 'Gagal memuat wishlist';
    }
    setState(() => _loading = false);
  }

  Future<void> _delete(Wishlist item) async {
    final res = await ApiService.instance.delete('${ApiConstants.wishlists}/${item.id}');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.success ? (res.message ?? 'Dihapus') : (res.message ?? 'Gagal menghapus'))));
    if (res.success) { _fetch(); widget.onChanged(); }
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
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.green));
    if (_error != null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.cloud_off, size: 48, color: AppColors.sage),
      const SizedBox(height: 12), Text(_error!),
      TextButton(onPressed: _fetch, child: const Text('Coba lagi')),
    ]));
    }
    if (_items.isEmpty) {
      return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.bookmark_border, size: 56, color: AppColors.sage),
      SizedBox(height: 12),
      Text('Belum ada wishlist di kategori ini'),
    ]));
    }

    return RefreshIndicator(
      onRefresh: _fetch,
      color: AppColors.green,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final item = _items[i];
          final color = _statusColor[item.status] ?? AppColors.green;
          final label = _statusLabel[item.status] ?? item.status;
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const MountainThumb(size: 52),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.mountain?.name ?? 'Gunung #${item.mountainId}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.charcoal)),
                  const SizedBox(height: 2),
                  Text(
                    '$label · ${item.mountain?.heightMeters.toStringAsFixed(0) ?? '-'} m',
                    style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500),
                  ),
                ])),
              ]),
              if (item.notes != null && item.notes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(item.notes!, style: TextStyle(fontSize: 13, color: AppColors.charcoal.withValues(alpha: 0.6))),
              ],
              const SizedBox(height: 14),
              Row(children: [
                _Btn(label: 'Edit', filled: true, onPressed: () {}),
                const SizedBox(width: 10),
                _Btn(label: 'Hapus', filled: false, onPressed: () => _delete(item)),
              ]),
            ]),
          );
        },
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  const _Btn({required this.label, required this.filled, required this.onPressed});
  final String label;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: filled ? AppColors.charcoal : Colors.white,
          foregroundColor: filled ? Colors.white : AppColors.charcoal,
          elevation: 0,
          side: filled ? BorderSide.none : const BorderSide(color: Color(0xFFDDDDDD)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      ),
    );
  }
}
