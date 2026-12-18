import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'api.dart';

String get baseUrl => Api.api; // dynamic from GitHub/config

class ChangePasswordPage extends StatefulWidget {
  final String username;
  final String sessionKey;

  const ChangePasswordPage({
    super.key,
    required this.username,
    required this.sessionKey,
  });

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage>
    with TickerProviderStateMixin {
  final oldPassCtrl = TextEditingController();
  final newPassCtrl = TextEditingController();
  final confirmPassCtrl = TextEditingController();

  bool isLoading = false;
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  // ========== TEMA: SANGAR GELAP + AKSEN MERAH TUA (WARNA TIDAK DIUBAH) ==========
  Color get _bgDark => AppTheme.instance.bg;          // hitam pekat
  Color get _surfaceColor => AppTheme.instance.surface;    // surface gelap
  Color get _cardColor => AppTheme.instance.card;       // untuk card input
  final Color _accentColor = AppTheme.instance.accent;     // merah gelap (sangar)
  final Color _accentSoft = AppTheme.instance.accent;
  final Color _textPrimary = const Color(0xFFE8E8E8);
  Color get _textSecondary => AppTheme.instance.textSecondary;
  final Color _borderColor = const Color(0xFF2D2D30);
  final Color _glowColor = AppTheme.instance.accent;

  // Strength indicator
  int _passwordStrength = 0;
  String _strengthText = "";
  Color _strengthColor = Colors.grey;

  // Password rule checklist (purely visual detail, tidak mengubah validasi/logic)
  bool _ruleLength = false;
  bool _ruleUpper = false;
  bool _ruleNumber = false;
  bool _ruleSymbol = false;

  // ===== Animations (hanya dekoratif, tidak mengubah fungsi apapun) =====
  late final AnimationController _entranceCtrl;
  late final Animation<double> _entranceFade;
  late final Animation<Offset> _entranceSlide;

  late final AnimationController _glowCtrl; // pulse pada header icon & garis
  late final AnimationController _scanCtrl; // scanline halus bergerak

  bool _pressingSubmit = false;

  @override
  void initState() {
    super.initState();

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _entranceFade = CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOut);
    _entranceSlide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOutCubic));
    _entranceCtrl.forward();

    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _scanCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    oldPassCtrl.dispose();
    newPassCtrl.dispose();
    confirmPassCtrl.dispose();
    _entranceCtrl.dispose();
    _glowCtrl.dispose();
    _scanCtrl.dispose();
    super.dispose();
  }

  void _checkPasswordStrength(String pass) {
    int strength = 0;
    if (pass.length >= 6) strength++;
    if (pass.length >= 10) strength++;
    if (RegExp(r'[A-Z]').hasMatch(pass)) strength++;
    if (RegExp(r'[0-9]').hasMatch(pass)) strength++;
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(pass)) strength++;

    setState(() {
      _passwordStrength = strength;
      _ruleLength = pass.length >= 8;
      _ruleUpper = RegExp(r'[A-Z]').hasMatch(pass);
      _ruleNumber = RegExp(r'[0-9]').hasMatch(pass);
      _ruleSymbol = RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(pass);

      if (strength <= 2) {
        _strengthText = "Weak";
        _strengthColor = const Color(0xFF1E88E5);
      } else if (strength <= 4) {
        _strengthText = "Medium";
        _strengthColor = AppTheme.instance.accent;
      } else {
        _strengthText = "Strong";
        _strengthColor = const Color(0xFF10B981);
      }
    });
  }

  Future<void> _changePassword() async {
    final oldPass = oldPassCtrl.text.trim();
    final newPass = newPassCtrl.text.trim();
    final confirmPass = confirmPassCtrl.text.trim();

    if (oldPass.isEmpty || newPass.isEmpty || confirmPass.isEmpty) {
      _showMessage("Semua field harus diisi.");
      return;
    }

    if (newPass != confirmPass) {
      _showMessage("Password baru tidak cocok dengan konfirmasi.");
      return;
    }

    setState(() => isLoading = true);

    try {
      final res = await http.post(
        Uri.parse("$baseUrl/changepass"),
        body: {
          "username": widget.username,
          "oldPass": oldPass,
          "newPass": newPass,
          "sessionKey": widget.sessionKey,
        },
      );

      final data = jsonDecode(res.body);

      if (data['success'] == true) {
        _showMessage("Password berhasil diubah!", isSuccess: true);
        oldPassCtrl.clear();
        newPassCtrl.clear();
        confirmPassCtrl.clear();
        setState(() {
          _passwordStrength = 0;
          _ruleLength = false;
          _ruleUpper = false;
          _ruleNumber = false;
          _ruleSymbol = false;
        });
      } else {
        _showMessage(data['message'] ?? "Gagal mengubah password");
      }
    } catch (e) {
      _showMessage("Koneksi error: $e");
    }

    if (mounted) setState(() => isLoading = false);
  }

  void _showMessage(String msg, {bool isSuccess = false}) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.92, end: 1.0),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: (isSuccess ? const Color(0xFF10B981) : _accentColor)
                    .withOpacity(0.55),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isSuccess ? const Color(0xFF10B981) : _glowColor)
                      .withOpacity(0.25),
                  blurRadius: 24,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (isSuccess ? const Color(0xFF10B981) : _accentColor)
                            .withOpacity(0.12),
                        border: Border.all(
                          color: (isSuccess ? const Color(0xFF10B981) : _accentColor)
                              .withOpacity(0.5),
                        ),
                      ),
                      child: Icon(
                        isSuccess
                            ? Icons.check_circle_outline
                            : Icons.warning_amber_rounded,
                        color: isSuccess ? const Color(0xFF10B981) : _accentColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isSuccess ? "SUKSES" : "PERINGATAN",
                      style: TextStyle(
                        color: _textPrimary,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Rajdhani',
                        fontSize: 15,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  msg,
                  style: TextStyle(color: _textSecondary, fontSize: 13.5, height: 1.4),
                ),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: (isSuccess ? const Color(0xFF10B981) : _accentColor)
                            .withOpacity(0.7),
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                      ),
                      child: Text(
                        "OK",
                        style: TextStyle(
                          color: isSuccess ? const Color(0xFF10B981) : _accentColor,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 2),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: _accentColor.withOpacity(0.85)),
            const SizedBox(width: 6),
          ],
          Text(
            text,
            style: TextStyle(
              color: _textSecondary,
              fontSize: 11,
              fontFamily: 'Rajdhani',
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_borderColor, _borderColor.withOpacity(0)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool obscure,
    required VoidCallback onToggle,
    String? suffixText,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderColor),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        cursorColor: _accentColor,
        onChanged: (value) {
          if (controller == newPassCtrl) _checkPasswordStrength(value);
        },
        style: TextStyle(
          color: _textPrimary,
          fontSize: 15,
          letterSpacing: 0.4,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: _textSecondary,
            fontSize: 12.5,
            letterSpacing: 1.1,
            fontFamily: 'Rajdhani',
          ),
          floatingLabelBehavior: FloatingLabelBehavior.auto,
          prefixIcon: Container(
            margin: const EdgeInsets.only(left: 4, right: 2),
            child: Icon(icon, color: _accentColor, size: 19),
          ),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (suffixText != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _strengthColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _strengthColor.withOpacity(0.45)),
                    ),
                    child: Text(
                      suffixText,
                      style: TextStyle(
                        color: _strengthColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              IconButton(
                icon: Icon(
                  obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: _textSecondary,
                  size: 19,
                ),
                onPressed: onToggle,
              ),
            ],
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
        ),
      ),
    );
  }

  Widget _ruleChip(String label, bool active) {
    final color = active ? const Color(0xFF10B981) : _textSecondary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      margin: const EdgeInsets.only(right: 8, bottom: 8),
      decoration: BoxDecoration(
        color: active ? color.withOpacity(0.10) : _surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: active ? color.withOpacity(0.5) : _borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.instance.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: _accentColor, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: AnimatedBuilder(
          animation: _glowCtrl,
          builder: (context, _) {
            final glow = 4 + (_glowCtrl.value * 6);
            return Text(
              "CHANGE PASSWORD",
              style: TextStyle(
                color: _textPrimary,
                fontSize: 18,
                fontFamily: 'Rajdhani',
                fontWeight: FontWeight.bold,
                letterSpacing: 1.8,
                shadows: [Shadow(color: _glowColor.withOpacity(0.45), blurRadius: glow)],
              ),
            );
          },
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.4),
          child: AnimatedBuilder(
            animation: _glowCtrl,
            builder: (context, _) => Container(
              height: 1.4,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    _accentColor.withOpacity(0.4 + _glowCtrl.value * 0.4),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          // Layer 1: grid halus digambar manual (tanpa dependensi network)
          Positioned.fill(
            child: CustomPaint(
              painter: _GridPainter(lineColor: _borderColor.withOpacity(0.35)),
            ),
          ),
          // Layer 2: vignette radial agar tepi lebih gelap, nuansa "sangar" tapi tidak mencolok
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.5),
                    radius: 1.3,
                    colors: [
                      _accentSoft.withOpacity(0.05),
                      _bgDark.withOpacity(0.0),
                      _bgDark,
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Layer 3: scanline tipis bergerak perlahan, sangat halus
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _scanCtrl,
                builder: (context, _) => CustomPaint(
                  painter: _ScanlinePainter(
                    progress: _scanCtrl.value,
                    color: _accentColor.withOpacity(0.025),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: _entranceFade,
              child: SlideTransition(
                position: _entranceSlide,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),

                      // Header Icon dengan ring orbit + efek glow berdenyut
                      Center(
                        child: AnimatedBuilder(
                          animation: _glowCtrl,
                          builder: (context, _) {
                            final t = _glowCtrl.value;
                            return SizedBox(
                              width: 140,
                              height: 140,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // outer rotating dashed ring
                                  Transform.rotate(
                                    angle: t * 2 * math.pi,
                                    child: CustomPaint(
                                      size: const Size(140, 140),
                                      painter: _DashedRingPainter(
                                        color: _accentColor.withOpacity(0.35),
                                      ),
                                    ),
                                  ),
                                  // glow core
                                  Container(
                                    width: 108 + (t * 6),
                                    height: 108 + (t * 6),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          _accentColor.withOpacity(0.22),
                                          _accentSoft.withOpacity(0.04),
                                        ],
                                      ),
                                      border: Border.all(
                                        color: _accentColor.withOpacity(0.55 + t * 0.15),
                                        width: 2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _glowColor.withOpacity(0.30 + t * 0.18),
                                          blurRadius: 22 + (t * 10) + (t * 2),
                                        ),
                                      ],
                                    ),
                                    child: Icon(Icons.lock_reset, color: _accentColor, size: 50),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 18),

                      Center(
                        child: Text(
                          "SECURITY UPDATE",
                          style: TextStyle(
                            color: _textPrimary,
                            fontSize: 22,
                            fontFamily: 'Rajdhani',
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          "Perbarui kata sandi Anda dengan aman",
                          style: TextStyle(
                            color: _textSecondary,
                            fontSize: 13,
                            fontFamily: 'Rajdhani',
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Status strip kecil - detail tambahan, murni visual
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _surfaceColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _borderColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF10B981),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF10B981).withOpacity(0.6),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                widget.username,
                                style: TextStyle(
                                  color: _textSecondary,
                                  fontSize: 11.5,
                                  fontFamily: 'Rajdhani',
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 34),

                      _sectionLabel("AUTENTIKASI", icon: Icons.verified_user_outlined),
                      _buildInput(
                        controller: oldPassCtrl,
                        label: "OLD PASSWORD",
                        icon: Icons.lock_outline,
                        obscure: _obscureOld,
                        onToggle: () => setState(() => _obscureOld = !_obscureOld),
                      ),

                      const SizedBox(height: 6),
                      _sectionLabel("PASSWORD BARU", icon: Icons.vpn_key_outlined),
                      _buildInput(
                        controller: newPassCtrl,
                        label: "NEW PASSWORD",
                        icon: Icons.vpn_key,
                        obscure: _obscureNew,
                        onToggle: () => setState(() => _obscureNew = !_obscureNew),
                        suffixText: _passwordStrength > 0 ? _strengthText : null,
                      ),

                      // Indikator kekuatan password (progress bar) + checklist detail
                      if (_passwordStrength > 0) ...[
                        Container(
                          margin: const EdgeInsets.only(top: -8, bottom: 14),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: _passwordStrength / 5),
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOut,
                              builder: (context, value, _) => LinearProgressIndicator(
                                value: value,
                                backgroundColor: _borderColor,
                                valueColor: AlwaysStoppedAnimation<Color>(_strengthColor),
                                minHeight: 5,
                              ),
                            ),
                          ),
                        ),
                        Wrap(
                          children: [
                            _ruleChip("8+ karakter", _ruleLength),
                            _ruleChip("Huruf besar", _ruleUpper),
                            _ruleChip("Angka", _ruleNumber),
                            _ruleChip("Simbol", _ruleSymbol),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],

                      _buildInput(
                        controller: confirmPassCtrl,
                        label: "CONFIRM PASSWORD",
                        icon: Icons.enhanced_encryption,
                        obscure: _obscureConfirm,
                        onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
                      ),

                      const SizedBox(height: 28),

                      // Tombol Update dengan efek gradien merah + tekan mengecil halus
                      GestureDetector(
                        onTapDown: (_) => setState(() => _pressingSubmit = true),
                        onTapCancel: () => setState(() => _pressingSubmit = false),
                        onTapUp: (_) => setState(() => _pressingSubmit = false),
                        child: AnimatedScale(
                          scale: _pressingSubmit ? 0.98 : 1.0,
                          duration: const Duration(milliseconds: 120),
                          child: Container(
                            width: double.infinity,
                            height: 55,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [_accentColor, _accentSoft],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: _glowColor.withOpacity(0.4),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: isLoading ? null : _changePassword,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                disabledBackgroundColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: isLoading
                                  ? SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: _textPrimary,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.update, color: _textPrimary, size: 20),
                                        const SizedBox(width: 10),
                                        Text(
                                          "UPDATE PASSWORD",
                                          style: TextStyle(
                                            color: _textPrimary,
                                            fontWeight: FontWeight.bold,
                                            fontFamily: 'Rajdhani',
                                            letterSpacing: 1.6,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 26),

                      // Footer security note dengan border kiri aksen, detail tambahan
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: _surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _borderColor),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 3,
                              height: 30,
                              decoration: BoxDecoration(
                                color: _accentColor.withOpacity(0.7),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Icon(Icons.shield_moon, color: _accentColor, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "Gunakan password yang kuat dan unik. Hindari menggunakan ulang password dari layanan lain.",
                                style: TextStyle(
                                  color: _textSecondary,
                                  fontSize: 11,
                                  fontFamily: 'Rajdhani',
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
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
}

/// Grid halus sebagai pengganti texture network image, agar tidak ada
/// dependensi jaringan eksternal pada background (lebih rapi & tanpa error).
class _GridPainter extends CustomPainter {
  final Color lineColor;
  const _GridPainter({required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 0.6;
    const step = 28.0;

    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}

/// Scanline tipis yang bergerak vertikal secara perlahan, efek "sangar"
/// tapi tetap soft / tidak mencolok karena opacity sangat rendah.
class _ScanlinePainter extends CustomPainter {
  final double progress;
  final Color color;
  const _ScanlinePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final y = size.height * progress;
    canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), paint);
  }

  @override
  bool shouldRepaint(covariant _ScanlinePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Ring putus-putus dekoratif di sekitar header icon.
class _DashedRingPainter extends CustomPainter {
  final Color color;
  const _DashedRingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;
    const dashCount = 28;
    const gapFraction = 0.45;

    for (int i = 0; i < dashCount; i++) {
      final startAngle = (2 * math.pi / dashCount) * i;
      final sweep = (2 * math.pi / dashCount) * (1 - gapFraction);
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
  bool shouldRepaint(covariant _DashedRingPainter oldDelegate) =>
      oldDelegate.color != color;
}
