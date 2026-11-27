import 'package:flutter/material.dart';

/// Thumbnail gunung berbentuk kotak rounded dengan gradient hijau.
/// Dipakai di list gunung dan koleksi.
class MountainThumb extends StatelessWidget {
  const MountainThumb({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4C9A6E), Color(0xFF1E4D35)],
        ),
      ),
    );
  }
}
