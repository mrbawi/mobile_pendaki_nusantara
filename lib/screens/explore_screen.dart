import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/mountain.dart';
import '../services/api_service.dart';
import '../widgets/mountain_illustration.dart';
import '../widgets/mountain_thumb.dart';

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
  final _searchCtrl = TextEditingController();
  final _scroll = ScrollController();
  String _selectedIsland = 'Semua';
  final _islandFilters = ['Semua', 'Sumatra', 'Jawa', 'Bali', 'Lombok', 'Sulawesi', 'Kalimantan'];

  @override
  void initState() {
    super.initState();
    _fetchMountains();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200
        && !_loadingMore && _hasMore) {
      _fetchMore();
    }
  }

  Future<void> _fetchMountains({bool reset = false}) async {
    if (reset) {
      setState(() { _page = 1; _hasMore = true; _mountains = []; _loading = true; _error = null; });
    }
    final query = <String, String>{'page': '$_page'};
    if (_searchCtrl.text.isNotEmpty) query['search'] = _searchCtrl.text;
    if (_selectedIsland != 'Semua') query['island'] = _selectedIsland;

    final res = await ApiService.instance.get<List<Mountain>>(
      ApiConstants.mountains,
      query: query,
      dataParser: (v) {
        if (v is List) return v.map((e) => Mountain.fromJson(Map<String, dynamic>.from(e as Map))).toList();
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
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 14),
                    // Search bar
                    TextField(
                      controller: _searchCtrl,
                      onSubmitted: (_) => _fetchMountains(reset: true),
                      decoration: InputDecoration(
                        hintText: 'Cari nama gunung',
                        hintStyle: TextStyle(color: AppColors.charcoal.withValues(alpha: 0.4), fontSize: 14),
                        prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 20),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(100), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(100), borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(100), borderSide: BorderSide.none),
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
            child: SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _islandFilters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final label = _islandFilters[i];
                  final selected = label == _selectedIsland;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedIsland = label);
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
                      child: Text(label, style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.charcoal,
                      )),
                    ),
                  );
                },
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
                        TextButton(onPressed: () => _fetchMountains(reset: true), child: const Text('Coba lagi')),
                      ]))
                    : _mountains.isEmpty
                        ? const Center(child: Text('Tidak ada gunung ditemukan'))
                        : Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: ListView.separated(
                                controller: _scroll,
                                padding: const EdgeInsets.only(bottom: 100),
                                itemCount: _mountains.length + (_loadingMore ? 1 : 0),
                                separatorBuilder: (_, __) => const Divider(height: 1, indent: 82, color: Color(0xFFEEEEEE)),
                                itemBuilder: (context, i) {
                                  if (i == _mountains.length) {
                                    return const Padding(padding: EdgeInsets.all(16),
                                      child: Center(child: CircularProgressIndicator(color: AppColors.green)));
                                  }
                                  final m = _mountains[i];
                                  return InkWell(
                                    onTap: () => context.push('/explore/${m.id}', extra: m),
                                    borderRadius: BorderRadius.circular(16),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                      child: Row(children: [
                                        const MountainThumb(size: 52),
                                        const SizedBox(width: 14),
                                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                          Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                                          Text(m.island?.name ?? '-', style: TextStyle(fontSize: 12, color: AppColors.charcoal.withValues(alpha: 0.5))),
                                        ])),
                                        Text('${m.heightMeters.toStringAsFixed(0)} m',
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.charcoal)),
                                      ]),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
