import 'theme_manager.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';

class AppBackground extends StatefulWidget {
  final Widget child;
  final bool showGlow;

  const AppBackground({
    super.key,
    required this.child,
    this.showGlow = true,
  });

  static Color get bg => AppTheme.instance.bg;
  static Color get bgCream => const Color(0xFFF0F4F8);
  static Color get accent => AppTheme.instance.accent;

  @override
  State<AppBackground> createState() => _AppBackgroundState();
}

class _AppBackgroundState extends State<AppBackground>
    with TickerProviderStateMixin {
  late final AnimationController _gridCtrl;
  late final AnimationController _laserCtrl;

  @override
  void initState() {
    super.initState();
    _gridCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 28),
    )..repeat();
    _laserCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
  }

  @override
  void dispose() {
    _gridCtrl.dispose();
    _laserCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppBackground.accent;
    final comic = AppTheme.instance.isComic3d;
    final isDark = !AppTheme.instance.isLight;
    // Laser Grid cyber: grid + glow di dark/original; comic tetap soft
    return ColoredBox(
      color: AppBackground.bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (comic || isDark) ...[
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _gridCtrl,
                builder: (_, __) => CustomPaint(
                  painter: _ModernGridPainter(
                    t: _gridCtrl.value,
                    color: accent.withOpacity(comic ? 0.06 : 0.08),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _gridCtrl,
                builder: (_, __) => CustomPaint(
                  painter: _DriftDotsPainter(
                    t: _gridCtrl.value,
                    color: accent,
                  ),
                ),
              ),
            ),
          ],
          if (widget.showGlow && (comic || isDark)) ...[
            Positioned(
              top: -120,
              right: -90,
              child: IgnorePointer(
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accent.withOpacity(isDark ? 0.22 : 0.18),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -80,
              left: -60,
              child: IgnorePointer(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFF0090).withOpacity(isDark ? 0.14 : 0.06),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          widget.child,
        ],
      ),
    );
  }
}

class _ModernGridPainter extends CustomPainter {
  final double t;
  final Color color;
  _ModernGridPainter({required this.t, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.35
      ..style = PaintingStyle.stroke;

    final shift = t * 28;
    const gap = 30.0;

    for (double x = -gap + (shift % gap); x < size.width + gap; x += gap) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = -gap + ((shift * 0.55) % gap); y < size.height + gap; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ModernGridPainter old) => old.t != t;
}

class _DriftDotsPainter extends CustomPainter {
  final double t;
  final Color color;
  _DriftDotsPainter({required this.t, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(42);
    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < 56; i++) {
      final baseX = rng.nextDouble() * size.width;
      final baseY = rng.nextDouble() * size.height;
      final speed = 0.12 + rng.nextDouble() * 0.4;
      final phase = rng.nextDouble();
      final drift = math.sin((t + phase) * 2 * math.pi * speed);
      final x = (baseX + drift * 14) % size.width;
      var y = (baseY - t * size.height * speed * 0.3) % size.height;
      if (y < 0) y += size.height;
      final opacity = 0.10 + rng.nextDouble() * 0.16;
      final r = 1.6 + rng.nextDouble() * 2.4;
      paint.color = color.withOpacity(opacity);
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DriftDotsPainter old) => old.t != t;
}

class _LaserScanPainter extends CustomPainter {
  final double t;
  final Color color;
  _LaserScanPainter({required this.t, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    
    final y = (t * (size.height + 40)) - 20;
    final laserH = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.transparent,
          color.withOpacity(0.0),
          color.withOpacity(0.40),
          color.withOpacity(0.85),
          color.withOpacity(0.40),
          color.withOpacity(0.0),
          Colors.transparent,
        ],
        stops: const [0.0, 0.15, 0.35, 0.5, 0.65, 0.85, 1.0],
      ).createShader(Rect.fromLTWH(0, y - 1.5, size.width, 3));
    canvas.drawRect(Rect.fromLTWH(0, y - 1.2, size.width, 2.4), laserH);

    
    final trail = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withOpacity(0.0),
          color.withOpacity(0.14),
          color.withOpacity(0.0),
        ],
      ).createShader(Rect.fromLTWH(0, y - 28, size.width, 28));
    canvas.drawRect(Rect.fromLTWH(0, y - 28, size.width, 28), trail);

    
    final t2 = (t + 0.35) % 1.0;
    final d = t2 * (size.width + size.height);
    final p0 = Offset(d - size.height, 0);
    final p1 = Offset(d, size.height);
    final diagPaint = Paint()
      ..color = color.withOpacity(0.32)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    canvas.drawLine(p0, p1, diagPaint);
    canvas.drawLine(
      p0,
      p1,
      Paint()
        ..color = color.withOpacity(0.55)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );

    
    final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi * 2);
    final nodePaint = Paint()
      ..color = color.withOpacity(0.16 + 0.22 * pulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    final nodes = [
      Offset(size.width * 0.18, size.height * 0.22),
      Offset(size.width * 0.82, size.height * 0.35),
      Offset(size.width * 0.65, size.height * 0.72),
      Offset(size.width * 0.28, size.height * 0.78),
    ];
    for (final n in nodes) {
      canvas.drawCircle(n, 3 + 2 * pulse, nodePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LaserScanPainter old) => old.t != t;
}
