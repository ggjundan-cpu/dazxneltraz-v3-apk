import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppTheme extends ChangeNotifier {
  AppTheme._();
  static final AppTheme instance = AppTheme._();
  factory AppTheme() => instance;

  static const _prefKey = 'neo_theme_index';
  static const _comic3dKey = 'azurax_comic3d_mode_v2';

  int _index = 0; 
  bool _comic3d = false; 
  int get index => _index;
  bool get isDefault => _index == 0;
  bool get isLight => current.brightness == Brightness.light;
  bool get isComic3d => _comic3d;

  static const List<NeoTheme> themes = [
    
    // Neon Cityscape Palette (foto)
    // DARK NIGHT #0A0A1A | NEON PINK #FF0090 | ELECTRIC CYAN #00DDFF
    // NEON ORANGE #FF6600 | ULTRA VIOLET #8800FF
    NeoTheme(
      name: 'Original',
      brightness: Brightness.dark,
      bg: Color(0xFF0A0A1A),         // dark night
      surface: Color(0xFF141428),
      card: Color(0xFF12122A),
      accent: Color(0xFF00DDFF),     // ELECTRIC CYAN dominan
      accentSoft: Color(0xFFFF0090), // NEON PINK
      textPrimary: Color(0xFFFFFFFF),
      textSecondary: Color(0xFFB8E8F0),
      border: Color(0xFF00DDFF),
      iconOnAccent: Color(0xFFFFFFFF),
    ),
    
    // Comic 3D / Neo-Brutalism — soft white + teal blue (seperti foto Grup Benefit)
    NeoTheme(
      name: 'Comic Soft',
      brightness: Brightness.light,
      bg: Color(0xFFF5F8FB),
      surface: Color(0xFFFFFFFF),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF0D8B9E),
      accentSoft: Color(0xFF1AA8BC),
      textPrimary: Color(0xFF0A0A0A),
      textSecondary: Color(0xFF5A6A7A),
      border: Color(0xFF0A0A0A),
      iconOnAccent: Color(0xFFFFFFFF),
    ),
    
    NeoTheme(
      name: 'Biru',
      brightness: Brightness.light,
      bg: Color(0xFFE8F4FF),
      surface: Color(0xFFD6EBFF),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF1D4ED8),
      accentSoft: Color(0xFF0080FF),
      textPrimary: Color(0xFF0C1B33),
      textSecondary: Color(0xFF334155),
      border: Color(0xFF0F172A),
      iconOnAccent: Color(0xFFFFFFFF),
    ),
    
    NeoTheme(
      name: 'Kuning',
      brightness: Brightness.light,
      bg: Color(0xFFFFF9DB),
      surface: Color(0xFFFFF3BF),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFFEAB308),
      accentSoft: Color(0xFFFACC15),
      textPrimary: Color(0xFF1C1917),
      textSecondary: Color(0xFF57534E),
      border: Color(0xFF1C1917),
      iconOnAccent: Color(0xFF1C1917),
    ),
    
    NeoTheme(
      name: 'Ungu',
      brightness: Brightness.light,
      bg: Color(0xFFF5E9FF),
      surface: Color(0xFFE9D5FF),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF7C3AED),
      accentSoft: Color(0xFFA78BFA),
      textPrimary: Color(0xFF1E1033),
      textSecondary: Color(0xFF4C1D95),
      border: Color(0xFF2E1065),
      iconOnAccent: Color(0xFFFFFFFF),
    ),
    
    NeoTheme(
      name: 'Hijau',
      brightness: Brightness.light,
      bg: Color(0xFFE8F8EE),
      surface: Color(0xFFD1FAE5),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF16A34A),
      accentSoft: Color(0xFF4ADE80),
      textPrimary: Color(0xFF052E16),
      textSecondary: Color(0xFF166534),
      border: Color(0xFF14532D),
      iconOnAccent: Color(0xFFFFFFFF),
    ),
  ];

  NeoTheme get current => themes[_index.clamp(0, themes.length - 1)];

  Color get accent => current.accent;
  Color get accentSoft => current.accentSoft;
  Color get bg => current.bg;
  Color get surface => current.surface;
  Color get card => current.card;
  Color get textPrimary => current.textPrimary;
  Color get textSecondary => current.textSecondary;
  Color get border => current.border;
  Color get iconOnAccent => current.iconOnAccent;
  Brightness get brightness => current.brightness;

  static const _firstLaunchKey = 'azurax_theme_first_launch_v1';

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      // Pertama kali install/login → paksa Original (bukan Comic 3D)
      final isFirst = p.getBool(_firstLaunchKey) ?? true;
      if (isFirst) {
        _comic3d = false;
        _index = 0;
        await p.setBool(_comic3dKey, false);
        await p.setInt(_prefKey, 0);
        await p.setBool(_firstLaunchKey, false);
      } else {
        _comic3d = p.getBool(_comic3dKey) ?? false;
        _index = _comic3d ? 1 : 0;
        await p.setInt(_prefKey, _index);
      }
      notifyListeners();
    } catch (_) {
      _comic3d = false;
      _index = 0;
    }
  }

  Future<void> setComic3d(bool enabled) async {
    if (_comic3d == enabled) {
      
      final target = enabled ? 1 : 0;
      if (_index != target) {
        _index = target;
        notifyListeners();
        try {
          final p = await SharedPreferences.getInstance();
          await p.setInt(_prefKey, _index);
        } catch (_) {}
      } else {
        notifyListeners();
      }
      return;
    }
    _comic3d = enabled;
    _index = enabled ? 1 : 0; 
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_comic3dKey, enabled);
      await p.setInt(_prefKey, _index);
    } catch (_) {}
  }

  Future<void> setIndex(int i) async {
    _index = i.clamp(0, themes.length - 1);
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt(_prefKey, _index);
    } catch (_) {}
  }

  Future<void> resetDefault() => setIndex(0);

  ThemeData toThemeData() {
    final c = current;
    final isLight = c.brightness == Brightness.light;
    return ThemeData(
      brightness: c.brightness,
      fontFamily: 'Rajdhani',
      scaffoldBackgroundColor: c.bg,
      primaryColor: c.accent,
      canvasColor: c.bg,
      cardColor: c.card,
      dividerColor: c.border.withOpacity(0.3),
      colorScheme: ColorScheme(
        brightness: c.brightness,
        primary: c.accent,
        onPrimary: c.iconOnAccent,
        secondary: c.accentSoft,
        onSecondary: c.iconOnAccent,
        error: const Color(0xFFFF3B30),
        onError: Colors.white,
        background: c.bg,
        onBackground: c.textPrimary,
        surface: c.surface,
        onSurface: c.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.textPrimary,
        elevation: 0,
        shadowColor: Colors.transparent,
        iconTheme: IconThemeData(color: c.textPrimary),
        titleTextStyle: TextStyle(
          color: c.textPrimary,
          fontWeight: FontWeight.w900,
          fontSize: 18,
          fontFamily: 'Rajdhani',
        ),
      ),
      iconTheme: IconThemeData(color: c.textPrimary),
      textTheme: TextTheme(
        bodyLarge: TextStyle(
          color: c.textPrimary,
          fontWeight: isLight ? FontWeight.w700 : FontWeight.w500,
        ),
        bodyMedium: TextStyle(
          color: c.textPrimary,
          fontWeight: isLight ? FontWeight.w600 : FontWeight.w500,
        ),
        bodySmall: TextStyle(
          color: c.textSecondary,
          fontWeight: isLight ? FontWeight.w600 : FontWeight.w400,
        ),
        titleLarge: TextStyle(
          color: c.textPrimary,
          fontWeight: isLight ? FontWeight.w900 : FontWeight.w800,
        ),
        titleMedium: TextStyle(
          color: c.textPrimary,
          fontWeight: isLight ? FontWeight.w800 : FontWeight.w700,
        ),
        labelLarge: TextStyle(
          color: c.textPrimary,
          fontWeight: isLight ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.iconOnAccent,
          elevation: 6,
          shadowColor: Colors.black54,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Color.lerp(c.accent, Colors.white, 0.22)!, width: 1),
          ),
        ),
      ),
      
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.accent,
        selectionColor: c.accent.withOpacity(0.35),
        selectionHandleColor: c.accent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight ? Colors.white : const Color(0xFF101018),
        hintStyle: TextStyle(color: isLight ? const Color(0xFF6B7280) : c.textSecondary),
        labelStyle: TextStyle(color: c.textPrimary),
        floatingLabelStyle: TextStyle(color: c.accent),
        prefixIconColor: isLight ? const Color(0xFF4B5563) : c.textSecondary,
        suffixIconColor: isLight ? const Color(0xFF4B5563) : c.textSecondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isLight ? const Color(0xFF0A0A0A) : const Color(0xFF2A2A35),
            width: isLight ? 2.5 : 1.4,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isLight ? const Color(0xFF0A0A0A) : const Color(0xFF2A2A35),
            width: isLight ? 2.5 : 1.4,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.accent, width: 2),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: c.card,
        selectedItemColor: c.accent,
        unselectedItemColor: c.textSecondary,
      ),
      dialogBackgroundColor: c.card,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.accent,
        contentTextStyle: TextStyle(color: c.iconOnAccent, fontWeight: FontWeight.w700),
      ),
      useMaterial3: false,
    );
  }

  
  /// Neo-Brutal card — hard edge + black offset 4px shadow (hanya saat Comic 3D)
  BoxDecoration neoBox({
    Color? color,
    double radius = 14,
    double borderWidth = 1.5,
    Offset shadowOffset = const Offset(4, 4),
    Color? shadowColor,
    bool accentEdge = false,
  }) {
    final base = color ?? card;
    if (isComic3d) {
      final edge = accentEdge ? accent : const Color(0xFF0A0A0A);
      final so = (shadowOffset.dx < 4 || shadowOffset.dy < 4)
          ? const Offset(4, 4)
          : shadowOffset;
      return BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: edge,
          width: borderWidth < 2.5 ? 2.5 : borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: shadowColor ?? const Color(0xFF000000),
            offset: so,
            blurRadius: 0,
            spreadRadius: 0,
          ),
        ],
      );
    }
    // non-comic: soft style
    return BoxDecoration(
      color: base,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: accentEdge ? accent : border.withOpacity(0.55),
        width: borderWidth.clamp(1.0, 1.6),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.18),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  BoxDecoration neoAccentBox({
    double radius = 16,
    double borderWidth = 1.1,
    Offset shadowOffset = const Offset(0, 6),
  }) {
    return neoBox(
      color: accent,
      radius: radius,
      borderWidth: borderWidth,
      shadowOffset: shadowOffset,
    );
  }
}

class NeoTheme {
  final String name;
  final Brightness brightness;
  final Color bg;
  final Color surface;
  final Color card;
  final Color accent;
  final Color accentSoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color iconOnAccent;

  const NeoTheme({
    required this.name,
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.card,
    required this.accent,
    required this.accentSoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.iconOnAccent,
  });
}

class ThemeManager {
  static final ThemeManager _instance = ThemeManager._internal();
  factory ThemeManager() => _instance;
  ThemeManager._internal();

  Color get accent => AppTheme.instance.accent;
  Color get accentDark => AppTheme.instance.accent;
  Color get accentLight => AppTheme.instance.accentSoft;
  Color get bgDark => AppTheme.instance.bg;
  Color get bgDarker => AppTheme.instance.bg;
  Color get surfaceColor => AppTheme.instance.surface;
  Color get textPrimary => AppTheme.instance.textPrimary;
  Color get textSecondary => AppTheme.instance.textSecondary;
  Color get successColor => const Color(0xFF22C55E);
  Color get errorColor => const Color(0xFFFF3B30);
  Color get warningColor => const Color(0xFFFFD60A);
}
