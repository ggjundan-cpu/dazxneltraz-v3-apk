import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class AddGmailPage extends StatefulWidget {
  const AddGmailPage({super.key});

  @override
  State<AddGmailPage> createState() => _AddGmailPageState();
}

class _AddGmailPageState extends State<AddGmailPage> {
  static const _storageKey = 'azurax_gmail_accounts';
  static const bg = Color(0xFF050507);
  static const card = Color(0xFF11131A);
  static const blue = Color(0xFF2F6FED);
  static const cyan = Color(0xFF57A6FF);
  static const text = Color(0xFFF2F6FF);
  static const muted = Color(0xFF8993A6);

  final _emailCtrl = TextEditingController();
  final _labelCtrl = TextEditingController();
  List<Map<String, String>> _accounts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List;
        _accounts = list
            .map((e) => Map<String, String>.from(
                  (e as Map).map((k, v) => MapEntry('$k', '$v')),
                ))
            .toList();
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_accounts));
  }

  Future<void> _addAccount() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan email Gmail yang valid')),
      );
      return;
    }
    final label = _labelCtrl.text.trim().isEmpty ? 'Gmail' : _labelCtrl.text.trim();
    setState(() {
      _accounts.add({
        'email': email,
        'label': label,
        'added': DateTime.now().toIso8601String(),
      });
    });
    await _save();
    _emailCtrl.clear();
    _labelCtrl.clear();
    HapticFeedback.lightImpact();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Akun $email ditambahkan')),
      );
    }
  }

  Future<void> _remove(int i) async {
    setState(() => _accounts.removeAt(i));
    await _save();
  }

  Future<void> _openGmail(String email) async {
    final uri = Uri.parse('mailto:$email');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      final web = Uri.parse('https://mail.google.com/');
      await launchUrl(web, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: text,
        title: const Text(
          'DAZXNELTRAZ V3 · Add Gmail',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: cyan))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: blue.withOpacity(0.45)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tambah akun Gmail',
                        style: TextStyle(
                          color: text,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(color: text),
                        decoration: InputDecoration(
                          hintText: 'email@gmail.com',
                          hintStyle: const TextStyle(color: muted),
                          prefixIcon: const Icon(Icons.mail_outline, color: cyan),
                          filled: true,
                          fillColor: bg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _labelCtrl,
                        style: const TextStyle(color: text),
                        decoration: InputDecoration(
                          hintText: 'Label (opsional)',
                          hintStyle: const TextStyle(color: muted),
                          prefixIcon: const Icon(Icons.label_outline, color: cyan),
                          filled: true,
                          fillColor: bg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _addAccount,
                          icon: const Icon(Icons.add),
                          label: const Text('SIMPAN AKUN'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Akun tersimpan (${_accounts.length})',
                  style: const TextStyle(
                    color: muted,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 10),
                if (_accounts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Center(
                      child: Text(
                        'Belum ada akun Gmail',
                        style: TextStyle(color: muted),
                      ),
                    ),
                  )
                else
                  ...List.generate(_accounts.length, (i) {
                    final a = _accounts[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: blue.withOpacity(0.2),
                          child: const Icon(Icons.mail, color: cyan),
                        ),
                        title: Text(
                          a['email'] ?? '',
                          style: const TextStyle(
                            color: text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          a['label'] ?? 'Gmail',
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.open_in_new, color: cyan),
                              onPressed: () => _openGmail(a['email'] ?? ''),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              onPressed: () => _remove(i),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
    );
  }
}
