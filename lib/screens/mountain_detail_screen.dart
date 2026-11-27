import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/island_collection.dart';
import '../models/mountain.dart';
import '../services/api_service.dart';

class MountainDetailScreen extends StatefulWidget {
  const MountainDetailScreen({super.key, required this.id, this.mountain});
  final int id;
  final Mountain? mountain;

  @override
  State<MountainDetailScreen> createState() => _MountainDetailScreenState();
}

class _MountainDetailScreenState extends State<MountainDetailScreen> {
  bool _loading = true;
  String? _error;
  Mountain? _mountain;
  bool _historyExpanded = false;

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
    final res = await ApiService.instance.get<Mountain>(
      '${ApiConstants.mountains}/${widget.id}',
      dataParser: (v) => Mountain.fromJson(Map<String, dynamic>.from(v as Map)),
    );
    if (!mounted) {
      return;
    }
    if (res.success && res.data != null) {
      final mountain = res.data!;
      final contentRes = await ApiService.instance.get<Map<String, dynamic>>(
        ApiConstants.mountainContent(widget.id),
        dataParser: (v) => Map<String, dynamic>.from(v as Map),
      );
      if (!mounted) return;
      final content = contentRes.data;
      if (content == null) {
        _mountain = mountain;
      } else {
        final rawImage = content['image'];
        final image = rawImage is Map
            ? Map<String, dynamic>.from(rawImage)
            : const <String, dynamic>{};
        _mountain = mountain.copyWith(
          imageUrl: image['url'] as String?,
          imageThumbUrl:
              image['thumbnail_url'] as String? ?? image['url'] as String?,
          imageCredit: image['credit'] as String?,
          imageLicense: image['license'] as String?,
          imageLicenseUrl: image['license_url'] as String?,
          imageSourceUrl: image['source_url'] as String?,
          history: content['history'] as String?,
          historySourceUrl: content['history_source_url'] as String?,
          historyLicense: content['history_license'] as String?,
          historyLicenseUrl: content['history_license_url'] as String?,
          wikipediaUrl: content['history_source_url'] as String?,
        );
      }
    } else {
      _error = res.message ?? 'Data detail gunung tidak tersedia';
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
          padding: const EdgeInsets.all(10),
          child: GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.chevron_left,
                  color: AppColors.charcoal, size: 24),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.green))
          : _error != null
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.cloud_off, size: 48, color: AppColors.sage),
                  const SizedBox(height: 12),
                  Text(_error!),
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
        _buildHero(m),

        // ── Info card ─────────────────────────────────────────────────
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          _InfoRow(
                              label: 'Pulau',
                              value: m.island?.name ?? 'Pulau belum diketahui'),
                          const Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: Color(0xFFEEEEEE)),
                          _InfoRow(
                              label: 'Provinsi',
                              value: m.province ?? 'Belum tersedia'),
                          const Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: Color(0xFFEEEEEE)),
                          _InfoRow(
                            label: 'Ketinggian',
                            value:
                                '${m.heightMeters.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')} mdpl',
                          ),
                          const Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: Color(0xFFEEEEEE)),
                          if (m.shape != null) ...[
                            _InfoRow(label: 'Bentuk', value: m.shape!),
                            const Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                color: Color(0xFFEEEEEE)),
                          ],
                          if (m.lastEruption != null) ...[
                            _InfoRow(
                                label: 'Letusan terakhir',
                                value: m.lastEruption!),
                            const Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                color: Color(0xFFEEEEEE)),
                          ],
                          if (m.latitude != null && m.longitude != null)
                            _InfoRow(
                                label: 'Koordinat',
                                value:
                                    '${m.latitude!.toStringAsFixed(4)}, ${m.longitude!.toStringAsFixed(4)}'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildHistory(m),
                    _buildAttribution(m),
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
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15)),
                      ),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHero(Mountain mountain) {
    final imageUrl =
        _validHttpUrl(mountain.imageUrl) ? mountain.imageUrl!.trim() : null;
    final height = MediaQuery.sizeOf(context).width >= 900 ? 400.0 : 300.0;
    final heightText =
        '${mountain.heightMeters.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')} mdpl';

    return SizedBox(
      width: double.infinity,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _heroFallback(),
          if (imageUrl != null)
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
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
                colors: [Color(0x22000000), Color(0xCC000000)],
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB8860B),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(heightText,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                ),
                const SizedBox(height: 8),
                Text(
                  mountain.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroFallback() => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4C9A6E), Color(0xFF1E4D35)],
          ),
        ),
      );

  Widget _buildHistory(Mountain mountain) {
    final history = mountain.history?.trim() ?? '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Sejarah',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.charcoal)),
          const SizedBox(height: 8),
          if (history.isEmpty)
            const Text('Sejarah belum tersedia',
                style: TextStyle(color: AppColors.charcoal))
          else ...[
            Text(
              history,
              maxLines: _historyExpanded ? null : 6,
              overflow: _historyExpanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              style: const TextStyle(height: 1.5, color: AppColors.charcoal),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () =>
                    setState(() => _historyExpanded = !_historyExpanded),
                child: Text(_historyExpanded ? 'Tutup' : 'Selengkapnya'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAttribution(Mountain mountain) {
    final credit = mountain.imageCredit?.trim();
    final license = mountain.imageLicense?.trim();
    final imageLicenseUrl = mountain.imageLicenseUrl?.trim();
    final hasCredit = credit != null && credit.isNotEmpty;
    final hasLicense = license != null && license.isNotEmpty;
    final history = mountain.history?.trim() ?? '';
    final historySource = mountain.historySourceUrl?.trim();
    final historyLicense = mountain.historyLicense?.trim();
    final historyLicenseUrl = mountain.historyLicenseUrl?.trim();
    final historyUri =
        _validHttpUrl(historySource) ? Uri.tryParse(historySource!) : null;
    final host = historyUri?.host.toLowerCase() ?? '';
    final historyIsWikipedia = history.isNotEmpty &&
        historyUri != null &&
        (host == 'wikipedia.org' || host.endsWith('.wikipedia.org'));
    final wikipediaUrl = mountain.wikipediaUrl?.trim();
    final imageSource = mountain.imageSourceUrl?.trim();

    if (!hasCredit &&
        !hasLicense &&
        !_validHttpUrl(imageLicenseUrl) &&
        !_validHttpUrl(imageSource) &&
        !_validHttpUrl(historySource) &&
        (historyLicense == null || historyLicense.isEmpty) &&
        !_validHttpUrl(historyLicenseUrl) &&
        !_validHttpUrl(wikipediaUrl)) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasCredit && hasLicense)
            Text('Foto: $credit ($license)',
                style: const TextStyle(fontSize: 12, color: AppColors.charcoal))
          else if (hasCredit)
            Text('Foto: $credit',
                style: const TextStyle(fontSize: 12, color: AppColors.charcoal))
          else if (hasLicense)
            Text('Lisensi foto: $license',
                style:
                    const TextStyle(fontSize: 12, color: AppColors.charcoal)),
          if (_validHttpUrl(imageSource))
            _SourceLink(label: 'Sumber foto', url: imageSource!),
          if (_validHttpUrl(imageLicenseUrl))
            _SourceLink(label: 'Lisensi foto', url: imageLicenseUrl!),
          if (historyIsWikipedia)
            _SourceLink(
                label: 'Teks: Wikipedia (CC BY-SA)', url: historySource!)
          else if (_validHttpUrl(historySource))
            _SourceLink(label: 'Sumber sejarah', url: historySource!),
          if (historyLicense != null && historyLicense.isNotEmpty)
            Text('Lisensi teks: $historyLicense',
                style:
                    const TextStyle(fontSize: 12, color: AppColors.charcoal)),
          if (_validHttpUrl(historyLicenseUrl))
            _SourceLink(
                label: 'Ketentuan lisensi teks', url: historyLicenseUrl!),
          if (!historyIsWikipedia && _validHttpUrl(wikipediaUrl))
            _SourceLink(label: 'Wikipedia', url: wikipediaUrl!),
        ],
      ),
    );
  }

  bool _validHttpUrl(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }
}

class _SourceLink extends StatelessWidget {
  const _SourceLink({required this.label, required this.url});
  final String label;
  final String url;

  Future<void> _open(BuildContext context) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tautan sumber tidak dapat dibuka')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: () => _open(context),
        icon: const Icon(Icons.open_in_new, size: 14),
        label: Text(label),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          alignment: Alignment.centerLeft,
          textStyle: const TextStyle(fontSize: 12),
        ),
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.charcoal.withValues(alpha: 0.6),
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: AppColors.charcoal,
              ),
            ),
          ),
        ],
      ),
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
        if (v is List) {
          return v
              .map((e) => IslandCollection.fromJson(
                  Map<String, dynamic>.from(e as Map)))
              .toList();
        }
        return <IslandCollection>[];
      },
    );
    if (!mounted) return;
    setState(() {
      _collections = res.data ?? [];
      _loading = false;
    });
  }

  bool _validHttpUrl(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  Future<void> _save() async {
    if (_selectedId == null) return;
    setState(() => _saving = true);

    final img = widget.mountain.imageUrl?.trim();

    // `_selectedId` = id koleksi (island_collections). Backend yang menentukan
    // island_id dari koleksi tersebut.
    final res = await ApiService.instance.post(
      ApiConstants.wishlists,
      body: {
        'island_collection_id': _selectedId,
        'mountain_id': widget.mountain.id,
        'title': widget.mountain.name,
        'status': 'planned',
        if (_validHttpUrl(img)) 'image_url': img,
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
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(context).padding.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Simpan ke Koleksi',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: AppColors.charcoal)),
          const SizedBox(height: 4),
          Text('Pilih koleksi untuk ${widget.mountain.name}',
              style: TextStyle(
                  fontSize: 13,
                  color: AppColors.charcoal.withValues(alpha: 0.55))),
          const SizedBox(height: 20),
          if (_loading)
            const Center(
                child: CircularProgressIndicator(color: AppColors.green))
          else if (_collections.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text('Belum ada koleksi. Buat koleksi dulu.',
                  style: TextStyle(
                      color: AppColors.charcoal.withValues(alpha: 0.5))),
            )
          else
            ...List.generate(_collections.length, (i) {
              final col = _collections[i];
              final selected = col.id == _selectedId;
              return GestureDetector(
                onTap: () => setState(() => _selectedId = col.id),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color:
                          selected ? AppColors.green : const Color(0xFFDDDDDD),
                      width: selected ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: selected ? AppColors.green : Colors.grey,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Text(col.title,
                        style: TextStyle(
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.normal,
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
                disabledBackgroundColor:
                    AppColors.charcoal.withValues(alpha: 0.4),
                shape: const StadiumBorder(),
                elevation: 0,
              ),
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Simpan',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}
