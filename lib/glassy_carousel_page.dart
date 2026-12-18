import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'package:flutter/services.dart';
import 'home_page.dart';
import 'market_page.dart';
import 'spam_pair.dart';
import 'comic_style.dart';

enum _CarouselMode { orbit, geser, scroll }

class GlassyCarouselPage extends StatefulWidget {
  final String username;
  final String password;
  final String role;
  final String expiredDate;
  final String sessionKey;
  final String uid;
  final List<Map<String, dynamic>> listBug;
  final List<Map<String, dynamic>> listBugGb;
  final List<Map<String, dynamic>> listDoos;
  final List<dynamic> news;
  final bool embedded;
  final void Function(bool isGroup)? onOpenHome;

  const GlassyCarouselPage({
    super.key,
    required this.username,
    required this.password,
    required this.role,
    required this.expiredDate,
    required this.sessionKey,
    required this.uid,
    required this.listBug,
    this.listBugGb = const [],
    required this.listDoos,
    required this.news,
    this.embedded = false,
    this.onOpenHome,
  });

  @override
  State<GlassyCarouselPage> createState() => _GlassyCarouselPageState();
}

class _GlassyCarouselPageState extends State<GlassyCarouselPage>
    with TickerProviderStateMixin {
  late AnimationController _floatCtrl;
  late AnimationController _spinCtrl;
  late AnimationController _revealCtrl;
  late AnimationController _orbitCtrl;
  late Animation<double> _revealBlur;
  late Animation<double> _revealOpacity;
  late Animation<double> _revealScale;

  late PageController _hPageCtrl;
  late PageController _vPageCtrl;

  double _angle = 0;
  double _dragStartX = 0;
  double _angleAtDragStart = 0;
  int _current = 0; 
  bool _dragging = false;
  Timer? _autoTimer;
  _CarouselMode _mode = _CarouselMode.geser; // default: GESER (bukan orbit)

  static const _items = [
    _CarouselItem(
      id: 'contact_bug',
      title: 'Contact Bug',
      subtitle: 'Bug Number ·WhatsApp',
      icon: Icons.bug_report_rounded,
      gradient: [Color(0xFF00DDFF), Color(0xFF0D47A1)],
      glow: Color(0xFF00DDFF),
      tag: 'CONTACT',
    ),
    _CarouselItem(
      id: 'bug_group',
      title: 'Bug Group',
      subtitle: 'Bug Group · aksi massal',
      icon: Icons.groups_rounded,
      gradient: [Color(0xFF8000FF), Color(0xFF0D47A1)],
      glow: Color(0xFF00DDFF),
      tag: 'GROUP',
    ),
    _CarouselItem(
      id: 'spam_pair',
      title: 'Spam Pair',
      subtitle: 'Pairing spam · blast cepat',
      icon: Icons.phonelink_setup_rounded,
      gradient: [Color(0xFF7C3AED), Color(0xFF4C1D95)],
      glow: Color(0xFFA78BFA),
      tag: 'PAIR',
    ),
    _CarouselItem(
      id: 'market',
      title: 'Market',
      subtitle: 'Crypto · saham · index',
      icon: Icons.show_chart_rounded,
      gradient: [Color(0xFF00C853), Color(0xFF1B5E20)],
      glow: Color(0xFF69F0AE),
      tag: 'LIVE',
    ),
  ];

  int get _count => _items.length;
  static const int _loopBase = 1000;
  double get _step => (2 * math.pi) / _count;

  @override
  void initState() {
    super.initState();
    _angle = 0;
    _current = 0;

    _hPageCtrl = PageController(viewportFraction: 0.78, initialPage: _loopBase * _items.length); // tengah loop
    _vPageCtrl = PageController(viewportFraction: 0.72, initialPage: 0);

    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);

    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _orbitCtrl = AnimationController.unbounded(vsync: this);
    _orbitCtrl.value = _angle;
    _orbitCtrl.addListener(() {
      if (!_dragging && _mode == _CarouselMode.orbit) {
        setState(() {
          _angle = _orbitCtrl.value;
          _current = _nearestIndex(_angle);
        });
      }
    });

    _revealCtrl = AnimationController(
      vsync: this,
      // embedded (bottom nav): langsung tampil — no blank/patah
      duration: Duration(milliseconds: widget.embedded ? 0 : 380),
    );
    final startBlur = widget.embedded ? 0.0 : 14.0;
    final startOpacity = widget.embedded ? 1.0 : 0.0;
    final startScale = widget.embedded ? 1.0 : 0.92;
    _revealBlur = Tween<double>(begin: startBlur, end: 0.0).animate(
      CurvedAnimation(parent: _revealCtrl, curve: Curves.easeOutCubic),
    );
    _revealOpacity = Tween<double>(begin: startOpacity, end: 1.0).animate(
      CurvedAnimation(parent: _revealCtrl, curve: Curves.easeOut),
    );
    _revealScale = Tween<double>(begin: startScale, end: 1.0).animate(
      CurvedAnimation(parent: _revealCtrl, curve: Curves.easeOutBack),
    );
    if (widget.embedded) {
      // langsung selesai — tanpa delay, tanpa blank frame
      _revealCtrl.value = 1.0;
    } else {
      Future.delayed(const Duration(milliseconds: 40), () {
        if (mounted) _revealCtrl.forward();
      });
    }
    _startAutoRotate();
  }

  void _startAutoRotate() {
    _autoTimer?.cancel();
    _autoTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || _dragging) return;
      // jangan auto-geser kalau PageView masih di-drag user
      if (_mode == _CarouselMode.geser &&
          _hPageCtrl.hasClients &&
          (_hPageCtrl.position.isScrollingNotifier.value)) {
        return;
      }
      final next = (_current + 1) % _count;
      _goToIndex(next, fromAuto: true);
    });
  }

  void _goToIndex(int idx, {bool fromAuto = false}) {
    idx = idx.clamp(0, _count - 1);
    switch (_mode) {
      case _CarouselMode.orbit:
        final target = -idx * _step;
        final delta = _normalize(target - _angle);
        _orbitCtrl.animateTo(
          _angle + delta,
          duration: Duration(milliseconds: fromAuto ? 520 : 400),
          curve: Curves.easeInOutCubic,
        );
        break;
      case _CarouselMode.geser:
        if (_hPageCtrl.hasClients) {
          final curPage = (_hPageCtrl.page ?? (_loopBase * _count).toDouble()).round();
          final curReal = curPage % _count;
          // target di loop terdekat
          int target = curPage + (idx - curReal);
          if (idx == curReal) {
            setState(() => _current = idx);
            break;
          }
          _hPageCtrl.animateToPage(
            target,
            duration: Duration(milliseconds: fromAuto ? 380 : 280),
            curve: Curves.easeOutCubic,
          );
        }
        setState(() => _current = idx);
        break;
      case _CarouselMode.scroll:
        _vPageCtrl.animateToPage(
          idx,
          duration: Duration(milliseconds: fromAuto ? 520 : 380),
          curve: Curves.easeInOutCubic,
        );
        setState(() => _current = idx);
        break;
    }
    if (!fromAuto) HapticFeedback.selectionClick();
  }

  void _setMode(_CarouselMode m) {
    if (_mode == m) return;
    HapticFeedback.selectionClick();
    setState(() {
      _mode = m;
      
      if (m == _CarouselMode.orbit) {
        _angle = -_current * _step;
        _orbitCtrl.value = _angle;
      } else if (m == _CarouselMode.geser) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_hPageCtrl.hasClients) {
            // selalu di tengah loop, real index = Contact Bug saat 0
            _hPageCtrl.jumpToPage(_loopBase * _count + _current);
          }
        });
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_vPageCtrl.hasClients) {
            _vPageCtrl.jumpToPage(_current);
          }
        });
      }
    });
    _startAutoRotate();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _floatCtrl.dispose();
    _spinCtrl.dispose();
    _orbitCtrl.dispose();
    _revealCtrl.dispose();
    _hPageCtrl.dispose();
    _vPageCtrl.dispose();
    super.dispose();
  }

  int _nearestIndex(double angle) {
    int best = 0;
    double bestScore = double.infinity;
    for (int i = 0; i < _count; i++) {
      final a = _normalize(angle + i * _step);
      final score = a.abs();
      if (score < bestScore) {
        bestScore = score;
        best = i;
      }
    }
    return best;
  }

  double _normalize(double a) {
    a = a % (2 * math.pi);
    if (a > math.pi) a -= 2 * math.pi;
    if (a < -math.pi) a += 2 * math.pi;
    return a;
  }

  void _snapToNearest({double velocity = 0}) {
    var angle = _angle;
    if (velocity.abs() > 280) {
      angle += (velocity > 0 ? 1 : -1) * _step * 0.42;
    }
    final idx = _nearestIndex(angle);
    final target = -idx * _step;
    final delta = _normalize(target - _angle);
    _orbitCtrl.animateTo(
      _angle + delta,
      duration: Duration(
        milliseconds: (380 + (delta.abs() * 100)).round().clamp(380, 580),
      ),
      curve: Curves.easeOutCubic,
    );
    HapticFeedback.selectionClick();
    _startAutoRotate();
  }

  void _openItem(_CarouselItem item) {
    HapticFeedback.mediumImpact();
    switch (item.id) {
      case 'contact_bug':
      case 'bug_group':
        final isGroup = item.id == 'bug_group';
        if (widget.onOpenHome != null) {
          widget.onOpenHome!(isGroup);
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AttackPage(
                username: widget.username,
                password: widget.password,
                sessionKey: widget.sessionKey,
                listBug: widget.listBug,
                listBugGb: widget.listBugGb,
                role: widget.role,
                expiredDate: widget.expiredDate,
                startAsGroup: isGroup,
              ),
            ),
          );
        }
        break;
      case 'spam_pair':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SpamPairingPage(
              username: widget.username,
              role: widget.role,
              sessionKey: widget.sessionKey,
            ),
          ),
        );
        break;
      case 'market':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MarketPage()),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild langsung saat tema berubah (comic ↔ original) — tanpa delay
    return ListenableBuilder(
      listenable: AppTheme.instance,
      builder: (context, _) => _buildCarouselBody(context),
    );
  }

  Widget _buildCarouselBody(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bottomSafe = MediaQuery.of(context).padding.bottom;
    
    final orbitR = size.width * (widget.embedded ? 0.22 : 0.24);
    final cardW = size.width * (widget.embedded ? 0.62 : 0.68);
    final cardH = cardW * (widget.embedded ? 1.10 : 1.18);

    final accent = _items[_current].glow;
    final bgDeep = Color.lerp(const Color(0xFF05050A), accent, 0.12)!;
    final bgMid = Color.lerp(const Color(0xFF0C0C14), accent, 0.22)!;

    final comic = AppTheme.instance.isComic3d;
    final scaffoldBg = comic
        ? const Color(0xFFF5F8FB)
        : const Color(0xFF05050A);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: comic ? Brightness.dark : Brightness.light,
        statusBarBrightness: comic ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemStatusBarContrastEnforced: false,
      ),
      child: Scaffold(
      // Transparan biar wallpaper full sampai status bar (tanpa strip hitam)
      backgroundColor: comic ? scaffoldBg : Colors.transparent,
      extendBody: true,
      extendBodyBehindAppBar: true,
      body: AnimatedContainer(
        // 0ms — ganti tema comic/original langsung, tanpa delay
        duration: Duration.zero,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          // Comic 3D: putih neobrutalism; Original: transparan (foto di bawah)
          color: comic ? scaffoldBg : Colors.transparent,
          gradient: comic
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFF0F4F8), Color(0xFFFFFFFF), Color(0xFFF0F4F8)],
                )
              : null,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Latar foto cyberpunk FULL (termasuk status bar)
            if (!comic)
              Positioned.fill(
                child: IgnorePointer(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/images/carousel_bg_cyber.jpg',
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        filterQuality: FilterQuality.medium,
                        gaplessPlayback: true,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (_, __, ___) =>
                            const ColoredBox(color: Color(0xFF05050A)),
                      ),
                      // Overlay gelap biar kartu glass tetap kebaca
                      Container(
                        color: const Color(0xFF05050A).withOpacity(0.55),
                      ),
                    ],
                  ),
                ),
              ),
            AnimatedBuilder(
              animation: Listenable.merge([
                _revealCtrl,
                _floatCtrl,
                _spinCtrl,
                _orbitCtrl,
              ]),
              builder: (context, _) {
                return SizedBox.expand(
                  child: Opacity(
                  opacity: _revealOpacity.value,
                  child: Transform.scale(
                    scale: _revealScale.value,
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(
                        sigmaX: _revealBlur.value,
                        sigmaY: _revealBlur.value,
                      ),
                      child: SafeArea(
                        bottom: !widget.embedded,
                        child: Column(
                          children: [
                            SizedBox(height: widget.embedded ? 8 : 12),
                            
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: _AzuraStrip(accent: accent),
                            ),
                            const SizedBox(height: 8),
                            
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              child: _ModeBar(
                                mode: _mode,
                                accent: accent,
                                onSelect: _setMode,
                              ),
                            ),
                            // Spacer atas+bawah → carousel benar-benar di tengah
                            const Spacer(flex: 2),
                            SizedBox(
                              height: cardH +
                                  (_mode == _CarouselMode.scroll ? 16 : 22),
                              width: double.infinity,
                              child: _buildModeContent(
                                size: size,
                                orbitR: orbitR,
                                cardW: cardW,
                                cardH: cardH,
                              ),
                            ),
                            // Panah LANGSUNG di bawah kotak carousel
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _NavArrow(
                                  icon: Icons.chevron_left_rounded,
                                  accent: accent,
                                  onTap: () {
                                    _goToIndex(
                                      (_current - 1 + _count) % _count,
                                    );
                                    _startAutoRotate();
                                  },
                                ),
                                const SizedBox(width: 28),
                                _NavArrow(
                                  icon: Icons.chevron_right_rounded,
                                  accent: accent,
                                  onTap: () {
                                    _goToIndex((_current + 1) % _count);
                                    _startAutoRotate();
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(_count, (i) {
                                final active = i == _current;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 4),
                                  width: active ? 18 : 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: active
                                        ? _items[i].glow
                                        : (comic
                                            ? const Color(0xFF0A0A0A)
                                                .withOpacity(0.2)
                                            : Colors.white.withOpacity(0.18)),
                                  ),
                                );
                              }),
                            ),
                            const Spacer(flex: 1),
                            // Strip BUKA — teks & logo jelas di comic 3d
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 11),
                                decoration: comic
                                    ? NeoBrutal.card(
                                        color: Colors.white,
                                        radius: 14,
                                        borderWidth: 2.5,
                                      )
                                    : BoxDecoration(
                                        color: Colors.white.withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: Colors.white.withOpacity(0.14),
                                        ),
                                      ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          colors: _items[_current].gradient,
                                        ),
                                        border: comic
                                            ? Border.all(
                                                color: const Color(0xFF0A0A0A),
                                                width: 1.5,
                                              )
                                            : null,
                                      ),
                                      child: Icon(
                                        _items[_current].icon,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _items[_current].title,
                                            style: TextStyle(
                                              color: comic
                                                  ? const Color(0xFF0A0A0A)
                                                  : Colors.white,
                                              fontWeight: FontWeight.w900,
                                              fontSize: 14,
                                            ),
                                          ),
                                          Text(
                                            _items[_current].subtitle,
                                            style: TextStyle(
                                              color: comic
                                                  ? const Color(0xFF5A6A7A)
                                                  : Colors.white
                                                      .withOpacity(0.55),
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () =>
                                          _openItem(_items[_current]),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 8),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          gradient: LinearGradient(
                                            colors:
                                                _items[_current].gradient,
                                          ),
                                          border: comic
                                              ? Border.all(
                                                  color:
                                                      const Color(0xFF0A0A0A),
                                                  width: 1.5,
                                                )
                                              : null,
                                          boxShadow: comic
                                              ? NeoBrutal.hardShadow(
                                                  dx: 3, dy: 3)
                                              : null,
                                        ),
                                        child: const Text(
                                          'BUKA',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12,
                                            letterSpacing: 1,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // Naikkan strip BUKA biar tidak ketutup navbar
                            SizedBox(
                              height:
                                  widget.embedded ? 108 + bottomSafe : 12,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  ),
                );
              },
            ),
            AnimatedBuilder(
              animation: _revealCtrl,
              builder: (context, _) {
                final veil = (1.0 - _revealCtrl.value).clamp(0.0, 1.0);
                if (veil <= 0.01) return const SizedBox.shrink();
                return IgnorePointer(
                  child: Opacity(
                    opacity: veil * 0.55,
                    child: Container(color: const Color(0xFF05050A)),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    ), // Scaffold
    ); // AnnotatedRegion
  }

  Widget _buildModeContent({
    required Size size,
    required double orbitR,
    required double cardW,
    required double cardH,
  }) {
    switch (_mode) {
      case _CarouselMode.orbit:
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (d) {
            _dragging = true;
            _dragStartX = d.globalPosition.dx;
            _angleAtDragStart = _angle;
            _orbitCtrl.stop();
            _autoTimer?.cancel();
          },
          onHorizontalDragUpdate: (d) {
            final dx = d.globalPosition.dx - _dragStartX;
            setState(() {
              _angle = _angleAtDragStart + dx / size.width * 1.25;
              _current = _nearestIndex(_angle);
            });
          },
          onHorizontalDragEnd: (d) {
            _dragging = false;
            _snapToNearest(velocity: d.primaryVelocity ?? 0);
          },
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: _buildOrbitCards(
              orbitR: orbitR,
              cardW: cardW,
              cardH: cardH,
            ),
          ),
        );

      case _CarouselMode.geser:
        // loop infinite: Contact Bug → Bug Group → Market → Contact Bug ...
        // 1 swipe = 1 kartu berikutnya, smooth
        return PageView.builder(
          controller: _hPageCtrl,
          itemCount: _loopBase * 2 * _count,
          pageSnapping: true,
          allowImplicitScrolling: false,
          physics: const PageScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padEnds: true,
          onPageChanged: (i) {
            final real = i % _count;
            if (_current == real) return;
            setState(() => _current = real);
            _startAutoRotate();
          },
          itemBuilder: (context, i) {
            final real = i % _count;
            return AnimatedBuilder(
              animation: _hPageCtrl,
              builder: (context, child) {
                double scale = 1.0;
                double opacity = 1.0;
                if (_hPageCtrl.position.haveDimensions) {
                  final page = _hPageCtrl.page ?? i.toDouble();
                  final dist = (page - i).abs();
                  scale = (1 - (dist * 0.12)).clamp(0.82, 1.0);
                  opacity = (1 - (dist * 0.35)).clamp(0.45, 1.0);
                }
                return Center(
                  child: Opacity(
                    opacity: opacity,
                    child: Transform.scale(
                      scale: scale,
                      child: SizedBox(
                        width: cardW,
                        height: cardH,
                        child: _SphereCard(
                          item: _items[real],
                          isActive: real == _current,
                          spinAngle: real == _current
                              ? _spinCtrl.value * 2 * math.pi
                              : 0,
                          onTap: () {
                            if (real != _current) {
                              _goToIndex(real);
                            } else {
                              _openItem(_items[real]);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );

      case _CarouselMode.scroll:
        
        const descs = [
          'Kirim bug personal dengan modul Contact. Cepat, stabil, siap pakai.',
          'Tools aksi massal untuk grup. Kontrol penuh, multi target.',
          'Pantau harga crypto, saham, dan index real-time di satu layar.',
        ];
        return ListView.builder(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: _count,
          itemBuilder: (context, i) {
            final item = _items[i];
            final active = i == _current;
            return GestureDetector(
              onTap: () {
                setState(() => _current = i);
                _openItem(item);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                decoration: () {
                  final comic = AppTheme.instance.isComic3d;
                  if (comic) {
                    return BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
                      boxShadow: const [
                        BoxShadow(color: Color(0xFF0A0A0A), blurRadius: 0, offset: Offset(4, 4)),
                      ],
                    );
                  }
                  return BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF141820),
                      Color.lerp(const Color(0xFF0E1218), item.glow, 0.12)!,
                    ],
                  ),
                  border: Border.all(
                    color: Colors.transparent,
                    width: 0,
                  ),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: item.glow.withOpacity(0.18),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                );
                }(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: item.glow.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: item.glow.withOpacity(0.45),
                            ),
                          ),
                          child: Icon(item.icon, color: item.glow, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'Rajdhani',
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.subtitle,
                                style: TextStyle(
                                  color: item.glow.withOpacity(0.9),
                                  fontSize: 12,
                                  fontFamily: 'Rajdhani',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: item.glow.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: item.glow.withOpacity(0.4),
                            ),
                          ),
                          child: Text(
                            'MOD 0${i + 1}',
                            style: TextStyle(
                              color: item.glow,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'Rajdhani',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      descs[i],
                      style: TextStyle(
                        color: AppTheme.instance.isComic3d
                            ? const Color(0xFF0A0A0A).withOpacity(0.70)
                            : Colors.white.withOpacity(0.72),
                        fontSize: 12,
                        height: 1.35,
                        fontFamily: 'Rajdhani',
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: item.glow,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => _openItem(item),
                        child: const Text(
                          'START MODULE  →',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontFamily: 'Rajdhani',
                            letterSpacing: 1.2,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
    }
  }

  List<Widget> _buildOrbitCards({
    required double orbitR,
    required double cardW,
    required double cardH,
  }) {
    final entries = <Map<String, dynamic>>[];
    for (int i = 0; i < _count; i++) {
      final theta = _angle + i * _step;
      final depth = math.cos(theta);
      final x = math.sin(theta) * orbitR;
      entries.add({'i': i, 'theta': theta, 'depth': depth, 'x': x});
    }
    entries.sort(
        (a, b) => (a['depth'] as double).compareTo(b['depth'] as double));

    return entries.map((e) {
      final i = e['i'] as int;
      final depth = e['depth'] as double;
      final x = e['x'] as double;
      final item = _items[i];
      final isFront = i == _current;
      final t = ((depth + 1) / 2).clamp(0.0, 1.0);
      final scale = 0.78 + 0.22 * t;
      final opacity = 0.45 + 0.55 * t;
      final floatY =
          math.sin(_floatCtrl.value * math.pi * 2 + i) * (isFront ? 4 : 2);
      final rotY = -math.sin(e['theta'] as double) * 0.45;

      return Positioned(
        left: 0,
        right: 0,
        top: 0,
        bottom: 0,
        child: Align(
          alignment: Alignment.center,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0014)
              ..translate(x, floatY)
              ..rotateY(rotY)
              ..scale(scale),
            child: Opacity(
              opacity: opacity,
              child: SizedBox(
                width: cardW,
                height: cardH,
                child: _SphereCard(
                  item: item,
                  isActive: isFront,
                  spinAngle: isFront ? _spinCtrl.value * 2 * math.pi : 0,
                  onTap: () {
                    if (!isFront) {
                      _goToIndex(i);
                      _startAutoRotate();
                    } else {
                      _openItem(item);
                    }
                  },
                ),
              ),
            ),
          ),
        ),
      );
    }).toList();
  }
}

class _ModeBar extends StatelessWidget {
  final _CarouselMode mode;
  final Color accent;
  final ValueChanged<_CarouselMode> onSelect;

  const _ModeBar({
    required this.mode,
    required this.accent,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.instance.isComic3d
            ? Colors.white
            : const Color(0xFF12141A),
        borderRadius: BorderRadius.circular(
          AppTheme.instance.isComic3d ? 14 : 28,
        ),
        border: Border.all(
          color: AppTheme.instance.isComic3d
              ? const Color(0xFF0A0A0A)
              : Colors.white.withOpacity(0.08),
          width: AppTheme.instance.isComic3d ? 2.5 : 1,
        ),
        boxShadow: AppTheme.instance.isComic3d
            ? const [
                BoxShadow(
                  color: Color(0xFF000000),
                  offset: Offset(4, 4),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          _chip(
            label: 'GESER',
            icon: Icons.swipe_rounded,
            selected: mode == _CarouselMode.geser,
            onTap: () => onSelect(_CarouselMode.geser),
          ),
          _chip(
            label: 'ORBIT',
            icon: Icons.public_rounded,
            selected: mode == _CarouselMode.orbit,
            onTap: () => onSelect(_CarouselMode.orbit),
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: selected ? const Color(0xFFE53935) : Colors.transparent,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected
                    ? Colors.white
                    : (AppTheme.instance.isComic3d
                        ? const Color(0xFF0A0A0A).withOpacity(0.55)
                        : Colors.white.withOpacity(0.45)),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? Colors.white
                      : (AppTheme.instance.isComic3d
                          ? const Color(0xFF0A0A0A).withOpacity(0.60)
                          : Colors.white.withOpacity(0.5)),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AzuraStrip extends StatelessWidget {
  final Color accent;

  const _AzuraStrip({required this.accent});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: AppTheme.instance.isComic3d
            ? Colors.white
            : const Color(0xFF0A0E14).withOpacity(0.85),
        border: Border.all(
          color: AppTheme.instance.isComic3d
              ? const Color(0xFF0A0A0A)
              : accent.withOpacity(0.45),
          width: AppTheme.instance.isComic3d ? 2.5 : 1.2,
        ),
        boxShadow: [
          if (AppTheme.instance.isComic3d)
            const BoxShadow(
              color: Color(0xFF000000),
              blurRadius: 0,
              offset: Offset(4, 4),
            ),
          if (!AppTheme.instance.isComic3d)
            BoxShadow(
              color: accent.withOpacity(0.12),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.instance.isComic3d
                    ? const Color(0xFF0A0A0A)
                    : accent.withOpacity(0.7),
                width: AppTheme.instance.isComic3d ? 2.5 : 1.5,
              ),
              boxShadow: AppTheme.instance.isComic3d
                  ? const [
                      BoxShadow(
                        color: Color(0xFF000000),
                        blurRadius: 0,
                        offset: Offset(3, 3),
                      ),
                    ]
                  : [
                      BoxShadow(color: accent.withOpacity(0.25), blurRadius: 10),
                    ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/logo.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Image.asset(
                  'assets/icon/icon.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: accent.withOpacity(0.2),
                    child: Icon(Icons.shield_rounded, color: accent, size: 22),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'DAZXNELTRAZ V3',
                      style: TextStyle(
                        color: AppTheme.instance.isComic3d
                            ? const Color(0xFF0A0A0A)
                            : Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        fontFamily: 'Orbitron',
                        shadows: AppTheme.instance.isComic3d
                            ? const [
                                Shadow(
                                  color: Color(0xFF000000),
                                  offset: Offset(1, 1),
                                  blurRadius: 0,
                                ),
                              ]
                            : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 18,
                      height: 2.5,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: const Color(0xFF00E676).withOpacity(0.15),
                        border: Border.all(
                          color: const Color(0xFF00E676).withOpacity(0.5),
                        ),
                      ),
                      child: const Text(
                        'version 4.0',
                        style: TextStyle(
                          color: Color(0xFF00E676),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: accent.withOpacity(0.12),
                        border: Border.all(color: accent.withOpacity(0.4)),
                      ),
                      child: Text(
                        'Crash Module',
                        style: TextStyle(
                          color: accent,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'Geser atau ketuk kartunya, bos!',
                  style: TextStyle(
                    color: AppTheme.instance.isComic3d
                        ? const Color(0xFF0A0A0A).withOpacity(0.55)
                        : Colors.white.withOpacity(0.45),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavArrow extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _NavArrow({
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.06),
          border: Border.all(color: accent.withOpacity(0.45), width: 1.2),
          boxShadow: [
            BoxShadow(color: accent.withOpacity(0.15), blurRadius: 10),
          ],
        ),
        child: Icon(icon, color: Colors.white.withOpacity(0.9), size: 28),
      ),
    );
  }
}

class _CarouselItem {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradient;
  final Color glow;
  final String tag;

  const _CarouselItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.glow,
    required this.tag,
  });
}

class _SphereCard extends StatelessWidget {
  final _CarouselItem item;
  final bool isActive;
  final double spinAngle;
  final VoidCallback onTap;

  const _SphereCard({
    required this.item,
    required this.isActive,
    required this.spinAngle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const radius = 28.0;

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(
                AppTheme.instance.isComic3d ? 18 : radius,
              ),
              color: AppTheme.instance.isComic3d
                  ? const Color(0xFF14141C)
                  : null,
              gradient: AppTheme.instance.isComic3d
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(0.11),
                        Colors.white.withOpacity(0.03),
                      ],
                    ),
              border: Border.all(
                color: AppTheme.instance.isComic3d
                    ? const Color(0xFF0A0A0A)
                    : (isActive
                        ? item.glow.withOpacity(0.8)
                        : Colors.white.withOpacity(0.12)),
                width: AppTheme.instance.isComic3d
                    ? 2.5
                    : (isActive ? 1.6 : 1.0),
              ),
              boxShadow: AppTheme.instance.isComic3d
                  ? const [
                      BoxShadow(
                        color: Color(0xFF000000),
                        offset: Offset(4, 4),
                        blurRadius: 0,
                      ),
                    ]
                  : null,
            ),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  top: -28,
                  left: 24,
                  right: 24,
                  child: Container(
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          item.glow.withOpacity(0.3),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                if (isActive)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _SpinRingPainter(
                        color: item.glow.withOpacity(0.4),
                        angle: spinAngle,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: item.gradient.first.withOpacity(0.22),
                          border: Border.all(
                            color: item.gradient.first.withOpacity(0.5),
                          ),
                        ),
                        child: Text(
                          item.tag,
                          style: TextStyle(
                            color: item.glow,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: item.gradient),
                          boxShadow: [
                            BoxShadow(
                              color: item.glow.withOpacity(0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child:
                            Icon(item.icon, color: Colors.white, size: 28),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        item.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.subtitle,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.1),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 15,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Ketuk buat buka',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.35),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpinRingPainter extends CustomPainter {
  final Color color;
  final double angle;

  _SpinRingPainter({required this.color, required this.angle});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.4;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..color = color;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius),
      0,
      math.pi * 0.65,
      false,
      paint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius),
      math.pi * 1.15,
      math.pi * 0.4,
      false,
      paint..color = color.withOpacity(0.45),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpinRingPainter old) =>
      old.angle != angle || old.color != color;
}
