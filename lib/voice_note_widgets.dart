import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart' as ap;
import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class VoiceRecordButton extends StatefulWidget {
  final Future<void> Function(String path, int durationSec) onSend;
  final Color accent;
  final bool enabled;

  const VoiceRecordButton({
    super.key,
    required this.onSend,
    this.accent = const Color(0xFF00A884),
    this.enabled = true,
  });

  @override
  State<VoiceRecordButton> createState() => _VoiceRecordButtonState();
}

class _VoiceRecordButtonState extends State<VoiceRecordButton> {
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  bool _ready = false;
  bool _recording = false;
  bool _sending = false;
  int _seconds = 0;
  Timer? _timer;
  String? _path;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      await _recorder.openRecorder();
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> _start() async {
    if (!widget.enabled || _recording || _sending || !_ready) return;
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Izin mikrofon ditolak')),
        );
      }
      return;
    }
    final dir = await getTemporaryDirectory();
    _path = '${dir.path}/vn_${DateTime.now().millisecondsSinceEpoch}.aac';
    try {
      await _recorder.startRecorder(
        toFile: _path,
        codec: Codec.aacADTS,
        bitRate: 48000,
        sampleRate: 22050,
      );
      setState(() {
        _recording = true;
        _seconds = 0;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _seconds++);
        if (_seconds >= 90) _stop(send: true);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mulai rekam')),
        );
      }
    }
  }

  Future<void> _stop({required bool send}) async {
    if (!_recording) return;
    _timer?.cancel();
    String? path;
    try {
      path = await _recorder.stopRecorder();
    } catch (_) {}
    path ??= _path;
    final secs = _seconds < 1 ? 1 : _seconds;
    if (mounted) {
      setState(() {
        _recording = false;
        _seconds = 0;
      });
    }
    if (!send || path == null) {
      try {
        if (path != null) await File(path).delete();
      } catch (_) {}
      return;
    }

    // pastikan file sudah tertulis
    for (var i = 0; i < 8; i++) {
      try {
        final f = File(path);
        if (await f.exists() && await f.length() > 200) break;
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 80));
    }

    if (mounted) setState(() => _sending = true);
    try {
      await widget.onSend(path, secs);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('VN terkirim'),
            duration: Duration(milliseconds: 900),
            backgroundColor: Color(0xFF00A884),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal kirim VN'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    try {
      _recorder.closeRecorder();
    } catch (_) {}
    super.dispose();
  }

  String get _timeLabel {
    final m = _seconds ~/ 60;
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: (_) => _start(),
      onLongPressEnd: (_) => _stop(send: true),
      onLongPressCancel: () => _stop(send: false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: _recording ? 52 : 44,
        height: _recording ? 52 : 44,
        decoration: BoxDecoration(
          color: _sending
              ? Colors.orange
              : (_recording ? Colors.redAccent : widget.accent),
          shape: BoxShape.circle,
        ),
        child: _sending
            ? const Padding(
                padding: EdgeInsets.all(10),
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : _recording
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.mic, color: Colors.white, size: 16),
                      Text(_timeLabel, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                    ],
                  )
                : const Icon(Icons.mic, color: Colors.white, size: 22),
      ),
    );
  }
}

class VoiceNotePlayer extends StatefulWidget {
  final String audioData;
  final int durationSec;
  final bool isMe;
  final Color accent;

  const VoiceNotePlayer({
    super.key,
    required this.audioData,
    this.durationSec = 0,
    this.isMe = false,
    this.accent = const Color(0xFF00A884),
  });

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> with AutomaticKeepAliveClientMixin {
  final _player = ap.AudioPlayer();
  bool _playing = false;
  bool _loading = false;
  Duration _pos = Duration.zero;
  Duration _dur = Duration.zero;
  StreamSubscription? _posSub;
  StreamSubscription? _stateSub;
  String? _tempPath;

  @override
  bool get wantKeepAlive => false;

  @override
  void initState() {
    super.initState();
    _dur = Duration(seconds: widget.durationSec > 0 ? widget.durationSec : 1);
    _posSub = _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _pos = p);
    });
    _stateSub = _player.onPlayerStateChanged.listen((s) {
      if (!mounted) return;
      setState(() => _playing = s == ap.PlayerState.playing);
      if (s == ap.PlayerState.completed) {
        setState(() {
          _playing = false;
          _pos = Duration.zero;
        });
      }
    });
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.pause();
      return;
    }
    setState(() => _loading = true);
    try {
      if (_tempPath == null) {
        String raw = widget.audioData;
        if (raw.contains(',')) raw = raw.split(',').last;
        final bytes = base64Decode(raw);
        final dir = await getTemporaryDirectory();
        _tempPath = '${dir.path}/play_${identityHashCode(this)}.aac';
        await File(_tempPath!).writeAsBytes(bytes, flush: true);
      }
      await _player.play(ap.DeviceFileSource(_tempPath!));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal putar VN')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final total = _dur.inMilliseconds > 0 ? _dur : Duration(seconds: widget.durationSec > 0 ? widget.durationSec : 1);
    final progress = total.inMilliseconds == 0
        ? 0.0
        : (_pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);

    return SizedBox(
      width: 200,
      child: Row(
        children: [
          InkWell(
            onTap: _loading ? null : _toggle,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: widget.isMe ? Colors.white24 : widget.accent.withOpacity(0.25),
                shape: BoxShape.circle,
              ),
              child: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(8),
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Icon(_playing ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 22),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 18,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(14, (i) {
                      final h = 5.0 + (i % 4) * 3.0;
                      final active = progress > (i / 14);
                      return Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          height: h,
                          decoration: BoxDecoration(
                            color: active ? Colors.white : Colors.white38,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _playing || _pos.inSeconds > 0 ? _fmt(_pos) : _fmt(total),
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          const Icon(Icons.mic, color: Colors.white54, size: 14),
        ],
      ),
    );
  }
}
