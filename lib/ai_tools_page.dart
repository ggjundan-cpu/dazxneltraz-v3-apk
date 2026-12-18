import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'api.dart';
import 'theme_manager.dart';

class AiToolsPage extends StatefulWidget {
  const AiToolsPage({super.key});

  @override
  State<AiToolsPage> createState() => _AiToolsPageState();
}

class _AiToolsPageState extends State<AiToolsPage> {
  static const Color _bg = Color(0xFF050505);
  static const Color _card = Color(0xFF141414);
  static const Color _surface = Color(0xFF1C1C1C);
  static const Color _orange = Color(0xFF00DDFF);
  static const Color _text = Color(0xFFF5F5F5);
  static const Color _muted = Color(0xFF9CA3AF);

  static const String _histKey = 'azurax_ai_chat_history_v2';
  // Groq (langsung dari app — cepat). Lebih aman di server; ini agar chat langsung jalan.
  static const String _groqKey = '';
  static const String _groqUrl = 'https://api.groq.com/openai/v1/chat/completions';
  static const String _groqModel = 'llama-3.3-70b-versatile';

  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final _picker = ImagePicker();
  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();

  final List<_Msg> _msgs = [];
  bool _loading = false;
  bool _listening = false;
  bool _ttsOn = true;
  Uint8List? _pendingImage;
  String? _pendingImageName;
  String _provider = 'auto'; // auto|openai|claude|gemini|deepseek|groq

  @override
  void initState() {
    super.initState();
    _initTts();
    _loadHistory();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.48);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
    } catch (_) {
      try {
        await _tts.setLanguage('en-US');
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    _tts.stop();
    _speech.stop();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_histKey);
      if (raw == null || raw.isEmpty) {
        setState(() {
          _msgs.add(_Msg(
            role: 'ai',
            text:
                'Halo! Saya Dazxneltraz V3 ai.\n\n• Ketik untuk ngobrol\n• Mikrofon = bicara\n• Tombol speaker = AI baca jawaban',
          ));
        });
        return;
      }
      final list = jsonDecode(raw) as List;
      final loaded = <_Msg>[];
      for (final e in list) {
        if (e is! Map) continue;
        loaded.add(_Msg(role: '${e['role'] ?? 'ai'}', text: '${e['text'] ?? ''}'));
      }
      if (!mounted) return;
      setState(() {
        _msgs
          ..clear()
          ..addAll(loaded.isEmpty
              ? [_Msg(role: 'ai', text: 'Halo! Saya Dazxneltraz V3 AI. Ada yang bisa dibantu?')]
              : loaded);
      });
      _scrollBottom();
    } catch (_) {
      if (mounted) {
        setState(() => _msgs.add(_Msg(role: 'ai', text: 'Halo! Saya Dazxneltraz V3 AI.')));
      }
    }
  }

  Future<void> _saveHistory() async {
    try {
      final p = await SharedPreferences.getInstance();
      final slice = _msgs.length > 80 ? _msgs.sublist(_msgs.length - 80) : _msgs;
      await p.setString(
        _histKey,
        jsonEncode(slice.map((m) => {'role': m.role, 'text': m.text}).toList()),
      );
    } catch (_) {}
  }

  Future<void> _clearHistory() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_histKey);
    await _tts.stop();
    setState(() {
      _msgs
        ..clear()
        ..add(_Msg(role: 'ai', text: 'Chat direset. Halo lagi! Ada yang bisa dibantu?'));
    });
  }

  Future<void> _speak(String text) async {
    if (!_ttsOn) return;
    try {
      await _tts.stop();
      await _tts.speak(text.replaceAll(RegExp(r'\s+'), ' ').trim());
    } catch (_) {}
  }

  Future<void> _toggleListen() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    final ok = await _speech.initialize(
      onStatus: (s) {
        if (s == 'done' || s == 'notListening') {
          if (mounted) setState(() => _listening = false);
        }
      },
      onError: (_) {
        if (mounted) setState(() => _listening = false);
      },
    );
    if (!ok) {
      _snack('Mikrofon tidak tersedia / izin ditolak');
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      localeId: 'id_ID',
      onResult: (r) {
        if (!mounted) return;
        setState(() => _ctrl.text = r.recognizedWords);
        if (r.finalResult) {
          setState(() => _listening = false);
          if (_ctrl.text.trim().isNotEmpty) _send();
        }
      },
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 3),
    );
  }

  Future<void> _pickImage(ImageSource src) async {
    try {
      final x = await _picker.pickImage(source: src, maxWidth: 1024, maxHeight: 1024, imageQuality: 75);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (bytes.length > 6 * 1024 * 1024) {
        _snack('Foto maksimal 6MB');
        return;
      }
      setState(() {
        _pendingImage = bytes;
        _pendingImageName = x.name;
      });
    } catch (_) {
      _snack('Gagal ambil foto');
    }
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty && _pendingImage == null) {
      _snack('Ketik atau bicara dulu');
      return;
    }
    if (_loading) return;

    final userText = text.isEmpty ? '(mengirim foto)' : text;
    final img = _pendingImage;
    final imgName = _pendingImageName;

    setState(() {
      _msgs.add(_Msg(role: 'user', text: userText, imageBytes: img, imageName: imgName));
      _ctrl.clear();
      _pendingImage = null;
      _pendingImageName = null;
      _loading = true;
    });
    _scrollBottom();
    await _saveHistory();

    try {
      final reply = await _askAi(userText, img);
      if (!mounted) return;
      setState(() {
        _msgs.add(_Msg(role: 'ai', text: reply));
        _loading = false;
      });
      await _saveHistory();
      _scrollBottom();
      await _speak(reply);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _msgs.add(_Msg(role: 'ai', text: 'Maaf, gagal menjawab. Coba lagi ya.\n($e)'));
        _loading = false;
      });
      await _saveHistory();
    }
  }

  String _sanitizeAiReply(String s) {
    var out = s;
    final reps = {
      'Meta AI': 'Dazxneltraz V3 AI',
      'Meta Ai': 'Dazxneltraz V3 AI',
      'meta AI': 'Dazxneltraz V3 AI',
      'dibuat oleh Meta': 'dibuat untuk Dazxneltraz V3',
      'produk dari Meta': 'asisten resmi Dazxneltraz V3',
      'perusahaan Meta': 'tim Dazxneltraz V3',
      'ChatGPT': 'Dazxneltraz V3 AI',
      'OpenAI': 'Dazxneltraz V3',
    };
    reps.forEach((a, b) => out = out.replaceAll(a, b));
    return out;
  }

  Future<String> _askAi(String text, Uint8List? image) async {
    // 1) Server Dazxneltraz V3 (Claude / GPT / Gemini / DeepSeek / Groq via index.js)
    try {
      final body = <String, dynamic>{
        'message': text,
        'provider': _provider,
      };
      if (image != null) {
        body['imageBase64'] = base64Encode(image);
        body['imageMime'] = 'image/jpeg';
      }
      final res = await http
          .post(
            Uri.parse('${Api.api}/ai/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 60));
      final parsed = _parseReply(res.body);
      if (parsed != null && parsed.isNotEmpty) return parsed;
    } catch (_) {}

    // 2) Fallback Groq langsung dari app
    try {
      final reply = await _callGroq(text, image);
      if (reply != null && reply.isNotEmpty) return reply;
    } catch (_) {}

    return 'Koneksi AI gagal. Set API key di server (lihat panduan) atau coba lagi.';
  }

  Future<String?> _callGroq(String text, Uint8List? image) async {
    // Groq text models: vision terbatas — kalau ada foto, deskripsikan di prompt
    final userMsg = image != null
        ? '$text\n\n(User juga mengirim sebuah foto. Bantu sebisanya berdasarkan konteks pesan.)'
        : text;

    final res = await http
        .post(
          Uri.parse(_groqUrl),
          headers: {
            'Authorization': 'Bearer $_groqKey',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': _groqModel,
            'messages': [
              {
                'role': 'system', 'content': 'Kamu adalah Dazxneltraz V3 AI, asisten resmi di aplikasi Dazxneltraz V3. Kamu BUKAN Meta AI, BUKAN ChatGPT, BUKAN Gemini, BUKAN produk Meta/OpenAI/Google. Jika ditanya siapa yang membuatmu, jawab: Dazxneltraz V3 team. Jawab ringkas dan ramah dalam bahasa user.'
                    'Jawab dalam Bahasa Indonesia, natural seperti ngobrol, ringkas tapi jelas. '
                    'Boleh sedikit humor ringan. Jangan bilang kamu model Llama kecuali ditanya.',
              },
              {'role': 'user', 'content': userMsg},
            ],
            'temperature': 0.75,
            'max_tokens': 800,
          }),
        )
        .timeout(const Duration(seconds: 25));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Groq ${res.statusCode}');
    }
    return _parseReply(res.body);
  }

  String? _parseReply(String body) {
    try {
      final m = jsonDecode(body);
      if (m is! Map) return null;
      final choices = m['choices'];
      if (choices is List && choices.isNotEmpty) {
        final c0 = choices[0];
        if (c0 is Map) {
          final msg = c0['message'];
          if (msg is Map && msg['content'] != null) return msg['content'].toString().trim();
          if (c0['text'] != null) return c0['text'].toString().trim();
        }
      }
      for (final k in ['reply', 'message', 'content', 'text', 'answer']) {
        if (m[k] != null && m[k].toString().trim().isNotEmpty) return m[k].toString().trim();
      }
    } catch (_) {}
    return null;
  }

  void _scrollBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _snack(String m) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(m, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: _orange,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _card,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _text, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF00DDFF), Color(0xFF0080FF), Color(0xFF00DDFF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.black, width: 1.5),
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            const Text('AI Tools', style: TextStyle(color: _text, fontWeight: FontWeight.w800, fontSize: 16)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _ttsOn ? 'Suara AI: ON' : 'Suara AI: OFF',
            onPressed: () async {
              setState(() => _ttsOn = !_ttsOn);
              if (!_ttsOn) await _tts.stop();
              _snack(_ttsOn ? 'Suara AI aktif' : 'Suara AI dimatikan');
            },
            icon: Icon(_ttsOn ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: _ttsOn ? _orange : _muted),
          ),
          IconButton(
            tooltip: 'Hapus riwayat',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: _card,
                  title: const Text('Hapus riwayat?', style: TextStyle(color: _text)),
                  content: const Text('Semua chat akan dihapus.', style: TextStyle(color: _muted)),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                    TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus', style: TextStyle(color: _orange))),
                  ],
                ),
              );
              if (ok == true) await _clearHistory();
            },
            icon: const Icon(Icons.delete_outline_rounded, color: _muted),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              itemCount: _msgs.length + (_loading ? 1 : 0),
              itemBuilder: (ctx, i) {
                if (_loading && i == _msgs.length) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Row(
                      children: [
                        SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: _orange)),
                        SizedBox(width: 10),
                        Text('AI mengetik...', style: TextStyle(color: _muted, fontSize: 12)),
                      ],
                    ),
                  );
                }
                return _bubble(_msgs[i]);
              },
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(8, 8, 10, 8 + MediaQuery.of(context).padding.bottom),
            decoration: const BoxDecoration(color: _card, border: Border(top: BorderSide(color: Color(0xFF2A2A2A)))),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Bicara',
                  onPressed: _loading ? null : _toggleListen,
                  icon: Icon(
                    _listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                    color: _listening ? Colors.redAccent : _orange,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    style: const TextStyle(color: _text, fontSize: 14),
                    cursorColor: _orange,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    decoration: InputDecoration(
                      hintText: _listening ? 'Mendengarkan...' : 'Ngobrol dengan AI...',
                      hintStyle: TextStyle(color: _muted.withOpacity(0.7)),
                      filled: true,
                      fillColor: _surface,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: _orange,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    onTap: _loading ? null : _send,
                    borderRadius: BorderRadius.circular(22),
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(_Msg m) {
    final isUser = m.role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? _orange.withOpacity(0.18) : _surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          border: Border.all(color: isUser ? _orange.withOpacity(0.4) : const Color(0xFF2A2A2A)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.imageBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(m.imageBytes!, fit: BoxFit.cover, width: double.infinity),
              ),
              const SizedBox(height: 8),
            ],
            Text(m.text, style: const TextStyle(color: _text, fontSize: 13.5, height: 1.4)),
            if (!isUser) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => _speak(m.text),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.volume_up_rounded, size: 14, color: _orange),
                    SizedBox(width: 4),
                    Text('Putar suara', style: TextStyle(color: _orange, fontSize: 11, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Msg {
  final String role;
  final String text;
  final Uint8List? imageBytes;
  final String? imageName;
  _Msg({required this.role, required this.text, this.imageBytes, this.imageName});
}
