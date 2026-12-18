
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'comic_style.dart';
import 'whatsapp_icon.dart';
import 'wallpaper_manager.dart';
import 'dart:io';
import 'theme_manager.dart';
import 'app_background.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'dart:ui';
import 'api.dart';
import 'music_manager.dart';
import 'bug_sender.dart';

final baseUrl = Api.api;

class AttackPage extends StatefulWidget {
  final String username;
  final String password;
  final String sessionKey;
  final List<Map<String, dynamic>> listBug;
  final List<Map<String, dynamic>> listBugGb;
  final String role;
  final String expiredDate;
  
  final VoidCallback? onBack;
  final bool startAsGroup;

  const AttackPage({
    super.key,
    required this.username,
    required this.password,
    required this.sessionKey,
    required this.listBug,
    this.listBugGb = const [],
    required this.role,
    required this.expiredDate,
    this.onBack,
    this.startAsGroup = false,
  });

  @override
  State<AttackPage> createState() => _AttackPageState();
}

class _AttackPageState extends State<AttackPage> with TickerProviderStateMixin, WidgetsBindingObserver {
  final targetController = TextEditingController();
  final groupTargetController = TextEditingController();
  late String _targetMode;
  final ScrollController _bugScrollController = ScrollController();
  

  
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _glowController;
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late AnimationController _floatController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _glowAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rotateAnimation;
  late Animation<double> _floatAnimation;

  
  final GlobalKey _bannerVideoKey = GlobalKey();

  String selectedBugId = "";
  bool _isSending = false;
  bool _isSuccess = false;

  
  String _senderType = "private";
  int _globalSenderCount = 0;
  bool _isLoadingSenders = false;
  int _globalLimit = 0;       
  int _globalUsed = 0;
  int _globalRemaining = 0;
  bool _hasPrivateSender = false; 
  int _totalBugSent = 0; 
  String _phoneFlag = '🌐'; 

  
  
  bool get _comic => AppTheme.instance.isComic3d;
  Color get _primaryColor => AppTheme.instance.accent;
  Color get _secondaryColor => AppTheme.instance.accent;
  Color get _accentColor => AppTheme.instance.accent.withOpacity(0.7);
  Color get _successColor => AppTheme.instance.accent;
  Color get _warningColor => AppTheme.instance.accent;
  Color get _darkBg => AppTheme.instance.bg;
  Color get _darkerBg => AppTheme.instance.surface;
  Color get _surfaceColor => AppTheme.instance.surface;
  Color get _cardColor => AppTheme.instance.accent.withOpacity(0.08);
  Color get _glowColor1 => AppTheme.instance.accent;
  Color get _glowColor2 => AppTheme.instance.accentSoft;
  Color get _glowColor3 => AppTheme.instance.accent.withOpacity(0.65);
  Color get _goldColor => AppTheme.instance.accent;
  Color get _roseColor => AppTheme.instance.accentSoft;

  
  
  bool get canUseGlobalSender {
    if (_globalLimit < 0) return true; 
    
    return true;
  }

  bool get _roleUnlimited {
    // Unlimited global: moderator, kingz, pemula/developer/creator/founder/vip
    // Owner = 50/50 (bukan unlimited)
    final r = widget.role.toLowerCase().trim();
    return r == 'moderator' ||
        r == 'kingz' ||
        r == 'creator' ||
        r == 'developer' ||
        r == 'founder' ||
        r == 'vip' ||
        r == 'pemula';
  }
  bool get isGlobalUnlimited => _globalLimit < 0 || _roleUnlimited;
  bool get isGlobalLimitReached => !isGlobalUnlimited && _globalRemaining <= 0;

  String get globalLimitLabel {
    if (isGlobalUnlimited) return 'Unlimited';
    return '$_globalRemaining/$_globalLimit';
  }

  bool get isGlobalOnline => _globalSenderCount > 0;

  Color _getRoleBadgeColor(String role) {
    switch (role.toLowerCase()) {
      case 'developer': return AppTheme.instance.accent;
      case 'founder': return AppTheme.instance.accent;
      case 'vip': return AppTheme.instance.accent;
      case 'owner': return AppTheme.instance.accent;
      case 'reseller': return AppTheme.instance.accent;
      case 'high admin': return AppTheme.instance.accent;
      case 'moderator': return AppTheme.instance.accent;
      default: return AppTheme.instance.accent;
    }
  }

  @override
  void initState() {
    super.initState();
    _targetMode = widget.startAsGroup ? 'group' : 'nomor';
    WidgetsBinding.instance.addObserver(this);
    _initializeAnimations();
    WallpaperManager.instance.load().then((_) { if (mounted) setState(() {}); });
    WallpaperManager.instance.addListener(() { if (mounted) setState(() {}); });
    _setDefaultBug();
    _startAnimations();
    
    
    

    _fetchGlobalSenderCount();
    _startSenderRefreshLoop();
    _loadTotalBugSent();
  }

  Future<void> _fetchGlobalSenderCount() async {
    if (!mounted) return;
    setState(() => _isLoadingSenders = true);
    try {
      final res = await http.get(Uri.parse("$baseUrl/globalSenders?key=${widget.sessionKey}"));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true) {
          final globalList = data['connections'] as List?;
          setState(() {
            _globalSenderCount = (data['count'] is int)
                ? data['count'] as int
                : (globalList?.length ?? 0);
            _globalLimit = (data['limit'] is int) ? data['limit'] as int : 0;
            _globalUsed = (data['used'] is int) ? data['used'] as int : 0;
            _globalRemaining = (data['remaining'] is int)
                ? data['remaining'] as int
                : (_globalLimit < 0 ? -1 : 0);
            if (data['unlimited'] == true) {
              _globalLimit = -1;
              _globalRemaining = -1;
            }
            
            // Override unlimited hanya untuk role yang memang unlimited
            if (_roleUnlimited) {
              _globalLimit = -1;
              _globalRemaining = -1;
            }
          });
        } else {
          setState(() {
            _globalSenderCount = 0;
          });
        }
      } else {
        setState(() => _globalSenderCount = 0);
      }
    } catch (e) {
      debugPrint("Error fetching global sender count: $e");
      setState(() => _globalSenderCount = 0);
    } finally {
      if (mounted) {
        setState(() => _isLoadingSenders = false);
      }
    }
    
    await _fetchPrivateSenderStatus();
  }

  Future<void> _fetchPrivateSenderStatus() async {
    try {
      final res = await http.get(Uri.parse("$baseUrl/mySender?key=${widget.sessionKey}"));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = data['connections'];
        final has = data['valid'] == true && list is List && list.isNotEmpty;
        if (mounted) setState(() => _hasPrivateSender = has);
      }
    } catch (e) {
      debugPrint("Error fetching private sender: $e");
    }
  }

  Future<void> _refreshSenderStatus() async {
    if (!mounted) return;
    setState(() => _isLoadingSenders = true);
    try {
      await Future.delayed(const Duration(milliseconds: 500));
      await _fetchGlobalSenderCount();
    } catch (e) {
      debugPrint("Error refreshing sender status: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoadingSenders = false);
      }
    }
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );
    

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    );
    

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOutCubic),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic));

    _glowAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOutSine),
    );

    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );

    _rotateAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _rotateController, curve: Curves.linear),
    );

    _floatAnimation = Tween<double>(begin: -5.0, end: 5.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOutSine),
    );
  }

  void _startAnimations() {
    _fadeController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      _slideController.forward();
    });
  }

  void _setDefaultBug() {
    final list = _visibleBugs;
    if (list.isNotEmpty) {
      selectedBugId = list[0]['bug_id']?.toString() ?? '';
    }
  }

  String? formatPhoneNumber(String input) {
    final cleaned = input.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.startsWith('0') || cleaned.length < 8) return null;
    return cleaned;
  }

  String? _normalizeGroupTarget(String input) {
    final s = input.trim();
    if (s.isEmpty) return null;
    if (s.contains('chat.whatsapp.com/')) {
      return s.startsWith('http') ? s : 'https://$s';
    }
    final code = s.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    if (code.length >= 10) {
      return 'https://chat.whatsapp.com/$code';
    }
    return null;
  }

  void _onPhoneChanged(String value) {
    final digits = value.replaceAll(RegExp(r'[^\d]'), '');
    final flag = _flagFromPhone(digits);
    if (flag != _phoneFlag && mounted) setState(() => _phoneFlag = flag);
  }

  
  String _flagFromPhone(String digits) {
    if (digits.isEmpty) return '🌐';
    
    const Map<String, String> codes = {
      '1': '🇺🇸', 
      '7': '🇷🇺',
      '20': '🇪🇬',
      '27': '🇿🇦',
      '30': '🇬🇷',
      '31': '🇳🇱',
      '32': '🇧🇪',
      '33': '🇫🇷',
      '34': '🇪🇸',
      '36': '🇭🇺',
      '39': '🇮🇹',
      '40': '🇷🇴',
      '41': '🇨🇭',
      '43': '🇦🇹',
      '44': '🇬🇧',
      '45': '🇩🇰',
      '46': '🇸🇪',
      '47': '🇳🇴',
      '48': '🇵🇱',
      '49': '🇩🇪',
      '51': '🇵🇪',
      '52': '🇲🇽',
      '53': '🇨🇺',
      '54': '🇦🇷',
      '55': '🇧🇷',
      '56': '🇨🇱',
      '57': '🇨🇴',
      '58': '🇻🇪',
      '60': '🇲🇾',
      '61': '🇦🇺',
      '62': '🇮🇩',
      '63': '🇵🇭',
      '64': '🇳🇿',
      '65': '🇸🇬',
      '66': '🇹🇭',
      '81': '🇯🇵',
      '82': '🇰🇷',
      '84': '🇻🇳',
      '86': '🇨🇳',
      '90': '🇹🇷',
      '91': '🇮🇳',
      '92': '🇵🇰',
      '93': '🇦🇫',
      '94': '🇱🇰',
      '95': '🇲🇲',
      '98': '🇮🇷',
      '212': '🇲🇦',
      '213': '🇩🇿',
      '216': '🇹🇳',
      '218': '🇱🇾',
      '220': '🇬🇲',
      '221': '🇸🇳',
      '234': '🇳🇬',
      '254': '🇰🇪',
      '255': '🇹🇿',
      '256': '🇺🇬',
      '260': '🇿🇲',
      '263': '🇿🇼',
      '351': '🇵🇹',
      '352': '🇱🇺',
      '353': '🇮🇪',
      '358': '🇫🇮',
      '380': '🇺🇦',
      '420': '🇨🇿',
      '421': '🇸🇰',
      '852': '🇭🇰',
      '853': '🇲🇴',
      '855': '🇰🇭',
      '856': '🇱🇦',
      '880': '🇧🇩',
      '886': '🇹🇼',
      '960': '🇲🇻',
      '961': '🇱🇧',
      '962': '🇯🇴',
      '963': '🇸🇾',
      '964': '🇮🇶',
      '965': '🇰🇼',
      '966': '🇸🇦',
      '971': '🇦🇪',
      '972': '🇮🇱',
      '973': '🇧🇭',
      '974': '🇶🇦',
      '975': '🇧🇹',
      '976': '🇲🇳',
      '977': '🇳🇵',
      '992': '🇹🇯',
      '993': '🇹🇲',
      '994': '🇦🇿',
      '995': '🇬🇪',
      '996': '🇰🇬',
      '998': '🇺🇿',
    };
    
    for (final len in [3, 2, 1]) {
      if (digits.length >= len) {
        final p = digits.substring(0, len);
        if (codes.containsKey(p)) return codes[p]!;
      }
    }
    return '🌐';
  }

  Future<void> _loadTotalBugSent() async {
    try {
      final p = await SharedPreferences.getInstance();
      final key = 'bug_sent_${widget.username}';
      final n = p.getInt(key) ?? 0;
      if (mounted) setState(() => _totalBugSent = n);
    } catch (_) {}
  }

  Future<void> _incrementTotalBugSent() async {
    try {
      final p = await SharedPreferences.getInstance();
      final key = 'bug_sent_${widget.username}';
      final n = (p.getInt(key) ?? 0) + 1;
      await p.setInt(key, n);
      if (mounted) setState(() => _totalBugSent = n);
    } catch (_) {
      if (mounted) setState(() => _totalBugSent++);
    }
  }

  Future<void> _sendBug() async {
    if (_isSending) return;

    final rawInput = (_targetMode == 'group' ? groupTargetController : targetController).text.trim();
    final key = widget.sessionKey;
    String? target;

    if (_targetMode == 'group') {
      target = _normalizeGroupTarget(rawInput);
      if (target == null || key.isEmpty) {
        _showAlert("Invalid Group", "Masukkan link undangan group WhatsApp.\nContoh: https://chat.whatsapp.com/xxxxx");
        return;
      }
    } else {
      target = formatPhoneNumber(rawInput);
      if (target == null || key.isEmpty) {
        _showAlert("Invalid Number", "Use international format (e.g., 628123456789, not 08xxx).");
        return;
      }
    }

    
    if (_senderType == 'private' && !_hasPrivateSender) {
      _showAlert(
        "Sender Private Kosong",
        "Kamu belum pasang sender private.\nPasang sender terlebih dahulu.",
      );
      return;
    }

    
    if (_senderType == 'global' && _globalSenderCount <= 0) {
      _showAlert(
        "Sender Global Offline",
        "Tidak ada sender global aktif saat ini.\nsilahkan pakai sender privat terlebih dahulu.",
      );
      return;
    }

    setState(() {
      _isSending = true;
    });

    try {
      final caseParam = _targetMode == 'group' ? 'bug_gb' : 'bug_no';
      final res = await http.get(Uri.parse("$baseUrl/sendBug?key=$key&target=$target&bug=$selectedBugId&senderType=$_senderType&case=$caseParam"));
      final data = jsonDecode(res.body);

      if (data["cooldown"] == true) {
        _showAlert("Cooldown", "Please wait a moment before sending again.");
      } else if (data["globalLimit"] == true) {
        _showAlert(
          "Limit Sender Global",
          data["message"]?.toString() ??
              "Limit sender global tercapai. Coba lagi besok.",
        );
        _fetchGlobalSenderCount();
      } else if (data["senderOn"] == false) {
        _showAlert("Gagal", data["message"]?.toString() ?? "Sender globalnya kosong nih.");
      } else if (data["valid"] == false) {
        _showAlert("Failed", data["message"] ?? "Invalid session key or access denied.");
      } else if (data["sended"] == false) {
        _showAlert("Failed", data["message"]?.toString() ?? "Failed to send bug. Server may be under maintenance.");
      } else {
        setState(() {
          _isSuccess = true;
        });
        if (data["globalRemaining"] != null) {
          setState(() {
            _globalRemaining = (data["globalRemaining"] is int)
                ? data["globalRemaining"] as int
                : _globalRemaining;
            if (data["globalUsed"] is int) _globalUsed = data["globalUsed"] as int;
            if (data["globalLimit"] is int) _globalLimit = data["globalLimit"] as int;
          });
        }
        _fetchGlobalSenderCount();
        await _incrementTotalBugSent();
        // Langsung sukses — tanpa countdown 3-2-1; cooldown tetap dari server
        if (!mounted) return;
        final shortLabel = _shortTargetLabel(target);
        _showSuccessPopup(shortLabel);
      }
    } catch (_) {
      _showAlert("Connection Error", "Failed to connect to the server. Please try again.");
    } finally {
      setState(() {
        _isSending = false;
      });
    }
  }

  String _shortTargetLabel(String target) {
    final t = target.trim();
    if (t.contains('chat.whatsapp.com')) return 'Group target ✓';
    if (RegExp(r'^\d{8,}$').hasMatch(t.replaceAll(RegExp(r'\D'), ''))) {
      final d = t.replaceAll(RegExp(r'\D'), '');
      if (d.length > 6) return '${d.substring(0, 4)}•••${d.substring(d.length - 3)}';
      return 'Nomor target ✓';
    }
    if (t.length > 18) return '${t.substring(0, 14)}…';
    return t.isEmpty ? 'Target ✓' : t;
  }

  void _showSuccessPopup(String target) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _SuccessDialog(
        target: target,
        senderType: _senderType,
        onDismiss: () {
          Navigator.of(context).pop();
          setState(() {
            _isSuccess = false;
          });
        },
      ),
    );
  }

  void _showAlert(String title, String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _surfaceColor.withOpacity(0.98),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: _glowColor1.withOpacity(0.4), width: 1),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _glowColor1.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _glowColor1.withOpacity(0.3), width: 1),
              ),
              child: Icon(title.contains("Error") ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
                  color: _glowColor1, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: _onCard,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Rajdhani',
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          msg,
          style: TextStyle(
                color: AppTheme.instance.textPrimary,
            fontSize: 13,
            height: 1.6,
            fontFamily: 'Rajdhani',
            fontWeight: FontWeight.w500,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.04),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFF4ADE80), width: 1.5),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              "TUTUP",
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'Rajdhani',
                fontWeight: FontWeight.w900,
                fontSize: 14,
                letterSpacing: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  

  Widget _buildAnimatedBackground() {
    
    if (WallpaperManager.instance.hasCustom(WallpaperTarget.home)) {
      return const SizedBox.shrink();
    }
    if (_isLight) {
      return Container(color: AppTheme.instance.bg);
    }
    return const AppBackground(child: SizedBox.expand());
  }

  bool get _isLight => AppTheme.instance.isLight;
  Color get _cardBg => _isLight ? const Color(0xFFF0F4F8) : Colors.white.withOpacity(0.035);
  Color get _cardBorder => _isLight
      ? Colors.black.withOpacity(0.12)
      : _cobalt.withOpacity(0.22); 
  Color get _onCard => _isLight ? const Color(0xFF0A0A0A) : Colors.white;
  Color get _onCardMuted => _isLight ? const Color(0xFF3F3F46) : Colors.white.withOpacity(0.70);
  Color get _inputBg => _isLight ? const Color(0xFFF0F4F8) : Colors.white.withOpacity(0.05);
  Color get _inputBorder => _isLight ? Colors.black.withOpacity(0.18) : Colors.white.withOpacity(0.18);

  Widget _buildGlassCard({
    required Widget child,
    EdgeInsetsGeometry? padding,
    bool showBorder = true,
  }) {
    final BoxDecoration deco;
    if (_comic) {
      // Comic 3D saja: neo solid black offset 4px
      deco = BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF0A0A0A), width: showBorder ? 2.5 : 2.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF0A0A0A),
            blurRadius: 0,
            offset: Offset(4, 4),
          ),
        ],
      );
    } else if (_isLight) {
      // Original light: tanpa neo
      deco = BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: showBorder
            ? Border.all(color: const Color(0xFFD0D5DD), width: 1.2)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      );
    } else if (showBorder) {
      deco = NeonGlass.glassCard(neon: _cobalt, radius: 16);
    } else {
      // tanpa garis biru luar — tetap glass gelap
      deco = BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF0A0A1A).withOpacity(0.72),
            const Color(0xFF0A0A1A).withOpacity(0.82),
          ],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x88000000), blurRadius: 0, offset: Offset(3, 3)),
        ],
      );
    }
    // Jangan ClipRRect keras — bayangan hitam solid offset 4px harus kelihatan
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(14),
      decoration: deco,
      child: child,
    );
  }


  /// Cyber HUD frame luar (cyan/pink) + isi semi-transparan seperti kotak mod dashboard
  Widget _wrapCyberHud({
    required Color color,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(12),
    double margin = 2.5,
  }) {
    if (_comic) {
      return Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
          boxShadow: const [
            BoxShadow(color: Color(0xFF0A0A0A), offset: Offset(4, 4), blurRadius: 0),
          ],
        ),
        child: child,
      );
    }
    if (_isLight) {
      return Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.88),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.55), width: 1.6),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.18), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: child,
      );
    }
    // Dark / Original: Cyber HUD ketat — isi di-clip, tidak ada celah di sudut
    return CustomPaint(
      painter: CyberHudFramePainter(color: color, style: 2),
      child: ClipPath(
        clipper: const CyberHudClipper(style: 2),
        child: Container(
          width: double.infinity,
          margin: EdgeInsets.all(margin.clamp(0.0, 2.0)),
          padding: padding,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF0A0A1A).withOpacity(0.55),
                const Color(0xFF0A1220).withOpacity(0.62),
                const Color(0xFF050810).withOpacity(0.70),
              ],
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  // Palette DSGN.HOUSE — Original theme
  static const Color _cobalt = Color(0xFF3D5AFE);      // Electric Cobalt
  static const Color _magenta = Color(0xFFFF2FA3);     // Synth Magenta
  static const Color _amber = Color(0xFFFF8A1E);       // Toxic Amber
  static const Color _pearl = Color(0xFFF5F7FF);       // Holographic Pearl

  /// Cyber HUD kecil untuk item menu bug
  Widget _wrapCyberHudItem({
    required bool selected,
    required Widget child,
    required VoidCallback onTap,
  }) {
    if (_comic || _isLight) {
      return GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          width: 178,
          margin: EdgeInsets.only(right: 18, top: selected ? 0 : 8, bottom: selected ? 8 : 0),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: selected
                ? (_comic ? const Color(0xFFE8F6F9) : const Color(0xFFE8F6F9))
                : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF0A0A0A), width: selected ? 2.5 : 2.0),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0A0A0A),
                offset: Offset(selected ? 4 : 3, selected ? 4 : 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: child,
        ),
      );
    }
    // Original dark: Cobalt frame, float naik saat selected, glow TIDAK keluar kotak
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        width: 178,
        margin: EdgeInsets.only(
          right: 18,
          top: selected ? 0 : 10,
          bottom: selected ? 10 : 0,
        ),
        child: ClipPath(
          clipper: const CyberHudClipper(style: 1),
          child: CustomPaint(
            painter: CyberHudFramePainter(
              color: selected ? _cobalt : _cobalt.withOpacity(0.45),
              style: 1,
            ),
            child: Container(
              margin: const EdgeInsets.all(2.5),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: selected
                      ? [
                          const Color(0xFF0A1028).withOpacity(0.88),
                          const Color(0xFF121A38).withOpacity(0.92),
                        ]
                      : [
                          const Color(0xFF06080C).withOpacity(0.70),
                          const Color(0xFF0A1018).withOpacity(0.75),
                        ],
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final onAccent = AppTheme.instance.iconOnAccent;
    const cyan = _cobalt;
    const pink = _magenta;

    Widget hudBox({required Color color, required Widget child, double? w, double? h}) {
      if (_comic) {
        return Container(
          width: w,
          height: h ?? 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF0A0A0A), width: 2),
            boxShadow: const [BoxShadow(color: Color(0xFF000000), offset: Offset(3, 3), blurRadius: 0)],
          ),
          child: child,
        );
      }
      return SizedBox(
        width: w,
        height: h ?? 36,
        child: CustomPaint(
          painter: CyberHudFramePainter(color: color, style: 1),
          child: ClipPath(
            clipper: const CyberHudClipper(style: 1),
            child: Container(
              margin: const EdgeInsets.all(1.5),
              color: const Color(0xFF0A0A1A),
              alignment: Alignment.center,
              child: child,
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        GestureDetector(
          onTap: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
          child: hudBox(
            color: cyan,
            w: 36,
            child: Icon(
              widget.onBack != null || Navigator.canPop(context)
                  ? Icons.arrow_back_ios_new_rounded
                  : Icons.bolt_rounded,
              color: _comic ? const Color(0xFF0A0A0A) : cyan,
              size: 16,
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Strip DAZXNELTRAZ V3 BUG — teks TENGAH, font jelas
        Expanded(
          child: Center(
            child: hudBox(
              color: cyan,
              h: 36,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'DAZXNELTRAZ V3 BUG',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _comic ? const Color(0xFF00B8D4) : _cobalt,
                      fontSize: _comic ? 15 : 14,
                      fontFamily: 'Rajdhani',
                      fontWeight: FontWeight.w900,
                      letterSpacing: _comic ? 1.8 : 1.4,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        hudBox(
          color: cyan,
          w: _comic ? 48 : null,
          h: 36,
          child: Center(
            child: Text(
              'v4.0',
              style: TextStyle(
                color: _comic ? const Color(0xFF0A0A0A) : cyan,
                fontSize: _comic ? 12 : 13,
                fontFamily: 'Rajdhani',
                fontWeight: FontWeight.w800,
                height: 1.0,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(IconData icon, String title, {Widget? trailing, Color? dotColor}) {
    final isBugIcon = icon == Icons.bug_report_rounded;
    final isPhoneIcon = icon == Icons.phone_android_rounded;
    final isSenderIcon = icon == Icons.wifi_tethering_rounded;
    // Comic: icon neo warna (bukan full hitam) + bayangan solid offset 4px
    final Color iconBg = _comic
        ? (isBugIcon
            ? const Color(0xFFFACC15)
            : (isPhoneIcon
                ? const Color(0xFF38BDF8)
                : (isSenderIcon
                    ? const Color(0xFF0D8B9E)
                    : AppTheme.instance.accent)))
        : (isBugIcon
            ? const Color(0xFFE53935)
            : (_isLight ? const Color(0xFF121820) : Colors.white.withOpacity(0.08)));
    final Color iconFg = _comic
        ? const Color(0xFF0A0A0A)
        : (isBugIcon ? Colors.white : (_isLight ? const Color(0xFF0A0A0A) : _glowColor1));
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFF0A0A0A),
              width: _comic ? 2.5 : (_isLight ? 2.2 : 1.2),
            ),
            boxShadow: _comic
                ? const [
                    BoxShadow(
                      color: Color(0xFF000000),
                      offset: Offset(4, 4),
                      blurRadius: 0,
                    ),
                  ]
                : (_isLight
                    ? const [
                        BoxShadow(
                          color: Color(0xFF0A0A0A),
                          offset: Offset(2, 2),
                          blurRadius: 0,
                        ),
                      ]
                    : null),
          ),
          child: Icon(icon, color: iconFg, size: 18),
        ),
        const SizedBox(width: 10),
        if (dotColor != null) ...[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: _isLight ? const Color(0xFF0A0A0A) : dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
        ],
        Text(
          title,
          style: TextStyle(
            color: _onCard,
            fontSize: 16,
            fontFamily: 'Rajdhani',
            fontWeight: FontWeight.w800,
            letterSpacing: 2.0,
          ),
        ),
        const Spacer(),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildDivider() {
    return Container(width: 1, height: 34, color: _isLight ? Colors.black12 : Colors.white.withOpacity(0.045));
  }

  Widget _buildStatItem(IconData icon, String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withOpacity(0.22),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.55), width: 1.2),
              boxShadow: [
                BoxShadow(color: color.withOpacity(0.55), blurRadius: 14, offset: Offset.zero),
                BoxShadow(color: color.withOpacity(0.25), blurRadius: 22, offset: Offset.zero),
              ],
            ),
            child: Icon(icon, color: color, size: 15),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _onCard.withOpacity(0.85),
              fontSize: 11,
              fontFamily: 'Rajdhani',
              fontWeight: FontWeight.w500,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(
              color: _onCardMuted,
              fontSize: 10,
              fontFamily: 'Rajdhani',
              fontWeight: FontWeight.w500,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetInputCard() {
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(Icons.phone_android_rounded, 'Nomor target'),
          const SizedBox(height: 10),
          Container(
            height: 68,
            decoration: BoxDecoration(
              color: _inputBg,
              borderRadius: BorderRadius.circular(10),
              // tanpa garis dalam
            ),
            child: TextField(
              controller: targetController,
              keyboardType: TextInputType.phone,
              cursorColor: _glowColor1,
              style: TextStyle(
                color: _onCard,
                fontFamily: 'Rajdhani',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: _inputBg,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 10, right: 4),
                  child: Center(
                    child: _phoneFlag == '🌐'
                        ? Icon(Icons.public_rounded, color: _glowColor1.withOpacity(0.9), size: 22)
                        : Text(_phoneFlag, style: const TextStyle(fontSize: 22, height: 1.1)),
                  ),
                ),
                hintText: '628xxxxxxx',
                hintStyle: TextStyle(
                  color: _onCardMuted,
                  fontFamily: 'Rajdhani',
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> get _visibleBugs {
    // Langsung dari API (listBug / listBugGb dari server) — tanpa dummy
    final all = _targetMode == 'group'
        ? (widget.listBugGb.isNotEmpty ? widget.listBugGb : widget.listBug)
        : widget.listBug;
    // Mode global: unlock 5 bug private + SEMUA bug GB (4)
    if (_senderType != 'global') {
      return List<Map<String, dynamic>>.from(all);
    }
    if (_targetMode == 'group') {
      // GB: unlock semua (4)
      return List<Map<String, dynamic>>.from(all);
    }
    // Private: 5 teratas
    if (all.length <= 5) return List<Map<String, dynamic>>.from(all);
    return all.take(5).toList();
  }

  int get _selectedBugIndex {
    final list = _visibleBugs;
    final index = list.indexWhere((bug) => bug['bug_id'] == selectedBugId);
    return index < 0 ? 0 : index;
  }

  void _ensureBugAllowedForSender() {
    final list = _visibleBugs;
    if (list.isEmpty) return;
    final ok = list.any((b) => b['bug_id'] == selectedBugId);
    if (!ok) {
      selectedBugId = list.first['bug_id']?.toString() ?? selectedBugId;
    }
  }

  void _selectBugAt(int index) {
    final list = _visibleBugs;
    if (index < 0 || index >= list.length) return;
    final bug = list[index];
    setState(() {
      selectedBugId = bug['bug_id'];
    });
    
    if (_bugScrollController.hasClients) {
      const itemW = 170.0 + 12.0;
      final target = (index * itemW).clamp(
        0.0,
        _bugScrollController.position.maxScrollExtent,
      );
      _bugScrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Widget _buildBugDots() {
    final total = _visibleBugs.length;
    if (total <= 1) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (i) {
        final active = i == _selectedBugIndex;
        return GestureDetector(
          onTap: () => _selectBugAt(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            width: active ? 36 : 10,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: active ? (_comic ? _glowColor1 : _amber) : Colors.white.withOpacity(0.24),
              borderRadius: BorderRadius.circular(999),
              boxShadow: active
                  ? [BoxShadow(color: (_comic ? _glowColor1 : _amber).withOpacity(0.45), blurRadius: 8)]
                  : null,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildTargetAndBugCard() {
    final accent = _cobalt;
    final cardBg = _isLight ? Colors.white : const Color(0xFF121820);
    final softBorder = _isLight
        ? const Color(0xFF0A0A0A)
        : accent.withOpacity(0.28);

    Widget senderChip(String label, bool online) {
      final color = online ? const Color(0xFF25D366) : const Color(0xFFEF4444);
      final offlineColor = _comic ? const Color(0xFFB91C1C) : color;
      final chip = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          WhatsAppIcon(size: 11, color: online ? const Color(0xFF25D366) : offlineColor),
          const SizedBox(width: 4),
          Text(
            '$label: ${online ? "On" : "Off"}',
            style: TextStyle(
              color: online ? const Color(0xFF25D366) : offlineColor,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              fontFamily: 'Rajdhani',
            ),
          ),
        ],
      );
      if (_comic) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: online ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF0A0A0A), width: 1.5),
          ),
          child: chip,
        );
      }
      // Cyber HUD — garis frame lengkap
      return CustomPaint(
        painter: CyberHudFramePainter(color: color, style: 1),
        child: Container(
          margin: const EdgeInsets.all(1.8),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          color: color.withOpacity(0.12),
          child: chip,
        ),
      );
    }

    // Synth Magenta outer frame — palette DSGN.HOUSE
    return _wrapCyberHud(
      color: _magenta,
      margin: 1.5,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          
          Row(
            children: [
              // Icon HP — efek biru Cobalt sama seperti logo Pilih bug
              // Logo Nomor target — TANPA efek biru/glow
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _comic
                      ? const Color(0xFF38BDF8)
                      : Colors.white.withOpacity(0.08),
                  shape: BoxShape.circle,
                  border: _comic
                      ? Border.all(color: const Color(0xFF0A0A0A), width: 2.2)
                      : Border.all(color: Colors.white.withOpacity(0.18), width: 1.0),
                  boxShadow: _comic
                      ? const [BoxShadow(color: Color(0xFF000000), offset: Offset(4, 4), blurRadius: 0)]
                      : null,
                ),
                alignment: Alignment.center,
                child: Icon(
                  _targetMode == 'group' ? Icons.groups_rounded : Icons.phone_android_rounded,
                  color: _comic ? const Color(0xFF0A0A0A) : Colors.white.withOpacity(0.85),
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              if (_comic)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0A0A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _targetMode == 'group' ? 'GROUP TARGET' : 'NOMOR TARGET',
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Rajdhani',
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      letterSpacing: 1.2,
                    ),
                  ),
                )
              else
                Text(
                  _targetMode == 'group' ? 'Group target' : 'Nomor target',
                  style: TextStyle(
                    color: _onCard,
                    fontFamily: 'Rajdhani',
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    letterSpacing: 0.6,
                  ),
                ),
              const Spacer(),
              // Global On/Off di samping nomor target
              senderChip('Global', _globalSenderCount > 0),
            ],
          ),
          const SizedBox(height: 12),

          
          Container(
            height: 52,
            decoration: BoxDecoration(
              color: _comic
                  ? const Color(0xFFF5F8FB)
                  : (_isLight ? Colors.white : Colors.black.withOpacity(0.35)),
              borderRadius: BorderRadius.circular(14),
              border: _comic
                  ? Border.all(color: const Color(0xFF0A0A0A), width: 2)
                  : null,
              boxShadow: _comic
                  ? const [
                      BoxShadow(
                        color: Color(0xFF0A0A0A),
                        blurRadius: 0,
                        offset: Offset(3, 3),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _targetMode == 'group'
                        ? groupTargetController
                        : targetController,
                    keyboardType: _targetMode == 'group'
                        ? TextInputType.url
                        : TextInputType.phone,
                    cursorColor: accent,
                    style: TextStyle(
                      color: _onCard,
                      fontFamily: 'Rajdhani',
                      fontSize: _targetMode == 'group' ? 14 : 16,
                      fontWeight: FontWeight.w600,
                    ),
                    onChanged: _targetMode == 'group' ? null : _onPhoneChanged,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.transparent,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 12, right: 4),
                        child: Center(
                          widthFactor: 1,
                          child: _targetMode == 'group'
                              ? Icon(Icons.link_rounded,
                                  color: accent.withOpacity(0.9), size: 20)
                              : (_phoneFlag == '🌐'
                                  ? Icon(Icons.public_rounded,
                                      color: accent.withOpacity(0.9), size: 20)
                                  : Text(_phoneFlag,
                                      style: const TextStyle(
                                          fontSize: 20, height: 1.1))),
                        ),
                      ),
                      prefixIconConstraints:
                          const BoxConstraints(minWidth: 44, minHeight: 40),
                      hintText: _targetMode == 'group'
                          ? 'https://chat.whatsapp.com/xxxxx'
                          : '62xxxxxxxxxxx',
                      hintStyle: TextStyle(
                        color: _onCardMuted,
                        fontFamily: 'Rajdhani',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 14),
                    ),
                  ),
                ),
                
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () async {
                      final data = await Clipboard.getData('text/plain');
                      final t = (data?.text ?? '').trim();
                      if (t.isEmpty) return;
                      setState(() {
                        if (_targetMode == 'group') {
                          groupTargetController.text = t;
                        } else {
                          targetController.text = t;
                          _onPhoneChanged(t);
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: _comic
                            ? const Color(0xFF0A0A0A)
                            : const Color(0xFF2A3344),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _comic
                              ? const Color(0xFF0A0A0A)
                              : Colors.white24,
                          width: _comic ? 2 : 1,
                        ),
                        boxShadow: _comic
                            ? const [
                                BoxShadow(
                                  color: Color(0xFF0A0A0A),
                                  blurRadius: 0,
                                  offset: Offset(2, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.content_paste_rounded,
                              size: 14,
                              color: _comic ? Colors.white : Colors.white70),
                          const SizedBox(width: 5),
                          Text(
                            'Tempel',
                            style: TextStyle(
                              color: _comic ? Colors.white : Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'Rajdhani',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          
          Row(
            children: [
              // Logo Pilih bug — TANPA efek biru/glow
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _comic
                      ? const Color(0xFFFACC15)
                      : Colors.white.withOpacity(0.08),
                  shape: BoxShape.circle,
                  border: _comic
                      ? Border.all(color: const Color(0xFF0A0A0A), width: 2.2)
                      : Border.all(color: Colors.white.withOpacity(0.18), width: 1.0),
                  boxShadow: _comic
                      ? const [
                          BoxShadow(
                            color: Color(0xFF000000),
                            offset: Offset(4, 4),
                            blurRadius: 0,
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.bug_report_rounded,
                  color: _comic ? const Color(0xFF0A0A0A) : Colors.white.withOpacity(0.85),
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              if (_comic)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0A0A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'PILIH BUG',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Rajdhani',
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      letterSpacing: 1.2,
                    ),
                  ),
                )
              else
                Text(
                  'Pilih bug',
                  style: TextStyle(
                    color: _onCard,
                    fontFamily: 'Rajdhani',
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    letterSpacing: 0.6,
                  ),
                ),
              // Pribadi On/Off di samping Pilih bug
              const SizedBox(width: 12),
              const Spacer(),
              senderChip('Pribadi', _hasPrivateSender),
            ],
          ),
          const SizedBox(height: 14),

          
          SizedBox(
            height: 152,
            child: _visibleBugs.isEmpty
                ? Center(
                    child: Text(
                      'Belum ada bug nih',
                      style:
                          TextStyle(color: _onCardMuted, fontFamily: 'Rajdhani'),
                    ),
                  )
                : ListView.builder(
                    controller: _bugScrollController,
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics()),
                    cacheExtent: 600,
                    addAutomaticKeepAlives: false,
                    addRepaintBoundaries: true,
                    // ruang float naik/turun
                    padding: const EdgeInsets.only(left: 6, right: 12, top: 10, bottom: 12),
                    itemCount: _visibleBugs.length,
                    itemBuilder: (ctx, i) {
                      final bug = _visibleBugs[i];
                      final isSelected = selectedBugId == bug['bug_id'];
                      final amberFill = isSelected
                          ? _amber.withOpacity(0.34)
                          : _amber.withOpacity(0.14);
                      final contentCol = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const WhatsAppIcon(
                              size: 24,
                              color: Color(0xFF25D366),
                            ),
                            const Spacer(),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: isSelected ? 22 : 9,
                              height: isSelected ? 22 : 9,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF22C55E)
                                    : (_comic
                                        ? const Color(0xFF0A0A0A).withOpacity(0.25)
                                        : Colors.white.withOpacity(0.40)),
                                shape: BoxShape.circle,
                                border: _comic
                                    ? Border.all(color: const Color(0xFF0A0A0A), width: 1.2)
                                    : null,
                              ),
                              child: isSelected
                                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 14)
                                  : null,
                            ),
                          ]),
                          const Spacer(),
                          Text(
                            bug['bug_name'].toString().toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _comic ? const Color(0xFF0A0A0A) : Colors.white,
                              fontSize: 13,
                              fontFamily: 'Rajdhani',
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _comic ? Colors.white : Colors.black.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _comic
                                    ? const Color(0xFF0A0A0A)
                                    : Colors.white.withOpacity(0.35),
                                width: _comic ? 1.5 : 1.0,
                              ),
                            ),
                            child: Text(
                              bug['bug_id'].toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _comic ? const Color(0xFF0A0A0A) : Colors.white,
                                fontSize: 11,
                                fontFamily: 'Rajdhani',
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      );
                      // FULL kotak float naik/turun continuous saat dipilih + smooth
                      return GestureDetector(
                        onTap: () => _selectBugAt(i),
                        child: AnimatedBuilder(
                          animation: _floatAnimation,
                          builder: (context, child) {
                            final dy = isSelected ? _floatAnimation.value : 0.0;
                            return Transform.translate(
                              offset: Offset(0, dy),
                              child: child,
                            );
                          },
                          child: AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          width: 160,
                          margin: const EdgeInsets.only(right: 14, top: 8, bottom: 8),
                          child: (_comic || _isLight)
                              ? Container(
                                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFFFACC15)
                                        : const Color(0xFFFEF08A),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFF0A0A0A),
                                      width: isSelected ? 2.5 : 2.0,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0xFF000000),
                                        offset: Offset(4, 4),
                                        blurRadius: 0,
                                      ),
                                    ],
                                  ),
                                  child: contentCol,
                                )
                              : CustomPaint(
                                  painter: CyberHudFramePainter(
                                    color: isSelected ? _amber : _amber.withOpacity(0.55),
                                    style: 1,
                                  ),
                                  child: ClipPath(
                                    clipper: const CyberHudClipper(style: 1),
                                    child: Container(
                                      width: 160,
                                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                                      color: amberFill,
                                      child: contentCol,
                                    ),
                                  ),
                                ),
                          ), // AnimatedContainer
                        ), // AnimatedBuilder
                      );
                    },
                  ),
          ),
          const SizedBox(height: 10),
          _buildBugDots(),
        ],
      ),
    );
  }

  Widget _buildBugSelectionCard() {
    return _buildGlassCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 0, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: _buildSectionHeader(Icons.bug_report_rounded, 'Pilih bug', dotColor: AppTheme.instance.accent),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 128,
            child: _visibleBugs.isEmpty
                ? Center(
                    child: Text(
                      'Belum ada bug nih',
                      style: TextStyle(
                color: _onCardMuted, fontFamily: 'Rajdhani'),
                    ),
                  )
                : ListView.builder(
                    controller: _bugScrollController,
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: _visibleBugs.length,
                    itemBuilder: (ctx, i) {
                      final bug = _visibleBugs[i];
                      final isSelected = selectedBugId == bug['bug_id'];
                      return GestureDetector(
                        onTap: () => _selectBugAt(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          width: 178,
                          margin: EdgeInsets.only(right: 14, top: isSelected ? 0 : 6, bottom: isSelected ? 6 : 0),
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          decoration: BoxDecoration(
                            // comic/light soft; dark: transparan + border Cyber HUD cyan
                            color: _comic
                                ? (isSelected ? const Color(0xFFE8F6F9) : const Color(0xFFFFFFFF))
                                : (_isLight
                                    ? (isSelected ? const Color(0xFFE8F6F9) : const Color(0xFFFFFFFF))
                                    : null),
                            gradient: (_comic || _isLight)
                                ? null
                                : LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: isSelected
                                        ? [
                                            const Color(0xFF041018).withOpacity(0.55),
                                            const Color(0xFF0A2030).withOpacity(0.70),
                                          ]
                                        : [
                                            const Color(0xFF050505).withOpacity(0.40),
                                            const Color(0xFF000000).withOpacity(0.50),
                                          ],
                                  ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: (_comic || _isLight)
                                  ? const Color(0xFF0A0A0A)
                                  : (isSelected ? _cobalt : _cobalt.withOpacity(0.45)),
                              width: (_comic || _isLight) ? (isSelected ? 2.5 : 2.0) : (isSelected ? 2.0 : 1.6),
                            ),
                            boxShadow: (_comic || _isLight)
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF0A0A0A),
                                      blurRadius: 0,
                                      offset: Offset(isSelected ? 4 : 3, isSelected ? 4 : 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: _isLight
                                          ? (isSelected ? Colors.black.withOpacity(0.08) : Colors.black.withOpacity(0.04))
                                          : (isSelected ? const Color(0xFF168BFF).withOpacity(0.22) : const Color(0xFF168BFF).withOpacity(0.10)), 
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: _isLight
                                            ? Colors.black.withOpacity(isSelected ? 0.35 : 0.12)
                                            : (isSelected ? const Color(0xFF168BFF).withOpacity(0.75) : const Color(0xFF168BFF).withOpacity(0.14)),
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.bug_report_rounded,
                                      color: (_comic || _isLight)
                                          ? const Color(0xFF0A0A0A)
                                          : Colors.white,
                                      size: 22,
                                    ),
                                  ),
                                  const Spacer(),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    width: isSelected ? 18 : 8,
                                    height: isSelected ? 18 : 8,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFF22C55E) 
                                          : (_isLight ? Colors.black.withOpacity(0.12) : Colors.white.withOpacity(0.16)),
                                      shape: BoxShape.circle,
                                      boxShadow: null,
                                    ),
                                    child: isSelected ? const Icon(Icons.check_rounded, color: Color(0xFF050505), size: 11) : null,
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Text(
                                bug['bug_name'].toString().toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _onCard,
                                  fontSize: 11,
                                  fontFamily: 'Rajdhani',
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _isLight
                                      ? Colors.black.withOpacity(0.06)
                                      : Colors.black.withOpacity(0.22),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: _isLight
                                        ? Colors.black.withOpacity(0.12)
                                        : (isSelected ? const Color(0xFF60A5FA).withOpacity(0.55) : _glowColor1.withOpacity(0.10)),
                                  ),
                                ),
                                child: Text(
                                  bug['bug_id'].toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _isLight
                                        ? Colors.black.withOpacity(0.65)
                                        : (isSelected ? const Color(0xFF93C5FD) : Colors.white).withOpacity(isSelected ? 0.95 : 0.40),
                                    fontSize: 10,
                                    fontFamily: 'Rajdhani',
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: _buildBugDots(),
          ),
        ],
      ),
    );
  }

  
  
  
  Widget _buildSenderSelectionCard() {
    return _wrapCyberHud(
      color: _cobalt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSectionHeader(
                Icons.wifi_tethering_rounded,
                'Pilih sender',
              ),
              
              Builder(builder: (context) {
                  
                  final online = (_senderType == 'global')
                      ? isGlobalOnline
                      : _hasPrivateSender;
                  final statusColor = online
                      ? const Color(0xFF22C55E) 
                      : const Color(0xFFEF4444); 
                  final chipInner = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      WhatsAppIcon(size: 13, color: statusColor),
                      const SizedBox(width: 5),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: statusColor.withOpacity(0.55), blurRadius: 6),
                          ],
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        online ? 'sender: online' : 'sender: offline',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  );
                  // Comic 3D: neo pill (tanpa Cyber HUD); dark: Cyber HUD
                  if (_comic) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: online ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF0A0A0A), width: 1.8),
                        boxShadow: const [
                          BoxShadow(color: Color(0xFF000000), offset: Offset(2, 2), blurRadius: 0),
                        ],
                      ),
                      child: chipInner,
                    );
                  }
                  return CustomPaint(
                    painter: CyberHudFramePainter(color: statusColor, style: 1),
                    child: Container(
                      margin: const EdgeInsets.all(2),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      color: statusColor.withOpacity(0.12),
                      child: chipInner,
                    ),
                  );
                }),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                flex: 1,
                child: _buildSenderOption(
                  title: 'Private',
                  icon: Icons.person_rounded,
                  subtitle: _hasPrivateSender ? '1 online' : '0 offline',
                  type: 'private',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 1,
                child: _buildSenderOption(
                  title: 'Global',
                  icon: Icons.public_rounded,
                  subtitle: _globalSenderCount > 0 ? '$_globalSenderCount online' : '0 offline',
                  type: 'global',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Logo unlimited + teks — padding biar tidak kepotong garis Cyber HUD
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
            child: Row(
            children: [
              if (isGlobalUnlimited) ...[
                Icon(Icons.all_inclusive_rounded, size: 15, color: const Color(0xFF00DDFF)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Sisa kirim global hari ini: unlimited',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _onCard.withOpacity(0.75),
                      fontSize: 11,
                      fontFamily: 'Rajdhani',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ] else ...[
                Expanded(
                  child: Text(
                    isGlobalLimitReached
                        ? 'Sisa kirim global hari ini: 0/$_globalLimit (limit tercapai)'
                        : 'Sisa kirim global hari ini: $_globalRemaining/$_globalLimit',
                    style: TextStyle(
                      color: isGlobalLimitReached ? const Color(0xFFEF4444) : _onCard.withOpacity(0.75),
                      fontSize: 11,
                      fontFamily: 'Rajdhani',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
          ), // Padding unlimited
        ],
      ),
    );
  }

  Widget _buildGlobalLogo({double size = 22}) {
    return Icon(Icons.public_rounded, color: _glowColor1.withOpacity(0.9), size: size);
  }

  Widget _buildSenderOption({
    required String title,
    required IconData icon,
    required String subtitle,
    required String type,
  }) {
    final isActive = _senderType == type;
    final isDisabled = false;

    bool isOnline = false;
    if (type == 'private') {
      isOnline = _hasPrivateSender;
    } else if (type == 'global') {
      isOnline = _globalSenderCount > 0;
    }

    final Color bgColor = _comic
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF0A0A1A);
    final Color cyan = _cobalt;
    final Color iconColor = (_comic ? const Color(0xFF0D8B9E) : Colors.white)
        .withOpacity(isDisabled ? 0.30 : 1.0);
    final Color titleColor = (_comic ? const Color(0xFF0A0A0A) : Colors.white)
        .withOpacity(isDisabled ? 0.35 : 0.92);
    final Color subColor = isOnline ? const Color(0xFF22C55E) : const Color(0xFFEF4444);

    final inner = Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: cyan.withOpacity(isActive ? 0.18 : 0.08),
              shape: BoxShape.circle,
              border: Border.all(color: cyan.withOpacity(isActive ? 0.7 : 0.35), width: 1.2),
            ),
            child: Icon(icon, color: _comic ? iconColor : cyan, size: 18),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: TextStyle(
              color: titleColor,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
              fontFamily: 'Rajdhani',
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: isOnline
                  ? const Color(0xFF22C55E).withOpacity(0.14)
                  : const Color(0xFFEF4444).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              subtitle,
              style: TextStyle(
                color: subColor,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                fontFamily: 'Rajdhani',
              ),
            ),
          ),
        ],
      ),
    );

    return GestureDetector(
      onTap: () {
        if (isDisabled) {
          _showAlert('Butuh sender', 'Belum ada sender aktif. Pasang dulu ya biar bisa kirim.');
          return;
        }
        setState(() {
          _senderType = type;
          _ensureBugAllowedForSender();
        });
      },
      child: SizedBox(
        height: 100,
        child: _comic
            ? Container(
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF0A0A0A), width: isActive ? 2.5 : 2.0),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFF000000), offset: Offset(4, 4), blurRadius: 0),
                  ],
                ),
                child: inner,
              )
            : CustomPaint(
                painter: CyberHudFramePainter(
                  color: isActive ? cyan : cyan.withOpacity(0.55),
                  style: 1,
                ),
                child: Container(
                  margin: const EdgeInsets.all(2.5),
                  color: bgColor,
                  child: ClipPath(
                    clipper: const CyberHudClipper(style: 1),
                    child: inner,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildAttackButton() {
    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, _) {
        
        final btnFg = Colors.white;
        return GestureDetector(
          onTap: _isSending ? null : _sendBug,
          child: Container(
            width: double.infinity,
            height: 54,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _comic
                    ? const [Color(0xFF4ADE80), Color(0xFF16A34A)]
                    : const [_cobalt, _magenta],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: _comic
                  ? Border.all(color: const Color(0xFF0A0A0A), width: 2.5)
                  : null,
              boxShadow: _comic
                  ? const [
                      BoxShadow(
                        color: Color(0xFF000000),
                        offset: Offset(4, 4),
                        blurRadius: 0,
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: _cobalt
                            .withOpacity(0.40 * _glowAnimation.value),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_isSending)
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(color: btnFg, strokeWidth: 2),
                    )
                  else
                    Icon(Icons.play_arrow_rounded, color: btnFg, size: 22),
                  const SizedBox(width: 6),
                  Text(
                    _isSending ? 'Lagi kirim...' : 'Kirim bug  >>',
                    style: TextStyle(
                      color: btnFg,
                      fontSize: 15,
                      fontFamily: 'Rajdhani',
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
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

  Widget _buildFooter() {
    return Column(
      children: [
        const SizedBox(height: 4),
        Text(
          'DAZXNELTRAZ V3 TEAM',
          style: TextStyle(
            color: _onCard.withOpacity(0.55),
            fontSize: 9,
            fontFamily: 'Rajdhani',
            fontWeight: FontWeight.w500,
            letterSpacing: 2.0,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '© 2026 Dazxneltraz V3 bug system',
          style: TextStyle(
            color: _onCard.withOpacity(0.45),
            fontSize: 11,
            fontFamily: 'Rajdhani',
            fontWeight: FontWeight.w400,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }

  @override
  
  Widget _wallpaperLayer() {
    // Comic 3D: latar PUTIH polos — tanpa foto
    if (_comic) {
      return const Positioned.fill(
        child: ColoredBox(color: Color(0xFFF5F8FB)),
      );
    }
    // Custom home wallpaper
    if (WallpaperManager.instance.hasCustom(WallpaperTarget.home)) {
      final layer = WallpaperManager.instance.buildLayer(WallpaperTarget.home);
      if (layer is Positioned) return layer;
      return Positioned.fill(child: layer);
    }
    // Custom dashboard wallpaper
    if (WallpaperManager.instance.hasCustom(WallpaperTarget.dashboard)) {
      final layer = WallpaperManager.instance.buildLayer(WallpaperTarget.dashboard);
      if (layer is Positioned) return layer;
      return Positioned.fill(child: layer);
    }
    // Default dark: foto dashboard_bg_cyber
    return Positioned.fill(
      child: Image.asset(
        'assets/images/dashboard_bg_cyber.jpg',
        fit: BoxFit.cover,
        alignment: Alignment.center,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => const AppBackground(child: SizedBox.expand()),
      ),
    );
  }

  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppTheme.instance,
      builder: (context, _) => _buildHomeBody(context),
    );
  }

  Widget _buildHomeBody(BuildContext context) {
    final hasWp = WallpaperManager.instance.hasCustom(WallpaperTarget.home);
    final baseBg = _comic ? const Color(0xFFF5F8FB) : const Color(0xFF050505);
    final topPad = MediaQuery.of(context).padding.top;
    
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        // Status bar transparan — wallpaper FULL sampai atas, tanpa strip hitam
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: _comic && _isLight ? Brightness.dark : Brightness.light,
        statusBarBrightness: _comic && _isLight ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: ColoredBox(color: baseBg)),
          if (_comic)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _SparkleDotsPainter(seed: 29, density: 40)),
                ),
              ),
            ),
          // Latar full-bleed (termasuk area status bar)
          _wallpaperLayer(),
          if (!_comic)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(color: const Color(0xFF0A0A1A).withOpacity(0.42)),
              ),
            ),
          // TANPA strip hitam di atas — wallpaper full
          SafeArea(
            top: true,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  
                  
                  SlideTransition(
                    position: _slideAnimation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        FadeTransition(
                          opacity: _fadeAnimation,
                          child: _buildTopBar(),
                        ),
                        const SizedBox(height: 8),
                        
                        BannerVideoBox(
                          key: _bannerVideoKey,
                          isLight: _isLight,
                        ),
                        const SizedBox(height: 8),
                        FadeTransition(
                          opacity: _fadeAnimation,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _buildTargetAndBugCard(),
                              const SizedBox(height: 8),
                              _buildSenderSelectionCard(),
                              const SizedBox(height: 12),
                              _buildAttackButton(),
                              const SizedBox(height: 18),
                              _buildFooter(),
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
        ],
      ),
    ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    MusicManager().setEnabled(true);
    _fadeController.dispose();
    _slideController.dispose();
    _glowController.dispose();
    _pulseController.dispose();
    _rotateController.dispose();
    _floatController.dispose();
    _bugScrollController.dispose();
    targetController.dispose();
    groupTargetController.dispose();
    super.dispose();
  }

  void _startSenderRefreshLoop() {
    Future.delayed(const Duration(seconds: 12), () {
      if (mounted) {
        _fetchGlobalSenderCount();
        _startSenderRefreshLoop();
      }
    });
  }

} 

class _DottedPatternPainter extends CustomPainter {
  final Color dotColor;
  final Color lineColor;

  const _DottedPatternPainter({required this.dotColor, required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final dotPaint = Paint()..color = dotColor;
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 0.7;

    const spacing = 28.0;
    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = 0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    for (double y = 14; y <= size.height; y += spacing) {
      for (double x = 14; x <= size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), 1.15, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DottedPatternPainter oldDelegate) {
    return oldDelegate.dotColor != dotColor || oldDelegate.lineColor != lineColor;
  }
}

class _CountdownDialog extends StatefulWidget {
  final VoidCallback onDone;
  const _CountdownDialog({required this.onDone});
  @override
  State<_CountdownDialog> createState() => _CountdownDialogState();
}

class _CountdownDialogState extends State<_CountdownDialog> {
  int _n = 3;

  @override
  void initState() {
    super.initState();
    _tick();
  }

  Future<void> _tick() async {
    for (int i = 3; i >= 1; i--) {
      if (!mounted) return;
      setState(() => _n = i);
      await Future.delayed(const Duration(seconds: 1));
    }
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        width: 160,
        height: 160,
        decoration: BoxDecoration(
          color: const Color(0xFF0A0A0A),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF00DDFF).withOpacity(0.6), width: 2),
          boxShadow: [
            BoxShadow(color: const Color(0xFF00DDFF).withOpacity(0.35), blurRadius: 24, spreadRadius: 2),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          '$_n',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 56,
            fontWeight: FontWeight.w900,
            fontFamily: 'Rajdhani',
          ),
        ),
      ),
    );
  }
}

class _SuccessDialog extends StatefulWidget {
  final String target;
  final String senderType;
  final VoidCallback onDismiss;

  const _SuccessDialog({
    required this.target,
    required this.senderType,
    required this.onDismiss,
  });

  @override
  State<_SuccessDialog> createState() => _SuccessDialogState();
}

class _SuccessDialogState extends State<_SuccessDialog> with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late AnimationController _glowController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;

  
  static const Color _green = Color(0xFF16A34A);
  static const Color _greenSoft = Color(0xFF22C55E);
  static const Color _greenDark = Color(0xFF14532D);
  Color get _glowColor1 => _greenSoft;
  Color get _primaryColor => _green;
  final Color _secondaryColor = _greenSoft;
  final Color _successColor = _greenSoft;
  final Color _darkerBg = const Color(0xFF02050D);
  bool get _isLight => AppTheme.instance.isLight;
  
  Color get _surfaceColor => _isLight ? const Color(0xFFDCFCE7) : const Color(0xFF14532D);
  Color get _cardColor => _isLight ? const Color(0xFFBBF7D0) : const Color(0xFF166534);
  Color get _dialogText => _isLight ? const Color(0xFF14532D) : Colors.white;
  Color get _onCard => _dialogText;
  Color get _closeOrange => AppTheme.instance.accent; 

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOutCubic),
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );

    _glowAnimation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOutSine),
    );

    _fadeController.forward();
    _scaleController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final dialogWidth = screenSize.width * 0.85;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: dialogWidth),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
            child: Container(
              width: dialogWidth,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: const Color(0xFF0A0A0A),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: const Color(0xFF22C55E).withOpacity(0.35), width: 1.5),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.55), blurRadius: 40),
                ],
              ),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: _glowController,
                        builder: (context, _) {
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF14532D).withOpacity(0.55),
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFF4ADE80).withOpacity(0.65), width: 1.8),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF4ADE80).withOpacity(0.40 * _glowAnimation.value),
                                  blurRadius: 40,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: Color(0xFF4ADE80), 
                              size: 52,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "Attack Success",
                        style: TextStyle(
                          color: _dialogText,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Rajdhani',
                          letterSpacing: 2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF86EFAC).withOpacity(0.22), 
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF4ADE80).withOpacity(0.55), width: 1.2),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.phone_android, color: Color(0xFF86EFAC), size: 22),
                            const SizedBox(width: 10),
                            Text(
                              widget.target,
                              style: const TextStyle(
                                color: Color(0xFFBBF7D0), 
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'Rajdhani',
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: _glowColor1.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _glowColor1.withOpacity(0.25), width: 1),
                        ),
                        child: Text(
                          widget.senderType.toUpperCase(),
                          style: TextStyle(
                            color: _glowColor1.withOpacity(0.85),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'Rajdhani',
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: widget.onDismiss,
                        child: Container(
                          width: double.infinity,
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFF0A0A0A), width: 2),
                            boxShadow: const [
                              BoxShadow(color: Color(0xFF0A0A0A), offset: Offset(3, 3), blurRadius: 0),
                            ],
                          ),
                          child: const Center(
                            child: Text(
                              "TUTUP",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Rajdhani',
                                letterSpacing: 2,
                                color: Colors.white,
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
          ),
        ),
      ),
    );
  }
}

class _SparkleDotsPainter extends CustomPainter {
  final int seed;
  final int density;
  _SparkleDotsPainter({this.seed = 1, this.density = 40});

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = _HomeSeedRandom(seed + size.width.toInt() * 17 + size.height.toInt() * 3);
    final ink = const Color(0xFFE85A4F);
    final inkSoft = const Color(0xFFFF8A80);
    final gold = const Color(0xFFFFB74D);
    final blue = const Color(0xFF64B5F6);
    final dark = const Color(0xFF5D4037);

    final dotPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < density + 20; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final r = 0.7 + rnd.nextDouble() * 2.2;
      final t = rnd.nextDouble();
      if (t < 0.55) {
        dotPaint.color = dark.withOpacity(0.06 + rnd.nextDouble() * 0.10);
      } else if (t < 0.8) {
        dotPaint.color = ink.withOpacity(0.07 + rnd.nextDouble() * 0.10);
      } else {
        dotPaint.color = gold.withOpacity(0.08 + rnd.nextDouble() * 0.10);
      }
      canvas.drawCircle(Offset(x, y), r, dotPaint);
    }

    final ring = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.1;
    for (int i = 0; i < 8; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final r = 6 + rnd.nextDouble() * 14;
      ring.color = (rnd.nextDouble() > 0.5 ? ink : gold).withOpacity(0.12 + rnd.nextDouble() * 0.12);
      canvas.drawCircle(Offset(x, y), r, ring);
    }

    final fill = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 10; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final s = 3.0 + rnd.nextDouble() * 5;
      fill.color = (i % 3 == 0 ? blue : (i % 3 == 1 ? inkSoft : gold))
          .withOpacity(0.14 + rnd.nextDouble() * 0.12);
      final path = Path()
        ..moveTo(x, y - s)
        ..lineTo(x + s * 0.7, y)
        ..lineTo(x, y + s)
        ..lineTo(x - s * 0.7, y)
        ..close();
      canvas.drawPath(path, fill);
    }

    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (int a = 0; a < 4; a++) {
      final cx = rnd.nextDouble() * size.width;
      final cy = rnd.nextDouble() * size.height;
      final radius = 40 + rnd.nextDouble() * 90;
      final startAng = rnd.nextDouble() * math.pi * 2;
      final sweep = 0.6 + rnd.nextDouble() * 1.2;
      dash.color = ink.withOpacity(0.10 + rnd.nextDouble() * 0.10);
      const segs = 18;
      for (int s = 0; s < segs; s += 2) {
        final t0 = startAng + sweep * (s / segs);
        final t1 = startAng + sweep * ((s + 1) / segs);
        canvas.drawLine(
          Offset(cx + radius * math.cos(t0), cy + radius * math.sin(t0)),
          Offset(cx + radius * math.cos(t1), cy + radius * math.sin(t1)),
          dash,
        );
      }
    }

    for (int b = 0; b < 6; b++) {
      final cx = rnd.nextDouble() * size.width;
      final cy = rnd.nextDouble() * size.height;
      final rays = 5 + rnd.nextInt(5);
      final col = Color.lerp(ink, gold, rnd.nextDouble())!
          .withOpacity(0.16 + rnd.nextDouble() * 0.18);
      fill.color = col;
      for (int k = 0; k < rays; k++) {
        final ang = (k / rays) * math.pi * 2 + rnd.nextDouble() * 0.4;
        final len = 5.0 + rnd.nextDouble() * 12;
        canvas.drawCircle(
          Offset(cx + len * math.cos(ang), cy + len * math.sin(ang)),
          0.8 + rnd.nextDouble() * 1.3,
          fill,
        );
      }
      fill.color = Colors.white.withOpacity(0.22);
      canvas.drawCircle(Offset(cx, cy), 1.5, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleDotsPainter old) =>
      old.seed != seed || old.density != density;
}

class _HomeSeedRandom {
  int _s;
  _HomeSeedRandom(int seed) : _s = seed & 0x7fffffff;
  int nextInt(int max) {
    _s = (_s * 1103515245 + 12345) & 0x7fffffff;
    return max == 0 ? 0 : _s % max;
  }
  double nextDouble() {
    _s = (_s * 1103515245 + 12345) & 0x7fffffff;
    return _s / 0x7fffffff;
  }
}

class BannerVideoBox extends StatefulWidget {
  final bool isLight;
  const BannerVideoBox({super.key, this.isLight = false});

  @override
  State<BannerVideoBox> createState() => _BannerVideoBoxState();
}

class _BannerVideoBoxState extends State<BannerVideoBox>
    with WidgetsBindingObserver {
  VideoPlayerController? _c;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _boot();
  }

  int _bootTries = 0;
  Future<void> _boot() async {
    try {
      final prev = _c;
      _c = null;
      _ready = false;
      try {
        prev?.removeListener(_keepAlive);
        await prev?.dispose();
      } catch (_) {}

      await Future.delayed(const Duration(milliseconds: 180));
      if (!mounted) return;

      final ctrl = VideoPlayerController.asset(
        'assets/videos/banner.mp4',
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await ctrl.initialize().timeout(const Duration(seconds: 10));
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      await ctrl.setLooping(true);
      await ctrl.setVolume(1.0); // suara ON di home page
      await ctrl.play();
      ctrl.addListener(_keepAlive);
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _c = ctrl;
        _ready = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final c = _c;
        if (c != null && c.value.isInitialized && !c.value.isPlaying) {
          c.play();
        }
      });
    } catch (e) {
      debugPrint('BannerVideoBox: $e');
      if (mounted) {
        setState(() => _ready = false);
        _bootTries++;
        if (_bootTries < 3) {
          Future.delayed(const Duration(milliseconds: 900), () {
            if (mounted && !_ready) _boot();
          });
        }
      }
    }
  }

  DateTime? _lastNudge;
  void _keepAlive() {
    final c = _c;
    if (!mounted || c == null || !c.value.isInitialized) return;
    final now = DateTime.now();
    if (_lastNudge != null && now.difference(_lastNudge!).inMilliseconds < 1500) {
      return;
    }
    final life = WidgetsBinding.instance.lifecycleState;
    if (life != null && life != AppLifecycleState.resumed) return;
    if (c.value.isBuffering) return;
    if (!c.value.isPlaying) {
      _lastNudge = now;
      c.play();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _c;
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.resumed) {
      c.setLooping(true);
      c.play();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    try {
      _c?.removeListener(_keepAlive);
    } catch (_) {}
    _c?.dispose();
    _c = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final ready = _ready && c != null && c.value.isInitialized && c.value.size.width > 0;
    final inner = ready
        ? ClipRect(
            child: SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                alignment: Alignment.center,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: c!.value.size.width,
                  height: c.value.size.height,
                  child: VideoPlayer(c),
                ),
              ),
            ),
          )
        : const ColoredBox(color: Color(0xFF111111));

    if (widget.isLight) {
      return SizedBox(
        width: double.infinity,
        height: 180,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: const Color(0xFF0A0A0A),
            border: Border.all(color: const Color(0xFF0A0A0A), width: 3),
            boxShadow: const [BoxShadow(color: Color(0xFF000000), offset: Offset(4, 4), blurRadius: 0)],
          ),
          child: ClipRRect(borderRadius: BorderRadius.circular(11), child: inner),
        ),
      );
    }

    // Cyber HUD ketat — video penuh sampai sudut, tanpa celah
    return SizedBox(
      width: double.infinity,
      height: 180,
      child: CustomPaint(
        painter: const CyberHudFramePainter(color: Color(0xFFFF2FA3), style: 2),
        child: ClipPath(
          clipper: const CyberHudClipper(style: 2),
          child: ColoredBox(
            color: const Color(0xFF0A0A1A),
            child: inner,
          ),
        ),
      ),
    );
  }
}
