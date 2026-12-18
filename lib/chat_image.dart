import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'theme_manager.dart';

/// Cache decoded chat images so scroll doesn't re-decode base64 every frame
class ChatImageCache {
  static final Map<String, Uint8List> _cache = {};
  static const int maxEntries = 40;

  static Uint8List? get(String key) => _cache[key];

  static void put(String key, Uint8List bytes) {
    if (_cache.length >= maxEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[key] = bytes;
  }

  static Uint8List? decode(String src) {
    final key = src.length > 80 ? '${src.length}_${src.hashCode}' : src;
    final hit = _cache[key];
    if (hit != null) return hit;
    try {
      String raw = src;
      if (raw.contains(',')) raw = raw.split(',').last;
      // skip huge payloads
      if (raw.length > 1800000) return null;
      final bytes = base64Decode(raw);
      put(key, bytes);
      return bytes;
    } catch (_) {
      return null;
    }
  }
}

class ChatCachedImage extends StatelessWidget {
  final String src;
  final double width;
  final double maxHeight;

  const ChatCachedImage({
    super.key,
    required this.src,
    this.width = 200,
    this.maxHeight = 260,
  });

  @override
  Widget build(BuildContext context) {
    final bytes = ChatImageCache.decode(src);
    if (bytes == null) {
      return Container(
        width: width,
        height: 120,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(8)),
        child: const Icon(Icons.broken_image_outlined, color: Colors.white38, size: 32),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width, maxHeight: maxHeight),
        child: Image.memory(
          bytes,
          width: width,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.low,
          cacheWidth: 400,
          errorBuilder: (_, __, ___) => Container(
            width: width,
            height: 100,
            color: Colors.black26,
            child: const Icon(Icons.broken_image_outlined, color: Colors.white38),
          ),
        ),
      ),
    );
  }
}
