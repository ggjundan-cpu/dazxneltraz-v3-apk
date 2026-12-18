import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'profile_image_helper.dart';
import 'comic_style.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'chat_service.dart';
import 'voice_note_widgets.dart';
import 'chat_image.dart';

class ChatPrivatePage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  const ChatPrivatePage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  @override
  State<ChatPrivatePage> createState() => _ChatPrivatePageState();
}

class _ChatPrivatePageState extends State<ChatPrivatePage> {
  final _search = TextEditingController();
  final _message = TextEditingController();
  final _scroll = ScrollController();
  final _chat = ChatService();
  final _imagePicker = ImagePicker();
  final _focus = FocusNode();
  StreamSubscription? _sub;
  Timer? _searchDebounce;

  String? _activeUser;
  bool _connecting = true;
  File? _myAvatar;
  String _status = 'Menghubungkan...';

  /// conversations like WhatsApp (only people you've chatted with)
  final List<Map<String, dynamic>> _conversations = [];
  /// search results for starting new chat
  List<String> _searchResults = [];
  bool _searching = false;

  final List<Map<String, dynamic>> _messages = [];
  final Map<String, int> _unread = {};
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
  Color get _badgeMe => Colors.black;
  Color get _badgeOther => const Color(0xFFFF003C);

  String get _unreadKey => 'chat_unread_${widget.username}';

  @override
  void initState() {
    super.initState();
    ProfileImageHelper.load(widget.username).then((f) {
      if (mounted && f != null) setState(() => _myAvatar = f);
    });

    _scroll.addListener(_onScroll);
    _loadUnread();
    _connect();
  }

  Future<void> _loadUnread() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_unreadKey);
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        setState(() {
          _unread
            ..clear()
            ..addAll(map.map((k, v) => MapEntry(k.trim().toLowerCase(), (v as num).toInt())));
        });
      }
    } catch (_) {}
  }

  Future<void> _saveUnread() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_unreadKey, jsonEncode(_unread));
      int total = 0;
      for (final v in _unread.values) {
        total += (v is int) ? v : int.tryParse('$v') ?? 0;
      }
      await prefs.setInt('chat_private_unread_total_${widget.username}', total);
    } catch (_) {}
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final atBottom = _scroll.position.pixels >= _scroll.position.maxScrollExtent - 80;
    if (_showScrollBtn == atBottom) setState(() => _showScrollBtn = !atBottom);
  }

  Future<void> _connect() async {
    setState(() {
      _connecting = true;
      _status = 'Menghubungkan...';
    });
    await _chat.connect(sessionKey: widget.sessionKey);
    _sub = _chat.events.listen(_onEvent);
  }

  String _norm(String u) => u.trim().toLowerCase();

  void _upsertConversation({
    required String other,
    required String lastMessage,
    required String time,
    required bool fromMe,
  }) {
    final key = _norm(other);
    _conversations.removeWhere((c) => _norm('${c['username'] ?? ''}') == key);
    _conversations.insert(0, {
      'username': other,
      'lastMessage': lastMessage,
      'time': time,
      'fromMe': fromMe,
    });
  }

  void _onEvent(Map<String, dynamic> data) {
    final type = data['type']?.toString() ?? '';
    if (type == 'chatList') {
      final convs = (data['conversations'] as List?) ?? [];
      setState(() {
        _conversations
          ..clear()
          ..addAll(convs.map((e) => Map<String, dynamic>.from(e as Map)));
        // merge unread dari server kalau ada
        for (final c in _conversations) {
          final u = c['username']?.toString() ?? '';
          final uc = c['unread'] ?? c['unreadCount'] ?? c['unread_count'];
          if (u.isNotEmpty && uc != null) {
            final n = (uc is num) ? uc.toInt() : int.tryParse('$uc') ?? 0;
            if (n > 0) _unread[_norm(u)] = n;
          }
        }
        _connecting = false;
        _status = 'Online';
      });
      _saveUnread();
    } else if (type == 'searchUsers') {
      final users = (data['users'] as List?)?.map((e) => e.toString()).toList() ?? [];
      setState(() {
        _searchResults = users;
        _searching = false;
      });
    } else if (type == 'messages') {
      final withUser = data['with']?.toString();
      if (withUser != _activeUser) return;
      final list = (data['messages'] as List?) ?? [];
      setState(() {
        _messages
          ..clear()
          ..addAll(list
              .map((e) => Map<String, dynamic>.from(e as Map))
              .where((m) => m['to'] != '__global__' && m['from'] != '__global__'));
      });
      _jumpBottom();
    } else if (type == 'chat' || type == 'private' || type == 'privateMessage') {
      // payload bisa {message:{...}} atau langsung fields
      Map<String, dynamic> m;
      final msg = data['message'];
      if (msg is Map) {
        m = Map<String, dynamic>.from(msg);
      } else if (data['from'] != null || data['to'] != null) {
        m = Map<String, dynamic>.from(data);
      } else {
        return;
      }
      if (m['to']?.toString() == '__global__') return;
      final from = m['from']?.toString() ?? '';
      final to = m['to']?.toString() ?? '';
      if (from.isEmpty && to.isEmpty) return;
      final me = widget.username;
      final other = _norm(from) == _norm(me) ? to : from;
      if (other.isEmpty || other == '__global__') return;

      final preview = (m['message']?.toString().isNotEmpty == true)
          ? m['message'].toString()
          : (m['audio'] != null ? '🎤 VN' : (m['image'] != null ? '📷 Foto' : 'Pesan baru'));
      final time = m['time']?.toString() ?? DateTime.now().toIso8601String();
      final fromMe = _norm(from) == _norm(me);
      final viewing = _activeUser != null && _norm(_activeUser!) == _norm(other);

      setState(() {
        _upsertConversation(
          other: other,
          lastMessage: preview,
          time: time,
          fromMe: fromMe,
        );
        if (viewing) {
          _messages.add(m);
        } else if (!fromMe) {
          // WA badge: naikkan unread kalau bukan kita & lagi di chat lain / list
          final key = _norm(other);
          _unread[key] = (_unread[key] ?? 0) + 1;
        }
      });
      if (viewing) {
        _scrollBottomIfNear();
      } else if (!fromMe) {
        _saveUnread();
      }
    } else if (type == 'messageDeleted') {
      final id = data['id']?.toString();
      if (id != null) {
        setState(() => _messages.removeWhere((m) => m['id']?.toString() == id));
      }
    } else if (type == 'error' || type == 'disconnected') {
      setState(() {
        _connecting = false;
        _status = type == 'disconnected' ? 'Terputus' : 'Gagal koneksi';
      });
    }
  }

  void _onSearchChanged(String q) {
    _searchDebounce?.cancel();
    if (q.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _chat.searchUsers(q.trim());
    });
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
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      } else if (!_showScrollBtn) {
        setState(() => _showScrollBtn = true);
      }
    });
  }

  void _scrollToBottomTap() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    setState(() => _showScrollBtn = false);
  }

  void _openChat(String user) {
    if (user == '__global__' || user == widget.username) return;
    setState(() {
      _activeUser = user;
      _messages.clear();
      _selectedImage = null;
      _replyTo = null;
      _unread[_norm(user)] = 0;
      _unread[user] = 0;
      _search.clear();
      _searchResults = [];
    });
    _saveUnread();
    _chat.getMessagesWith(user);
  }

  Future<void> _pickImage() async {
    if (_picking || _sending) return;
    setState(() => _picking = true);
    try {
      final XFile? image = await _imagePicker.pickImage(source: ImageSource.gallery, maxWidth: 900, maxHeight: 900, imageQuality: 70);
      if (image != null && mounted) setState(() => _selectedImage = File(image.path));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('Gagal pilih foto'), backgroundColor: Colors.red[800]));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _sendMessage() async {
    if (_activeUser == null || _sending) return;
    final text = _message.text.trim();
    if (text.isEmpty && _selectedImage == null) return;
    final reply = _replyTo;
    setState(() {
      _sending = true;
      _replyTo = null;
    });
    try {
      if (_selectedImage != null) {
        await _chat.sendPrivateWithImage(to: _activeUser!, message: text, imagePath: _selectedImage!.path, replyTo: reply);
      } else {
        _chat.sendPrivate(to: _activeUser!, message: text, replyTo: reply);
      }
      _message.clear();
      setState(() => _selectedImage = null);
      _jumpBottom();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('Gagal kirim'), backgroundColor: Colors.red[800]));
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

  String _fmtTime(String? iso) {
    try {
      final dt = DateTime.tryParse(iso ?? '')?.toLocal();
      if (dt == null) return '';
      final now = DateTime.now();
      if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
        return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      }
      return '${dt.day}/${dt.month}';
    } catch (_) {
      return '';
    }
  }

  Widget _buildChatImage(String src) {
    final w = MediaQuery.of(context).size.width * 0.62;
    return ChatCachedImage(src: src, width: w, maxHeight: w * 1.25);
  }

  Widget _imagePlaceholder({bool loading = false}) {
    return Container(
      width: 160, height: 120, alignment: Alignment.center,
      decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(8), border: ComicStyle.border(2)),
      child: loading
          ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: _accent))
          : Icon(Icons.broken_image_outlined, color: _textSecondary, size: 32),
    );
  }

  bool _isRealMediaData(dynamic v) {
    if (v == null || v == false) return false;
    if (v is bool) return false;
    if (v is num) return false;
    final s = v.toString().trim();
    if (s.isEmpty) return false;
    final low = s.toLowerCase();
    if (low == 'false' || low == 'null' || low == '0' || low == 'undefined' ||
        low == 'none' || low == 'true' || low == '1') return false;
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
    if (msg['image'] == true) return true;
    return _isRealMediaData(msg['image']);
  }

  bool _msgHasAudio(Map msg) {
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
    if (text.isNotEmpty && !hasImg) {
      return {'id': msg['id'], 'from': msg['from']?.toString() ?? '', 'message': text, 'audio': false, 'image': false, 'type': 'text'};
    }
    if (hasAud && text.isEmpty) {
      return {'id': msg['id'], 'from': msg['from']?.toString() ?? '', 'message': '', 'audio': true, 'image': false, 'type': 'audio'};
    }
    if (hasImg) {
      return {'id': msg['id'], 'from': msg['from']?.toString() ?? '', 'message': text, 'audio': false, 'image': true, 'type': 'image'};
    }
    return {'id': msg['id'], 'from': msg['from']?.toString() ?? '', 'message': text, 'audio': false, 'image': false, 'type': 'text'};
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


  Widget _buildConversationList() {
    final q = _search.text.trim();
    final showSearch = q.isNotEmpty;

    return Column(children: [
      Container(
        color: _appBar,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: TextField(
          controller: _search,
          onChanged: _onSearchChanged,
          style: TextStyle(color: _textPrimary, fontSize: 15),
          decoration: InputDecoration(
            hintText: 'Cari username untuk chat baru...',
            hintStyle: TextStyle(color: _textSecondary),
            prefixIcon: Icon(Icons.search, color: _accent),
            suffixIcon: q.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close, color: _textSecondary, size: 18),
                    onPressed: () {
                      _search.clear();
                      setState(() {
                        _searchResults = [];
                        _searching = false;
                      });
                    },
                  )
                : null,
            filled: true,
            fillColor: _bg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
          ),
        ),
      ),
      Expanded(
        child: _connecting
            ? Center(child: CircularProgressIndicator(color: _accent))
            : showSearch
                ? _buildSearchResults()
                : _buildRecentChats(),
      ),
    ]);
  }

  Widget _buildSearchResults() {
    if (_searching) {
      return Center(child: CircularProgressIndicator(color: _accent));
    }
    if (_searchResults.isEmpty) {
      return Center(child: Text('Username tidak ditemukan', style: TextStyle(color: _textSecondary)));
    }
    return ListView.separated(
      itemCount: _searchResults.length,
      separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.white10),
      itemBuilder: (_, i) {
        final name = _searchResults[i];
        return ListTile(
          leading: _avatar(r: 22),
          title: Text(name, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
          subtitle: Text('Mulai chat', style: TextStyle(color: _textSecondary, fontSize: 12)),
          trailing: Icon(Icons.chat_bubble_outline, color: _accent, size: 18),
          onTap: () => _openChat(name),
        );
      },
    );
  }

  Widget _buildRecentChats() {
    if (_conversations.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Belum ada percakapan.\nCari username di atas untuk mulai chat.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _textSecondary, fontSize: 14),
          ),
        ),
      );
    }
    return ListView.separated(
      itemCount: _conversations.length,
      separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.white10),
      itemBuilder: (_, i) {
        final c = _conversations[i];
        final name = c['username']?.toString() ?? '';
        final last = c['lastMessage']?.toString() ?? '';
        final time = _fmtTime(c['time']?.toString());
        final count = _unread[_norm(name)] ?? _unread[name] ?? 0;
        return ListTile(
          leading: _avatar(r: 24),
          title: Text(name, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
          subtitle: Text(
            last.isEmpty ? ' ' : last,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: count > 0 ? _textPrimary : _textSecondary,
              fontSize: 13,
              fontWeight: count > 0 ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(time, style: TextStyle(color: count > 0 ? const Color(0xFF25D366) : _textSecondary, fontSize: 11, fontWeight: count > 0 ? FontWeight.w700 : FontWeight.normal)),
              const SizedBox(height: 4),
              if (count > 0)
                Container(
                  constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF25D366),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: const Color(0xFF25D366).withOpacity(0.5), blurRadius: 10),
                    ],
                  ),
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900, height: 1.1),
                  ),
                )
              else
                const SizedBox(height: 22),
            ],
          ),
          onTap: () => _openChat(name),
        );
      },
    );
  }

  
  void _showMsgActions(Map<String, dynamic> msg) {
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
    final timeStr = _fmtTime(msg['time']?.toString());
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
                Container(
                  margin: const EdgeInsets.only(top: 10),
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
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.62,
                              maxHeight: MediaQuery.of(context).size.width * 0.78,
                            ),
                            child: ChatCachedImage(
                              src: msg['image'].toString(),
                              width: MediaQuery.of(context).size.width * 0.62,
                              maxHeight: MediaQuery.of(context).size.width * 0.78,
                            ),
                          ),
                        ),
                      if (hasAudio)
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: hasImage ? 6 : 0),
                          child: VoiceNotePlayer(
                            audioData: msg['audio'].toString(),
                            durationSec: audioDur,
                            isMe: isMe,
                          ),
                        ),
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

  Widget _buildChatView() {
    return Stack(children: [
      Column(children: [
        Expanded(
          child: _messages.isEmpty
              ? Center(child: Text('Belum ada pesan. Mulai chat!', style: TextStyle(color: _textSecondary)))
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(0, 10, 0, 12),
                  itemCount: _messages.length,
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
            child: Row(children: [
              Expanded(child: _replyPreview(_replyTo!)),
              IconButton(icon: Icon(Icons.close, color: _textSecondary, size: 20), onPressed: () => setState(() => _replyTo = null)),
            ]),
          ),
        if (_selectedImage != null)
          Container(
            color: _appBar,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(_selectedImage!, width: 52, height: 52, fit: BoxFit.cover)),
              const SizedBox(width: 10),
              Expanded(child: Text(_sending ? 'Mengirim foto...' : 'Foto siap dikirim', style: TextStyle(color: _textPrimary))),
              if (!_sending) IconButton(icon: Icon(Icons.close, color: _textSecondary), onPressed: () => setState(() => _selectedImage = null)),
            ]),
          ),
        Container(
          color: _appBar,
          padding: EdgeInsets.only(left: 8, right: 8, top: 8, bottom: 8 + MediaQuery.of(context).padding.bottom),
          child: Row(children: [
            IconButton(
              icon: _picking
                  ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: _accent))
                  : Icon(Icons.image, color: _accent),
              onPressed: _pickImage,
            ),
            Expanded(
              child: Container(
                decoration: BoxDecoration(color: _inputBg, borderRadius: BorderRadius.circular(24), border: ComicStyle.border(2.2)),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: TextField(
                  controller: _message,
                  focusNode: _focus,
                  style: TextStyle(color: _textPrimary, fontSize: 15),
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: _inputBg,
                    hintText: 'Tulis pesan...',
                    hintStyle: TextStyle(color: _textSecondary),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  ),
                  cursorColor: _accent,
                ),
              ),
            ),
            const SizedBox(width: 4),
            VoiceRecordButton(
              enabled: !_sending,
              accent: _accent,
              onSend: (path, sec) async {
                if (_activeUser == null) return;
                setState(() => _sending = true);
                try {
                  await _chat.sendPrivateWithAudio(
                    to: _activeUser!,
                    audioPath: path,
                    durationSec: sec,
                    replyTo: _replyTo,
                  );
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
            const SizedBox(width: 4),
            CircleAvatar(
              backgroundColor: _accent,
              child: IconButton(
                icon: _sending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send, color: Colors.white, size: 18),
                onPressed: _sending ? null : _sendMessage,
              ),
            ),
          ]),
        ),
      ]),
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
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: _appBar,
        elevation: 0,
        iconTheme: IconThemeData(color: _textPrimary),
        leading: _activeUser != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() {
                  _activeUser = null;
                  _messages.clear();
                  _selectedImage = null;
                  _replyTo = null;
                  _showScrollBtn = false;
                }),
              )
            : null,
        title: _activeUser == null
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Chat Private', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w700, fontSize: 17)),
                Text(_connecting ? 'Menghubungkan...' : '$_status · ${_conversations.length} chat', style: TextStyle(color: _status == 'Online' ? _accent : _textSecondary, fontSize: 12)),
              ])
            : Row(children: [
                _avatar(r: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(_activeUser!, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w700, fontSize: 16), overflow: TextOverflow.ellipsis)),
              ]),
      ),
      body: _activeUser == null ? _buildConversationList() : _buildChatView(),
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    _message.dispose();
    _scroll.dispose();
    _focus.dispose();
    _sub?.cancel();
    _chat.disconnect();
    super.dispose();
  }
}

class _SwipeToReply extends StatefulWidget {
  final Widget child;
  final VoidCallback onReply;
  const _SwipeToReply({required this.child, required this.onReply});
  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply> {
  double _dx = 0;
  static const double _threshold = 56;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: widget.onReply,
      onHorizontalDragUpdate: (d) => setState(() => _dx = (_dx + d.delta.dx).clamp(-90.0, 90.0)),
      onHorizontalDragEnd: (_) {
        if (_dx.abs() >= _threshold) widget.onReply();
        setState(() => _dx = 0);
      },
      child: Stack(alignment: Alignment.centerLeft, children: [
        if (_dx.abs() > 12)
          Positioned(
            left: _dx < 0 ? null : 8,
            right: _dx < 0 ? 8 : null,
            child: Opacity(
              opacity: (_dx.abs() / _threshold).clamp(0.0, 1.0),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(color: Color(0xFF00A884), shape: BoxShape.circle),
                child: const Icon(Icons.reply, color: Colors.white, size: 16),
              ),
            ),
          ),
        Transform.translate(offset: Offset(_dx * 0.45, 0), child: widget.child),
      ]),
    );
  }
}
