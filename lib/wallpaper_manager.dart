import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum WallpaperTarget { dashboard, home }

/// Wallpaper terpisah: Dashboard ≠ Home
class WallpaperManager extends ChangeNotifier {
  WallpaperManager._();
  static final WallpaperManager instance = WallpaperManager._();

  // dashboard
  String _dashMode = 'none';
  String? _dashPath;
  String? _dashUrl;

  // home (bug / attack page)
  String _homeMode = 'none';
  String? _homePath;
  String? _homeUrl;

  String modeOf(WallpaperTarget t) =>
      t == WallpaperTarget.dashboard ? _dashMode : _homeMode;
  String? pathOf(WallpaperTarget t) =>
      t == WallpaperTarget.dashboard ? _dashPath : _homePath;
  String? urlOf(WallpaperTarget t) =>
      t == WallpaperTarget.dashboard ? _dashUrl : _homeUrl;
  bool hasCustom(WallpaperTarget t) {
    final m = modeOf(t);
    return m == 'file' || m == 'url';
  }

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _dashMode = p.getString('wp_dash_mode') ?? 'none';
      _dashPath = p.getString('wp_dash_path');
      _dashUrl = p.getString('wp_dash_url');
      _homeMode = p.getString('wp_home_mode') ?? 'none';
      _homePath = p.getString('wp_home_path');
      _homeUrl = p.getString('wp_home_url');

      // migrasi key lama (kalau ada) → dashboard saja
      final oldMode = p.getString('azurax_custom_wallpaper_mode');
      if ((_dashMode == 'none') && oldMode != null && oldMode != 'none') {
        _dashMode = oldMode;
        _dashPath = p.getString('azurax_custom_wallpaper_path');
        _dashUrl = p.getString('azurax_custom_wallpaper_url');
      }

      if (_dashMode == 'file' && (_dashPath == null || !File(_dashPath!).existsSync())) {
        _dashMode = 'none';
        _dashPath = null;
      }
      if (_homeMode == 'file' && (_homePath == null || !File(_homePath!).existsSync())) {
        _homeMode = 'none';
        _homePath = null;
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setFromFile(WallpaperTarget target, String path) async {
    final p = await SharedPreferences.getInstance();
    final prefix = target == WallpaperTarget.dashboard ? 'wp_dash' : 'wp_home';
    await p.setString('${prefix}_mode', 'file');
    await p.setString('${prefix}_path', path);
    await p.remove('${prefix}_url');
    if (target == WallpaperTarget.dashboard) {
      _dashMode = 'file';
      _dashPath = path;
      _dashUrl = null;
    } else {
      _homeMode = 'file';
      _homePath = path;
      _homeUrl = null;
    }
    notifyListeners();
  }

  Future<void> setFromUrl(WallpaperTarget target, String url) async {
    final u = url.trim();
    if (u.isEmpty) return;
    final p = await SharedPreferences.getInstance();
    final prefix = target == WallpaperTarget.dashboard ? 'wp_dash' : 'wp_home';
    await p.setString('${prefix}_mode', 'url');
    await p.setString('${prefix}_url', u);
    await p.remove('${prefix}_path');
    if (target == WallpaperTarget.dashboard) {
      _dashMode = 'url';
      _dashUrl = u;
      _dashPath = null;
    } else {
      _homeMode = 'url';
      _homeUrl = u;
      _homePath = null;
    }
    notifyListeners();
  }

  Future<void> clear(WallpaperTarget target) async {
    final p = await SharedPreferences.getInstance();
    final prefix = target == WallpaperTarget.dashboard ? 'wp_dash' : 'wp_home';
    await p.setString('${prefix}_mode', 'none');
    await p.remove('${prefix}_path');
    await p.remove('${prefix}_url');
    if (target == WallpaperTarget.dashboard) {
      _dashMode = 'none';
      _dashPath = null;
      _dashUrl = null;
    } else {
      _homeMode = 'none';
      _homePath = null;
      _homeUrl = null;
    }
    notifyListeners();
  }

  /// Widget layer fixed (tidak ikut scroll ListView)
  Widget buildLayer(WallpaperTarget target, {BoxFit fit = BoxFit.cover}) {
    if (!hasCustom(target)) return const SizedBox.shrink();
    final mode = modeOf(target);
    final path = pathOf(target);
    final url = urlOf(target);
    Widget child;
    if (mode == 'file' && path != null) {
      child = Image.file(
        File(path),
        fit: fit,
        alignment: Alignment.center,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    } else if (mode == 'url' && url != null) {
      child = Image.network(
        url,
        fit: fit,
        alignment: Alignment.center,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    } else {
      return const SizedBox.shrink();
    }
    // Fixed full-screen di belakang konten, tidak scroll
    return Positioned.fill(
      child: IgnorePointer(
        child: child,
      ),
    );
  }
}
