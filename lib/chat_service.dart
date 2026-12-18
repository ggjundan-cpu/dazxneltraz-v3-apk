import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'api.dart';

class ChatService {
  /// Server WebSocket ada di path `/ws` (bukan root).
  static String get defaultWsUrl {
    final base = Api.api.trim();
    String host;
    if (base.startsWith('https://')) {
      host = base.substring(8);
    } else if (base.startsWith('http://')) {
      host = base.substring(7);
    } else if (base.startsWith('wss://')) {
      host = base.substring(6);
    } else if (base.startsWith('ws://')) {
      host = base.substring(5);
    } else {
      host = base;
    }
    // hapus trailing slash & path lama
    host = host.split('/').first;
    final useTls = base.startsWith('https://') || base.startsWith('wss://');
    return '${useTls ? 'wss' : 'ws'}://$host/ws';
  }

  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  final _controller = StreamController<Map<String, dynamic>>.broadcast();
  Timer? _reconnectTimer;
  String? _lastKey;
  bool _manualClose = false;

  Stream<Map<String, dynamic>> get events => _controller.stream;
  bool get isConnected => _channel != null;

  Future<void> connect({required String sessionKey, String? wsUrl}) async {
    await disconnect(manual: true);
    _manualClose = false;
    _lastKey = sessionKey;
    final url = wsUrl ?? defaultWsUrl;
    try {
      _channel = WebSocketChannel.connect(Uri.parse(url));
      _sub = _channel!.stream.listen(
        (event) {
          try {
            final data = jsonDecode(event is String ? event : event.toString());
            if (data is Map<String, dynamic>) {
              _controller.add(data);
            } else if (data is Map) {
              _controller.add(Map<String, dynamic>.from(data));
            }
          } catch (_) {}
        },
        onError: (e) {
          _controller.add({'type': 'error', 'message': e.toString()});
          _scheduleReconnect();
        },
        onDone: () {
          _controller.add({'type': 'disconnected'});
          _scheduleReconnect();
        },
      );
      // sedikit delay biar socket ready
      await Future.delayed(const Duration(milliseconds: 120));
      send({'type': 'auth', 'key': sessionKey});
    } catch (e) {
      _controller.add({'type': 'error', 'message': e.toString()});
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_manualClose || _lastKey == null) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), () {
      if (!_manualClose && _lastKey != null) {
        connect(sessionKey: _lastKey!);
      }
    });
  }

  void send(Map<String, dynamic> data) {
    try {
      _channel?.sink.add(jsonEncode(data));
    } catch (_) {}
  }

  Map<String, dynamic>? _replyPayload(Map<String, dynamic>? replyTo) {
    if (replyTo == null) return null;
    return {
      'from': replyTo['from']?.toString() ?? '',
      'message': replyTo['message']?.toString() ?? '',
      'time': replyTo['time'],
      'image': replyTo['image'] != null && replyTo['image'].toString().isNotEmpty,
      'audio': replyTo['audio'] != null && replyTo['audio'].toString().isNotEmpty,
    };
  }

  void sendPrivate({required String to, required String message, Map<String, dynamic>? replyTo}) {
    final payload = <String, dynamic>{'type': 'chat', 'to': to, 'message': message};
    final r = _replyPayload(replyTo);
    if (r != null) payload['replyTo'] = r;
    send(payload);
  }

  Future<void> sendPrivateWithImage({
    required String to,
    required String message,
    required String imagePath,
    Map<String, dynamic>? replyTo,
  }) async {
    final b64 = await _fileToBase64(imagePath, isImage: true);
    final payload = <String, dynamic>{'type': 'chat', 'to': to, 'message': message, 'image': b64, 'msgType': 'image'};
    final r = _replyPayload(replyTo);
    if (r != null) payload['replyTo'] = r;
    send(payload);
  }

  Future<void> sendPrivateWithAudio({
    required String to,
    required String audioPath,
    required int durationSec,
    Map<String, dynamic>? replyTo,
  }) async {
    final b64 = await _fileToBase64(audioPath, isImage: false);
    final payload = <String, dynamic>{
      'type': 'chat',
      'to': to,
      'message': '',
      'audio': b64,
      'audioDuration': durationSec,
    };
    final r = _replyPayload(replyTo);
    if (r != null) payload['replyTo'] = r;
    send(payload);
  }

  void getMessagesWith(String username) => send({'type': 'getMessages', 'with': username});

  void sendGlobal(String message, {Map<String, dynamic>? replyTo}) {
    final payload = <String, dynamic>{'type': 'global', 'message': message};
    final r = _replyPayload(replyTo);
    if (r != null) payload['replyTo'] = r;
    send(payload);
  }

  Future<void> sendGlobalWithImage({
    required String message,
    required String imagePath,
    Map<String, dynamic>? replyTo,
  }) async {
    final b64 = await _fileToBase64(imagePath, isImage: true);
    final payload = <String, dynamic>{'type': 'global', 'message': message, 'image': b64, 'msgType': 'image'};
    final r = _replyPayload(replyTo);
    if (r != null) payload['replyTo'] = r;
    send(payload);
  }

  Future<void> sendGlobalWithAudio({
    required String audioPath,
    required int durationSec,
    Map<String, dynamic>? replyTo,
  }) async {
    final b64 = await _fileToBase64(audioPath, isImage: false);
    final payload = <String, dynamic>{
      'type': 'global',
      'message': '',
      'audio': b64,
      'audioDuration': durationSec,
    };
    final r = _replyPayload(replyTo);
    if (r != null) payload['replyTo'] = r;
    send(payload);
  }

  void getGlobalHistory() => send({'type': 'getGlobal'});
  void searchUsers(String query) => send({'type': 'searchUsers', 'query': query});

  void deleteMessage(String id) => send({'type': 'deleteMessage', 'id': id});

  void clearGlobal() => send({'type': 'clearGlobal'});

  Future<String> _fileToBase64(String path, {required bool isImage}) async {
    final bytes = await File(path).readAsBytes();
    final max = isImage ? 1024 * 1024 : 2 * 1024 * 1024;
    if (bytes.length > max) throw Exception(isImage ? 'Gambar terlalu besar' : 'VN terlalu besar');
    final ext = path.toLowerCase();
    String mime = isImage ? 'image/jpeg' : 'audio/m4a';
    if (ext.endsWith('.png')) mime = 'image/png';
    if (ext.endsWith('.webp')) mime = 'image/webp';
    if (ext.endsWith('.aac')) mime = 'audio/aac';
    if (ext.endsWith('.m4a')) mime = 'audio/mp4';
    if (ext.endsWith('.mp3')) mime = 'audio/mpeg';
    if (ext.endsWith('.aac')) mime = 'audio/aac';
    if (ext.endsWith('.ogg')) mime = 'audio/ogg';
    if (ext.endsWith('.wav')) mime = 'audio/wav';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  Future<void> disconnect({bool manual = false}) async {
    if (manual) {
      _manualClose = true;
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
    }
    await _sub?.cancel();
    _sub = null;
    try { await _channel?.sink.close(); } catch (_) {}
    _channel = null;
  }

  void dispose() {
    disconnect(manual: true);
    if (!_controller.isClosed) _controller.close();
  }
}
