import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'app_background.dart';
import 'comic_style.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'splash.dart';
import 'api.dart';

String get baseUrl => Api.api; 

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with TickerProviderStateMixin {
  final userController = TextEditingController();
  final passController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool isLoading = false;
  bool _verifySuccessMsg = false;
  bool _obscurePassword = true;
  String? androidId;

  late AnimationController _entryController;
  late AnimationController _ambientController;
  late AnimationController _scanController;
  late AnimationController _pulseController;
  late AnimationController _blinkController;
  late AnimationController _coverController;
  late AnimationController _idleController;
  late AnimationController _gridController;
  Offset _gridTouch = Offset.zero;
  bool _gridTouching = false;

  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  late Animation<double> _ambientAnim;
  late Animation<double> _scanAnim;
  late Animation<double> _pulseAnim;
  late Animation<double> _logoScaleAnim;

  bool _userFocused = false;
  bool _passFocused = false;
  bool _showRobotBubble = false;
  int _robotTapIndex = 0;
  final List<String> _robotTapMessages = const [
    'Halo agent! Siap masuk Dazxneltraz V3?',
    'Aku jaga keamanan akunmu ✨',
    'Username dulu, password belakangan~',
    'Rahasia aman di sini, tenang aja',
    'Klik login kalau udah siap!',
    'Selamat datang di portal Dazxneltraz V3',
  ];

  String _safeExpired(dynamic data) {
    if (data is! Map) return 'PERMANENT';
    final m = Map<String, dynamic>.from(data as Map);
    if (m['permanent'] == true || m['permanent'] == 1 || m['permanent'] == 'true') {
      return 'PERMANENT';
    }
    final exp = (m['expiredDate'] ?? m['expired'] ?? '').toString().trim();
    if (exp.isEmpty) return 'PERMANENT';
    if (exp.toUpperCase() == 'PERMANENT' || exp.startsWith('2099')) return 'PERMANENT';
    try {
      final d = DateTime.parse(exp);
      if (d.year >= 2090 || d.difference(DateTime.now()).inDays > 900) return 'PERMANENT';
    } catch (_) {}
    return exp;
  }

  final FocusNode _userFocusNode = FocusNode();
  final FocusNode _passFocusNode = FocusNode();

  
  
  Color get _bgDark        => const Color(0xFF0A0A1A);
  Color get _surfaceColor  => const Color(0xFF141428);
  Color get _cardColor     => const Color(0xFF12122A);
  Color get _accentColor   => const Color(0xFF00DDFF); // electric cyan // ultra violet // neon cyan
  Color get _accentSoft    => const Color(0xFFFF0090); // neon pink // hot pink
  Color get _accentDim     => const Color(0xFF00DDFF); // electric cyan // magenta
  Color get _textPrimary   => const Color(0xFFFFFFFF);
  Color get _textSecondary => const Color(0xFF9FD9E0);
  Color get _borderColor   => const Color(0xFF141428);

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _setupFocusListeners();
    initLogin();
  }

  void _setupFocusListeners() {
    _userFocusNode.addListener(() => setState(() => _userFocused = _userFocusNode.hasFocus));
    _passFocusNode.addListener(() {
      final f = _passFocusNode.hasFocus;
      setState(() => _passFocused = f);
      if (f) {
        _coverController.forward();
      } else {
        _coverController.reverse();
      }
    });
    
    passController.addListener(() {
      if (mounted && _passFocused) setState(() {});
    });
  }

  void _initAnimations() {
    _entryController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
    _blinkController = AnimationController(vsync: this, duration: const Duration(milliseconds: 160));
    _coverController = AnimationController(vsync: this, duration: const Duration(milliseconds: 720));
    _idleController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
    _startBlinkLoop();
    _fadeAnim  = CurvedAnimation(parent: _entryController, curve: const Interval(0.0, 0.6, curve: Curves.easeOut));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entryController, curve: const Interval(0.1, 0.7, curve: Curves.easeOutCubic)));
    _logoScaleAnim = Tween<double>(begin: 0.6, end: 1.0)
        .animate(CurvedAnimation(parent: _entryController, curve: const Interval(0.0, 0.5, curve: Curves.elasticOut)));

    _ambientController = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat(reverse: true);
    _gridController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _ambientAnim = CurvedAnimation(parent: _ambientController, curve: Curves.easeInOutSine);

    _scanController = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    _scanAnim = CurvedAnimation(parent: _scanController, curve: Curves.linear);

    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0)
        .animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine));
  }

  
  Future<void> initLogin() async {
    androidId = await getAndroidId();
    final prefs = await SharedPreferences.getInstance();
    final savedUser = prefs.getString("username");
    final savedPass = prefs.getString("password");
    final savedKey  = prefs.getString("key");
    final savedUid  = prefs.getString("uid") ?? '';

    if (savedUser != null && savedPass != null && savedKey != null) {
      final uri = Uri.parse(
          "$baseUrl/myInfo?username=$savedUser&password=$savedPass&androidId=$androidId&key=$savedKey");
      try {
        final res  = await http.get(uri);
        final data = jsonDecode(res.body);
        if (data['valid'] == true && mounted) {
          
          final uid = data['uid']?.toString() ?? savedUid;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => SplashScreen(
                username: savedUser,
                password: savedPass,
                role: (data['role'] ?? 'fullup').toString(),
                sessionKey: (data['key'] ?? savedKey).toString(),
                expiredDate: _safeExpired(data),
                uid: uid,
                listBug: (data['listBug'] as List? ?? [])
                    .map((e) => Map<String, dynamic>.from(e as Map)).toList(),
                listBugGb: (data['listBugGb'] as List? ?? [])
                    .map((e) => Map<String, dynamic>.from(e as Map)).toList(),
                listDoos: (data['listDDoS'] as List? ?? [])
                    .map((e) => Map<String, dynamic>.from(e as Map)).toList(),
                news: (data['news'] as List? ?? [])
                    .map((e) => Map<String, dynamic>.from(e as Map)).toList(),
              ),
            ),
          );
        }
      } catch (_) {}
    }
  }

  Future<String> getAndroidId() async {
    final deviceInfo = DeviceInfoPlugin();
    final android   = await deviceInfo.androidInfo;
    return android.id ?? "unknown_device";
  }

  Future<void> login() async {
    if (!_formKey.currentState!.validate()) return;
    final username = userController.text.trim();
    final password = passController.text.trim();
    setState(() => isLoading = true);
    try {
      final validate = await http.post(
        Uri.parse("$baseUrl/validate"),
        headers: {"Content-Type": "application/x-www-form-urlencoded"},
        body: {
          "username": username,
          "password": password,
          "androidId": androidId ?? "unknown_device",
          "version": Api.currentVersion,
        },
      );
      final validData = jsonDecode(validate.body);
      if (validData['expired'] == true) {
        _showPopup(
          title: "⏳ Access Expired",
          message: "Akses kamu udah habis nih.\nPerpanjang dulu ya biar bisa masuk lagi.",
          color: AppTheme.instance.accent,
          showContact: true,
        );
      } else if (validData['valid'] != true) {
        final errorMsg = (validData['message'] ?? "").toLowerCase();
        if (errorMsg.contains("perangkat") ||
            errorMsg.contains("device") ||
            errorMsg.contains("another")) {
          _showPopup(
            title: "⚠️ Sesi Aktif",
            message: "Akun ini masih aktif di perangkat lain.\nLogout dulu di sana ya, baru coba lagi.",
            color: AppTheme.instance.accent,
          );
        } else {
          _showPopup(
            title: "Login gagal",
            message: "Username atau password tidak sesuai. Silakan periksa kembali.",
            color: _accentColor,
          );
        }
      } else {
        // Bot dulu: akun valid → baru lanjut login
        if (mounted) {
          setState(() {
            _verifySuccessMsg = true;
            _showRobotBubble = true;
          });
          await Future.delayed(const Duration(milliseconds: 1200));
        }

        final prefs = await SharedPreferences.getInstance();
        prefs.setString("username", username);
        prefs.setString("password", password);
        prefs.setString("key", validData['key']);
        
        final uid = validData['uid']?.toString() ?? '';
        prefs.setString("uid", uid);

        
        try {
          final sk = validData['key']?.toString() ?? '';
          if (sk.isNotEmpty) {
            final stRes = await http.get(Uri.parse("$baseUrl/storan/status?key=$sk")).timeout(const Duration(seconds: 8));
            final stBody = stRes.body.trim();
            if (stBody.isNotEmpty && !stBody.startsWith('<')) {
              final st = jsonDecode(stBody);
              if (st is Map && st['hasCredit'] == true && mounted) {
                final cr = st['credit'] ?? {};
                await showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    backgroundColor: _cardColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    title: const Text('✅ STORAN DI-ACC', style: TextStyle(fontWeight: FontWeight.w800)),
                    content: Text(
                      'Kredit create akun aktif.\n\n'
                      'Role target: ${(cr['targetRole'] ?? '-').toString().toUpperCase()}\n'
                      'Nominal: Rp ${cr['amount'] ?? '-'}\n\n'
                      'Buat 1 akun dulu di menu Create Account ya.',
                      style: const TextStyle(height: 1.4),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
                    ],
                  ),
                );
              }
              
            }
          }
        } catch (_) {}

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => SplashScreen(
                username: username,
                password: password,
                role: (validData['role'] ?? 'fullup').toString(),
                sessionKey: (validData['key'] ?? '').toString(),
                expiredDate: _safeExpired(validData),
                uid: uid,
                listBug: (validData['listBug'] as List? ?? [])
                    .map((e) => Map<String, dynamic>.from(e as Map)).toList(),
                listBugGb: (validData['listBugGb'] as List? ?? [])
                    .map((e) => Map<String, dynamic>.from(e as Map)).toList(),
                listDoos: (validData['listDDoS'] as List? ?? [])
                    .map((e) => Map<String, dynamic>.from(e as Map)).toList(),
                news: (validData['news'] as List? ?? [])
                    .map((e) => Map<String, dynamic>.from(e as Map)).toList(),
              ),
            ),
          );
        }
      }
    } catch (e) {
      _showPopup(
        title: "Koneksi bermasalah",
        message: "Gagal nyambung ke server.\nCek dulu internetnya ya.",
        color: _accentColor,
      );
    }
    setState(() => isLoading = false);
  }

  void _showPopup({
    required String title,
    required String message,
    Color color = Colors.white,
    bool showContact = false,
  }) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: _accentColor, width: 1.5),
        ),
        title: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        content: Text(message, style: TextStyle(color: _textSecondary)),
        actions: [
          if (showContact)
            TextButton(
              onPressed: () async {
                await launchUrl(Uri.parse("https://t.me/dazxneltraz12"),
                    mode: LaunchMode.externalApplication);
              },
              child: Text("Contact Admin", style: TextStyle(color: _accentColor)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(color: _accentColor),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text("Close",
                  style: TextStyle(color: _accentColor, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  void _startBlinkLoop() async {
    while (mounted) {
      await Future.delayed(Duration(milliseconds: 2200 + (DateTime.now().millisecond % 1800)));
      if (!mounted) break;
      if (_passFocused) continue;
      try {
        await _blinkController.forward();
        await _blinkController.reverse();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _entryController.dispose();
    _ambientController.dispose();
    _scanController.dispose();
    _pulseController.dispose();
    _blinkController.dispose();
    _coverController.dispose();
    _idleController.dispose();
    _gridController.dispose();
    _userFocusNode.dispose();
    _passFocusNode.dispose();
    userController.dispose();
    passController.dispose();
    super.dispose();
  }

  
  
  
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return ListenableBuilder(
      listenable: AppTheme.instance,
      builder: (context, _) {
    return Scaffold(
      backgroundColor: const Color(0xFF060A10),
      body: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: Color(0xFF0B0F14))),
          // Grid animasi efek hover (video login)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _gridController,
              builder: (_, __) => GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanStart: (d) => setState(() {
                  _gridTouching = true;
                  _gridTouch = d.localPosition;
                }),
                onPanUpdate: (d) => setState(() {
                  _gridTouch = d.localPosition;
                }),
                onPanEnd: (_) => setState(() => _gridTouching = false),
                onTapDown: (d) => setState(() {
                  _gridTouching = true;
                  _gridTouch = d.localPosition;
                }),
                onTapUp: (_) => setState(() => _gridTouching = false),
                child: CustomPaint(
                  painter: _HoverGridPainter(
                    t: _gridController.value,
                    touch: _gridTouch,
                    touching: _gridTouching,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Center(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 32),
                        _buildTopBadge(),
                        const SizedBox(height: 24),
                        
                        _buildFormCard(),
                        const SizedBox(height: 24),
                        _buildBottomMetaRow(),
                        const SizedBox(height: 32),
                      ],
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

  
  Widget _buildTopBadge() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: _accentColor.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _accentColor.withOpacity(0.35), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BlinkingOnlineDot(),
              const SizedBox(width: 8),
              const Text(
                "SISTEM ONLINE",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontFamily: 'Rajdhani',
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  
  Widget _buildLogo() {
    return const SizedBox.shrink();
  }

  List<Widget> _buildLogoTicks() {
    return List.generate(4, (i) {
      final angle = (i * math.pi / 2) + (math.pi / 4);
      return Transform.rotate(
        angle: angle,
        child: Transform.translate(
          offset: const Offset(0, -68),
          child: Container(
            width: 10,
            height: 2,
            color: _accentColor.withOpacity(0.6),
          ),
        ),
      );
    });
  }

  
  Widget _buildTitleBlock() {
    return Column(
      children: [
        const Text(
          "WELCOME BACK",
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontFamily: 'Rajdhani',
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 28, height: 1, color: _accentColor.withOpacity(0.4)),
            const SizedBox(width: 10),
            const Text(
              "Sign in to your account",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontFamily: 'Rajdhani',
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(width: 10),
            Container(width: 28, height: 1, color: _accentColor.withOpacity(0.4)),
          ],
        ),
      ],
    );
  }

  
  Widget _buildSystemStatusRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _statusChipText("BUG"),
        const SizedBox(width: 10),
        _statusChipText("TERUPDATE"),
        const SizedBox(width: 10),
        _statusChipText("SECURE"),
      ],
    );
  }

  Widget _statusChipText(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.10),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Colors.white.withOpacity(0.28), width: 1),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontFamily: 'Rajdhani',
          fontWeight: FontWeight.w700,
          letterSpacing: 1.15,
        ),
      ),
    );
  }

  Widget _statusChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: TextStyle(
                  color: _accentColor,
                  fontSize: 8,
                  fontFamily: 'Rajdhani',
                  letterSpacing: 1)),
          const SizedBox(width: 4),
          Text(value,
              style: TextStyle(
                  color: _textSecondary,
                  fontSize: 8,
                  fontFamily: 'Rajdhani')),
        ],
      ),
    );
  }

  
  Widget _buildFormCard() {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _coverController,
        _idleController,
        _blinkController,
        _pulseController,
      ]),
      builder: (context, _) {
        final cover = Curves.easeInOutCubic.transform(_coverController.value);
        double look = 0;
        if (_passFocused) {
          look = 0;
        } else if (_userFocused) {
          look = 0.45;
        } else {
          look = ((_idleController.value * 2 - 1) * 0.7);
        }
        final bubbleText = _robotBubbleText();
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                // Kartu form gaya TV — robot nempel di atas
                Padding(
                  padding: const EdgeInsets.only(top: 108),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(22, 42, 22, 22),
                    decoration: BoxDecoration(
                      // Kotak gaya TV / neo-brutal (tanpa glow biru)
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF1E2433),
                          Color(0xFF141820),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: const Color(0xFF0A0A0A),
                        width: 2.8,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFF000000),
                          offset: Offset(4, 4),
                          blurRadius: 0,
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Masuk ke Akun Anda',
                            style: TextStyle(
                              color: Color(0xFFE8E4FF),
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                              fontFamily: 'Rajdhani',
                            ),
                          ),
                          const SizedBox(height: 22),
                          _buildInputField(
                            controller: userController,
                            focusNode: _userFocusNode,
                            label: 'Username',
                            hint: 'Nama Pengguna',
                            icon: Icons.person_outline_rounded,
                            isFocused: _userFocused,
                            isPassword: false,
                          ),
                          const SizedBox(height: 14),
                          _buildInputField(
                            controller: passController,
                            focusNode: _passFocusNode,
                            label: 'Password',
                            hint: 'Kata Sandi',
                            icon: Icons.lock_outline_rounded,
                            isFocused: _passFocused,
                            isPassword: true,
                          ),
                          const SizedBox(height: 22),
                          _buildButton(),
                        ],
                      ),
                    ),
                  ),
                ),

                // Kepala robot (di bawah bubble)
                Positioned(
                  top: 18,
                  child: GestureDetector(
                    onTap: _onRobotTap,
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox(
                      width: 172,
                      height: 118,
                      child: CustomPaint(
                        painter: _LoginRobotPainter(
                          blink: _blinkController.value,
                          cover: cover,
                          look: look,
                          idle: _idleController.value,
                          passLen: passController.text.length,
                        ),
                      ),
                    ),
                  ),
                ),

                // Tangan samping (neo-brutal hard shadow)
                Positioned(
                  top: 96,
                  left: 16,
                  child: _RobotHand(left: true, idle: _idleController.value),
                ),
                Positioned(
                  top: 96,
                  right: 16,
                  child: _RobotHand(left: false, idle: _idleController.value),
                ),

                // Kaki bawah kartu (gaya TV stand)
                Positioned(
                  bottom: -14,
                  left: 36,
                  child: _RobotFoot(left: true),
                ),
                Positioned(
                  bottom: -14,
                  right: 36,
                  child: _RobotFoot(left: false),
                ),

                // Bubble DI ATAS kepala (z-order paling atas, tidak di belakang)
                if (bubbleText.isNotEmpty)
                  Positioned(
                    top: -36,
                    child: AnimatedOpacity(
                      opacity: 1,
                      duration: const Duration(milliseconds: 220),
                      child: _RobotBubble(text: bubbleText),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _robotBubbleText() {
    final u = userController.text.trim();
    final p = passController.text;
    // Setelah validasi sukses — prioritas tertinggi
    if (_verifySuccessMsg) {
      return '✅ Akun valid · verifikasi berhasil';
    }
    if (p.isNotEmpty) {
      // Jangan bilang "terlalu pendek" — biarkan user isi, feedback saat login
      return 'Siap dicek. Tekan MASUK APLIKASI';
    }
    if (_passFocused) {
      return 'Isi password dulu, ketua';
    }
    if (_userFocused) {
      if (u.isEmpty) return 'Masukkan identitas agent';
      return '✅ Username oke. Lanjut password';
    }
    if (u.isNotEmpty && p.isEmpty) return '✅ Username oke. Lanjut password';
    if (_showRobotBubble) {
      return _robotTapMessages[_robotTapIndex % _robotTapMessages.length];
    }
    return '';
  }

  void _onRobotTap() {
    setState(() {
      _showRobotBubble = true;
      _robotTapIndex++;
    });
    Future.delayed(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _showRobotBubble = false);
    });
  }


  Widget _buildCardHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: _borderColor, width: 1)),
        gradient: LinearGradient(
          colors: [_accentColor.withOpacity(0.08), Colors.transparent],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.security_rounded, color: _accentColor, size: 16),
          const SizedBox(width: 10),
          Text(
            "Akses aman PORTAL",
            style: const TextStyle(
              color: Color(0xFFE8EEF8),
              fontSize: 11,
              fontFamily: 'Rajdhani',
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const Spacer(),
          
          Row(
            children: [
              _dot(_accentColor),
              const SizedBox(width: 4),
              _dot(_accentSoft),
              const SizedBox(width: 4),
              _dot(_borderColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dot(Color color) => Container(
    width: 8, height: 8,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );

  Widget _buildHintRow() {
    return Row(
      children: [
        Icon(Icons.info_outline_rounded, color: _textSecondary.withOpacity(0.4), size: 12),
        const SizedBox(width: 6),
        Text(
          "Lengkapi username dan password terlebih dahulu",
          style: TextStyle(
            color: _textSecondary.withOpacity(0.4),
            fontSize: 10,
            fontFamily: 'Rajdhani',
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, _borderColor],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            "Dazxneltraz V3",
            style: TextStyle(
              color: _textSecondary.withOpacity(0.4),
              fontSize: 9,
              fontFamily: 'Rajdhani',
              letterSpacing: 2,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_borderColor, Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    );
  }

  
  Widget _buildInputField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required String hint,
    required IconData icon,
    required bool isFocused,
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 7),
          child: Row(
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  color: isFocused ? _accentColor : _textSecondary.withOpacity(0.6),
                  fontSize: 9,
                  fontFamily: 'Rajdhani',
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 6),
              if (isFocused)
                Container(
                  width: 4, height: 4,
                  decoration: BoxDecoration(
                    color: _accentColor,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: _accentColor.withOpacity(0.7), blurRadius: 4)],
                  ),
                ),
            ],
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 54,
          decoration: BoxDecoration(
            color: const Color(0xFF1A2332),
            borderRadius: BorderRadius.circular(14),
            
            border: Border.all(
              color: isFocused
                  ? const Color(0xFF5B8CFF)
                  : const Color(0xFF2A3548),
              width: isFocused ? 1.4 : 1,
            ),
            boxShadow: isFocused
                ? [
                    BoxShadow(
                      color: const Color(0xFF5B8CFF).withOpacity(0.18),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
          child: TextFormField(
            onChanged: (_) => setState(() {}),
            controller: controller,
            focusNode: focusNode,
            obscureText: isPassword ? _obscurePassword : false,
            style: const TextStyle(
              color: Color(0xFFE8EEF8),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            cursorColor: const Color(0xFF5B8CFF),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.transparent,
              hintText: hint,
              hintStyle: const TextStyle(
                color: Color(0xFF6B7A90),
                fontSize: 13,
              ),
              prefixIcon: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Icon(
                  icon,
                  color: isFocused
                      ? _accentColor
                      : _textSecondary.withOpacity(0.5),
                  size: 20,
                ),
              ),
              suffixIcon: isPassword
                  ? IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: _textSecondary.withOpacity(0.5),
                        size: 18,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    )
                  : null,
              
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorStyle: const TextStyle(
                height: 0,
                fontSize: 0,
                color: Colors.transparent,
              ),
              errorMaxLines: 1,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
            validator: (value) {
              // teks error hanya di bubble robot
              if (value == null || value.trim().isEmpty) {
                return ' ';
              }
              return null;
            },
          ),
        ),
      ],
    );
  }

  
  Widget _buildButton() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
      width: isLoading ? 58 : double.infinity,
      height: 52,
      decoration: BoxDecoration(
        gradient: isLoading
            ? const LinearGradient(
                colors: [Color(0xFFFF5C8A), Color(0xFFE11D48)],
              )
            : const LinearGradient(
                colors: [Color(0xFFFF2D55), Color(0xFFE11D48)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(isLoading ? 29 : 14),
        border: Border.all(color: const Color(0xFF0A0A0A), width: 2.4),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF000000),
            offset: Offset(4, 4),
            blurRadius: 0,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : login,
          borderRadius: BorderRadius.circular(isLoading ? 29 : 16),
          splashColor: Colors.white.withOpacity(0.12),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.login_rounded,
                          color: Colors.white, size: 18),
                      SizedBox(width: 10),
                      Text(
                        "MASUK APLIKASI",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                          fontFamily: 'Rajdhani',
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  
  Widget _buildBottomMetaRow() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shield_outlined, color: _textSecondary.withOpacity(0.3), size: 12),
            const SizedBox(width: 6),
            Text(
              "gacor •  secure •  terupdate",
              style: TextStyle(
                color: _textSecondary.withOpacity(0.3),
                fontSize: 10,
                fontFamily: 'Rajdhani',
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          "© 2026 Dazxneltraz V3 Always bright",
          style: TextStyle(
            color: _textSecondary.withOpacity(0.15),
            fontSize: 9,
            fontFamily: 'Rajdhani',
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }

  
  List<Widget> _buildAmbientBlobs(Size size) {
    final t = _ambientAnim.value;
    return [
      Positioned(
        top: -80 + t * 30,
        left: -60 + t * 20,
        child: Container(
          width: 280,
          height: 280,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [_accentColor.withOpacity(0.12), Colors.transparent],
            ),
          ),
        ),
      ),
      Positioned(
        bottom: -80 - t * 20,
        right: -60 + t * 10,
        child: Container(
          width: 320,
          height: 320,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [_accentSoft.withOpacity(0.08), Colors.transparent],
            ),
          ),
        ),
      ),
      Positioned(
        top: size.height * 0.4 + t * 40,
        right: -40,
        child: Container(
          width: 160,
          height: 160,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [_accentDim.withOpacity(0.07), Colors.transparent],
            ),
          ),
        ),
      ),
    ];
  }

  
  Widget _buildScanLine(Size size) {
    final y = _scanAnim.value * size.height;
    return Positioned(
      top: y,
      left: 0,
      right: 0,
      child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.transparent,
              _accentColor.withOpacity(0.06),
              _accentColor.withOpacity(0.1),
              _accentColor.withOpacity(0.06),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final Color accentColor;

  _GridPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = accentColor.withOpacity(0.04)
      ..strokeWidth = 0.5;

    const spacing = 40.0;

    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    
    final accentPaint = Paint()
      ..color = accentColor.withOpacity(0.18)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const markLen = 20.0;
    
    canvas.drawLine(const Offset(16, 16), const Offset(16 + markLen, 16), accentPaint);
    canvas.drawLine(const Offset(16, 16), const Offset(16, 16 + markLen), accentPaint);
    
    canvas.drawLine(Offset(size.width - 16, 16), Offset(size.width - 16 - markLen, 16), accentPaint);
    canvas.drawLine(Offset(size.width - 16, 16), Offset(size.width - 16, 16 + markLen), accentPaint);
    
    canvas.drawLine(Offset(16, size.height - 16), Offset(16 + markLen, size.height - 16), accentPaint);
    canvas.drawLine(Offset(16, size.height - 16), Offset(16, size.height - 16 - markLen), accentPaint);
    
    canvas.drawLine(Offset(size.width - 16, size.height - 16), Offset(size.width - 16 - markLen, size.height - 16), accentPaint);
    canvas.drawLine(Offset(size.width - 16, size.height - 16), Offset(size.width - 16, size.height - 16 - markLen), accentPaint);
  }

  @override
  bool shouldRepaint(_GridPainter _) => false;
}

class _RobotCircuitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = const Color(0xFF5B8CFF).withOpacity(0.06)
      ..strokeWidth = 1;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [const Color(0xFF5B8CFF).withOpacity(0.18), Colors.transparent],
      ).createShader(Rect.fromCircle(center: Offset(size.width * 0.5, size.height * 0.22), radius: size.width * 0.55));
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.22), size.width * 0.55, glow);
    final line = Paint()
      ..color = const Color(0xFF5B8CFF).withOpacity(0.22)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(0, size.height * 0.7)
      ..lineTo(size.width * 0.2, size.height * 0.7)
      ..lineTo(size.width * 0.28, size.height * 0.62)
      ..lineTo(size.width * 0.72, size.height * 0.62)
      ..lineTo(size.width * 0.8, size.height * 0.7)
      ..lineTo(size.width, size.height * 0.7);
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RobotHand extends StatelessWidget {
  final bool left;
  final double idle;
  const _RobotHand({required this.left, required this.idle});

  @override
  Widget build(BuildContext context) {
    final bob = (idle - 0.5) * 2.0;
    return Transform.translate(
      offset: Offset(0, bob),
      child: CustomPaint(
        size: const Size(28, 22),
        painter: _HandPainter(left: left),
      ),
    );
  }
}

class _HandPainter extends CustomPainter {
  final bool left;
  _HandPainter({required this.left});

  @override
  void paint(Canvas canvas, Size size) {
    // tangan neo-brutal (border tebal hitam)
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 4),
      const Radius.circular(9),
    );
    // hard shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(3, 3, size.width - 2, size.height - 4),
        const Radius.circular(9),
      ),
      Paint()..color = const Color(0xFF0A0A0A).withOpacity(0.5),
    );
    canvas.drawRRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF60A5FA), Color(0xFF2563EB)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(r.outerRect),
    );
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFF0A0A0A),
    );
    // highlight
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.35),
        width: size.width * 0.45,
        height: 5,
      ),
      Paint()..color = Colors.white.withOpacity(0.25),
    );
  }

  @override
  bool shouldRepaint(covariant _HandPainter old) => old.left != left;
}

class _RobotFoot extends StatelessWidget {
  final bool left;
  const _RobotFoot({required this.left});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(26, 16),
      painter: _FootPainter(left: left),
    );
  }
}

class _FootPainter extends CustomPainter {
  final bool left;
  _FootPainter({required this.left});

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 4),
      const Radius.circular(9),
    );
    // hard shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(3, 3, size.width - 2, size.height - 4),
        const Radius.circular(9),
      ),
      Paint()..color = const Color(0xFF0A0A0A).withOpacity(0.5),
    );
    canvas.drawRRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF818CF8), Color(0xFF4F46E5)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(r.outerRect),
    );
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFF0A0A0A),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.35),
        width: size.width * 0.45,
        height: 4,
      ),
      Paint()..color = Colors.white.withOpacity(0.22),
    );
  }

  @override
  bool shouldRepaint(covariant _FootPainter old) => old.left != left;
}

class _RobotBubble extends StatelessWidget {
  final String text;
  const _RobotBubble({required this.text});

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    final hasCheck = text.contains('✅');
    return Container(
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2235),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF0A0A0A), width: 2.4),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF000000),
            offset: Offset(4, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: hasCheck ? const Color(0xFF22C55E) : const Color(0xFF0080FF),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFF0A0A0A), width: 1.5),
            ),
            child: Icon(
              hasCheck ? Icons.check_rounded : Icons.smart_toy_rounded,
              size: 12,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFFE8EEF8),
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.15,
                fontFamily: 'Rajdhani',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginRobotPainter extends CustomPainter {
  final double blink;
  final double cover;
  final double look;
  final double idle;
  final int passLen;

  _LoginRobotPainter({
    required this.blink,
    required this.cover,
    required this.look,
    required this.idle,
    required this.passLen,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final bob = (idle - 0.5) * 1.8;
    final t = Curves.easeInOutCubic.transform(cover.clamp(0.0, 1.0));

    // Kepala gaya TV / monitor neo-brutal (mirip foto kedua)
    final headCy = 56.0 + bob;
    final headW = 128.0;
    final headH = 82.0;
    const headRadius = 18.0;

    // === ANTENA (foto kedua) ===
    final antTop = headCy - headH / 2 - 16;
    canvas.drawLine(
      Offset(cx, headCy - headH / 2 + 2),
      Offset(cx, antTop),
      Paint()
        ..color = const Color(0xFF0A0A0A)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(cx, antTop - 2), 6.0, Paint()..color = const Color(0xFFF1F5F9));
    canvas.drawCircle(
      Offset(cx, antTop - 2),
      6.0,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFF0A0A0A),
    );
    canvas.drawCircle(
      Offset(cx - 1.6, antTop - 3.6),
      1.8,
      Paint()..color = Colors.white.withOpacity(0.9),
    );

    // === Side pods / telinga (lebih boxy) ===
    void ear(double side) {
      final ex = cx + side * (headW / 2 + 5);
      final earRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(ex, headCy + 6), width: 16, height: 36),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(ex + side * 2, headCy + 8), width: 16, height: 36),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFF0A0A0A).withOpacity(0.45),
      );
      canvas.drawRRect(
        earRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF60A5FA), Color(0xFF2563EB)],
          ).createShader(earRect.outerRect),
      );
      canvas.drawRRect(
        earRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = const Color(0xFF0A0A0A),
      );
    }
    ear(-1);
    ear(1);

    // === Kepala utama gaya kotak TV ===
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, headCy), width: headW, height: headH),
      const Radius.circular(headRadius),
    );
    // hard shadow hitam offset 4px
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx + 4, headCy + 4), width: headW, height: headH),
        const Radius.circular(headRadius),
      ),
      Paint()..color = const Color(0xFF000000),
    );
    final headGrad = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF5B9DFF),
          Color(0xFF0080FF),
          Color(0xFF1D4ED8),
        ],
      ).createShader(headRect.outerRect);
    canvas.drawRRect(headRect, headGrad);

    // thick black border neo-brutal
    canvas.drawRRect(
      headRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..color = const Color(0xFF0A0A0A),
    );

    // soft top shine
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, headCy - 22), width: headW * 0.68, height: 16),
        const Radius.circular(10),
      ),
      Paint()..color = Colors.white.withOpacity(0.18),
    );

    final faceAlpha = (1.0 - t * 0.88).clamp(0.12, 1.0);

    // === Visor / face hitam (rounded) ===
    final visor = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, headCy - 2), width: 92, height: 42),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      visor,
      Paint()..color = const Color(0xFF0A0A0A).withOpacity(0.97 * faceAlpha),
    );
    // thin inner border
    canvas.drawRRect(
      visor,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF1E293B).withOpacity(0.9 * faceAlpha),
    );

    // === Pipi blush (lebih jelas) ===
    if (t < 0.6) {
      final cheekPaint = Paint()
        ..color = const Color(0xFF93C5FD).withOpacity(0.42 * faceAlpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx - 34, headCy + 14), width: 16, height: 9),
        cheekPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx + 34, headCy + 14), width: 16, height: 9),
        cheekPaint,
      );
    }

    // === Mata PUTIH besar + pupil hitam (mirip foto kedua) ===
    final eyeOpen = (1.0 - blink) * faceAlpha;
    final lx = look * 5.0 * faceAlpha;
    void drawEye(double ex) {
      final h = (20.0 * eyeOpen).clamp(3.0, 20.0);
      final center = Offset(ex + lx, headCy - 3);
      // glow soft
      canvas.drawCircle(
        center,
        13,
        Paint()
          ..color = Colors.white.withOpacity(0.18 * faceAlpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      // putih mata
      final er = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 20, height: h),
        const Radius.circular(10),
      );
      canvas.drawRRect(er, Paint()..color = const Color(0xFFF8FAFC).withOpacity(faceAlpha));
      // black hard border mata
      canvas.drawRRect(
        er,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFF0A0A0A).withOpacity(faceAlpha),
      );
      if (eyeOpen > 0.35) {
        // pupil hitam
        canvas.drawCircle(
          Offset(ex + lx + look * 1.2, headCy - 2.5),
          5.2,
          Paint()..color = const Color(0xFF0A0A0A).withOpacity(faceAlpha),
        );
        // highlight putih kecil
        canvas.drawCircle(
          Offset(ex + lx - 2.2, headCy - 5.5),
          2.2,
          Paint()..color = Colors.white.withOpacity(0.95 * faceAlpha),
        );
      }
    }
    drawEye(cx - 22);
    drawEye(cx + 22);

    // === Mulut sederhana horizontal ===
    if (t < 0.55) {
      final mouthW = 20.0 + (passLen > 0 ? 6.0 : 0.0);
      final mouthY = headCy + 18;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, mouthY), width: mouthW, height: 5.0),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF0A0A0A).withOpacity(0.85 * faceAlpha),
      );
    } else {
      // cover mode: garis-garis
      for (var i = 0; i < 3; i++) {
        canvas.drawLine(
          Offset(cx - 24, headCy - 8 + i * 9.0),
          Offset(cx + 24, headCy - 8 + i * 9.0),
          Paint()
            ..color = const Color(0xFF60A5FA).withOpacity(0.45)
            ..strokeWidth = 1.5,
        );
      }
    }

    // Bayangan bawah kepala
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, headCy + headH / 2 + 5), width: 62, height: 9),
      Paint()..color = Colors.black.withOpacity(0.28),
    );
  }

  @override
  bool shouldRepaint(covariant _LoginRobotPainter old) =>
      old.blink != blink ||
      old.cover != cover ||
      old.look != look ||
      old.idle != idle ||
      old.passLen != passLen;
}


/// Grid background animasi — sel menyala pink mengikuti gelombang + sentuhan.
class _HoverGridPainter extends CustomPainter {
  final double t;
  final Offset touch;
  final bool touching;

  _HoverGridPainter({
    required this.t,
    required this.touch,
    required this.touching,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 2.0;
    final cell = (size.width / 12).clamp(22.0, 36.0);
    final cols = (size.width / (cell + gap)).ceil();
    final rows = (size.height / (cell + gap)).ceil();

    final waveX = size.width * (0.5 + 0.42 * math.sin(t * math.pi * 2));
    final waveY = size.height * (0.45 + 0.35 * math.cos(t * math.pi * 2 * 0.7));
    final wave2X = size.width * (0.3 + 0.5 * math.cos(t * math.pi * 2 * 1.1));
    final wave2Y = size.height * (0.6 + 0.3 * math.sin(t * math.pi * 2 * 0.9));

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final x = c * (cell + gap);
        final y = r * (cell + gap);
        final cx = x + cell / 2;
        final cy = y + cell / 2;

        double intensity = 0;

        final d1 = math.sqrt((cx - waveX) * (cx - waveX) + (cy - waveY) * (cy - waveY));
        intensity = math.max(intensity, (1.0 - (d1 / 140.0)).clamp(0.0, 1.0));

        final d2 = math.sqrt((cx - wave2X) * (cx - wave2X) + (cy - wave2Y) * (cy - wave2Y));
        intensity = math.max(intensity, (1.0 - (d2 / 110.0)).clamp(0.0, 1.0) * 0.85);

        if (touching) {
          final dt = math.sqrt(
              (cx - touch.dx) * (cx - touch.dx) + (cy - touch.dy) * (cy - touch.dy));
          intensity = math.max(intensity, (1.0 - (dt / 130.0)).clamp(0.0, 1.0));
        }

        final Color col;
        if (intensity > 0.05) {
          col = Color.lerp(
            const Color(0xFF181818),
            const Color(0xFFFF2D9A),
            intensity,
          )!;
        } else {
          col = const Color(0xFF141418);
        }

        final paint = Paint()..color = col;
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, cell, cell),
          const Radius.circular(3),
        );
        canvas.drawRRect(rect, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HoverGridPainter old) =>
      old.t != t || old.touch != touch || old.touching != touching;
}


class _BlinkingOnlineDot extends StatefulWidget {
  @override
  State<_BlinkingOnlineDot> createState() => _BlinkingOnlineDotState();
}

class _BlinkingOnlineDotState extends State<_BlinkingOnlineDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.25, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
      ),
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: const Color(0xFF4ADE80),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4ADE80).withOpacity(0.7),
              blurRadius: 6,
            ),
          ],
        ),
      ),
    );
  }
}
