import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/island_collection.dart';
import '../services/api_service.dart';
import '../widgets/mountain_illustration.dart';
import '../widgets/mountain_thumb.dart';

class CollectionsScreen extends StatefulWidget {
  const CollectionsScreen({super.key});

  @override
  State<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends State<CollectionsScreen> {
  bool _loading = true;
  String? _error;
  List<IslandCollection> _items = [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    final res = await ApiService.instance.get<List<IslandCollection>>(
      ApiConstants.collections,
      dataParser: (v) {
        if (v is List) return v.map((e) => IslandCollection.fromJson(Map<String, dynamic>.from(e as Map))).toList();
        return <IslandCollection>[];
      },
    );
    if (!mounted) return;
    if (res.success) {
      _items = res.data ?? [];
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
          TextButton(onPressed: () => ctx.pop(false), child: const Text('Batal')),
          TextButton(onPressed: () => ctx.pop(true),
            child: const Text('Hapus', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (confirm != true) return;
    final res = await ApiService.instance.delete('${ApiConstants.collections}/${item.id}');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.success ? (res.message ?? 'Koleksi dihapus') : (res.message ?? 'Gagal menghapus'))));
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
                    Text('Koleksi Saya',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w700)),
                    GestureDetector(
                      onTap: () async {
                        final result = await context.push<bool>('/collections/form');
                        if (result == true) _fetch();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: const Text('+ Tambah',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.charcoal)),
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
                ? const Center(child: CircularProgressIndicator(color: AppColors.green))
                : _error != null
                    ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.cloud_off, size: 48, color: AppColors.sage),
                        const SizedBox(height: 12), Text(_error!),
                        TextButton(onPressed: _fetch, child: const Text('Coba lagi')),
                      ]))
                    : _items.isEmpty
                        ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.auto_stories, size: 56, color: AppColors.sage),
                            const SizedBox(height: 12),
                            const Text('Belum ada koleksi'),
                            const SizedBox(height: 4),
                            Text('Tap + Tambah untuk memulai',
                              style: TextStyle(color: AppColors.charcoal.withValues(alpha: 0.5), fontSize: 12)),
                          ]))
                        : RefreshIndicator(
                            onRefresh: _fetch,
                            color: AppColors.green,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                              itemCount: _items.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 12),
                              itemBuilder: (context, i) => _CollectionCard(
                                item: _items[i],
                                onEdit: () async {
                                  final result = await context.push<bool>('/collections/form', extra: _items[i]);
                                  if (result == true) _fetch();
                                },
                                onDelete: () => _delete(_items[i]),
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.item, required this.onEdit, required this.onDelete});
  final IslandCollection item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const MountainThumb(size: 56),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.charcoal)),
              const SizedBox(height: 2),
              Text(item.island?.name ?? '-',
                style: const TextStyle(color: AppColors.green, fontSize: 13, fontWeight: FontWeight.w500)),
            ])),
          ]),
          if (item.notes != null && item.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(item.notes!, style: TextStyle(fontSize: 13, color: AppColors.charcoal.withValues(alpha: 0.6))),
          ],
          const SizedBox(height: 14),
          Row(children: [
            _ActionButton(label: 'Edit', filled: true, onPressed: onEdit),
            const SizedBox(width: 10),
            _ActionButton(label: 'Hapus', filled: false, onPressed: onDelete),
          ]),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.label, required this.filled, required this.onPressed});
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
