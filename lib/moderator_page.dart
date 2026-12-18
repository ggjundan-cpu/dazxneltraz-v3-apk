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
import 'role_upgrade_page.dart';

class ModeratorPage extends StatefulWidget {
  final String sessionKey;
  final String username;

  final VoidCallback? onBack;

  const ModeratorPage({
    super.key,
    required this.sessionKey,
    required this.username,
    this.onBack,
  });

  @override
  State<ModeratorPage> createState() => _ModeratorPageState();
}

class _ModeratorPageState extends State<ModeratorPage> with SingleTickerProviderStateMixin {
  late String sessionKey;
  List<dynamic> fullUserList = [];
  List<dynamic> filteredList = [];

  final List<String> roleOptions = ['owner', 'tk', 'partner', 'reseller', 'fullup'];
  String selectedRole = 'fullup';

  int currentPage = 1;
  int itemsPerPage = 25;

  final createUsernameController = TextEditingController();
  final createPasswordController = TextEditingController();
  final createTelegramController = TextEditingController();
  final createDayController = TextEditingController();
  /// permanent | harian | mingguan | bulanan
  String durationMode = 'harian';
  int durationDays = 1;
  final deleteController = TextEditingController();

  String newUserRole = 'fullup';
  bool isLoading = false;
  int _mainTab = 0;
  int _earningsRp = 0;


  // ========== TEMA HITAM PREMIUM (EMAS) ==========
  Color get _bgDark => AppTheme.instance.bg;
  Color get _cardColor => AppTheme.instance.card;
  Color get _surfaceColor => AppTheme.instance.surface;
  final Color _accentColor = const Color(0xFF4DA3FF); // orange
  final Color _accentSoft = const Color(0xFF7CC7FF);
  Color get _textPrimary => AppTheme.instance.textPrimary;
  Color get _textSecondary => AppTheme.instance.textSecondary;
  final Color _borderColor = const Color(0xFF2D2D30);
  final Color _glowColor = const Color(0xFF4DA3FF);
  final Color _successGreen = const Color(0xFF22C55E);
  final Color _errorRed = const Color(0xFFFF3B30); // Merah tua elegan

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  late AnimationController _headerController;
  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;

  @override
  void initState() {
    super.initState();
    sessionKey = widget.sessionKey;
    _fetchUsers();
    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);

    _headerController = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _headerFade = CurvedAnimation(parent: _headerController, curve: Curves.easeOut);
    _headerSlide = Tween<Offset>(begin: const Offset(0, -0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _headerController, curve: Curves.easeOutCubic));
    _headerController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _headerController.dispose();
    createUsernameController.dispose();
    createPasswordController.dispose();
    createTelegramController.dispose();
    createDayController.dispose();
    deleteController.dispose();
    super.dispose();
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
      filteredList = fullUserList
          .where((u) => u['role'] == selectedRole)
          .toList();
    });
  }

  List<dynamic> _getCurrentPageData() {
    final start = (currentPage - 1) * itemsPerPage;
    final end = (start + itemsPerPage);
    return filteredList.sublist(
      start,
      end > filteredList.length ? filteredList.length : end,
    );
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
            role: 'admin',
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
            role: 'admin',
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
      final roleLow = selectedRole.toLowerCase().trim();
      if (roleLow != 'fullup' && roleLow != 'member' && durationMode != 'permanent') {
        _alert('Durasi', 'Role ${selectedRole.toUpperCase()} hanya boleh PERMANENT.');
        return;
      }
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

  void _alert(String title, String message) {
    final bool isSuccess = title == "Sukses";
    final bool isError = title == "Error";
    final Color statusColor = isSuccess ? _successGreen : (isError ? _errorRed : _accentColor);
    final IconData statusIcon = isSuccess
        ? Icons.check_circle_rounded
        : isError
            ? Icons.error_rounded
            : Icons.info_rounded;

    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.72),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.92, end: 1),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          builder: (context, scaleVal, child) => Transform.scale(scale: scaleVal, child: child),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _borderColor, width: 1),
              boxShadow: [
                BoxShadow(
                  color: statusColor.withOpacity(0.18),
                  blurRadius: 30,
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: statusColor.withOpacity(0.12),
                    border: Border.all(color: statusColor.withOpacity(0.5), width: 1.4),
                  ),
                  child: Icon(statusIcon, color: statusColor, size: 28),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Rajdhani',
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _textSecondary, fontSize: 13.5, height: 1.5),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _surfaceColor,
                      foregroundColor: _textPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: statusColor.withOpacity(0.45), width: 1),
                      ),
                    ),
                    child: Text(
                      "MENGERTI",
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        fontSize: 12.5,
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

  Widget _buildInput({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType type = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: type,
        cursorColor: _accentColor,
        style: TextStyle(color: _textPrimary, fontSize: 14.5, letterSpacing: 0.2),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: _textSecondary, fontSize: 11.5, letterSpacing: 0.8, fontWeight: FontWeight.w500),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 4, right: 2),
            child: Icon(icon, color: _textSecondary, size: 16),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 38),
          filled: true,
          fillColor: _surfaceColor,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: _borderColor, width: 1),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: _borderColor, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: _accentColor.withOpacity(0.85), width: 1.4),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownShell({required String label, required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              label,
              style: TextStyle(color: _textSecondary, fontSize: 10.5, letterSpacing: 0.8, fontWeight: FontWeight.w600),
            ),
          ),
          child,
        ],
      ),
    );
  }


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
            Icon(icon, size: 14, color: sel ? Colors.black : _accentColor),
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
    required IconData icon,
    required List<Widget> children,
  }) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, double scale, child) => Opacity(
        opacity: scale.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.96 + (0.04 * scale), child: child),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 22),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _borderColor, width: 1),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.45), blurRadius: 18, offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _accentColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: _accentColor.withOpacity(0.35), width: 1),
                    ),
                    child: Icon(icon, color: _accentColor, size: 19),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: _textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Rajdhani',
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(color: _textSecondary, fontSize: 11, letterSpacing: 0.2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: _borderColor, height: 1, thickness: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserItem(Map user, int index) {
    final String uname = (user['username'] ?? '-').toString();
    final String initial = uname.isNotEmpty ? uname[0].toUpperCase() : '?';

    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 220 + (index * 40)),
      curve: Curves.easeOutCubic,
      builder: (context, double t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, (1 - t) * 10), child: child),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _borderColor),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _accentColor.withOpacity(0.12),
                border: Border.all(color: _accentColor.withOpacity(0.35)),
              ),
              child: Text(
                initial,
                style: TextStyle(color: _accentColor, fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    uname,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600, fontSize: 14.5),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.schedule, size: 12, color: _textSecondary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          "Exp: ${user['expiredDate']}",
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: _textSecondary, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: _accentColor.withOpacity(0.10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _accentColor.withOpacity(0.30)),
              ),
              child: Text(
                user['role'].toString().toUpperCase(),
                style: TextStyle(color: _accentColor, fontSize: 9.5, fontWeight: FontWeight.bold, letterSpacing: 0.4),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  barrierColor: Colors.black.withOpacity(0.72),
                  builder: (_) => Dialog(
                    backgroundColor: Colors.transparent,
                    insetPadding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
                      decoration: BoxDecoration(
                        color: _cardColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _borderColor, width: 1),
                        boxShadow: [
                          BoxShadow(color: _accentColor.withOpacity(0.15), blurRadius: 26),
                          BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 20, offset: const Offset(0, 10)),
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
                              color: _accentColor.withOpacity(0.12),
                              border: Border.all(color: _accentColor.withOpacity(0.5), width: 1.3),
                            ),
                            child: Icon(Icons.delete_outline_rounded, color: _accentColor, size: 24),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            "Hapus User?",
                            style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Rajdhani'),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Akun \"$uname\" akan dihapus secara permanen dan tidak dapat dikembalikan.",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _textSecondary, fontSize: 12.5, height: 1.5),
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
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                                    ),
                                    child: Text("Batal", style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w600)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: SizedBox(
                                  height: 44,
                                  child: ElevatedButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _accentColor,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                                    ),
                                    child: const Text("Hapus", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
                  deleteController.text = uname;
                  _confirmDeleteUser();
                }
              },
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _borderColor, width: 1),
                ),
                child: Icon(Icons.delete_outline_rounded, color: _textSecondary, size: 17),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPagination() {
    if (totalPages <= 1) return const SizedBox.shrink();

    return Column(
      children: [
        Container(height: 1, color: _borderColor, margin: const EdgeInsets.only(bottom: 16)),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildPageNavButton(
              icon: Icons.chevron_left_rounded,
              enabled: currentPage > 1,
              onTap: () => setState(() => currentPage--),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(totalPages, (index) {
                      final page = index + 1;
                      final isActive = currentPage == page;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => setState(() => currentPage = page),
                            borderRadius: BorderRadius.circular(9),
                            child: Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                border: Border.all(color: isActive ? _accentColor : _borderColor, width: 1),
                                borderRadius: BorderRadius.circular(9),
                                color: isActive ? _accentColor.withOpacity(0.12) : Colors.transparent,
                              ),
                              child: Text(
                                "$page",
                                style: TextStyle(
                                  color: isActive ? _accentColor : _textSecondary,
                                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
            _buildPageNavButton(
              icon: Icons.chevron_right_rounded,
              enabled: currentPage < totalPages,
              onTap: () => setState(() => currentPage++),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          "Halaman $currentPage dari $totalPages • ${filteredList.length} pengguna",
          style: TextStyle(color: _textSecondary, fontSize: 10.5, letterSpacing: 0.3),
        ),
      ],
    );
  }

  Widget _buildPageNavButton({required IconData icon, required bool enabled, required VoidCallback onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: _borderColor),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 18, color: enabled ? _textPrimary : _textSecondary.withOpacity(0.35)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalUsers = fullUserList.length;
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
                      const SizedBox(width: 48),
                    ],
                  ),
                  Text('${widget.username} · MODERATOR', style: TextStyle(color: _textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: _surfaceColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.black26)),
                    child: Row(children: [
                      Expanded(child: _jualTab('BUAT', Icons.person_add_alt_1, 0)),
                      Expanded(child: _jualTab('UP ROLE', Icons.trending_up, 1)),
                      Expanded(child: _jualTab('HISTORY', Icons.history, 2)),
                    ]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(child: _mainTab == 0 ? _jualBuat(totalUsers) : (_mainTab == 1 ? _jualUp() : _jualHistory())),
          ],
        ),
      ),
    );
  }

  Widget _jualTab(String label, IconData icon, int index) {
    final sel = _mainTab == index;
    return GestureDetector(
      onTap: () => setState(() => _mainTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: sel ? _cardColor : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: sel ? Border.all(color: _accentColor.withOpacity(0.5)) : null,
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 16, color: sel ? _accentColor : _textSecondary),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: sel ? _textPrimary : _textSecondary, fontWeight: FontWeight.w800, fontSize: 13)),
        ]),
      ),
    );
  }

  Widget _jualBuat(int totalUsers) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF3B82F6), borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('PENGHASILAN JUALAN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(height: 8),
            Text('Rp $_earningsRp', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
            Text('$totalUsers akun', style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11)),
          ]),
        ),
        const SizedBox(height: 16),
        Text('ROLE TARGET', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: _surfaceColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.black26)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: roleOptions.contains(selectedRole) ? selectedRole : roleOptions.first,
              isExpanded: true,
              items: roleOptions.map((r) => DropdownMenuItem(value: r, child: Text(r.toUpperCase()))).toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  selectedRole = v;
                  final rr = v.toLowerCase().trim();
                  if (rr != 'fullup' && rr != 'member') durationMode = 'permanent';
                });
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(controller: createUsernameController, decoration: InputDecoration(hintText: 'Username buyer', filled: true, fillColor: _surfaceColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        const SizedBox(height: 8),
        TextField(controller: createPasswordController, obscureText: true, decoration: InputDecoration(hintText: 'Password buyer', filled: true, fillColor: _surfaceColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        const SizedBox(height: 12),
        // Harian hanya fullup; role lain permanent only
        Builder(builder: (context) {
          final r = selectedRole.toLowerCase().trim();
          final timedOk = r == 'fullup' || r == 'member';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(spacing: 8, runSpacing: 8, children: [
                ActionChip(label: const Text('PERMANENT'), onPressed: () => setState(() => durationMode = 'permanent')),
                if (timedOk)
                  for (final d in [1, 5, 7, 14, 30])
                    ActionChip(label: Text('$d HARI'), onPressed: () => setState(() { durationMode = 'harian'; durationDays = d; })),
              ]),
              if (!timedOk)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Role ${selectedRole.toUpperCase()} hanya PERMANENT',
                      style: TextStyle(color: _textSecondary, fontSize: 11)),
                ),
            ],
          );
        }),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity, height: 48,
          child: ElevatedButton(
            onPressed: isLoading ? null : _createAccount,
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
            child: Text(isLoading ? 'MEMPROSES...' : 'BUAT ${selectedRole.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ),
      ],
    );
  }

  Widget _jualHistory() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      children: [
        const Text('LOG CREATE', style: TextStyle(fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        if (fullUserList.isEmpty)
          Text('Belum ada riwayat', style: TextStyle(color: _textSecondary))
        else
          ...fullUserList.map((u) => ListTile(
            leading: Icon(Icons.person, color: _accentColor, size: 18),
            title: Text('${u['username'] ?? '-'}', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w700)),
            subtitle: Text('${u['role'] ?? ''}'.toUpperCase(), style: TextStyle(color: _textSecondary, fontSize: 11)),
          )),
      ],
    );
  }

  Widget _jualUp() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        const Text('UPGRADE ROLE', style: TextStyle(fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity, height: 48,
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => RoleUpgradePage(
                currentRole: 'moderator',
                username: widget.username,
                sessionKey: sessionKey,
              )));
            },
            icon: Icon(Icons.trending_up, color: _accentColor),
            label: Text('UP ROLE', style: TextStyle(color: _accentColor, fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }


  Widget _buildStatItem(IconData icon, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: _surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _borderColor),
        ),
        child: Column(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _accentColor.withOpacity(0.35)),
                color: _accentColor.withOpacity(0.08),
              ),
              child: Icon(icon, color: _accentColor, size: 16),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Rajdhani'),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(color: _textSecondary, fontSize: 9.5, letterSpacing: 0.2),
            ),
          ],
        ),
      ),
    );
  }
}