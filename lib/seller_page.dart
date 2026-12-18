import 'dart:ui';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'theme_manager.dart';
import 'app_background.dart';
import 'api.dart';
import 'role_upgrade_page.dart';
import 'comic_style.dart';

class SellerPage extends StatefulWidget {
  final String keyToken;
  final String role;

  final VoidCallback? onBack;

  const SellerPage({super.key, required this.keyToken, this.role = 'reseller', this.onBack});

  @override
  State<SellerPage> createState() => _SellerPageState();
}

class _SellerPageState extends State<SellerPage> with SingleTickerProviderStateMixin {
  List<dynamic> fullUserList = [];
  List<dynamic> filteredList = [];

  // fullup < reseller < partner < tk < owner < moderator < kingz < pemula
  List<String> get roleOptions {
    final r = widget.role.toLowerCase().trim();
    if (r == 'reseller' || r == 'seller') return ['fullup'];
    if (r == 'partner') return ['reseller', 'fullup'];
    if (r == 'tk') return ['partner', 'reseller', 'fullup'];
    if (r == 'owner') return ['tk', 'partner', 'reseller', 'fullup'];
    if (r == 'moderator') return ['owner', 'tk', 'partner', 'reseller', 'fullup'];
    if (r == 'kingz') return ['moderator', 'owner', 'tk', 'partner', 'reseller', 'fullup'];
    if (r == 'pemula' || r == 'developer') {
      return ['kingz', 'moderator', 'owner', 'tk', 'partner', 'reseller', 'fullup'];
    }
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
  String durationMode = 'harian';
  int durationDays = 1;
  /// custom = fullup hari | permanent = fullup permanent (QR + ACC)
  String accountKind = 'custom'; // custom | permanent
  Uint8List? _buktiBytes;
  String? _buktiName;
  bool _submittingStoran = false;
  static const String _gopayNumber = '089502634869';
  static const String _danaNumber = '083845994258';
  /// 0 = BUAT, 1 = UP ROLE
  int _mainTab = 0;
  int _earningsRp = 0;
  int _accCount = 0;
  int _memberSold = 0;
  int _pendingCount = 0;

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

  final editUsernameController = TextEditingController();
  final editDayController = TextEditingController();

  bool isLoading = false;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // ========== TEMA ==========
  bool get _comic => AppTheme.instance.isComic3d;
  Color get _bgDark => AppTheme.instance.bg;
  Color get _cardColor => AppTheme.instance.card;
  Color get _surfaceColor => AppTheme.instance.surface;
  Color get _accentColor => AppTheme.instance.accent;
  Color get _accentSoft => AppTheme.instance.accentSoft;
  final Color _accentDim = const Color(0xFF8B7500);
  Color get _textPrimary => AppTheme.instance.textPrimary;
  Color get _textSecondary => AppTheme.instance.textSecondary;
  Color get _borderColor => AppTheme.instance.border;
  Color get _glowColor => AppTheme.instance.accent;
  final Color _successGreen = const Color(0xFF22C55E);

  /// Neo-brutal card saat Comic 3D: lapisan hitam solid offset 4px
  BoxDecoration _neoBox({Color? color, double radius = 14, Color? borderColor}) {
    if (_comic) {
      return NeoBrutal.card(
        color: color ?? Colors.white,
        radius: radius,
        borderWidth: 2.5,
        accentEdge: borderColor != null && borderColor != const Color(0xFF0A0A0A),
      );
    }
    return BoxDecoration(
      color: color ?? _cardColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? _borderColor, width: 1.2),
    );
  }

  LinearGradient get _accentGradient => LinearGradient(
        colors: [_accentColor, _accentSoft, _accentDim],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fetchUsers();
    _loadEarnings();
  }

  Future<void> _loadEarnings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final k = 'seller_earn_${widget.keyToken}';
      if (!mounted) return;
      setState(() {
        _earningsRp = prefs.getInt('${k}_rp') ?? 0;
        _accCount = prefs.getInt('${k}_acc') ?? 0;
        _memberSold = prefs.getInt('${k}_sold') ?? 0;
        _pendingCount = prefs.getInt('${k}_pending') ?? 0;
      });
    } catch (_) {}
  }

  Future<void> _addEarnings(int amount, {bool isPermanent = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final k = 'seller_earn_${widget.keyToken}';
      _earningsRp += amount;
      if (isPermanent) {
        _accCount += 1;
      } else {
        _memberSold += 1;
      }
      await prefs.setInt('${k}_rp', _earningsRp);
      await prefs.setInt('${k}_acc', _accCount);
      await prefs.setInt('${k}_sold', _memberSold);
      await prefs.setInt('${k}_pending', _pendingCount);
      if (mounted) setState(() {});
    } catch (_) {}
  }


  @override
  void dispose() {
    _fadeController.dispose();
    createUsernameController.dispose();
    createPasswordController.dispose();
    createTelegramController.dispose();
    createDayController.dispose();
    editUsernameController.dispose();
    editDayController.dispose();
    super.dispose();
  }

  Future<void> _fetchUsers() async {
    setState(() => isLoading = true);
    try {
      final res = await http.get(
        Uri.parse('${Api.api}/listUsers?key=${widget.keyToken}'),
      );
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['authorized'] == true) {
        final all = List<dynamic>.from(data['users'] ?? []);
        // seller: hanya akun yang dia create (kalau username tidak ada di widget, pakai filter createdBy dari key via list)
        fullUserList = all; // listUsers API biasanya sudah scoped; tetap filter createdBy bila ada
        try {
          fullUserList = all.where((u) {
            final by = '${u['createdBy'] ?? ''}';
            return by.isNotEmpty; // tampilkan yang punya creator; server listUsers reseller scoped
          }).toList();
        } catch (_) {
          fullUserList = all;
        }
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


  Future<String> _myUsername() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('username') ?? 'seller';
    } catch (_) {
      return 'seller';
    }
  }


  Future<bool> _hasStoranCredit({required String creditType}) async {
    try {
      final res = await http.get(
        Uri.parse('${Api.api}/storan/status?key=${widget.keyToken}&creditType=$creditType'),
      );
      final data = jsonDecode(res.body);
      return data['hasCredit'] == true || data['approved'] == true || data['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _pickBukti() async {
    try {
      final x = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 55,
        maxWidth: 1280,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (bytes.length > 12 * 1024 * 1024) {
        _alert('Bukti', 'Maksimal 12MB');
        return;
      }
      setState(() {
        _buktiBytes = bytes;
        _buktiName = x.name;
      });
    } catch (_) {
      _alert('Bukti', 'Gagal pilih foto');
    }
  }

  Future<bool> _submitStoranInline({required String targetRole, required String creditType}) async {
    if (_buktiBytes == null) {
      _alert('Bukti', 'Pilih foto bukti transfer dulu');
      return false;
    }
    setState(() => _submittingStoran = true);
    try {
      final b64 = base64Encode(_buktiBytes!);
      final res = await http
          .post(
            Uri.parse('${Api.api}/storan/submit'),
            headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
            body: jsonEncode({
              'key': widget.keyToken,
              'username': '', // server isi dari key
              'targetRole': targetRole,
              'amount': creditType == 'permanent' ? 5000 : 0,
              'buktiBase64': b64,
              'buktiName': _buktiName ?? 'bukti.jpg',
              'storanType': creditType,
              'durationType': creditType == 'permanent' ? 'permanent' : 'daily',
            }),
          )
          .timeout(const Duration(seconds: 90));
      final data = jsonDecode(res.body);
      if (data['ok'] == true || data['submitted'] == true || data['success'] == true) {
        _alert('Storan', creditType == 'permanent'
            ? 'Bukti terkirim. Tunggu ACC — setelah ACC bisa create 1x akun permanent.'
            : 'Bukti terkirim.');
        return true;
      }
      _alert('Storan', data['message']?.toString() ?? 'Gagal kirim bukti');
      return false;
    } catch (e) {
      _alert('Error', 'Gagal upload bukti / server');
      return false;
    } finally {
      if (mounted) setState(() => _submittingStoran = false);
    }
  }

  Future<void> _createAccount() async {
    final u = createUsernameController.text.trim();
    final p = createPasswordController.text.trim();
    if (u.isEmpty || p.isEmpty) {
      _alert('Peringatan', 'Username & password wajib diisi.');
      return;
    }
    if (accountKind == 'custom') {
      if (durationDays < 1 || durationDays > 30) {
        _alert('Peringatan', 'Durasi custom 1–30 hari.');
        return;
      }
      if (_buktiBytes == null) {
        _alert('Bukti', 'Upload foto bukti (wajib).');
        return;
      }
    }

    setState(() => isLoading = true);
    try {
      if (accountKind == 'permanent') {
        // Permanent = fullup, wajib kredit ACC (TF 5rb)
        final has = await _hasStoranCredit(creditType: 'permanent');
        if (!has) {
          if (_buktiBytes == null) {
            _alert('Storan', 'Permanent: transfer Rp 5.000 lewat QR/GoPay/DANA, upload bukti, tunggu ACC. Setelah ACC bisa create 1 akun.');
            setState(() => isLoading = false);
            return;
          }
          final ok = await _submitStoranInline(targetRole: 'fullup', creditType: 'permanent');
          setState(() => isLoading = false);
          if (ok) {
            _alert('Menunggu ACC', 'Setelah di-ACC, tekan BUAT lagi buat bikin akun (1x per ACC).');
          }
          return;
        }
        // punya kredit → create fullup permanent
        final res = await http.get(Uri.parse(
          "${Api.api}/createAccount?key=${widget.keyToken}&newUser=$u&pass=$p&day=permanent&role=fullup&durationType=permanent&telegram=${Uri.encodeComponent(createTelegramController.text.trim())}"));
        final data = jsonDecode(res.body);
        if (data['created'] == true) {
          await _addEarnings(_priceFor(role: 'fullup', permanent: true, days: 30), isPermanent: true);
          _alert('Sukses', "Akun '${data['user']?['username'] ?? u}' FULLUP PERMANENT dibuat.\nKredit ACC dipakai. Mau bikin lagi? Storan dulu ya.");
          createUsernameController.clear();
          createPasswordController.clear();
          createTelegramController.clear();
          _buktiBytes = null;
          _buktiName = null;
          _fetchUsers();
        } else if (data['needStoran'] == true) {
          _alert('Storan', data['message']?.toString() ?? 'Kredit habis / belum ACC. Storan dulu.');
        } else {
          _alert('Gagal', data['message'] ?? 'Gagal membuat akun.');
        }
      } else {
        // Custom hari → role fullup (ex-member), bukti wajib, auto create
        final role = selectedRole == 'fullup' || roleOptions.contains('fullup') ? 'fullup' : selectedRole;
        // upload bukti timed (opsional server) lalu create
        await _submitStoranInline(targetRole: role, creditType: 'timed');
        final res = await http.get(Uri.parse(
          "${Api.api}/createAccount?key=${widget.keyToken}&newUser=$u&pass=$p&day=$durationDays&role=$role&durationType=daily&telegram=${Uri.encodeComponent(createTelegramController.text.trim())}"));
        final data = jsonDecode(res.body);
        if (data['created'] == true) {
          final exp = data['user']?['expiredDate'] ?? '$durationDays hari';
          await _addEarnings(_priceFor(role: 'fullup', permanent: false, days: durationDays), isPermanent: false);
          _alert('Sukses', "Akun '${data['user']?['username'] ?? u}' dibuat.\nDurasi: $exp");
          createUsernameController.clear();
          createPasswordController.clear();
          createTelegramController.clear();
          _buktiBytes = null;
          _buktiName = null;
          durationDays = 1;
          _fetchUsers();
        } else if (data['needStoran'] == true) {
          // kalau server masih minta credit timed, coba create tanpa (auto)
          _alert('Info', data['message']?.toString() ?? 'Server minta ACC timed. Coba lagi setelah ACC.');
        } else {
          _alert('Gagal', data['message'] ?? 'Gagal membuat akun.');
        }
      }
    } catch (_) {
      _alert('Error', 'Server down / koneksi gagal.');
    }
    if (mounted) setState(() => isLoading = false);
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
      final res = await http.get(Uri.parse(
          "${Api.api}/editUser?key=${widget.keyToken}&username=$u&addDays=$d"));
      final data = jsonDecode(res.body);

      if (data['edited'] == true) {
        _alert("Sukses", "✅ Durasi berhasil diperbarui.");
        editUsernameController.clear();
        editDayController.clear();
        _fetchUsers();
      } else {
        _alert("Gagal", "❌ ${data['message'] ?? 'Gagal mengubah durasi.'}");
      }
    } catch (e) {
      _alert("Error", "❌ Koneksi error: $e");
    }
    setState(() => isLoading = false);
  }

  // ===================== ALERT (diperbarui dengan warna emas) =====================
  Future<void> _alert(String title, String message) async {
    final bool isSuccess = title.toLowerCase().contains('sukses');
    await showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (_) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_cardColor, _bgDark],
              ),
              border: Border.all(
                color: (isSuccess ? _successGreen : _accentColor).withOpacity(0.35),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isSuccess ? _successGreen : _accentColor).withOpacity(0.18),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.6),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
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
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isSuccess
                          ? [_successGreen.withOpacity(0.25), Colors.transparent]
                          : [_accentColor.withOpacity(0.28), Colors.transparent],
                    ),
                    border: Border.all(
                      color: (isSuccess ? _successGreen : _accentColor).withOpacity(0.5),
                      width: 1.4,
                    ),
                  ),
                  child: Icon(
                    isSuccess ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                    color: isSuccess ? _successGreen : _accentColor,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _textPrimary,
                    fontFamily: 'Rajdhani',
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 1,
                  width: 40,
                  color: _borderColor,
                ),
                const SizedBox(height: 14),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _textSecondary, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: isSuccess
                          ? LinearGradient(
                              colors: [_successGreen.withOpacity(0.9), _successGreen.withOpacity(0.6)])
                          : _accentGradient,
                      boxShadow: [
                        BoxShadow(
                          color: (isSuccess ? _successGreen : _glowColor).withOpacity(0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.pop(context),
                        child: Center(
                          child: Text(
                            "MENGERTI",
                            style: TextStyle(
                              color: _textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                              letterSpacing: 1.4,
                            ),
                          ),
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

  // ===================== INPUT FIELD (diperbarui dengan emas) =====================
  Widget _buildInput({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType type = TextInputType.text,
    String hint = "",
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 7),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 11,
                  decoration: BoxDecoration(
                    color: _accentColor.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 11,
                    fontFamily: 'Rajdhani',
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              controller: controller,
              keyboardType: type,
              style: TextStyle(
                color: _textPrimary,
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.3,
              ),
              cursorColor: _accentColor,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: _textSecondary.withOpacity(0.45), fontSize: 12.5),
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 4, right: 2),
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: _accentColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: _accentColor.withOpacity(0.25), width: 0.8),
                    ),
                    child: Icon(icon, color: _accentColor, size: 15),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                filled: true,
                fillColor: _surfaceColor,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide(color: _borderColor, width: 1),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide(color: _borderColor, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide(color: _accentColor.withOpacity(0.8), width: 1.4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===================== GLASS CARD (diperbarui dengan emas) =====================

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
    required IconData icon,
    required List<Widget> children,
    String? badge,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_cardColor, _bgDark.withOpacity(0.96)],
                ),
                border: Border.all(color: _borderColor, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.55),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                  BoxShadow(
                    color: _accentColor.withOpacity(0.04),
                    blurRadius: 40,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _accentColor.withOpacity(0.13),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: _accentColor.withOpacity(0.3), width: 1),
                          boxShadow: [
                            BoxShadow(
                              color: _accentColor.withOpacity(0.15),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Icon(icon, color: _accentColor, size: 18),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: _textPrimary,
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Rajdhani',
                            letterSpacing: 1.3,
                          ),
                        ),
                      ),
                      if (badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: _surfaceColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _borderColor),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              color: _textSecondary,
                              fontSize: 9.5,
                              fontFamily: 'Rajdhani',
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 1),
                    child: Row(
                      children: [
                        Container(height: 1, width: 22, color: _accentColor.withOpacity(0.4)),
                        Expanded(child: Container(height: 1, color: _borderColor.withOpacity(0.6))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  ...children,
                ],
              ),
            ),
            // Aksen sudut kanan-atas (emas)
            Positioned(
              top: -30,
              right: -30,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [_accentColor.withOpacity(0.07), Colors.transparent],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===================== USER ITEM (diperbarui dengan emas) =====================
  Widget _buildUserItem(Map user, int index) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 200 + (index * 50)),
      curve: Curves.easeOutCubic,
      builder: (context, double scale, child) => Opacity(
        opacity: scale.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.92 + (0.08 * scale), child: child),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: _surfaceColor,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: _borderColor),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_accentColor.withOpacity(0.22), _accentColor.withOpacity(0.05)],
                ),
                shape: BoxShape.circle,
                border: Border.all(color: _accentColor.withOpacity(0.4)),
              ),
              child: Icon(Icons.person, color: _accentColor, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user['username'],
                    style: TextStyle(
                      color: _textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                      letterSpacing: 0.2,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.badge_outlined, size: 11, color: _textSecondary.withOpacity(0.7)),
                      const SizedBox(width: 4),
                      Text(
                        user['role'].toString().toUpperCase(),
                        style: TextStyle(
                          color: _textSecondary,
                          fontSize: 10.5,
                          fontFamily: 'Rajdhani',
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(width: 3, height: 3, decoration: BoxDecoration(color: _borderColor, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Icon(Icons.schedule, size: 11, color: _textSecondary.withOpacity(0.7)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          "${user['expiredDate']}",
                          style: TextStyle(
                            color: _textSecondary,
                            fontSize: 10.5,
                            fontFamily: 'Rajdhani',
                            letterSpacing: 0.4,
                          ),
                          overflow: TextOverflow.ellipsis,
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
                color: _accentColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _accentColor.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(color: _accentColor, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    "MEMBER",
                    style: TextStyle(color: _accentColor, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===================== PAGINATION (diperbarui dengan emas) =====================
  Widget _buildPagination() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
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
              borderRadius: BorderRadius.circular(9),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: isActive ? _accentColor : _borderColor, width: 1),
                  borderRadius: BorderRadius.circular(9),
                  gradient: isActive
                      ? LinearGradient(colors: [_accentColor.withOpacity(0.18), _accentColor.withOpacity(0.05)])
                      : null,
                  color: isActive ? null : _surfaceColor,
                  boxShadow: isActive
                      ? [BoxShadow(color: _accentColor.withOpacity(0.25), blurRadius: 8)]
                      : [],
                ),
                child: Text(
                  "$page",
                  style: TextStyle(
                    color: isActive ? _accentColor : _textSecondary,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12.5,
                    fontFamily: 'Rajdhani',
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalMembers = fullUserList.length;
    final roleLabel = widget.role.toUpperCase();

    return Scaffold(
      backgroundColor: AppBackground.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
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
                      Expanded(
                        child: Text(
                          'AKSES JUALAN',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    roleLabel,
                    style: TextStyle(color: _textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  // BUAT | UP ROLE | HISTORY — neo saat Comic 3D
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: _neoBox(color: _comic ? Colors.white : _surfaceColor, radius: 12),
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
            const SizedBox(height: 12),
            Expanded(
              child: _mainTab == 0 ? _buildBuatTab(totalMembers) : (_mainTab == 1 ? _buildUpRoleTab() : _buildHistoryTab()),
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
          border: sel ? Border.all(color: _accentColor.withOpacity(0.5)) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: sel ? _accentColor : _textSecondary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: sel ? _textPrimary : _textSecondary,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBuatTab(int totalMembers) {
    final est = _priceFor(role: 'fullup', permanent: accountKind == 'permanent', days: durationDays);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        // Penghasilan jualan — neo solid black offset 4px saat Comic 3D
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _comic
              ? BoxDecoration(
                  color: const Color(0xFF3B82F6),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
                  boxShadow: NeoBrutal.hardShadow(dx: 4, dy: 4),
                )
              : BoxDecoration(
                  color: const Color(0xFF3B82F6),
                  borderRadius: BorderRadius.circular(14),
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.payments_outlined, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  const Text('PENGHASILAN JUALAN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 0.6)),
                  const Spacer(),
                  Text('$totalMembers akun', style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Rp ${_fmtRp(_earningsRp)}',
                style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              Text(
                'Dari akun yang sudah dibuat (ACC + fullup auto)',
                style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11),
              ),
              const SizedBox(height: 6),
              Text(
                'Created $_memberSold · ACC $_accCount · pending $_pendingCount',
                style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 10),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _sectionLabel('JENIS AKUN'),
        const SizedBox(height: 8),
        _accountKindTile(
          selected: accountKind == 'custom',
          title: 'Fullup (custom hari)',
          subtitle: 'Custom 1–30 hari · foto bukti · auto create',
          price: 'Rp 2rb–30rb',
          onTap: () => setState(() {
            accountKind = 'custom';
            durationMode = 'harian';
            selectedRole = 'fullup';
          }),
        ),
        const SizedBox(height: 8),
        _accountKindTile(
          selected: accountKind == 'permanent',
          title: 'Fullup permanent',
          subtitle: 'Foto bukti + TF Rp 5.000 · ACC wajib (1x / ACC)',
          price: 'Rp 30.000',
          onTap: () => setState(() {
            accountKind = 'permanent';
            durationMode = 'permanent';
            selectedRole = 'fullup';
          }),
        ),
        const SizedBox(height: 16),
        _sectionLabel('DATA BUYER'),
        const SizedBox(height: 8),
        _simpleField('Username buyer', createUsernameController),
        const SizedBox(height: 8),
        _simpleField('Password buyer', createPasswordController, obscure: true),
        const SizedBox(height: 8),
        _simpleField('Telegram buyer (@username)', createTelegramController),
        if (accountKind == 'custom') ...[
          const SizedBox(height: 10),
          Text('Durasi custom (1–30 hari)', style: TextStyle(color: _textSecondary, fontSize: 11)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [1, 5, 7, 14, 30].map((d) {
              final sel = durationDays == d;
              return GestureDetector(
                onTap: () => setState(() => durationDays = d),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? _accentColor.withOpacity(0.18) : _surfaceColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: sel ? _accentColor : _borderColor),
                  ),
                  child: Text('$d HARI', style: TextStyle(color: sel ? _accentColor : _textPrimary, fontWeight: FontWeight.w800, fontSize: 11)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _borderColor),
            ),
            child: Text(
              '$durationDays hari · estimasi Rp ${_fmtRp(est)}',
              style: TextStyle(color: _textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        if (accountKind == 'permanent') ...[
          const SizedBox(height: 12),
          _sectionLabel('TRANSFER Rp 5.000'),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/images/qris_storan.png',
              height: 180,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                height: 100,
                alignment: Alignment.center,
                color: _surfaceColor,
                child: Text('QR tidak ada', style: TextStyle(color: _textSecondary)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _walletRow('GoPay', _gopayNumber),
          const SizedBox(height: 6),
          _walletRow('DANA', _danaNumber),
        ],
        const SizedBox(height: 14),
        _sectionLabel('FOTO BUKTI (WAJIB)'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickBukti,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _borderColor),
            ),
            child: Column(
              children: [
                Icon(Icons.photo_library_outlined, color: _accentColor, size: 26),
                const SizedBox(height: 6),
                Text(
                  _buktiBytes == null ? 'PILIH FOTO DARI GALERI' : (_buktiName ?? 'Bukti dipilih'),
                  style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w700, fontSize: 12),
                ),
                if (_buktiBytes != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(_buktiBytes!, height: 110, fit: BoxFit.cover),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: (isLoading || _submittingStoran) ? null : _createAccount,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: Text(
              isLoading
                  ? 'MEMPROSES...'
                  : (accountKind == 'permanent'
                      ? 'BUAT FULLUP PERMANENT'
                      : 'BUAT FULLUP ($durationDays HARI)'),
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 0.5),
            ),
          ),
        ),
        const SizedBox(height: 20),
        // List singkat akun
        _sectionLabel('DAFTAR AKUN'),
        const SizedBox(height: 8),
        if (isLoading && fullUserList.isEmpty)
          const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
        else if (fullUserList.isEmpty)
          Text('Belum ada akun', style: TextStyle(color: _textSecondary))
        else
          ...fullUserList.take(15).map((u) {
            final name = '${u['username'] ?? '-'}';
            final r = '${u['role'] ?? 'fullup'}';
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _surfaceColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _borderColor),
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
    final list = fullUserList;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      children: [
        _sectionLabel('LOG CREATE'),
        const SizedBox(height: 8),
        Text('Akun yang pernah kamu buat', style: TextStyle(color: _textSecondary, fontSize: 12)),
        const SizedBox(height: 12),
        if (list.isEmpty)
          Text('Belum ada riwayat create', style: TextStyle(color: _textSecondary))
        else
          ...list.map((u) {
            final name = '${u['username'] ?? '-'}';
            final r = '${u['role'] ?? 'fullup'}';
            final exp = (u['permanent'] == true) ? 'PERMANENT' : '${u['expiredDate'] ?? '-'}';
            return ListTile(
              leading: Icon(Icons.person, color: _accentColor),
              title: Text(name, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w700)),
              subtitle: Text('$r · $exp', style: TextStyle(color: _textSecondary, fontSize: 11)),
            );
          }),
      ],
    );
  }

Widget _buildUpRoleTab() {
    return RoleUpgradePage(
      currentRole: widget.role,
      username: '',
      sessionKey: widget.keyToken,
      embedded: true,
    );
  }

  Widget _sectionLabel(String t) => Row(
        children: [
          Container(width: 3, height: 14, color: const Color(0xFF3B82F6)),
          const SizedBox(width: 8),
          Text(t, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 0.6)),
        ],
      );

  Widget _simpleField(String hint, TextEditingController c, {bool obscure = false}) {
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
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _borderColor)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _borderColor)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _accentColor)),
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

  Widget _accountKindTile({
    required bool selected,
    required String title,
    required String subtitle,
    required String price,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? _accentColor.withOpacity(0.12) : _surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? _accentColor : _borderColor, width: selected ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: selected ? _accentColor : _textSecondary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(color: _textSecondary, fontSize: 11)),
                ],
              ),
            ),
            Text(price, style: TextStyle(color: _accentColor, fontWeight: FontWeight.w800, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _walletRow(String brand, String number) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        children: [
          Icon(Icons.account_balance_wallet, color: _accentColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(brand, style: TextStyle(color: _textSecondary, fontSize: 11, fontWeight: FontWeight.w700)),
                Text(number, style: TextStyle(color: _textPrimary, fontSize: 14, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.copy, color: _accentColor, size: 18),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: number));
              _alert('Disalin', '$brand: $number');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
  }) {
    final bool disabled = onPressed == null;
    return Container(
      height: 52,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: disabled
            ? LinearGradient(colors: [_accentColor.withOpacity(0.4), _accentSoft.withOpacity(0.4)])
            : _accentGradient,
        borderRadius: BorderRadius.circular(15),
        boxShadow: disabled
            ? []
            : [
                BoxShadow(color: _glowColor.withOpacity(0.38), blurRadius: 16, offset: const Offset(0, 6)),
                BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 2)),
              ],
        border: Border.all(color: Colors.white.withOpacity(0.06), width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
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
                      Icon(icon, color: _textPrimary, size: 17),
                      const SizedBox(width: 9),
                      Text(
                        label,
                        style: TextStyle(
                          color: _textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: _surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _borderColor),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _accentColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: _accentColor, size: 17),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                color: _textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.bold,
                fontFamily: 'Rajdhani',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(color: _textSecondary, fontSize: 9.5),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}