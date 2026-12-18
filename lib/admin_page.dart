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

class AdminPage extends StatefulWidget {
  final String sessionKey;
  final String role;

  const AdminPage({super.key, required this.sessionKey, this.role = 'admin'});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  late String sessionKey;
  List<dynamic> fullUserList = [];
  List<dynamic> filteredList = [];

  // Hanya founder, developer, creator yang bisa create VIP
  bool get canCreateVip {
    return ['founder', 'developer', 'creator'].contains(widget.role.toLowerCase());
  }

  List<String> get roleOptions {
    if (canCreateVip) {
      return ['vip', 'reseller', 'member'];
    }
    return ['reseller', 'member'];
  }

  String selectedRole = 'fullup';

  int currentPage = 1;
  int itemsPerPage = 25;

  final deleteController = TextEditingController();
  final createUsernameController = TextEditingController();
  final createPasswordController = TextEditingController();
  final createDayController = TextEditingController();
  String newUserRole = 'fullup';
  /// permanent | harian | mingguan | bulanan
  String durationMode = 'harian';
  int durationDays = 1;
  bool isLoading = false;

  // ========== TEMA HITAM PREMIUM (EMAS) ==========
  Color get _bgDark => AppTheme.instance.bg;
  Color get _cardColor => AppTheme.instance.card;
  Color get _surfaceColor => AppTheme.instance.surface;
  Color get _accentColor => AppTheme.instance.accent;
  final Color _accentSoft = const Color(0xFF7CC7FF);
  final Color _accentDim = const Color(0xFF1A73E8); // Emas gelap
  Color get _textPrimary => AppTheme.instance.textPrimary;
  Color get _textSecondary => AppTheme.instance.textSecondary;
  final Color _borderColor = const Color(0xFF2A2A2A);
  final Color _glowColor = const Color(0xFF4DA3FF);
  final Color _errorRed = const Color(0xFF1E88E5);
  final Color _successGreen = const Color(0xFF22C55E);

  LinearGradient get _accentGradient => LinearGradient(
        colors: [_accentColor, _accentSoft, _accentDim],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  @override
  void initState() {
    super.initState();
    sessionKey = widget.sessionKey;
    selectedRole = roleOptions.first;
    _fetchUsers();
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
        fullUserList = data['users'] ?? [];
        _filterAndPaginate();
      } else {
        _alert("⚠️ Error", data['message'] ?? 'Tidak diizinkan melihat daftar user.');
      }
    } catch (_) {
      _alert("🌐 Error", "Gagal memuat user list.");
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

  Future<void> _deleteUser() async {
    final username = deleteController.text.trim();
    if (username.isEmpty) {
      _alert("⚠️ Error", "Masukkan username yang ingin dihapus.");
      return;
    }

    setState(() => isLoading = true);
    try {
      final res = await http.get(
        Uri.parse('${Api.api}/deleteUser?key=$sessionKey&username=$username'),
      );
      final data = jsonDecode(res.body);
      if (data['deleted'] == true) {
        _alert("✅ Berhasil", "User '${data['user']['username']}' telah dihapus.");
        deleteController.clear();
        _fetchUsers();
      } else {
        _alert("❌ Gagal", data['message'] ?? 'Gagal menghapus user.');
      }
    } catch (_) {
      _alert("🌐 Error", "Tidak dapat menghubungi server.");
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
            username: 'seller',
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
            username: 'seller',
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
    final username = createUsernameController.text.trim();
    final password = createPasswordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      _alert("⚠️ Error", "Username & password wajib diisi.");
      return;
    }

    // Validasi hari untuk mode timed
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

      final url = Uri.parse(
        '${Api.api}/userAdd?key=$sessionKey'
        '&username=${Uri.encodeComponent(username)}'
        '&password=${Uri.encodeComponent(password)}'
        '&day=$dayParam'
        '&role=$newUserRole'
        '&durationType=$typeParam',
      );
      final res = await http.get(url);
      final data = jsonDecode(res.body);

      if (data['created'] == true) {
        final exp = data['user']?['expiredDate'] ?? (durationMode == 'permanent' ? 'PERMANENT' : '$durationDays hari');
        _alert("✅ Sukses", "Akun '${data['user']?['username'] ?? username}' dibuat.\nDurasi: $exp");
        createUsernameController.clear();
        createPasswordController.clear();
        createDayController.clear();
        newUserRole = 'fullup';
        durationMode = 'harian';
        durationDays = 1;
        _fetchUsers();
      } else if (data['needStoran'] == true) {
        _alert('Storan', data['message']?.toString() ?? 'Wajib storan untuk permanent.');
      } else {
        _alert("❌ Gagal", data['message'] ?? 'Gagal membuat akun.');
      }
    } catch (_) {
      _alert("🌐 Error", "Server Down.");
    }
    setState(() => isLoading = false);
  }

  void _alert(String title, String message) {
    final bool isSuccess = title.contains('✅');
    final bool isError = title.contains('❌') || title.contains('⚠️') || title.contains('🌐');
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
                  title.replaceAll(RegExp(r'[✅❌⚠️🌐]'), '').trim().toUpperCase(),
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
                      gradient: _accentGradient,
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

  Widget _buildInput({
    required String label,
    required TextEditingController controller,
    required dynamic icon,
    TextInputType type = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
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
              // Header strip dengan gradient emas tipis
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
                            "Admin Control Panel",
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

  Widget _buildUserItem(Map user, int index) {
    final String username = (user['username'] ?? '-').toString();
    final String role = (user['role'] ?? '-').toString();
    final String expired = (user['expiredDate'] ?? '-').toString();
    final String parent = (user['parent'] ?? 'SYSTEM').toString();
    final String initial = username.isNotEmpty ? username[0].toUpperCase() : '?';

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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Avatar bulat dengan inisial + ring emas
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
                            color: _accentColor.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _accentColor.withOpacity(0.35), width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FaIcon(FontAwesomeIcons.userTag, size: 9.5, color: _accentColor),
                              const SizedBox(width: 4),
                              Text(
                                role.toUpperCase(),
                                style: TextStyle(color: _accentColor, fontSize: 9.5, fontWeight: FontWeight.bold, letterSpacing: 0.4),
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
                    const SizedBox(height: 2),
                    Text(
                      "Parent: $parent",
                      style: TextStyle(color: _textSecondary.withOpacity(0.6), fontSize: 10),
                    ),
                  ],
                ),
              ),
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
                                          gradient: LinearGradient(colors: [_errorRed, _errorRed.withOpacity(0.7)]),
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

  Widget _buildPagination() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(totalPages, (index) {
        final page = index + 1;
        final isActive = currentPage == page;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => setState(() => currentPage = page),
            borderRadius: BorderRadius.circular(8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: isActive ? _accentColor : _borderColor, width: 1),
                borderRadius: BorderRadius.circular(8),
                color: isActive ? _accentColor.withOpacity(0.1) : Colors.transparent,
                boxShadow: isActive ? [BoxShadow(color: _accentColor.withOpacity(0.3), blurRadius: 8)] : [],
              ),
              child: Text(
                "$page",
                style: TextStyle(
                  color: isActive ? _accentColor : _textSecondary,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }


  Widget _faOrIcon(dynamic icon, {double? size, Color? color}) {
    if (icon is IconData) return Icon(icon, size: size, color: color);
    return FaIcon(icon, size: size, color: color);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppBackground.bg,
      appBar: AppBar(
        title: Text(
          "ADMIN PANEL",
          style: TextStyle(
            color: _textPrimary,
            fontFamily: 'Rajdhani',
            fontWeight: FontWeight.bold,
            fontSize: 18,
            letterSpacing: 1.5,
            shadows: [Shadow(color: _glowColor.withOpacity(0.4), blurRadius: 8)],
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: _accentColor),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.transparent, _accentColor, Colors.transparent]),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          // Background pattern karbon
          const Positioned.fill(child: AppBackground(child: SizedBox.expand())),

          // Glass overlay atas dengan gradien emas
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 200,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [_accentColor.withOpacity(0.06), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Header icon dengan glow emas
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: _accentGradient,
                      boxShadow: [BoxShadow(color: _glowColor.withOpacity(0.5), blurRadius: 20)],
                    ),
                    child: Icon(Icons.admin_panel_settings, color: _textPrimary, size: 42),
                  ),
                  const SizedBox(height: 10),
                  ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [_textPrimary, _accentColor],
                    ).createShader(bounds),
                    child: Text(
                      "ADMIN DASHBOARD",
                      style: TextStyle(
                        color: _textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Rajdhani',
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: _surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.black, width: 2.5),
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
                          "MANAGEMENT PANEL",
                          style: TextStyle(color: _accentColor, fontSize: 10, fontFamily: 'Rajdhani', letterSpacing: 1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),

                  // SECTION 1: DELETE USER
                  _buildGlassCard(
                    title: "DELETE USER",
                    icon: FontAwesomeIcons.userSlash,
                    children: [
                      _buildInput(
                        label: "Target Username",
                        controller: deleteController,
                        icon: FontAwesomeIcons.user,
                      ),
                      const SizedBox(height: 10),
                      Container(
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: _accentGradient,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [BoxShadow(color: _glowColor.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))],
                        ),
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _deleteUser,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: isLoading
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.delete_forever, size: 18, color: Colors.white),
                                    SizedBox(width: 8),
                                    Text(
                                      "DELETE ACCOUNT",
                                      style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1, color: Colors.white),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),

                  // SECTION 2: CREATE ACCOUNT
                  _buildGlassCard(
                    title: "CREATE ACCOUNT",
                    icon: FontAwesomeIcons.userPlus,
                    children: [
                      _buildInput(
                        label: "Username",
                        controller: createUsernameController,
                        icon: FontAwesomeIcons.user,
                      ),
                      _buildInput(
                        label: "Password",
                        controller: createPasswordController,
                        icon: FontAwesomeIcons.lock,
                      ),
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
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: _surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.black, width: 2.5),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: newUserRole,
                            dropdownColor: _cardColor,
                            style: TextStyle(color: _textPrimary, fontSize: 13),
                            icon: Icon(Icons.keyboard_arrow_down_rounded, color: _accentColor),
                            items: roleOptions.map((role) {
                              return DropdownMenuItem(
                                value: role,
                                child: Row(
                                  children: [
                                    FaIcon(FontAwesomeIcons.userTag, color: _accentColor, size: 12),
                                    const SizedBox(width: 8),
                                    Text(role.toUpperCase()),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (val) => setState(() => newUserRole = val ?? 'fullup'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: _accentGradient,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [BoxShadow(color: _glowColor.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))],
                        ),
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _createAccount,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: isLoading
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text(
                                  "CREATE ACCOUNT",
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1),
                                ),
                        ),
                      ),
                    ],
                  ),

                  // SECTION 3: USER LIST
                  _buildGlassCard(
                    title: "USER MANAGEMENT",
                    icon: FontAwesomeIcons.users,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: _surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.black, width: 2.5),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedRole,
                            dropdownColor: _cardColor,
                            style: TextStyle(color: _textPrimary, fontSize: 13),
                            icon: Icon(Icons.keyboard_arrow_down_rounded, color: _accentColor),
                            items: roleOptions.map((role) {
                              return DropdownMenuItem(
                                value: role,
                                child: Row(
                                  children: [
                                    FaIcon(FontAwesomeIcons.userTag, color: _accentColor, size: 12),
                                    const SizedBox(width: 8),
                                    Text(role.toUpperCase()),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                selectedRole = val;
                                _filterAndPaginate();
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      isLoading
                          ? Center(
                              child: Column(
                                children: [
                                  SizedBox(
                                    width: 32,
                                    height: 32,
                                    child: CircularProgressIndicator(strokeWidth: 2.4, color: _accentColor),
                                  ),
                                  const SizedBox(height: 12),
                                  Text("LOADING DATA...", style: TextStyle(color: _textSecondary, fontSize: 12, fontFamily: 'Rajdhani')),
                                ],
                              ),
                            )
                          : Column(
                              children: [
                                ..._getCurrentPageData().asMap().entries.map((entry) => _buildUserItem(entry.value, entry.key)).toList(),
                                const SizedBox(height: 20),
                                if (totalPages > 1) _buildPagination(),
                              ],
                            ),
                    ],
                  ),
                  const SizedBox(height: 30),

                  // Footer security note
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                    decoration: BoxDecoration(
                      color: _surfaceColor.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black.withOpacity(0.6)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shield_outlined, size: 12, color: _textSecondary.withOpacity(0.5)),
                        const SizedBox(width: 6),
                        Text(
                          "© 2026 ADMIN PORTAL • ALL ACTIONS LOGGED",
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
        ],
      ),
    );
  }
}