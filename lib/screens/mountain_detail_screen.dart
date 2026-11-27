import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/island_collection.dart';
import '../models/mountain.dart';
import '../services/api_service.dart';
import '../widgets/mountain_illustration.dart';

class MountainDetailScreen extends StatefulWidget {
  const MountainDetailScreen({super.key, required this.id, this.mountain});
  final int id;
  final Mountain? mountain;

  @override
  State<MountainDetailScreen> createState() => _MountainDetailScreenState();
}

class _MountainDetailScreenState extends State<MountainDetailScreen> {
  bool _loading = false;
  String? _error;
  Mountain? _mountain;

  @override
  void initState() {
    super.initState();
    _mountain = widget.mountain;
    if (_mountain == null) _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    final res = await ApiService.instance.get<Mountain>(
      '${ApiConstants.mountains}/${widget.id}',
      dataParser: (v) => Mountain.fromJson(Map<String, dynamic>.from(v as Map)),
    );
    if (!mounted) return;
    if (res.success) {
      _mountain = res.data;
    } else {
      _error = res.message ?? 'Gagal memuat detail gunung';
    }
    setState(() => _loading = false);
  }

  void _showSaveToCollection() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SaveToCollectionSheet(mountain: _mountain!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = _mountain;
    return Scaffold(
      backgroundColor: const Color(0xFFF0EBE0),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.chevron_left, color: AppColors.charcoal, size: 24),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.green))
          : _error != null
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.cloud_off, size: 48, color: AppColors.sage),
                  const SizedBox(height: 12), Text(_error!),
                  TextButton(onPressed: _fetch, child: const Text('Coba lagi')),
                ]))
              : m == null
                  ? const Center(child: Text('Data tidak ditemukan'))
                  : _buildContent(context, m),
    );
  }

  Widget _buildContent(BuildContext context, Mountain m) {
    return Column(
      children: [
        // ── Ilustrasi gunung + info ───────────────────────────────────
        MountainIllustration(
          height: 300,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Badge ketinggian
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB8860B),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    '${m.heightMeters.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')} mdpl',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 8),
                Text(m.name,
                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),

        // ── Info card ─────────────────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      _InfoRow(label: 'Pulau', value: m.island?.name ?? '-'),
                      const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFFEEEEEE)),
                      if (m.shape != null) ...[
                        _InfoRow(label: 'Bentuk', value: m.shape!),
                        const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFFEEEEEE)),
                      ],
                      if (m.lastEruption != null) ...[
                        _InfoRow(label: 'Letusan terakhir', value: m.lastEruption!),
                        const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFFEEEEEE)),
                      ],
                      if (m.latitude != null && m.longitude != null)
                        _InfoRow(label: 'Koordinat',
                          value: '${m.latitude!.toStringAsFixed(4)}, ${m.longitude!.toStringAsFixed(4)}'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Tombol simpan ke koleksi
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _showSaveToCollection,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.charcoal,
                      shape: const StadiumBorder(),
                      elevation: 0,
                    ),
                    child: const Text('Simpan ke Koleksi',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(children: [
        Expanded(child: Text(label, style: TextStyle(
          color: AppColors.charcoal.withValues(alpha: 0.6), fontSize: 14))),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.charcoal)),
      ]),
    );
  }
}

// ── Bottom sheet simpan ke koleksi ────────────────────────────────────────────

class _SaveToCollectionSheet extends StatefulWidget {
  const _SaveToCollectionSheet({required this.mountain});
  final Mountain mountain;

  @override
  State<_SaveToCollectionSheet> createState() => _SaveToCollectionSheetState();
}

class _SaveToCollectionSheetState extends State<_SaveToCollectionSheet> {
  List<IslandCollection> _collections = [];
  int? _selectedId;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadCollections();
  }

  Future<void> _loadCollections() async {
    final res = await ApiService.instance.get<List<IslandCollection>>(
      ApiConstants.collections,
      dataParser: (v) {
        if (v is List) return v.map((e) => IslandCollection.fromJson(Map<String, dynamic>.from(e as Map))).toList();
        return <IslandCollection>[];
      },
    );
    if (!mounted) return;
    setState(() {
      _collections = res.data ?? [];
      _loading = false;
    });
  }

  Future<void> _save() async {
    if (_selectedId == null) return;
    setState(() => _saving = true);

    final res = await ApiService.instance.post(
      ApiConstants.wishlists,
      body: {
        'mountain_id': widget.mountain.id,
        'island_collection_id': _selectedId,
        'status': 'planned',
      },
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (res.success) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message ?? 'Tersimpan ke koleksi')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message ?? 'Gagal menyimpan')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).padding.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Simpan ke Koleksi',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.charcoal)),
          const SizedBox(height: 4),
          Text('Pilih koleksi untuk ${widget.mountain.name}',
            style: TextStyle(fontSize: 13, color: AppColors.charcoal.withValues(alpha: 0.55))),
          const SizedBox(height: 20),
          if (_loading)
            const Center(child: CircularProgressIndicator(color: AppColors.green))
          else if (_collections.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text('Belum ada koleksi. Buat koleksi dulu.',
                style: TextStyle(color: AppColors.charcoal.withValues(alpha: 0.5))),
            )
          else
            ...List.generate(_collections.length, (i) {
              final col = _collections[i];
              final selected = col.id == _selectedId;
              return GestureDetector(
                onTap: () => setState(() => _selectedId = col.id),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: selected ? AppColors.green : const Color(0xFFDDDDDD),
                      width: selected ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(children: [
                    Icon(
                      selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: selected ? AppColors.green : Colors.grey,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Text(col.title, style: TextStyle(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                      fontSize: 15,
                      color: AppColors.charcoal,
                    )),
                  ]),
                ),
              );
            }),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: (_selectedId == null || _saving) ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.charcoal,
                disabledBackgroundColor: AppColors.charcoal.withValues(alpha: 0.4),
                shape: const StadiumBorder(),
                elevation: 0,
              ),
              child: _saving
                  ? const SizedBox(width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Simpan',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}
