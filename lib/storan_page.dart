import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:gal/gal.dart';
import 'api.dart';
import 'theme_manager.dart';
import 'app_background.dart';
import 'comic_style.dart';

class StoranPrices {
  // fullup → tangan kanan (tk) = 5k | di atas tk sampai kingz = 7k
  static const Map<String, int> map = {
    'member': 5000,
    'fullup': 5000,
    'reseller': 5000,
    'seller': 5000,
    'admin': 5000,
    'partner': 5000,
    'tk': 5000,
    'tangan kanan': 5000,
    'tangan_kanan': 5000,
    'owner': 7000,
    'moderator': 7000,
    'kingz': 7000,
    'pemula': 7000,
    'vip': 7000,
    'high admin': 7000,
    'high_admin': 7000,
    'founder': 7000,
    'developer': 7000,
    'creator': 7000,
  };

  static int forRole(String role) {
    final r = role.toLowerCase().trim();
    return map[r] ?? 5000;
  }
}

class StoranPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;
  final String? targetRole;
  /// permanent = seller bayar | timed = bukti TF buyer→seller
  final String storanType;
  final String? durationType; // daily|weekly|monthly
  /// Data buyer dari form create — auto-create saat ACC
  final String? pendingUsername;
  final String? pendingPassword;
  final String? pendingTelegram;
  final String? pendingDay;

  const StoranPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
    this.targetRole,
    this.storanType = 'permanent',
    this.durationType,
    this.pendingUsername,
    this.pendingPassword,
    this.pendingTelegram,
    this.pendingDay,
  });

  @override
  State<StoranPage> createState() => _StoranPageState();
}

class _StoranPageState extends State<StoranPage> {
  bool get _isTimed => widget.storanType == 'timed';

  static const String danaNumber = '083165984070';
  static const String gopayNumber = '083165984070';
  static const String danaName = 'pastikan nomor benar';
  static const String gopayName = 'pastikan nomor benar';

  // Ikuti AppTheme — teks tetap kontras
  Color get _bg => AppTheme.instance.bg;
  Color get _card => AppTheme.instance.card;
  Color get _surface => AppTheme.instance.surface;
  Color get _orange => AppTheme.instance.accent;
  Color get _orangeSoft => AppTheme.instance.accentSoft;
  Color get _text => AppTheme.instance.textPrimary;
  Color get _muted => AppTheme.instance.textSecondary;
  Color get _border => AppTheme.instance.border;
  Color get _onAccent => AppTheme.instance.iconOnAccent;
  bool get _comic => AppTheme.instance.isComic3d;

  /// Neo hanya Comic 3D; Original: card biasa
  BoxDecoration _neoCard({Color? color, double radius = 14, Color? borderColor, double borderW = 2.5}) {
    if (_comic) {
      return NeoBrutal.card(color: color ?? Colors.white, radius: radius, borderWidth: borderW);
    }
    return BoxDecoration(
      color: color ?? _card,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? _border, width: 1.2),
    );
  }

  final _roles5k = const ['member', 'reseller', 'admin', 'partner', 'owner', 'vip'];
  final _roles7k = const ['moderator', 'high admin'];
  final _roles10k = const ['founder', 'developer', 'creator'];

  late String _selectedRole;
  late bool _roleLocked;
  Uint8List? _buktiBytes;
  String? _buktiName;
  bool _loading = false;
  Map<String, dynamic>? _credit;
  Map<String, dynamic>? _lastRequest;
  Timer? _poll;

  /// Status terakhir yang sudah ditampilkan dialog (biar tidak spam)
  String? _shownDialogKey;
  /// Status dari poll sebelumnya — deteksi perubahan pending→ACC
  String? _prevPollKey;

  @override
  void initState() {
    super.initState();
    final tr = (widget.targetRole ?? '').trim().toLowerCase();
    _selectedRole = tr.isNotEmpty ? tr : 'member';
    _roleLocked = tr.isNotEmpty;
    AppTheme.instance.addListener(_onTheme);
    _checkCredit();
    _poll = Timer.periodic(const Duration(seconds: 6), (_) => _checkCredit(silent: true));
  }

  void _onTheme() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    _poll?.cancel();
    AppTheme.instance.removeListener(_onTheme);
    super.dispose();
  }

  bool get _hasActiveCredit {
    final c = _credit;
    if (c == null) return false;
    return (c['status']?.toString().toLowerCase() == 'approved') && c['used'] != true;
  }

  String get _statusKey {
    if (_hasActiveCredit) return 'acc:${_credit?['storanId'] ?? _credit?['approvedAt'] ?? 'x'}';
    final st = (_lastRequest?['status'] ?? '').toString().toLowerCase();
    final id = _lastRequest?['id'] ?? '';
    if (st == 'pending') return 'pending:$id';
    if (st == 'rejected') return 'rejected:$id';
    if (_credit != null && _credit!['used'] == true) return 'used:${_credit?['usedAt'] ?? 'x'}';
    return 'none';
  }

  Future<void> _checkCredit({bool silent = false}) async {
    try {
      final res = await http
          .get(Uri.parse('${Api.api}/storan/status?key=${Uri.encodeComponent(widget.sessionKey)}&creditType=${widget.storanType}'))
          .timeout(const Duration(seconds: 12));
      final body = res.body.trim();
      if (body.isEmpty || body.startsWith('<!') || body.startsWith('<html')) return;
      final data = jsonDecode(body);
      if (data is! Map || !mounted) return;

      final Map<String, dynamic>? credit =
          data['credit'] is Map ? Map<String, dynamic>.from(data['credit']) : null;
      final Map<String, dynamic>? lastReq =
          data['lastRequest'] is Map ? Map<String, dynamic>.from(data['lastRequest']) : null;

      setState(() {
        _credit = credit;
        _lastRequest = lastReq;
      });

      // Dialog tengah:
      // - Buka halaman: hanya tampilkan jika masih PENDING atau DITOLAK
      // - Saat di halaman: jika status berubah ke ACC → popup ACC
      // - Buka lagi untuk stor ulang → TIDAK muncul ACC lama (ulang dari awal)
      final key = _statusKey;
      final prev = _prevPollKey;
      _prevPollKey = key;

      bool shouldShow = false;
      if (key == 'none' || key.startsWith('used:')) {
        shouldShow = false;
      } else if (key.startsWith('acc:')) {
        // ACC hanya jika baru berubah dari status lain saat user masih di halaman
        // (bukan pas buka ulang untuk stor baru)
        final creditRole = (credit?['targetRole'] ?? '').toString().toLowerCase().trim();
        final selected = _selectedRole.toLowerCase().trim();
        final roleMatch = creditRole.isEmpty || creditRole == selected;
        if (silent && prev != null && prev != key && roleMatch) {
          shouldShow = true; // pending → ACC sementara di halaman
        } else {
          shouldShow = false; // buka ulang / role beda → jangan ganggu
        }
      } else if (key.startsWith('pending:') || key.startsWith('rejected:')) {
        // tampil sekali per id
        shouldShow = (key != _shownDialogKey);
      }

      if (shouldShow && key != _shownDialogKey) {
        _shownDialogKey = key;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showStatusDialog();
        });
      }
    } catch (_) {
      if (!silent) {
        // diam saat poll
      }
    }
  }

  void _showStatusDialog() {
    final hasCredit = _hasActiveCredit;
    final st = (_lastRequest?['status'] ?? '').toString().toLowerCase();

    String title;
    String body;
    IconData icon;
    Color accent;

    if (hasCredit) {
      title = 'STORAN DI-ACC';
      body =
          'Role: ${(_credit!['targetRole'] ?? '-').toString().toUpperCase()}\nTipe: ${widget.storanType.toUpperCase()}\n\nKredit aktif — create 1x lalu habis.\nKembali ke Create Account.';
      icon = Icons.verified_rounded;
      accent = const Color(0xFF22C55E);
    } else if (st == 'rejected') {
      title = 'STORAN DITOLAK';
      body = 'Pengajuan ditolak.\nUpload bukti yang jelas kalau mau di-ACC lagi.';
      icon = Icons.cancel_rounded;
      accent = const Color(0xFFEF4444);
    } else if (st == 'pending') {
      title = 'MENUNGGU ACC';
      body =
          'ID: ${_lastRequest?['id'] ?? '-'}\n\nBukti sudah masuk grup.\nTunggu di acc.\nHalaman ini auto-refresh.';
      icon = Icons.hourglass_top_rounded;
      accent = const Color(0xFFF59E0B);
    } else {
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.75),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
          decoration: _neoCard(
            color: _card,
            radius: 14,
            borderColor: _comic ? const Color(0xFF0A0A0A) : accent.withOpacity(0.45),
            borderW: _comic ? 2.5 : 1.2,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withOpacity(0.15),
                  border: Border.all(color: accent.withOpacity(0.5)),
                ),
                child: Icon(icon, color: accent, size: 30),
              ),
              SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _text,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  letterSpacing: 0.6,
                ),
              ),
              SizedBox(height: 10),
              Text(
                body,
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 13, height: 1.45),
              ),
              SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: Text('MENGERTI', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickBukti() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.photo_library, color: _orange),
              title: Text('Galeri Foto', style: TextStyle(fontWeight: FontWeight.w700, color: _text)),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: Icon(Icons.camera_alt, color: _orange),
              title: Text('Kamera', style: TextStyle(fontWeight: FontWeight.w700, color: _text)),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: Icon(Icons.insert_drive_file, color: _orange),
              title: Text('File / Dokumen', style: TextStyle(fontWeight: FontWeight.w700, color: _text)),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    try {
      final x = await ImagePicker().pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 55,
        maxWidth: 1280,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (bytes.length > 12 * 1024 * 1024) {
        _snack('Maksimal 12MB');
        return;
      }
      setState(() {
        _buktiBytes = bytes;
        _buktiName = x.name;
      });
    } catch (e) {
      _snack('Gagal pilih media');
    }
  }

  Future<void> _submit() async {
    if (_buktiBytes == null) {
      _snack('Upload bukti transfer dulu');
      return;
    }
    setState(() => _loading = true);
    try {
      final bytes = _buktiBytes!;
      final b64 = base64Encode(bytes);
      final res = await http
          .post(
            Uri.parse('${Api.api}/storan/submit'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'key': widget.sessionKey,
              'username': widget.username,
              'targetRole': _selectedRole,
              'amount': widget.storanType == 'timed' ? 0 : StoranPrices.forRole(_selectedRole),
              'buktiBase64': b64,
              'buktiName': _buktiName ?? 'bukti.bin',
              'storanType': widget.storanType,
              'durationType': widget.durationType,
              // Auto-create saat ACC
              if (widget.pendingUsername != null && widget.pendingUsername!.isNotEmpty)
                'newUsername': widget.pendingUsername,
              if (widget.pendingPassword != null && widget.pendingPassword!.isNotEmpty)
                'password': widget.pendingPassword,
              if (widget.pendingTelegram != null && widget.pendingTelegram!.isNotEmpty)
                'telegram': widget.pendingTelegram,
              if (widget.pendingDay != null && widget.pendingDay!.isNotEmpty)
                'day': widget.pendingDay,
            }),
          )
          .timeout(const Duration(seconds: 90));

      final body = res.body.trim();
      if (body.isEmpty || body.startsWith('<!') || body.startsWith('<html')) {
        _snack('Server error. Coba lagi.');
        return;
      }
      Map data;
      try {
        data = jsonDecode(body) as Map;
      } catch (_) {
        _snack('Respon bukan JSON');
        return;
      }
      if (data['ok'] == true) {
        setState(() {
          _credit = null;
          _buktiBytes = null;
          _buktiName = null;
          _lastRequest = {
            'id': data['id'],
            'status': 'pending',
            'targetRole': _selectedRole,
          };
          _shownDialogKey = null; // izinkan dialog pending
          _prevPollKey = null;
        });
        _snack('Bukti terkirim. Menunggu ACC.');
        await _checkCredit(silent: true);
      } else {
        _snack(data['message']?.toString() ?? 'Gagal kirim');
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
        bd = await rootBundle.load('assets/images/qris_storan.png');
        name = 'dazxneltraz_qris.png';
      } catch (_) {
        bd = await rootBundle.load('assets/images/qris_storan.jpg');
        name = 'dazxneltraz_qris.jpg';
      }
      final bytes = bd.buffer.asUint8List();

      // Minta izin akses foto/galeri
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
      _snack('Berhasil disimpan');
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal menyimpan');
    }
  }



  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          m,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: Colors.white,
            fontSize: 13,
          ),
        ),
        backgroundColor: const Color(0xFFFF003C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final amount = StoranPrices.forRole(_selectedRole);
    return AnimatedBuilder(
      animation: AppTheme.instance,
      builder: (context, _) {
    return Scaffold(
      backgroundColor: AppBackground.bg,
      appBar: AppBar(
        backgroundColor: _card,
        elevation: 0,
        iconTheme: IconThemeData(color: _text),
        title: Text(
          _isTimed ? 'STORAN TIMED · BUKTI BUYER' : 'STORAN PERMANENT',
          style: TextStyle(
            color: _text,
            fontWeight: FontWeight.w900,
            fontSize: 18,
            letterSpacing: 1.3,
            fontFamily: 'Rajdhani',
            
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              _shownDialogKey = null;
              _checkCredit();
            },
            icon: Icon(Icons.refresh, color: _orange),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Role — neo-brutal (lapisan hitam solid offset 4px)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _neoCard(color: _card, radius: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _roleLocked ? 'ROLE OTOMATIS DARI CREATE ACCOUNT' : 'PILIH ROLE YANG AKAN DIBUAT',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: _text,
                    letterSpacing: 1.0,
                    fontFamily: 'Rajdhani',
                    
                  ),
                ),
                if (_roleLocked) ...[
                  SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: _orange.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _orange.withOpacity(0.4)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.lock_outline, size: 18, color: _orange),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${_selectedRole.toUpperCase()}  ·  Rp ${_fmt(amount)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: _orange,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Langsung transfer + upload bukti. Tidak perlu pilih role lagi.',
                    style: TextStyle(fontSize: 11, color: _muted),
                  ),
                ] else ...[
                  SizedBox(height: 10),
                  Text('Rp 5.000', style: TextStyle(color: _orange, fontWeight: FontWeight.w700)),
                  Wrap(spacing: 8, runSpacing: 8, children: _roles5k.map((r) => _roleChip(r)).toList()),
                  SizedBox(height: 12),
                  Text('Rp 7.000', style: TextStyle(color: _orangeSoft, fontWeight: FontWeight.w700)),
                  Wrap(spacing: 8, runSpacing: 8, children: _roles7k.map((r) => _roleChip(r)).toList()),
                  SizedBox(height: 12),
                  Text('Rp 10.000', style: TextStyle(color: _orangeSoft, fontWeight: FontWeight.w700)),
                  Wrap(spacing: 8, runSpacing: 8, children: _roles10k.map((r) => _roleChip(r)).toList()),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Total — Comic: putih neo; Original: biru modern (bukan merah)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _comic
                ? NeoBrutal.card(color: Colors.white, radius: 14, borderWidth: 2.5)
                : BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0B1E3A), Color(0xFF0E3A6B), Color(0xFF1565C0)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.55), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF3B82F6).withOpacity(0.22),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
            child: Column(
              children: [
                Text('TOTAL TRANSFER',
                    style: TextStyle(
                      color: _comic ? const Color(0xFF0A0A0A) : Colors.white,
                      fontSize: 15,
                      letterSpacing: 1.6,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Rajdhani',
                    )),
                const SizedBox(height: 8),
                Text(
                  'Rp ${_fmt(amount)}',
                  style: TextStyle(
                    color: _comic ? const Color(0xFF0A0A0A) : Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  'untuk role ${_selectedRole.toUpperCase()}',
                  style: TextStyle(
                    color: _comic ? const Color(0xFF555555) : const Color(0xFF93C5FD),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),

          // QR — Comic: putih neo; Original: card biasa
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _comic
                ? NeoBrutal.card(color: Colors.white, radius: 14, borderWidth: 2.5)
                : BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.18), width: 1.2),
                  ),
            child: Column(
              children: [
                Text(
                  'SCAN QR / TRANSFER DANA',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    color: _text,
                    letterSpacing: 1.4,
                    fontFamily: 'Rajdhani',
                    
                  ),
                ),
                const SizedBox(height: 12),
                // Kotak QR sejajar lebar dengan baris payment di bawah
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _border.withOpacity(0.6), width: 1.2),
                  ),
                  child: Center(
                    child: Container(
                      width: 220,
                      height: 220,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A0A0E),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFF003C).withOpacity(0.25), width: 1),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/images/qris_storan.png',
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          errorBuilder: (_, __, ___) => Image.asset(
                            'assets/images/qris_storan.jpg',
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            errorBuilder: (_, __, ___) => Container(
                              color: _surface,
                              alignment: Alignment.center,
                              child: Text('QR belum di-set', textAlign: TextAlign.center, style: TextStyle(color: _muted)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _downloadQr,
                  icon: Icon(Icons.download_rounded, size: 18, color: _orange),
                  label: Text('UNDUH QRIS', style: TextStyle(fontWeight: FontWeight.w700, color: _orange)),
                ),
                // GoPay
                _payRow(
                  brand: 'GoPay',
                  brandColor: const Color(0xFFFF003C),
                  name: gopayName,
                  number: gopayNumber,
                ),
                const SizedBox(height: 10),
                // DANA
                _payRow(
                  brand: 'DANA',
                  brandColor: const Color(0xFFFF003C),
                  name: danaName,
                  number: danaNumber,
                ),
                SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _isTimed
                        ? '1. Minta buyer TF ke rekening kamu (seller)\n'
                          '2. Screenshot bukti TF buyer (GoPay/DANA/dll)\n'
                          '3. Upload bukti → tunggu ACC admin di grup\n'
                          '4. Setelah ACC, create akun HARIAN/MINGGUAN/BULANAN 1x'
                        : '1. Transfer sesuai nominal storan\n'
                          '2. Upload bukti transfer)\n'
                          '3. Tunggu di acc di grup\n'
                          '4. Setelah acc, otomatis akun dibuat',
                    style: TextStyle(fontSize: 12, color: _muted, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),

          // Upload - Neobrutalism section
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _orange.withOpacity(0.7), width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: _orange.withOpacity(0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _pickBukti,
                    icon: const Icon(Icons.upload_file_rounded, color: Colors.white),
                    label: const Text(
                      'UPLOAD BUKTI',
                      style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.6),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF003C),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFF3E2723),
                      elevation: 6,
                      shadowColor: const Color(0xFFFF003C).withOpacity(0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Color(0xFFFF003C), width: 1.5),
                      ),
                    ),
                  ),
                ),
                if (_buktiBytes != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(_buktiBytes!, height: 160, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _buktiName ?? 'bukti',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A0A0E),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFF4A4A4A),
                      disabledForegroundColor: const Color(0xFF9CA3AF),
                      elevation: 5,
                      shadowColor: Colors.black.withOpacity(0.25),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Color(0xFFE0E0E0), width: 1.5),
                      ),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFFFF003C)),
                          )
                        : const Text(
                            'KIRIM BUKTI KE GRUP',
                            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.6, fontSize: 14),
                          ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 24),
        ],
      ),
    );
      },
    );
  }

  String _fmt(int n) =>
      n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');

  Widget _payRow({
    required String brand,
    required Color brandColor,
    required String name,
    required String number,
  }) {
    final isGopay = brand.toLowerCase().contains('gopay');
    final isDana = brand.toLowerCase().contains('dana');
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
          // Logo dompet modern (GoPay hijau-teal / DANA biru)
          _WalletLogo(brand: brand, color: logoBg),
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
            onPressed: () {
              Clipboard.setData(ClipboardData(text: number));
              _snack('Nomor disalin');
            },
            icon: Icon(Icons.copy_rounded, size: 20, color: logoBg),
            tooltip: 'Salin nomor',
          ),
        ],
      ),
    );
  }


  Widget _roleChip(String r) {
    final selected = _selectedRole == r;
    return ChoiceChip(
      label: Text(
        r.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : _muted,
        ),
      ),
      selected: selected,
      selectedColor: _orange,
      backgroundColor: _surface,
      side: BorderSide(color: selected ? _orange : _border),
      onSelected: _roleLocked ? null : (_) => setState(() => _selectedRole = r),
    );
  }
}


/// Logo dompet digital realistis digambar dari kode (GoPay / DANA)
class _WalletLogo extends StatelessWidget {
  final String brand;
  final Color color;
  const _WalletLogo({required this.brand, required this.color});

  @override
  Widget build(BuildContext context) {
    final isGopay = brand.toLowerCase().contains('gopay');
    final isDana = brand.toLowerCase().contains('dana');
    final bg = isGopay
        ? const Color(0xFF00AED6)
        : (isDana ? const Color(0xFF118EEA) : color);
    return Container(
      width: 92,
      height: 36,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: bg.withOpacity(0.3),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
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
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Mark GoPay: lingkaran putih + bentuk dompet/G stylized
class _GoPayMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    // white disc
    canvas.drawCircle(c, r, Paint()..color = Colors.white);
    // teal wallet body
    final teal = const Color(0xFF00AED6);
    final wallet = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: r * 1.25, height: r * 0.95),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(wallet, Paint()..color = teal);
    // fold line
    final fold = Paint()
      ..color = Colors.white.withOpacity(0.9)
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(c.dx - r * 0.45, c.dy - r * 0.05),
      Offset(c.dx + r * 0.45, c.dy - r * 0.05),
      fold,
    );
    // coin dot
    canvas.drawCircle(
      Offset(c.dx + r * 0.22, c.dy + r * 0.22),
      r * 0.18,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Mark DANA: lingkaran putih + huruf D bold + aksen dompet
class _DanaMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = Colors.white);
    final blue = const Color(0xFF118EEA);
    // stylized D as path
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
