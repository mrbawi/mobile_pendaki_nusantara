import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/api_constants.dart';
import '../constants/app_theme.dart';
import '../models/island.dart';
import '../models/island_collection.dart';
import '../services/api_service.dart';
import '../widgets/mountain_illustration.dart';

class CollectionFormScreen extends StatefulWidget {
  const CollectionFormScreen({super.key, this.existing});
  final IslandCollection? existing;

  @override
  State<CollectionFormScreen> createState() => _CollectionFormScreenState();
}

class _CollectionFormScreenState extends State<CollectionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _imageUrlCtrl = TextEditingController();
  bool _saving = false;
  bool _loadingIslands = true;
  List<Island> _islands = [];
  Island? _selectedIsland;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _titleCtrl.text = widget.existing!.title;
      _notesCtrl.text = widget.existing?.notes ?? '';
      _imageUrlCtrl.text = widget.existing?.imageUrl ?? '';
    }
    _loadIslands();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    _imageUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadIslands() async {
    final res = await ApiService.instance.get<List<Island>>(
      ApiConstants.myIslands,
      dataParser: (v) {
        if (v is List) return v.map((e) => Island.fromJson(Map<String, dynamic>.from(e as Map))).toList();
        return <Island>[];
      },
    );
    if (!mounted) return;
    _islands = res.data ?? [];
    if (_isEdit && widget.existing?.islandId != null) {
      _selectedIsland = _islands.where((isl) => isl.id == widget.existing!.islandId).firstOrNull;
    }
    setState(() => _loadingIslands = false);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedIsland == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih pulau terlebih dahulu')));
      return;
    }
    setState(() => _saving = true);

    final body = {
      'island_id': _selectedIsland!.id,
      'title': _titleCtrl.text.trim(),
      if (_notesCtrl.text.isNotEmpty) 'notes': _notesCtrl.text.trim(),
      if (_imageUrlCtrl.text.isNotEmpty) 'image_url': _imageUrlCtrl.text.trim(),
    };

    final res = _isEdit
        ? await ApiService.instance.put('${ApiConstants.collections}/${widget.existing!.id}', body: body)
        : await ApiService.instance.post(ApiConstants.collections, body: body);

    if (!mounted) return;
    setState(() => _saving = false);

    if (res.success) {
      context.pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.firstError ?? res.message ?? 'Gagal menyimpan')));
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
            height: 140,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Text(
                  _isEdit ? 'Edit Koleksi' : 'Tambah Koleksi',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white, fontWeight: FontWeight.w700)),
              ),
            ),
          ),

          // ── Form card ─────────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Pulau dropdown
                        const Text('Pulau', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.charcoal)),
                        const SizedBox(height: 6),
                        _loadingIslands
                            ? const Row(children: [
                                SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.green)),
                                SizedBox(width: 10),
                                Text('Memuat pulau...', style: TextStyle(fontSize: 13)),
                              ])
                            : Container(
                                decoration: BoxDecoration(
                                  border: Border.all(color: const Color(0xFFDDDDDD)),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<Island>(
                                    value: _selectedIsland,
                                    isExpanded: true,
                                    hint: const Text('Pilih pulau', style: TextStyle(fontSize: 14)),
                                    items: _islands.map((isl) => DropdownMenuItem(
                                      value: isl,
                                      child: Text(isl.name),
                                    )).toList(),
                                    onChanged: (v) => setState(() => _selectedIsland = v),
                                  ),
                                ),
                              ),
                        const SizedBox(height: 16),

                        // Judul
                        const Text('Judul', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.charcoal)),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _titleCtrl,
                          decoration: _inputDeco('Koleksi Gunung Jawa'),
                          validator: (v) => v == null || v.isEmpty ? 'Judul wajib diisi' : null,
                        ),
                        const SizedBox(height: 16),

                        // Catatan
                        const Text('Catatan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.charcoal)),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _notesCtrl,
                          maxLines: 4,
                          decoration: _inputDeco('Tulis catatan singkat'),
                        ),
                        const SizedBox(height: 16),

                        // URL gambar
                        const Text('URL gambar', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.charcoal)),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _imageUrlCtrl,
                          keyboardType: TextInputType.url,
                          decoration: _inputDeco('https://example.com/image.jpg'),
                        ),
                        const SizedBox(height: 24),

                        // Tombol simpan
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _saving ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.charcoal,
                              shape: const StadiumBorder(),
                              elevation: 0,
                            ),
                            child: _saving
                                ? const SizedBox(width: 22, height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Koleksi',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Batal
                        Center(
                          child: GestureDetector(
                            onTap: () => context.pop(),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text('Batal',
                                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.charcoal, fontSize: 14)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDeco(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: AppColors.charcoal.withValues(alpha: 0.35), fontSize: 14),
    filled: true,
    fillColor: const Color(0xFFF8F8F8),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFDDDDDD))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFDDDDDD))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.green, width: 1.5)),
  );
}
