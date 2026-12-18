import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'profile_image_helper.dart';
import 'comic_style.dart';
import 'package:image_picker/image_picker.dart';
import 'chat_service.dart';
import 'voice_note_widgets.dart';
import 'chat_image.dart';

class ChatGlobalPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  const ChatGlobalPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  @override
  State<ChatGlobalPage> createState() => _ChatGlobalPageState();
}

class _ChatGlobalPageState extends State<ChatGlobalPage> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _chat = ChatService();
  final _imagePicker = ImagePicker();
  final _focus = FocusNode();
  StreamSubscription? _sub;

  bool _connecting = true;
  File? _myAvatar;
  String _status = 'Menghubungkan...';
  final List<Map<String, dynamic>> _messages = [];
  bool _sending = false;
  File? _selectedImage;
  bool _picking = false;
  bool _showScrollBtn = false;
  Map<String, dynamic>? _replyTo;

  // Neo Brutalism — ikut tema global
  Color get _bg => AppTheme.instance.bg;
  Color get _appBar => AppTheme.instance.card;
  Color get _bubbleMe => AppTheme.instance.isLight ? const Color(0xFF67E8F9) : const Color(0xFF005C4B);
  Color get _bubbleOther => AppTheme.instance.isLight ? Colors.white : const Color(0xFF1A1A1A);
  Color get _inputBg => AppTheme.instance.isLight ? Colors.white : const Color(0xFF1A1A1A);
  Color get _accent => AppTheme.instance.isLight ? Colors.black : const Color(0xFF00A884);
  Color get _textPrimary => AppTheme.instance.textPrimary;
  Color get _textSecondary => AppTheme.instance.textSecondary;
  Color get _border => AppTheme.instance.isLight ? Colors.black : Colors.white24;
  Color get _badgeMe => Colors.black;
  Color get _badgeOther => const Color(0xFFFF003C);

  @override
  void initState() {
    super.initState();
    ProfileImageHelper.load(widget.username).then((f) {
      if (mounted && f != null) setState(() => _myAvatar = f);
    });

    _scroll.addListener(_onScroll);
    _connect();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final atBottom = _scroll.position.pixels >= _scroll.position.maxScrollExtent - 80;
    if (_showScrollBtn == atBottom) {
      setState(() => _showScrollBtn = !atBottom);
    }
  }

  Future<void> _connect() async {
    setState(() {
      _connecting = true;
      _status = 'Menghubungkan...';
    });
    await _sub?.cancel();
    await _chat.connect(sessionKey: widget.sessionKey);
    _sub = _chat.events.listen(_onEvent);
    // history diminta setelah auth (chatList) sukses
  }

  void _onEvent(Map<String, dynamic> data) {
    final type = data['type']?.toString() ?? '';
    if (type == 'chatList') {
      setState(() {
        _connecting = false;
        _status = 'Online';
      });
      _chat.getGlobalHistory();
    } else if (type == 'globalMessages') {
      final list = (data['messages'] as List?) ?? [];
      setState(() {
        _messages
          ..clear()
          ..addAll(list.map((e) => Map<String, dynamic>.from(e as Map)));
        _connecting = false;
        _status = 'Online';
      });
      _jumpBottom();
    } else if (type == 'global') {
      final msg = data['message'];
      if (msg is Map) {
        setState(() => _messages.add(Map<String, dynamic>.from(msg)));
        _scrollBottomIfNear();
      }
    } else if (type == 'messageDeleted') {
      final id = data['id']?.toString();
      if (id != null) {
        setState(() => _messages.removeWhere((m) => m['id']?.toString() == id));
      }
    } else if (type == 'globalCleared') {
      setState(() => _messages.clear());
    } else if (type == 'error' || type == 'disconnected') {
      setState(() {
        _connecting = false;
        _status = type == 'disconnected' ? 'Terputus' : 'Gagal koneksi';
      });
    }
  }

  void _jumpBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
      if (_showScrollBtn) setState(() => _showScrollBtn = false);
    });
  }

  void _scrollBottomIfNear() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final near = _scroll.position.pixels >= _scroll.position.maxScrollExtent - 150;
      if (near) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      } else {
        if (!_showScrollBtn) setState(() => _showScrollBtn = true);
      }
    });
  }

  void _scrollToBottomTap() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      _scroll.position.maxScrollExtent,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
    setState(() => _showScrollBtn = false);
  }

  Future<void> _pickImage() async {
    if (_picking || _sending) return;
    setState(() => _picking = true);
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 70,
      );
      if (image != null && mounted) {
        setState(() => _selectedImage = File(image.path));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Gagal pilih foto'), backgroundColor: Colors.red[800]),
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty && _selectedImage == null) return;
    if (_sending) return;

    final reply = _replyTo;
    setState(() {
      _sending = true;
      _replyTo = null;
    });
    try {
      if (_selectedImage != null) {
        await _chat.sendGlobalWithImage(
          message: text,
          imagePath: _selectedImage!.path,
          replyTo: reply,
        );
      } else {
        _chat.sendGlobal(text, replyTo: reply);
      }
      _controller.clear();
      setState(() => _selectedImage = null);
      _jumpBottom();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Gagal kirim'), backgroundColor: Colors.red[800]),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _avatar({double r = 16, bool isMe = false}) {
    // Hanya PP akun sendiri; user lain pakai default (bukan ikut ganti)
    return ProfileImageHelper.avatar(
      username: widget.username,
      file: isMe ? _myAvatar : null,
      radius: r,
    );
  }

  Widget _buildChatImage(String src) {
    return ChatCachedImage(src: src);
  }

  Widget _imagePlaceholder({bool loading = false}) {
    return Container(
      width: 160,
      height: 120,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(8), border: ComicStyle.border(2)),
      child: loading
          ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: _accent))
          : Icon(Icons.broken_image_outlined, color: _textSecondary, size: 32),
    );
  }

  bool _isRealMediaData(dynamic v) {
    if (v == null || v == false) return false;
    if (v is bool) return false; // true saja tanpa payload = bukan media
    if (v is num) return false;
    final s = v.toString().trim();
    if (s.isEmpty) return false;
    final low = s.toLowerCase();
    if (low == 'false' || low == 'null' || low == '0' || low == 'undefined' ||
        low == 'none' || low == 'true' || low == '1') return false;
    // data-url / http(s) / base64 panjang
    if (low.startsWith('data:') || low.startsWith('http://') || low.startsWith('https://')) return true;
    if (s.length > 80) return true;
    return false;
  }

  bool _msgHasImage(Map msg) {
    final type = (msg['msgType'] ?? msg['type'])?.toString().toLowerCase() ?? '';
    if (type == 'text' || type == 'audio' || type == 'vn' || type == 'voice') return false;
    if (type == 'image' || type == 'photo' || type == 'img') {
      return _isRealMediaData(msg['image']) || msg['image'] == true;
    }
    // boolean true dari sanitize reply
    if (msg['image'] == true) return true;
    return _isRealMediaData(msg['image']);
  }

  bool _msgHasAudio(Map msg) {
    // Prioritas: kalau ada foto real → BUKAN voice note
    if (_msgHasImage(msg)) return false;
    final type = (msg['msgType'] ?? msg['type'])?.toString().toLowerCase() ?? '';
    if (type == 'text' || type == 'image' || type == 'photo' || type == 'img') return false;
    if (type == 'audio' || type == 'vn' || type == 'voice') return true;
    if (msg['audio'] == true) return true;
    return _isRealMediaData(msg['audio']);
  }

  String _replySnippet(Map reply) {
    final msg = (reply['message']?.toString() ?? '').trim();
    final hasImg = _msgHasImage(reply) || reply['image'] == true ||
        ['image', 'photo', 'img'].contains((reply['type']?.toString() ?? '').toLowerCase());
    final hasAud = !hasImg && (_msgHasAudio(reply) || reply['audio'] == true ||
        ['audio', 'vn', 'voice'].contains((reply['type']?.toString() ?? '').toLowerCase()));
    // Prioritas WA: foto / vn / teks
    if (hasImg && msg.isEmpty) return '📷 Foto';
    if (hasAud && msg.isEmpty) return '🎤 Voice Note';
    if (msg.isNotEmpty) return msg;
    if (hasImg) return '📷 Foto';
    if (hasAud) return '🎤 Voice Note';
    return 'Pesan';
  }

  Map<String, dynamic> _sanitizeReply(Map msg) {
    final text = (msg['message']?.toString() ?? '').trim();
    final hasAud = _msgHasAudio(msg);
    final hasImg = _msgHasImage(msg);
    // Kalau ada teks → reply teks (jangan bawa flag foto/vn)
    if (text.isNotEmpty && !hasImg) {
      return {
        'id': msg['id'],
        'from': msg['from']?.toString() ?? '',
        'message': text,
        'audio': false,
        'image': false,
        'type': 'text',
      };
    }
    if (hasAud && text.isEmpty) {
      return {
        'id': msg['id'],
        'from': msg['from']?.toString() ?? '',
        'message': '',
        'audio': true,
        'image': false,
        'type': 'audio',
      };
    }
    if (hasImg) {
      return {
        'id': msg['id'],
        'from': msg['from']?.toString() ?? '',
        'message': text,
        'audio': false,
        'image': true,
        'type': 'image',
      };
    }
    return {
      'id': msg['id'],
      'from': msg['from']?.toString() ?? '',
      'message': text,
      'audio': false,
      'image': false,
      'type': 'text',
    };
  }

  Widget _replyPreview(Map reply, {bool inBubble = false}) {
    final from = reply['from']?.toString() ?? '';
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: inBubble ? 6 : 0),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppTheme.instance.isLight ? const Color(0xFFF3F4F6) : Colors.black26,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: _accent, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(from, style: TextStyle(color: _accent, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            _replySnippet(reply),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: _textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }


  
  void _showMsgActions(Map<String, dynamic> msg) {
    final id = msg['id']?.toString();
    final canDelete = ['ram', 'dazxneltraz'].contains(widget.username.toLowerCase());
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.reply, color: Color(0xFF00A884)),
                title: const Text('Reply', style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _replyTo = _sanitizeReply(msg));
                  _focus.requestFocus();
                },
              ),
              if (canDelete)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  title: const Text('Hapus pesan', style: TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.pop(ctx);
                    if (id == null || id.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Pesan lama tidak bisa dihapus')),
                      );
                      return;
                    }
                    _chat.deleteMessage(id);
                    setState(() => _messages.removeWhere((m) => m['id']?.toString() == id));
                  },
                ),
            ],
          ),
        );
      },
    );
  }


  String _dateLabelFor(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    const hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const bulan = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    if (diff < 7) return hari[(dt.weekday - 1) % 7];
    return '${dt.day} ${bulan[dt.month]} ${dt.year}';
  }

  Widget _dateChip(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.75),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  bool _shouldShowDate(int index) {
    if (index <= 0) return true;
    final cur = DateTime.tryParse(_messages[index]['time']?.toString() ?? '')?.toLocal();
    final prev = DateTime.tryParse(_messages[index - 1]['time']?.toString() ?? '')?.toLocal();
    if (cur == null) return false;
    if (prev == null) return true;
    return cur.year != prev.year || cur.month != prev.month || cur.day != prev.day;
  }

Widget _buildBubble(Map<String, dynamic> msg) {
    final isMe = msg['from']?.toString() == widget.username;
    final hasImage = _msgHasImage(msg);
    final hasAudio = _msgHasAudio(msg);
    final audioDur = int.tryParse(msg['audioDuration']?.toString() ?? '') ?? 0;
    final text = msg['message']?.toString() ?? '';
    final from = msg['from']?.toString() ?? '?';
    final time = msg['time']?.toString() ?? '';
    String timeStr = '';
    try {
      final dt = DateTime.tryParse(time)?.toLocal();
      if (dt != null) {
        timeStr = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      }
    } catch (_) {}
    final reply = msg['replyTo'] is Map ? Map<String, dynamic>.from(msg['replyTo'] as Map) : null;
    final bubbleColor = isMe ? _bubbleMe : _bubbleOther;
    final textColor = isMe
        ? (AppTheme.instance.isLight ? Colors.black : Colors.white)
        : _textPrimary;

    return _SwipeToReply(
      onReply: () {
        setState(() => _replyTo = _sanitizeReply(msg));
        _focus.requestFocus();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * (hasImage && text.isEmpty && !hasAudio ? 0.68 : 0.78),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Neo brutal bubble
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  // WA-style: foto hampir ngepas ke tepi bubble
                  padding: hasImage && !hasAudio && reply == null
                      ? EdgeInsets.fromLTRB(2, text.isNotEmpty ? 6 : 2, 2, 3)
                      : const EdgeInsets.fromLTRB(10, 12, 10, 6),
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black, width: 2),
                    boxShadow: const [
                      BoxShadow(color: Colors.black, offset: Offset(2, 2), blurRadius: 0),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (reply != null) _replyPreview(reply, inBubble: true),
                      if (hasImage)
                        Builder(builder: (ctx) {
                          final w = MediaQuery.of(ctx).size.width * 0.62;
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: ChatCachedImage(
                              src: msg['image'].toString(),
                              width: w,
                              maxHeight: w * 1.25,
                            ),
                          );
                        }),
                      if (hasAudio) ...[
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: hasImage ? 6 : 0),
                          child: VoiceNotePlayer(
                            audioData: msg['audio'].toString(),
                            durationSec: audioDur,
                            isMe: isMe,
                          ),
                        ),
                      ],
                      if ((hasImage || hasAudio) && text.isNotEmpty) const SizedBox(height: 4),
                      if (text.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: hasImage ? 6 : 0),
                          child: Text(text, style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.w500)),
                        ),
                      if (timeStr.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.fromLTRB(hasImage ? 6 : 0, 2, hasImage ? 4 : 0, 0),
                          child: Align(
                            alignment: Alignment.bottomRight,
                            child: Text(timeStr, style: TextStyle(color: textColor.withOpacity(0.55), fontSize: 10)),
                          ),
                        ),
                    ],
                  ),
                ),
                // Badge username / YOU
                Positioned(
                  top: 0,
                  left: isMe ? null : 10,
                  right: isMe ? 10 : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isMe ? _badgeMe : _badgeOther,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.black, width: 1.5),
                    ),
                    child: Text(
                      isMe ? 'YOU' : from.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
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

  @override
  Widget build(BuildContext context) {
    final isLight = AppTheme.instance.isLight;
    return Scaffold(
      backgroundColor: _bg,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: _appBar,
        elevation: 0,
        iconTheme: IconThemeData(color: _textPrimary),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black, width: 2),
              ),
              child: _avatar(r: 16),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Chat Global', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w800, fontSize: 17)),
                Text(
                  _connecting ? 'Menghubungkan...' : _status,
                  style: TextStyle(
                    color: _status == 'Online' ? (isLight ? Colors.green.shade700 : const Color(0xFF00A884)) : _textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (['ram', 'dazxneltraz'].contains(widget.username.toLowerCase()))
            IconButton(
              tooltip: 'Bersihkan global',
              icon: Icon(Icons.delete_sweep, color: _textSecondary),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: AppTheme.instance.card,
                    title: Text('Hapus semua chat global?', style: TextStyle(color: _textPrimary)),
                    content: Text(
                      'Hanya Ram & Dazxneltraz V3 yang bisa melakukan ini.',
                      style: TextStyle(color: _textSecondary),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Batal', style: TextStyle(color: _textSecondary))),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Hapus semua', style: TextStyle(color: Colors.redAccent)),
                      ),
                    ],
                  ),
                );
                if (ok == true) _chat.clearGlobal();
              },
            ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: _messages.isEmpty
                    ? Center(
                        child: Text(
                          _connecting ? 'Memuat chat...' : 'Belum ada pesan global',
                          style: TextStyle(color: _textSecondary, fontSize: 14),
                        ),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(0, 10, 0, 12),
                        itemCount: _messages.length,
                        cacheExtent: 400,
                        addAutomaticKeepAlives: false,
                        addRepaintBoundaries: true,
                        itemBuilder: (_, i) {
                          final showDate = _shouldShowDate(i);
                          final dt = DateTime.tryParse(_messages[i]['time']?.toString() ?? '')?.toLocal();
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (showDate && dt != null) _dateChip(_dateLabelFor(dt)),
                              _buildBubble(_messages[i]),
                            ],
                          );
                        },
                      ),
              ),
              if (_replyTo != null)
                Container(
                  color: _appBar,
                  padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
                  child: Row(
                    children: [
                      Expanded(child: _replyPreview(_replyTo!)),
                      IconButton(
                        icon: Icon(Icons.close, color: _textSecondary, size: 20),
                        onPressed: () => setState(() => _replyTo = null),
                      ),
                    ],
                  ),
                ),
              if (_selectedImage != null)
                Container(
                  color: _appBar,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(_selectedImage!, width: 52, height: 52, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _sending ? 'Mengirim foto...' : 'Foto siap dikirim',
                          style: TextStyle(color: _textPrimary, fontSize: 15),
                        ),
                      ),
                      if (!_sending)
                        IconButton(
                          icon: Icon(Icons.close, color: _textSecondary),
                          onPressed: () => setState(() => _selectedImage = null),
                        ),
                    ],
                  ),
                ),
              // Neo Brutal input bar
              Container(
                color: _appBar,
                padding: EdgeInsets.only(
                  left: 10,
                  right: 10,
                  top: 10,
                  bottom: 10 + MediaQuery.of(context).padding.bottom,
                ),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: isLight ? Colors.white : const Color(0xFF1A1A1A),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.black, width: 2),
                        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(2, 2), blurRadius: 0)],
                      ),
                      child: IconButton(
                        icon: _picking
                            ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: _accent))
                            : Icon(Icons.image, color: _accent, size: 20),
                        onPressed: _pickImage,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: _inputBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.black, width: 2.5),
                          boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(3, 3), blurRadius: 0)],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: TextField(
                          controller: _controller,
                          focusNode: _focus,
                          style: TextStyle(color: _textPrimary, fontSize: 15),
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(),
                          decoration: InputDecoration(
                            filled: false,
                            hintText: 'Ketik pesan...',
                            hintStyle: TextStyle(color: _textSecondary),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                          ),
                          cursorColor: _accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    VoiceRecordButton(
                      enabled: !_sending,
                      accent: isLight ? Colors.black : const Color(0xFF00A884),
                      onSend: (path, sec) async {
                        setState(() => _sending = true);
                        try {
                          await _chat.sendGlobalWithAudio(audioPath: path, durationSec: sec, replyTo: _replyTo);
                          setState(() => _replyTo = null);
                          _jumpBottom();
                        } catch (_) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: const Text('Gagal kirim VN'), backgroundColor: Colors.red[800]),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _sending = false);
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _sending ? null : _sendMessage,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.black, width: 2),
                          boxShadow: const [BoxShadow(color: Color(0xFFFF003C), offset: Offset(3, 3), blurRadius: 0)],
                        ),
                        child: _sending
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('KIRIM', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_showScrollBtn)
            Positioned(
              right: 16,
              bottom: 90 + MediaQuery.of(context).padding.bottom,
              child: FloatingActionButton.small(
                backgroundColor: _appBar,
                onPressed: _scrollToBottomTap,
                child: Icon(Icons.keyboard_arrow_down, color: _textPrimary),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    _focus.dispose();
    _sub?.cancel();
    _chat.disconnect();
    super.dispose();
  }
}

/// Geser ke kiri (atau kanan) seperti WhatsApp untuk reply
class _SwipeToReply extends StatefulWidget {
  final Widget child;
  final VoidCallback onReply;

  const _SwipeToReply({required this.child, required this.onReply});

  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply>
    with SingleTickerProviderStateMixin {
  double _dx = 0;
  static const double _threshold = 56;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: widget.onReply,
      onHorizontalDragUpdate: (d) {
        // geser ke kiri (dx negatif) atau kanan
        setState(() {
          _dx = (_dx + d.delta.dx).clamp(-90.0, 90.0);
        });
      },
      onHorizontalDragEnd: (_) {
        if (_dx.abs() >= _threshold) {
          widget.onReply();
        }
        setState(() => _dx = 0);
      },
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          // icon reply muncul saat digeser
          if (_dx.abs() > 12)
            Positioned(
              left: _dx < 0 ? null : 8,
              right: _dx < 0 ? 8 : null,
              child: Opacity(
                opacity: (_dx.abs() / _threshold).clamp(0.0, 1.0),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Color(0xFF00A884),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.reply, color: Colors.white, size: 16),
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(_dx * 0.45, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}
