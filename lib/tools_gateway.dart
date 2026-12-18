import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'comic_style.dart';
import 'app_background.dart';
import 'manage_server.dart';
import 'wifi_internal.dart';
import 'wifi_external.dart';
import 'ddos_panel.dart';
import 'control_panel.dart';
import 'nik_check.dart';
import 'tiktok_page.dart';
import 'instagram_page.dart';
import 'qr_gen.dart';
import 'domain_page.dart';
import 'spam_ngl.dart';
import 'iqc.dart';
import 'ai_tools_page.dart';
import 'anime_page.dart';
import 'spam_pair.dart';
import 'wallpaper_tools_page.dart';
import 'wallpaper_manager.dart';
import 'azurgram_page.dart';
import 'musik_page.dart';
import 'music_page.dart';
import 'add_gmail_page.dart';

class ToolsPage extends StatelessWidget {
  final String sessionKey;
  final String userRole;
  final List<Map<String, dynamic>> listDoos;
  final String username;

  ToolsPage({
    super.key,
    required this.sessionKey,
    required this.userRole,
    required this.listDoos,
    this.username = 'Dazxneltraz V3',
  });

  
  Color get _bg => AppTheme.instance.bg;
  Color get _card => AppTheme.instance.card;
  Color get _surface => AppTheme.instance.surface;
  Color get _orange => AppTheme.instance.accent;
  Color get _orangeSoft => AppTheme.instance.accentSoft;
  Color get _text => AppTheme.instance.textPrimary;
  Color get _muted => AppTheme.instance.textSecondary;
  Color get _border => AppTheme.instance.border;
  Color get _onAccent => AppTheme.instance.iconOnAccent;
  bool get _isLight => AppTheme.instance.isLight;

  final Map<String, int> _toolsCount = const {
    "Azurgram": 1,
    "AI Tools": 1,
    "Thema": 1,
    "Background apps": 1,
    "Spam Pair": 1,
    "RAT": 1,
    "Spotify": 1,
    "Add Gmail": 1,
    "DDoS Tools": 2,
    "Network": 3,
    "OSINT": 4,
    "Downloader": 2,
    "Utilities": 3,
    "Random": 3,
  };

  int get _totalTools => _toolsCount.values.fold(0, (a, b) => a + b);
  int _cnt(String k) => _toolsCount[k] ?? 1;

  @override
  Widget build(BuildContext context) {
    final categories = [
      _Cat(
        icon: Icons.camera_alt_rounded,
        title: 'DAZXGRAM',
        subtitle: 'Story · Follow · Post IG style',
        count: _cnt('DAZXGRAM'),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AzurgramPage(
                username: username,
                sessionKey: sessionKey,
              ),
            ),
          );
        },
      ),
      _Cat(
        icon: Icons.smart_toy_rounded,
        title: 'AI Tools',
        subtitle: 'Asisten, Code Fixer',
        count: _cnt('AI Tools'),
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const AiToolsPage()));
        },
      ),
      
      _Cat(
        icon: Icons.palette_rounded,
        title: 'Thema',
        subtitle: 'Desaign and ui',
        count: _cnt('Tema'),
        onTap: () => _showThemePicker(context),
      ),
      _Cat(
        icon: Icons.wallpaper_rounded,
        title: 'Background apps',
        subtitle: 'Ganti latar Home & Dashboard',
        count: _cnt('Background apps'),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const WallpaperToolsPage()),
          );
        },
      ),
      
      _Cat(
        icon: Icons.phonelink_lock_rounded,
        title: 'Spam Pair',
        subtitle: 'WhatsApp pairing spam',
        count: _cnt('Spam Pair'),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SpamPairingPage(
                username: 'Dazxneltraz V3',
                role: userRole,
                sessionKey: sessionKey,
              ),
            ),
          );
        },
      ),
      _Cat(
        icon: Icons.phone_android_rounded,
        title: 'RAT',
        subtitle: 'Remote Acces Trojan',
        count: _cnt('RAT'),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ControlPanelPage()),
          );
        },
      ),
      // Spotify original
      _Cat(
        icon: Icons.library_music_rounded,
        title: 'Spotify',
        subtitle: 'Musik & playlist',
        count: 1,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MusikPage()),
          );
        },
      ),
      // Add Gmail di samping Spotify
      _Cat(
        icon: Icons.mail_outline_rounded,
        title: 'Add Gmail',
        subtitle: 'Tambah akun Gmail',
        count: 1,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddGmailPage()),
          );
        },
      ),
      _Cat(
        icon: Icons.dns_rounded,
        title: 'DDoS',
        subtitle: 'Attack Panel & Server',
        count: _cnt('DDoS Tools'),
        onTap: () => _showDDoSTools(context),
      ),

      _Cat(
        icon: Icons.wifi_rounded,
        title: 'Network',
        subtitle: 'WiFi & Spam tools',
        count: _cnt('Network'),
        onTap: () => _showNetworkTools(context),
      ),
      _Cat(
        icon: Icons.travel_explore_rounded,
        title: 'OSINT',
        subtitle: 'Lookup & Investigate',
        count: _cnt('OSINT'),
        onTap: () => _showOSINTTools(context),
      ),
      _Cat(
        icon: Icons.cloud_download_rounded,
        title: 'Downloader',
        subtitle: 'Social media saver',
        count: _cnt('Downloader'),
        onTap: () => _showDownloaderTools(context),
      ),
      _Cat(
        icon: Icons.handyman_rounded,
        title: 'Utilities',
        subtitle: 'QR, scanner & extra',
        count: _cnt('Utilities'),
        onTap: () => _showUtilityTools(context),
      ),
      _Cat(
        icon: Icons.psychology_rounded,
        title: 'Random',
        subtitle: 'IQC · NGL · Anime',
        count: _cnt('Random'),
        onTap: () => _showRandomTools(context),
      ),
    ];

    return ListenableBuilder(
      listenable: AppTheme.instance,
      builder: (context, _) {
    return Scaffold(
      // transparent: biar bg parent tembus di belakang floating nav (no black strip)
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
        bottom: false, // nav floating overlays — no extra system strip
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildHeroBanner()),
            SliverToBoxAdapter(child: _buildStatsRow()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'KATEGORI MENU',
                            style: TextStyle(
                              color: _text,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pilih kategori menu yang Anda butuhkan.',
                            style: TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _orange.withOpacity(0.35)),
                      ),
                      child: Text(
                        '${categories.length} Modules',
                        style: TextStyle(
                          color: _orange,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.92,
                ),
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _buildCategoryCard(categories[i]),
                  childCount: categories.length,
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
      },
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      height: 150,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(_isLight ? 0.08 : 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            
            Image.asset(
              'assets/images/tools_banner.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _isLight
                        ? [const Color(0xFFE8EEF5), const Color(0xFFD0D8E0)]
                        : [const Color(0xFF1A1F2A), const Color(0xFF0D1117)],
                  ),
                ),
              ),
            ),
            
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.black.withOpacity(_isLight ? 0.45 : 0.55),
                    Colors.black.withOpacity(_isLight ? 0.20 : 0.28),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Positioned(
              right: 16,
              top: 16,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.35),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white24),
                ),
                child: const Icon(Icons.build_circle_outlined, color: Colors.white, size: 28),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'DAZXNELTRAZ V3 TOOLS',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Tools Gateway',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Quick Actions · Network · OSINT · AI · Utilities',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          _statCell('ROLE', userRole.toUpperCase()),
          _vDivider(),
          _statCell('JUMLAH MENU', '$_totalTools TOOLS'),
          _vDivider(),
          _statCell('SESSION', 'READY'),
        ],
      ),
    );
  }

  Widget _vDivider() => Container(width: 1, height: 32, color: _border);

  Widget _statCell(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.6)),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(color: _text, fontSize: 12, fontWeight: FontWeight.w800),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(_Cat cat) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: cat.onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(_isLight ? 0.05 : 0.22),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _isLight
                      ? Colors.black.withOpacity(0.05)
                      : _orange.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _isLight
                        ? Colors.black.withOpacity(0.08)
                        : _orange.withOpacity(0.28),
                  ),
                ),
                child: Icon(
                  cat.icon,
                  color: _isLight ? Colors.black87 : _orange,
                  size: 24,
                ),
              ),
              const Spacer(),
              Text(
                cat.title,
                style: TextStyle(
                  color: _text,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                cat.subtitle,
                style: TextStyle(color: _muted, fontSize: 11, height: 1.3),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                '${cat.count} tools',
                style: TextStyle(
                  color: _isLight ? Colors.black54 : _orange.withOpacity(0.9),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  
  Widget _buildBottomSheet({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: _muted.withOpacity(0.4),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: _orange, size: 22),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    color: _text,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: _border, height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final neon = NeonGlass.neonAt(label.hashCode.abs());
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: NeonGlass.bentoTile(neon: neon, radius: 16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: neon.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: neon.withOpacity(0.5)),
                  ),
                  child: Icon(icon, color: neon, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      // Neon tile selalu gelap → teks putih biar keliatan di Comic 3D
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Rajdhani',
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: neon.withOpacity(0.8), size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }

  

  void _showDDoSTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent, 
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.55,
        child: _buildBottomSheet(
          title: "DDoS Tools",
          icon: Icons.flash_on,
          children: [
            _buildToolOption(
              icon: Icons.flash_on,
              label: "Attack Panel",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AttackPanel(sessionKey: sessionKey, listDoos: listDoos),
                  ),
                );
              },
            ),
            _buildToolOption(
              icon: Icons.dns,
              label: "Manage Server",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ManageServerPage(keyToken: sessionKey)),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showNetworkTools(BuildContext context) {
    final children = <Widget>[
      _buildToolOption(
        icon: Icons.newspaper_outlined,
        label: "Spam NGL",
        onTap: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => NglPage()));
        },
      ),
      _buildToolOption(
        icon: Icons.wifi_off,
        label: "WiFi Killer (Internal)",
        onTap: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => WifiKillerPage()));
        },
      ),
    ];
    if (userRole == "vip" || userRole == "owner") {
      children.add(
        _buildToolOption(
          icon: Icons.router,
          label: "WiFi Killer (External)",
          onTap: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => WifiInternalPage(sessionKey: sessionKey)),
            );
          },
        ),
      );
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent, 
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.55,
        child: _buildBottomSheet(
          title: "Network Tools",
          icon: Icons.wifi,
          children: children,
        ),
      ),
    );
  }

  void _showOSINTTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent, 
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: _buildBottomSheet(
          title: "OSINT Tools",
          icon: Icons.search,
          children: [
            _buildToolOption(
              icon: Icons.badge,
              label: "NIK Checker",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const NikCheckerPage()));
              },
            ),
            _buildToolOption(
              icon: Icons.language,
              label: "Domain Lookup",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const DomainOsintPage()));
              },
            ),
            _buildToolOption(
              icon: Icons.music_note,
              label: "TikTok Tools",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const TiktokDownloaderPage()));
              },
            ),
            _buildToolOption(
              icon: Icons.camera_alt,
              label: "Instagram Tools",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const InstagramDownloaderPage()));
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDownloaderTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent, 
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.5,
        child: _buildBottomSheet(
          title: "Downloader",
          icon: Icons.download,
          children: [
            _buildToolOption(
              icon: Icons.music_note,
              label: "TikTok Downloader",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const TiktokDownloaderPage()));
              },
            ),
            _buildToolOption(
              icon: Icons.camera_alt,
              label: "Instagram Downloader",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const InstagramDownloaderPage()));
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showUtilityTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent, 
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.55,
        child: _buildBottomSheet(
          title: "Utility Tools",
          icon: Icons.build,
          children: [
            _buildToolOption(
              icon: Icons.qr_code,
              label: "QR Generator",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const QrGeneratorPage()));
              },
            ),
            _buildToolOption(
              icon: Icons.security,
              label: "IP Scanner",
              onTap: () => _showComingSoon(context),
            ),
            _buildToolOption(
              icon: Icons.network_check,
              label: "Port Scanner",
              onTap: () => _showComingSoon(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showRandomTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent, 
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.62,
        child: _buildBottomSheet(
          title: "Random Tools",
          icon: Icons.shuffle_rounded,
          children: [
            _buildToolOption(
              icon: Icons.psychology_rounded,
              label: "IQC",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const IQCScreen()));
              },
            ),
            _buildToolOption(
              icon: Icons.mail_outline_rounded,
              label: "Spam NGL",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const NglPage()));
              },
            ),
            _buildToolOption(
              icon: Icons.movie_filter_rounded,
              label: "Streaming Anime",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => HomeAnimePage(
                      username: 'Dazxneltraz V3',
                      role: userRole,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Feature Coming Soon!',
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
        ),
        backgroundColor: _orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

  void _showThemePicker(BuildContext context) {
    final comic = AppTheme.instance.isComic3d;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return ListenableBuilder(
          listenable: AppTheme.instance,
          builder: (ctx, _) {
            final isComic = AppTheme.instance.isComic3d;
            final sheetBg = AppTheme.instance.card;
            final txt = AppTheme.instance.textPrimary;
            final muted = AppTheme.instance.textSecondary;
            final accent = AppTheme.instance.accent;
            return Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: accent.withOpacity(0.45), width: 2),
                boxShadow: const [
                  BoxShadow(color: Colors.black54, offset: Offset(0, 8), blurRadius: 24),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.palette_rounded, color: accent, size: 22),
                      const SizedBox(width: 10),
                      Text(
                        'TEMA WARNA & UIX',
                        style: TextStyle(
                          color: txt,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          fontFamily: 'Rajdhani',
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pilih gaya tampilan aplikasi',
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  _themeOption(
                    ctx,
                    title: 'Original',
                    subtitle: 'Original',
                    selected: !isComic,
                    color: const Color(0xFF00DDFF),
                    onTap: () async {
                      await AppTheme.instance.setComic3d(false);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                  const SizedBox(height: 10),
                  _themeOption(
                    ctx,
                    title: 'Comic 3D',
                    subtitle: 'Comic 3D',
                    selected: isComic,
                    color: const Color(0xFF0A0A0A),
                    onTap: () async {
                      await AppTheme.instance.setComic3d(true);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _themeOption(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    final txt = AppTheme.instance.textPrimary;
    final muted = AppTheme.instance.textSecondary;
    final card = AppTheme.instance.surface;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? color.withOpacity(0.15) : card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : color.withOpacity(0.25),
              width: selected ? 2.5 : 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withOpacity(0.5)),
                ),
                child: Icon(
                  title == 'Original' ? Icons.dark_mode_rounded : Icons.auto_awesome,
                  color: color,
                  size: 22,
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
                        color: txt,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        fontFamily: 'Rajdhani',
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, color: color, size: 22),
            ],
          ),
        ),
      ),
    );
  }

class _Cat {
  final IconData icon;
  final String title;
  final String subtitle;
  final int count;
  final VoidCallback onTap;
  const _Cat({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.onTap,
  });
}
