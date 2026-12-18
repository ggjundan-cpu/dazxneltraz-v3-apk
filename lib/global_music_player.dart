import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Player musik global — tidak putus saat pindah halaman / video banner
class GlobalMusicPlayer {
  GlobalMusicPlayer._();
  static final GlobalMusicPlayer instance = GlobalMusicPlayer._();

  final AudioPlayer player = AudioPlayer();
  bool _ready = false;
  bool _playing = false;
  String? _currentSrc;

  Future<void> _ensureContext() async {
    try {
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(1.0);
      await player.setAudioContext(
        AudioContext(
          android: AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            // Jangan rampas fokus — musik tetap jalan bareng video (volume 0)
            audioFocus: AndroidAudioFocus.none,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: {
              AVAudioSessionOptions.mixWithOthers,
            },
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('[MUSIC] context error: $e');
    }
  }

  /// Dipanggil dari dashboard / musik_page — siapkan audio context tanpa restart
  Future<void> ensureReady() async {
    if (_ready) {
      // jaga volume & loop tetap hidup
      try {
        await player.setVolume(1.0);
        await player.setReleaseMode(ReleaseMode.loop);
      } catch (_) {}
      return;
    }
    await _ensureContext();
  }

  bool get isPlaying => _playing || player.state == PlayerState.playing;
  bool get isReady => _ready;

  Future<void> playAsset(String assetPath) async {
    try {
      if (!_ready) await _ensureContext();
      if (_playing && _currentSrc == assetPath) {
        // sudah jalan — jangan restart (bikin putus)
        final st = player.state;
        if (st == PlayerState.playing) return;
      }
      _currentSrc = assetPath;
      await player.stop();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(1.0);
      await player.play(AssetSource(assetPath.replaceFirst('assets/', '')));
      _playing = true;
    } catch (e) {
      debugPrint('[MUSIC] play error: $e');
      // fallback path tanpa strip assets/
      try {
        await player.play(AssetSource(assetPath));
        _playing = true;
      } catch (e2) {
        debugPrint('[MUSIC] play fallback error: $e2');
      }
    }
  }

  Future<void> playUrl(String url) async {
    try {
      if (!_ready) await _ensureContext();
      if (_playing && _currentSrc == url && player.state == PlayerState.playing) return;
      _currentSrc = url;
      await player.stop();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(1.0);
      await player.play(UrlSource(url));
      _playing = true;
    } catch (e) {
      debugPrint('[MUSIC] url error: $e');
    }
  }

  Future<void> resume() async {
    try {
      if (player.state != PlayerState.playing) {
        await player.resume();
        _playing = true;
      }
    } catch (_) {}
  }

  Future<void> pause() async {
    try {
      await player.pause();
      _playing = false;
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await player.stop();
      _playing = false;
    } catch (_) {}
  }
}
