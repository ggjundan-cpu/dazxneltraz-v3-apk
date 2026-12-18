import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'api.dart';
import 'theme_manager.dart';

/// Halaman KHUSUS harian/mingguan/bulanan.
/// Bukan storan permanent — cuma upload bukti TF buyer → seller, lalu ACC.
class BuktiBuyerPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;
  final String? targetRole;
  final String durationType; // daily | weekly | monthly

  const BuktiBuyerPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
    this.targetRole,
    this.durationType = 'daily',
  });

  @override
  State<BuktiBuyerPage> createState() => _BuktiBuyerPageState();
}

class _BuktiBuyerPageState extends State<BuktiBuyerPage> {
  Color get _bg => AppTheme.instance.bg;
  Color get _card => AppTheme.instance.card;
  Color get _surface => AppTheme.instance.surface;
  Color get _orange => AppTheme.instance.accent;
  Color get _text => AppTheme.instance.textPrimary;
  Color get _muted => AppTheme.instance.textSecondary;
  Color get _onAccent => AppTheme.instance.iconOnAccent;

  String _selectedRole = 'member';
  bool _roleLocked = false;
  Uint8List? _buktiBytes;
  String? _buktiName;
  bool _loading = false;
  Map? _credit;
  Map? _lastRequest;
  Timer? _poll;
  String? _shownDialogKey;
  String? _prevPollKey;

  String get _durLabel {
    switch (widget.durationType) {
      case 'weekly':
        return 'MINGGUAN (7 HARI)';
      case 'monthly':
        return 'BULANAN (30 HARI)';
      default:
        return 'HARIAN (1–30 HARI)';
    }
  }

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

  void _onTheme() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _poll?.cancel();
    AppTheme.instance.removeListener(_onTheme);
    super.dispose();
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(m, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: _orange,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _checkCredit({bool silent = false}) async {
    try {
      final res = await http
          .get(Uri.parse(
              '${Api.api}/storan/status?key=${Uri.encodeComponent(widget.sessionKey)}&creditType=timed'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return;
      final data = jsonDecode(res.body);
      if (data is! Map || data['valid'] != true) return;
      final hasCredit = data['hasCredit'] == true;
      final credit = data['credit'] is Map ? Map.from(data['credit'] as Map) : null;
      final last = data['lastRequest'] is Map ? Map.from(data['lastRequest'] as Map) : null;
      if (!mounted) return;
      setState(() {
        _credit = hasCredit ? credit : null;
        _lastRequest = last;
      });

      final status = (last?['status'] ?? (hasCredit ? 'approved' : '')).toString();
      final key = '${last?['id']}_$status';
      if (!silent && key != _shownDialogKey && (status == 'approved' || status == 'rejected' || status == 'pending')) {
        if (_prevPollKey != null && status == 'approved' && _prevPollKey != key) {
          _shownDialogKey = key;
          _showStatusDialog(hasCredit: hasCredit, credit: credit, last: last);
        } else if (status == 'approved' && hasCredit && _prevPollKey == null) {
          // first load with active credit — soft info
        } else if (status == 'pending' && _prevPollKey == null) {
          // ignore initial
        }
      }
      if (status == 'approved' && hasCredit && _prevPollKey != null && _prevPollKey != key) {
        if (_shownDialogKey != key) {
          _shownDialogKey = key;
          _showStatusDialog(hasCredit: true, credit: credit, last: last);
        }
      }
      _prevPollKey = key;
    } catch (_) {}
  }

  void _showStatusDialog({required bool hasCredit, Map? credit, Map? last}) {
    if (!mounted) return;
    String title;
    String body;
    if (hasCredit) {
      title = 'BUKTI DI-ACC';
      body =
          'Role: ${(credit?['targetRole'] ?? '-').toString().toUpperCase()}\n\nKredit timed aktif — sekarang anda bisa\nKembali ke Create Account lekku.';
    } else if ((last?['status'] ?? '') == 'rejected') {
      title = 'DITOLAK';
      body = 'Bukti ditolak. Upload ulang bukti yang lebih jelas.';
    } else {
      title = 'MENUNGGU ACC';
      body = 'Bukti sudah masuk grup.\nTunggu di acc.';
    }
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _card,
        title: Text(title, style: TextStyle(color: _orange, fontWeight: FontWeight.w900)),
        content: Text(body, style: TextStyle(color: _text, height: 1.4)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: TextStyle(color: _orange, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Future<void> _pickBukti() async {
    try {
      final choice = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: _card,
        builder: (_) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.photo_library, color: _orange),
                title: Text('Galeri Foto', style: TextStyle(color: _text, fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(context, 'gallery'),
              ),
              ListTile(
                leading: Icon(Icons.camera_alt, color: _orange),
                title: Text('Kamera', style: TextStyle(color: _text, fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(context, 'camera'),
              ),
            ],
          ),
        ),
      );
      if (choice == null) return;
      Uint8List? bytes;
      String? name;
      final x = await ImagePicker().pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (x == null) return;
      bytes = await x.readAsBytes();
      name = x.name;
      if (bytes == null) return;
      if (bytes.length > 12 * 1024 * 1024) {
        _snack('File max 12MB');
        return;
      }
      setState(() {
        _buktiBytes = bytes;
        _buktiName = name;
      });
    } catch (e) {
      _snack('Gagal pilih media');
    }
  }

  Future<void> _submit() async {
    if (_buktiBytes == null) {
      _snack('Upload bukti dulu');
      return;
    }
    setState(() => _loading = true);
    try {
      final b64 = base64Encode(_buktiBytes!);
      final res = await http
          .post(
            Uri.parse('${Api.api}/storan/submit'),
            headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
            body: jsonEncode({
              'key': widget.sessionKey,
              'username': widget.username,
              'targetRole': _selectedRole,
              'amount': 0,
              'buktiBase64': b64,
              'buktiName': _buktiName ?? 'bukti_buyer.jpg',
              'storanType': 'timed',
              'durationType': widget.durationType,
            }),
          )
          .timeout(const Duration(seconds: 90));
      final body = res.body.trim();
      Map data;
      try {
        data = jsonDecode(body) as Map;
      } catch (_) {
        _snack('Respon server error');
        return;
      }
      if (data['ok'] == true) {
        setState(() {
          _buktiBytes = null;
          _buktiName = null;
          _lastRequest = {'id': data['id'], 'status': 'pending', 'targetRole': _selectedRole};
          _shownDialogKey = null;
          _prevPollKey = null;
        });
        _snack('Bukti terkirim. Menunggu acc di grup.');
        await _checkCredit(silent: true);
      } else {
        _snack(data['message']?.toString() ?? 'Gagal kirim');
      }
    } catch (e) {
      _snack('Gagal kirim: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasCredit = _credit != null && _credit!['status'] == 'approved' && _credit!['used'] != true;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _card,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: _text, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'BUKTI BUYER · $_durLabel',
          style: TextStyle(color: _text, fontWeight: FontWeight.w900, fontSize: 14),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: _orange),
            onPressed: () => _checkCredit(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // Status kredit
          if (hasCredit)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _orange.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _orange, width: 2),
              ),
              child: Text(
                '✅ Kredit timed aktif — kembali & create akun 1x.',
                style: TextStyle(color: _orange, fontWeight: FontWeight.w800),
              ),
            ),

          // Tutorial image / steps
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black, width: 2.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TUTORIAL STOR HARIAN',
                    style: TextStyle(color: _orange, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.6)),
                const SizedBox(height: 10),
                // Coba load assets/images/tutor_timed.png — fallback ke langkah teks
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 3,
                    child: Image.asset(
                      'assets/images/tutor_timed.png',
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: 220, // lebih kecil tapi masih jelas untuk contoh
                      errorBuilder: (_, __, ___) => Container(
                        width: double.infinity,
                        height: 160,
                        color: _surface,
                        alignment: Alignment.center,
                        child: Text('Contoh tutorial\n(ganti assets/images/tutor_timed.png)',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _muted, fontSize: 12)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _step('1', 'Buyer tf ke rekening / qr kamu)'),
                _step('2', 'Screenshot bukti tf + chatan buyer seperti di foto)'),
                _step('3', 'Upload bukti di bawah → Kirim ke grup'),
                _step('4', 'fordd and agus acc → kembali create akun $_durLabel'),
                const SizedBox(height: 8),
                Text(
                  'Catatan: kirim bukti yg jelas seperti di foto.\nbukti gejalas atau ga valid? = ditolak',
                  style: TextStyle(color: _muted, fontSize: 11, height: 1.35),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Role
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black, width: 2.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ROLE YANG AKAN DIBUAT',
                    style: TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black, width: 2),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.person, color: _orange, size: 18),
                      const SizedBox(width: 10),
                      Text(_selectedRole.toUpperCase(),
                          style: TextStyle(color: _text, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text('Durasi: $_durLabel',
                    style: TextStyle(color: _orange, fontWeight: FontWeight.w700, fontSize: 12)),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Upload
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black, width: 2.5),
            ),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _pickBukti,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _orange,
                      foregroundColor: _onAccent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.upload_file),
                    label: const Text('UPLOAD BUKTI', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
                if (_buktiBytes != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(_buktiBytes!, height: 160, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 6),
                  Text(_buktiName ?? 'bukti', style: TextStyle(color: _muted, fontSize: 11)),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Colors.black, width: 2),
                      ),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('KIRIM BUKTI KE GRUP', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _step(String n, String t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _orange,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.black, width: 1.5),
            ),
            child: Text(n, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 11)),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: TextStyle(color: _text, fontSize: 12, height: 1.35, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
