import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileImageHelper {
  static String keyFor(String username) => 'profile_image_$username';

  /// Naik tiap kali PP diganti — biar chat global/private rebuild avatar
  static final ValueNotifier<int> version = ValueNotifier<int>(0);

  static Future<File?> load(String username) async {
    if (username.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(keyFor(username));
    if (path == null || path.isEmpty) return null;
    final f = File(path);
    if (await f.exists()) return f;
    await prefs.remove(keyFor(username));
    return null;
  }

  static void notifyChanged() {
    version.value++;
  }

  static Widget avatar({
    required String username,
    File? file,
    double radius = 20,
    String fallbackAsset = 'assets/images/welcome_avatar.png',
  }) {
    final size = radius * 2;

    Widget buildFromFile(File? f) {
      Widget child;
      if (f != null) {
        child = Image.file(
          f,
          fit: BoxFit.cover,
          width: size,
          height: size,
          key: ValueKey('${f.path}_${version.value}'),
          errorBuilder: (_, __, ___) =>
              Image.asset(fallbackAsset, fit: BoxFit.cover),
        );
      } else {
        child = Image.asset(
          fallbackAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.person, size: radius, color: Colors.white54),
        );
      }
      return ClipOval(
        child: SizedBox(width: size, height: size, child: child),
      );
    }

    return ValueListenableBuilder<int>(
      valueListenable: version,
      builder: (_, __, ___) {
        return FutureBuilder<File?>(
          future: load(username),
          builder: (_, snap) => buildFromFile(snap.data ?? file),
        );
      },
    );
  }
}
