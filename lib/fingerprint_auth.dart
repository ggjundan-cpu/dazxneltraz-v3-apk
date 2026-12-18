import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'landing.dart';

const _kAuthTsKey = 'azurax_fp_auth_ts';
const _kCooldownMs = 30 * 60 * 1000;

class FingerprintAuthPage extends StatefulWidget {
  const FingerprintAuthPage({super.key});

  @override
  State<FingerprintAuthPage> createState() => _FingerprintAuthPageState();
}

class _FingerprintAuthPageState extends State<FingerprintAuthPage>
    with TickerProviderStateMixin {
  late AnimationController _rotateCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _scanCtrl;
  late AnimationController _rippleCtrl;
  late AnimationController _successCtrl;
  late AnimationController _meteorCtrl;
  late AnimationController _shakeCtrl;

  late Animation<double> _rotateAnim;
  late Animation<double> _pulseAnim;
  late Animation<double> _scanAnim;
  late Animation<double> _rippleAnim;
  late Animation<double> _successScale;
  late Animation<double> _shakeAnim;

  bool _checking = true;
  bool _isScanning = false;
  bool _isSuccess = false;
  bool _navigating = false;
  bool _showCredits = false;
  int _creditStep = 0; // 1=DANZVR21 dev, 2=DANZVR21 owner
  int _colorPhase = 0;

  static const List<Color> _scanColors = [
    Color(0xFF00DDFF),
    Color(0xFF00B4FF),
    Color(0xFF9B5CFF),
    Color(0xFFFFD600),
    Color(0xFFFF4DA6),
    Color(0xFF00E676),
  ];

  Color get _currentColor =>
      _isSuccess ? _scanColors[5] : _scanColors[_colorPhase.clamp(0, 5)];

  @override
  void initState() {
    super.initState();
    _initAnims();
    _checkCooldownAndMaybeSkip();
  }

  void _initAnims() {
    _rotateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _scanCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _successCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );

    _meteorCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );

    _rotateAnim = Tween<double>(begin: 0, end: 2 * math.pi).animate(
      CurvedAnimation(parent: _rotateCtrl, curve: Curves.linear),
    );
    _pulseAnim = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _scanAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _scanCtrl, curve: Curves.easeInOutCubic),
    );
    _rippleAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _rippleCtrl, curve: Curves.easeOut),
    );
    _successScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _successCtrl, curve: Curves.easeOutCubic),
    );
    _shakeAnim = Tween<double>(begin: -1.0, end: 1.0).animate(
      CurvedAnimation(parent: _shakeCtrl, curve: Curves.easeInOut),
    );

    _scanCtrl.addListener(_onScanTick);
    _scanCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_isSuccess) {
        _finishScan();
      }
    });
  }

  Future<void> _checkCooldownAndMaybeSkip() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt(_kAuthTsKey) ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (last > 0 && (now - last) < _kCooldownMs) {
        if (!mounted) return;
        _goNext(immediate: true);
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _checking = false);
  }

  Future<void> _saveAuthTimestamp() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kAuthTsKey, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {}
  }

  void _onScanTick() {
    final v = _scanCtrl.value;
    int phase;
    if (v < 0.18) {
      phase = 0;
    } else if (v < 0.36) {
      phase = 1;
    } else if (v < 0.54) {
      phase = 2;
    } else if (v < 0.72) {
      phase = 3;
    } else if (v < 0.90) {
      phase = 4;
    } else {
      phase = 5;
    }
    if (phase != _colorPhase) {
      setState(() => _colorPhase = phase);
      HapticFeedback.selectionClick(); // getar haptic saja, UI diam
    }
  }

  Future<void> _startScan() async {
    if (_isScanning || _isSuccess || _navigating || _checking) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _isScanning = true;
      _colorPhase = 0;
    });
    _rippleCtrl.forward(from: 0);
    _scanCtrl.forward(from: 0);
  }

  void _cancelScan() {
    if (!_isScanning || _isSuccess) return;
    _scanCtrl.stop();
    _scanCtrl.reset();
    setState(() {
      _isScanning = false;
      _colorPhase = 0;
    });
  }

  Future<void> _finishScan() async {
    if (_isSuccess || _navigating) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _isSuccess = true;
      _isScanning = false;
      _colorPhase = 5;
    });
    await _successCtrl.forward();
    await _saveAuthTimestamp();
    if (!mounted) return;
    // tahan success sebentar biar terasa
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    // 1) DANZVR21 owner — ngetik + jeda 4 detik
    setState(() {
      _showCredits = true;
      _creditStep = 1;
    });
    await Future.delayed(const Duration(milliseconds: 4000));
    if (!mounted) return;

    // crossfade ke DANZVR21 dev
    setState(() => _creditStep = 3);
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() => _creditStep = 2);
    await Future.delayed(const Duration(milliseconds: 4000));
    if (!mounted) return;

    // fade out → landing
    setState(() => _creditStep = 3);
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    _goNext();
  }


  Widget _buildCreditsOverlay() {
    Widget child;
    if (_creditStep == 1) {
      // anime = DANZVR21 owner
      child = const _CreditBlock(
        key: ValueKey('bag'),
        imagePath: 'assets/images/pp_watfordd.jpg',
        role: 'PEMILIK PROJECTS DAZXNELTRAZ V3',
        name: 'DANZVR21',
        accent: Color(0xFF60A5FA),
      );
    } else if (_creditStep == 2) {
      // foto mobil = DANZVR21 dev
      child = const _CreditBlock(
        key: ValueKey('wat'),
        imagePath: 'assets/images/pp_baguzz.jpg',
        role: 'DEVELOPER',
        name: 'DANZVR21',
        accent: Color(0xFF0080FF),
      );
    } else {
      child = const SizedBox.shrink(key: ValueKey('empty'));
    }

    return Container(
      // SOLID hitam — tidak tembus video
      color: const Color(0xFF05050A),
      width: double.infinity,
      height: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // meteor atas
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _meteorCtrl,
              builder: (_, __) => CustomPaint(
                painter: _MeteorPainter(
                  progress: _meteorCtrl.value,
                  color: const Color(0xFF0080FF),
                ),
              ),
            ),
          ),
          // animasi bawah layar (wave + particle)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 220,
            child: AnimatedBuilder(
              animation: _meteorCtrl,
              builder: (_, __) => CustomPaint(
                painter: _BottomAmbientPainter(
                  progress: _meteorCtrl.value,
                ),
              ),
            ),
          ),
          // kartu kredit di tengah
          SafeArea(
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 800),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (widget, anim) {
                  final fade = CurvedAnimation(
                    parent: anim,
                    curve: Curves.easeInOut,
                  );
                  final slide = Tween<Offset>(
                    begin: const Offset(0, 0.08),
                    end: Offset.zero,
                  ).animate(fade);
                  return FadeTransition(
                    opacity: fade,
                    child: SlideTransition(position: slide, child: widget),
                  );
                },
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _goNext({bool immediate = false}) {
    if (_navigating) return;
    _navigating = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const LandingPage(),
        transitionsBuilder: (_, anim, __, child) {
          final curved =
              CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
        transitionDuration: Duration(milliseconds: immediate ? 280 : 400),
      ),
    );
  }

  @override
  void dispose() {
    _rotateCtrl.dispose();
    _pulseCtrl.dispose();
    _scanCtrl.dispose();
    _rippleCtrl.dispose();
    _successCtrl.dispose();
    _meteorCtrl.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    if (_checking) {
      return const Scaffold(
        backgroundColor: Color(0xFF05050A),
        body: SizedBox.expand(),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF05050A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // fingerprint UI — fade out saat kredit
          AnimatedOpacity(
            opacity: _showCredits ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
            child: IgnorePointer(
              ignoring: _showCredits,
              child: AnimatedBuilder(
        animation: Listenable.merge([
          _rotateCtrl,
          _pulseCtrl,
          _scanCtrl,
          _rippleCtrl,
          _successCtrl,
          _meteorCtrl,
          _shakeCtrl,
        ]),
        builder: (context, _) {
          final color = _currentColor;
          return Container(
            width: size.width,
            height: size.height,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.1),
                radius: 1.2,
                colors: [
                  Color.lerp(const Color(0xFF0A0E18), color, 0.16)!,
                  const Color(0xFF05050A),
                  const Color(0xFF030308),
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Meteor hujan
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MeteorPainter(
                      progress: _meteorCtrl.value,
                      color: color,
                    ),
                  ),
                ),

                // Konten utama — FULL WIDTH + CENTER
                SafeArea(
                  child: SizedBox(
                    width: size.width,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Spacer(flex: 3),

                        // Logo
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: color.withOpacity(0.55),
                              width: 1.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: color.withOpacity(0.30),
                                blurRadius: 28,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: ColoredBox(
                              color: const Color(0xFF0A0A1A),
                              child: Image.asset(
                                'assets/images/logo.png',
                                fit: BoxFit.cover,
                                width: 96,
                                height: 96,
                                alignment: Alignment.center,
                                filterQuality: FilterQuality.high,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.shield_moon_rounded,
                                  color: color,
                                  size: 42,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        Text(
                          'DAZXNELTRAZ V3',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.96),
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 7,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: color.withOpacity(0.45),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            'SECURE ACCESS',
                            style: TextStyle(
                              color: color.withOpacity(0.9),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.4,
                            ),
                          ),
                        ),

                        const Spacer(flex: 3),

                        // Status
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Text(
                            _isSuccess
                                ? 'VERIFIKASI BERHASIL'
                                : _isScanning
                                    ? 'MEMINDAI...'
                                    : 'SENTUH SENSOR UNTUK VERIFIKASI',
                            key: ValueKey('$_isSuccess$_isScanning'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _isSuccess
                                  ? const Color(0xFF00E676)
                                  : Colors.white.withOpacity(0.92),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Sidik jari — TENGAH, diam (getar hanya haptic)
                        GestureDetector(
                            onTapDown: (_) => _startScan(),
                            onTapCancel: _cancelScan,
                            onTapUp: (_) {},
                            child: SizedBox(
                              width: 168,
                              height: 168,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  if (!_isSuccess)
                                    Transform.scale(
                                      scale: _pulseAnim.value,
                                      child: Container(
                                        width: 158,
                                        height: 158,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: color.withOpacity(0.12),
                                            width: 1,
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (_isScanning && !_isSuccess)
                                    Opacity(
                                      opacity:
                                          (1 - _rippleAnim.value).clamp(0, 1),
                                      child: Transform.scale(
                                        scale: 0.65 + _rippleAnim.value * 0.55,
                                        child: Container(
                                          width: 148,
                                          height: 148,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: color.withOpacity(0.4),
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  // Sidik jari Material icon (persis ikon fingerprint asli)
                                  Transform.scale(
                                    scale: _isSuccess
                                        ? (0.85 + 0.15 * _successScale.value)
                                        : (_isScanning ? 0.96 : 1.0),
                                    child: Container(
                                      width: 108,
                                      height: 108,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: const RadialGradient(
                                          colors: [
                                            Color(0xFF12161F),
                                            Color(0xFF0A0C14),
                                          ],
                                        ),
                                        border: Border.all(
                                          color: color.withOpacity(
                                            _isSuccess ? 0.9 : 0.55,
                                          ),
                                          width: 2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: color.withOpacity(
                                              _isSuccess ? 0.5 : 0.28,
                                            ),
                                            blurRadius: _isSuccess ? 30 : 18,
                                            spreadRadius: _isSuccess ? 2 : 0,
                                          ),
                                        ],
                                      ),
                                      child: _isSuccess
                                          ? CustomPaint(
                                              painter: _CheckDrawPainter(
                                                color: color,
                                                progress: _successScale.value,
                                              ),
                                            )
                                          : Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                Icon(
                                                  Icons.fingerprint,
                                                  size: 72,
                                                  color: color.withOpacity(
                                                    _isScanning ? 0.95 : 0.75,
                                                  ),
                                                ),
                                                // Garis scan bergerak
                                                if (_isScanning)
                                                  CustomPaint(
                                                    size: const Size(90, 90),
                                                    painter: _ScanLinePainter(
                                                      color: color,
                                                      progress: _scanAnim.value,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        const SizedBox(height: 24),

                        // Progress
                        SizedBox(
                          width: 128,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: _isSuccess
                                  ? 1.0
                                  : (_isScanning ? _scanAnim.value : 0),
                              minHeight: 3,
                              backgroundColor: Colors.white.withOpacity(0.08),
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(color),
                            ),
                          ),
                        ),

                        SizedBox(height: 40 + bottomPad),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
            ), // IgnorePointer
          ), // AnimatedOpacity FP

          // credits — fade in cinematic
          AnimatedOpacity(
            opacity: _showCredits ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeInOut,
            child: IgnorePointer(
              ignoring: !_showCredits,
              child: _buildCreditsOverlay(),
            ),
          ),
        ],
      ),
    );
  }
}

class _RotatingArcPainter extends CustomPainter {
  final Color color;
  final double progress;
  final bool isSuccess;

  _RotatingArcPainter({
    required this.color,
    required this.progress,
    required this.isSuccess,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    for (int i = 0; i < 3; i++) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSuccess ? 2.4 : 1.7
        ..strokeCap = StrokeCap.round
        ..color = color.withOpacity(isSuccess ? 0.92 : 0.5 + i * 0.12);

      final start = -math.pi / 2 + i * 0.75 + progress * math.pi * 0.35;
      final sweep =
          isSuccess ? math.pi * 1.85 : (0.35 + progress * 0.55) * math.pi;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - i * 4.2),
        start,
        sweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RotatingArcPainter old) =>
      old.color != color ||
      old.progress != progress ||
      old.isSuccess != isSuccess;
}

/// Sidik jari REAL — pola loop klasik seperti ikon fingerprint HP
class _ModernFingerprintPainter extends CustomPainter {
  final Color color;
  final double progress;

  _ModernFingerprintPainter({required this.color, required this.progress});

  /// Ridge fingerprint klasik: buka di atas, loop di bawah (mirip ikon referensi)
  List<Path> _buildRidges(double cx, double cy, double s) {
    final paths = <Path>[];

    // Outer arches (top open) — dari kiri ke kanan, melengkung
    // Format relative to center, scaled by s
    void arch(double topY, double leftX, double rightX, double ctrlY, {bool full = true}) {
      final path = Path();
      path.moveTo(cx + leftX * s, cy + topY * s);
      path.quadraticBezierTo(
        cx, cy + ctrlY * s,
        cx + rightX * s, cy + topY * s,
      );
      paths.add(path);
    }

    // Top open ridges (5 layers) — seperti foto referensi
    arch(-0.42, -0.38, 0.38, -0.58);
    arch(-0.32, -0.40, 0.40, -0.50);
    arch(-0.22, -0.42, 0.42, -0.42);
    arch(-0.12, -0.43, 0.43, -0.34);
    arch(-0.02, -0.42, 0.42, -0.24);

    // Middle transition ridges — mulai menutup ke loop
    final m1 = Path()
      ..moveTo(cx - 0.40 * s, cy + 0.06 * s)
      ..cubicTo(cx - 0.42 * s, cy - 0.12 * s, cx + 0.42 * s, cy - 0.12 * s, cx + 0.40 * s, cy + 0.06 * s);
    paths.add(m1);

    final m2 = Path()
      ..moveTo(cx - 0.36 * s, cy + 0.14 * s)
      ..cubicTo(cx - 0.40 * s, cy - 0.02 * s, cx + 0.40 * s, cy - 0.02 * s, cx + 0.36 * s, cy + 0.14 * s);
    paths.add(m2);

    // Core loop (whorl bawah) — ciri khas sidik jari
    final loop1 = Path()
      ..moveTo(cx - 0.28 * s, cy + 0.18 * s)
      ..cubicTo(cx - 0.38 * s, cy + 0.05 * s, cx - 0.22 * s, cy - 0.08 * s, cx, cy - 0.02 * s)
      ..cubicTo(cx + 0.22 * s, cy - 0.08 * s, cx + 0.38 * s, cy + 0.05 * s, cx + 0.28 * s, cy + 0.18 * s)
      ..cubicTo(cx + 0.18 * s, cy + 0.32 * s, cx - 0.18 * s, cy + 0.32 * s, cx - 0.28 * s, cy + 0.18 * s);
    paths.add(loop1);

    final loop2 = Path()
      ..moveTo(cx - 0.20 * s, cy + 0.16 * s)
      ..cubicTo(cx - 0.28 * s, cy + 0.06 * s, cx - 0.14 * s, cy - 0.02 * s, cx, cy + 0.02 * s)
      ..cubicTo(cx + 0.14 * s, cy - 0.02 * s, cx + 0.28 * s, cy + 0.06 * s, cx + 0.20 * s, cy + 0.16 * s)
      ..cubicTo(cx + 0.12 * s, cy + 0.26 * s, cx - 0.12 * s, cy + 0.26 * s, cx - 0.20 * s, cy + 0.16 * s);
    paths.add(loop2);

    final loop3 = Path()
      ..moveTo(cx - 0.12 * s, cy + 0.14 * s)
      ..cubicTo(cx - 0.18 * s, cy + 0.08 * s, cx - 0.08 * s, cy + 0.02 * s, cx, cy + 0.05 * s)
      ..cubicTo(cx + 0.08 * s, cy + 0.02 * s, cx + 0.18 * s, cy + 0.08 * s, cx + 0.12 * s, cy + 0.14 * s)
      ..cubicTo(cx + 0.07 * s, cy + 0.20 * s, cx - 0.07 * s, cy + 0.20 * s, cx - 0.12 * s, cy + 0.14 * s);
    paths.add(loop3);

    // Inner core swirl
    final core = Path()
      ..moveTo(cx - 0.05 * s, cy + 0.10 * s)
      ..cubicTo(cx - 0.08 * s, cy + 0.06 * s, cx - 0.02 * s, cy + 0.05 * s, cx + 0.02 * s, cy + 0.08 * s)
      ..cubicTo(cx + 0.06 * s, cy + 0.12 * s, cx + 0.02 * s, cy + 0.16 * s, cx - 0.02 * s, cy + 0.14 * s)
      ..cubicTo(cx - 0.05 * s, cy + 0.13 * s, cx - 0.05 * s, cy + 0.11 * s, cx - 0.05 * s, cy + 0.10 * s);
    paths.add(core);

    // Side delta lines (kiri-kanan bawah)
    final leftDelta = Path()
      ..moveTo(cx - 0.42 * s, cy + 0.02 * s)
      ..quadraticBezierTo(cx - 0.36 * s, cy + 0.18 * s, cx - 0.30 * s, cy + 0.30 * s);
    paths.add(leftDelta);

    final rightDelta = Path()
      ..moveTo(cx + 0.42 * s, cy + 0.02 * s)
      ..quadraticBezierTo(cx + 0.36 * s, cy + 0.18 * s, cx + 0.30 * s, cy + 0.30 * s);
    paths.add(rightDelta);

    // Bottom open tails
    final botL = Path()
      ..moveTo(cx - 0.34 * s, cy + 0.28 * s)
      ..quadraticBezierTo(cx - 0.22 * s, cy + 0.40 * s, cx - 0.08 * s, cy + 0.38 * s);
    paths.add(botL);

    final botR = Path()
      ..moveTo(cx + 0.34 * s, cy + 0.28 * s)
      ..quadraticBezierTo(cx + 0.22 * s, cy + 0.40 * s, cx + 0.08 * s, cy + 0.38 * s);
    paths.add(botR);

    return paths;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final s = size.width * 0.92; // scale

    final basePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.4
      ..color = color.withOpacity(0.22);

    final litPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.6
      ..color = color.withOpacity(0.95);

    final ridges = _buildRidges(cx, cy, s);
    final n = ridges.length;

    for (int i = 0; i < n; i++) {
      final path = ridges[i];
      // dim base always visible
      canvas.drawPath(path, basePaint);

      // progressive scan fill per-ridge
      final fillAt = i / n;
      final local = ((progress - fillAt) / (1.1 / n)).clamp(0.0, 1.0);
      if (local <= 0) continue;

      litPaint.color = color.withOpacity(0.45 + 0.55 * local);
      litPaint.strokeWidth = 2.5 + 0.3 * local;

      final metrics = path.computeMetrics().toList();
      for (final m in metrics) {
        final drawn = m.extractPath(0, m.length * local);
        canvas.drawPath(drawn, litPaint);
      }
    }

    // Garis SCAN horizontal bergerak di atas sidik jari
    if (progress > 0.01 && progress < 0.99) {
      final y = cy - 0.40 * s + progress * 0.82 * s;
      // glow
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = color.withOpacity(0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawLine(Offset(cx - 0.40 * s, y), Offset(cx + 0.40 * s, y), glow);
      // core line
      final scan = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = color.withOpacity(0.90);
      canvas.drawLine(Offset(cx - 0.36 * s, y), Offset(cx + 0.36 * s, y), scan);
    }
  }

  @override
  bool shouldRepaint(covariant _ModernFingerprintPainter old) =>
      old.color != color || old.progress != progress;
}



class _ScanLinePainter extends CustomPainter {
  final Color color;
  final double progress;
  _ScanLinePainter({required this.color, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * (0.08 + progress * 0.84);
    final glow = Paint()
      ..strokeWidth = 8
      ..color = color.withOpacity(0.20)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), glow);
    final line = Paint()
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..color = color.withOpacity(0.95);
    canvas.drawLine(Offset(12, y), Offset(size.width - 12, y), line);
  }

  @override
  bool shouldRepaint(covariant _ScanLinePainter old) =>
      old.progress != progress || old.color != color;
}

class _CheckDrawPainter extends CustomPainter {
  final Color color;
  final double progress;

  _CheckDrawPainter({required this.color, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0) return;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    final path = Path()
      ..moveTo(w * 0.28, h * 0.52)
      ..lineTo(w * 0.44, h * 0.68)
      ..lineTo(w * 0.74, h * 0.34);

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final drawn = metric.extractPath(0, metric.length * p);
    canvas.drawPath(drawn, paint);

    if (p > 0.05) {
      final tangent = metric.getTangentForOffset(metric.length * p);
      if (tangent != null) {
        canvas.drawCircle(
          tangent.position,
          3.5,
          Paint()
            ..color = color.withOpacity(0.85)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
      }
    }

    if (p > 0.85) {
      final ringP = ((p - 0.85) / 0.15).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(w / 2, h / 2),
        28 + ringP * 10,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = color.withOpacity(0.35 * (1 - ringP)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CheckDrawPainter old) =>
      old.color != color || old.progress != progress;
}

class _MeteorPainter extends CustomPainter {
  final double progress;
  final Color color;

  _MeteorPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(42);
    for (int i = 0; i < 20; i++) {
      final phase = (progress + i * 0.08) % 1.0;
      final startX = i.isEven
          ? size.width * (0.4 + rnd.nextDouble() * 0.6)
          : rnd.nextDouble() * size.width;
      final drift = (rnd.nextDouble() - 0.3) * 55;
      final len = 16.0 + rnd.nextDouble() * 30;
      final speed = 0.65 + rnd.nextDouble() * 0.55;

      final y = -50 + phase * (size.height * 0.7) * speed;
      final x = startX + drift * phase;
      if (y > size.height * 0.75) continue;

      final opacity = (1.0 - phase).clamp(0.0, 1.0) * 0.8;
      final head = Offset(x, y);
      final tail = Offset(x - 5 - rnd.nextDouble() * 5, y - len);

      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withOpacity(0),
            color.withOpacity(opacity * 0.5),
            color.withOpacity(opacity),
          ],
        ).createShader(Rect.fromPoints(tail, head))
        ..strokeWidth = 1.5 + rnd.nextDouble() * 1.3
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      canvas.drawLine(tail, head, paint);
      canvas.drawCircle(
        head,
        1.6 + rnd.nextDouble(),
        Paint()
          ..color = color.withOpacity(opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MeteorPainter old) =>
      old.progress != progress || old.color != color;
}


class _CreditBlock extends StatefulWidget {
  final String imagePath;
  final String role;
  final String name;
  final Color accent;

  const _CreditBlock({
    super.key,
    required this.imagePath,
    required this.role,
    required this.name,
    required this.accent,
  });

  @override
  State<_CreditBlock> createState() => _CreditBlockState();
}

class _CreditBlockState extends State<_CreditBlock>
    with TickerProviderStateMixin {
  String _typed = '';
  late final AnimationController _bob;
  late final AnimationController _laser;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat(reverse: true);
    _laser = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
    _startTyping();
  }

  Future<void> _startTyping() async {
    _typed = '';
    for (int i = 0; i < widget.name.length; i++) {
      if (!mounted) return;
      await Future.delayed(const Duration(milliseconds: 90));
      if (!mounted) return;
      setState(() => _typed = widget.name.substring(0, i + 1));
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    _laser.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final laserBlue = Color.lerp(
          const Color(0xFF38BDF8),
          widget.accent,
          0.35,
        ) ??
        const Color(0xFF38BDF8);
    final deepBlue = const Color(0xFF0EA5E9);

    // HANYA kotak LUAR yang ngambang
    return AnimatedBuilder(
      animation: _bob,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_bob.value);
        final dy = (t - 0.5) * 14;
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: Container(
        width: 300,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: const Color(0xFF0B1018),
          border: Border.all(
            color: laserBlue.withOpacity(0.55),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.55),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: laserBlue.withOpacity(0.16),
              blurRadius: 20,
              spreadRadius: -2,
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // laser frame LUAR
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _laser,
                  builder: (_, __) => CustomPaint(
                    painter: _LaserEdgePainter(
                      progress: _laser.value,
                      color: laserBlue,
                      radius: 28,
                      stroke: 2.0,
                    ),
                  ),
                ),
              ),
            ),
            // konten — semua center horizontal
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // kotak DALAM — fixed center + laser
                  Center(
                    child: SizedBox(
                      width: 148,
                      height: 148,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // background + border
                          Container(
                            width: 148,
                            height: 148,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              color: const Color(0xFF12161F),
                              border: Border.all(
                                color: laserBlue.withOpacity(0.55),
                                width: 1.5,
                              ),
                            ),
                          ),
                          // foto full center
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20.5),
                            child: Image.asset(
                              widget.imagePath,
                              fit: BoxFit.cover,
                              width: 148,
                              height: 148,
                              alignment: Alignment.center,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (_, __, ___) => Container(
                                width: 148,
                                height: 148,
                                color: const Color(0xFF12161F),
                                alignment: Alignment.center,
                                child: const Icon(Icons.person,
                                    color: Colors.white54, size: 52),
                              ),
                            ),
                          ),
                          // laser DALAM — clip di dalam kotak
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: IgnorePointer(
                                child: AnimatedBuilder(
                                  animation: _laser,
                                  builder: (_, __) => CustomPaint(
                                    painter: _LaserEdgePainter(
                                      progress: (_laser.value + 0.5) % 1.0,
                                      color: deepBlue,
                                      radius: 22,
                                      stroke: 1.8,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    widget.role,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.48),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 3.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 34,
                    child: Text(
                      _typed.isEmpty ? ' ' : _typed,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: laserBlue,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 4,
                        shadows: [
                          Shadow(
                            color: laserBlue.withOpacity(0.40),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LaserEdgePainter extends CustomPainter {
  final double progress;
  final Color color;
  final double radius;
  final double stroke;

  _LaserEdgePainter({
    required this.progress,
    required this.color,
    required this.radius,
    this.stroke = 2.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(r);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final m = metrics.first;
    final len = m.length;
    final head = (progress % 1.0) * len;
    final trail = len * 0.18;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color.withOpacity(0.9);

    // glow soft di dalam
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 3
      ..strokeCap = StrokeCap.round
      ..color = color.withOpacity(0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    double start = head - trail;
    if (start < 0) {
      canvas.drawPath(m.extractPath(start + len, len), paint);
      canvas.drawPath(m.extractPath(start + len, len), glow);
      canvas.drawPath(m.extractPath(0, head), paint);
      canvas.drawPath(m.extractPath(0, head), glow);
    } else {
      canvas.drawPath(m.extractPath(start, head), paint);
      canvas.drawPath(m.extractPath(start, head), glow);
    }
  }

  @override
  bool shouldRepaint(covariant _LaserEdgePainter old) =>
      old.progress != progress || old.color != color;
}

class _BottomAmbientPainter extends CustomPainter {
  final double progress;
  _BottomAmbientPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..style = PaintingStyle.fill;

    // soft gradient glow bottom
    final rect = Rect.fromLTWH(0, 0, w, h);
    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.transparent,
        const Color(0xFF1E3A5F).withOpacity(0.18),
        const Color(0xFF0080FF).withOpacity(0.10),
      ],
    ).createShader(rect);
    canvas.drawRect(rect, paint);

    // floating particles
    final p = Paint()..style = PaintingStyle.fill;
    final seeds = [
      (0.12, 0.55, 2.2),
      (0.28, 0.72, 1.6),
      (0.45, 0.48, 2.8),
      (0.62, 0.80, 1.9),
      (0.78, 0.60, 2.4),
      (0.90, 0.70, 1.5),
      (0.35, 0.88, 1.8),
      (0.55, 0.35, 2.0),
    ];
    for (int i = 0; i < seeds.length; i++) {
      final (nx, ny, r) = seeds[i];
      final phase = (progress * 2 + i * 0.17) % 1.0;
      final y = h * (ny - phase * 0.35);
      final x = w * nx + (phase - 0.5) * 12;
      final alpha = (1.0 - phase).clamp(0.0, 1.0) * 0.55;
      p.color = const Color(0xFF60A5FA).withOpacity(alpha);
      canvas.drawCircle(Offset(x, y), r, p);
    }

    // soft wave lines
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF0080FF).withOpacity(0.22);
    for (int k = 0; k < 3; k++) {
      final path = Path();
      final baseY = h * (0.55 + k * 0.12);
      path.moveTo(0, baseY);
      for (double x = 0; x <= w; x += 6) {
        final yy = baseY +
            5.5 * (k + 1) *
                math.sin((x / w) * 6.28318 * 1.5 + progress * 6.28318 + k);
        path.lineTo(x, yy);
      }
      canvas.drawPath(path, line);
    }
  }

  @override
  bool shouldRepaint(covariant _BottomAmbientPainter old) =>
      old.progress != progress;
}
