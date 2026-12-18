import 'dart:io';
import 'package:flutter/material.dart';
import 'app_background.dart';
import 'theme_manager.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'wallpaper_manager.dart';
import 'comic_style.dart';

class WallpaperToolsPage extends StatefulWidget {
  const WallpaperToolsPage({super.key});

  @override
  State<WallpaperToolsPage> createState() => _WallpaperToolsPageState();
}

class _WallpaperToolsPageState extends State<WallpaperToolsPage> {
  /// 0 = Home, 1 = Dashboard
  int _tab = 0;
  final _urlCtrl = TextEditingController();
  bool _busy = false;

  WallpaperTarget get _target =>
      _tab == 0 ? WallpaperTarget.home : WallpaperTarget.dashboard;

  bool get _comic => AppTheme.instance.isComic3d;
  // Original = biru (accent), Comic 3D = neo-brutal hitam
  Color get _accent => _comic ? const Color(0xFF0A0A0A) : AppTheme.instance.accent;
  Color get _accentBright => _comic ? const Color(0xFF0A0A0A) : AppTheme.instance.accentSoft;
  Color get _cardBg => _comic ? Colors.white : const Color(0xFF0C1220);
  Color get _tileBg => _comic ? const Color(0xFFF5F8FB) : const Color(0xFF121A2A);
  Color get _tileBgActive => _comic ? Colors.white : Color.lerp(const Color(0xFF121A2A), AppTheme.instance.accent, 0.12)!;
  Color get _textMain => _comic ? const Color(0xFF0A0A0A) : Colors.white;
  Color get _textMuted => _comic ? const Color(0xFF5A6A7A) : Colors.white70;

  @override
  void initState() {
    super.initState();
    WallpaperManager.instance.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _setDefault() async {
    setState(() => _busy = true);
    try {
      await WallpaperManager.instance.clear(_target);
      if (!mounted) return;
      setState(() {});
      _toast('Background bawaan dipakai');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickGallery() async {
    setState(() => _busy = true);
    try {
      final x = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 95,
      );
      if (x == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final ext = p.extension(x.path).isEmpty ? '.jpg' : p.extension(x.path);
      final tag = _target == WallpaperTarget.dashboard ? 'dash' : 'home';
      final dest = File(p.join(dir.path, 'wp_${tag}_$stamp$ext'));
      await File(x.path).copy(dest.path);
      await WallpaperManager.instance.setFromFile(_target, dest.path);
      if (!mounted) return;
      setState(() {});
      _toast(_target == WallpaperTarget.dashboard
          ? 'Latar Dashboard diganti'
          : 'Latar Home diganti');
    } catch (e) {
      if (!mounted) return;
      _toast('Gagal: $e', err: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyUrl() async {
    final u = _urlCtrl.text.trim();
    if (u.isEmpty || !(u.startsWith('http://') || u.startsWith('https://'))) {
      _toast('Masukkan link gambar yang valid', err: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await WallpaperManager.instance.setFromUrl(_target, u);
      if (!mounted) return;
      setState(() {});
      _toast('URL diterapkan');
    } catch (e) {
      if (!mounted) return;
      _toast('Gagal: $e', err: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String msg, {bool err = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: err ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(12),
      ),
    );
  }

  BoxDecoration _sheetDeco() {
    if (_comic) {
      return NeoBrutal.card(color: Colors.white, radius: 18, borderWidth: 2.5);
    }
    return BoxDecoration(
      color: _cardBg,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppTheme.instance.accent.withOpacity(0.55), width: 1.5),
      boxShadow: [
        BoxShadow(
          color: AppTheme.instance.accent.withOpacity(0.22),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  BoxDecoration _tileDeco({required bool selected}) {
    if (_comic) {
      return BoxDecoration(
        color: selected ? Colors.white : const Color(0xFFF5F8FB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
        boxShadow: NeoBrutal.hardShadow(dx: 4, dy: 4),
      );
    }
    return BoxDecoration(
      color: selected ? _tileBgActive : _tileBg,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: selected
            ? AppTheme.instance.accent
            : AppTheme.instance.accent.withOpacity(0.35),
        width: selected ? 1.6 : 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: AppTheme.instance.accent.withOpacity(selected ? 0.25 : 0.12),
          blurRadius: selected ? 14 : 8,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: _comic ? Colors.black : Colors.white,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'BACKGROUND APPS',
            style: TextStyle(
              color: _comic ? Colors.black : Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 16,
              letterSpacing: 1.2,
            ),
          ),
          centerTitle: true,
        ),
        body: ListenableBuilder(
          listenable: WallpaperManager.instance,
          builder: (_, __) {
            final wm = WallpaperManager.instance;
            final isDefault = !wm.hasCustom(_target);
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 28),
              children: [
                Container(
                  decoration: _sheetDeco(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: _comic
                                    ? const Color(0xFF0A0A0A)
                                    : AppTheme.instance.accent,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _comic
                                      ? const Color(0xFF0A0A0A)
                                      : Colors.white,
                                  width: 2,
                                ),
                                boxShadow: _comic
                                    ? NeoBrutal.hardShadow(dx: 3, dy: 3)
                                    : null,
                              ),
                              child: const Icon(
                                Icons.wallpaper_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'BACKGROUND SETTINGS',
                              style: TextStyle(
                                color: _comic
                                    ? const Color(0xFF0A0A0A)
                                    : AppTheme.instance.accent,
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            Expanded(child: _tabBtn('HOME PAGE', 0)),
                            Expanded(child: _tabBtn('DASHBOARD', 1)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Divider(
                        color: _comic
                            ? const Color(0xFF0A0A0A).withOpacity(0.2)
                            : AppTheme.instance.accent.withOpacity(0.3),
                        thickness: 1.5,
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 280),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0.04, 0),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: Padding(
                          key: ValueKey<int>(_tab),
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                          child: Column(
                            children: [
                              _optionTile(
                                icon: Icons.image_outlined,
                                title: 'Default Background',
                                subtitle: 'Gunakan background bawaan aplikasi',
                                selected: isDefault,
                                onTap: _busy ? null : _setDefault,
                              ),
                              const SizedBox(height: 10),
                              _optionTile(
                                icon: Icons.photo_library_outlined,
                                title: 'Dari Galeri',
                                subtitle: 'Pilih gambar dari penyimpanan',
                                selected: wm.modeOf(_target) == 'file',
                                onTap: _busy ? null : _pickGallery,
                              ),
                              const SizedBox(height: 10),
                              // URL card
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: _tileDeco(
                                  selected: wm.modeOf(_target) == 'url',
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: _comic
                                                ? const Color(0xFF0A0A0A)
                                                : AppTheme.instance.accent,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: _comic
                                                  ? const Color(0xFF0A0A0A)
                                                  : AppTheme.instance.accent,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.link_rounded,
                                            color: Colors.white,
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Dari URL',
                                                style: TextStyle(
                                                  color: _comic
                                                      ? const Color(0xFF0A0A0A)
                                                      : AppTheme.instance.accent,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              Text(
                                                'Masukkan link gambar',
                                                style: TextStyle(
                                                  color: _textMuted,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (wm.modeOf(_target) == 'url')
                                          Icon(
                                            Icons.check_circle,
                                            color: _comic
                                                ? const Color(0xFF0A0A0A)
                                                : AppTheme.instance.accent,
                                            size: 22,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    // Input — TANPA neo-brutal
                                    TextField(
                                      controller: _urlCtrl,
                                      style: TextStyle(
                                        color: _textMain,
                                        fontSize: 13,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'https://example.com/image.jpg',
                                        hintStyle: TextStyle(
                                          color: _textMuted.withOpacity(0.6),
                                          fontSize: 12,
                                        ),
                                        filled: true,
                                        fillColor: _comic
                                            ? const Color(0xFFF0F4F8)
                                            : Colors.black.withOpacity(0.35),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 12,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          borderSide: BorderSide(
                                            color: _comic
                                                ? const Color(0xFFCCCCCC)
                                                : AppTheme.instance.accent
                                                    .withOpacity(0.4),
                                            width: 1.2,
                                          ),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          borderSide: BorderSide(
                                            color: _comic
                                                ? const Color(0xFFCCCCCC)
                                                : AppTheme.instance.accent
                                                    .withOpacity(0.4),
                                            width: 1.2,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          borderSide: BorderSide(
                                            color: _comic
                                                ? const Color(0xFF0A0A0A)
                                                : AppTheme.instance.accent,
                                            width: 1.6,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: ElevatedButton(
                                        onPressed: _busy ? null : _applyUrl,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _comic
                                              ? const Color(0xFF0A0A0A)
                                              : AppTheme.instance.accent,
                                          foregroundColor: Colors.white,
                                          elevation: _comic ? 0 : 4,
                                          shadowColor: _comic
                                              ? Colors.transparent
                                              : AppTheme.instance.accent
                                                  .withOpacity(0.4),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 10,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            side: _comic
                                                ? const BorderSide(
                                                    color: Color(0xFF0A0A0A),
                                                    width: 2,
                                                  )
                                                : BorderSide.none,
                                          ),
                                        ),
                                        child: const Text(
                                          'TERAPKAN URL',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tabBtn(String label, int index) {
    final sel = _tab == index;
    return GestureDetector(
      onTap: () => setState(() => _tab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: sel
                  ? (_comic
                      ? const Color(0xFF0A0A0A)
                      : AppTheme.instance.accent)
                  : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: sel
                ? (_comic
                    ? const Color(0xFF0A0A0A)
                    : AppTheme.instance.accent)
                : _textMuted,
            fontWeight: FontWeight.w900,
            fontSize: 12,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }

  Widget _optionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: _tileDeco(selected: selected),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: selected
                    ? (_comic
                        ? const Color(0xFF0A0A0A)
                        : AppTheme.instance.accent)
                    : (_comic
                        ? const Color(0xFFE8EEF4)
                        : AppTheme.instance.accent.withOpacity(0.15)),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _comic
                      ? const Color(0xFF0A0A0A)
                      : AppTheme.instance.accent,
                  width: _comic ? 2 : 1,
                ),
              ),
              child: Icon(
                icon,
                color: selected
                    ? Colors.white
                    : (_comic
                        ? const Color(0xFF0A0A0A)
                        : AppTheme.instance.accent),
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: _comic
                          ? const Color(0xFF0A0A0A)
                          : AppTheme.instance.accent,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(color: _textMuted, fontSize: 11),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(
                Icons.check_circle,
                color: _comic
                    ? const Color(0xFF0A0A0A)
                    : AppTheme.instance.accent,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }
}
