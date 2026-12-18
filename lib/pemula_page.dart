import 'dart:ui';
import 'package:flutter/material.dart';
import 'storan_page.dart';
import 'bukti_buyer_page.dart';
import 'theme_manager.dart';
import 'app_background.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'role_upgrade_page.dart';
import 'comic_style.dart';

class PemulaPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  final VoidCallback? onBack;

  const PemulaPage({
    super.key,
    required this.sessionKey,
    required this.username,
    this.role = 'pemula',
    this.onBack,
  });

  @override
  State<PemulaPage> createState() => _PemulaPageState();
}

class _PemulaPageState extends State<PemulaPage> with SingleTickerProviderStateMixin {
  late String sessionKey;
  List<dynamic> fullUserList = [];
  List<dynamic> filteredList = [];

  List<String> get roleOptions {
    final r = widget.role.toLowerCase().trim();
    if (r == 'pemula' || r == 'developer') {
      return ['kingz', 'moderator', 'owner', 'tk', 'partner', 'reseller', 'fullup'];
    }
    if (r == 'kingz') return ['moderator', 'owner', 'tk', 'partner', 'reseller', 'fullup'];
    if (r == 'moderator') return ['owner', 'tk', 'partner', 'reseller', 'fullup'];
    if (r == 'owner') return ['tk', 'partner', 'reseller', 'fullup'];
    if (r == 'tk') return ['partner', 'reseller', 'fullup'];
    if (r == 'partner') return ['reseller', 'fullup'];
    if (r == 'reseller' || r == 'seller') return ['fullup'];
    return ['fullup'];
  }

  String selectedRole = 'fullup';

  int currentPage = 1;
  int itemsPerPage = 25;

  final createUsernameController = TextEditingController();
  final createPasswordController = TextEditingController();
  final createTelegramController = TextEditingController();
  final createDayController = TextEditingController();
  /// permanent | harian | mingguan | bulanan
  String durationMode = 'permanent';
  int durationDays = 1;
  final deleteController = TextEditingController();
  final editUsernameController = TextEditingController();
  final editDayController = TextEditingController();

  String newUserRole = 'fullup';
  bool isLoading = false;
  int _mainTab = 0; // 0=BUAT 1=UP ROLE 2=HISTORY
  int _earningsRp = 0;
  int _accCount = 0;
  int _memberSold = 0;
  // Harga role (penghasilan jualan)
  static const Map<String, int> _rolePrice = {
    'fullup': 30000,
    'member': 30000,
    'reseller': 50000,
    'seller': 50000,
    'partner': 60000,
    'tk': 80000,
    'owner': 110000,
    'moderator': 130000,
    'kingz': 170000,
    'pemula': 170000,
  };
  /// Estimasi custom hari (bukan 2k×hari)
  static int _dayPrice(int days) {
    // HARIAN azuraX: 2k/hari · 7k/minggu · 10k/bulan
    if (days <= 1) return 2000;
    if (days <= 7) return 7000;
    return 10000;
  }
  static int _priceFor({required String role, required bool permanent, required int days}) {
    final r = role.toLowerCase().trim();
    // Permanent → harga role; timed/harian → paket hari (bukan harga role penuh)
    if (permanent) return _rolePrice[r] ?? 30000;
    return _dayPrice(days);
  }

  // ========== TEMA HITAM PEKAT + ORANYE ==========
  bool get _comic => AppTheme.instance.isComic3d;
  Color get _bgDark => AppTheme.instance.bg;
  Color get _surfaceColor => AppTheme.instance.surface;
  Color get _cardColor => AppTheme.instance.card;
  Color get _accentColor => AppTheme.instance.accent;
  Color get _accentSoft => AppTheme.instance.accentSoft;
  Color get _textPrimary => AppTheme.instance.textPrimary;
  Color get _textSecondary => AppTheme.instance.textSecondary;
  Color get _borderColor => AppTheme.instance.border;
  Color get _glowColor => AppTheme.instance.accent;
  final Color _errorRed = const Color(0xFFFF3B30);
  final Color _successGreen = const Color(0xFF22C55E);
  final Color _warningOrange = const Color(0xFF4DA3FF);

  BoxDecoration _neoBox({Color? color, double radius = 14}) {
    if (_comic) {
      return NeoBrutal.card(color: color ?? Colors.white, radius: radius, borderWidth: 2.5);
    }
    return BoxDecoration(
      color: color ?? _surfaceColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _borderColor.withOpacity(0.35)),
    );
  }

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Tools count untuk statistik (hiasan)
  final Map<String, int> _toolsCount = {
    "Total Users": 0,
    "Active Roles": 6,
  };

  // Map role -> warna badge kecil (sesuai tema emas)
  Color _roleBadgeColor(String role) {
    switch (role.toLowerCase().trim()) {
      case 'developer':
        return const Color(0xFF4DA3FF);
      case 'creator':
        return const Color(0xFF7CC7FF);
      case 'founder':
        return const Color(0xFF29B6F6);
      case 'high admin':
        return const Color(0xFF1A73E8);
      case 'moderator':
        return const Color(0xFF5C6BC0);
      case 'owner':
        return const Color(0xFF42A5F5);
      case 'partner':
        return const Color(0xFF26C6DA);
      case 'admin':
        return const Color(0xFF64B5F6);
      case 'reseller':
        return const Color(0xFF00ACC1);
      case 'vip':
        return const Color(0xFF4DA3FF); // mahkota biru
      case 'member':
        return const Color(0xFF90CAF9);
      default:
        return const Color(0xFF4DA3FF);
    }
  }

  IconData _roleIcon(String role) {
    switch (role.toLowerCase().trim()) {
      case 'developer': return Icons.code;
      case 'founder': return Icons.flag;
      case 'high admin':
      case 'highadmin': return Icons.manage_accounts;
      case 'moderator': return Icons.shield;
      case 'owner': return Icons.apartment;
      case 'partner': return Icons.handshake;
      case 'admin': return Icons.admin_panel_settings;
      case 'reseller':
      case 'seller': return Icons.store;
      case 'vip':
      case 'kingz': return Icons.workspace_premium;
      case 'member':
      case 'fullup': return Icons.person;
      case 'creator': return Icons.brush;
      case 'pemula': return Icons.school;
      case 'tk': return Icons.groups;
      default: return Icons.account_circle;
    }
  }

  @override
  void initState() {
    super.initState();
    sessionKey = widget.sessionKey;
    selectedRole = roleOptions.first;
    newUserRole = selectedRole;
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fetchUsers();
    _loadEarnings();
  }

  Future<void> _loadEarnings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final k = 'seller_earn_${widget.username}';
      if (!mounted) return;
      setState(() {
        _earningsRp = prefs.getInt('${k}_rp') ?? 0;
        _accCount = prefs.getInt('${k}_acc') ?? 0;
        _memberSold = prefs.getInt('${k}_sold') ?? 0;
      });
    } catch (_) {}
  }

  Future<void> _addEarnings(int amount, {bool isPermanent = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final k = 'seller_earn_${widget.username}';
      _earningsRp += amount;
      if (isPermanent) _accCount += 1; else _memberSold += 1;
      await prefs.setInt('${k}_rp', _earningsRp);
      await prefs.setInt('${k}_acc', _accCount);
      await prefs.setInt('${k}_sold', _memberSold);
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _fetchUsers() async {
    setState(() => isLoading = true);
    if (sessionKey.isEmpty) {
      setState(() => isLoading = false);
      _alert("Info", "Session key kosong. Logout lalu login ulang.");
      return;
    }
    try {
      final res = await http.get(
        Uri.parse('${Api.api}/listUsers?key=$sessionKey'),
      );
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['authorized'] == true) {
        final all = List<dynamic>.from(data['users'] ?? []);
        final me = widget.username.trim().toLowerCase();
        // Hanya user yang DIA create
        fullUserList = all.where((u) {
          final by = '${u['createdBy'] ?? ''}'.trim().toLowerCase();
          return by.isNotEmpty && by == me;
        }).toList();
        _filterAndPaginate();
        _toolsCount["Total Users"] = fullUserList.length;
        _fadeController.forward(from: 0);
      } else {
        _alert("Info", data['message'] ?? 'Gagal memuat user.');
      }
    } catch (_) {
      _alert("Error", "Gagal terhubung ke server.");
    }
    setState(() => isLoading = false);
  }

  void _filterAndPaginate() {
    setState(() {
      currentPage = 1;
      filteredList = fullUserList.where((u) => u['role'] == selectedRole).toList();
    });
  }

  List<dynamic> _getCurrentPageData() {
    final start = (currentPage - 1) * itemsPerPage;
    final end = (start + itemsPerPage);
    return filteredList.sublist(start, end > filteredList.length ? filteredList.length : end);
  }

  int get totalPages => (filteredList.length / itemsPerPage).ceil();


  Future<void> _confirmDeleteUser() async {
    final username = deleteController.text.trim();
    if (username.isEmpty) {
      _alert("Peringatan", "Masukkan username yang ingin dihapus.");
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Hapus akun?', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w800)),
        content: Text(
          'Yakin hapus akun "$username"? Tindakan ini tidak bisa dibatalkan.',
          style: TextStyle(color: _textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Tidak', style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFEF4444)),
            child: const Text('Hapus', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok == true) await _deleteUser();
  }

  Future<void> _deleteUser() async {
    final username = deleteController.text.trim();
    if (username.isEmpty) {
      _alert("Peringatan", "Masukkan username yang ingin dihapus.");
      return;
    }
    final mine = fullUserList.any((u) =>
        '${u['username'] ?? ''}'.trim().toLowerCase() == username.toLowerCase());
    if (!mine) {
      _alert("Ditolak", "Hanya bisa hapus akun yang kamu buat sendiri.");
      return;
    }
    setState(() => isLoading = true);
    try {
      final res = await http.get(
        Uri.parse('${Api.api}/deleteUser?key=$sessionKey&username=$username'),
      );
      final data = jsonDecode(res.body);
      if (data['deleted'] == true) {
        _alert("Sukses", "User berhasil dihapus.");
        deleteController.clear();
        _fetchUsers();
      } else {
        _alert("Gagal", data['message'] ?? 'Gagal menghapus user.');
      }
    } catch (_) {
      _alert("Error", "Gagal menghubungi server.");
    }
    setState(() => isLoading = false);
  }


  Future<bool> _ensureStoranCredit(String targetRole, {String creditType = 'permanent', String? durationType}) async {
    try {
      final res = await http.get(
        Uri.parse('${Api.api}/storan/status?key=${sessionKey}&creditType=$creditType'),
      ).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true && data['hasCredit'] == true) {
          final cr = (data['credit']?['targetRole'] ?? '').toString().toLowerCase();
          if (cr.isEmpty || cr == targetRole.toLowerCase()) return true;
        }
      }
    } catch (_) {}
    if (!mounted) return false;

    // Permanent → storan_page (wajib TF)
    // Timed → bukti_buyer_page (hanya upload bukti buyer, tanpa TF storan)
    // Matikan loading sebelum buka halaman bukti (biar balik langsung)
    if (mounted) setState(() => isLoading = false);
    if (creditType == 'timed') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BuktiBuyerPage(
            sessionKey: sessionKey,
            username: widget.username,
            role: widget.role,
            targetRole: targetRole,
            durationType: durationType ?? 'daily',
          ),
        ),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StoranPage(
            sessionKey: sessionKey,
            username: widget.username,
            role: widget.role,
            targetRole: targetRole,
            storanType: 'permanent',
            durationType: null,
            pendingUsername: createUsernameController.text.trim(),
            pendingPassword: createPasswordController.text.trim(),
            pendingTelegram: createTelegramController.text.trim(),
            pendingDay: durationMode == 'permanent' ? 'permanent' : '$durationDays',
          ),
        ),
      );
    }

    try {
      final res = await http.get(
        Uri.parse('${Api.api}/storan/status?key=${sessionKey}&creditType=$creditType'),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['valid'] == true && data['hasCredit'] == true;
      }
    } catch (_) {}
    return false;
  }

  Future<void> _createAccount() async {
    final u = createUsernameController.text.trim();
    final p = createPasswordController.text.trim();
    if (u.isEmpty || p.isEmpty) {
      _alert("Peringatan", "Username & password wajib diisi.");
      return;
    }
        if (durationMode == 'harian' && (durationDays < 1 || durationDays > 30)) {
      _alert("⚠️ Error", "Harian: 1–30 hari saja.");
      return;
    }
    // mingguan=7 & bulanan=30 fixed di UI
    setState(() => isLoading = true);
    try {
      // Reseller→kingz hanya permanent — auto force, tidak perlu pilih durasi
      final roleLow = newUserRole.toLowerCase().trim();
      if (roleLow != 'fullup' && roleLow != 'member') {
        durationMode = 'permanent';
      }
      final creditType = durationMode == 'permanent' ? 'permanent' : 'timed';
      final durType = durationMode == 'permanent'
          ? null
          : (durationMode == 'mingguan'
              ? 'weekly'
              : (durationMode == 'bulanan' ? 'monthly' : 'daily'));
      if (!await _ensureStoranCredit(newUserRole, creditType: creditType, durationType: durType)) {
        // Mungkin sudah auto-create saat ACC — cek apakah username sudah ada
        try {
          await _fetchUsers();
          final exists = fullUserList.any((x) =>
              '${x['username'] ?? ''}'.toLowerCase() == u.toLowerCase());
          if (exists) {
            final earn = _priceFor(role: newUserRole, permanent: durationMode == 'permanent', days: durationDays);
            await _addEarnings(earn, isPermanent: durationMode == 'permanent');
            _alert('Sukses', "Akun '$u' sudah dibuat otomatis saat ACC storan.");
            createUsernameController.clear();
            createPasswordController.clear();
            createTelegramController.clear();
            durationMode = 'harian';
            durationDays = 1;
            if (mounted) setState(() => isLoading = false);
            return;
          }
        } catch (_) {}
        _alert('Storan', creditType == 'permanent'
            ? 'Permanent: TF seller + ACC dulu.'
            : 'Timed: upload bukti TF buyer→seller + ACC dulu.');
        return;
      }
      final dayParam = durationMode == 'permanent'
          ? 'permanent'
          : (durationMode == 'mingguan'
              ? '7'
              : (durationMode == 'bulanan' ? '30' : '$durationDays'));
      final typeParam = durationMode == 'permanent'
          ? 'permanent'
          : (durationMode == 'mingguan'
              ? 'weekly'
              : (durationMode == 'bulanan' ? 'monthly' : 'daily'));
      final tg = createTelegramController.text.trim();
      final res = await http.get(Uri.parse(
        '${Api.api}/userAdd?key=$sessionKey'
        '&username=${Uri.encodeComponent(u)}'
        '&password=${Uri.encodeComponent(p)}'
        '&day=$dayParam'
        '&role=$newUserRole'
        '&durationType=$typeParam'
        '&telegram=${Uri.encodeComponent(tg)}'));
      final data = jsonDecode(res.body);
      if (data['created'] == true) {
        final exp = data['user']?['expiredDate'] ?? (durationMode == 'permanent' ? 'PERMANENT' : '$durationDays hari');
        final earn = _priceFor(role: newUserRole, permanent: durationMode == 'permanent', days: durationDays);
        await _addEarnings(earn, isPermanent: durationMode == 'permanent');
        _alert("Sukses", "Akun '${data['user']?['username'] ?? u}' dibuat.\nDurasi: $exp");
        createUsernameController.clear();
        createPasswordController.clear();
        createTelegramController.clear();
        createDayController.clear();
        durationMode = 'permanent';
        durationDays = 1;
        _fetchUsers();
      } else if (data['needStoran'] == true) {
        _alert('Storan', data['message']?.toString() ?? 'Wajib storan untuk permanent.');
      } else {
        _alert("Gagal", data['message'] ?? 'Gagal membuat akun.');
      }
    } catch (_) {
      _alert("Error", "Server down / koneksi gagal.");
    }
    setState(() => isLoading = false);
  }

  Future<void> _editUser() async {
    final u = editUsernameController.text.trim();
    final d = editDayController.text.trim();
    if (u.isEmpty || d.isEmpty) {
      _alert("Peringatan", "Semua field wajib diisi.");
      return;
    }
    setState(() => isLoading = true);
    try {
      final url = Uri.parse(
        '${Api.api}/editUser?key=$sessionKey&username=$u&addDays=$d',
      );
      final res = await http.get(url);
      final data = jsonDecode(res.body);
      if (data['edited'] == true) {
        _alert("Sukses", "Durasi berhasil diperbarui.");
        editUsernameController.clear();
        editDayController.clear();
        _fetchUsers();
      } else {
        _alert("Gagal", data['message'] ?? 'Gagal mengubah durasi.');
      }
    } catch (_) {
      _alert("Error", "Gagal menghubungi server.");
    }
    setState(() => isLoading = false);
  }

  // ========== ALERT DIALOG (warna emas) ==========
  void _alert(String title, String message) {
    final bool isSuccess = title.toLowerCase() == "sukses";
    final bool isError = title.toLowerCase() == "error" || title.toLowerCase() == "gagal";
    final Color statusColor = isSuccess ? _successGreen : (isError ? _errorRed : _accentColor);
    final IconData statusIcon = isSuccess
        ? Icons.check_circle_outline
        : (isError ? Icons.error_outline : Icons.info_outline);

    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: TweenAnimationBuilder(
          tween: Tween<double>(begin: 0.85, end: 1),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          builder: (context, double scale, child) => Transform.scale(scale: scale, child: child),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.black, width: 2.5),
              boxShadow: [
                BoxShadow(color: statusColor.withOpacity(0.18), blurRadius: 28),
                BoxShadow(color: Colors.black.withOpacity(0.6), blurRadius: 18, offset: const Offset(0, 10)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [statusColor.withOpacity(0.22), Colors.transparent],
                    ),
                    border: Border.all(color: statusColor.withOpacity(0.5), width: 1.4),
                  ),
                  child: Icon(statusIcon, color: statusColor, size: 26),
                ),
                const SizedBox(height: 14),
                Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    color: _textPrimary,
                    fontFamily: 'Rajdhani',
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _textSecondary, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [_accentColor, _accentSoft]),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: _glowColor.withOpacity(0.35), blurRadius: 14, offset: const Offset(0, 5))],
                    ),
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        "MENGERTI",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1),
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

  // ========== INPUT FIELD ==========
  Widget _buildInput({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType type = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_surfaceColor, _surfaceColor.withOpacity(0.85)],
          ),
          border: Border.all(color: Colors.black, width: 2.5),
        ),
        child: TextField(
          controller: controller,
          keyboardType: type,
          cursorColor: _accentColor,
          style: TextStyle(color: _textPrimary, fontSize: 14, letterSpacing: 0.2),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: TextStyle(color: _textSecondary, fontSize: 11.5, letterSpacing: 0.6),
            floatingLabelBehavior: FloatingLabelBehavior.auto,
            contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 6, right: 4),
              child: Icon(icon, color: _accentColor, size: 16),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 0),
            filled: true,
            fillColor: Colors.transparent,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: _accentColor.withOpacity(0.7), width: 1.4),
            ),
          ),
        ),
      ),
    );
  }

  // ========== DROPDOWN CUSTOM ==========
  Widget _buildRoleDropdown({
    required String value,
    required ValueChanged<String?> onChanged,
    required String hintLabel,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_surfaceColor, _surfaceColor.withOpacity(0.85)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black, width: 2.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _roleBadgeColor(value).withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(_roleIcon(value), color: _roleBadgeColor(value), size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                dropdownColor: _cardColor,
                icon: Icon(Icons.keyboard_arrow_down_rounded, color: _textSecondary),
                style: TextStyle(color: _textPrimary, fontSize: 13.5, fontWeight: FontWeight.w600, letterSpacing: 0.4),
                items: roleOptions.map((role) {
                  return DropdownMenuItem(
                    value: role,
                    child: Row(
                      children: [
                        Icon(_roleIcon(role), color: _roleBadgeColor(role), size: 13),
                        const SizedBox(width: 8),
                        Text(role.toUpperCase()),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ========== GLASS CARD ==========


  Widget _buildGlassCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Widget> children,
  }) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, double scale, child) => Opacity(
        opacity: scale.clamp(0, 1),
        child: Transform.scale(scale: 0.96 + (0.04 * scale), child: child),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 22),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.black, width: 2.5),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.55), blurRadius: 16, offset: const Offset(0, 8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [_accentColor.withOpacity(0.10), Colors.transparent],
                  ),
                  border: Border(bottom: BorderSide(color: _borderColor, width: 1)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _accentColor.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _accentColor.withOpacity(0.3), width: 1),
                      ),
                      child: Icon(icon, color: _accentColor, size: 18),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              color: _textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Rajdhani',
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(
                              color: _textSecondary,
                              fontSize: 10.5,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _accentColor,
                        boxShadow: [BoxShadow(color: _accentColor.withOpacity(0.7), blurRadius: 6)],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ========== ACTION BUTTON ==========
  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_accentColor, _accentSoft],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(color: _glowColor.withOpacity(0.38), blurRadius: 16, offset: const Offset(0, 6)),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onPressed,
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, size: 17, color: Colors.white),
                        const SizedBox(width: 9),
                        Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                            fontSize: 13,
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

  // ========== USER ITEM ==========
  Widget _buildUserItem(Map user, int index) {
    final String username = (user['username'] ?? '-').toString();
    final String role = (user['role'] ?? '-').toString();
    final String expired = (user['expiredDate'] ?? '-').toString();
    final String initial = username.isNotEmpty ? username[0].toUpperCase() : '?';
    final Color roleColor = _roleBadgeColor(role);

    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 200 + (index * 50)),
      curve: Curves.easeOutCubic,
      builder: (context, double scale, child) => Opacity(
        opacity: scale.clamp(0, 1),
        child: Transform.translate(offset: Offset(0, (1 - scale) * 10), child: child),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: _surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black, width: 2.5),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [_accentColor.withOpacity(0.25), _accentSoft.withOpacity(0.1)],
                  ),
                  border: Border.all(color: _accentColor.withOpacity(0.45), width: 1.4),
                ),
                child: Center(
                  child: Text(
                    initial,
                    style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600, fontSize: 14.5),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: roleColor.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: roleColor.withOpacity(0.35), width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_roleIcon(role), size: 9.5, color: roleColor),
                              const SizedBox(width: 4),
                              Text(
                                role.toUpperCase(),
                                style: TextStyle(color: roleColor, fontSize: 9.5, fontWeight: FontWeight.bold, letterSpacing: 0.4),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.access_time_rounded, size: 11, color: _textSecondary.withOpacity(0.7)),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            expired,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: _textSecondary, fontSize: 10.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _errorRed.withOpacity(0.08),
                  border: Border.all(color: _errorRed.withOpacity(0.4)),
                ),
                child: IconButton(
                  icon: Icon(Icons.delete_outline_rounded, color: _errorRed, size: 18),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => Dialog(
                        backgroundColor: Colors.transparent,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
                          decoration: BoxDecoration(
                            color: _cardColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _accentColor.withOpacity(0.5), width: 1.2),
                            boxShadow: [
                              BoxShadow(color: _errorRed.withOpacity(0.15), blurRadius: 24),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _errorRed.withOpacity(0.12),
                                  border: Border.all(color: _errorRed.withOpacity(0.4)),
                                ),
                                child: Icon(Icons.warning_amber_rounded, color: _errorRed, size: 24),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                "KONFIRMASI HAPUS",
                                style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 14, fontFamily: 'Rajdhani', letterSpacing: 0.8),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                "Hapus user \"$username\" secara permanen? Tindakan ini tidak dapat dibatalkan.",
                                textAlign: TextAlign.center,
                                style: TextStyle(color: _textSecondary, fontSize: 12.5, height: 1.4),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(
                                    child: SizedBox(
                                      height: 44,
                                      child: OutlinedButton(
                                        onPressed: () => Navigator.pop(context, false),
                                        style: OutlinedButton.styleFrom(
                                          side: BorderSide(color: _borderColor),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        ),
                                        child: Text("Batal", style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w600)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: SizedBox(
                                      height: 44,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(colors: [_errorRed, _accentSoft]),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: TextButton(
                                          onPressed: () => Navigator.pop(context, true),
                                          style: TextButton.styleFrom(
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                          child: const Text("Hapus", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                    if (confirm == true) {
                      deleteController.text = username;
                      _deleteUser();
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ========== PAGINATION ==========
  Widget _buildPagination() {
    return Column(
      children: [
        Container(
          height: 1,
          margin: const EdgeInsets.only(bottom: 16),
          color: _borderColor,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildPageNavButton(
              icon: Icons.chevron_left_rounded,
              onTap: currentPage > 1 ? () => setState(() => currentPage--) : null,
            ),
            Expanded(
              child: Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(totalPages, (index) {
                    final page = index + 1;
                    final isActive = currentPage == page;
                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => setState(() => currentPage = page),
                        borderRadius: BorderRadius.circular(10),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: isActive
                                ? LinearGradient(colors: [_accentColor, _accentSoft])
                                : null,
                            color: isActive ? null : Colors.transparent,
                            border: Border.all(color: isActive ? Colors.transparent : _borderColor, width: 1),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: isActive
                                ? [BoxShadow(color: _glowColor.withOpacity(0.4), blurRadius: 10)]
                                : [],
                          ),
                          child: Text(
                            "$page",
                            style: TextStyle(
                              color: isActive ? Colors.white : _textSecondary,
                              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
            _buildPageNavButton(
              icon: Icons.chevron_right_rounded,
              onTap: currentPage < totalPages ? () => setState(() => currentPage++) : null,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          "Halaman $currentPage dari $totalPages • ${filteredList.length} user",
          style: TextStyle(color: _textSecondary.withOpacity(0.7), fontSize: 10.5, letterSpacing: 0.3),
        ),
      ],
    );
  }

  Widget _buildPageNavButton({required IconData icon, required VoidCallback? onTap}) {
    final bool enabled = onTap != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.black, width: 2.5),
          ),
          child: Icon(icon, size: 18, color: enabled ? _textPrimary : _textSecondary.withOpacity(0.3)),
        ),
      ),
    );
  }


  int get _statTotal => fullUserList.length;
  int get _statExpired {
    final now = DateTime.now();
    int n = 0;
    for (final u in fullUserList) {
      try {
        final exp = '${u['expiredDate'] ?? ''}';
        if (exp.isEmpty || exp.toUpperCase().contains('PERMANENT') || exp.startsWith('2099')) continue;
        final d = DateTime.tryParse(exp);
        if (d != null && d.isBefore(now)) n++;
      } catch (_) {}
    }
    return n;
  }
  int get _statAktif => (_statTotal - _statExpired).clamp(0, _statTotal);
  int get _statCreated => fullUserList.length;
  /// Penghasilan dihitung dari akun yang sudah dibuat (list harga role)
  int get _earningsFromList {
    int sum = 0;
    for (final u in fullUserList) {
      final r = '${u['role'] ?? 'fullup'}'.toLowerCase().trim();
      final exp = '${u['expiredDate'] ?? ''}';
      final perm = u['permanent'] == true ||
          exp.toUpperCase().contains('PERMANENT') ||
          exp.startsWith('2099');
      sum += _priceFor(role: r, permanent: perm, days: 1);
    }
    return sum;
  }
  int get _accFromList {
    int n = 0;
    for (final u in fullUserList) {
      final exp = '${u['expiredDate'] ?? ''}';
      final perm = u['permanent'] == true ||
          exp.toUpperCase().contains('PERMANENT') ||
          exp.startsWith('2099');
      if (perm) n++;
    }
    return n;
  }
  int get _soldFromList => (fullUserList.length - _accFromList).clamp(0, fullUserList.length);

  // ========== BUILD — AKSES JUALAN (sama semua role) ==========
  @override
  Widget build(BuildContext context) {
    final totalUsers = fullUserList.length;
    final roleLabel = widget.role.toUpperCase();

    return Scaffold(
      backgroundColor: AppBackground.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.arrow_back_ios_new_rounded, color: _textPrimary, size: 20),
                        tooltip: 'Kembali ke Dashboard',
                        onPressed: () {
                          if (widget.onBack != null) {
                            widget.onBack!();
                          } else if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          }
                        },
                      ),
                      const Expanded(
                        child: Text(
                          'AKSES JUALAN',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1.2),
                        ),
                      ),
                      const SizedBox(width: 48), // balance dengan tombol back
                    ],
                  ),
                  Text(
                    '${widget.username} · $roleLabel',
                    style: TextStyle(color: _textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: _surfaceColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black26),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: _tabBtn('BUAT', Icons.person_add_alt_1, 0)),
                        Expanded(child: _tabBtn('UP ROLE', Icons.trending_up, 1)),
                        Expanded(child: _tabBtn('HISTORY', Icons.history, 2)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _mainTab == 0
                  ? _buildBuatTab(totalUsers)
                  : (_mainTab == 1 ? _buildUpRoleTab() : _buildHistoryTab()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabBtn(String label, IconData icon, int index) {
    final sel = _mainTab == index;
    return GestureDetector(
      onTap: () => setState(() => _mainTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: sel ? _cardColor : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: sel ? Border.all(color: const Color(0xFF3B82F6).withOpacity(0.35), width: 1) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: sel ? _accentColor : _textSecondary),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: sel ? _textPrimary : _textSecondary, fontWeight: FontWeight.w800, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildBuatTab(int totalUsers) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      children: [
        // Owner Insights ikut scroll (tidak sticky)
        _statsRow(),
        const SizedBox(height: 12),
        // Penghasilan
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF3B82F6), borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.payments_outlined, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  const Text('PENGHASILAN JUALAN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                  const Spacer(),
                  Text('$_statCreated akun', style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11)),
                ],
              ),
              const SizedBox(height: 8),
              Text('Rp ${_fmtRp(_earningsFromList > 0 ? _earningsFromList : _earningsRp)}', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text('Dari akun yang sudah dibuat (ACC + fullup auto)', style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11)),
              const SizedBox(height: 6),
              Text('ACC ${_accFromList > 0 ? _accFromList : _accCount} · Fullup ${_soldFromList > 0 ? _soldFromList : _memberSold}', style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 10)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _sec('ROLE TARGET'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black26),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: roleOptions.contains(newUserRole) ? newUserRole : roleOptions.first,
              isExpanded: true,
              items: roleOptions.map((r) => DropdownMenuItem(value: r, child: Text(r.toUpperCase()))).toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  newUserRole = v;
                  selectedRole = v;
                  final rr = v.toLowerCase().trim();
                  if (rr != 'fullup' && rr != 'member') {
                    durationMode = 'permanent';
                  }
                });
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        _sec('DATA BUYER'),
        const SizedBox(height: 8),
        _field('Username buyer', createUsernameController),
        const SizedBox(height: 8),
        _field('Password buyer', createPasswordController, obscure: true),
        const SizedBox(height: 8),
        _field('Telegram buyer (@username)', createTelegramController),
        const SizedBox(height: 12),
        _sec('DURASI'),
        const SizedBox(height: 8),
        // Harian/mingguan/bulanan HANYA untuk fullup. Reseller→kingz = permanent only.
        Builder(builder: (context) {
          final r = newUserRole.toLowerCase().trim();
          final timedOk = r == 'fullup' || r == 'member';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _durChip('permanent', 'PERMANENT'),
                  if (timedOk) ...[1, 5, 7, 14, 30].map((d) => _dayChip(d)),
                ],
              ),
              if (!timedOk) ...[
                const SizedBox(height: 6),
                Text(
                  'Role ${newUserRole.toUpperCase()} hanya PERMANENT',
                  style: TextStyle(color: _textSecondary, fontSize: 11),
                ),
              ],
              if (timedOk && durationMode != 'permanent') ...[
                const SizedBox(height: 8),
                Text(
                  '$durationDays hari · estimasi Rp ${_fmtRp(_priceFor(role: newUserRole, permanent: false, days: durationDays))}',
                  style: TextStyle(color: _textSecondary, fontSize: 12),
                ),
              ],
            ],
          );
        }),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: isLoading ? null : () {
              // sync role
              selectedRole = newUserRole;
              _createAccount();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: Text(
              isLoading
                  ? 'MEMPROSES...'
                  : 'BUAT ${newUserRole.toUpperCase()} (${durationMode == 'permanent' ? 'PERMANENT' : '$durationDays HARI'})',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _sec('HAPUS USER'),
        const SizedBox(height: 8),
        _field('Target username', deleteController),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton(
            onPressed: isLoading ? null : _confirmDeleteUser,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF3B82F6),
              side: const BorderSide(color: Color(0xFF3B82F6)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('DELETE ACCOUNT', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(height: 20),
        _sec('DAFTAR AKUN'),
        const SizedBox(height: 8),
        if (fullUserList.isEmpty)
          Text('Belum ada akun yang kamu buat', style: TextStyle(color: _textSecondary))
        else
          ...fullUserList.take(20).map((u) {
            final name = '${u['username'] ?? '-'}';
            final r = '${u['role'] ?? 'fullup'}';
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _surfaceColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.black12),
              ),
              child: Row(
                children: [
                  Icon(Icons.person, size: 16, color: _accentColor),
                  const SizedBox(width: 8),
                  Expanded(child: Text(name, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w700))),
                  Text(r.toUpperCase(), style: TextStyle(color: _textSecondary, fontSize: 11)),
                ],
              ),
            );
          }),
      ],
    );
  }


  Widget _buildHistoryTab() {
    final list = fullUserList; // hanya yang dia create (sudah di-filter)
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      children: [
        _sec('LOG CREATE'),
        const SizedBox(height: 8),
        Text(
          'Akun yang pernah kamu buat',
          style: TextStyle(color: _textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          Text('Belum ada riwayat create', style: TextStyle(color: _textSecondary))
        else
          ...list.map((u) {
            final name = '${u['username'] ?? '-'}';
            final r = '${u['role'] ?? 'fullup'}';
            final exp = (u['permanent'] == true || '${u['expiredDate'] ?? ''}'.startsWith('2099')) ? 'PERMANENT' : '${u['expiredDate'] ?? '-'}';
            final created = '${u['createdAt'] ?? '-'}';
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: _surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.25)),
              ),
              child: Row(
                children: [
                  Icon(Icons.person, size: 18, color: const Color(0xFF3B82F6)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w800)),
                        Text('$r · exp $exp', style: TextStyle(color: _textSecondary, fontSize: 11)),
                        if (created != '-')
                          Text(created, style: TextStyle(color: _textSecondary.withOpacity(0.7), fontSize: 10)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Color(0xFF3B82F6), size: 20),
                    onPressed: () {
                      deleteController.text = name;
                      _confirmDeleteUser();
                    },
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildUpRoleTab() {
    // Langsung tampil di tab (tidak alihkan ke halaman lain)
    return RoleUpgradePage(
      currentRole: widget.role,
      username: widget.username,
      sessionKey: sessionKey,
      embedded: true,
    );
  }

  Widget _sec(String t) => Row(
        children: [
          Container(width: 3, height: 14, color: const Color(0xFF3B82F6)),
          const SizedBox(width: 8),
          Text(t, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 0.6)),
        ],
      );

  Widget _field(String hint, TextEditingController c, {bool obscure = false}) {
    return TextField(
      controller: c,
      obscureText: obscure,
      style: TextStyle(color: _textPrimary, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: _textSecondary.withOpacity(0.7)),
        filled: true,
        fillColor: _surfaceColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.black26)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.black26)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _accentColor)),
      ),
    );
  }

  Widget _durChip(String mode, String label) {
    final sel = durationMode == mode;
    return GestureDetector(
      onTap: () => setState(() {
        durationMode = mode;
        if (mode == 'permanent') durationDays = 1;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? _accentColor.withOpacity(0.18) : _surfaceColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: sel ? _accentColor : Colors.black26),
        ),
        child: Text(label, style: TextStyle(color: sel ? _accentColor : _textPrimary, fontWeight: FontWeight.w800, fontSize: 11)),
      ),
    );
  }

  Widget _dayChip(int d) {
    final sel = durationMode != 'permanent' && durationDays == d;
    return GestureDetector(
      onTap: () => setState(() {
        durationMode = 'harian';
        durationDays = d;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? _accentColor.withOpacity(0.18) : _surfaceColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: sel ? _accentColor : Colors.black26),
        ),
        child: Text('$d HARI', style: TextStyle(color: sel ? _accentColor : _textPrimary, fontWeight: FontWeight.w800, fontSize: 11)),
      ),
    );
  }


  Widget _statsRow() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _neoBox(color: _comic ? Colors.white : _surfaceColor, radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights, size: 16, color: _accentColor),
              const SizedBox(width: 6),
              Text('OWNER INSIGHTS', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 0.5)),
              const Spacer(),
              Text('${_statTotal == 0 ? 0 : ((_statAktif * 100) ~/ (_statTotal == 0 ? 1 : _statTotal))}% aktif', style: TextStyle(color: const Color(0xFF22C55E), fontSize: 11, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _statBox('$_statTotal', 'TOTAL', _accentColor)),
              const SizedBox(width: 6),
              Expanded(child: _statBox('$_statAktif', 'AKTIF', const Color(0xFF22C55E))),
              const SizedBox(width: 6),
              Expanded(child: _statBox('$_statCreated', 'CREATED', const Color(0xFFF59E0B))),
              const SizedBox(width: 6),
              Expanded(child: _statBox('$_statExpired', 'EXPIRED', const Color(0xFFEF4444))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBox(String value, String label, Color c) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: _comic
          ? BoxDecoration(
              color: c.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF0A0A0A), width: 2),
              boxShadow: NeoBrutal.hardShadow(dx: 3, dy: 3),
            )
          : BoxDecoration(
              color: c.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: c.withOpacity(0.35)),
            ),
      child: Column(
        children: [
          Text(value, style: TextStyle(color: c, fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: _textSecondary, fontSize: 9, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  String _fmtRp(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    createUsernameController.dispose();
    createPasswordController.dispose();
    createTelegramController.dispose();
    createDayController.dispose();
    deleteController.dispose();
    editUsernameController.dispose();
    editDayController.dispose();
    super.dispose();
  }
}