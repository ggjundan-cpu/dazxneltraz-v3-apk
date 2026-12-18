import 'dart:ui';
import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'app_background.dart';
import 'comic_style.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactPage extends StatefulWidget {
  const ContactPage({super.key});

  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> with TickerProviderStateMixin {
  // ===== Neo Brutal — ikuti AppTheme =====
  Color get _bgDark => const Color(0xFF050505);
  Color get _cardColor => AppTheme.instance.card;
  Color get _surfaceColor => AppTheme.instance.surface;
  Color get _accentColor => const Color(0xFF00DDFF);
  Color get _accentSoft => AppTheme.instance.accentSoft;
  Color get _textPrimary => AppTheme.instance.textPrimary;
  Color get _textSecondary => AppTheme.instance.textSecondary;
  Color get _borderColor => AppTheme.instance.border;
  Color get _glowColor => AppTheme.instance.accent;

  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late AnimationController _entranceController;
  late AnimationController _scanController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _rotateController = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
    _entranceController = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
    _scanController = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    _entranceController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  // ===== Fungsi tidak diubah sama sekali =====
  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: _accentColor, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: NeoBrutal.card(color: _accentColor, radius: 10, shadowX: 3, shadowY: 3, borderWidth: 2.5),
          child: Text(
            "CUSTOMER SERVICE",
            style: TextStyle(
              color: AppTheme.instance.iconOnAccent,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              fontFamily: 'Rajdhani',
              letterSpacing: 1.5,
            ),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  _accentSoft.withOpacity(0.6),
                  _accentColor,
                  _accentSoft.withOpacity(0.6),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          // ===== Layer 1: base gradient background =====
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.6),
                  radius: 1.4,
                  colors: [
                    _accentSoft.withOpacity(0.06),
                    _bgDark,
                  ],
                ),
              ),
            ),
          ),

          // ===== Layer 2: subtle moving grid pattern =====
          Positioned.fill(
            child: Opacity(
              opacity: 0.05,
              child: CustomPaint(
                painter: _GridPainter(color: _accentColor),
              ),
            ),
          ),

          // ===== Layer 3: floating glow orbs (ambient, halus) =====
          AnimatedBuilder(
            animation: _rotateController,
            builder: (context, _) {
              final angle = _rotateController.value * 2 * 3.14159;
              return Stack(
                children: [
                  Positioned(
                    top: 60 + 20 * (1 + 0.6 * (angle.remainder(6.28) / 6.28)),
                    right: -40,
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [_accentColor.withOpacity(0.10), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 120,
                    left: -60,
                    child: Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [_accentSoft.withOpacity(0.08), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // ===== Layer 4: faint scanline sweep =====
          AnimatedBuilder(
            animation: _scanController,
            builder: (context, _) {
              return Positioned(
                top: (_scanController.value) * MediaQuery.of(context).size.height,
                left: 0,
                right: 0,
                child: Container(
                  height: 90,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        _accentColor.withOpacity(0.025),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // ===== Top blur fade =====
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 180,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [_accentColor.withOpacity(0.05), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),

          // ===== Main content =====
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: FadeTransition(
                opacity: _entranceController,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
                      .animate(CurvedAnimation(parent: _entranceController, curve: Curves.easeOutCubic)),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),

                      // ===== Icon utama dengan ring berlapis & pulse =====
                      SizedBox(
                        width: 160,
                        height: 160,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // outer rotating dashed-ish ring
                            AnimatedBuilder(
                              animation: _rotateController,
                              builder: (context, _) => Transform.rotate(
                                angle: _rotateController.value * 2 * 3.14159,
                                child: CustomPaint(
                                  size: const Size(160, 160),
                                  painter: _DashedRingPainter(color: _accentColor.withOpacity(0.35)),
                                ),
                              ),
                            ),
                            // pulsing glow ring
                            AnimatedBuilder(
                              animation: _pulseController,
                              builder: (context, _) {
                                final t = _pulseController.value;
                                return Container(
                                  width: 130 + (t * 10),
                                  height: 130 + (t * 10),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _accentColor.withOpacity(0.5 - t * 0.3),
                                      width: 1.4,
                                    ),
                                  ),
                                );
                              },
                            ),
                            // core circle
                            Container(
                              width: 116,
                              height: 116,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [_accentColor.withOpacity(0.18), Colors.transparent],
                                ),
                                border: Border.all(color: _accentColor.withOpacity(0.6), width: 2),
                                boxShadow: [
                                  BoxShadow(color: _glowColor.withOpacity(0.45), blurRadius: 32),
                                ],
                              ),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.all(18),
                                  decoration: BoxDecoration(
                                    color: _accentColor.withOpacity(0.18),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(color: _accentSoft.withOpacity(0.3), blurRadius: 14),
                                    ],
                                  ),
                                  child: Icon(Icons.support_agent_rounded, size: 48, color: _accentColor),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      ShaderMask(
                        shaderCallback: (bounds) =>
                            LinearGradient(colors: [_textPrimary, _accentColor]).createShader(bounds),
                        child: Text(
                          "BUTUH BANTUAN?",
                          style: TextStyle(
                            color: _textPrimary,
                            fontSize: 30,
                            fontFamily: 'Rajdhani',
                            fontWeight: FontWeight.bold,
                            letterSpacing: 3,
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // status pill dengan dot berkedip
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                        decoration: BoxDecoration(
                          color: _surfaceColor,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.black, width: 2.5),
                          boxShadow: [
                            const BoxShadow(color: Colors.black, blurRadius: 0, offset: Offset(4, 4)),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedBuilder(
                              animation: _pulseController,
                              builder: (context, _) => Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _accentColor,
                                  boxShadow: [
                                    BoxShadow(
                                      color: _glowColor.withOpacity(0.5 + _pulseController.value * 0.5),
                                      blurRadius: 6 + _pulseController.value * 4,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "24/7 SUPPORT AVAILABLE",
                              style: TextStyle(
                                color: _accentColor,
                                fontSize: 10,
                                fontFamily: 'Rajdhani',
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      Text(
                        "Hubungi tim kami melalui platform sosial media resmi di bawah ini.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _textSecondary,
                          fontSize: 13,
                          fontFamily: 'Rajdhani',
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 36),

                      // divider kecil dengan label section
                      _sectionDivider("PILIH PLATFORM"),

                      const SizedBox(height: 24),

                      Column(
                        children: [
                          _AnimatedContactTile(
                            index: 0,
                            entrance: _entranceController,
                            label: "TELEGRAM",
                            sublabel: "Telegram Bguszsz fast",
                            icon: Icons.send_rounded,
                            color: const Color(0xFF00DDFF),
                            accentColor: _accentColor,
                            cardColor: _cardColor,
                            textPrimary: _textPrimary,
                            textSecondary: _textSecondary,
                            borderColor: _borderColor,
                            onTap: () => _launchUrl("https://t.me/dazxneltraz12"),
                          ),
                          const SizedBox(height: 16),
                          _AnimatedContactTile(
                            index: 1,
                            entrance: _entranceController,
                            label: "WHATSAPP",
                            sublabel: "not WhatsApp ",
                            icon: Icons.chat_rounded,
                            color: const Color(0xFF25D366),
                            accentColor: _accentColor,
                            cardColor: _cardColor,
                            textPrimary: _textPrimary,
                            textSecondary: _textSecondary,
                            borderColor: _borderColor,
                            onTap: () => _launchUrl(""),
                          ),
                          const SizedBox(height: 16),
                          _AnimatedContactTile(
                            index: 2,
                            entrance: _entranceController,
                            label: "TIKTOK",
                            sublabel: "Tiktok Bguszsz",
                            icon: Icons.music_note_rounded,
                            color: const Color(0xFF00F2EA),
                            accentColor: _accentColor,
                            cardColor: _cardColor,
                            textPrimary: _textPrimary,
                            textSecondary: _textSecondary,
                            borderColor: _borderColor,
                            onTap: () => _launchUrl("https://www.tiktok.com/@bgussss04?_r=1&_t=ZS-932NwfrWU5o"),
                          ),
                          const SizedBox(height: 16),
                          _AnimatedContactTile(
                            index: 3,
                            entrance: _entranceController,
                            label: "INSTAGRAM",
                            sublabel: "Behind the scenes",
                            icon: Icons.camera_alt_rounded,
                            color: AppTheme.instance.accent,
                            accentColor: _accentColor,
                            cardColor: _cardColor,
                            textPrimary: _textPrimary,
                            textSecondary: _textSecondary,
                            borderColor: _borderColor,
                            onTap: () => _launchUrl(
                                "https://www.instagram.com/ramnexrora?igsh=MWM2MDl5NXg0bTJpNg=="),
                          ),
                        ],
                      ),

                      const SizedBox(height: 36),

                      // ===== Info card response time, dipercantik =====
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: _surfaceColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.black, width: 2.5),
                          boxShadow: [
                            const BoxShadow(color: Colors.black, blurRadius: 0, offset: Offset(4, 4)),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: _accentColor.withOpacity(0.15),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.black, width: 2.5),
                              ),
                              child: Icon(Icons.shield_moon, color: _accentColor, size: 20),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "RESPONSE TIME",
                                    style: TextStyle(
                                      color: _textSecondary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Biasanya membalas dalam < 30 menit",
                                    style: TextStyle(color: _textPrimary, fontSize: 12.5, height: 1.3),
                                  ),
                                ],
                              ),
                            ),
                            AnimatedBuilder(
                              animation: _pulseController,
                              builder: (context, _) => Icon(
                                Icons.access_time,
                                color: _accentColor.withOpacity(0.7 + _pulseController.value * 0.3),
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      _sectionDivider(""),

                      const SizedBox(height: 14),

                      Center(
                        child: Text(
                          "© 2026 Official Support • All rights reserved",
                          style: TextStyle(
                            color: _textSecondary.withOpacity(0.5),
                            fontSize: 10,
                            fontFamily: 'Rajdhani',
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionDivider(String label) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.transparent, _borderColor]),
            ),
          ),
        ),
        if (label.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              label,
              style: TextStyle(
                color: _textSecondary.withOpacity(0.7),
                fontSize: 10,
                fontFamily: 'Rajdhani',
                letterSpacing: 1.5,
              ),
            ),
          ),
        ],
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [_borderColor, Colors.transparent]),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tile kontak interaktif dengan animasi tap & entrance stagger.
/// Tidak mengubah logic apapun — hanya membungkus tampilan asli dengan lebih banyak detail visual.
class _AnimatedContactTile extends StatefulWidget {
  final int index;
  final Animation<double> entrance;
  final String label;
  final String sublabel;
  final IconData icon;
  final Color color;
  final Color accentColor;
  final Color cardColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderColor;
  final VoidCallback onTap;

  const _AnimatedContactTile({
    required this.index,
    required this.entrance,
    required this.label,
    required this.sublabel,
    required this.icon,
    required this.color,
    required this.accentColor,
    required this.cardColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderColor,
    required this.onTap,
  });

  @override
  State<_AnimatedContactTile> createState() => _AnimatedContactTileState();
}

class _AnimatedContactTileState extends State<_AnimatedContactTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final start = (0.1 * widget.index).clamp(0.0, 0.6);
    final end = (start + 0.5).clamp(0.0, 1.0);
    final curved = CurvedAnimation(
      parent: widget.entrance,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) {
        return Opacity(
          opacity: curved.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset((1 - curved.value.clamp(0.0, 1.0)) * 30, 0),
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            decoration: BoxDecoration(
              color: widget.cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _pressed ? widget.color.withOpacity(0.5) : widget.borderColor,
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: _pressed ? 4 : 10,
                  offset: Offset(0, _pressed ? 2 : 5),
                ),
                if (_pressed)
                  BoxShadow(
                    color: widget.color.withOpacity(0.18),
                    blurRadius: 18,
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  // subtle diagonal sheen
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.04,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [widget.color, Colors.transparent, Colors.transparent],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // left accent strip
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 4,
                    child: Container(
                      decoration: BoxDecoration(
                        color: widget.color,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                          bottomLeft: Radius.circular(20),
                        ),
                        boxShadow: [BoxShadow(color: widget.color.withOpacity(0.5), blurRadius: 6)],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: widget.color.withOpacity(0.15),
                                shape: BoxShape.circle,
                                border: Border.all(color: widget.color.withOpacity(0.4), width: 1),
                                boxShadow: [
                                  BoxShadow(color: widget.color.withOpacity(0.15), blurRadius: 8),
                                ],
                              ),
                              child: Icon(widget.icon, color: widget.color, size: 22),
                            ),
                            const SizedBox(width: 18),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.label,
                                  style: TextStyle(
                                    color: widget.textPrimary,
                                    fontSize: 16,
                                    fontFamily: 'Rajdhani',
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color.withOpacity(0.8)),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      widget.sublabel,
                                      style: TextStyle(color: widget.textSecondary, fontSize: 10.5),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: widget.accentColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.arrow_forward, color: widget.color, size: 16),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Grid halus untuk tekstur background, pengganti NetworkImage agar
/// tidak bergantung pada koneksi internet dan tidak ada resiko error loading image.
class _GridPainter extends CustomPainter {
  final Color color;
  _GridPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.5;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) => false;
}

/// Ring putus-putus dekoratif di sekitar icon utama.
class _DashedRingPainter extends CustomPainter {
  final Color color;
  _DashedRingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final radius = size.width / 2;
    final center = Offset(size.width / 2, size.height / 2);
    const dashCount = 28;
    const gapFraction = 0.45;

    for (int i = 0; i < dashCount; i++) {
      final startAngle = (i / dashCount) * 2 * 3.14159;
      final sweep = (2 * 3.14159 / dashCount) * (1 - gapFraction);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRingPainter oldDelegate) => false;
}
