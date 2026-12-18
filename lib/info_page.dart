import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'app_background.dart';
import 'package:http/http.dart' as http;
import 'api.dart';

class InfoPage extends StatefulWidget {
  final String sessionKey;

  const InfoPage({super.key, required this.sessionKey});

  @override
  State<InfoPage> createState() => _InfoPageState();
}

class _InfoPageState extends State<InfoPage> with TickerProviderStateMixin {
  // --- State Data ---
  Map<String, dynamic>? serverInfo;
  bool isLoading = true;

  // API Status State
  bool isApiOnline = false;
  int apiPingMs = 0;
  Color apiStatusColor = Colors.grey;
  String apiStatusText = "Checking...";
  Timer? _pingTimer;

  // ========== TEMA HITAM PREMIUM (EMAS) ==========
  Color get _bgDark => AppTheme.instance.bg;
  Color get _surfaceColor => AppTheme.instance.surface;
  Color get _cardColor => AppTheme.instance.card;
  Color get _accentColor => AppTheme.instance.accent;
  final Color _accentSoft = AppTheme.instance.accent; // Emas tua
  final Color _accentDim = const Color(0xFF8B7500); // Emas gelap
  bool get _comic => AppTheme.instance.isComic3d;
  // Comic: teks gelap di kartu cream | Original: teks putih di kartu gelap merah
  Color get _textPrimary => _comic ? const Color(0xFF0A0A0A) : const Color(0xFFFFFFFF);
  Color get _textSecondary => _comic ? const Color(0xFF1A1A1A) : const Color(0xFFB0B0B0);
  Color get _borderColor => _comic ? const Color(0xFF2D2D30) : const Color(0xFF0080FF).withOpacity(0.75);
  Color get _warningRed => const Color(0xFFFF003C);

  // --- Animation Controllers ---
  late AnimationController _entranceController;
  late AnimationController _pulseController;
  late AnimationController _glowController;
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _fetchServerInfo();
    _startApiPingLoop();
    // safety: jangan stuck loading selamanya
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted && isLoading) setState(() => isLoading = false);
    });

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();
  }

  @override
  void dispose() {
    _pingTimer?.cancel();
    _entranceController.dispose();
    _pulseController.dispose();
    _glowController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  Future<void> _fetchServerInfo() async {
    try {
      final res = await http
          .get(
            Uri.parse('${Api.api}/getServerInfo?key=${widget.sessionKey}'),
          )
          .timeout(const Duration(seconds: 8));
      if (!mounted) return;
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        setState(() {
          serverInfo = body is Map<String, dynamic> ? body : {'raw': body};
          isLoading = false;
        });
      } else {
        setState(() {
          serverInfo = {
            'status': 'offline',
            'message': 'Server membalas ${res.statusCode}',
          };
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        serverInfo = {
          'status': 'offline',
          'message': 'Tidak bisa terhubung ke server',
          'detail': e.toString(),
        };
        isLoading = false;
      });
    }
  }

  void _startApiPingLoop() {
    _checkApiPing();
    _pingTimer = Timer.periodic(const Duration(seconds: 5), (_) => _checkApiPing());
  }

  Future<void> _checkApiPing() async {
    final start = DateTime.now();
    try {
      final res = await http.get(
        Uri.parse('${Api.api}/ping?key=${widget.sessionKey}'),
      ).timeout(const Duration(seconds: 3));
      final end = DateTime.now();
      final duration = end.difference(start).inMilliseconds;
      if (res.statusCode == 200) {
        setState(() {
          isApiOnline = true;
          apiPingMs = duration;
          if (duration < 200) {
            apiStatusColor = Colors.greenAccent;
          } else if (duration < 500) {
            apiStatusColor = Colors.cyan;
          } else {
            apiStatusColor = Colors.blueAccent;
          }
          apiStatusText = "Online (${duration}ms)";
        });
      } else {
        throw Exception("Failed");
      }
    } catch (e) {
      setState(() {
        isApiOnline = false;
        apiPingMs = 0;
        apiStatusColor = _accentDim;
        apiStatusText = "Offline";
      });
    }
  }

  Widget _staggeredItem({required int index, required Widget child, int total = 10}) {
    final double start = (index * 0.7 / total).clamp(0.0, 0.9);
    final double end = (start + 0.45).clamp(0.0, 1.0);
    final Animation<double> animation = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final double value = animation.value;
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 22),
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.transparent, // embedded: no black strip under nav
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: Text(
            "Info",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ),
        body: Stack(
          children: [
            _buildBackgroundDecor(),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _glowController,
                    builder: (context, _) {
                      final double glow = 0.25 + (_glowController.value * 0.35);
                      return Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _accentColor.withOpacity(glow),
                              blurRadius: 30,
                            ),
                          ],
                        ),
                        child: CircularProgressIndicator(
                          color: _accentColor,
                          strokeWidth: 3,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  Text(
                    "MEMUAT DATA...",
                    style: TextStyle(
                      color: _textSecondary,
                      fontSize: 12,
                      letterSpacing: 2,
                      fontFamily: 'Rajdhani',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final List<Map<String, dynamic>> rulesList = [
      {
        "title": "Larangan Barter Akun",
        "desc": "Akun tidak boleh ditukar dengan barang, jasa, atau akun lain dalam bentuk apa pun.",
        "icon": Icons.swap_horiz_rounded,
      },
      {
        "title": "Larangan Membagikan Akun",
        "desc": "Setiap akun bersifat pribadi dan hanya boleh digunakan oleh pemilik akun yang terdaftar.",
        "icon": Icons.no_accounts_rounded,
      },
      {
        "title": "Larangan Menjual Akun",
        "desc": "Member TIDAK diperbolehkan menjual akun. Penjualan akun hanya boleh dilakukan oleh role yang diizinkan secara resmi.",
        "icon": Icons.block_rounded,
      },
      {
        "title": "Larangan Jual Durasi Ilegal",
        "desc": "Dilarang menjual akses harian, mingguan, trial, atau sejenisnya di luar ketentuan yang telah ditetapkan.",
        "icon": Icons.timer_off_rounded,
      },
      {
        "title": "Larangan Banting Harga",
        "desc": "Dilarang merusak atau menurunkan harga yang telah ditentukan (banting harga) di bawah ketentuan Dazxneltraz V3!!.",
        "icon": Icons.price_change_rounded,
      },
    ];

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "PERATURAN & INFO",
              style: TextStyle(
                color: _textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
                fontFamily: 'Rajdhani',
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              "Dazxneltraz V3 SYSTEM TERMS",
              style: TextStyle(
                color: _textSecondary,
                fontSize: 9,
                letterSpacing: 2,
                fontFamily: 'Rajdhani',
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: AnimatedBuilder(
            animation: _shimmerController,
            builder: (context, _) {
              return Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-1 + _shimmerController.value * 2, 0),
                    end: Alignment(1 + _shimmerController.value * 2, 0),
                    colors: [
                      Colors.transparent,
                      _accentColor,
                      _accentColor.withOpacity(0.2),
                      Colors.transparent,
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
      body: Stack(
        children: [
          _buildBackgroundDecor(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // API Status Card
                  _staggeredItem(index: 0, child: _buildApiStatusCard()),
                  const SizedBox(height: 22),

                  // Header Peraturan
                  _staggeredItem(index: 1, child: _buildSectionHeader()),
                  const SizedBox(height: 6),
                  _staggeredItem(
                    index: 1,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 16),
                      child: Text(
                        "Wajib dibaca & dipatuhi oleh seluruh pengguna Dazxneltraz V3 App",
                        style: TextStyle(
                          color: _textSecondary,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),

                  // List Peraturan
                  ...rulesList.asMap().entries.map((entry) {
                    int index = entry.key + 1;
                    Map<String, dynamic> rule = entry.value;
                    return _staggeredItem(
                      index: index + 1,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _buildRuleCard(index, rule),
                      ),
                    );
                  }).toList(),

                  const SizedBox(height: 10),

                  // Sanksi Card (tetap dengan warna merah agar warning jelas)
                  _staggeredItem(index: rulesList.length + 2, child: _buildSanksiCard()),

                  const SizedBox(height: 28),

                  // Footer Disclaimer
                  _staggeredItem(index: rulesList.length + 3, child: _buildFooter()),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  // ================= BACKGROUND DECOR =================
  Widget _buildBackgroundDecor() {
    return IgnorePointer(
      child: Stack(
        children: [
          // Gradasi radial halus dari atas (emas)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.9),
                  radius: 1.3,
                  colors: [
                    _accentColor.withOpacity(0.07),
                    _bgDark.withOpacity(0),
                  ],
                ),
              ),
            ),
          ),
          // Garis grid tipis ala cyberpunk
          Positioned.fill(
            child: CustomPaint(
              painter: _GridPainter(lineColor: _borderColor.withOpacity(0.25)),
            ),
          ),
          // Glow lembut di pojok bawah (emas)
          Positioned(
            bottom: -60,
            right: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _accentSoft.withOpacity(0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= SECTION HEADER =================
  Widget _buildSectionHeader() {
    return Row(
      children: [
        AnimatedBuilder(
          animation: _glowController,
          builder: (context, _) {
            final double glow = 0.25 + (_glowController.value * 0.3);
            return Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _accentColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _accentColor.withOpacity(0.45)),
                boxShadow: [
                  BoxShadow(
                    color: _accentColor.withOpacity(glow),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Icon(Icons.gavel_rounded, color: _accentColor, size: 20),
            );
          },
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            "PERATURAN PENGGUNA",
            style: TextStyle(
              color: _comic ? const Color(0xFF0A0A0A) : const Color(0xFFFFFFFF),
              fontSize: 18,
              fontWeight: FontWeight.w800,
              fontFamily: 'Rajdhani',
              letterSpacing: 1,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.black, width: 2.5),
          ),
          child: Text(
            "5 RULES",
            style: TextStyle(
              color: _textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
              fontFamily: 'Rajdhani',
            ),
          ),
        ),
      ],
    );
  }

  // ================= RULE CARD (dengan aksen emas) =================
  Widget _buildRuleCard(int index, Map<String, dynamic> rule) {
    // Kartu selalu kontras tinggi biar teks kebaca di semua tema
    final cardBg = _comic ? const Color(0xFFFFFBF5) : const Color(0xFF121212);
    final titleCol = _comic ? const Color(0xFF0080FF) : const Color(0xFFFFFFFF);
    final bodyCol = _comic ? const Color(0xFF0080FF) : const Color(0xFFCFCFCF);
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _comic ? Colors.black : const Color(0xFF0080FF).withOpacity(0.55),
          width: _comic ? 2.5 : 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: (_comic ? Colors.black : const Color(0xFF0080FF)).withOpacity(_comic ? 0.35 : 0.2),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            // Garis aksen vertikal di sisi kiri (emas)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 3,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _accentColor.withOpacity(0.9),
                      _accentSoft.withOpacity(0.3),
                    ],
                  ),
                ),
              ),
            ),
            // Watermark angka besar transparan di belakang (emas)
            Positioned(
              right: -6,
              bottom: -18,
              child: Text(
                "$index".padLeft(2, '0'),
                style: TextStyle(
                  color: _accentColor.withOpacity(0.06),
                  fontSize: 78,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Rajdhani',
                  height: 1,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: _accentColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _accentColor.withOpacity(0.4)),
                        ),
                        child: Text(
                          "RULE ${index.toString().padLeft(2, '0')}",
                          style: TextStyle(
                            color: const Color(0xFF0A0A0A),
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Rajdhani',
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: _cardColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.black, width: 2.5),
                        ),
                        child: Icon(
                          rule['icon'] as IconData,
                          color: _accentColor,
                          size: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    rule['title'] as String,
                    style: TextStyle(
                      color: titleCol,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      letterSpacing: 0.2,
                      fontFamily: 'Rajdhani',
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    width: 28,
                    height: 2,
                    decoration: BoxDecoration(
                      color: _accentColor.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    rule['desc'] as String,
                    style: TextStyle(
                      color: bodyCol,
                      fontSize: 14,
                      height: 1.55,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Rajdhani',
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

  // ================= SANKSI CARD (tetap dengan warna merah untuk warning) =================
  Widget _buildSanksiCard() {
    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, _) {
        final double glow = 0.08 + (_glowController.value * 0.10);
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _warningRed.withOpacity(0.5), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: _warningRed.withOpacity(glow),
                blurRadius: 22,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _warningRed.withOpacity(0.12),
                  border: Border.all(color: _warningRed.withOpacity(0.4)),
                ),
                child: Icon(Icons.warning_amber_rounded, color: _warningRed, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                "SANKSI",
                style: TextStyle(
                  color: _textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Rajdhani',
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 50,
                height: 2,
                decoration: BoxDecoration(
                  color: _warningRed.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                "Jika pengguna terbukti melanggar salah satu peraturan di atas:",
                style: TextStyle(color: _textSecondary, fontSize: 14, height: 1.45, fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _warningRed.withOpacity(0.25)),
                ),
                child: Column(
                  children: [
                    Text(
                      "Akun akan DIHAPUS secara permanen 🚫",
                      style: TextStyle(
                        color: _textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Tanpa pengembalian akun, saldo, atau kompensasi apa pun ‼️",
                      style: TextStyle(
                        color: _warningRed,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ================= FOOTER =================
  Widget _buildFooter() {
    return Center(
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              final double scale = 1.0 + (_pulseController.value * 0.08);
              final double glow = 0.2 + (_pulseController.value * 0.25);
              return Transform.scale(
                scale: scale,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _accentColor.withOpacity(0.3)),
                    boxShadow: [
                      BoxShadow(
                        color: _accentColor.withOpacity(glow),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: Icon(Icons.shield_moon_rounded, color: _accentColor, size: 30),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              "Peraturan ini dibuat untuk menjaga keamanan, kenyamanan, dan kestabilan ekosistem Dazxneltraz V3 App. Dengan menggunakan aplikasi ini, pengguna dianggap telah menyetujui seluruh peraturan di atas.",
              style: TextStyle(
                color: _textSecondary,
                fontSize: 12,
                fontStyle: FontStyle.italic,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            height: 3,
            width: 90,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  _accentColor,
                  Colors.transparent,
                ],
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Dazxneltraz V3 • SECURE ECOSYSTEM",
            style: TextStyle(
              color: _textSecondary.withOpacity(0.6),
              fontSize: 9,
              letterSpacing: 2,
              fontFamily: 'Rajdhani',
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ================= API STATUS CARD =================
  Widget _buildApiStatusCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black, width: 2.5),
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              final double pulse = isApiOnline ? _pulseController.value : 0.0;
              return Stack(
                alignment: Alignment.center,
                children: [
                  if (isApiOnline)
                    Container(
                      width: 10 + (pulse * 14),
                      height: 10 + (pulse * 14),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: apiStatusColor.withOpacity((1 - pulse) * 0.35),
                      ),
                    ),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: apiStatusColor,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: apiStatusColor.withOpacity(0.6), blurRadius: 6)],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "SYSTEM STATUS",
                  style: TextStyle(
                    color: _textSecondary.withOpacity(0.7),
                    fontSize: 9.5,
                    letterSpacing: 1.5,
                    fontFamily: 'Rajdhani',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  apiStatusText.toUpperCase(),
                  style: TextStyle(
                    color: _textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Rajdhani',
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          if (isApiOnline && apiPingMs > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _accentColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _accentColor.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bolt_rounded, color: _accentColor, size: 13),
                  const SizedBox(width: 3),
                  Text(
                    "${apiPingMs}ms",
                    style: TextStyle(
                      color: _accentColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            )
          else if (!isApiOnline)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _accentDim.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _accentDim.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_off_rounded, color: _accentDim, size: 13),
                  const SizedBox(width: 3),
                  Text(
                    "OFFLINE",
                    style: TextStyle(
                      color: _accentDim,
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// Painter grid (tidak berubah secara fungsional, hanya warna diatur dari parent)
class _GridPainter extends CustomPainter {
  final Color lineColor;
  const _GridPainter({required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = lineColor
      ..strokeWidth = 0.6;

    const double gap = 38;

    for (double x = 0; x < size.width; x += gap) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor;
  }
}