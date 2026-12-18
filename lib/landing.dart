import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'theme_manager.dart';
import 'app_background.dart';
import 'comic_style.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'services/config_service.dart';
import 'api.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rotateAnimation;

  
  Color get _bgDark => AppTheme.instance.bg;
  Color get _surfaceColor => AppTheme.instance.surface;
  Color get _cardColor => AppTheme.instance.card;
  Color get _accentColor => AppTheme.instance.accent; 
  Color get _accentSoft => AppTheme.instance.accentSoft; 
  Color get _textPrimary => AppTheme.instance.textPrimary;
  Color get _textSecondary => AppTheme.instance.textSecondary;
  final Color _borderColor = const Color(0xFF2D2D30);
  final Color _glowColor = AppTheme.instance.accent;

  VideoPlayerController? _bgVideo;
  bool _bgVideoReady = false;

  @override
  void initState() {
    super.initState();
    _initBgVideo();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(
      CurvedAnimation(
          parent: _animationController, curve: Curves.easeOutCubic),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
    _rotateAnimation =
        Tween<double>(begin: 0, end: 2 * math.pi).animate(_rotateController);

    _animationController.forward();

    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAppUpdate();
    });
  }

  Future<void> _initBgVideo() async {
    Future<void> bind(VideoPlayerController c) async {
      
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _bgVideo = c);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      await c.setLooping(true);
      await c.setVolume(0.0);
      await c.play();
      c.addListener(() {
        if (!mounted) return;
        if (c.value.isInitialized &&
            !c.value.isPlaying &&
            !c.value.isBuffering) {
          c.play();
        }
      });
      if (mounted) setState(() => _bgVideoReady = true);
    }

    try {
      await bind(VideoPlayerController.asset('assets/videos/landing_bg.mp4'));
    } catch (_) {
      try {
        await bind(VideoPlayerController.asset('assets/videos/banner.mp4'));
      } catch (_) {}
    }
  }

  Future<void> _checkAppUpdate() async {
    try {
      final cfg = ConfigService.lastConfig ?? await ConfigService.getLocalConfig();
      if (!mounted) return;

      
      if (cfg.maintenance) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A1A),
            title: const Text('Maintenance', style: TextStyle(color: Colors.amber)),
            content: Text(
              cfg.updateMessage.isNotEmpty
                  ? cfg.updateMessage
                  : 'Server sedang maintenance. Coba lagi nanti.',
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK', style: TextStyle(color: Colors.amber)),
              ),
            ],
          ),
        );
      }

      final need = ConfigService.needsUpdate(cfg);
      if (!need && !cfg.forceUpdate) return;
      
      if (!need && cfg.forceUpdate) {
        
      }
      if (!need) return;

      final msg = cfg.updateMessage.isNotEmpty
          ? cfg.updateMessage
          : 'Tersedia update aplikasi ke v${cfg.versionCode}. Silakan perbarui untuk melanjutkan.';

      await showDialog(
        context: context,
        barrierDismissible: !cfg.forceUpdate,
        builder: (ctx) => PopScope(
          canPop: !cfg.forceUpdate,
          child: AlertDialog(
            backgroundColor: const Color(0xFF1A1A1A),
            title: const Text('Perbarui Aplikasi', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
            content: Text(msg, style: const TextStyle(color: Colors.white70)),
            actions: [
              if (!cfg.forceUpdate)
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Nanti', style: TextStyle(color: Colors.white54)),
                ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
                onPressed: () async {
                  final url = cfg.apkUrl.trim();
                  if (url.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Link APK belum diset di config.json')),
                    );
                    return;
                  }
                  final uri = Uri.parse(url);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                child: const Text('PERBARUI', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      print('check update error: $e');
    }
  }

  @override
  void dispose() {
    _bgVideo?.dispose();
    _animationController.dispose();
    _pulseController.dispose();
    _rotateController.dispose();
    super.dispose();
  }

  Future<void> _openUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw Exception("Could not launch $uri");
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppTheme.instance,
      builder: (context, _) => _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          
          Positioned.fill(
            child: _bgVideo != null && _bgVideo!.value.isInitialized
                ? FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: _bgVideo!.value.size.width,
                      height: _bgVideo!.value.size.height,
                      child: VideoPlayer(_bgVideo!),
                    ),
                  )
                : Container(
                    
                    decoration: const BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0, -0.2),
                        radius: 1.2,
                        colors: [
                          Color(0xFF1A2740),
                          Color(0xFF0C1220),
                          Color(0xFF080A10),
                        ],
                      ),
                    ),
                  ),
          ),
          
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(
                _bgVideoReady ? 0.40 : 0.25,
              ),
            ),
          ),

          
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 16),
                  child: Column(
                    children: [
                      
                      _buildTopBar(),
                      const SizedBox(height: 36),

                      
                      _buildHeroAvatar(),
                      const SizedBox(height: 28),

                      
                      _buildBrandTitle(),
                      const SizedBox(height: 10),

                      
                      _buildTagline(),
                      const SizedBox(height: 28),

                      
                      _buildBugModuleCard(),
                      const SizedBox(height: 36),

                      
                      _buildSectionDivider("ACCESS LOGIN"),
                      const SizedBox(height: 24),

                      
                      _buildLoginButton(),
                      const SizedBox(height: 14),

                      
                      _buildSupportButton(),
                      const SizedBox(height: 36),

                      
                      _buildSectionDivider("HUBUNGI DEVELOPER"),
                      const SizedBox(height: 24),

                      
                      _buildSocialRow(),
                      const SizedBox(height: 16),
                      _buildFooter(),
                      const SizedBox(height: 12),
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

  
  
  
  Widget _buildTopBar() {
    Widget glassChip(String label) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.28), width: 1),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ),
      );
    }

    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        glassChip('TERMUX'),
        Row(
          children: [
            glassChip('VPS'),
            const SizedBox(width: 8),
            glassChip('GACOR'),
          ],
        ),
      ],
    );
  }

  
  
  
  Widget _buildHeroAvatar() {
    
    const cyan = Color(0xFF00C2FF);
    return AnimatedBuilder(
      animation: _rotateAnimation,
      builder: (context, child) {
        return SizedBox(
          width: 132,
          height: 132,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: _rotateAnimation.value,
                child: CustomPaint(
                  size: const Size(132, 132),
                  painter: _LandingArcPainter(color: cyan),
                ),
              ),
              Container(
                width: 108,
                height: 108,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black,
                  border: Border.all(color: cyan, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: cyan.withOpacity(0.4),
                      blurRadius: 18,
                    ),
                  ],
                ),
                clipBehavior: Clip.hardEdge,
                child: ClipOval(
                  child: Transform.scale(
                    scale: 1.08,
                    child: Image.asset(
                      "assets/images/logo.png",
                      fit: BoxFit.cover,
                      width: 108,
                      height: 108,
                      errorBuilder: (_, __, ___) => Image.asset(
                        "assets/images/reze.png",
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.shield,
                          color: Color(0xFF00C2FF),
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  
  
  
  Widget _buildBrandTitle() {
    
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (b) => const LinearGradient(
            colors: [
              Color(0xFF00B4FF),
              Color(0xFF57A6FF),
              Color(0xFFFF6BCB), // sentuhan pink
              Color(0xFF00E5FF),
            ],
            stops: [0.0, 0.4, 0.75, 1.0],
          ).createShader(b),
          child: const Text(
            "azurax apps",
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
              fontFamily: 'Orbitron',
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'APK DAZXNELTRAZ V3  ·  FOR YOU',
          style: TextStyle(
            color: Colors.white.withOpacity(0.75),
            fontSize: 12,
            letterSpacing: 2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  
  
  
  Widget _buildTagline() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _tagChip("GACOR"),
        _tagDot(),
        _tagChip("TERUPDATE"),
        _tagDot(),
        _tagChip("SECURE"),
      ],
    );
  }

  Widget _tagChip(String text) => Text(
        text,
        style: TextStyle(
          
          color: Colors.white.withOpacity(0.55),
          fontSize: 11,
          letterSpacing: 2.5,
          fontWeight: FontWeight.w600,
        ),
      );

  Widget _tagDot() => Container(
        width: 4,
        height: 4,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.4),
          shape: BoxShape.circle,
        ),
      );

  
  
  
  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(child: _statCard("10k+", "USERS", Icons.people_alt_outlined)),
        const SizedBox(width: 12),
        Expanded(child: _statCard("99.9%", "UPTIME", Icons.bar_chart_rounded)),
        const SizedBox(width: 12),
        Expanded(child: _statCard("24/7", "SUPPORT", Icons.headset_mic_outlined)),
      ],
    );
  }

  Widget _statCard(String value, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: _accentColor.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: _accentColor, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: _textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              color: _textSecondary,
              fontSize: 9,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  
  
  
  Widget _buildBugModuleCard() {
    
    final items = [
      (Icons.bug_report_outlined, 'BUG', 'fast & gacor'),
      (Icons.shield_outlined, 'SECURE', 'aman & stabil'),
      (Icons.bolt_outlined, 'UPDATE', 'Always update for you'),
    ];

    Widget glassCard(IconData icon, String title, String sub) {
      
      return Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white.withOpacity(0.08),
                border: Border.all(
                    color: Colors.white.withOpacity(0.22), width: 1),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.14),
                    Colors.white.withOpacity(0.03),
                  ],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: Colors.white.withOpacity(0.95), size: 28),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      fontFamily: 'Rajdhani',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    sub,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.72),
                      fontSize: 10,
                      height: 1.35,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              glassCard(items[i].$1, items[i].$2, items[i].$3),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Developer by watfordd · Design by Baguzz',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withOpacity(0.55),
            fontSize: 11,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  
  
  
  Widget _buildFeaturePills() {
    final features = [
      (Icons.flash_on_rounded, "Gacor"),
      (Icons.lock_outline_rounded, "Terupdate"),
      (Icons.update_rounded, "Stabil"),
      (Icons.verified_outlined, "Verified"),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: features
          .map((f) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: _cardColor,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: _borderColor, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(f.$1, color: _accentColor, size: 13),
                      const SizedBox(width: 5),
                      Text(
                        f.$2,
                        style: TextStyle(
                          color: _textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ))
          .toList(),
    );
  }

  
  
  
  Widget _buildSectionDivider(String label) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            color: Colors.white.withOpacity(0.22),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              letterSpacing: 2.0,
              fontWeight: FontWeight.w600,
              fontFamily: 'Rajdhani',
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            color: Colors.white.withOpacity(0.22),
          ),
        ),
      ],
    );
  }

  
  
  
  Widget _buildLoginButton() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _pulseAnimation.value,
          child: Container(
            width: double.infinity,
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              
              gradient: const LinearGradient(
                colors: [Color(0xFF8000FF), Color(0xFF00DDFF)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00DDFF).withOpacity(0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () => Navigator.pushNamed(context, "/login"),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.login_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 10),
                  Text(
                    "LOGIN TO DAZXNELTRAZ V3",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  
  
  
  Widget _buildSupportButton() {
    
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: double.infinity,
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white.withOpacity(0.12),
            border: Border.all(color: Colors.white.withOpacity(0.30), width: 1.2),
          ),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.transparent,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () => _openUrl("https://t.me/dazxneltraz12"),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.headset_mic_rounded, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Text(
                  "CONTACT SUPPORT",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  
  
  
  Widget _buildSocialRow() {
    
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: Colors.white.withOpacity(0.10),
            border: Border.all(color: Colors.white.withOpacity(0.22), width: 1),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withOpacity(0.14),
                Colors.white.withOpacity(0.05),
              ],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildSocialIcon(
                FontAwesomeIcons.telegram,
                "Telegram",
                const Color(0xFF229ED9),
                "https://t.me/dazxneltraz12",
              ),
              const SizedBox(width: 28),
              _buildSocialIcon(
                FontAwesomeIcons.tiktok,
                "TikTok",
                const Color(0xFF010101),
                "https://tiktok.com/@bgussss04",
              ),
              const SizedBox(width: 28),
              _buildSocialIcon(
                FontAwesomeIcons.instagram,
                "Instagram",
                const Color(0xFFE1306C),
                "https://instagram.com/ramnexrora",
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSocialIcon(
      dynamic icon, String label, Color color, String url) {
    return InkWell(
      onTap: () => _openUrl(url),
      borderRadius: BorderRadius.circular(30),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.40),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              // dynamic: kompatibel font_awesome_flutter 10.x & 11.x
              child: FaIcon(icon, color: Colors.white, size: 24),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            label,
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5),
          ),
        ],
      ),
    );
  }

  
  
  
  Widget _buildFooter() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 20,
              height: 1,
              color: _borderColor,
            ),
            const SizedBox(width: 10),
            Text(
              "© 2026 Dazxneltraz V3 Alergi meninggi",
              style: TextStyle(
                  color: AppTheme.instance.border.withOpacity(0.35),
                  fontSize: 11,
                  letterSpacing: 1.5),
            ),
            const SizedBox(width: 10),
            Container(
              width: 20,
              height: 1,
              color: _borderColor,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          "Aplikasi hanya untuk bersenang-senang",
          style: TextStyle(
              color: AppTheme.instance.border.withOpacity(0.2),
              fontSize: 10,
              letterSpacing: 0.8),
        ),
      ],
    );
  }
}

class _AdvancedBackgroundPainter extends CustomPainter {
  final Color accentColor;

  _AdvancedBackgroundPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppTheme.instance.bg, AppTheme.instance.surface],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    
    final dotPaint = Paint()
      ..color = accentColor.withOpacity(0.04);
    const spacing = 28.0;
    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.2, dotPaint);
      }
    }

    
    final linePaint = Paint()
      ..color = accentColor.withOpacity(0.03)
      ..strokeWidth = 1;
    for (double i = -size.height; i < size.width + size.height; i += 60) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _DashedRingPainter extends CustomPainter {
  final Color color;
  final double radius;
  final int dashCount;

  _DashedRingPainter({
    required this.color,
    required this.radius,
    required this.dashCount,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final angleStep = (2 * math.pi) / dashCount;
    final dashAngle = angleStep * 0.45;

    for (int i = 0; i < dashCount; i++) {
      final startAngle = i * angleStep;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        dashAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CornerPainter extends CustomPainter {
  final Color color;
  final bool top;
  final bool left;

  _CornerPainter(
      {required this.color, required this.top, required this.left});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final double x = left ? 0 : size.width;
    final double y = top ? 0 : size.height;
    final double dx = left ? size.width : -size.width;
    final double dy = top ? size.height : -size.height;

    canvas.drawLine(Offset(x, y), Offset(x + dx, y), paint);
    canvas.drawLine(Offset(x, y), Offset(x, y + dy), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LandingArcPainter extends CustomPainter {
  final Color color;
  _LandingArcPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 4;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (final a in [0.0, 2.15, 4.3]) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), a, 1.05, false, p);
    }
    
    final b = Paint()
      ..color = color.withOpacity(0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const s = 10.0;
    final o = 6.0;
    
    canvas.drawLine(Offset(o, o + s), Offset(o, o), b);
    canvas.drawLine(Offset(o, o), Offset(o + s, o), b);
    
    canvas.drawLine(Offset(size.width - o - s, o), Offset(size.width - o, o), b);
    canvas.drawLine(Offset(size.width - o, o), Offset(size.width - o, o + s), b);
    
    canvas.drawLine(Offset(o, size.height - o - s), Offset(o, size.height - o), b);
    canvas.drawLine(Offset(o, size.height - o), Offset(o + s, size.height - o), b);
    
    canvas.drawLine(Offset(size.width - o - s, size.height - o),
        Offset(size.width - o, size.height - o), b);
    canvas.drawLine(Offset(size.width - o, size.height - o - s),
        Offset(size.width - o, size.height - o), b);
  }

  @override
  bool shouldRepaint(covariant _LandingArcPainter old) => old.color != color;
}
