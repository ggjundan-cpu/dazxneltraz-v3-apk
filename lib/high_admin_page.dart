import 'dart:ui';
import 'package:flutter/material.dart';
import 'storan_page.dart';
import 'bukti_buyer_page.dart';
import 'theme_manager.dart';
import 'app_background.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'api.dart';

class HighAdminPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  const HighAdminPage({
    super.key,
    required this.sessionKey,
    required this.username,
    this.role = 'high admin',
  });

  @override
  State<HighAdminPage> createState() => _HighAdminPageState();
}

class _HighAdminPageState extends State<HighAdminPage> with SingleTickerProviderStateMixin {
  late String sessionKey;
  List<dynamic> fullUserList = [];
  List<dynamic> filteredList = [];

  // Hanya founder, developer, creator yang bisa create VIP
  bool get canCreateVip {
    return ['founder', 'developer', 'creator'].contains(widget.role.toLowerCase());
  }

  List<String> get roleOptions {
    // High Admin: di bawah founder — tidak create owner/founder/developer/creator
    return ['moderator', 'partner', 'admin', 'reseller', 'vip', 'member'];
  }

  String selectedRole = 'member';

  int currentPage = 1;
  int itemsPerPage = 25;

  final createUsernameController = TextEditingController();
  final createPasswordController = TextEditingController();
  final createDayController = TextEditingController();
  /// permanent | harian | mingguan | bulanan
  String durationMode = 'harian';
  int durationDays = 1;
  final deleteController = TextEditingController();
  final editUsernameController = TextEditingController();
  final editDayController = TextEditingController();

  String newUserRole = 'member';
  bool isLoading = false;

  // ========== TEMA HITAM PREMIUM (EMAS) ==========
  Color get _bgDark => AppTheme.instance.bg;
  Color get _surfaceColor => AppTheme.instance.surface;
  Color get _cardColor => AppTheme.instance.card;
  final Color _accentColor = const Color(0xFF4DA3FF); // orange
  final Color _accentSoft = const Color(0xFF7CC7FF);
  Color get _textPrimary => AppTheme.instance.textPrimary;
  Color get _textSecondary => AppTheme.instance.textSecondary;
  final Color _borderColor = const Color(0xFF2D2D30);
  final Color _glowColor = const Color(0xFF4DA3FF);
  final Color _errorRed = const Color(0xFFFF3B30); // Merah tua elegan
  final Color _successGreen = const Color(0xFF22C55E);
  final Color _warningOrange = const Color(0xFF4DA3FF); // Oranye tua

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
    _fetchUsers();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
  }

  Future<void> _fetchUsers() async {
    setState(() => isLoading = true);
    try {
      final res = await http.get(
        Uri.parse('${Api.api}/listUsers?key=$sessionKey'),
      );
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['authorized'] == true) {
        fullUserList = data['users'] ?? [];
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

  Future<void> _deleteUser() async {
    final username = deleteController.text.trim();
    if (username.isEmpty) {
      _alert("Peringatan", "Masukkan username yang ingin dihapus.");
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
      final creditType = durationMode == 'permanent' ? 'permanent' : 'timed';
      final durType = durationMode == 'permanent'
          ? null
          : (durationMode == 'mingguan'
              ? 'weekly'
              : (durationMode == 'bulanan' ? 'monthly' : 'daily'));
      if (!await _ensureStoranCredit(newUserRole, creditType: creditType, durationType: durType)) {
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
      final res = await http.get(Uri.parse(
        '${Api.api}/userAdd?key=$sessionKey'
        '&username=${Uri.encodeComponent(u)}'
        '&password=${Uri.encodeComponent(p)}'
        '&day=$dayParam'
        '&role=$newUserRole'
        '&durationType=$typeParam'));
      final data = jsonDecode(res.body);
      if (data['created'] == true) {
        final exp = data['user']?['expiredDate'] ?? (durationMode == 'permanent' ? 'PERMANENT' : '$durationDays hari');
        _alert("Sukses", "Akun '${data['user']?['username'] ?? u}' dibuat.\nDurasi: $exp");
        createUsernameController.clear();
        createPasswordController.clear();
        createDayController.clear();
        durationMode = 'harian';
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
              border: Border.all(color: _borderColor, width: 1),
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
    required dynamic icon,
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
          border: Border.all(color: _borderColor, width: 1),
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
              child: _faOrIcon(icon, color: _accentColor, size: 16),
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
        border: Border.all(color: _borderColor, width: 1),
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

  Widget _durChip(String mode, String label, IconData icon) {
    final sel = durationMode == mode;
    return GestureDetector(
      onTap: () {
        setState(() {
          durationMode = mode;
          if (mode == 'mingguan') durationDays = 7;
          if (mode == 'bulanan') durationDays = 30;
          if (mode == 'harian' && durationDays > 30) durationDays = 30;
          if (mode == 'permanent') durationDays = 1;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: sel ? _accentColor : _surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: sel ? _accentColor : Colors.black, width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _faOrIcon(icon, size: 14, color: sel ? Colors.black : _accentColor),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: sel ? Colors.black : _textPrimary, fontWeight: FontWeight.w800, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassCard({
    required String title,
    required String subtitle,
    required dynamic icon,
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
          border: Border.all(color: _borderColor, width: 1),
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
                      child: _faOrIcon(icon, color: _accentColor, size: 18),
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
    required dynamic icon,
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
                        _faOrIcon(icon, size: 17, color: Colors.white),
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
          border: Border.all(color: _borderColor, width: 1),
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

  Widget _buildPageNavButton({required dynamic icon, required VoidCallback? onTap}) {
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
            border: Border.all(color: _borderColor),
          ),
          child: _faOrIcon(icon, size: 18, color: enabled ? _textPrimary : _textSecondary.withOpacity(0.3)),
        ),
      ),
    );
  }

  // ========== BUILD ==========

  Widget _faOrIcon(dynamic icon, {double? size, Color? color}) {
    if (icon is IconData) return Icon(icon, size: size, color: color);
    return FaIcon(icon, size: size, color: color);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppBackground.bg,
      body: Stack(
        children: [
          // Latar hitam + corak hex/bulet (Streaming Anime style)
          const Positioned.fill(
            child: AppBackground(child: SizedBox.expand()),
          ),
          Positioned(
            top: -80,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [_accentColor.withOpacity(0.10), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 220,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [_accentColor.withOpacity(0.05), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: RefreshIndicator(
              color: _accentColor,
              backgroundColor: _cardColor,
              onRefresh: _fetchUsers,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    TweenAnimationBuilder(
                      tween: Tween<double>(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutBack,
                      builder: (context, double scale, child) => Transform.scale(scale: scale, child: child),
                      child: Container(
                        width: 88,
                        height: 88,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _borderColor, width: 1),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [_accentColor.withOpacity(0.25), Colors.transparent],
                            ),
                            border: Border.all(color: _accentColor.withOpacity(0.6), width: 1.6),
                            boxShadow: [BoxShadow(color: _glowColor.withOpacity(0.45), blurRadius: 24)],
                          ),
                          child: Icon(Icons.workspace_premium, color: _accentColor, size: 40),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    ShaderMask(
                      shaderCallback: (bounds) => LinearGradient(
                        colors: [_textPrimary, _accentColor],
                      ).createShader(bounds),
                      child: Text(
                        "HIGH ADMIN DASHBOARD",
                        style: TextStyle(
                          color: _textPrimary,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Rajdhani',
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Selamat datang, ${widget.username}",
                      style: TextStyle(color: _textSecondary, fontSize: 11.5, letterSpacing: 0.3),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                              color: _successGreen,
                              boxShadow: [BoxShadow(color: _successGreen.withOpacity(0.6), blurRadius: 6)],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "FULL CONTROL PANEL",
                            style: TextStyle(color: _accentColor, fontSize: 10, fontFamily: 'Rajdhani', letterSpacing: 1),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Quick Stats Row
                    Row(
                      children: [
                        _buildStatItem(Icons.people_alt_rounded, "Total Users", "${_toolsCount["Total Users"]}"),
                        const SizedBox(width: 12),
                        _buildStatItem(Icons.engineering_rounded, "Roles", "${_toolsCount["Active Roles"]}"),
                        const SizedBox(width: 12),
                        _buildStatItem(Icons.security_rounded, "Access", "High Admin"),
                      ],
                    ),
                    const SizedBox(height: 26),

                    _buildSectionLabel("MANAJEMEN AKUN"),
                    const SizedBox(height: 14),

                    // Delete User
                    _buildGlassCard(
                      title: "DELETE USER",
                      subtitle: "Hapus akun pengguna secara permanen",
                      icon: FontAwesomeIcons.userSlash,
                      children: [
                        _buildInput(
                          label: "TARGET USERNAME",
                          controller: deleteController,
                          icon: FontAwesomeIcons.user,
                        ),
                        const SizedBox(height: 6),
                        _buildActionButton(
                          label: "DELETE ACCOUNT",
                          icon: Icons.delete_forever_rounded,
                          onPressed: isLoading ? null : _deleteUser,
                        ),
                      ],
                    ),

                    // Create Account
                    _buildGlassCard(
                      title: "CREATE ACCOUNT",
                      subtitle: "Buat akun baru beserta role & durasi akses",
                      icon: FontAwesomeIcons.userPlus,
                      children: [
                        _buildInput(label: "USERNAME", controller: createUsernameController, icon: FontAwesomeIcons.user),
                        _buildInput(label: "PASSWORD", controller: createPasswordController, icon: FontAwesomeIcons.lock),
                        Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('TIPE DURASI', style: TextStyle(color: _textSecondary, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _durChip('permanent', 'PERMANENT', Icons.all_inclusive),
                                _durChip('harian', 'HARIAN', Icons.today),
                                _durChip('mingguan', 'MINGGUAN', Icons.date_range),
                                _durChip('bulanan', 'BULANAN', Icons.calendar_month),
                              ],
                            ),
                            if (durationMode != 'permanent') ...[
                              const SizedBox(height: 12),
                              Text(
                                durationMode == 'harian'
                                    ? 'JUMLAH HARI (1–30)'
                                    : (durationMode == 'mingguan' ? 'DURASI TETAP 7 HARI' : 'DURASI TETAP 30 HARI'),
                                style: TextStyle(color: _textSecondary, fontSize: 11, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 6),
                              if (durationMode == 'harian')
                                Row(
                                  children: [
                                    IconButton(
                                      onPressed: () => setState(() => durationDays = (durationDays - 1).clamp(1, 30)),
                                      icon: Icon(Icons.remove_circle_outline, color: _accentColor),
                                    ),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: _surfaceColor,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: _accentColor, width: 2),
                                        ),
                                        child: Text(
                                          '$durationDays HARI',
                                          style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w900, fontSize: 16),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => setState(() => durationDays = (durationDays + 1).clamp(1, 30)),
                                      icon: Icon(Icons.add_circle_outline, color: _accentColor),
                                    ),
                                  ],
                                )
                              else
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _surfaceColor,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: _accentColor, width: 2),
                                  ),
                                  child: Text(
                                    durationMode == 'mingguan' ? '7 HARI (TETAP)' : '30 HARI (TETAP)',
                                    style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w900, fontSize: 16),
                                  ),
                                ),
                              const SizedBox(height: 6),
                              Text(
                                'Upload bukti TF buyer (bukan TF storan). ACC → baru create.',
                                style: TextStyle(color: _textSecondary, fontSize: 11),
                              ),
                            ] else ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _accentColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _accentColor.withOpacity(0.5)),
                                ),
                                child: Text(
                                  'PERMANENT — tidak pernah expired. Wajib STORAN (kredit ACC) sebelum create.',
                                  style: TextStyle(color: _accentColor, fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6, left: 2),
                          child: Text("ROLE PENGGUNA", style: TextStyle(color: _textSecondary, fontSize: 10.5, letterSpacing: 0.8)),
                        ),
                        _buildRoleDropdown(
                          value: newUserRole,
                          hintLabel: "ROLE",
                          onChanged: (val) => setState(() => newUserRole = val ?? 'member'),
                        ),
                        const SizedBox(height: 18),
                        _buildActionButton(
                          label: "CREATE ACCOUNT",
                          icon: Icons.person_add_alt_1_rounded,
                          onPressed: isLoading ? null : _createAccount,
                        ),
                      ],
                    ),

                    // Extend Duration
                    _buildGlassCard(
                      title: "EXTEND DURATION",
                      subtitle: "Tambah masa aktif akun pengguna",
                      icon: FontAwesomeIcons.clock,
                      children: [
                        _buildInput(label: "TARGET USERNAME", controller: editUsernameController, icon: FontAwesomeIcons.userEdit),
                        _buildInput(label: "ADD DAYS", controller: editDayController, icon: FontAwesomeIcons.calendarPlus, type: TextInputType.number),
                        const SizedBox(height: 6),
                        _buildActionButton(
                          label: "ADD DAYS",
                          icon: Icons.update_rounded,
                          onPressed: isLoading ? null : _editUser,
                        ),
                      ],
                    ),

                    const SizedBox(height: 6),
                    _buildSectionLabel("DAFTAR PENGGUNA"),
                    const SizedBox(height: 14),

                    // User List
                    _buildGlassCard(
                      title: "USER LIST",
                      subtitle: "Filter berdasarkan role untuk melihat pengguna",
                      icon: FontAwesomeIcons.users,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6, left: 2),
                          child: Text("FILTER ROLE", style: TextStyle(color: _textSecondary, fontSize: 10.5, letterSpacing: 0.8)),
                        ),
                        _buildRoleDropdown(
                          value: selectedRole,
                          hintLabel: "FILTER",
                          onChanged: (val) {
                            if (val != null) {
                              selectedRole = val;
                              _filterAndPaginate();
                            }
                          },
                        ),
                        const SizedBox(height: 18),
                        isLoading
                            ? Padding(
                                padding: const EdgeInsets.symmetric(vertical: 36),
                                child: Center(
                                  child: Column(
                                    children: [
                                      SizedBox(
                                        width: 30,
                                        height: 30,
                                        child: CircularProgressIndicator(strokeWidth: 2.4, color: _accentColor),
                                      ),
                                      const SizedBox(height: 14),
                                      Text("Memuat data pengguna...", style: TextStyle(color: _textSecondary, fontSize: 11.5)),
                                    ],
                                  ),
                                ),
                              )
                            : filteredList.isEmpty
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 30),
                                      child: Column(
                                        children: [
                                          Container(
                                            width: 64,
                                            height: 64,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: _surfaceColor,
                                              border: Border.all(color: _borderColor),
                                            ),
                                            child: Icon(Icons.person_off_rounded, color: _textSecondary, size: 28),
                                          ),
                                          const SizedBox(height: 14),
                                          Text(
                                            "Tidak ada user dengan role ini",
                                            style: TextStyle(color: _textSecondary, fontSize: 12.5, fontWeight: FontWeight.w500),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            "Coba pilih role lain pada filter di atas",
                                            style: TextStyle(color: _textSecondary.withOpacity(0.6), fontSize: 10.5),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : FadeTransition(
                                    opacity: _fadeAnimation,
                                    child: Column(
                                      children: [
                                        ..._getCurrentPageData().asMap().entries.map((entry) => _buildUserItem(entry.value, entry.key)).toList(),
                                        const SizedBox(height: 16),
                                        if (totalPages > 1) _buildPagination(),
                                      ],
                                    ),
                                  ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Footer
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                      decoration: BoxDecoration(
                        color: _surfaceColor.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _borderColor.withOpacity(0.6)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.shield_outlined, size: 12, color: _textSecondary.withOpacity(0.5)),
                          const SizedBox(width: 6),
                          Text(
                            "© 2026 HIGH ADMIN PORTAL • ALL ACTIONS LOGGED",
                            style: TextStyle(color: _textSecondary.withOpacity(0.5), fontSize: 9, fontFamily: 'Rajdhani', letterSpacing: 1),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Container(
            width: 3,
            height: 14,
            decoration: BoxDecoration(
              color: _accentColor,
              borderRadius: BorderRadius.circular(2),
              boxShadow: [BoxShadow(color: _glowColor.withOpacity(0.5), blurRadius: 6)],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: _textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String label, String value) {
    return Expanded(
      child: TweenAnimationBuilder(
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (context, double scale, child) => Opacity(opacity: scale.clamp(0, 1), child: child),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_surfaceColor, _surfaceColor.withOpacity(0.7)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _borderColor),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _accentColor.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: _faOrIcon(icon, color: _accentColor, size: 18),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Rajdhani'),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(color: _textSecondary, fontSize: 9.5, letterSpacing: 0.2),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    createUsernameController.dispose();
    createPasswordController.dispose();
    createDayController.dispose();
    deleteController.dispose();
    editUsernameController.dispose();
    editDayController.dispose();
    super.dispose();
  }
}