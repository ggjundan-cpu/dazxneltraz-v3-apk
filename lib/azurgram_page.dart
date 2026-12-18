import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:video_player/video_player.dart';
import 'package:http/http.dart' as http;
import 'theme_manager.dart';
import 'app_background.dart';
import 'api.dart';

class AzurgramPage extends StatefulWidget {
  final String username;
  final String sessionKey;
  final String? avatarPath;

  const AzurgramPage({
    super.key,
    required this.username,
    required this.sessionKey,
    this.avatarPath,
  });

  @override
  State<AzurgramPage> createState() => _AzurgramPageState();
}

class _AzurgramPageState extends State<AzurgramPage> {
  int _tab = 0;
  int _activeVideoIndex = 0;
  final ImagePicker _picker = ImagePicker();
  final ScrollController _feedCtrl = ScrollController();

  List<Map<String, dynamic>> _stories = [];
  List<Map<String, dynamic>> _posts = [];
  List<String> _following = [];
  List<String> _followers = [];
  String? _myAvatar;
  String _bio = '';
  bool _loading = true;
  bool _loadingMore = false;

  Color get _bg => const Color(0xFF000000);
  Color get _card => const Color(0xFF121212);
  Color get _text => Colors.white;
  Color get _muted => Colors.white70;
  Color get _blue => const Color(0xFF0095F6);

  @override
  void initState() {
    super.initState();
    _myAvatar = widget.avatarPath;
    _feedCtrl.addListener(_onScroll);
    _bootstrap();
  }

  @override
  void dispose() {
    _feedCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_feedCtrl.position.pixels > _feedCtrl.position.maxScrollExtent - 400) {
      _loadMoreFeed();
    }
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    _myAvatar = prefs.getString('azurgram_avatar_${widget.username}') ?? widget.avatarPath;
    _bio = prefs.getString('azurgram_bio_${widget.username}') ?? '';
    _following = prefs.getStringList('azurgram_following_${widget.username}') ?? [];
    _followers = prefs.getStringList('azurgram_followers_${widget.username}') ?? [];

    try {
      final storiesRaw = prefs.getString('azurgram_stories_v2') ?? '[]';
      final postsRaw = prefs.getString('azurgram_posts_v2') ?? '[]';
      _stories = List<Map<String, dynamic>>.from(jsonDecode(storiesRaw));
      _posts = List<Map<String, dynamic>>.from(jsonDecode(postsRaw));
    } catch (_) {}

    _stories = _stories.where((s) {
      final media = s['media']?.toString() ?? '';
      final exp = s['expiresAt'];
      if (exp != null) {
        try {
          if (DateTime.parse(exp.toString()).isBefore(DateTime.now())) return false;
        } catch (_) {}
      }
      return media.isNotEmpty;
    }).toList();

    if (mounted) setState(() => _loading = false);

    // Cek PP tersimpan (azurgram / welcome) — jangan paksa terus menerus
    if (_myAvatar == null || _myAvatar!.isEmpty ||
        (!_myAvatar!.startsWith('http') && !File(_myAvatar!).existsSync())) {
      final welcome = prefs.getString('welcome_pp_${widget.username}');
      if (welcome != null && welcome.isNotEmpty &&
          (welcome.startsWith('http') || File(welcome).existsSync())) {
        _myAvatar = welcome;
        await prefs.setString('azurgram_avatar_${widget.username}', welcome);
      }
    }
    final hasPp = _myAvatar != null && _myAvatar!.isNotEmpty && (
      _myAvatar!.startsWith('http') || File(_myAvatar!).existsSync()
    );
    final forcedOnce = prefs.getBool('azurgram_pp_prompted_${widget.username}') ?? false;
    if (!hasPp && mounted && !forcedOnce) {
      await prefs.setBool('azurgram_pp_prompted_${widget.username}', true);
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) await _forceSetAvatar();
    }
    if (mounted) setState(() {});

    await _seedWorldFeed();
    await _syncStoriesFromServer();
    _tryRemote();
  }

  Future<void> _forceSetAvatar() async {
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Pasang foto profil', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        content: const Text(
          'Untuk memakai DAZXGRAM kamu wajib memasang foto profil dulu. Foto ini jadi logo akunmu di story & profil.',
          style: TextStyle(color: Colors.white70, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx, true);
            },
            child: const Text('Pilih foto', style: TextStyle(color: Color(0xFF0095F6), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _changeAvatar();
      // if still no avatar, prompt again once
      final hasPp = _myAvatar != null && _myAvatar!.isNotEmpty;
      if (!hasPp && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pasang foto profil dulu ya biar profilmu lengkap'), backgroundColor: Colors.redAccent),
        );
        await _forceSetAvatar();
      }
    }
  }

  Future<void> _syncStoriesFromServer() async {
    try {
      final res = await http
          .get(Uri.parse('${Api.api}/azurgram/stories?key=${widget.sessionKey}'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map && data['ok'] == true && data['stories'] is List) {
          final remote = List<Map<String, dynamic>>.from(data['stories']);
          if (mounted) {
            setState(() {
              final mine = _stories.where((s) => s['username'] == widget.username).toList();
              final others = remote.where((s) => s['username'] != widget.username).map((s) {
                final m = Map<String, dynamic>.from(s);
                final media = m['media']?.toString() ?? '';
                final av = m['avatar']?.toString() ?? '';
                if (media.startsWith('/')) m['media'] = '${Api.api}$media';
                if (av.startsWith('/')) m['avatar'] = '${Api.api}$av';
                return m;
              }).toList();
              // story baru dari user lain di depan (setelah milik sendiri)
              _stories = [...mine, ...others];
            });
            await _save();
          }
        }
      }
    } catch (_) {}
  }


  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    if (_myAvatar != null) {
      await prefs.setString('azurgram_avatar_${widget.username}', _myAvatar!);
    }
    await prefs.setString('azurgram_bio_${widget.username}', _bio);
    await prefs.setStringList('azurgram_following_${widget.username}', _following);
    await prefs.setStringList('azurgram_followers_${widget.username}', _followers);
    await prefs.setString('azurgram_stories_v2', jsonEncode(_stories));
    await prefs.setString('azurgram_posts_v2', jsonEncode(_posts));
  }

  Future<void> _seedWorldFeed() async {
    await _fetchTikTokFeed(reset: true);
  }

  Future<void> _loadMoreFeed() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    await _fetchTikTokFeed(reset: false);
    if (mounted) setState(() => _loadingMore = false);
  }

  Future<void> _tryRemote() async {
    try {
      final res = await http
          .get(Uri.parse('${Api.api}/azurgram/feed?key=${widget.sessionKey}'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map && data['ok'] == true) {
          if (mounted) {
            setState(() {
              if (data['stories'] is List) {
                _stories = List<Map<String, dynamic>>.from(data['stories']);
              }
            });
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchTikTokFeed({required bool reset}) async {
    await _fetchIndonesiaNews(reset: reset);
  }

  Future<void> _fetchIndonesiaNews({required bool reset}) async {
    final mapped = <Map<String, dynamic>>[];

    // Video real Indonesia via TikTok feed (region ID + sekitar)
    for (final region in ['ID', 'MY', 'SG']) {
      try {
        final uri = Uri.parse('https://www.tikwm.com/api/feed/list?region=$region&count=15');
        final res = await http
            .get(uri, headers: {
              'User-Agent': 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36',
              'Accept': 'application/json',
            })
            .timeout(const Duration(seconds: 18));
        if (res.statusCode != 200) continue;
        final body = jsonDecode(res.body);
        if (body is! Map || body['code'] != 0) continue;
        final raw = body['data'];
        if (raw is! List) continue;
        for (final item in raw) {
          if (item is! Map) continue;
          final author = item['author'] is Map ? Map<String, dynamic>.from(item['author']) : <String, dynamic>{};
          final videoId = item['video_id']?.toString() ?? '';
          // prioritaskan play (lebih stabil) lalu wmplay
          final play = item['wmplay']?.toString() ?? item['play']?.toString() ?? '';
          final cover = item['cover']?.toString() ?? item['origin_cover']?.toString() ?? '';
          if (videoId.isEmpty || play.isEmpty) continue;
          mapped.add({
            'id': videoId,
            'username': author['unique_id']?.toString() ?? author['nickname']?.toString() ?? 'user',
            'caption': item['title']?.toString() ?? '',
            'likes': item['digg_count'] is int ? item['digg_count'] : int.tryParse('${item['digg_count']}') ?? 0,
            'comments': item['comment_count'] is int ? item['comment_count'] : int.tryParse('${item['comment_count']}') ?? 0,
            'shares': item['share_count'] is int ? item['share_count'] : 0,
            'liked': false,
            'saved': false,
            'image': cover,
            'video': play,
            'avatar': author['avatar']?.toString() ?? '',
            'time': _relativeTime(item['create_time']),
            'verified': false,
            'source': 'tiktok',
            'isNews': false,
            'nickname': author['nickname']?.toString() ?? '',
          });
        }
        if (mapped.length >= 12) break;
      } catch (_) {}
    }

    // Community posts dari server Azurgram (paling atas)
    List<Map<String, dynamic>> community = [];
    try {
      final res = await http
          .get(Uri.parse('${Api.api}/azurgram/posts?key=${widget.sessionKey}'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body is Map && body['ok'] == true && body['posts'] is List) {
          for (final raw in body['posts']) {
            if (raw is! Map) continue;
            final m = Map<String, dynamic>.from(raw);
            final img = m['image']?.toString() ?? '';
            if (img.startsWith('/')) m['image'] = '${Api.api}$img';
            final av = m['avatar']?.toString() ?? '';
            if (av.startsWith('/')) m['avatar'] = '${Api.api}$av';
            m['isNews'] = false;
            m['source'] = 'azurgram';
            community.add(m);
          }
        }
      }
    } catch (_) {}

    if (mapped.isEmpty && community.isEmpty) return;

    if (mounted) {
      setState(() {
        final mine = _posts
            .where((p) => p['username'] == widget.username && p['source'] == 'azurgram')
            .toList();
        final seen = <String>{};
        final combined = <Map<String, dynamic>>[];
        for (final p in [...mine, ...community, ...mapped]) {
          final id = p['id']?.toString() ?? '';
          if (id.isNotEmpty && seen.contains(id)) continue;
          if (id.isNotEmpty) seen.add(id);
          combined.add(p);
        }
        if (reset) {
          _posts = combined;
        } else {
          for (final p in combined) {
            final id = p['id']?.toString();
            if (id != null && _posts.any((e) => e['id'] == id)) continue;
            _posts.add(p);
          }
        }
      });
      await _save();
    }
  }

  Future<List<Map<String, dynamic>>> _fetchComments(String videoId) async {
    try {
      final uri = Uri.parse('https://www.tikwm.com/api/comment/list?url=$videoId&count=30');
      final res = await http
          .get(uri, headers: {
            'User-Agent': 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36',
            'Accept': 'application/json',
          })
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return [];
      final body = jsonDecode(res.body);
      if (body is! Map || body['code'] != 0) return [];
      final data = body['data'];
      final list = data is Map ? data['comments'] : null;
      if (list is! List) return [];
      return list.whereType<Map>().map((c) {
        final user = c['user'] is Map ? Map<String, dynamic>.from(c['user']) : <String, dynamic>{};
        return {
          'text': c['text']?.toString() ?? '',
          'likes': c['digg_count'] ?? 0,
          'username': user['unique_id']?.toString() ?? user['nickname']?.toString() ?? 'user',
          'nickname': user['nickname']?.toString() ?? '',
          'avatar': user['avatar']?.toString() ?? '',
        };
      }).toList();
    } catch (_) {
      return [];
    }
  }

  void _openComments(Map<String, dynamic> post) {
    if (post['isNews'] == true || post['source'] == 'bmkg' || post['source'] == 'news') {
      final link = post['link']?.toString() ?? '';
      showModalBottomSheet(
        context: context,
        backgroundColor: const Color(0xFF121212),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(post['username']?.toString() ?? 'Berita', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 10),
              Text(post['caption']?.toString() ?? '', style: const TextStyle(color: Colors.white70, height: 1.4)),
              if (link.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Sumber resmi', style: const TextStyle(color: Color(0xFF0095F6), fontSize: 12)),
              ],
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF121212),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) {
        return SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.7,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _fetchComments(post['id']?.toString() ?? ''),
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(color: Color(0xFF0095F6)));
              }
              final comments = snap.data ?? [];
              return Column(
                children: [
                  const SizedBox(height: 10),
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Komentar · ${_formatCount(post['comments'] ?? comments.length)}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                  const Divider(color: Colors.white12, height: 1),
                  Expanded(
                    child: comments.isEmpty
                        ? const Center(child: Text('Belum ada komentar', style: TextStyle(color: Colors.white54)))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            itemCount: comments.length,
                            itemBuilder: (_, i) {
                              final c = comments[i];
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _avatarWidget(c['username']?.toString() ?? '', c['avatar']?.toString(), 36),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          RichText(
                                            text: TextSpan(children: [
                                              TextSpan(
                                                text: '${c['username']} ',
                                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                                              ),
                                              TextSpan(
                                                text: c['text']?.toString() ?? '',
                                                style: const TextStyle(color: Colors.white, fontSize: 13),
                                              ),
                                            ]),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${c['likes'] ?? 0} suka',
                                            style: const TextStyle(color: Colors.white38, fontSize: 11),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.favorite_border, color: Colors.white38, size: 16),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _changeAvatar() async {
    final x = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (x == null) return;
    setState(() => _myAvatar = x.path);
    await _save();
    // simpan path juga sebagai welcome_pp agar dashboard ikut
    try {
      final prefs = await SharedPreferences.getInstance();
      // salin permanen ke app dir biar PP tidak hilang
      String persist = x.path;
      try {
        final dir = await getApplicationDocumentsDirectory();
        final dest = File('${dir.path}/azurgram_avatar_${widget.username}${p.extension(x.path)}');
        await File(x.path).copy(dest.path);
        persist = dest.path;
      } catch (_) {}
      await prefs.setString('welcome_pp_${widget.username}', persist);
      await prefs.setString('azurgram_avatar_${widget.username}', persist);
      _myAvatar = persist;
    } catch (_) {}
    // upload ke server (base64) biar user lain bisa lihat
    try {
      final bytes = await File(x.path).readAsBytes();
      final b64 = base64Encode(bytes);
      await http.post(
        Uri.parse('${Api.api}/azurgram/avatar'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'key': widget.sessionKey,
          'username': widget.username,
          'avatar_b64': b64,
        }),
      ).timeout(const Duration(seconds: 15));
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diganti'), backgroundColor: Color(0xFF0095F6)),
      );
    }
  }

  Future<void> _addStory() async {
    final hasPp = _myAvatar != null && _myAvatar!.isNotEmpty;
    if (!hasPp) {
      await _forceSetAvatar();
      return;
    }
    final x = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (x == null) return;
    final story = {
      'username': widget.username,
      'avatar': _myAvatar ?? '',
      'media': x.path,
      'seen': false,
      'isMe': true,
      'expiresAt': DateTime.now().add(const Duration(hours: 24)).toIso8601String(),
    };
    setState(() {
      _stories.removeWhere((s) => s['username'] == widget.username);
      _stories.insert(0, story);
    });
    await _save();
    try {
      final bytes = await File(x.path).readAsBytes();
      final b64 = base64Encode(bytes);
      await http.post(
        Uri.parse('${Api.api}/azurgram/story'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'key': widget.sessionKey,
          'username': widget.username,
          'avatar_b64': _myAvatar != null && File(_myAvatar!).existsSync()
              ? base64Encode(await File(_myAvatar!).readAsBytes())
              : '',
          'media_b64': b64,
          'expiresAt': story['expiresAt'],
        }),
      ).timeout(const Duration(seconds: 20));
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Story kamu sudah tayang'), backgroundColor: Colors.green),
      );
    }
  }

  Future<void> _addPost() async {
    final x = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (x == null) return;
    final captionCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        title: Text('Postingan baru', style: TextStyle(color: _text)),
        content: TextField(
          controller: captionCtrl,
          style: TextStyle(color: _text),
          maxLines: 3,
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF1A1A1A),
            hintText: 'Tulis caption...',
            hintStyle: TextStyle(color: _muted),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _muted.withOpacity(0.3))),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Batal', style: TextStyle(color: _muted))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Bagikan', style: TextStyle(color: _blue))),
        ],
      ),
    );
    if (ok != true) return;
    final post = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'username': widget.username,
      'caption': captionCtrl.text.trim(),
      'likes': 0,
      'comments': 0,
      'liked': false,
      'saved': false,
      'image': x.path,
      'video': '',
      'avatar': _myAvatar ?? '',
      'time': 'Baru saja',
      'verified': false,
      'source': 'azurgram',
      'isNews': false,
    };
    setState(() {
      _posts.insert(0, post);
    });
    await _save();
    try {
      final bytes = await File(x.path).readAsBytes();
      final b64 = base64Encode(bytes);
      String avB64 = '';
      if (_myAvatar != null && File(_myAvatar!).existsSync()) {
        avB64 = base64Encode(await File(_myAvatar!).readAsBytes());
      }
      await http.post(
        Uri.parse('${Api.api}/azurgram/post'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'key': widget.sessionKey,
          'username': widget.username,
          'caption': post['caption'],
          'image_b64': b64,
          'avatar_b64': avB64,
          'id': post['id'],
        }),
      ).timeout(const Duration(seconds: 20));
    } catch (_) {}
  }

  void _toggleFollow(String user) {
    if (user == widget.username) return;
    setState(() {
      if (_following.contains(user)) {
        _following.remove(user);
      } else {
        _following.add(user);
      }
    });
    _save();
  }

  Future<void> _deletePost(int i) async {
    if (i < 0 || i >= _posts.length) return;
    final p = _posts[i];
    if (p['username'] != widget.username) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Hapus postingan?', style: TextStyle(color: Colors.white)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok == true && mounted) {
      setState(() => _posts.removeAt(i));
      await _save();
    }
  }

  Future<void> _sharePost(Map<String, dynamic> p) async {
    final caption = p['caption']?.toString() ?? '';
    final user = p['username']?.toString() ?? '';
    final text = 'Postingan @$user di Azurgram\n$caption'.trim();
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Teks postingan disalin untuk dibagikan'), backgroundColor: Color(0xFF0095F6)),
        );
      }
    } catch (_) {}
  }

  void _toggleLike(int i) {
    setState(() {
      final p = _posts[i];
      final liked = p['liked'] == true;
      p['liked'] = !liked;
      p['likes'] = (p['likes'] as int? ?? 0) + (liked ? -1 : 1);
      _save();
    });
    _save();
  }

  void _toggleSave(int i) {
    setState(() {
      _posts[i]['saved'] = !(_posts[i]['saved'] == true);
    });
    _save();
  }

  Future<void> _editBio() async {
    final c = TextEditingController(text: _bio);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        title: Text('Bio', style: TextStyle(color: _text)),
        content: TextField(
          controller: c,
          style: const TextStyle(color: Color(0xFFE8EEF8)),
          maxLines: 3,
          cursorColor: const Color(0xFF5B8CFF),
          decoration: InputDecoration(
            hintText: 'Ceritakan tentang diri Anda',
            hintStyle: TextStyle(color: _muted),
            filled: true,
            fillColor: const Color(0xFF1A2332),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2A3548))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2A3548))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF5B8CFF))),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Simpan', style: TextStyle(color: _blue))),
        ],
      ),
    );
    if (ok == true) {
      setState(() => _bio = c.text.trim());
      await _save();
    }
  }

  void _viewStory(Map<String, dynamic> s) {
    final media = s['media']?.toString() ?? '';
    final uname = s['username']?.toString() ?? '';
    // ring padam setelah dilihat (seperti IG)
    setState(() {
      for (final st in _stories) {
        if (st['username'] == uname) st['seen'] = true;
      }
    });
    _save();
    showDialog(
      context: context,
      barrierColor: Colors.black,
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.pop(ctx),
        child: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (media.isNotEmpty && File(media).existsSync())
                  Image.file(File(media), fit: BoxFit.contain)
                else if (media.startsWith('http'))
                  Image.network(media, fit: BoxFit.contain)
                else
                  const Center(child: Icon(Icons.image, color: Colors.white54, size: 64)),
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Row(
                    children: [
                      _avatarWidget(s['username']?.toString() ?? '', s['avatar']?.toString(), 32),
                      const SizedBox(width: 8),
                      Text(s['username']?.toString() ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, color: Colors.white)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    setState(() => s['seen'] = true);
    _save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            if (_tab == 0) _topHomeBar(),
            if (_tab == 4) _topProfileBar(),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF0095F6)))
                  : IndexedStack(
                      index: _tab,
                      children: [
                        _buildHome(),
                        _buildSearch(),
                        _buildCreate(),
                        _buildReels(),
                        _buildProfile(),
                      ],
                    ),
            ),
            _bottomNav(),
          ],
        ),
      ),
    );
  }

  Widget _topHomeBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          ),
          const Text(
            'DAZXGRAM',
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 0.5),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => setState(() => _tab = 4),
            icon: const Icon(Icons.person_outline_rounded, color: Colors.white),
            tooltip: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _topProfileBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Row(
        children: [
          IconButton(onPressed: () => setState(() => _tab = 0), icon: const Icon(Icons.add, color: Colors.white, size: 28)),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline, color: Colors.white, size: 16),
                const SizedBox(width: 6),
                Text(widget.username, style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  shadows: [
                    Shadow(color: Colors.black, blurRadius: 6, offset: Offset(0, 1)),
                    Shadow(color: Colors.black87, blurRadius: 2),
                  ],
                )),
                const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 18),
              ],
            ),
          ),
          IconButton(onPressed: () {}, icon: const Icon(Icons.alternate_email, color: Colors.white)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.menu, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildHome() {
    final activeStories = _stories.where((s) => (s['media']?.toString() ?? '').isNotEmpty).toList();
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n is ScrollUpdateNotification || n is ScrollEndNotification) {
          // header stories ~ 110px, tiap post ~ lebar layar + header ~ media size
          final mediaH = MediaQuery.of(context).size.width + 120.0;
          final offset = _feedCtrl.hasClients ? _feedCtrl.offset : 0.0;
          final idx = ((offset - 80) / mediaH).floor().clamp(0, _posts.isEmpty ? 0 : _posts.length - 1);
          if (idx != _activeVideoIndex && _posts.isNotEmpty) {
            setState(() => _activeVideoIndex = idx);
          }
        }
        return false;
      },
      child: ListView(
        controller: _feedCtrl,
        physics: const BouncingScrollPhysics(),
        children: [
          AzurgramStoriesBar(
            username: widget.username,
            avatarPath: _myAvatar,
            stories: activeStories,
            onAddStory: _addStory,
            onOpenStory: _viewStory,
            showOnlyRealStories: true,
          ),
          const Divider(color: Colors.white12, height: 1),
          ...List.generate(_posts.length, (i) => _postCard(_posts[i], i)),
          if (_loadingMore)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(color: Color(0xFF0095F6), strokeWidth: 2)),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _postCard(Map<String, dynamic> p, int index) {
    final user = p['username']?.toString() ?? 'user';
    final img = p['image']?.toString() ?? '';
    final video = p['video']?.toString() ?? '';
    final liked = p['liked'] == true;
    final saved = p['saved'] == true;
    final following = _following.contains(user) || user == widget.username;
    final avatar = p['avatar']?.toString() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              _avatarWidget(user, user == widget.username ? _myAvatar : avatar, 36),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  children: [
                    Text(user, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                    if (p['verified'] == true) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified, color: Color(0xFF0095F6), size: 14),
                    ],
                  ],
                ),
              ),
              if (user != widget.username)
                GestureDetector(
                  onTap: () => _toggleFollow(user),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: following ? Colors.transparent : _blue,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: following ? Colors.white24 : _blue),
                    ),
                    child: Text(
                      following ? 'Mengikuti' : 'Ikuti',
                      style: TextStyle(color: following ? Colors.white : Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              const SizedBox(width: 8),
            ],
          ),
        ),
        AspectRatio(
          aspectRatio: 0.8,
          child: video.isNotEmpty
              ? (index == _activeVideoIndex
                  ? _NetworkVideo(key: ValueKey('vid_${index}_${video.hashCode}'), url: video, cover: img, active: true)
                  : (img.startsWith('http')
                      ? Image.network(img, fit: BoxFit.cover, width: double.infinity, height: double.infinity,
                          headers: const {'User-Agent': 'Mozilla/5.0'},
                          errorBuilder: (_, __, ___) => Container(color: Colors.black))
                      : Container(color: Colors.black)))
              : img.startsWith('http')
                  ? Image.network(
                      img,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      headers: const {'User-Agent': 'Mozilla/5.0', 'Accept': 'image/*'},
                      loadingBuilder: (c, child, prog) {
                        if (prog == null) return child;
                        return Container(
                          color: const Color(0xFF1A1A1A),
                          child: const Center(child: CircularProgressIndicator(color: Colors.white24, strokeWidth: 2)),
                        );
                      },
                      errorBuilder: (_, __, ___) => _newsPlaceholder(p),
                    )
                  : (img.isNotEmpty && File(img).existsSync())
                      ? Image.file(File(img), fit: BoxFit.cover, width: double.infinity)
                      : _newsPlaceholder(p),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => _toggleLike(index),
                child: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? Colors.redAccent : Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              GestureDetector(
                onTap: () => _openComments(p),
                child: const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),
              GestureDetector(
                onTap: () => _sharePost(p),
                child: const Icon(Icons.send_outlined, color: Colors.white, size: 24),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _toggleSave(index),
                child: Icon(saved ? Icons.bookmark : Icons.bookmark_border, color: Colors.white, size: 26),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 2),
          child: Text(_formatCount(p['likes'] ?? 0) + ' suka', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
        ),
        if ((p['comments'] ?? 0) != 0)
          GestureDetector(
            onTap: () => _openComments(p),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
              child: Text(
                'Lihat semua ${_formatCount(p['comments'])} komentar',
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ),
          ),
        if ((p['caption'] ?? '').toString().isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
            child: RichText(
              text: TextSpan(children: [
                TextSpan(text: '$user ', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                TextSpan(text: p['caption'].toString(), style: const TextStyle(color: Colors.white, fontSize: 13)),
              ]),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
          child: Text(p['time']?.toString() ?? '', style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ),
      ],
    );
  }

  Widget _imgPlaceholder() => Container(color: _card, child: const Center(child: Icon(Icons.image_outlined, color: Colors.white24, size: 48)));

  Widget _newsPlaceholder(Map<String, dynamic> p) {
    final title = p['newsTitle']?.toString() ?? p['username']?.toString() ?? 'Berita';
    final cap = p['caption']?.toString() ?? '';
    final sub = p['newsSub']?.toString() ?? (cap.contains('\n') ? cap.split('\n').first : cap);
    return Container(
      width: double.infinity,
      color: const Color(0xFF15202B),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            p['source'] == 'bmkg' ? Icons.public : Icons.newspaper_rounded,
            color: const Color(0xFF0095F6),
            size: 48,
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            sub,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.35),
          ),
        ],
      ),
    );
  }



  String _relativeTime(dynamic ts) {
    try {
      int sec;
      if (ts is int) {
        sec = ts;
      } else {
        sec = int.tryParse('$ts') ?? 0;
      }
      if (sec <= 0) return '';
      // tiktok create_time is unix seconds
      if (sec > 1000000000000) sec = sec ~/ 1000;
      final dt = DateTime.fromMillisecondsSinceEpoch(sec * 1000);
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'Baru saja';
      if (diff.inMinutes < 60) return '${diff.inMinutes} mnt';
      if (diff.inHours < 24) return '${diff.inHours} jam';
      if (diff.inDays < 7) return '${diff.inDays} hari';
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return '';
    }
  }

  String _formatCount(dynamic n) {
    final v = n is int ? n : int.tryParse('$n') ?? 0;
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}jt';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}rb';
    return '$v';
  }

  Widget _buildSearch() {
    return _AzurgramSearchTab(
      sessionKey: widget.sessionKey,
      myUsername: widget.username,
      following: _following,
      onToggleFollow: _toggleFollow,
      avatarBuilder: _avatarWidget,
      blue: _blue,
    );
  }

  Widget _buildCreate() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Buat', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 24),
            _createBtn(Icons.grid_on_rounded, 'Postingan', _addPost),
            const SizedBox(height: 12),
            _createBtn(Icons.amp_stories_outlined, 'Story', _addStory),
            const SizedBox(height: 12),
            _createBtn(Icons.person_outline, 'Ganti foto profil', _changeAvatar),
          ],
        ),
      ),
    );
  }

  Widget _createBtn(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: const Color(0xFF1A1A1A),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 26),
              const SizedBox(width: 14),
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
              const Spacer(),
              const Icon(Icons.chevron_right, color: Colors.white54),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReels() {
    final reels = _posts.where((p) => (p['video']?.toString() ?? '').isNotEmpty || (p['image']?.toString() ?? '').startsWith('http')).take(8).toList();
    if (reels.isEmpty) {
      return const Center(child: Text('Reels kosong', style: TextStyle(color: Colors.white54)));
    }
    return _ReelsPageView(reels: reels);
  }

  Widget _buildProfile() {
    final myPosts = _posts.where((p) => p['username'] == widget.username).toList();
    return ListView(
      physics: const BouncingScrollPhysics(),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              GestureDetector(
                onTap: _changeAvatar,
                child: Stack(
                  children: [
                    _avatarWidget(widget.username, _myAvatar, 86),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: _blue, shape: BoxShape.circle, border: Border.all(color: Colors.black, width: 2)),
                        child: const Icon(Icons.add, color: Colors.white, size: 14),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _stat(myPosts.length.toString(), 'postingan'),
                    _stat(_formatCount(_followers.isEmpty ? 0 : _followers.length), 'pengikut'),
                    _stat(_following.length.toString(), 'mengikuti'),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.username, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
              if (_bio.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(_bio, style: const TextStyle(color: Colors.white, fontSize: 13)),
              ] else
                Text('DAZXGRAM · Dazxneltraz V3 Network', style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: _outlineBtn('Edit profil', () async {
                  await _changeAvatar();
                  await _editBio();
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _outlineBtn('Bagikan profil', () {
                  Clipboard.setData(ClipboardData(text: 'azurgram://${widget.username}'));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link profil disalin')));
                }),
              ),
              const SizedBox(width: 8),
              _outlineIcon(Icons.person_add_outlined, () => setState(() => _tab = 1)),
            ],
          ),
        ),
        const Divider(color: Colors.white12, height: 1),
        Row(
          children: [
            Expanded(child: Icon(Icons.grid_on, color: Colors.white, size: 24)),
            Expanded(child: Icon(Icons.video_collection_outlined, color: Colors.white38, size: 24)),
            Expanded(child: Icon(Icons.person_pin_outlined, color: Colors.white38, size: 24)),
          ],
        ),
        const Divider(color: Colors.white12, height: 1),
        if (myPosts.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
            child: Column(
              children: [
                const Text('Buat postingan pertama\nAnda', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, height: 1.3)),
                const SizedBox(height: 10),
                Text('Buat ruang ini sesuai selera Anda.', style: TextStyle(color: Colors.white.withOpacity(0.6))),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _addPost,
                  style: ElevatedButton.styleFrom(backgroundColor: _blue, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12)),
                  child: const Text('Buat', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 32),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Lengkapi profil Anda', style: TextStyle(color: Colors.white.withOpacity(0.9), fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _completeCard(Icons.person_outline, 'Tambahkan foto profil', 'Pilih foto profil', _changeAvatar)),
                    const SizedBox(width: 10),
                    Expanded(child: _completeCard(Icons.chat_bubble_outline, 'Tambahkan Biografi', 'Ceritakan tentang diri Anda', _editBio)),
                  ],
                ),
              ],
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: myPosts.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
            ),
            itemBuilder: (_, i) {
              final img = myPosts[i]['image']?.toString() ?? '';
              if (img.startsWith('http')) return Image.network(img, fit: BoxFit.cover);
              if (img.isNotEmpty && File(img).existsSync()) return Image.file(File(img), fit: BoxFit.cover);
              return Container(color: _card, child: const Icon(Icons.image, color: Colors.white24));
            },
          ),
      ],
    );
  }

  Widget _completeCard(IconData icon, String title, String sub, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFF1A1A1A), borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
            const SizedBox(height: 4),
            Text(sub, textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _outlineBtn(String label, VoidCallback onTap) {
    return Material(
      color: const Color(0xFF1A1A1A),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Center(child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13))),
        ),
      ),
    );
  }

  Widget _outlineIcon(IconData icon, VoidCallback onTap) {
    return Material(
      color: const Color(0xFF1A1A1A),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(padding: const EdgeInsets.all(10), child: Icon(icon, color: Colors.white, size: 20)),
      ),
    );
  }

  Widget _stat(String v, String l) {
    return Column(
      children: [
        Text(v, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
        Text(l, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  Widget _bottomNav() {
    final icons = [
      Icons.home_filled,
      Icons.search,
      Icons.add_box_outlined,
      Icons.video_collection_outlined,
      Icons.person,
    ];
    return Container(
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Colors.white12))),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(5, (i) {
          return IconButton(
            onPressed: () => setState(() => _tab = i),
            icon: Icon(icons[i], color: _tab == i ? Colors.white : Colors.white54, size: 26),
          );
        }),
      ),
    );
  }

  Widget _avatarWidget(String name, String? path, double size) {
    if (path != null && path.isNotEmpty) {
      if (path.startsWith('http')) {
        return ClipOval(
          child: Image.network(
            path,
            width: size,
            height: size,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            headers: const {'User-Agent': 'Mozilla/5.0', 'Accept': 'image/*'},
            errorBuilder: (_, __, ___) => _letterAvatar(name, size),
            loadingBuilder: (c, child, prog) {
              if (prog == null) return child;
              return _letterAvatar(name, size);
            },
          ),
        );
      }
      if (File(path).existsSync()) {
        return ClipOval(child: Image.file(File(path), width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true));
      }
    }
    return _letterAvatar(name, size);
  }

  Widget _letterAvatar(String name, double size) {
    // default PP seperti IG (siluet), bukan huruf
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF2A2A2A)),
      child: Icon(Icons.person, color: Colors.white38, size: size * 0.55),
    );
  }
}

class _NetworkVideo extends StatefulWidget {
  final String url;
  final bool autoplay;
  final bool active;
  final String? cover;
  const _NetworkVideo({super.key, required this.url, this.autoplay = false, this.active = true, this.cover});

  @override
  State<_NetworkVideo> createState() => _NetworkVideoState();
}

class _NetworkVideoState extends State<_NetworkVideo> with WidgetsBindingObserver {
  VideoPlayerController? _c;
  bool _ready = false;
  bool _error = false;
  bool _paused = false;
  bool _buffering = true;
  bool _speeding = false;
  int _retry = 0;
  late bool _shouldAutoplay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _shouldAutoplay = widget.autoplay && widget.active;
    _boot();
  }

  @override
  void didUpdateWidget(_NetworkVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Handle active/autoplay changes
    if (oldWidget.active != widget.active || oldWidget.autoplay != widget.autoplay) {
      _shouldAutoplay = widget.autoplay && widget.active;
      if (_c != null && _ready) {
        if (widget.active && _shouldAutoplay && !_c!.value.isPlaying) {
          _c?.play().catchError((_) {});
        } else if (!widget.active && _c!.value.isPlaying) {
          _c?.pause().catchError((_) {});
        }
      }
    }
    // Re-init if URL changed
    if (oldWidget.url != widget.url) {
      _retry = 0;
      _init();
    }
  }

  Future<void> _boot() async {
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    await _init();
  }

  Future<void> _init() async {
    final old = _c;
    _c = null;
    try { await old?.dispose(); } catch (_) {}

    if (!mounted) return;
    setState(() {
      _ready = false;
      _error = false;
      _buffering = true;
      _paused = !_shouldAutoplay;
      _speeding = false;
    });

    try {
      final c = VideoPlayerController.networkUrl(
        Uri.parse(widget.url),
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true, // Allow multiple videos to exist
          allowBackgroundPlayback: false,
        ),
        httpHeaders: {
          'User-Agent': 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
          'Referer': 'https://www.tiktok.com/',
          'Origin': 'https://www.tiktok.com',
          'Accept': '*/*',
          'Accept-Language': 'id-ID,id;q=0.9,en;q=0.8',
        },
      );
      _c = c;

      void listener() {
        if (!mounted || _c == null) return;
        final v = _c!.value;
        final buf = v.isBuffering;
        if (buf != _buffering) {
          setState(() => _buffering = buf);
        }
      }

      c.addListener(listener);
      
      // Initialize with timeout
      try {
        await c.initialize().timeout(const Duration(seconds: 25));
      } on TimeoutException {
        throw Exception('Video initialization timeout');
      }
      
      if (!mounted || _c != c) {
        try { await c.dispose(); } catch (_) {}
        return;
      }
      
      // Set video properties
      try {
        await c.setLooping(true);
        await c.setVolume(1.0);
        await c.setPlaybackSpeed(1.0);
      } catch (_) {}
      
      setState(() {
        _ready = true;
        _buffering = false;
        _error = false;
      });
      
      // Only play if should autoplay
      if (_shouldAutoplay && widget.active) {
        try {
          await c.play();
        } catch (_) {
          setState(() => _paused = true);
        }
      }
    } catch (e) {
      try { await _c?.dispose(); } catch (_) {}
      _c = null;
      if (!mounted) return;
      if (_retry < 3) {
        _retry++;
        await Future<void>.delayed(Duration(milliseconds: 800 + (_retry * 200)));
        if (mounted) await _init();
        return;
      }
      setState(() {
        _error = true;
        _buffering = false;
        _ready = false;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final c = _c;
    _c = null;
    try { c?.pause(); } catch (_) {}
    try { c?.dispose(); } catch (_) {}
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_c == null || !_ready) return;
    
    if (state == AppLifecycleState.paused) {
      _c?.pause().catchError((_) {});
    } else if (state == AppLifecycleState.resumed && _shouldAutoplay && widget.active) {
      _c?.play().catchError((_) {});
    }
  }

  Future<void> _toggle() async {
    final c = _c;
    if (c == null || !_ready) return;
    try {
      if (c.value.isPlaying) {
        await c.pause();
        if (mounted) setState(() => _paused = true);
      } else {
        await c.setPlaybackSpeed(1.0);
        await c.play();
        if (mounted) setState(() { _paused = false; _speeding = false; });
      }
    } catch (_) {}
  }

  Future<void> _startSpeed() async {
    final c = _c;
    if (c == null || !_ready) return;
    try {
      await c.setPlaybackSpeed(2.0);
      if (!c.value.isPlaying) await c.play();
      if (mounted) setState(() { _speeding = true; _paused = false; });
    } catch (_) {}
  }

  Future<void> _endSpeed() async {
    final c = _c;
    if (c == null || !_ready) return;
    try {
      await c.setPlaybackSpeed(1.0);
      if (mounted) setState(() => _speeding = false);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    Widget cover() {
      if (widget.cover != null && widget.cover!.startsWith('http')) {
        return Image.network(
          widget.cover!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          headers: const {'User-Agent': 'Mozilla/5.0'},
          errorBuilder: (_, __, ___) => Container(color: Colors.black),
        );
      }
      return Container(color: Colors.black);
    }

    if (_error) {
      return Stack(
        fit: StackFit.expand,
        children: [
          cover(),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.replay_rounded, color: Colors.white70, size: 40),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () {
                    _retry = 0;
                    _init();
                  },
                  child: const Text('Coba lagi', style: TextStyle(color: Color(0xFF0095F6), fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      onLongPressStart: (_) => _startSpeed(),
      onLongPressEnd: (_) => _endSpeed(),
      onLongPressCancel: () => _endSpeed(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_ready && _c != null && _c!.value.isInitialized)
            ColoredBox(
              color: Colors.black,
              child: FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: _c!.value.size.width,
                  height: _c!.value.size.height,
                  child: VideoPlayer(_c!),
                ),
              ),
            )
          else
            cover(),
          if (_buffering)
            const Center(child: SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54))),
          if (_paused && _ready && !_speeding)
            const Center(
              child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 72, shadows: [Shadow(color: Colors.black87, blurRadius: 16)]),
            ),
          if (_speeding)
            Positioned(
              top: 14,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                  child: const Text('2x', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AzurgramStoriesBar extends StatelessWidget {
  final String username;
  final String? avatarPath;
  final List<Map<String, dynamic>> stories;
  final VoidCallback onAddStory;
  final void Function(Map<String, dynamic> story)? onOpenStory;
  final bool compact;
  final bool showOnlyRealStories;

  const AzurgramStoriesBar({
    super.key,
    required this.username,
    this.avatarPath,
    required this.stories,
    required this.onAddStory,
    this.onOpenStory,
    this.compact = false,
    this.showOnlyRealStories = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = compact ? 62.0 : 68.0;
    final isLight = AppTheme.instance.isLight;
    // sort: yang punya PP dulu, lalu hasStory, max 10
    final real = List<Map<String, dynamic>>.from(stories);
    real.sort((a, b) {
      final avA = (a['avatar']?.toString() ?? '').isNotEmpty;
      final avB = (b['avatar']?.toString() ?? '').isNotEmpty;
      if (avA != avB) return avA ? -1 : 1;
      final stA = a['hasStory'] == true;
      final stB = b['hasStory'] == true;
      if (stA != stB) return stA ? -1 : 1;
      return 0;
    });
    final limited = real.take(10).toList();

    return SizedBox(
      height: size + 28,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        itemCount: 1 + limited.length,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _meStory(size, isLight);
          }
          final s = limited[index - 1];
          return _otherStory(s, size, isLight);
        },
      ),
    );
  }

  Widget _meStory(double size, bool isLight) {
    // IG style: hanya lingkaran + logo, tanpa PP
    return GestureDetector(
      onTap: onAddStory,
      child: Padding(
        padding: const EdgeInsets.only(right: 14),
        child: Column(
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isLight ? const Color(0xFFF0F4F8) : const Color(0xFF1A1A1A),
                border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
                boxShadow: isLight
                    ? const [BoxShadow(color: Color(0xFF0A0A0A), offset: Offset(2, 2), blurRadius: 0)]
                    : null,
              ),
              child: Icon(Icons.add_rounded, color: isLight ? const Color(0xFF0A0A0A) : Colors.white, size: size * 0.42),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: size + 6,
              child: Text(
                'Cerita Saya',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isLight ? const Color(0xFF0A0A0A) : Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _otherStory(Map<String, dynamic> s, double size, bool isLight) {
    final media = s['media']?.toString() ?? '';
    final hasStory = s['hasStory'] == true || media.isNotEmpty;
    final seen = !hasStory || s['seen'] == true;
    final name = s['username']?.toString() ?? 'user';
    final avatar = s['avatar']?.toString() ?? '';

    return GestureDetector(
      onTap: () => onOpenStory?.call(s),
      child: Padding(
        padding: const EdgeInsets.only(right: 14),
        child: Column(
          children: [
            Container(
              width: size,
              height: size,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: seen
                    ? null
                    : const LinearGradient(
                        colors: [Color(0xFFF58529), Color(0xFFDD2A7B), Color(0xFF8134AF), Color(0xFF515BD4)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                border: seen
                    ? Border.all(color: isLight ? const Color(0xFF0A0A0A) : Colors.white24, width: isLight ? 2 : 1.5)
                    : null,
              ),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isLight ? const Color(0xFFF0F4F8) : Colors.black,
                ),
                child: ClipOval(
                  child: media.isNotEmpty && !media.startsWith('http') && File(media).existsSync()
                      ? Image.file(File(media), fit: BoxFit.cover)
                      : media.startsWith('http')
                          ? Image.network(media, fit: BoxFit.cover, gaplessPlayback: true, headers: const {'User-Agent': 'Mozilla/5.0'})
                          : _avatarInner(avatar.isNotEmpty ? avatar : null, size, name),
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: size + 8,
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isLight ? const Color(0xFF0A0A0A) : Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatarInner(String? path, double size, [String name = '']) {
    if (path != null && path.isNotEmpty) {
      if (path.startsWith('http')) {
        return Image.network(
          path,
          fit: BoxFit.cover,
          width: size,
          height: size,
          gaplessPlayback: true,
          headers: const {'User-Agent': 'Mozilla/5.0', 'Accept': 'image/*'},
          errorBuilder: (_, __, ___) => name.isNotEmpty ? _letter(name, size) : _silhouette(size),
        );
      }
      if (File(path).existsSync()) {
        return Image.file(File(path), fit: BoxFit.cover, width: size, height: size, gaplessPlayback: true);
      }
    }
    return name.isNotEmpty ? _letter(name, size) : _silhouette(size);
  }

  Widget _letter(String name, double size) {
    return Container(
      color: const Color(0xFF2A2A2A),
      child: Icon(Icons.person, color: Colors.white38, size: size * 0.5),
    );
  }

  Widget _silhouette(double size) {
    return Container(
      color: const Color(0xFF2A2A2A),
      child: Icon(Icons.person, color: Colors.white38, size: size * 0.5),
    );
  }
}


class _ReelsPageView extends StatefulWidget {
  final List<Map<String, dynamic>> reels;

  const _ReelsPageView({required this.reels});

  @override
  State<_ReelsPageView> createState() => _ReelsPageViewState();
}

class _ReelsPageViewState extends State<_ReelsPageView> {
  int _currentIndex = 0;
  late PageController _pageCtrl;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController();
    _pageCtrl.addListener(_onPageChanged);
  }

  void _onPageChanged() {
    final newIndex = _pageCtrl.page?.round() ?? 0;
    if (newIndex != _currentIndex) {
      setState(() => _currentIndex = newIndex);
    }
  }

  @override
  void dispose() {
    _pageCtrl.removeListener(_onPageChanged);
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      controller: _pageCtrl,
      scrollDirection: Axis.vertical,
      itemCount: widget.reels.length,
      itemBuilder: (_, i) {
        final p = widget.reels[i];
        final img = p['image']?.toString() ?? '';
        final video = p['video']?.toString() ?? '';
        final isActive = i == _currentIndex;

        return Stack(
          fit: StackFit.expand,
          children: [
            if (video.isNotEmpty)
              _NetworkVideo(url: video, autoplay: true, active: isActive, cover: img)
            else if (img.startsWith('http'))
              Image.network(img, fit: BoxFit.cover)
            else
              Container(color: Colors.black),
            Positioned(
              left: 12,
              right: 12,
              bottom: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('@${p['username']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(p['caption']?.toString() ?? '', style: const TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AzurgramSearchTab extends StatefulWidget {
  final String sessionKey;
  final String myUsername;
  final List<String> following;
  final void Function(String) onToggleFollow;
  final Widget Function(String, String?, double) avatarBuilder;
  final Color blue;

  const _AzurgramSearchTab({
    required this.sessionKey,
    required this.myUsername,
    required this.following,
    required this.onToggleFollow,
    required this.avatarBuilder,
    required this.blue,
  });

  @override
  State<_AzurgramSearchTab> createState() => _AzurgramSearchTabState();
}

class _AzurgramSearchTabState extends State<_AzurgramSearchTab> {
  final _ctrl = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final res = await http
          .get(Uri.parse('${Api.api}/azurgram/all-users?key=${widget.sessionKey}'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body is Map && body['ok'] == true && body['users'] is List) {
          final list = <Map<String, dynamic>>[];
          for (final raw in body['users']) {
            if (raw is! Map) continue;
            final u = raw['username']?.toString() ?? '';
            if (u.isEmpty || u == widget.myUsername) continue;
            final av = raw['avatar']?.toString() ?? '';
            list.add({
              'username': u,
              'avatar': av.startsWith('/') ? '${Api.api}$av' : av,
              'hasStory': raw['hasStory'] == true,
            });
          }
          if (mounted) setState(() { _users = list; _loading = false; });
          return;
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _q.trim().isEmpty
        ? _users
        : _users.where((u) => (u['username']?.toString() ?? '').toLowerCase().contains(_q.toLowerCase())).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _ctrl,
            style: const TextStyle(color: Colors.white),
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(
              hintText: 'Cari username APK...',
              hintStyle: const TextStyle(color: Colors.white54),
              prefixIcon: const Icon(Icons.search, color: Colors.white54),
              filled: true,
              fillColor: const Color(0xFF1A1A1A),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF0095F6)))
              : filtered.isEmpty
                  ? const Center(child: Text('User tidak ditemukan', style: TextStyle(color: Colors.white54)))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final u = filtered[i]['username']?.toString() ?? '';
                        final av = filtered[i]['avatar']?.toString();
                        final f = widget.following.contains(u);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: widget.avatarBuilder(u, av, 48),
                          title: Text(u, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          subtitle: null,
                          trailing: GestureDetector(
                            onTap: () => widget.onToggleFollow(u),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: f ? Colors.transparent : widget.blue,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: f ? Colors.white24 : widget.blue),
                              ),
                              child: Text(f ? 'Mengikuti' : 'Ikuti', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
