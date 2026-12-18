import 'package:flutter/material.dart';
import 'theme_manager.dart';

/// Logo Spotify — bisa tanpa latar (hanya glyph)
class SpotifyLogo extends StatelessWidget {
  final double size;
  final Color color;
  final Color? backgroundColor;

  const SpotifyLogo({
    super.key,
    this.size = 36,
    this.color = const Color(0xFF1DB954),
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final glyph = CustomPaint(
      painter: _SpotifyGlyphPainter(color: color),
      size: Size(size, size),
    );
    if (backgroundColor == null) {
      return SizedBox(width: size, height: size, child: glyph);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      child: glyph,
    );
  }
}

class _SpotifyGlyphPainter extends CustomPainter {
  final Color color;
  _SpotifyGlyphPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    paint.strokeWidth = w * 0.095;

    final path1 = Path();
    path1.moveTo(w * 0.22, h * 0.38);
    path1.cubicTo(w * 0.42, h * 0.28, w * 0.62, h * 0.28, w * 0.82, h * 0.36);
    canvas.drawPath(path1, paint);

    paint.strokeWidth = w * 0.09;
    final path2 = Path();
    path2.moveTo(w * 0.25, h * 0.52);
    path2.cubicTo(w * 0.43, h * 0.43, w * 0.60, h * 0.43, w * 0.78, h * 0.51);
    canvas.drawPath(path2, paint);

    paint.strokeWidth = w * 0.085;
    final path3 = Path();
    path3.moveTo(w * 0.28, h * 0.66);
    path3.cubicTo(w * 0.44, h * 0.58, w * 0.58, h * 0.58, w * 0.73, h * 0.65);
    canvas.drawPath(path3, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
