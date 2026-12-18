import 'dart:ui';
import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'comic_style.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'api.dart';

class RiwayatPage extends StatefulWidget {
  final String sessionKey;
  final String role;

  const RiwayatPage({
    super.key,
    required this.sessionKey,
    required this.role,
  });

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> with TickerProviderStateMixin {
  Color get _bgDarkSecondary => AppTheme.instance.surface;

  // ========== TEMA EMAS + HITAM ==========  // Neo Brutal — ikuti AppTheme (default hitam + oranye)
  Color get _bgDark => AppTheme.instance.bg;
  Color get _surfaceColor => AppTheme.instance.surface;
  Color get _cardColor => AppTheme.instance.card;
  Color get _accentColor => AppTheme.instance.accent;
  Color get _accentSoft => AppTheme.instance.accentSoft;
  Color get _textPrimary => AppTheme.instance.textPrimary;
  Color get _textSecondary => AppTheme.instance.textSecondary;
  Color get _borderColor => AppTheme.instance.border;
  Color get _glowColor => AppTheme.instance.accent;


  // Tipe aktivitas tetap beda tapi tetap di keluarga emas/hitam
  Color get _loginColor => AppTheme.instance.accent;   // emas
  Color get _attackColor => AppTheme.instance.accent;  // gold
  final Color _createColor = const Color(0xFFE8D48B);  // light gold
  final Color _systemColor = const Color(0xFF8A8780);  // abu hangat

  List<ActivityModel> activities = [];
  bool isLoading = true;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  late AnimationController _shimmerController;
  late AnimationController _glowPulseController;
  late Animation<double> _glowPulseAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOutCubic);

    _shimmerController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat();

    _glowPulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
      ..repeat(reverse: true);
    _glowPulseAnimation = Tween<double>(begin: 0.25, end: 0.55).animate(
      CurvedAnimation(parent: _glowPulseController, curve: Curves.easeInOut),
    );

    _loadActivities();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _shimmerController.dispose();
    _glowPulseController.dispose();
    super.dispose();
  }

  Future<void> _loadActivities() async {
    final baseUrl = Api.api;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/getMyActivity?key=${widget.sessionKey}'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['valid']) {
          List<dynamic> rawList = data['activities'];

          setState(() {
            activities = rawList.map((item) {
              return ActivityModel(
                type: item['type'] ?? 'system',
                title: item['title'] ?? 'Aktivitas',
                description: item['description'] ?? '-',
                timestamp: DateTime.fromMillisecondsSinceEpoch(
                  item['timestamp'] ?? DateTime.now().millisecondsSinceEpoch
                ),
              );
            }).toList();
            isLoading = false;
          });
          _fadeController.forward(from: 0);
        } else {
          setState(() => isLoading = false);
        }
      } else {
        print("Server Error: ${response.statusCode}");
        setState(() => isLoading = false);
      }
    } catch (e) {
      print("Error fetching history: $e");
      setState(() => isLoading = false);
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy, HH:mm:ss').format(date);
  }

  String _formatRelativeTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays > 7) return _formatDate(date);
    if (diff.inDays >= 1) return "${diff.inDays} hari lalu";
    if (diff.inHours >= 1) return "${diff.inHours} jam lalu";
    if (diff.inMinutes >= 1) return "${diff.inMinutes} menit lalu";
    return "Baru saja";
  }

  // ===================== UI =====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.instance.bg,
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          // Layer 0 — Gradient dasar premium
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _bgDarkSecondary,
                  _bgDark,
                  const Color(0xFF000000),
                ],
                stops: const [0.0, 0.4, 1.0],
              ),
            ),
          ),

          // Layer 1 — Vignette halus di tepi
          IgnorePointer(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.3),
                  radius: 1.3,
                  colors: [Colors.transparent, Color(0x66000000)],
                  stops: [0.5, 1.0],
                ),
              ),
            ),
          ),

          // Layer 2 — Pola tekstur premium (sangat samar)
          Opacity(
            opacity: 0.025,
            child: Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: NetworkImage('https://www.transparenttextures.com/patterns/carbon-fiber.png'),
                  fit: BoxFit.cover,
                  repeat: ImageRepeat.repeat,
                ),
              ),
            ),
          ),

          // Layer 3 — Glow emas mengambang di pojok atas
          AnimatedBuilder(
            animation: _glowPulseAnimation,
            builder: (context, _) {
              return Positioned(
                top: -80,
                right: -60,
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _glowColor.withOpacity(_glowPulseAnimation.value * 0.18),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // Layer 4 — Glass overlay atas (blur halus di bawah appbar)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 190,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _accentColor.withOpacity(0.04),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Layer 5 — Konten utama
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 6),
                _buildSummaryStrip(),
                const SizedBox(height: 4),
                Expanded(
                  child: isLoading
                      ? _buildLoadingState()
                      : activities.isEmpty
                          ? _buildEmptyState()
                          : _buildActivityList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leadingWidth: 56,
      leading: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _surfaceColor.withOpacity(0.6),
            border: Border.all(color: _borderColor, width: 1),
          ),
          child: IconButton(
            icon: Icon(Icons.arrow_back_ios_new, color: _accentColor, size: 16),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [_textPrimary, _accentColor.withOpacity(0.85), _textPrimary],
              stops: const [0.0, 0.5, 1.0],
            ).createShader(bounds),
            child: Text(
              "ACTIVITY LOG",
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontFamily: 'Rajdhani',
                fontWeight: FontWeight.bold,
                letterSpacing: 2.2,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            "RIWAYAT TERENKRIPSI",
            style: TextStyle(
              color: _textSecondary.withOpacity(0.6),
              fontSize: 9,
              fontFamily: 'Rajdhani',
              letterSpacing: 1.6,
            ),
          ),
        ],
      ),
      centerTitle: true,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                _accentColor.withOpacity(0.5),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryStrip() {
    final total = activities.length;
    final loginCount = activities.where((a) => a.type == 'login').length;
    final createCount = activities.where((a) => a.type == 'create').length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _surfaceColor.withOpacity(0.9),
              _cardColor.withOpacity(0.7),
            ],
          ),
          border: Border.all(color: _borderColor, width: 1),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 12, offset: const Offset(0, 6)),
          ],
        ),
        child: Row(
          children: [
            _statItem(Icons.access_time_filled_rounded, "$total", "TOTAL LOG"),
            _statDivider(),
            _statItem(Icons.login_rounded, "$loginCount", "LOGIN", color: _loginColor),
            _statDivider(),
            _statItem(Icons.person_add_alt_1_rounded, "$createCount", "CREATE", color: _createColor),
          ],
        ),
      ),
    );
  }

  Widget _statDivider() {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: _borderColor,
    );
  }

  Widget _statItem(IconData icon, String value, String label, {Color? color}) {
    final c = color ?? _accentColor;
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 15, color: c.withOpacity(0.9)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: _textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
              fontFamily: 'Rajdhani',
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: _textSecondary.withOpacity(0.6),
              fontSize: 8,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _borderColor, width: 1),
              boxShadow: [
                BoxShadow(color: _accentColor.withOpacity(0.15), blurRadius: 18),
              ],
            ),
            child: Center(
              child: SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  color: _accentColor,
                  strokeWidth: 2.4,
                  backgroundColor: _borderColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          AnimatedBuilder(
            animation: _shimmerController,
            builder: (context, _) {
              return ShaderMask(
                shaderCallback: (bounds) {
                  final t = _shimmerController.value;
                  return LinearGradient(
                    colors: [
                      _textSecondary.withOpacity(0.4),
                      _accentColor,
                      _textSecondary.withOpacity(0.4),
                    ],
                    stops: const [0.35, 0.5, 0.65],
                    begin: Alignment(-1 + 3 * t, 0),
                    end: Alignment(1 + 3 * t, 0),
                  ).createShader(bounds);
                },
                child: Text(
                  "MEMUAT DATA...",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontFamily: 'Rajdhani',
                    letterSpacing: 2,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          ..._buildSkeletonRows(),
        ],
      ),
    );
  }

  List<Widget> _buildSkeletonRows() {
    return List.generate(3, (i) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 32),
        child: AnimatedBuilder(
          animation: _shimmerController,
          builder: (context, _) {
            return Container(
              height: 64,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: _surfaceColor.withOpacity(0.5),
                border: Border.all(color: _borderColor.withOpacity(0.6)),
              ),
            );
          },
        ),
      );
    });
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _glowPulseAnimation,
            builder: (context, _) {
              return Container(
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: _surfaceColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: _borderColor, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: _accentColor.withOpacity(_glowPulseAnimation.value * 0.3),
                      blurRadius: 24,
                    ),
                  ],
                ),
                child: Icon(Icons.history_toggle_off, size: 52, color: _accentColor.withOpacity(0.85)),
              );
            },
          ),
          const SizedBox(height: 22),
          Text(
            "TIDAK ADA AKTIVITAS",
            style: TextStyle(
              color: _textPrimary,
              fontSize: 16,
              fontFamily: 'Rajdhani',
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Belum ada catatan aktivitas tersimpan",
            style: TextStyle(color: _textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 26),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: _borderColor),
              color: _surfaceColor.withOpacity(0.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.refresh_rounded, size: 14, color: _textSecondary),
                const SizedBox(width: 8),
                Text(
                  "Tarik ke bawah untuk refresh",
                  style: TextStyle(color: _textSecondary, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityList() {
    return RefreshIndicator(
      onRefresh: _loadActivities,
      color: _accentColor,
      backgroundColor: _cardColor,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          itemCount: activities.length,
          itemBuilder: (context, index) {
            final activity = activities[index];
            return _buildActivityCard(activity, index);
          },
        ),
      ),
    );
  }

  Widget _buildActivityCard(ActivityModel activity, int index) {
    // Tentukan warna dan ikon berdasarkan tipe (logic dipertahankan)
    Color iconColor;
    IconData iconData;
    String typeLabel;
    Color badgeColor;

    switch (activity.type) {
      case 'login':
        iconColor = _loginColor;
        iconData = Icons.login_rounded;
        typeLabel = "LOGIN";
        badgeColor = _loginColor;
        break;
      case 'bug':
        iconColor = _attackColor;
        iconData = Icons.flash_on;
        typeLabel = "ATTACK";
        badgeColor = _attackColor;
        break;
      case 'create':
        iconColor = _createColor;
        iconData = Icons.person_add_alt_1_rounded;
        typeLabel = "CREATE";
        badgeColor = _createColor;
        break;
      default:
        iconColor = _systemColor;
        iconData = Icons.info_outline;
        typeLabel = "SYSTEM";
        badgeColor = _systemColor;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + (index * 45)),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 14),
            child: child,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _cardColor,
              _surfaceColor.withOpacity(0.75),
            ],
          ),
          border: Border.all(color: _borderColor, width: 1),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.55), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              // Strip warna gradient di sisi kiri
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 4,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [iconColor, iconColor.withOpacity(0.4)],
                    ),
                  ),
                ),
              ),

              // Highlight emas tipis di pojok kanan atas (aksen premium)
              Positioned(
                top: -20,
                right: -20,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [_accentColor.withOpacity(0.06), Colors.transparent],
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Ikon dengan efek glow
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: iconColor.withOpacity(0.12),
                        shape: BoxShape.circle,
                        border: Border.all(color: iconColor.withOpacity(0.4), width: 1),
                        boxShadow: [
                          BoxShadow(color: iconColor.withOpacity(0.25), blurRadius: 8),
                        ],
                      ),
                      child: Icon(iconData, color: iconColor, size: 22),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  activity.title,
                                  style: TextStyle(
                                    color: _textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Rajdhani',
                                    letterSpacing: 0.3,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: badgeColor.withOpacity(0.13),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: badgeColor.withOpacity(0.45)),
                                ),
                                child: Text(
                                  typeLabel,
                                  style: TextStyle(
                                    color: badgeColor,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            activity.description,
                            style: TextStyle(
                              color: _textSecondary,
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            height: 1,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [_borderColor, Colors.transparent],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(Icons.access_time, size: 12, color: _textSecondary.withOpacity(0.6)),
                              const SizedBox(width: 6),
                              Text(
                                _formatRelativeTime(activity.timestamp),
                                style: TextStyle(
                                  color: _accentColor.withOpacity(0.85),
                                  fontSize: 11,
                                  fontFamily: 'Rajdhani',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                width: 3,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: _textSecondary.withOpacity(0.5),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _formatDate(activity.timestamp),
                                  style: TextStyle(
                                    color: _textSecondary.withOpacity(0.5),
                                    fontSize: 10,
                                    fontFamily: 'Rajdhani',
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ActivityModel {
  final String type;
  final String title;
  final String description;
  final DateTime timestamp;

  ActivityModel({
    required this.type,
    required this.title,
    required this.description,
    required this.timestamp,
  });
}
