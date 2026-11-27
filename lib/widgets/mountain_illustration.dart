import 'package:flutter/material.dart';

/// Latar belakang ilustrasi gunung bergaya flat/vector yang dipakai
/// di semua screen. Gradient hijau gelap di atas → krem di bawah,
/// dengan lingkaran (bulan/matahari) dan siluet pegunungan.
class MountainIllustration extends StatelessWidget {
  const MountainIllustration({
    super.key,
    this.height = 280,
    this.child,
  });

  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _MtnPainter()),
          if (child != null) child!,
        ],
      ),
    );
  }
}

class _MtnPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── Gradient background ──────────────────────────────────────────────
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF1A3D2B), // hijau sangat gelap
          Color(0xFF2E6B4F), // hijau medium
          Color(0xFF7DAF8A), // hijau muda
          Color(0xFFD4C5A0), // krem
        ],
        stops: [0.0, 0.35, 0.65, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // ── Elips / UFO (awan datar) ──────────────────────────────────────────
    final cloudPaint = Paint()..color = const Color(0xFF4A7A5F).withValues(alpha: 0.6);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.5, h * 0.22), width: 90, height: 22), cloudPaint);

    // ── Matahari / lingkaran kuning ───────────────────────────────────────
    final sunPaint = Paint()..color = const Color(0xFFD4A843).withValues(alpha: 0.85);
    canvas.drawCircle(Offset(w * 0.78, h * 0.28), 36, sunPaint);

    // ── Gunung belakang (kiri) ────────────────────────────────────────────
    final mtnBackL = Paint()..color = const Color(0xFF3D6B50);
    final pathBackL = Path()
      ..moveTo(0, h * 0.78)
      ..lineTo(w * 0.22, h * 0.42)
      ..lineTo(w * 0.44, h * 0.78)
      ..close();
    canvas.drawPath(pathBackL, mtnBackL);

    // ── Gunung belakang (kanan) ───────────────────────────────────────────
    final mtnBackR = Paint()..color = const Color(0xFF3D6B50);
    final pathBackR = Path()
      ..moveTo(w * 0.56, h * 0.78)
      ..lineTo(w * 0.78, h * 0.38)
      ..lineTo(w, h * 0.78)
      ..close();
    canvas.drawPath(pathBackR, mtnBackR);

    // ── Gunung utama (tengah) ─────────────────────────────────────────────
    final mtnMain = Paint()..color = const Color(0xFF2A5540);
    final pathMain = Path()
      ..moveTo(w * 0.1, h * 0.85)
      ..lineTo(w * 0.5, h * 0.28)
      ..lineTo(w * 0.9, h * 0.85)
      ..close();
    canvas.drawPath(pathMain, mtnMain);

    // ── Salju di puncak ───────────────────────────────────────────────────
    final snowPaint = Paint()..color = const Color(0xFFE8F0E8).withValues(alpha: 0.6);
    final snowPath = Path()
      ..moveTo(w * 0.5, h * 0.28)
      ..lineTo(w * 0.43, h * 0.42)
      ..lineTo(w * 0.57, h * 0.42)
      ..close();
    canvas.drawPath(snowPath, snowPaint);

    // ── Pohon kecil kiri ──────────────────────────────────────────────────
    final treePaint = Paint()..color = const Color(0xFF1E4030);
    for (int i = 0; i < 4; i++) {
      final tx = w * (0.08 + i * 0.065);
      final th = h * 0.12;
      final ty = h * 0.82;
      final treePath = Path()
        ..moveTo(tx, ty - th)
        ..lineTo(tx - 8, ty)
        ..lineTo(tx + 8, ty)
        ..close();
      canvas.drawPath(treePath, treePaint);
    }

    // ── Pohon kecil kanan ─────────────────────────────────────────────────
    for (int i = 0; i < 4; i++) {
      final tx = w * (0.68 + i * 0.065);
      final th = h * 0.12;
      final ty = h * 0.82;
      final treePath = Path()
        ..moveTo(tx, ty - th)
        ..lineTo(tx - 8, ty)
        ..lineTo(tx + 8, ty)
        ..close();
      canvas.drawPath(treePath, treePaint);
    }

    // ── Overlay gradasi transparan ke krem di bagian bawah ───────────────
    final fadePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          const Color(0xFFF0EBE0).withValues(alpha: 0.0),
          const Color(0xFFF0EBE0).withValues(alpha: 0.7),
          const Color(0xFFF0EBE0),
        ],
        stops: const [0.0, 0.5, 0.82, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), fadePaint);
  }

  @override
  bool shouldRepaint(_MtnPainter old) => false;
}
