import 'package:flutter/material.dart';

/// Thumbnail gunung berbentuk kotak rounded dengan gradient hijau.
/// Dipakai di list gunung dan koleksi.
class MountainThumb extends StatelessWidget {
  const MountainThumb({super.key, this.size = 56, this.imageThumbUrl});
  final double size;
  final String? imageThumbUrl;

  @override
  Widget build(BuildContext context) {
    final url = imageThumbUrl?.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: url == null || url.isEmpty
          ? _fallback()
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : _fallback(),
              errorBuilder: (context, error, stackTrace) => _fallback(),
            ),
    );
  }

  Widget _fallback() => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4C9A6E), Color(0xFF1E4D35)],
          ),
        ),
      );
}
