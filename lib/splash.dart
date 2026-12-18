import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme_manager.dart';
import 'app_background.dart';
import 'comic_style.dart';
import 'package:video_player/video_player.dart';
import 'dashboard_page.dart';

class SplashScreen extends StatefulWidget {
  final String username;
  final String password;
  final String role;
  final String expiredDate;
  final String sessionKey;
  final String uid; 
  final List<Map<String, dynamic>> listBug;
  final List<Map<String, dynamic>> listBugGb;
  final List<Map<String, dynamic>> listDoos;
  final List<dynamic> news;

  const SplashScreen({
    super.key,
    required this.username,
    required this.password,
    required this.role,
    required this.expiredDate,
    required this.sessionKey,
    required this.uid,
    required this.listBug,
    this.listBugGb = const [],
    required this.listDoos,
    required this.news,
  });

  /// Factory aman dari map API (null-safe)
  factory SplashScreen.fromApi({
    required String username,
    required String password,
    required Map data,
  }) {
    final expRaw = (data['expiredDate'] ?? '').toString();
    final permanent = data['permanent'] == true ||
        expRaw.toUpperCase() == 'PERMANENT' ||
        expRaw.startsWith('2099');
    return SplashScreen(
      username: username,
      password: password,
      role: (data['role'] ?? 'fullup').toString(),
      sessionKey: (data['key'] ?? '').toString(),
      expiredDate: permanent ? 'PERMANENT' : (expRaw.isEmpty ? '-' : expRaw),
      uid: (data['uid'] ?? '').toString(),
      listBug: (data['listBug'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      listBugGb: (data['listBugGb'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      listDoos: (data['listDDoS'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      news: (data['news'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late VideoPlayerController? _videoController;
  late AnimationController _fadeController;
  late Animation<double> _textOpacityAnimation;
  bool _videoReady = false;
  bool _videoError = false;
  bool _skipPressed = false;

  Timer? _timeoutTimer;
  Timer? _checkTimer;

  
  final Color _primaryColor = const Color(0xFF050810);
  final Color _textColor = const Color(0xFFFFF5EB); 
  final Color _accentColor = const Color(0xFFFF003C); 
  final Color _accentBright = const Color(0xFF00DDFF); 

  String _typedTitle = '';
  Timer? _typeTimer;
  static const String _fullTitle = 'DAZXNELTRAZ V3';

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _textOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) {
        _fadeController.forward();
        _startTypewriter();
      }
    });

    _timeoutTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && !_videoReady && !_skipPressed) {
        _handleVideoTimeout();
      }
    });

    _initializeVideo();
  }

  void _initializeVideo() async {
    try {
      _videoController = VideoPlayerController.asset(
        "assets/videos/splash.mp4",
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );

      final initTimeout = Timer(const Duration(seconds: 5), () {
        if (mounted &&
            _videoController != null &&
            !_videoController!.value.isInitialized) {
          _handleVideoError();
        }
      });

      await _videoController!.initialize();
      initTimeout.cancel();

      if (!mounted) return;

      await _videoController!.setLooping(false);
      await _videoController!.setVolume(1.0); // suara ON, jangan mute
      setState(() {
        _videoReady = true;
      });

      _startVideoCheckTimer();

      await _videoController!.play();
      // pastikan volume lagi setelah play (beberapa device reset)
      await _videoController!.setVolume(1.0);

      _videoController!.addListener(() {
        if (!mounted) return;

        if (_videoController!.value.position >=
            _videoController!.value.duration) {
          if (_videoController!.value.duration > Duration.zero) {
            _navigateToDashboard();
          }
        }
      });
    } catch (e) {
      _handleVideoError();
    }
  }

  void _startVideoCheckTimer() {
    _checkTimer =
        Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_videoController == null ||
          !_videoController!.value.isInitialized) {
        return;
      }

      final currentPosition = _videoController!.value.position;
      final isPlaying = _videoController!.value.isPlaying;

      if (isPlaying && currentPosition.inMilliseconds > 0) {
        if (_lastPosition == currentPosition) {
          _stuckFrames++;
          if (_stuckFrames > 12) {
            timer.cancel();
            _handleVideoError();
          }
        } else {
          _lastPosition = currentPosition;
          _stuckFrames = 0;
        }
      }
    });
  }

  Duration _lastPosition = Duration.zero;
  int _stuckFrames = 0;

  void _handleVideoError() {
    if (!mounted || _skipPressed) return;

    setState(() {
      _videoError = true;
    });

    _timeoutTimer?.cancel();
    _checkTimer?.cancel();

    Future.delayed(const Duration(seconds: 1), () {
      if (mounted && !_skipPressed) {
        _navigateToDashboard();
      }
    });
  }

  void _handleVideoTimeout() {
    if (!mounted || _skipPressed) return;

    _timeoutTimer?.cancel();
    _checkTimer?.cancel();

    _navigateToDashboard();
  }

  void _navigateToDashboard() {
    if (_skipPressed) return;

    _skipPressed = true;

    _timeoutTimer?.cancel();
    _checkTimer?.cancel();

    if (_videoController != null && _videoController!.value.isInitialized) {
      _videoController!.pause();
      _videoController!.dispose();
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => DashboardPage(
          username: widget.username,
          password: widget.password,
          role: widget.role,
          expiredDate: widget.expiredDate,
          sessionKey: widget.sessionKey,
          uid: widget.uid,
          listBug: widget.listBug,
          listBugGb: widget.listBugGb,
          listDoos: widget.listDoos,
          news: widget.news,
        ),
      ),
    );
  }

  void _skipVideo() {
    if (_skipPressed) return;

    _fadeController.reverse().then((_) {
      _navigateToDashboard();
    });
  }

  void _startTypewriter() {
    _typeTimer?.cancel();
    _typedTitle = '';
    int i = 0;
    _typeTimer = Timer.periodic(const Duration(milliseconds: 140), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (i >= _fullTitle.length) {
        timer.cancel();
        return;
      }
      setState(() {
        _typedTitle = _fullTitle.substring(0, i + 1);
      });
      
      try {
        SystemSound.play(SystemSoundType.click);
      } catch (_) {}
      try {
        HapticFeedback.selectionClick();
      } catch (_) {}
      i++;
    });
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _checkTimer?.cancel();
    _typeTimer?.cancel();
    _fadeController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _primaryColor,
      body: GestureDetector(
        onTap: _skipVideo,
        child: Stack(
          children: [
            
            if (_videoReady && !_videoError && _videoController != null)
              Positioned.fill(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _videoController!.value.size.width,
                    height: _videoController!.value.size.height,
                    child: VideoPlayer(_videoController!),
                  ),
                ),
              )
            else
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 1.2,
                      colors: [
                        const Color(0xFF0D1B2A),
                        _primaryColor,
                      ],
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _accentColor.withOpacity(0.2),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _accentColor.withOpacity(0.08),
                            blurRadius: 40,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.15),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withOpacity(0.55),
                    ],
                    stops: const [0.0, 0.25, 0.65, 1.0],
                  ),
                ),
              ),
            ),

            
            Center(
              child: FadeTransition(
                opacity: _textOpacityAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 1,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            _accentColor.withOpacity(0.7),
                          ],
                        ),
                      ),
                      margin: const EdgeInsets.only(bottom: 28),
                    ),
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [
                          Color(0xFF00B4FF),
                          Color(0xFF00DDFF), // sama vibe "DAZXNELTRAZ V3 alergi meninggi"
                          Color(0xFF57A6FF),
                          Color(0xFFFF6BCB), // sentuhan pink
                        ],
                        stops: [0.0, 0.35, 0.7, 1.0],
                      ).createShader(bounds),
                      child: Text(
                        _typedTitle.isEmpty ? ' ' : _typedTitle,
                        style: TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 10,
                          height: 1.1,
                          fontFamily: 'Rajdhani',
                          shadows: [
                            Shadow(
                              color: const Color(0xFF00DDFF).withOpacity(0.75),
                              blurRadius: 22,
                              offset: const Offset(0, 0),
                            ),
                            Shadow(
                              color: Colors.black.withOpacity(0.75),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 14),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 6),
                      child: Text(
                        "DAZXNELTRAZ V3 alergi meninggi",
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w300,
                          color: const Color(0xFF00DDFF).withOpacity(0.95), 
                          letterSpacing: 2.5,
                          fontStyle: FontStyle.italic,
                          fontFamily: 'Rajdhani',
                          shadows: [
                            Shadow(
                              color: Colors.black.withOpacity(0.9),
                              blurRadius: 6,
                              offset: const Offset(0, 1),
                            ),
                            Shadow(
                              color: _accentColor.withOpacity(0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 0),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Container(
                      width: 80,
                      height: 1,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            _accentColor.withOpacity(0.5),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      margin: const EdgeInsets.only(top: 28),
                    ),
                  ],
                ),
              ),
            ),

            
            Positioned(
              top: 44,
              right: 20,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: _skipVideo,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 9),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        // Synth Magenta — HEX FF2FA3
                        color: const Color(0xFFFF2FA3).withOpacity(0.85),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF2FA3).withOpacity(0.28),
                          blurRadius: 12,
                        ),
                        BoxShadow(
                          color: Colors.black.withOpacity(0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.fast_forward_rounded,
                          color: const Color(0xFFFF2FA3),
                          size: 15,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'SKIP',
                          style: TextStyle(
                            color: const Color(0xFFFF2FA3),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.8,
                            fontFamily: 'Rajdhani',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            
            if (_videoError)
              Positioned(
                top: 100,
                left: 24,
                right: 24,
                child: AnimatedOpacity(
                  opacity: 1.0,
                  duration: const Duration(milliseconds: 500),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.65),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFFF003C).withOpacity(0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.info_outline,
                            color: const Color(0xFFFF003C), size: 15),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            "Video tidak tersedia, melanjutkan...",
                            style: const TextStyle(
                              color: const Color(0xFFFF003C),
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            
            Positioned(
              bottom: 28,
              left: 0,
              right: 0,
              child: FadeTransition(
                opacity: _textOpacityAnimation,
                child: Column(
                  children: [
                    if (!_videoReady || _videoError)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              margin: const EdgeInsets.only(right: 7),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _videoError
                                    ? const Color(0xFFFF003C)
                                    : _accentColor,
                                boxShadow: [
                                  BoxShadow(
                                    color: (_videoError
                                            ? const Color(0xFFFF003C)
                                            : _accentColor)
                                        .withOpacity(0.6),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              _videoError
                                  ? "Mode fallback aktif"
                                  : "Memuat...",
                              style: TextStyle(
                                fontSize: 10,
                                color: _textColor.withOpacity(0.55),
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Text(
                      'Klik di mana saja untuk melanjutkan',
                      style: TextStyle(
                        color: _textColor.withOpacity(0.35),
                        fontSize: 10.5,
                        fontStyle: FontStyle.italic,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "powered by @dazxneltraz12",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                        letterSpacing: 6,
                        fontFamily: 'Rajdhani',
                        shadows: [
                          Shadow(
                            color: Colors.white.withOpacity(0.95),
                            blurRadius: 16,
                          ),
                          Shadow(
                            color: const Color(0xFF81D4FA).withOpacity(0.8),
                            blurRadius: 22,
                          ),
                          Shadow(
                            color: Colors.white.withOpacity(0.5),
                            blurRadius: 8,
                            offset: const Offset(0, 0),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}