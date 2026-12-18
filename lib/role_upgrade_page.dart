import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:gal/gal.dart';
import 'api.dart';
import 'theme_manager.dart';
import 'app_background.dart';
import 'comic_style.dart';

/// ROLE UPGRADE — Neo-Brutalism (kotak keras, border tebal, offset shadow)
class RoleUpgradePage extends StatefulWidget {
  final String currentRole;
  final String username;
  final String sessionKey;
  final bool embedded;

  const RoleUpgradePage({
    super.key,
    required this.currentRole,
    required this.username,
    required this.sessionKey,
    this.embedded = false,
  });

  @override
  State<RoleUpgradePage> createState() => _RoleUpgradePageState();
}

class _RoleUpgradePageState extends State<RoleUpgradePage>
    with SingleTickerProviderStateMixin {
  late String currentRole;
  late String username;
  late String normalizedRole;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Ikuti AppTheme
  Color get _bg => AppTheme.instance.bg;
  Color get _surface => AppTheme.instance.surface;
  Color get _card => AppTheme.instance.card;
  Color get _orange => AppTheme.instance.accent;
  Color get _orangeHard => AppTheme.instance.accentSoft;
  Color get _border => AppTheme.instance.border;
  Color get _text => AppTheme.instance.textPrimary;
  Color get _muted => AppTheme.instance.textSecondary;
  Color get _onAccent => AppTheme.instance.iconOnAccent;
  bool get _comic => AppTheme.instance.isComic3d;

  /// Neo hanya di Comic 3D; Original: card biasa
  BoxDecoration _neoCard({Color? color, double radius = 14, Color? borderColor, double borderW = 2.5}) {
    if (_comic) {
      return NeoBrutal.card(color: color ?? Colors.white, radius: radius, borderWidth: borderW, accentEdge: borderColor != null);
    }
    return BoxDecoration(
      color: color ?? _card,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? _border, width: 1.2),
    );
  }

  final Map<String, String> roleMapping = {
    'member': 'FULLUP',
    'fullup': 'FULLUP',
    'reseller': 'RESELLER',
    'seller': 'RESELLER',
    'partner': 'PARTNER',
    'tk': 'TK',
    'moderator': 'MODERATOR',
    'kingz': 'KINGZ',
    'owner': 'OWNER',
    'developer': 'PEMULA',
    'pemula': 'PEMULA',
    // legacy aliases
    'vip': 'FULLUP',
    'admin': 'RESELLER',
    'high admin': 'MODERATOR',
    'high_admin': 'MODERATOR',
    'founder': 'KINGZ',
    'creator': 'OWNER',
  };

  final List<String> roleOrder = [
    'FULLUP',
    'RESELLER',
    'PARTNER',
    'TK',
    'OWNER',
    'MODERATOR',
    'KINGZ',
    'PEMULA',
  ];

  final Map<String, List<String>> upgradePaths = {
    'FULLUP': ['RESELLER', 'PARTNER', 'TK', 'OWNER', 'MODERATOR', 'KINGZ'],
    'RESELLER': ['PARTNER', 'TK', 'OWNER', 'MODERATOR', 'KINGZ'],
    'PARTNER': ['TK', 'OWNER', 'MODERATOR', 'KINGZ'],
    'TK': ['OWNER', 'MODERATOR', 'KINGZ'],
    'OWNER': ['MODERATOR', 'KINGZ'],
    'MODERATOR': ['KINGZ'],
    'KINGZ': [],
    'PEMULA': [],
  };

  final Map<String, Map<String, String>> pricing = {
    'FULLUP': {
      'RESELLER': 'Rp 15.000',
      'PARTNER': 'Rp 35.000',
      'TK': 'Rp 55.000',
      'OWNER': 'Rp 75.000',
      'MODERATOR': 'Rp 100.000',
      'KINGZ': 'Rp 150.000',
    },
    'RESELLER': {
      'PARTNER': 'Rp 25.000',
      'TK': 'Rp 45.000',
      'OWNER': 'Rp 65.000',
      'MODERATOR': 'Rp 90.000',
      'KINGZ': 'Rp 140.000',
    },
    'PARTNER': {
      'TK': 'Rp 25.000',
      'OWNER': 'Rp 45.000',
      'MODERATOR': 'Rp 70.000',
      'KINGZ': 'Rp 120.000',
    },
    'TK': {
      'OWNER': 'Rp 30.000',
      'MODERATOR': 'Rp 55.000',
      'KINGZ': 'Rp 100.000',
    },
    'OWNER': {
      'MODERATOR': 'Rp 30.000',
      'KINGZ': 'Rp 80.000',
    },
    'MODERATOR': {
      'KINGZ': 'Rp 50.000',
    },
    'KINGZ': {},
    'PEMULA': {},
  };

  @override
  void initState() {
    super.initState();
    currentRole = widget.currentRole;
    username = widget.username;
    normalizedRole = _normalize(currentRole);

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    _animationController.forward();
    AppTheme.instance.addListener(_onTheme);
  }

  void _onTheme() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    AppTheme.instance.removeListener(_onTheme);
    _animationController.dispose();
    super.dispose();
  }

  String _normalize(String r) {
    final key = r.toLowerCase().trim();
    return roleMapping[key] ?? r.toUpperCase();
  }

  String _priceOf(String target) {
    return pricing[normalizedRole]?[target] ?? 'Rp 0';
  }

  IconData _roleIcon(String role) {
    switch (role.toLowerCase().trim()) {
      case 'developer':
        return Icons.code;
      case 'founder':
        return Icons.flag;
      case 'high admin':
      case 'highadmin':
        return Icons.manage_accounts;
      case 'moderator':
        return Icons.shield;
      case 'owner':
        return Icons.apartment;
      case 'partner':
        return Icons.handshake;
      case 'admin':
        return Icons.admin_panel_settings;
      case 'reseller':
      case 'seller':
        return Icons.store;
      case 'vip':
      case 'kingz':
        return Icons.workspace_premium;
      case 'member':
      case 'fullup':
        return Icons.person;
      case 'creator':
        return Icons.brush;
      case 'pemula':
        return Icons.school;
      case 'tk':
        return Icons.groups;
      default:
        return Icons.account_circle;
    }
  }


  void _openPayment(String targetRole, String price) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RoleUpgradePaymentPage(
          sessionKey: widget.sessionKey,
          username: username,
          fromRole: normalizedRole,
          targetRole: targetRole,
          price: price,
          adminTelegramId: '7211957379',
          adminUsername: 'watfordd',
          gopayNumber: '083175275053',
          danaNumber: '083845994258',
          danaName: 'lebih disarankan lewat qr',
        ),
      ),
    ).then((result) {
      if (result is String && result.isNotEmpty && mounted) {
        setState(() {
          currentRole = result;
          normalizedRole = _normalize(result);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('mantep login ulang ke apps role berhasil upgrade ke $result!'),
            backgroundColor: const Color(0xFF3B82F6),
          ),
        );
      }
    });
  }

  void _showConfirm(String targetRole, String price) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            decoration: _neoCard(
              color: _card,
              radius: 4,
              borderColor: _orange,
              borderW: 3,
            ).copyWith(
              boxShadow: NeoBrutal.hardShadow(dx: 4, dy: 4),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _orange,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: Colors.black, width: 2),
                      ),
                      child: Icon(Icons.upgrade, color: _onAccent, size: 26),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'KONFIRMASI UPGRADE',
                        style: TextStyle(
                          color: _text,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: _border, width: 2),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _roleChip(normalizedRole, false),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(Icons.arrow_forward, color: _orange, size: 22),
                      ),
                      _roleChip(targetRole, true),
                    ],
                  ),
                ),
                SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: _orange, width: 2),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'HARGA UPGRADE',
                        style: TextStyle(
                          color: _muted,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        price,
                        style: TextStyle(
                          color: _orange,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(ctx),
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _surface,
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: _border, width: 2),
                          ),
                          child: Text(
                            'BATAL',
                            style: TextStyle(
                              color: _muted,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.pop(ctx);
                          _openPayment(targetRole, price);
                        },
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _orange,
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: Colors.black, width: 2),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black,
                                offset: Offset(4, 4),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Text(
                            'UPGRADE NOW',
                            style: TextStyle(
                              color: _onAccent,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _roleChip(String role, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: active ? _orange : _surface,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(
          color: active ? Colors.black : _border,
          width: 2,
        ),
      ),
      child: Text(
        role,
        style: TextStyle(
          color: active ? _onAccent : _text,
          fontWeight: FontWeight.w900,
          fontSize: 13,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final available = upgradePaths[normalizedRole] ?? [];

    return Scaffold(
      backgroundColor: AppBackground.bg,
      appBar: widget.embedded
          ? null
          : AppBar(
              backgroundColor: AppBackground.bg,
              elevation: 0,
              leading: IconButton(
                icon: Icon(Icons.arrow_back, color: _orange),
                onPressed: () => Navigator.pop(context),
              ),
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/logo.png', width: 22, height: 22, errorBuilder: (_, __, ___) => Icon(Icons.code, color: _orange, size: 22)),
                  SizedBox(width: 8),
                  Text(
                    'ROLE UPGRADE',
                    style: TextStyle(
                      color: _orange,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              centerTitle: true,
            ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Current role card — brutal
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: _orange, width: 3),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xFF3B82F6),
                    offset: Offset(5, 5),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6),
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    child: Icon(_roleIcon(normalizedRole), color: Colors.white, size: 26),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ROLE SAAT INI',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'ROLE',
                          style: TextStyle(
                            color: _text.withOpacity(0.55),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111111),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    child: Text(
                      normalizedRole,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 24),
            Row(
              children: [
                Icon(Icons.rocket_launch, color: _orange, size: 18),
                SizedBox(width: 8),
                Text(
                  'PILIH UPGRADE',
                  style: TextStyle(
                    color: _text,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: _border, width: 1.5),
                  ),
                  child: Text(
                    '${available.length} tersedia',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14),

            if (available.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: _border, width: 2),
                ),
                child: Center(
                  child: Text(
                    'Tidak ada upgrade tersedia.\nKamu sudah di puncak Role.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontWeight: FontWeight.w700),
                  ),
                ),
              )
            else
              ...List.generate(available.length, (i) {
                final target = available[i];
                final price = _priceOf(target);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    onTap: () => _showConfirm(target, price),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: _border, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: _border.withOpacity(0.35),
                            offset: const Offset(3, 3),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _orange,
                                borderRadius: BorderRadius.circular(3),
                                border: Border.all(color: _border, width: 2),
                              ),
                              child: Icon(_roleIcon(target), color: _onAccent, size: 20),
                            ),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  target,
                                  style: TextStyle(
                                    color: _text,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  '↑ Dari $normalizedRole',
                                  style: TextStyle(
                                    color: _muted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _surface,
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(color: _orange, width: 1.5),
                            ),
                            child: Text(
                              price,
                              style: TextStyle(
                                color: _orange,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.chevron_right, color: _muted, size: 22),
                        ],
                      ),
                    ),
                  ),
                );
              }),

            SizedBox(height: 20),
            Center(
              child: Text(
                'BAYAR QRIS → DI ACC → ROLE AUTO UPDATE',
                style: TextStyle(
                  color: _muted.withOpacity(0.7),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                '© 2026 Role Upgrade Otomatis',
                style: TextStyle(color: Colors.grey[800], fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ===================== PAYMENT PAGE (QRIS DANA) — mirip storan tapi beda =====================
class RoleUpgradePaymentPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String fromRole;
  final String targetRole;
  final String price;
  final String adminTelegramId;
  final String adminUsername;
  final String danaNumber;
  final String gopayNumber;
  final String danaName;

  const RoleUpgradePaymentPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.fromRole,
    required this.targetRole,
    required this.price,
    required this.adminTelegramId,
    required this.adminUsername,
    required this.danaNumber,
    required this.gopayNumber,
    required this.danaName,
  });

  @override
  State<RoleUpgradePaymentPage> createState() => _RoleUpgradePaymentPageState();
}

class _RoleUpgradePaymentPageState extends State<RoleUpgradePaymentPage> {
  Color get _bg => AppTheme.instance.bg;
  Color get _surface => AppTheme.instance.surface;
  Color get _card => AppTheme.instance.card;
  Color get _orange => AppTheme.instance.accent;
  Color get _border => AppTheme.instance.border;
  Color get _text => AppTheme.instance.textPrimary;
  Color get _muted => AppTheme.instance.textSecondary;
  Color get _onAccent => AppTheme.instance.iconOnAccent;
  bool get _comic => AppTheme.instance.isComic3d;

  Uint8List? _buktiBytes;
  String? _buktiName;
  bool _loading = false;
  Map<String, dynamic>? _lastRequest;
  Timer? _poll;
  String? _shownDialogKey;

  /// ID request yang di-submit di halaman ini (null = belum submit)
  String? _submittedId;

  @override
  void initState() {
    super.initState();
    // Jangan poll / tampilkan success sebelum user submit bukti di sesi ini
    AppTheme.instance.addListener(_onThemePay);
  }

  @override
  void dispose() {
    _poll?.cancel();
    AppTheme.instance.removeListener(_onThemePay);
    super.dispose();
  }

  void _onThemePay() { if (mounted) setState(() {}); }

  Future<void> _checkStatus({bool silent = false}) async {
    // Hanya cek request yang di-submit di sesi pembayaran ini
    if (_submittedId == null) return;
    try {
      final res = await http
          .get(Uri.parse(
              '${Api.api}/role-upgrade/status?key=${Uri.encodeComponent(widget.sessionKey)}'))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['valid'] != true) return;

      final last = data['lastRequest'] as Map<String, dynamic>?;
      if (!mounted) return;
      setState(() => _lastRequest = last);

      if (last == null) return;
      final status = (last['status'] ?? '').toString().toLowerCase();
      final id = (last['id'] ?? '').toString();
      final target = (last['targetRole'] ?? '').toString().toUpperCase();
      final dialogKey = '$id|$status';

      // Abaikan request lama / target beda
      if (id != _submittedId) return;
      if (target != widget.targetRole.toUpperCase()) return;
      if (_shownDialogKey == dialogKey) return;

      if (status == 'approved') {
        _shownDialogKey = dialogKey;
        _poll?.cancel();
        if (!mounted) return;
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.greenAccent, width: 3),
                boxShadow: const [
                  BoxShadow(color: Colors.greenAccent, offset: Offset(5, 5), blurRadius: 0),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, color: Colors.greenAccent, size: 48),
                  SizedBox(height: 12),
                  const Text(
                    'UPGRADE BERHASIL!',
                    style: TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      letterSpacing: 1,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Role kamu sudah diubah ke\n${widget.targetRole}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _text, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.pop(context, widget.targetRole);
                    },
                    child: Container(
                      width: double.infinity,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.greenAccent,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: Colors.black, width: 2),
                      ),
                      child: const Text(
                        'SELESAI',
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      } else if (status == 'rejected' && !silent) {
        _shownDialogKey = dialogKey;
        if (!mounted) return;
        _snack('Request ditolak. Coba lagi atau hubungi @${widget.adminUsername}');
      }
    } catch (_) {}
  }

  Future<void> _pickBukti() async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    if (bytes.length > 12 * 1024 * 1024) {
      _snack('Gambar terlalu besar (max 12MB)');
      return;
    }
    setState(() {
      _buktiBytes = bytes;
      _buktiName = x.name;
    });
  }

  Future<void> _submit() async {
    if (_buktiBytes == null) {
      _snack('Upload bukti transfer dulu');
      return;
    }
    if (_loading) return;
    setState(() => _loading = true);

    try {
      final res = await http
          .post(
            Uri.parse('${Api.api}/role-upgrade/submit'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'key': widget.sessionKey,
              'username': widget.username,
              'fromRole': widget.fromRole,
              'targetRole': widget.targetRole,
              'amount': widget.price,
              'buktiBase64': base64Encode(_buktiBytes!),
              'buktiName': _buktiName ?? 'bukti.jpg',
              'notifyTelegramId': widget.adminTelegramId,
              'notifyUsername': widget.adminUsername,
            }),
          )
          .timeout(const Duration(seconds: 90));

      final body = res.body.trim();
      Map data;
      try {
        data = jsonDecode(body) as Map;
      } catch (_) {
        _snack('Respon server tidak valid');
        return;
      }

      if (data['ok'] == true) {
        setState(() {
          _buktiBytes = null;
          _buktiName = null;
          _submittedId = data['id']?.toString();
          _lastRequest = {
            'id': data['id'],
            'status': 'pending',
            'targetRole': widget.targetRole,
          };
          _shownDialogKey = null;
        });
        _snack('Bukti terkirim! Notif ke @${widget.adminUsername}');
        _poll?.cancel();
        _poll = Timer.periodic(const Duration(seconds: 5), (_) => _checkStatus(silent: true));
        await _checkStatus(silent: true);
      } else {
        _snack(data['message']?.toString() ?? 'Gagal submit');
      }
    } catch (e) {
      _snack('Gagal kirim. Cek koneksi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _downloadQr() async {
    try {
      ByteData bd;
      String name;
      try {
        bd = await rootBundle.load('assets/images/qris_upgrade.png');
        name = 'role_upgrade_qris.png';
      } catch (_) {
        bd = await rootBundle.load('assets/images/qris_upgrade.jpg');
        name = 'role_upgrade_qris.jpg';
      }
      final bytes = bd.buffer.asUint8List();
      final hasAccess = await Gal.hasAccess(toAlbum: true);
      if (!hasAccess) {
        final granted = await Gal.requestAccess(toAlbum: true);
        if (!granted) {
          _snack('Izin galeri ditolak');
          return;
        }
      }
      await Gal.putImageBytes(bytes, name: name.replaceAll(RegExp(r'\.(png|jpg|jpeg)$'), ''));
      if (!mounted) return;
      _snack('QRIS tersimpan di galeri');
    } catch (_) {
      if (!mounted) return;
      _snack('Gagal menyimpan QRIS');
    }
  }

  void _copy(String v) {
    Clipboard.setData(ClipboardData(text: v));
    _snack('Disalin');
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(m, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
        backgroundColor: _orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
    );
  }

  bool get isPending =>
      _submittedId != null &&
      _lastRequest != null &&
      (_lastRequest!['status']?.toString().toLowerCase() == 'pending');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppBackground.bg,
      appBar: AppBar(
        backgroundColor: AppBackground.bg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _orange),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'PEMBAYARAN UPGRADE',
          style: TextStyle(
            color: _orange,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            fontSize: 15,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // Header target — Comic 3D: putih + neo; Original: biru modern
          Container(
            padding: const EdgeInsets.all(20),
            decoration: _comic
                ? NeoBrutal.card(color: Colors.white, radius: 14, borderWidth: 2.5)
                : BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0B1E3A), Color(0xFF0E3A6B), Color(0xFF1565C0)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.55), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF3B82F6).withOpacity(0.22),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _chip(widget.fromRole, false),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: _comic ? const Color(0xFF0A0A0A) : const Color(0xFF60A5FA),
                        size: 22,
                      ),
                    ),
                    _chip(widget.targetRole, true),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  widget.price,
                  style: TextStyle(
                    color: _comic ? const Color(0xFF0A0A0A) : Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'TRANSFER SESUAI NOMINAL',
                  style: TextStyle(
                    color: _comic ? const Color(0xFF555555) : const Color(0xFF93C5FD),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 20),

          // QRIS — Comic: putih neo; Original: kartu biru modern
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _comic
                ? NeoBrutal.card(color: Colors.white, radius: 14, borderWidth: 2.5)
                : BoxDecoration(
                    color: const Color(0xFF0B1E3A),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.35), width: 1.2),
                  ),
            child: Column(
              children: [
                Text(
                  'SCAN QRIS / TRANSFER DANA',
                  style: TextStyle(
                    color: _comic ? const Color(0xFF0A0A0A) : Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  height: 260,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A1628),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _comic
                          ? const Color(0xFF0A0A0A)
                          : const Color(0xFF3B82F6).withOpacity(0.55),
                      width: _comic ? 2.2 : 1.5,
                    ),
                    boxShadow: _comic ? NeoBrutal.hardShadow(dx: 4, dy: 4) : null,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    'assets/images/qris_upgrade.png',
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    errorBuilder: (_, __, ___) => Image.asset(
                      'assets/images/qris_upgrade.jpg',
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.qr_code_2, size: 80, color: Color(0xFF3B82F6)),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12),
                GestureDetector(
                  onTap: _downloadQr,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: _comic
                        ? BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFF0A0A0A), width: 2.2),
                            boxShadow: NeoBrutal.hardShadow(dx: 4, dy: 4),
                          )
                        : BoxDecoration(
                            color: const Color(0xFF0E3A6B),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFF3B82F6), width: 1.5),
                          ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.download, color: _comic ? const Color(0xFF0A0A0A) : const Color(0xFF93C5FD), size: 18),
                        SizedBox(width: 8),
                        Text(
                          'UNDUH QRIS',
                          style: TextStyle(
                            color: _comic ? const Color(0xFF0A0A0A) : const Color(0xFF93C5FD),
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 16),
                _payBrandRow('GoPay', const Color(0xFF00AED6), widget.danaName, widget.gopayNumber),
                SizedBox(height: 10),
                _payBrandRow('DANA', const Color(0xFF118EEA), widget.danaName, widget.danaNumber),
              ],
            ),
          ),

          SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: _comic
                ? NeoBrutal.card(color: Colors.white, radius: 12, borderWidth: 2.5)
                : BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: _border, width: 1.5),
                  ),
            child: Text(
              '1. Transfer sesuai nominal upgrade\n'
              '2. Upload bukti transfer di bawah\n'
              '3. Submit → notif otomatis ke developer\n'
              '4. Tunggu ACC → role auto update di app',
              style: TextStyle(
                color: _comic ? const Color(0xFF0A0A0A) : _muted,
                fontSize: 12,
                height: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          SizedBox(height: 20),

          // Bukti upload
          GestureDetector(
            onTap: _loading || isPending ? null : _pickBukti,
            child: Container(
              height: 120,
              decoration: _comic
                  ? NeoBrutal.card(
                      color: Colors.white,
                      radius: 12,
                      borderWidth: 2.5,
                      accentEdge: _buktiBytes != null,
                    )
                  : BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: _buktiBytes != null ? _orange : _border,
                        width: 2,
                      ),
                    ),
              child: _buktiBytes != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(_buktiBytes!, fit: BoxFit.cover),
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            color: Colors.black54,
                            child: Icon(Icons.check, color: Colors.greenAccent, size: 18),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined, color: _muted, size: 36),
                        SizedBox(height: 8),
                        Text(
                          'UPLOAD BUKTI TRANSFER',
                          style: TextStyle(
                            color: _muted,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
            ),
          ),

          SizedBox(height: 16),

          // Submit button
          GestureDetector(
            onTap: (_loading || isPending) ? null : _submit,
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isPending ? _surface : _orange,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: Colors.black, width: 2),
                boxShadow: isPending
                    ? null
                    : const [
                        BoxShadow(color: Colors.black, offset: Offset(4, 4), blurRadius: 0),
                      ],
              ),
              child: _loading
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 3, color: _onAccent),
                    )
                  : Text(
                      isPending ? 'MENUNGGU ACC...' : 'KIRIM BUKTI',
                      style: TextStyle(
                        color: isPending ? _muted : _onAccent,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),

          if (isPending) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.amber, width: 2),
              ),
              child: Column(
                children: [
                  const Icon(Icons.hourglass_top, color: Colors.amber, size: 28),
                  SizedBox(height: 8),
                  const Text(
                    'MENUNGGU ACC',
                    style: TextStyle(
                      color: Colors.amber,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Notifikasi dikirim ke @${widget.adminUsername}\nHalaman ini auto-refresh setiap 5 detik',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],

          SizedBox(height: 24),
          Text(
            'Admin: @${widget.adminUsername} (ID ${widget.adminTelegramId})',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[700], fontSize: 11),
          ),
        ],
      ),
    );
  }


  Widget _payBrandRow(String brand, Color brandColor, String name, String number) {
    final isGopay = brand.toLowerCase().contains('gopay');
    final isDana = brand.toLowerCase().contains('dana');
    // Warna resmi-ish biar lebih realistis
    final Color logoBg = isGopay
        ? const Color(0xFF00AED6)
        : (isDana ? const Color(0xFF108EE9) : brandColor);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: logoBg.withOpacity(0.35), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: logoBg.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Logo dompet realistis
          Container(
            width: 92,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: logoBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CustomPaint(
                    painter: isGopay ? _GoPayMarkPainter() : _DanaMarkPainter(),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isGopay ? 'GoPay' : (isDana ? 'DANA' : brand),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          // Hanya nomor — tanpa atas nama
          Expanded(
            child: Text(
              number,
              style: TextStyle(
                color: _text,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
          ),
          IconButton(
            onPressed: () => _copy(number),
            icon: Icon(Icons.copy_rounded, size: 20, color: logoBg),
            tooltip: 'Salin nomor',
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool active) {
    final comic = AppTheme.instance.isComic3d;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active
            ? (comic ? const Color(0xFF0D8B9E) : const Color(0xFF1565C0))
            : (comic ? Colors.white : _surface),
        borderRadius: BorderRadius.circular(comic ? 8 : 3),
        border: Border.all(
          color: comic ? const Color(0xFF0A0A0A) : (active ? const Color(0xFF3B82F6) : _border),
          width: comic ? 2.2 : 1.5,
        ),
        boxShadow: comic && active ? NeoBrutal.hardShadow(dx: 3, dy: 3) : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active ? Colors.white : (comic ? const Color(0xFF0A0A0A) : _muted),
          fontWeight: FontWeight.w900,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool copyable = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _border, width: 1.5),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w800),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: _text, fontWeight: FontWeight.w800, fontSize: 13),
              textAlign: TextAlign.right,
            ),
          ),
          if (copyable) ...[
            SizedBox(width: 8),
            GestureDetector(
              onTap: () => _copy(value),
              child: Icon(Icons.copy, color: _orange, size: 16),
            ),
          ],
        ],
      ),
    );
  }
}


/// Mark GoPay: lingkaran putih + bentuk dompet
class _GoPayMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = Colors.white);
    final teal = const Color(0xFF00AED6);
    final wallet = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: r * 1.25, height: r * 0.95),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(wallet, Paint()..color = teal);
    final fold = Paint()
      ..color = Colors.white.withOpacity(0.9)
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(c.dx - r * 0.45, c.dy - r * 0.05),
      Offset(c.dx + r * 0.45, c.dy - r * 0.05),
      fold,
    );
    canvas.drawCircle(
      Offset(c.dx + r * 0.22, c.dy + r * 0.22),
      r * 0.18,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Mark DANA: lingkaran putih + huruf D
class _DanaMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = Colors.white);
    final blue = const Color(0xFF118EEA);
    final path = Path();
    final left = c.dx - r * 0.35;
    final top = c.dy - r * 0.42;
    final bottom = c.dy + r * 0.42;
    path.moveTo(left, top);
    path.lineTo(left, bottom);
    path.lineTo(c.dx - r * 0.05, bottom);
    path.arcToPoint(
      Offset(c.dx - r * 0.05, top),
      radius: Radius.elliptical(r * 0.48, r * 0.42),
      clockwise: false,
    );
    path.close();
    canvas.drawPath(path, Paint()..color = blue);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
