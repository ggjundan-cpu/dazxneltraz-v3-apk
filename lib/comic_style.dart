import 'package:flutter/material.dart';
import 'theme_manager.dart';

class NeoBrutal {
  static Color get bg => AppTheme.instance.bg;
  static Color get surface => AppTheme.instance.surface;
  static Color get surfaceDark => AppTheme.instance.card;
  static Color get accent => AppTheme.instance.accent;
  static Color get accentAlt => AppTheme.instance.accentSoft;
  static Color get yellow => const Color(0xFF0D8B9E);
  static Color get pink => const Color(0xFF1A9CC8);
  static Color get blue => const Color(0xFF0D8B9E);
  static Color get cyan => const Color(0xFFF5F8FB);
  static Color get border => AppTheme.instance.border;
  static Color get text => AppTheme.instance.textPrimary;
  static Color get textMuted => AppTheme.instance.textSecondary;
  static const double borderW = 1.5;

  static bool get _isLight => AppTheme.instance.isLight;
  static bool get _comic => AppTheme.instance.isComic3d;

  static Border hardBorder([double w = borderW]) {
    // Comic 3D: border hitam tebal; Original: border tema biasa
    if (_comic) {
      return Border.all(
        color: const Color(0xFF0A0A0A),
        width: w < 2.5 ? 2.5 : w,
      );
    }
    return Border.all(color: border, width: w.clamp(1.0, 1.6));
  }

  static Border accentBorder([double w = 1.6]) {
    return Border.all(color: accent, width: w);
  }

  static List<BoxShadow> hardShadow({
    double dx = 4,
    double dy = 4,
    Color? color,
  }) {
    // Hanya Comic 3D: lapisan hitam solid offset 4px, blur 0 (WAJIB 4px)
    if (!_comic) return const [];
    return [
      BoxShadow(
        color: color ?? const Color(0xFF000000),
        blurRadius: 0,
        spreadRadius: 0,
        offset: Offset(dx < 4 ? 4.0 : dx, dy < 4 ? 4.0 : dy),
      ),
    ];
  }

  static List<BoxShadow> softShadow({double dy = 6, double blur = 14}) {
    if (_comic) return hardShadow(dx: 4, dy: 4);
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.12),
        blurRadius: blur,
        offset: Offset(0, dy * 0.4),
      ),
    ];
  }

  static BoxDecoration card({
    Color? color,
    double radius = 14,
    double borderWidth = borderW,
    double shadowX = 0,
    double shadowY = 6,
    Gradient? gradient,
    bool accentEdge = false,
  }) {
    // Comic 3D: putih + border hitam + shadow 4px
    // Original: surface tema, tanpa neo shadow
    final base = color ??
        (_comic
            ? const Color(0xFFFFFFFF)
            : (_isLight ? const Color(0xFFF5F8FB) : const Color(0xFF14141C)));
    final bw = _comic
        ? (borderWidth < 2.5 ? 2.5 : borderWidth)
        : (borderWidth > 1.5 ? 1.2 : borderWidth);
    return BoxDecoration(
      color: base,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: accentEdge
            ? accent
            : (_comic
                ? const Color(0xFF0A0A0A)
                : (_isLight ? const Color(0xFFD0D5DD) : const Color(0xFF2A2A35))),
        width: bw,
      ),
      boxShadow: _comic ? hardShadow(dx: 4, dy: 4) : softShadow(dy: 6, blur: 12),
    );
  }

  /// Input: Comic 3D = neo (border hitam tebal, fill putih jelas)
  /// Original = input biasa tipis tanpa neo
  static InputDecoration inputDecoration({
    String? hint,
    String? label,
    Widget? prefixIcon,
    Widget? suffixIcon,
    Color? fillColor,
  }) {
    final t = AppTheme.instance;
    if (t.isComic3d) {
      final neoBorder = OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF0A0A0A), width: 2.2),
      );
      final focusBorder = OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: t.accent, width: 2.4),
      );
      return InputDecoration(
        hintText: hint,
        labelText: label,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: fillColor ?? const Color(0xFFFFFFFF),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: neoBorder,
        enabledBorder: neoBorder,
        focusedBorder: focusBorder,
        errorBorder: neoBorder.copyWith(
          borderSide: const BorderSide(color: Color(0xFFFF3B30), width: 2.2),
        ),
      );
    }
    final softBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: t.border.withOpacity(0.55),
        width: 1.2,
      ),
    );
    final focusBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: t.accent, width: 1.6),
    );
    return InputDecoration(
      hintText: hint,
      labelText: label,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: fillColor ?? t.surface.withOpacity(0.9),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: softBorder,
      enabledBorder: softBorder,
      focusedBorder: focusBorder,
      errorBorder: softBorder.copyWith(
        borderSide: const BorderSide(color: Color(0xFFFF3B30), width: 1.2),
      ),
    );
  }

  /// Container decoration untuk input neo (dipakai di luar InputDecoration)
  static BoxDecoration inputBox({double radius = 12}) {
    if (_comic) {
      return BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFF0A0A0A), width: 2.2),
        boxShadow: hardShadow(dx: 4, dy: 4),
      );
    }
    return BoxDecoration(
      color: surface.withOpacity(0.9),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border.withOpacity(0.45), width: 1.2),
    );
  }

  static ButtonStyle button({
    Color? bg,
    Color? fg,
    double radius = 14,
  }) {
    final t = AppTheme.instance;
    final c = bg ?? t.accent;
    return ElevatedButton.styleFrom(
      backgroundColor: c,
      foregroundColor: fg ?? t.iconOnAccent,
      elevation: 6,
      shadowColor: Colors.black54,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(
          color: Color.lerp(c, Colors.white, 0.25)!,
          width: 1,
        ),
      ),
    );
  }

  static TextStyle title({Color? color, double size = 20}) => TextStyle(
        color: color ?? text,
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.3,
        height: 1.15,
        shadows: [
          Shadow(
            color: Colors.black.withOpacity(_isLight ? 0.12 : 0.45),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      );

  static TextStyle body({Color? color, double size = 13}) => TextStyle(
        color: color ?? text, 
        fontSize: size,
        fontWeight: FontWeight.w600,
        height: 1.35,
      );
}

class ComicStyle {
  static bool get _light => AppTheme.instance.isLight;

  static TextStyle title({Color? color, double size = 20}) => TextStyle(
        color: color ?? AppTheme.instance.textPrimary,
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.3,
        height: 1.15,
      );

  static TextStyle body({Color? color, double size = 13}) => TextStyle(
        color: color ?? AppTheme.instance.textPrimary,
        fontSize: size,
        fontWeight: FontWeight.w600,
        height: 1.35,
      );

  
  static Border border([double w = 3.0]) {
    if (!AppTheme.instance.isComic3d) {
      return Border.all(
        color: _light ? const Color(0xFF0A0A0A) : const Color(0xFF2A2A35),
        width: _light ? 2.0 : 1.4,
      );
    }
    return Border.all(
      color: const Color(0xFF0A0A0A),
      width: _light ? (w < 3.0 ? 3.0 : w) : (w > 2 ? 1.8 : w),
    );
  }

  
  static List<BoxShadow> shadow({double dy = 6, double blur = 14}) {
    if (!AppTheme.instance.isComic3d) {
      return [
        BoxShadow(
          color: Colors.black.withOpacity(_light ? 0.08 : 0.35),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];
    }
    if (_light) {
      final o = dy < 4 ? 4.0 : (dy > 7 ? 7.0 : dy);
      return [
        BoxShadow(color: const Color(0xFF0A0A0A), blurRadius: 0, offset: Offset(o, o)),
        BoxShadow(color: const Color(0xFF0A0A0A).withOpacity(0.25), blurRadius: 0, offset: Offset(o + 2, o + 2)),
      ];
    }
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.5),
        blurRadius: blur,
        offset: Offset(0, dy),
      ),
    ];
  }

  static BoxDecoration card({
    Color? color,
    double radius = 14,
  }) {
    final base = color ?? (_light ? const Color(0xFFF5F8FB) : const Color(0xFF14141C));
    return BoxDecoration(
      color: base,
      borderRadius: BorderRadius.circular(radius),
      border: border(2.5),
      // lapisan hitam solid offset 4px di belakang kotak
      boxShadow: const [
        BoxShadow(color: Color(0xFF000000), blurRadius: 0, offset: Offset(4, 4)),
      ],
    );
  }

  static BoxDecoration inset({Color? color, double radius = 12}) {
    final base = color ?? AppTheme.instance.surface;
    return BoxDecoration(
      color: base,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: const Color(0xFF0A0A0A),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(_light ? 0.12 : 0.4),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: Colors.white.withOpacity(_light ? 0.5 : 0.04),
          blurRadius: 1,
          offset: const Offset(0, -1),
        ),
      ],
    );
  }

  
  static BoxDecoration comicPanel({Color? color, double radius = 14}) {
    final base = color ?? (_light ? const Color(0xFFFFFFFF) : AppTheme.instance.card);
    return BoxDecoration(
      color: base,
      borderRadius: BorderRadius.circular(radius),
      border: border(3),
      boxShadow: shadow(dy: 6),
      gradient: _light
          ? null
          : LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(base, Colors.white, 0.08)!,
                base,
                Color.lerp(base, Colors.black, 0.18)!,
              ],
            ),
    );
  }
}


/// Dark Mode High-Contrast: neon stroke + glass + soft neo depth
class NeonGlass {
  static const neons = <Color>[
    Color(0xFF00DDFF), // cyan
    Color(0xFFFF2D55), // neon red/pink
    Color(0xFFFFD60A), // neon yellow
    Color(0xFFBF5AF2), // neon purple
    Color(0xFF30D158), // neon green
    Color(0xFFFF9F0A), // neon orange
    Color(0xFF64D2FF), // light blue
    Color(0xFFFF375F), // hot pink
  ];

  static Color neonAt(int i) => neons[i % neons.length];

  static BoxDecoration glassCard({
    Color? neon,
    double radius = 16,
    double neonOpacity = 0.75,
  }) {
    final n = neon ?? const Color(0xFF00DDFF);
    return BoxDecoration(
      color: const Color(0xE612121A),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: n.withOpacity(neonOpacity), width: 1.4),
      boxShadow: [
        BoxShadow(color: n.withOpacity(0.22), blurRadius: 12, spreadRadius: 0),
        const BoxShadow(color: Color(0x88000000), blurRadius: 0, offset: Offset(3, 3)),
      ],
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF1A1A24).withOpacity(0.95),
          const Color(0xFF0C0C12).withOpacity(0.98),
        ],
      ),
    );
  }

  static BoxDecoration bentoTile({
    required Color neon,
    double radius = 18,
  }) {
    return BoxDecoration(
      color: const Color(0xFF101018),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: neon.withOpacity(0.85), width: 1.5),
      boxShadow: [
        BoxShadow(color: neon.withOpacity(0.18), blurRadius: 14, spreadRadius: 0),
        const BoxShadow(color: Color(0xFF000000), blurRadius: 0, offset: Offset(3, 3)),
      ],
    );
  }
}

class CyberHudFramePainter extends CustomPainter {
  final Color color;
  final int style; // 1 = mod kecil, 2 = video besar
  const CyberHudFramePainter({required this.color, this.style = 1});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cut = style == 2 ? 14.0 : 8.0;
    final stroke = style == 2 ? 1.8 : 1.4;

    final path = Path()
      ..moveTo(cut, 0)
      ..lineTo(w - cut, 0)
      ..lineTo(w, cut)
      ..lineTo(w, h - cut)
      ..lineTo(w - cut, h)
      ..lineTo(cut, h)
      ..lineTo(0, h - cut)
      ..lineTo(0, cut)
      ..close();

    // fill gelap semi (inset sedikit biar stroke di atasnya utuh)
    final inset = stroke * 0.5;
    final fillPath = Path()
      ..moveTo(cut + inset, inset)
      ..lineTo(w - cut - inset, inset)
      ..lineTo(w - inset, cut + inset)
      ..lineTo(w - inset, h - cut - inset)
      ..lineTo(w - cut - inset, h - inset)
      ..lineTo(cut + inset, h - inset)
      ..lineTo(inset, h - cut - inset)
      ..lineTo(inset, cut + inset)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()..color = const Color(0xFF050A12).withOpacity(0.55),
    );

    // Border UTUH — miter + square, tidak putus di sudut
    final border = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 0.4
      ..strokeJoin = StrokeJoin.miter
      ..strokeMiterLimit = 4
      ..strokeCap = StrokeCap.square
      ..isAntiAlias = true;

    canvas.drawPath(path, border);

    // accent corner ticks (nempel di jalur border)
    final tick = Paint()
      ..color = color
      ..strokeWidth = stroke + 0.8
      ..strokeCap = StrokeCap.square
      ..isAntiAlias = true;

    // top-left
    canvas.drawLine(Offset(0, cut + 1), Offset(0, cut + 11), tick);
    canvas.drawLine(Offset(cut + 1, 0), Offset(cut + 11, 0), tick);
    // top-right
    canvas.drawLine(Offset(w, cut + 1), Offset(w, cut + 11), tick);
    canvas.drawLine(Offset(w - cut - 1, 0), Offset(w - cut - 11, 0), tick);
    // bottom-left
    canvas.drawLine(Offset(0, h - cut - 1), Offset(0, h - cut - 11), tick);
    canvas.drawLine(Offset(cut + 1, h), Offset(cut + 11, h), tick);
    // bottom-right
    canvas.drawLine(Offset(w, h - cut - 1), Offset(w, h - cut - 11), tick);
    canvas.drawLine(Offset(w - cut - 1, h), Offset(w - cut - 11, h), tick);

    // small tech bars top edge
    if (style == 2) {
      final bar = Paint()..color = color.withOpacity(0.95);
      canvas.drawRect(Rect.fromLTWH(w * 0.62, 0, 8, 3), bar);
      canvas.drawRect(Rect.fromLTWH(w * 0.62 + 11, 0, 8, 3), bar);
      canvas.drawRect(Rect.fromLTWH(w * 0.62 + 22, 0, 8, 3), bar);
    } else {
      final bar = Paint()..color = color.withOpacity(0.9);
      canvas.drawRect(Rect.fromLTWH(w * 0.72, 0, 5, 2.5), bar);
      canvas.drawRect(Rect.fromLTWH(w * 0.72 + 7, 0, 5, 2.5), bar);
    }
  }

  @override
  bool shouldRepaint(covariant CyberHudFramePainter old) =>
      old.color != color || old.style != style;
}

class CyberHudClipper extends CustomClipper<Path> {
  final int style;
  const CyberHudClipper({this.style = 1});

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final cut = style == 2 ? 14.0 : 8.0;
    return Path()
      ..moveTo(cut, 0)
      ..lineTo(w - cut, 0)
      ..lineTo(w, cut)
      ..lineTo(w, h - cut)
      ..lineTo(w - cut, h)
      ..lineTo(cut, h)
      ..lineTo(0, h - cut)
      ..lineTo(0, cut)
      ..close();
  }

  @override
  bool shouldReclip(covariant CyberHudClipper old) => old.style != style;
}

