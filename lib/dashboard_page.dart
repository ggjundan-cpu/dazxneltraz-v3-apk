import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' show cos, sin;
import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'theme_manager.dart';
import 'app_background.dart';
import 'wallpaper_manager.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:carousel_slider/carousel_slider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'login_page.dart';
import 'home_page.dart';
import 'info_page.dart';
import 'comic_style.dart';
import 'whatsapp_icon.dart';
import 'tools_gateway.dart';
import 'azurgram_page.dart';
import 'bug_sender.dart';
import 'chat_global_page.dart';
import 'chat_private_page.dart';
import 'contact_page.dart';
import 'profile_page.dart';
import 'seller_page.dart';
import 'owner_page.dart';
import 'glassy_carousel_page.dart';
import 'partner_page.dart';
import 'moderator_page.dart';
import 'riwayat_page.dart';
import 'role_upgrade_page.dart';
import 'alquran.dart' hide PlayerState, AudioPlayer;
import 'hadis_page.dart';
import 'kingz_page.dart';
import 'tk_page.dart';
import 'pemula_page.dart';
import 'fullup_page.dart';
import 'spotify_music_player.dart';
import 'global_music_player.dart';
import 'package:audioplayers/audioplayers.dart';
import 'musik_page.dart';
import 'spotify_logo.dart';
import 'package:battery_plus/battery_plus.dart';
import 'control_panel.dart';
import 'api.dart';
import 'profile_image_helper.dart';

class SholatService {
  Future<Map<String, dynamic>> getJadwalSholat(String cityId) async {
    try {
      final now = DateTime.now();
      final date = "${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}";
      final response = await http.get(
        Uri.parse('https://api.myquran.com/v1/sholat/jadwal/$cityId/$date'),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      }
    } catch (e) { print('Error fetching sholat schedule: $e'); }
    return {};
  }

  Future<List<dynamic>> searchKota(String query) async {
    try {
      final response = await http.get(
        Uri.parse('https://api.myquran.com/v1/sholat/kota/cari/$query'),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'] ?? [];
      }
    } catch (e) { print('Error searching cities: $e'); }
    return [];
  }
}

class DashboardPage extends StatefulWidget {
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

  const DashboardPage({
    super.key,
    required this.username,
    required this.password,
    required this.role,
    required this.expiredDate,
    required this.listBug,
    this.listBugGb = const [],
    required this.listDoos,
    required this.sessionKey,
    required this.uid, 
    required this.news,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with TickerProviderStateMixin, WidgetsBindingObserver, AutomaticKeepAliveClientMixin {

  @override
  bool get wantKeepAlive => true;

  late AnimationController _controller;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  late AnimationController _musicSpinController;
  late AnimationController _blackholeController;
  Offset _blackholeOffset = Offset.zero;
  bool _musicPlaying = false;
  int _privateUnreadTotal = 0;
  List<Map<String, dynamic>> _azurgramUsers = [];
  bool _azurgramUsersLoaded = false;

  late Animation<double> _animation;
  late WebSocketChannel channel;

  late String sessionKey;
  late String username;
  late String password;
  late String role;
  late String expiredDate;
  late String uid; 
  late List<Map<String, dynamic>> listBug;
  late List<Map<String, dynamic>> listBugGb;
  late List<Map<String, dynamic>> listDoos;
  late List<dynamic> newsList;

  String androidId = "unknown";
  File? _profileImage;

  VideoPlayerController? _profileVideoController;
  bool _isVideoInitialized = false;
  bool _isVideoError = false;
  bool _isVideoLoading = false;

  VideoPlayerController? _operatorVideoController;
  bool _operatorVideoReady = false;

  int _bottomNavIndex = 0;
  Widget? _cachedCarousel;
  Widget? _cachedInfo;
  Widget? _cachedTools;
  double _navAnimIndex = 0;
  Widget _selectedPage = const Placeholder();
  
  bool _onCreatePage = false;
  bool _onHomePage = false; // home/AttackPage — navbar disembunyikan

  int onlineUsers = 0;
  int activeConnections = 0;
  int totalUsers = 0;
  int _pasarBgIndex = 0;
  int _titlePhase = 0; 
  String _titleText = '';
  Timer? _titleTimer;
  static const List<String> _titleWords = ['Dazxneltraz V3', 'Execution'];

  Timer? _pasarBgTimer;

  
  bool get _isLight => AppTheme.instance.isLight;
  Color get _bgDark => AppTheme.instance.bg;
  Color get _cardColor => AppTheme.instance.card;
  Color get _surfaceColor => AppTheme.instance.surface;
  Color get _accentColor => AppTheme.instance.accent;
  Color get _accentSoft => AppTheme.instance.accentSoft;
  Color get _textPrimary => AppTheme.instance.textPrimary;
  Color get _textSecondary => AppTheme.instance.textSecondary;
  bool get _comicDash => AppTheme.instance.isComic3d;
  Color get _borderColor => _comicDash
      ? const Color(0xFF0A0A0A)
      : const Color(0xFF2A2A3D);
  Color get _glowColor => AppTheme.instance.accent;

  /// Kartu dashboard — Comic 3D = neo putih; Original = cyber gelap
  Color get _dashCardBg =>
      _comicDash ? Colors.white : const Color(0xFF161622);
  Color get _dashText =>
      _comicDash ? const Color(0xFF0A0A0A) : Colors.white;
  Color get _dashMuted =>
      _comicDash ? const Color(0xFF4B5563) : Colors.white.withOpacity(0.70);

  BoxDecoration _dashCardDeco({Color? accent, double radius = 16}) {
    if (_comicDash) {
      return BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
        boxShadow: const [
          BoxShadow(color: Color(0xFF000000), offset: Offset(4, 4), blurRadius: 0),
        ],
      );
    }
    return BoxDecoration(
      color: const Color(0xFF161622),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: (accent ?? const Color(0xFF00DDFF)).withOpacity(0.45),
        width: 1.4,
      ),
    );
  }

  
  final Color _colorBlack = const Color(0xFF08080C);
  final Color _colorDarkBase = const Color(0xFF101018);
  final Color _colorCardBg = const Color(0xFF05050A);
  final Color _neonRed = const Color(0xFFE8364F);
  final Color _neonCyan = AppTheme.instance.accent;
  final Color _neonPurple = const Color(0xFFA855F7);
  final Color _neonGreen = const Color(0xFF34D399);
  final Color _neonPink = const Color(0xFFF472B6);
  final Color _neonOrange = const Color(0xFFFB923C);
  final Color _neonBlue = const Color(0xFF38BDF8);
  final Color _neonWhite = const Color(0xFFF0F4FF);

  
  Map<String, dynamic>? _jadwalSholat;
  String _selectedCityId = "1301";
  String _selectedCityName = "Jakarta";
  double? _userLat;
  double? _userLon;
  bool _locPermissionAsked = false;
  bool _isLoadingSholat = false;
  final SholatService _sholatService = SholatService();
  List<dynamic> _cityList = [];
  int _remainingDays = 0;

  
  List<Map<String, String>> _governmentNews = [];
  bool _isLoadingGovernmentNews = false;

  
  List<Map<String, dynamic>> _animeList = [];
  bool _isLoadingAnime = false; // jangan spinner dulu — tampilkan saat data ada

  
  Map<String, dynamic>? _weatherData;
  String _selectedWeatherCity = "Jakarta";

  
  static const List<String> _poweredByLines = [
    'Hello world',
    'Developer by danzvr21',
    'Didukung oleh danzvr21',
  ];
  int _poweredByLineIndex = 0;
  String _poweredByDisplay = '';
  int _poweredByCharIndex = 0;
  bool _poweredByDeleting = false;
  Timer? _poweredByTimer;
  bool _isWeatherLoading = true;
  TextEditingController _searchCityController = TextEditingController();
  List<String> _filteredCities = [];

  final Map<String, Map<String, double>> _indonesianCities = {
    'Jakarta': {'lat': -6.2088, 'lon': 106.8456},
    'Bandung': {'lat': -6.9175, 'lon': 107.6191},
    'Surabaya': {'lat': -7.2575, 'lon': 112.7521},
    'Medan': {'lat': 3.5952, 'lon': 98.6722},
    'Makassar': {'lat': -5.1477, 'lon': 119.4327},
    'Yogyakarta': {'lat': -7.7956, 'lon': 110.3695},
    'Semarang': {'lat': -6.9667, 'lon': 110.4167},
    'Denpasar': {'lat': -8.6705, 'lon': 115.2126},
    'Palembang': {'lat': -2.9761, 'lon': 104.7754},
    'Pekanbaru': {'lat': 0.5333, 'lon': 101.4500},
    'Tangerang': {'lat': -6.1783, 'lon': 106.6319},
    'Bekasi': {'lat': -6.2349, 'lon': 106.9896},
    'Depok': {'lat': -6.4025, 'lon': 106.7942},
    'Bogor': {'lat': -6.5971, 'lon': 106.8060},
    'Cimahi': {'lat': -6.8722, 'lon': 107.5426},
    'Malang': {'lat': -7.9797, 'lon': 112.6304},
    'Balikpapan': {'lat': -1.2379, 'lon': 116.8579},
    'Pontianak': {'lat': -0.0263, 'lon': 109.3425},
    'Banjarmasin': {'lat': -3.3186, 'lon': 114.5904},
    'Manado': {'lat': 1.4748, 'lon': 124.8421},
    'Ambon': {'lat': -3.6554, 'lon': 128.1908},
    'Jayapura': {'lat': -2.5916, 'lon': 140.6690},
    'Kupang': {'lat': -10.1772, 'lon': 123.6070},
    'Mataram': {'lat': -8.5833, 'lon': 116.1167},
    'Padang': {'lat': -0.9471, 'lon': 100.4172},
    'Jambi': {'lat': -1.6101, 'lon': 103.6131},
    'Bengkulu': {'lat': -3.7928, 'lon': 102.2609},
    'Lampung': {'lat': -5.4230, 'lon': 105.2631},
    'Pangkal Pinang': {'lat': -2.1316, 'lon': 106.1093},
    'Batam': {'lat': 1.0456, 'lon': 104.0305},
    
    'Tanjung Pinang': {'lat': 0.9170, 'lon': 104.4500},
        'Aceh': {'lat': 5.5483, 'lon': 95.3238},
    'Banda Aceh': {'lat': 5.5483, 'lon': 95.3238},
    'Lhokseumawe': {'lat': 5.1801, 'lon': 97.1507},
    'Samarinda': {'lat': -0.5022, 'lon': 117.1536},
    'Balikpapan': {'lat': -1.2379, 'lon': 116.8529},
    'Pontianak': {'lat': -0.0263, 'lon': 109.3425},
    'Palangkaraya': {'lat': -2.2136, 'lon': 113.9108},
    'Banjarmasin': {'lat': -3.3186, 'lon': 114.5943},
    'Manado': {'lat': 1.4748, 'lon': 124.8421},
    'Kendari': {'lat': -3.9985, 'lon': 122.513},
    'Makassar': {'lat': -5.1477, 'lon': 119.4327},
    'Palu': {'lat': -0.9003, 'lon': 119.8779},
    'Gorontalo': {'lat': 0.5435, 'lon': 123.0568},
    'Ambon': {'lat': -3.6954, 'lon': 128.1814},
    'Ternate': {'lat': 0.7883, 'lon': 127.3811},
    'Jayapura': {'lat': -2.5916, 'lon': 140.669},
    'Sorong': {'lat': -0.8761, 'lon': 131.2558},
    'Merauke': {'lat': -8.4962, 'lon': 140.3949},
    'Kupang': {'lat': -10.1772, 'lon': 123.607},
    'Mataram': {'lat': -8.5833, 'lon': 116.1167},
    'Denpasar': {'lat': -8.6705, 'lon': 115.2126},
    'Cirebon': {'lat': -6.732, 'lon': 108.5523},
    'Tasikmalaya': {'lat': -7.3506, 'lon': 108.2172},
    'Sukabumi': {'lat': -6.9277, 'lon': 106.93},
    'Serang': {'lat': -6.1104, 'lon': 106.163},
    'Cilegon': {'lat': -6.0025, 'lon': 106.0111},
    'Magelang': {'lat': -7.4797, 'lon': 110.2177},
    'Solo': {'lat': -7.5755, 'lon': 110.8243},
    'Surakarta': {'lat': -7.5755, 'lon': 110.8243},
    'Madiun': {'lat': -7.6298, 'lon': 111.53},
    'Kediri': {'lat': -7.848, 'lon': 112.016},
    'Probolinggo': {'lat': -7.7764, 'lon': 113.2037},
    'Jember': {'lat': -8.1845, 'lon': 113.6681},
    'Banyuwangi': {'lat': -8.2192, 'lon': 114.3691},
    'Pekalongan': {'lat': -6.8898, 'lon': 109.6753},
    'Tegal': {'lat': -6.8694, 'lon': 109.1402},
    'Purwokerto': {'lat': -7.4314, 'lon': 109.2476},
    'Cilacap': {'lat': -7.726, 'lon': 109.009},
    'Singapore': {'lat': 1.3521, 'lon': 103.8198},
    'Kuala Lumpur': {'lat': 3.1390, 'lon': 101.6869},
    'Bangkok': {'lat': 13.7563, 'lon': 100.5018},
    'Tokyo': {'lat': 35.6762, 'lon': 139.6503},
    'Seoul': {'lat': 37.5665, 'lon': 126.9780},
    'Hong Kong': {'lat': 22.3193, 'lon': 114.1694},
    'Dubai': {'lat': 25.2048, 'lon': 55.2708},
    'London': {'lat': 51.5074, 'lon': -0.1278},
    'New York': {'lat': 40.7128, 'lon': -74.0060},
    'Paris': {'lat': 48.8566, 'lon': 2.3522},
    'Sydney': {'lat': -33.8688, 'lon': 151.2093},
    'Riyadh': {'lat': 24.7136, 'lon': 46.6753},
    'Istanbul': {'lat': 41.0082, 'lon': 28.9784},
    'Cairo': {'lat': 30.0444, 'lon': 31.2357},

  };

  
  String deviceModel = "Unknown";
  int batteryLevel = 0;
  String batteryState = "Unknown";
  final Battery _battery = Battery();
  StreamSubscription<BatteryState>? _batterySub;
  int sdkInt = 0;
  int _totalRamMb = 4096;
  int _usedRamMb = 2340;
  int _totalStorageGb = 128;
  int _freeStorageGb = 86;
  String _networkType = "WiFi";
  int _signalStrength = 85;
  // ValueNotifier = update jam/sholat TANPA rebuild seluruh dashboard (hilangkan lag scroll)
  final ValueNotifier<String> _clockTime = ValueNotifier<String>("00:00:00");
  
  int _tzOffsetHours = 7;
  String get _tzLabel {
    switch (_tzOffsetHours) {
      case 8: return 'WITA';
      case 9: return 'WIT';
      default: return 'WIB';
    }
  }
  DateTime get _nowInZone {
    final utc = DateTime.now().toUtc();
    return utc.add(Duration(hours: _tzOffsetHours));
  }
  final ValueNotifier<String> _sholatCountdown = ValueNotifier<String>("--:--:--");
  String _hadithText = "Sempatkan Waktumu\nUntuk Membaca 1 Hadist";
  String _hadithFull = "";
  String _hadithArab = "";
  String _hadithSource = "Sahih Muslim";
  String _hadithNumber = "";
  bool _isLoadingHadith = false;
  bool _qaGridMode = false; 
  int _quickActionPage = 0;
  Timer? _sholatTimer;
  final ScrollController _animeScrollController = ScrollController();
  Timer? _animeScrollTimer;

  
  int _accountDaysLeft = 0;
  double _accountProgress = 0.0;
  String _accountStatus = "AKTIF";
  bool _isAccountExpired = false;

  Timer? _clockTimer;

  
  
  
  @override
  void initState() {
    AppTheme.instance.addListener(_onThemeChanged);
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    sessionKey   = widget.sessionKey;
    username     = widget.username;
    password     = widget.password;
    role         = widget.role;
    expiredDate = widget.expiredDate.isEmpty ? 'PERMANEN' : widget.expiredDate;
    uid          = widget.uid; 
    listBug      = widget.listBug;
    listBugGb    = widget.listBugGb;
    listDoos     = widget.listDoos;
    _pasarBgTimer?.cancel();
    _pasarBgTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _bottomNavIndex != 0) return;
      if (_mainUserScrolling) return; // jangan setState saat scroll
      setState(() => _pasarBgIndex = (_pasarBgIndex + 1) % 4);
    });
    _titleText = 'Dazxneltraz V3'; 
    AppTheme.instance.load().then((_) { if (mounted) setState(() {}); });
    WallpaperManager.instance.load().then((_) { if (mounted) setState(() {}); });
    WallpaperManager.instance.addListener(() {
      if (mounted && _bottomNavIndex == 0) setState(() {});
    });

    newsList     = widget.news;

    _calculateRemainingDays();
    _calculateAccountStats();
    _initClock();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _controller.forward();

    
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1100),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnim = CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut);

    _musicSpinController = AnimationController(
      vsync: this,
 duration: const Duration(seconds: 4),
    );
    _blackholeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
    _initMusicIndicator();

    _startPoweredByTypewriter();

    // Hero dulu, operator delay — pola azurmek (1 decode dulu) biar tidak crash/lag
    _initProfileVideo().then((_) {
      if (!mounted) return;
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) _initOperatorVideo();
      });
    });
    _setDefaultSholatSchedule();
    _fetchGovernmentNews();
    _fetchAnimeData();
    _fetchHadith();
    _startAnimeAutoScroll();
    _fetchTotalUsers();
    _fetchSenderConnections();

    _selectedPage = _buildDashboardContent();

    _initAndroidIdAndConnect();
    _loadProfileImage();
    _initBattery();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshAllData();
        _showPendingCreatedAccountIfAny();
        _initLocationWeatherAndSholat();
        _loadPrivateUnreadBadge();
        // Pre-cache WA menu (GlassyCarousel) biar switch navbar langsung halus, no blank
        _ensureCarouselCached();
      }
    });

    
    Timer.periodic(const Duration(seconds: 60), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _fetchTotalUsers();
    });
  }

  
  
  
  bool get _isPermanentAccount {
    final e = expiredDate.trim().toUpperCase().replaceAll(' ', '');
    if (e.isEmpty) return false;
    if (e == 'PERMANEN' || e == 'PERMANENT' || e == 'PERM') return true;
    if (e.contains('9999') || e.startsWith('2099')) return true;
    final asInt = int.tryParse(e);
    if (asInt != null && asInt >= 999) return true;
    try {
      final d = DateTime.parse(expiredDate);
      if (d.year >= 2090) return true;
      if (d.difference(DateTime.now()).inDays >= 999) return true;
      if (d.difference(DateTime.now()).inDays > 900) return true;
    } catch (_) {}
    return false;
  }

  String get _expiredDisplay {
    if (_isPermanentAccount) return 'PERMANEN';
    return expiredDate.isNotEmpty ? expiredDate : '-';
  }

  void _calculateRemainingDays() {
    if (_isPermanentAccount) {
      _remainingDays = 9999; 
      return;
    }
    try {
      final exp = DateTime.parse(expiredDate);
      final now = DateTime.now();
      _remainingDays = exp.difference(now).inDays;
      if (_remainingDays < 0) _remainingDays = 0;
    } catch (_) {
      _remainingDays = 0;
    }
  }

  
  
  
  Future<void> _fetchTotalUsers() async {
    try {
      final res = await http.get(
        Uri.parse('${Api.api}/listUsers?key=$sessionKey'),
      ).timeout(const Duration(seconds: 5));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['authorized'] == true) {
        final users = data['users'] as List?;
        setState(() {
          totalUsers = users?.length ?? 0;
          onlineUsers = users?.where((u) => u['status'] == 'online').length ?? 0;
        });
        print('✅ Total Users: $totalUsers, Online: $onlineUsers');
      }
    } catch (e) {
      print('❌ Error fetching total users: $e');
    }
  }

  
  
  
  void _initClock() {
    SharedPreferences.getInstance().then((p) {
      final saved = p.getInt('tz_offset_hours');
      if (saved != null && (saved == 7 || saved == 8 || saved == 9)) {
        if (mounted) setState(() => _tzOffsetHours = saved);
      }
      _tickClock();
    });
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _tickClock();
    });
  }

  String _monthShort(int m) {
    const names = ['JAN','FEB','MAR','APR','MEI','JUN','JUL','AGU','SEP','OKT','NOV','DES'];
    if (m < 1 || m > 12) return '';
    return names[m - 1];
  }

  Future<void> _showFullCalendar() async {
    DateTime selected = DateTime(_nowInZone.year, _nowInZone.month, _nowInZone.day);
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            final isLight = AppTheme.instance.isLight;
            final bg = isLight ? const Color(0xFFF5F5F5) : const Color(0xFF0E1218);
            final card = isLight ? Colors.white : const Color(0xFF161B22);
            final accent = AppTheme.instance.accent;
            final text = isLight ? const Color(0xFF111111) : Colors.white;
            final muted = isLight ? const Color(0xFF666666) : Colors.white60;
            return Container(
              height: MediaQuery.of(ctx).size.height * 0.72,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: muted.withOpacity(0.4), borderRadius: BorderRadius.circular(4))),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_month_rounded, color: accent, size: 22),
                        const SizedBox(width: 10),
                        Expanded(child: Text('Kalender', style: TextStyle(color: text, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Rajdhani'))),
                        IconButton(icon: Icon(Icons.close, color: muted), onPressed: () => Navigator.pop(ctx)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(child: Text('${selected.day} ${_monthShort(selected.month)} ${selected.year}', style: TextStyle(color: text, fontSize: 15, fontWeight: FontWeight.w700))),
                        TextButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: selected,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                              helpText: 'Cari tanggal',
                              cancelText: 'Batal',
                              confirmText: 'Pilih',
                            );
                            if (picked != null) setModal(() => selected = picked);
                          },
                          icon: Icon(Icons.search_rounded, color: accent, size: 18),
                          label: Text('Cari', style: TextStyle(color: accent, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16), border: Border.all(color: accent.withOpacity(0.2))),
                      child: Theme(
                        data: Theme.of(ctx).copyWith(
                          colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: isLight ? Brightness.light : Brightness.dark),
                        ),
                        child: CalendarDatePicker(
                          initialDate: selected,
                          currentDate: _nowInZone,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                          onDateChanged: (d) => setModal(() => selected = d),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        onPressed: () => Navigator.pop(ctx, selected),
                        child: Text('Pilih ${selected.day}/${selected.month}/${selected.year}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _tickClock() {
    if (_bottomNavIndex != 0) return;
    // ValueNotifier: update teks jam tanpa setState seluruh page
    final t = _formatClock(_nowInZone);
    if (t != _clockTime.value) {
      _clockTime.value = t;
    }
  }

  String _formatClock(DateTime dt) {
    return "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}";
  }

  Future<void> _setTimezone(int offsetHours) async {
    setState(() => _tzOffsetHours = offsetHours);
    _tickClock();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt('tz_offset_hours', offsetHours);
    } catch (_) {}
  }

  void _showTimezonePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final options = [
          {'offset': 7, 'title': 'Waktu Indonesia Barat (UTC+7)', 'sub': 'Jakarta, Sumatra, Jawa', 'code': 'WIB'},
          {'offset': 8, 'title': 'Waktu Indonesia Tengah (UTC+8)', 'sub': 'Bali, Sulawesi, Kalimantan', 'code': 'WITA'},
          {'offset': 9, 'title': 'Waktu Indonesia Timur (UTC+9)', 'sub': 'Maluku, Papua', 'code': 'WIT'},
        ];
        return Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          decoration: BoxDecoration(
            color: const Color(0xFF121A2A),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.access_time_rounded, color: Color(0xFF7DD3FC), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'PILIH ZONA WAKTU',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: 1.2),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'jam otomatis berubah secara real time',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 12),
              ),
              const SizedBox(height: 18),
              ...options.map((o) {
                final off = o['offset'] as int;
                final active = _tzOffsetHours == off;
                return GestureDetector(
                  onTap: () {
                    _setTimezone(off);
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A2438),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: active ? Colors.white.withOpacity(0.35) : Colors.transparent,
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          active ? Icons.radio_button_checked : Icons.radio_button_off,
                          color: active ? Colors.white : Colors.white38,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                o['title'] as String,
                                style: TextStyle(
                                  color: active ? Colors.white : Colors.white70,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                o['sub'] as String,
                                style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        if (active)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text('AKTIF', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w800)),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  
  Widget _buildAnalogClock({double size = 120}) {
    final now = _nowInZone;
    return GestureDetector(
      onTap: _showTimezonePicker,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _AnalogClockPainter(
            hour: now.hour,
            minute: now.minute,
            second: now.second,
            accent: const Color(0xFF38BDF8),
          ),
        ),
      ),
    );
  }

  
  
  
  void _calculateAccountStats() {
    try {
      if (_isPermanentAccount) {
        _isAccountExpired = false;
        _accountStatus = "PERMANENT";
        _accountDaysLeft = 9999;
        _accountProgress = 1.0;
        return;
      }
      final now = DateTime.now();
      final expired = DateTime.parse(expiredDate);
      final difference = expired.difference(now);
      if (difference.inDays <= 0) {
        _isAccountExpired = true;
        _accountStatus = "EXPIRED";
        _accountDaysLeft = 0;
        _accountProgress = 0.0;
      } else {
        _isAccountExpired = false;
        _accountDaysLeft = difference.inDays;
        if (_accountDaysLeft >= 999) {
          _accountStatus = "PERMANENT";
          _accountDaysLeft = 9999;
          _accountProgress = 1.0;
          return;
        }
        final totalDays = 365;
        _accountProgress = (_accountDaysLeft / totalDays).clamp(0.0, 1.0);
        if (_accountDaysLeft <= 3) {
          _accountStatus = "CRITICAL";
        } else if (_accountDaysLeft <= 7) {
          _accountStatus = "WARNING";
        } else {
          _accountStatus = "AKTIF";
        }
      }
    } catch (e) {
      if (_isPermanentAccount) {
        _isAccountExpired = false;
        _accountStatus = "PERMANENT";
        _accountDaysLeft = 9999;
        _accountProgress = 1.0;
      } else {
        final n = int.tryParse(expiredDate.trim());
        if (n != null && n >= 999) {
          _isAccountExpired = false;
          _accountStatus = "PERMANENT";
          _accountDaysLeft = 9999;
          _accountProgress = 1.0;
        } else if (n != null && n > 0) {
          _isAccountExpired = false;
          _accountStatus = "AKTIF";
          _accountDaysLeft = n;
          _accountProgress = (n / 365).clamp(0.0, 1.0);
        } else {
          _accountStatus = "AKTIF";
          _accountDaysLeft = 0;
          _accountProgress = 0.0;
        }
      }
    }
  }

  
  
  
  Future<void> _initLocationWeatherAndSholat() async {
    if (!mounted) return;
    try {
      final pos = await _resolveUserPosition();
      if (pos != null) {
        _userLat = pos.latitude;
        _userLon = pos.longitude;
        final name = await _reverseGeocode(pos.latitude, pos.longitude);
        if (mounted) {
          setState(() {
            if (name != null && name.isNotEmpty) {
              _selectedCityName = name;
              _selectedWeatherCity = name;
            }
          });
        }
        await Future.wait([
          _fetchWeatherByCoords(pos.latitude, pos.longitude, _selectedWeatherCity),
          _fetchSholatByCoords(pos.latitude, pos.longitude),
        ]);
        return;
      }
    } catch (e) {
      print('Location init error: $e');
    }
    if (mounted) {
      await _fetchWeather(_selectedWeatherCity);
      await _fetchSholatSchedule(_selectedCityId);
    }
  }

  Future<Position?> _resolveUserPosition() async {
    try {
      final serviceOn = await Geolocator.isLocationServiceEnabled();
      if (!serviceOn) {
        if (mounted && !_locPermissionAsked) {
          _locPermissionAsked = true;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Aktifkan GPS/Lokasi untuk cuaca & jadwal sholat akurat'),
              duration: Duration(seconds: 3),
            ),
          );
        }
        return null;
      }

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted && !_locPermissionAsked) {
          _locPermissionAsked = true;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Izin lokasi ditolak — cuaca & sholat pakai default'),
              duration: Duration(seconds: 3),
            ),
          );
        }
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } catch (e) {
      print('getCurrentPosition: $e');
      return null;
    }
  }

  Future<String?> _reverseGeocode(double lat, double lon) async {
    try {
      final res = await http.get(
        Uri.parse(
          'https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=$lat&longitude=$lon&localityLanguage=id',
        ),
      ).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final city = body['city'] ?? body['locality'] ?? body['principalSubdivision'];
        if (city != null && city.toString().isNotEmpty) return city.toString();
      }
    } catch (_) {}
    return null;
  }

  Future<void> _fetchWeatherByCoords(double lat, double lon, String label) async {
    if (mounted) {
      setState(() {
        _isWeatherLoading = true;
        _selectedWeatherCity = label;
      });
    }
    try {
      final url =
          'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon'
          '&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,wind_direction_10m,visibility,uv_index'
          '&hourly=temperature_2m,weather_code,precipitation_probability'
          '&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_probability_max'
          '&timezone=auto&forecast_days=7';
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final cur = data['current'] ?? {};
        final code = cur['weather_code'] is int
            ? cur['weather_code'] as int
            : int.tryParse('${cur['weather_code']}') ?? 0;
        final desc = _weatherCodeToId(code);
        final temp = (cur['temperature_2m'] as num?)?.toDouble() ?? 0;
        final feels = (cur['apparent_temperature'] as num?)?.toDouble() ?? temp;
        final hum = (cur['relative_humidity_2m'] as num?)?.toInt() ?? 0;
        final wind = (cur['wind_speed_10m'] as num?)?.toDouble() ?? 0;
        final windDir = (cur['wind_direction_10m'] as num?)?.toDouble() ?? 0;
        final vis = ((cur['visibility'] as num?)?.toDouble() ?? 10000) / 1000;
        final uv = (cur['uv_index'] as num?)?.toDouble() ?? 0;

        final hourlyTemps = (data['hourly']?['temperature_2m'] as List?) ?? [];
        final hourlyCodes = (data['hourly']?['weather_code'] as List?) ?? [];
        final hourlyTimes = (data['hourly']?['time'] as List?) ?? [];
        final hourly = <Map<String, dynamic>>[];
        final nowH = DateTime.now().hour;
        for (int i = 0; i < hourlyTemps.length && hourly.length < 24; i++) {
          final tStr = hourlyTimes.length > i ? hourlyTimes[i].toString() : '';
          final hh = tStr.contains('T') ? int.tryParse(tStr.split('T').last.split(':').first) ?? i : i;
          if (hourly.isEmpty && hh < nowH) continue; 
          final c = hourlyCodes.length > i
              ? (hourlyCodes[i] is int ? hourlyCodes[i] as int : int.tryParse('${hourlyCodes[i]}') ?? 0)
              : 0;
          hourly.add({
            'hour': hh,
            'label': '${hh.toString().padLeft(2, '0')}:00',
            'temp': (hourlyTemps[i] as num?)?.toDouble() ?? 0,
            'code': c,
            'desc': _weatherCodeToId(c),
          });
        }

        final dailyMax = (data['daily']?['temperature_2m_max'] as List?) ?? [];
        final dailyMin = (data['daily']?['temperature_2m_min'] as List?) ?? [];
        final dailyCodes = (data['daily']?['weather_code'] as List?) ?? [];
        final dailyTimes = (data['daily']?['time'] as List?) ?? [];
        final dailySunrise = (data['daily']?['sunrise'] as List?) ?? [];
        final dailySunset = (data['daily']?['sunset'] as List?) ?? [];
        final dailyUv = (data['daily']?['uv_index_max'] as List?) ?? [];
        final daily = <Map<String, dynamic>>[];
        for (int i = 0; i < dailyMax.length && i < 7; i++) {
          final c = dailyCodes.length > i
              ? (dailyCodes[i] is int ? dailyCodes[i] as int : int.tryParse('${dailyCodes[i]}') ?? 0)
              : 0;
          daily.add({
            'date': dailyTimes.length > i ? dailyTimes[i].toString() : '',
            'max': (dailyMax[i] as num?)?.toDouble() ?? 0,
            'min': (dailyMin.length > i ? (dailyMin[i] as num?)?.toDouble() : 0) ?? 0,
            'code': c,
            'desc': _weatherCodeToId(c),
            'sunrise': dailySunrise.length > i ? dailySunrise[i].toString() : '',
            'sunset': dailySunset.length > i ? dailySunset[i].toString() : '',
            'uv': dailyUv.length > i ? (dailyUv[i] as num?)?.toDouble() ?? 0 : 0,
          });
        }

        String sunrise = '';
        String sunset = '';
        if (dailySunrise.isNotEmpty) {
          final sr = dailySunrise[0].toString();
          sunrise = sr.contains('T') ? sr.split('T').last.substring(0, 5) : sr;
        }
        if (dailySunset.isNotEmpty) {
          final ss = dailySunset[0].toString();
          sunset = ss.contains('T') ? ss.split('T').last.substring(0, 5) : ss;
        }

        if (mounted) {
          setState(() {
            _weatherData = {
              'temp': temp,
              'feels': feels,
              'description': desc,
              'icon': _wmoToOwmIcon(
                code,
                isNight: DateTime.now().hour < 6 || DateTime.now().hour >= 18,
              ),
              'city': label,
              'humidity': hum,
              'wind': wind,
              'windDir': windDir,
              'visibility': vis,
              'code': code,
              'uv': uv,
              'sunrise': sunrise,
              'sunset': sunset,
              'hourly': hourly,
              'daily': daily,
            };
            _isWeatherLoading = false;
          });
        }
        return;
      }
    } catch (e) {
      print('weather coords: $e');
    }
    if (mounted) {
      setState(() => _isWeatherLoading = false);
      await _fetchWeather(label);
    }
  }

  Future<void> _fetchSholatByCoords(double lat, double lon) async {
    if (!mounted) return;
    try {
      final url =
          'https://api.aladhan.com/v1/timings?latitude=$lat&longitude=$lon&method=20';
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final timings = body['data']?['timings'];
        if (timings is Map) {
          String pick(String k) {
            final v = timings[k]?.toString() ?? '';
            return v.split(' ').first.trim();
          }
          if (mounted) {
            setState(() {
              _jadwalSholat = {
                'lokasi': _selectedCityName,
                'daerah': 'GPS',
                'jadwal': {
                  'imsak': pick('Imsak'),
                  'subuh': pick('Fajr'),
                  'terbit': pick('Sunrise'),
                  'dzuhur': pick('Dhuhr'),
                  'ashar': pick('Asr'),
                  'maghrib': pick('Maghrib'),
                  'isya': pick('Isha'),
                },
              };
            });
            _startSholatCountdown();
          }
          return;
        }
      }
    } catch (e) {
      print('sholat coords: $e');
    }
    await _fetchSholatSchedule(_selectedCityId);
  }

  
  
  
  Future<void> _fetchWeather(String city) async {
    final chosen = city.trim().isEmpty ? 'Jakarta' : city.trim();
    if (mounted) {
      setState(() {
        _isWeatherLoading = true;
        _selectedWeatherCity = chosen;
        _weatherData = {
          ...?_weatherData,
          'city': chosen,
          'description': 'Memuat $chosen...',
        };
      });
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('weather_city', chosen);
    } catch (_) {}

    try {
      double? lat;
      double? lon;
      if (_indonesianCities.containsKey(chosen)) {
        lat = _indonesianCities[chosen]!['lat'];
        lon = _indonesianCities[chosen]!['lon'];
      } else {
        final geo = await http.get(
          Uri.parse(
            'https://geocoding-api.open-meteo.com/v1/search?name=${Uri.encodeComponent(chosen)}&count=1&language=id&format=json',
          ),
        ).timeout(const Duration(seconds: 8));
        if (geo.statusCode == 200) {
          final body = jsonDecode(geo.body);
          final results = body['results'];
          if (results is List && results.isNotEmpty) {
            lat = (results[0]['latitude'] as num?)?.toDouble();
            lon = (results[0]['longitude'] as num?)?.toDouble();
            final name = results[0]['name']?.toString();
            if (name != null && name.isNotEmpty && mounted) {
              setState(() {
                _selectedWeatherCity = name;
              });
            }
          }
        }
      }
      lat ??= _indonesianCities['Jakarta']!['lat'];
      lon ??= _indonesianCities['Jakarta']!['lon'];
      await _fetchWeatherByCoords(lat!, lon!, _selectedWeatherCity.isEmpty ? chosen : _selectedWeatherCity);
    } catch (e) {
      print('Weather error: $e');
      _setFallbackWeather(chosen);
    }
  }

  String _weatherCodeToId(int code) {
    if (code == 0) return 'Cerah';
    if (code == 1) return 'Cerah Berawan';
    if (code == 2) return 'Berawan Sebagian';
    if (code == 3) return 'Berawan';
    if (code == 45 || code == 48) return 'Berkabut';
    if (code >= 51 && code <= 57) return 'Gerimis';
    if (code >= 61 && code <= 67) return 'Hujan';
    if (code >= 71 && code <= 77) return 'Salju';
    if (code >= 80 && code <= 82) return 'Hujan Lebat';
    if (code >= 95) return 'Badai';
    return 'Cerah Berawan';
  }

  void _setFallbackWeather(String city) {
    if (mounted) {
      setState(() {
        _selectedWeatherCity = city;
        _weatherData = {
          'temp': 28.0,
          'description': '$city · Cerah Berawan',
          'icon': '01d',
          'city': city,
          'humidity': 75,
          'wind': 3.5,
        };
        _isWeatherLoading = false;
      });
    }
  }

  
  
  
  Future<void> _fetchAnimeData() async {
    List<Map<String, dynamic>> parsed = [];

    // 1) AniList dulu (cepat)
    try {
      const q = 'query { Page(page: 1, perPage: 25) { media(type: ANIME, sort: TRENDING_DESC, isAdult: false) { title { romaji english } episodes averageScore siteUrl coverImage { large medium } } } }';
      final response = await http.post(
        Uri.parse('https://graphql.anilist.co'),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({'query': q}),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final media = jsonData['data']?['Page']?['media'];
        if (media is List) {
          for (final raw in media) {
            try {
              final m = Map<String, dynamic>.from(raw as Map);
              final titleMap = m['title'] is Map ? Map<String, dynamic>.from(m['title']) : <String, dynamic>{};
              final title = (titleMap['english'] ?? titleMap['romaji'] ?? 'Anime').toString();
              final cover = m['coverImage'] is Map ? Map<String, dynamic>.from(m['coverImage']) : <String, dynamic>{};
              final poster = (cover['large'] ?? cover['medium'] ?? '').toString();
              if (poster.isEmpty) continue;
              final scoreRaw = m['averageScore'];
              final score = scoreRaw is num ? (scoreRaw / 10.0) : 0.0;
              parsed.add({
                'title': title,
                'episodes': m['episodes'] ?? '?',
                'score': score,
                'url': m['siteUrl']?.toString() ?? 'https://anilist.co',
                'images': {
                  'jpg': {'image_url': poster, 'large_image_url': poster},
                },
              });
            } catch (_) {}
          }
        }
      }
    } catch (e) {
      print('AniList error: $e');
    }

    // 2) Fallback Jikan bila kosong
    if (parsed.isEmpty) {
      Future<void> fromJikan(String url) async {
        try {
          final res = await http.get(
            Uri.parse(url),
            headers: {
              'Accept': 'application/json',
              'User-Agent': 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36',
            },
          ).timeout(const Duration(seconds: 10));
          if (res.statusCode != 200) return;
          final data = json.decode(res.body);
          final listRaw = data['data'];
          if (listRaw is! List) return;
          for (final raw in listRaw) {
            try {
              final m = Map<String, dynamic>.from(raw as Map);
              final title = (m['title_english'] ?? m['title'] ?? 'Anime').toString();
              final images = m['images'] is Map ? Map<String, dynamic>.from(m['images']) : {};
              final jpg = images['jpg'] is Map ? Map<String, dynamic>.from(images['jpg']) : {};
              final webp = images['webp'] is Map ? Map<String, dynamic>.from(images['webp']) : {};
              final poster = (jpg['large_image_url'] ?? jpg['image_url'] ?? webp['large_image_url'] ?? webp['image_url'] ?? '').toString();
              if (poster.isEmpty) continue;
              final score = m['score'] is num ? (m['score'] as num).toDouble() : 0.0;
              parsed.add({
                'title': title,
                'episodes': m['episodes'] ?? '?',
                'score': score,
                'url': m['url']?.toString() ?? 'https://myanimelist.net',
                'images': {
                  'jpg': {'image_url': poster, 'large_image_url': poster},
                },
              });
            } catch (_) {}
          }
        } catch (e) {
          print('Jikan error: $e');
        }
      }

      await fromJikan('https://api.jikan.moe/v4/seasons/now?limit=25');
      if (parsed.isEmpty) {
        await fromJikan('https://api.jikan.moe/v4/top/anime?limit=25');
      }
    }

    if (!mounted) return;
    setState(() {
      _animeList = parsed;
      _isLoadingAnime = false;
    });
    // Pastikan auto-scroll nyala setelah data & ListView attach
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startAnimeAutoScroll();
    });
  }

  bool _animeUserScrolling = false;
  bool _mainUserScrolling = false;

  /// Latest Anime: DIAM seperti Berita Terkini — hanya gerak saat user geser manual
  void _startAnimeAutoScroll() {
    _animeScrollTimer?.cancel();
    _animeScrollTimer = null;
    // auto-scroll dimatikan total
  }

  
  
  
  void _setDefaultSholatSchedule() {
    if (mounted) {
      setState(() {
        _jadwalSholat = {
          'lokasi': _selectedCityName,
          'daerah': 'DKI Jakarta',
          'jadwal': {
            'imsak': '04:22', 'subuh': '04:32', 'terbit': '05:46',
            'dzuhur': '12:08', 'ashar': '15:30', 'maghrib': '18:20', 'isya': '19:33',
          }
        };
      });
    }
  }

  Future<void> _fetchSholatSchedule(String cityId) async {
    if (!mounted) return;
    try {
      final data = await _sholatService.getJadwalSholat(cityId);
      if (mounted && data.isNotEmpty && data['status'] == true) {
        setState(() {
          final raw = data['data'];
          if (raw is Map) {
            _jadwalSholat = Map<String, dynamic>.from(raw);
            
            _jadwalSholat!['lokasi'] = _selectedCityName;
          } else {
            _jadwalSholat = raw;
          }
        });
        _startSholatCountdown();
      }
    } catch (e) {
      print('Error fetching sholat: $e');
      _setDefaultSholatSchedule();
    }
  }

  
  
  
  Future<void> _fetchGovernmentNews() async {
    if (!mounted) return;
    setState(() => _isLoadingGovernmentNews = true);
    try {
      final collected = <Map<String, String>>[];
      final rssFeeds = [
        'https://www.cnnindonesia.com/rss/terkini.xml',
        'https://www.cnnindonesia.com/rss/nasional.xml',
        'https://www.tempo.co/rss/terkini',
        'https://www.republika.co.id/rss',
        'https://www.antaranews.com/rss/terkini.xml',
        'https://rss.detik.com/index.php/detikcom',
        'https://www.kompas.com/rss',
      ];

      for (final feed in rssFeeds) {
        try {
          final response = await http.get(Uri.parse(feed)).timeout(const Duration(seconds: 8));
          if (response.statusCode != 200) continue;
          final body = utf8.decode(response.bodyBytes);
          final items = RegExp(r'<item[\s\S]*?</item>', caseSensitive: false).allMatches(body);
          for (final match in items.take(20)) {
            final block = match.group(0) ?? '';
            String pick(String tag) {
              final value = RegExp('<$tag(?:\\s[^>]*)?>([\\s\\S]*?)</$tag>', caseSensitive: false).firstMatch(block)?.group(1) ?? '';
              return _cleanRssText(value);
            }
            final enclosure = RegExp("<enclosure[^>]+url=[\"']([^\"']+)[\"']", caseSensitive: false).firstMatch(block);
            final media = RegExp("<media:content[^>]+url=[\"']([^\"']+)[\"']", caseSensitive: false).firstMatch(block);
            final image = enclosure?.group(1) ?? media?.group(1) ?? '';
            final title = pick('title');
            final link = pick('link');
            final desc = pick('description');
            if (title.isEmpty || link.isEmpty) continue;
            collected.add({
              'title': title,
              'desc': desc,
              'link': link,
              'image': image.isNotEmpty ? image : 'https://picsum.photos/seed/${collected.length}/300/200',
              'source': Uri.tryParse(feed)?.host.replaceFirst('www.', '') ?? 'Berita',
            });
          }
          if (collected.length >= 80) break;
        } catch (e) { print('RSS error: $e'); }
      }

      if (mounted) {
        setState(() {
          if (collected.isNotEmpty) {
            _governmentNews = collected.take(80).toList();
          }
          _isLoadingGovernmentNews = false;
        });
      }
    } catch (e) {
      print('Background news error: $e');
      if (mounted) setState(() => _isLoadingGovernmentNews = false);
    }
  }

  String _cleanRssText(String value) {
    return value
        .replaceAll(RegExp(r'<!\[CDATA\[|\]\]>'), '')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#039;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .trim();
  }

  String _getSholatTime(String key) {
    if (_jadwalSholat == null || _jadwalSholat!['jadwal'] == null || _jadwalSholat!['jadwal'][key] == null) {
      return '--:--';
    }
    return _jadwalSholat!['jadwal'][key]?.toString() ?? '--:--';
  }

  String _getNextSholatTime() {
    if (_jadwalSholat == null || _jadwalSholat!['jadwal'] == null) return "Mengambil jadwal...";
    final next = _getNextSholatInfo();
    return "Menuju ${next['name']}";
  }

  Map<String, String> _getNextSholatInfo() {
    final jadwal = _jadwalSholat?['jadwal'] ?? {};
    final now = DateTime.now();
    final currentTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final sholatTimes = [
      {'name': 'Imsak', 'time': jadwal['imsak']?.toString() ?? '04:22'},
      {'name': 'Subuh', 'time': jadwal['subuh']?.toString() ?? '04:32'},
      {'name': 'Dzuhur', 'time': jadwal['dzuhur']?.toString() ?? '12:08'},
      {'name': 'Ashar', 'time': jadwal['ashar']?.toString() ?? '15:30'},
      {'name': 'Maghrib', 'time': jadwal['maghrib']?.toString() ?? '18:20'},
      {'name': 'Isya', 'time': jadwal['isya']?.toString() ?? '19:33'},
    ];
    for (var sholat in sholatTimes) {
      if (_isTimeLater(sholat['time']!, currentTime)) {
        return {'name': sholat['name']!, 'time': sholat['time']!};
      }
    }
    
    return {'name': 'Imsak', 'time': jadwal['imsak']?.toString() ?? '04:22'};
  }

  void _startSholatCountdown() {
    _sholatTimer?.cancel();
    void tick() {
      if (!mounted || _bottomNavIndex != 0) return;
      final next = _getNextSholatInfo();
      final parts = next['time']!.split(':');
      if (parts.length < 2) return;
      final now = DateTime.now();
      var target = DateTime(now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
      if (!target.isAfter(now)) {
        target = target.add(const Duration(days: 1));
      }
      final d = target.difference(now);
      final h = d.inHours.toString().padLeft(2, '0');
      final m = (d.inMinutes % 60).toString().padLeft(2, '0');
      final s = (d.inSeconds % 60).toString().padLeft(2, '0');
      final t = '$h:$m:$s';
      // ValueNotifier: update countdown tanpa rebuild full dashboard
      if (t != _sholatCountdown.value) {
        _sholatCountdown.value = t;
      }
    }
    tick();
    _sholatTimer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  bool _isTimeLater(String time1, String time2) {
    try {
      final t1 = time1.split(':');
      final t2 = time2.split(':');
      final hour1 = int.tryParse(t1[0]) ?? 0;
      final minute1 = int.tryParse(t1[1]) ?? 0;
      final hour2 = int.tryParse(t2[0]) ?? 0;
      final minute2 = int.tryParse(t2[1]) ?? 0;
      return hour1 > hour2 || (hour1 == hour2 && minute1 > minute2);
    } catch (e) { return false; }
  }

  String _getCurrentSholatName() {
    if (_jadwalSholat == null || _jadwalSholat!['jadwal'] == null) return '';
    final jadwal = _jadwalSholat!['jadwal'];
    final now = DateTime.now();
    final currentTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final sholatTimes = [
      {'name': 'Subuh', 'time': jadwal['subuh']?.toString() ?? '04:32'},
      {'name': 'Dzuhur', 'time': jadwal['dzuhur']?.toString() ?? '12:08'},
      {'name': 'Ashar', 'time': jadwal['ashar']?.toString() ?? '15:30'},
      {'name': 'Maghrib', 'time': jadwal['maghrib']?.toString() ?? '18:20'},
      {'name': 'Isya', 'time': jadwal['isya']?.toString() ?? '19:33'},
    ];
    String lastSholat = 'Subuh';
    for (var sholat in sholatTimes) {
      if (!_isTimeLater(sholat['time']!, currentTime)) {
        lastSholat = sholat['name']!;
      } else {
        break;
      }
    }
    return lastSholat;
  }

  
  
  
  void _showCitySelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.instance.bg,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.8,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.location_on, color: _accentColor),
                                SizedBox(width: 12),
                                Text('Pilih Lokasi Sholat', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            IconButton(
                              icon: Icon(Icons.close, color: Colors.white),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                        SizedBox(height: 16),
                        TextField(
                          decoration: InputDecoration(
                            hintText: 'Cari kota/kabupaten...',
                            hintStyle: TextStyle(color: Colors.white70),
                            filled: true,
                            fillColor: AppTheme.instance.card.withOpacity(0.1),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            prefixIcon: Icon(Icons.search, color: Colors.white70),
                          ),
                          style: TextStyle(color: Colors.white),
                          onChanged: (value) async {
                            if (value.length > 2) {
                              final results = await _sholatService.searchKota(value);
                              setState(() { _cityList = results; });
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  Container(height: 1, color: Colors.white.withOpacity(0.1)),
                  Expanded(
                    child: _cityList.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.search, color: Colors.white30, size: 50),
                                SizedBox(height: 16),
                                Text('Cari kota atau kabupaten', style: TextStyle(color: Colors.white70)),
                                Text('Minimal 3 karakter', style: TextStyle(color: Colors.white54, fontSize: 12)),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: _cityList.length,
                            itemBuilder: (context, index) {
                              final city = _cityList[index];
                              return Container(
                                margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ListTile(
                                  leading: Icon(Icons.location_city, color: _accentColor.withOpacity(0.7)),
                                  title: Text(city['lokasi']?.toString() ?? 'Unknown', style: TextStyle(color: Colors.white)),
                                  subtitle: city['daerah'] != null
                                      ? Text(city['daerah'].toString(), style: TextStyle(color: Colors.white70, fontSize: 12))
                                      : null,
                                  trailing: _selectedCityId == city['id'].toString()
                                      ? Icon(Icons.check, color: _accentColor)
                                      : null,
                                  onTap: () async {
                                    if (mounted) {
                                      setState(() {
                                        _selectedCityId = city['id'].toString();
                                        _selectedCityName = city['lokasi']?.toString() ?? 'Jakarta';
                                        _isLoadingSholat = true;
                                      });
                                    }
                                    await _fetchSholatSchedule(city['id'].toString());
                                    if (mounted) {
                                      setState(() { _isLoadingSholat = false; });
                                      Navigator.pop(context);
                                    }
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  
  
  
  void _showWeatherCitySelector() {
    _searchCityController.clear();
    _filteredCities = _indonesianCities.keys.toList()..sort();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.instance.bg,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              decoration: BoxDecoration(
                color: _bgDark,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                border: Border.all(color: _accentColor.withOpacity(0.2), width: 1),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Pilih Kota Cuaca',
                          style: TextStyle(
                            color: _textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'Rajdhani',
                            letterSpacing: 1.5,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close, color: _textPrimary),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      controller: _searchCityController,
                      style: TextStyle(color: _textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Cari kota...',
                        hintStyle: TextStyle(color: _textSecondary.withOpacity(0.6)),
                        prefixIcon: Icon(Icons.search, color: _accentColor),
                        filled: true,
                        fillColor: _cardColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onChanged: (value) {
                        setState(() {
                          final q = value.trim().toLowerCase();
                          if (q.length < 2) {
                            _filteredCities = _indonesianCities.keys.toList()..sort();
                          } else {
                            _filteredCities = _indonesianCities.keys
                                .where((city) => city.toLowerCase().contains(q))
                                .toList();
                          }
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: _filteredCities.isEmpty && _searchCityController.text.trim().length >= 2
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Ketik minimal 2 huruf untuk mencari kota / negara',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: _textSecondary, fontSize: 13),
                              ),
                            ),
                          )
                        : ListView.builder(
                      itemCount: _filteredCities.length,
                      itemBuilder: (context, index) {
                        final city = _filteredCities[index];
                        final isSelected = _selectedWeatherCity == city;
                        return Container(
                          margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          decoration: BoxDecoration(
                            color: isSelected ? _accentColor.withOpacity(0.15) : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: isSelected
                                ? Border.all(color: _accentColor.withOpacity(0.3), width: 1)
                                : null,
                          ),
                          child: ListTile(
                            leading: Icon(
                              Icons.location_city,
                              color: isSelected ? _accentColor : _textSecondary,
                            ),
                            title: Text(
                              city,
                              style: TextStyle(
                                color: isSelected ? _accentColor : _textPrimary,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                              ),
                            ),
                            trailing: isSelected
                                ? Icon(Icons.check_circle, color: _accentColor)
                                : null,
                            onTap: () async {
                              Navigator.pop(context);
                              await _fetchWeather(city);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Cuaca ${_selectedWeatherCity} diperbarui', style: const TextStyle(color: Colors.white)),
                                  backgroundColor: _accentColor,
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                              
                              _showWeatherDetail();
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _windDirLabel(num deg) {
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final i = ((deg % 360) / 45).round() % 8;
    return dirs[i];
  }

  
  String _wmoToOwmIcon(int code, {bool isNight = false}) {
    final n = isNight ? 'n' : 'd';
    if (code == 0) return '01$n'; 
    if (code == 1) return '02$n'; 
    if (code == 2) return '03$n'; 
    if (code == 3) return '04$n'; 
    if (code == 45 || code == 48) return '50$n'; 
    if (code >= 51 && code <= 57) return '09$n'; 
    if (code >= 61 && code <= 67) return '10$n'; 
    if (code >= 71 && code <= 77) return '13$n'; 
    if (code >= 80 && code <= 82) return '09$n'; 
    if (code >= 85 && code <= 86) return '13$n';
    if (code >= 95 && code <= 99) return '11$n'; 
    return '02$n';
  }

  bool _isNightNow() {
    final h = _nowInZone.hour;
    return h < 6 || h >= 18;
  }

  
  String _weatherIconUrl(int code, {bool? night, int scale = 2}) {
    final icon = _wmoToOwmIcon(code, isNight: night ?? _isNightNow());
    return 'https://openweathermap.org/img/wn/$icon@${scale}x.png';
  }

  String _weatherIconUrlFromOwm(String owmCode, {int scale = 2}) {
    final c = owmCode.trim().isEmpty ? '01d' : owmCode.trim();
    return 'https://openweathermap.org/img/wn/$c@${scale}x.png';
  }

  IconData _weatherMaterialIcon(int code, {bool night = false}) {
    
    if (code == 0 || code == 1) {
      return night ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded;
    }
    if (code == 2) return Icons.wb_cloudy_rounded;
    if (code == 3) return Icons.cloud_rounded;
    if (code >= 45 && code <= 48) return Icons.blur_on_rounded;
    if (code >= 51 && code <= 67) return Icons.grain_rounded;
    if (code >= 71 && code <= 77) return Icons.ac_unit_rounded;
    if (code >= 80 && code <= 82) return Icons.water_drop_rounded;
    if (code >= 95) return Icons.thunderstorm_rounded;
    return night ? Icons.bedtime_rounded : Icons.wb_cloudy_rounded;
  }

  Color _weatherIconColor(int code, {bool night = false}) {
    if (code == 0 || code == 1) {
      return night ? const Color(0xFF90CAF9) : const Color(0xFFFBBF24);
    }
    if (code <= 3) return const Color(0xFF94A3B8);
    if (code <= 48) return const Color(0xFFB0BEC5);
    if (code <= 67) return const Color(0xFF60A5FA);
    if (code <= 77) return const Color(0xFFBAE6FD);
    if (code <= 82) return const Color(0xFF38BDF8);
    return const Color(0xFFF59E0B);
  }

  Widget _weatherMaterialIconWidget(int code, {double size = 28, bool night = false}) {
    return Icon(
      _weatherMaterialIcon(code, night: night),
      size: size,
      color: _weatherIconColor(code, night: night),
    );
  }

  String _weatherEmojiChar(int code, {bool? night}) {
    final n = night ?? _isNightNow();
    if (code == 0) return n ? '🌙' : '☀️';
    if (code == 1) return n ? '🌤️' : '🌤️';
    if (code == 2) return '⛅';
    if (code == 3) return '☁️';
    if (code >= 45 && code <= 48) return '🌫️';
    if (code >= 51 && code <= 55) return '🌦️';
    if (code >= 56 && code <= 67) return '🌧️';
    if (code >= 71 && code <= 77) return '❄️';
    if (code >= 80 && code <= 82) return '🌧️';
    if (code >= 85 && code <= 86) return '🌨️';
    if (code >= 95) return '⛈️';
    return n ? '🌙' : '☀️';
  }

  bool _isHourNight(String? time) {
    if (time == null || !time.contains(':')) return _isNightNow();
    final hour = int.tryParse(time.split(':').first) ?? _nowInZone.hour;
    return hour < 6 || hour >= 18;
  }

  
  
  
  Widget _weatherBigIcon(int code, {double size = 72, bool? night}) {
    final n = night ?? _isNightNow();
    return _weatherMaterialIconWidget(code, size: size * 0.9, night: n);
  }

  
  Widget _weatherEmoji(int code, {double size = 28, bool? night}) {
    final n = night ?? (DateTime.now().hour < 6 || DateTime.now().hour >= 18);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        size: Size(size, size),
        painter: _WeatherIconPainter(code: code, night: n),
      ),
    );
  }

  void _showWeatherDetail() {
    final w = _weatherData;
    final temp = w?['temp'] is num ? (w!['temp'] as num).toDouble() : null;
    final feels = w?['feels'] is num ? (w!['feels'] as num).toDouble() : temp;
    final hum = w?['humidity'];
    final wind = w?['wind'] is num ? (w!['wind'] as num).toDouble() : null;
    final windDir = w?['windDir'] is num ? (w!['windDir'] as num).toDouble() : 0.0;
    final code = w?['code'] is int ? w!['code'] as int : 0;
    final desc = w?['description']?.toString() ?? '—';
    final city = w?['city']?.toString() ?? _selectedWeatherCity;
    final uv = w?['uv'] is num ? (w!['uv'] as num).toDouble() : 0.0;
    final sunrise = w?['sunrise']?.toString() ?? '--:--';
    final sunset = w?['sunset']?.toString() ?? '--:--';
    final hourly = (w?['hourly'] is List) ? List<Map<String, dynamic>>.from(w!['hourly']) : <Map<String, dynamic>>[];
    final daily = (w?['daily'] is List) ? List<Map<String, dynamic>>.from(w!['daily']) : <Map<String, dynamic>>[];
    final isNight = DateTime.now().hour < 6 || DateTime.now().hour >= 18;
    final isClear = code == 0 || code == 1;

    String windDirLabel(double d) {
      const dirs = ['utara', 'timur laut', 'timur', 'tenggara', 'selatan', 'barat daya', 'barat', 'barat laut'];
      final i = ((d + 22.5) % 360 / 45).floor() % 8;
      return dirs[i];
    }

    String uvLabel(double u) {
      if (u < 3) return 'Rendah';
      if (u < 6) return 'Sedang';
      if (u < 8) return 'Kuat';
      if (u < 11) return 'Sangat kuat';
      return 'Ekstrem';
    }

    List<Color> skyGradient() {
      if (isNight) {
        return const [Color(0xFF0B1228), Color(0xFF1A2744), Color(0xFF243556)];
      }
      if (isClear) {
        return const [Color(0xFF1E3A6E), Color(0xFF3D5A9A), Color(0xFF6B8FCE)];
      }
      if (code >= 61) {
        return const [Color(0xFF1A2233), Color(0xFF2A3548), Color(0xFF3A4558)];
      }
      return const [Color(0xFF1A2740), Color(0xFF2C3E5A), Color(0xFF3D5270)];
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(ctx).size.height * 0.94,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: skyGradient(),
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Stack(
            children: [
              
              if (isClear && !isNight)
                Positioned(
                  top: -40,
                  right: -30,
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFFFE082).withOpacity(0.45),
                          const Color(0xFFFFE082).withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              
              if (code >= 51 && code <= 82)
                Positioned.fill(
                  child: IgnorePointer(
                    child: _RainAnimation(heavy: code >= 80 || (code >= 61 && code <= 67)),
                  ),
                ),
              SafeArea(
                child: Column(
                  children: [
                    
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 18),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                Navigator.pop(ctx);
                                _showWeatherCitySelector();
                              },
                              child: Text(
                                city,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.menu_rounded, color: Colors.white70),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _showWeatherCitySelector();
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                        children: [
                          const SizedBox(height: 18),
                          
                          Center(
                            child: Column(
                              children: [
                                
                                _weatherEmoji(code, size: 72, night: isNight),
                                const SizedBox(height: 8),
                                Text(
                                  temp != null ? '${temp.toStringAsFixed(0)}°' : '--°',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 72,
                                    fontWeight: FontWeight.w200,
                                    height: 1.0,
                                    letterSpacing: -2,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  desc,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.92),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Terasa seperti ${feels?.toStringAsFixed(0) ?? '--'}°  ·  Angin ${windDirLabel(windDir)} ${(wind ?? 0).toStringAsFixed(0)}',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.65),
                                    fontSize: 13,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),

                          
                          _wxGlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.schedule_rounded, size: 16, color: Colors.white.withOpacity(0.7)),
                                    const SizedBox(width: 6),
                                    Text('36 Jam Berikutnya', style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 13, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (daily.isNotEmpty)
                                  Row(
                                    children: [
                                      Expanded(child: _wxDayMini('Hari ini', daily[0]['min'], daily[0]['max'], daily[0]['code'] as int? ?? 0, daily[0]['desc']?.toString() ?? '')),
                                      const SizedBox(width: 10),
                                      if (daily.length > 1)
                                        Expanded(child: _wxDayMini('Besok', daily[1]['min'], daily[1]['max'], daily[1]['code'] as int? ?? 0, daily[1]['desc']?.toString() ?? '')),
                                    ],
                                  ),
                                const SizedBox(height: 16),
                                
                                if (hourly.isNotEmpty)
                                  SizedBox(
                                    height: 120,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: hourly.length.clamp(0, 18),
                                      separatorBuilder: (_, __) => const SizedBox(width: 14),
                                      itemBuilder: (_, i) {
                                        final h = hourly[i];
                                        final hc = h['code'] is int ? h['code'] as int : 0;
                                        final ht = (h['temp'] as num?)?.toDouble() ?? 0;
                                        return Column(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            Text('${ht.toStringAsFixed(0)}°', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                                            const SizedBox(height: 6),
                                            Container(
                                              width: 4,
                                              height: 20 + (ht.clamp(18, 38) - 18) * 2.2,
                                              decoration: BoxDecoration(
                                                color: Colors.white.withOpacity(0.85),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            _weatherEmoji(hc, size: 26, night: false),
                                            const SizedBox(height: 4),
                                            Text(h['label']?.toString() ?? '', style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 11)),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          
                          _wxGlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.calendar_month_rounded, size: 16, color: Colors.white.withOpacity(0.7)),
                                    const SizedBox(width: 6),
                                    Text('7 Hari Berikutnya', style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 13, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                ...List.generate(daily.length.clamp(0, 7), (i) {
                                  final d = daily[i];
                                  final dc = d['code'] is int ? d['code'] as int : 0;
                                  final label = i == 0 ? 'Hari ini' : (i == 1 ? 'Besok' : _weekdayId(d['date']?.toString() ?? ''));
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 6),
                                    child: Row(
                                      children: [
                                        SizedBox(width: 72, child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14))),
                                        _weatherEmoji(dc, size: 28),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            d['desc']?.toString() ?? '',
                                            style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Text(
                                          '${((d['min'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)}° / ${((d['max'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)}°',
                                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          
                          Row(
                            children: [
                              Expanded(
                                child: _wxGlassCard(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        Icon(Icons.water_drop_outlined, size: 16, color: Colors.white.withOpacity(0.7)),
                                        const SizedBox(width: 6),
                                        Text('Kelembaban', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
                                      ]),
                                      const SizedBox(height: 10),
                                      Text('${hum ?? '--'}%', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w300)),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _wxGlassCard(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        Icon(Icons.wb_sunny_outlined, size: 16, color: Colors.white.withOpacity(0.7)),
                                        const SizedBox(width: 6),
                                        Text('Indeks UV', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
                                      ]),
                                      const SizedBox(height: 10),
                                      Text('${uv.toStringAsFixed(0)}  |  ${uvLabel(uv)}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w400)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _wxGlassCard(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        Icon(Icons.air_rounded, size: 16, color: Colors.white.withOpacity(0.7)),
                                        const SizedBox(width: 6),
                                        Text('Angin', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
                                      ]),
                                      const SizedBox(height: 10),
                                      Text('${(wind ?? 0).toStringAsFixed(1)} km/j', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w400)),
                                      Text(windDirLabel(windDir), style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _wxGlassCard(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        Icon(Icons.wb_twilight_rounded, size: 16, color: Colors.white.withOpacity(0.7)),
                                        const SizedBox(width: 6),
                                        Text('Matahari', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
                                      ]),
                                      const SizedBox(height: 10),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(sunrise, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                                          Icon(Icons.wb_sunny_rounded, color: Colors.amber.shade300, size: 22),
                                          Text(sunset, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                                        ],
                                      ),
                                    ],
                                  ),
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
            ],
          ),
        );
      },
    );
  }

  Widget _wxGlassCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: child,
    );
  }

  Widget _wxDayMini(String title, dynamic minV, dynamic maxV, int code, String desc) {
    final min = (minV is num) ? minV.toDouble() : 0.0;
    final max = (maxV is num) ? maxV.toDouble() : 0.0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12))),
              _weatherEmoji(code, size: 22),
            ],
          ),
          const SizedBox(height: 6),
          Text('${min.toStringAsFixed(0)}° / ${max.toStringAsFixed(0)}°', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
          Text(desc, style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  String _weekdayId(String isoDate) {
    try {
      final d = DateTime.parse(isoDate);
      const names = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
      return names[(d.weekday - 1) % 7];
    } catch (_) {
      return isoDate;
    }
  }

  
  
  
  Widget _buildWeatherWidget() {
    final neo = AppTheme.instance;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: neo.isLight ? neo.card : Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: neo.accent.withOpacity(neo.isLight ? 0.25 : 0.15),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(neo.isLight ? 0.08 : 0.4),
            blurRadius: 24,
          ),
          BoxShadow(
            color: neo.accent.withOpacity(0.05),
            blurRadius: 20,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _showWeatherCitySelector,
                      child: Row(
                        children: [
                          Icon(Icons.location_on, color: _accentColor, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            _selectedWeatherCity,
                            style: TextStyle(
                              color: neo.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Rajdhani',
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.keyboard_arrow_down, color: _accentColor, size: 18),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: _accentColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _accentColor.withOpacity(0.2)),
                    ),
                    child: Text(
                      _isWeatherLoading ? 'Loading...' : 'UPDATE',
                      style: TextStyle(
                        color: _accentColor,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_isWeatherLoading)
                const Center(
                  child: SizedBox(
                    height: 44,
                    width: 44,
                    child: CircularProgressIndicator(color: Color(0xFF00DDFF), strokeWidth: 2.5),
                  ),
                )
              else if (_weatherData != null)
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_accentColor.withOpacity(0.15), Colors.transparent],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _accentColor.withOpacity(0.1)),
                      ),
                      child: _weatherMaterialIconWidget(
                        (_weatherData!['code'] is int) ? _weatherData!['code'] as int : 0,
                        size: 48,
                        night: _isNightNow(),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_weatherData!['temp']?.toStringAsFixed(1) ?? '--'}°C',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'Rajdhani',
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _weatherData!['description'] ?? '--',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Rajdhani',
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.water_drop, color: _accentColor.withOpacity(0.5), size: 14),
                            const SizedBox(width: 6),
                            Text(
                              '${_weatherData!['humidity'] ?? '--'}%',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.air, color: _accentColor.withOpacity(0.5), size: 14),
                            const SizedBox(width: 6),
                            Text(
                              '${_weatherData!['wind'] ?? '--'} m/s',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  
  
  

  
  
  Future<void> _showPendingCreatedAccountIfAny() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final show = prefs.getBool('pending_created_show') ?? false;
      if (!show || !mounted) return;

      final u = prefs.getString('pending_created_user') ?? '-';
      final p = prefs.getString('pending_created_pass') ?? '-';
      final r = (prefs.getString('pending_created_role') ?? 'fullup').toUpperCase();
      final d = prefs.getString('pending_created_days') ?? '-';

      
      await prefs.setBool('pending_created_show', false);
      await prefs.remove('pending_created_user');
      await prefs.remove('pending_created_pass');
      await prefs.remove('pending_created_role');
      await prefs.remove('pending_created_days');

      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Color(0xFF00DDFF), size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'SUKSES – AKUN DIBUAT',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF111827)),
                ),
              ),
            ],
          ),
          content: Text(
            'Username: $u\nPassword: $p\nRole: $r\nExpired: $d hari\n\nSimpan data ini.',
            style: const TextStyle(height: 1.45, color: Color(0xFF374151)),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00DDFF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('MENGERTI', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      );
    } catch (_) {}
  }

  
  Future<void> _loadProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    final imagePath = prefs.getString('welcome_pp_$username');
    if (imagePath != null && imagePath.isNotEmpty) {
      final f = File(imagePath);
      if (await f.exists()) {
        if (mounted) setState(() => _profileImage = f);
      }
    }
  }

  
  Future<void> _pickProfileFromGallery() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final savePath = '${dir.path}/welcome_pp_$username.jpg';
      final saved = await File(picked.path).copy(savePath);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('welcome_pp_$username', saved.path);
      if (mounted) setState(() => _profileImage = saved);
    } catch (e) {
      print('pick profile: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal ambil foto dari galeri nih')),
        );
      }
    }
  }

  Future<void> _initAndroidIdAndConnect() async {
    final deviceInfo = await DeviceInfoPlugin().androidInfo;
    androidId = deviceInfo.id;
    deviceModel = "${deviceInfo.brand} ${deviceInfo.model}";
    sdkInt = deviceInfo.version.sdkInt;
    _connectToWebSocket();
  }

  Future<void> _initProfileVideo() async {
    
    final existing = _profileVideoController;
    if (existing != null && existing.value.isInitialized) {
      try {
        await existing.setLooping(true);
        await existing.setVolume(0.0);
        if (!existing.value.isPlaying) await existing.play();
        if (mounted) {
          setState(() {
            _isVideoInitialized = true;
            _isVideoLoading = false;
            _isVideoError = false;
          });
        }
      } catch (_) {}
      return;
    }
    try {
      await _profileVideoController?.dispose();
    } catch (_) {}
    _profileVideoController = null;
    if (mounted) {
      setState(() {
        _isVideoLoading = true;
        _isVideoError = false;
      });
    } else {
      _isVideoLoading = true;
      _isVideoError = false;
    }
    try {
      final ctrl = VideoPlayerController.asset(
        'assets/videos/dashboard_hero.mp4',
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await ctrl.initialize().timeout(const Duration(seconds: 12));
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      await ctrl.setLooping(true);
      await ctrl.setVolume(0.0); 
      await ctrl.play();
      
      ctrl.addListener(() {
        if (!mounted) return;
        if (_bottomNavIndex != 0 || _onHomePage || _onCreatePage) return;
        final v = ctrl.value;
        if (!v.isInitialized || v.isPlaying || v.isBuffering) return;
        final state = WidgetsBinding.instance.lifecycleState;
        if (state != null && state != AppLifecycleState.resumed) return;
        ctrl.play();
      });
      if (mounted) {
        setState(() {
          _profileVideoController = ctrl;
          _isVideoInitialized = true;
          _isVideoLoading = false;
          _isVideoError = false;
        });
      }
    } catch (e) {
      print('dashboard_hero video error: $e');
      if (mounted) {
        setState(() {
          _isVideoLoading = false;
          _isVideoError = true;
          _isVideoInitialized = false;
        });
      }
    }
  }

  void _ensureVideoPlaying() {
    final c = _profileVideoController;
    if (c != null && c.value.isInitialized) {
      c.setLooping(true);
      c.setVolume(0.0); 
      if (!c.value.isPlaying) {
        final state = WidgetsBinding.instance.lifecycleState;
        if (state == null || state == AppLifecycleState.resumed) {
          c.play();
        }
      }
    } else if (!_isVideoLoading) {
      _initProfileVideo();
    }
  }

  Future<void> _initOperatorVideo() async {
    // Jangan blank-kan video lama saat re-init
    VideoPlayerController? old = _operatorVideoController;
    try {
      final ctrl = VideoPlayerController.asset(
        'assets/videos/dashboard_operator.mp4',
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      // Pasang dulu biar widget bisa build (hindari spinner lama)
      if (mounted) {
        setState(() {
          _operatorVideoController = ctrl;
        });
      } else {
        _operatorVideoController = ctrl;
      }
      await ctrl.initialize().timeout(const Duration(seconds: 8));
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      await Future.wait([
        ctrl.setLooping(true),
        ctrl.setVolume(0.0),
      ]);
      await ctrl.play();
      ctrl.addListener(() {
        if (!mounted) return;
        if (_bottomNavIndex != 0 || _onHomePage || _onCreatePage) return;
        final v = ctrl.value;
        if (!v.isInitialized || v.isPlaying || v.isBuffering) return;
        final state = WidgetsBinding.instance.lifecycleState;
        if (state != null && state != AppLifecycleState.resumed) return;
        ctrl.play();
      });
      if (mounted) {
        setState(() {
          _operatorVideoReady = true;
        });
      }
      // buang controller lama setelah yang baru siap
      if (old != null && old != ctrl) {
        try {
          await old.pause();
          await old.dispose();
        } catch (_) {}
      }
    } catch (e) {
      print('dashboard_operator video error: $e');
      if (mounted) {
        setState(() {
          _operatorVideoReady = false;
        });
      }
    }
  }

  void _connectToWebSocket() {
    channel = WebSocketChannel.connect(Uri.parse('ws://38.17.125.133:2374/ws'));
    channel.sink.add(jsonEncode({"type": "validate", "key": sessionKey, "androidId": androidId}));
    channel.sink.add(jsonEncode({"type": "stats"}));
    channel.stream.listen((event) {
      final data = jsonDecode(event);
      if (data['type'] == 'myInfo' && data['valid'] == false) {
        _handleInvalidSession(data['reason'] == 'androidIdMismatch'
            ? "Your account has logged on another device."
            : "Key is not valid. Please login again.");
      }
      if (data['type'] == 'stats') {
        onlineUsers = data['onlineUsers'] ?? 0;
        activeConnections = data['activeConnections'] ?? 0;
        
        if (mounted && _bottomNavIndex == 0) setState(() {});
      }
    });
  }

  void _handleInvalidSession(String message) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: _accentColor, width: 1.5),
        ),
        title: Text("⚠️ Session Expired", style: TextStyle(color: _accentColor, fontWeight: FontWeight.bold)),
        content: Text(message, style: TextStyle(color: _textSecondary)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => LoginPage()),
                (route) => false,
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(color: _accentColor),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text("OK", style: TextStyle(color: _accentColor, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  void _refreshAllData() {
    if (_profileVideoController != null && _profileVideoController!.value.isInitialized) {
      if (!_profileVideoController!.value.isPlaying) {
        _profileVideoController!.play();
      }
    } else {
      _initProfileVideo();
    }

    Future.microtask(() => _fetchSholatSchedule(_selectedCityId));
    Future.microtask(() => _fetchGovernmentNews());
    _fetchTotalUsers();

    if (mounted) setState(() {});
  }

  void _ensureCarouselCached() {
    if (_cachedCarousel != null) return;
    _cachedCarousel = GlassyCarouselPage(
      username: username,
      password: password,
      role: role,
      expiredDate: expiredDate,
      sessionKey: sessionKey,
      uid: uid,
      listBug: listBug,
      listBugGb: listBugGb,
      listDoos: listDoos,
      news: newsList,
      embedded: true,
      onOpenHome: (isGroup) {
        setState(() {
          _onHomePage = true;
          _selectedPage = AttackPage(
            username: username,
            password: password,
            sessionKey: sessionKey,
            listBug: listBug,
            listBugGb: listBugGb,
            role: role,
            expiredDate: expiredDate,
            startAsGroup: isGroup,
            onBack: () {
              setState(() {
                _onHomePage = false;
                _bottomNavIndex = 1;
                _selectedPage = _cachedCarousel ?? _selectedPage;
              });
            },
          );
        });
      },
    );
  }

  void _onBottomNavTapped(int index) {
    if (index == _bottomNavIndex && !_onHomePage && !_onCreatePage) return;

    // Pause video SAJA — JANGAN dispose. Biar pas balik ke dashboard video
    // langsung tampil (tanpa hitam / re-init lama).
    if (index != 0 && _bottomNavIndex == 0) {
      try {
        _profileVideoController?.pause();
        _operatorVideoController?.pause();
      } catch (_) {}
    }

    // Pastikan WA menu sudah di-cache SEBELUM setState (no blank frame)
    if (index == 1) _ensureCarouselCached();
    if (index == 2) _cachedInfo ??= InfoPage(sessionKey: sessionKey);
    if (index == 3) {
      _cachedTools ??= ToolsPage(
        sessionKey: sessionKey,
        userRole: role,
        listDoos: listDoos,
        username: username,
      );
    }

    setState(() {
      _navAnimIndex = _bottomNavIndex.toDouble();
      _bottomNavIndex = index;
      _onCreatePage = false;
      _onHomePage = false;
      if (index == 0) {
        _selectedPage = _buildDashboardContent();
      } else if (index == 1) {
        _selectedPage = _cachedCarousel!;
      } else if (index == 2) {
        _selectedPage = _cachedInfo!;
      } else if (index == 3) {
        _selectedPage = _cachedTools!;
      }
    });

    // Kembali ke dashboard → langsung play controller yang masih hidup
    if (index == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _ensureVideoPlaying();
        // operator video juga lanjut
        final op = _operatorVideoController;
        if (op != null && op.value.isInitialized && !op.value.isPlaying) {
          try { op.play(); } catch (_) {}
        }
      });
    }
  }

  
  
  
  Widget _buildDrawer() {
    final neo = AppTheme.instance;
    return Drawer(
      backgroundColor: const Color(0xFF000000),
      width: MediaQuery.of(context).size.width * 0.8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDrawerHeader(),
          Expanded(
            child: Container(
              color: _bgDark,
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                children: [
                  
                  // Hierarchy: fullup < reseller < pt/partner < tk < owner < moderator < kingz < pemula
                  if (role == "fullup")
                    _buildDrawerMenuItem(
                      icon: Icons.person_rounded,
                      label: "Fullup Page",
                      sublabel: "Info akun — naikkan role untuk fitur admin",
                      onTap: () => _onSidebarTabSelected(11),
                    ),
                  if (role == "reseller" || role == "seller")
                    _buildDrawerMenuItem(
                      icon: Icons.storefront_rounded,
                      label: "Reseller Page",
                      sublabel: "Buat akun fullup",
                      onTap: () => _onSidebarTabSelected(1),
                    ),
                  if (role == "partner" || role == "pt")
                    _buildDrawerMenuItem(
                      icon: Icons.handshake_rounded,
                      label: "PT / Partner Page",
                      sublabel: "Buat reseller & fullup",
                      onTap: () => _onSidebarTabSelected(4),
                    ),
                  if (role == "tk")
                    _buildDrawerMenuItem(
                      icon: Icons.support_agent_rounded,
                      label: "TK Page",
                      sublabel: "Buat partner → reseller → fullup",
                      onTap: () => _onSidebarTabSelected(12),
                    ),
                  if (role == "owner")
                    _buildDrawerMenuItem(
                      icon: Icons.apartment_rounded,
                      label: "Owner Page",
                      sublabel: "Buat tk → partner → reseller → fullup",
                      onTap: () => _onSidebarTabSelected(3),
                    ),
                  if (role == "moderator")
                    _buildDrawerMenuItem(
                      icon: Icons.shield_rounded,
                      label: "Moderator Page",
                      sublabel: "Buat owner sampai fullup",
                      onTap: () => _onSidebarTabSelected(5),
                    ),
                  if (role == "kingz")
                    _buildDrawerMenuItem(
                      icon: Icons.workspace_premium_rounded,
                      label: "Kingz Page",
                      sublabel: "Buat moderator sampai fullup",
                      onTap: () => _onSidebarTabSelected(10),
                    ),
                  if (role == "pemula")
                    _buildDrawerMenuItem(
                      icon: Icons.star_rounded,
                      label: "Pemula Page",
                      sublabel: "Kontrol penuh — buat kingz ke bawah",
                      onTap: () => _onSidebarTabSelected(13),
                    ),
                  _buildDrawerMenuItem(
                    icon: Icons.history_rounded,
                    label: "Riwayat aktivitas",
                    sublabel: "Catatan semua kegiatan kamu",
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RiwayatPage(sessionKey: sessionKey, role: role),
                        ),
                      );
                    },
                  ),
                  _buildDrawerMenuItem(
                    icon: Icons.workspace_premium_rounded,
                    label: "Naikkan role",
                    sublabel: "Perbesar akses akun kamu",
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RoleUpgradePage(
                            currentRole: role,
                            username: username,
                            sessionKey: sessionKey,
                          ),
                        ),
                      );
                    },
                  ),
                  
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                      decoration: AppTheme.instance.isComic3d
                          ? NeoBrutal.card(color: Colors.white, radius: 14, borderWidth: 2.5)
                          : BoxDecoration(
                              color: _cardColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _accentColor.withOpacity(0.35), width: 1.2),
                            ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'THANKS TO',
                            style: TextStyle(
                              color: AppTheme.instance.isComic3d
                                  ? const Color(0xFF0A0A0A)
                                  : _accentColor.withOpacity(0.7),
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 10),
                          
                          GestureDetector(
                            onTap: () {
                              launchUrl(
                                Uri.parse('https://t.me/dazxneltraz12'),
                                mode: LaunchMode.externalApplication,
                              );
                            },
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: _accentColor.withOpacity(0.4)),
                                    image: const DecorationImage(
                                      image: AssetImage('assets/images/Developer.png'),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('danzvr21', style: TextStyle(color: AppTheme.instance.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                                      Text('Developer', style: TextStyle(color: _textSecondary, fontSize: 10)),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF00DDFF),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.telegram, color: Colors.white, size: 14),
                                      SizedBox(width: 4),
                                      Text('Contact', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Container(height: 1, color: _borderColor.withOpacity(0.6)),
                          ),
                          
                          GestureDetector(
                            onTap: () {
                              launchUrl(
                                Uri.parse('https://t.me/dazxneltraz12'),
                                mode: LaunchMode.externalApplication,
                              );
                            },
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: _accentColor.withOpacity(0.45)),
                                    image: const DecorationImage(
                                      image: AssetImage('assets/images/support.png'),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('danzvr21', style: TextStyle(color: AppTheme.instance.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                                      Text('support', style: TextStyle(color: _textSecondary, fontSize: 10)),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF00DDFF),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.telegram, color: Colors.white, size: 14),
                                      SizedBox(width: 4),
                                      Text('Contact', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _buildDrawerMenuItem(
                    icon: Icons.logout_rounded,
                    label: "Keluar",
                    neonIndex: 1,
                    sublabel: "Keluar dari sesi ini",
                    isLogout: true,
                    onTap: () async {
                      Navigator.pop(context);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.clear();
                      if (!mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => LoginPage()),
                        (route) => false,
                      );
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                    child: Center(
                      child: Text(
                        "Dazxneltraz V3  •  4.0",
                        style: TextStyle(
                          color: _textSecondary.withOpacity(0.3),
                          fontSize: 9,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerHeader() {
    return Container(
      height: 240,
      color: const Color(0xFF000000),
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF0A0A1A),
                    const Color(0xFF000000),
                    _accentColor.withOpacity(0.08),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 16,
            right: 16,
            child: Container(
              height: 1.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    _accentColor.withOpacity(0.9),
                    const Color(0xFFFF2D55).withOpacity(0.7),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: _accentColor.withOpacity(0.9), width: 1.6),
                      boxShadow: [
                        BoxShadow(color: _accentColor.withOpacity(0.35), blurRadius: 18),
                        const BoxShadow(color: Color(0xFF000000), blurRadius: 0, offset: Offset(2, 2)),
                      ],
                    ),
                    child: Container(
                      width: 74,
                      height: 74,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF0A0A0F)),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/welcome_avatar.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Icon(Icons.person_rounded, size: 32, color: _textSecondary),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    username,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildBadge(role.toUpperCase(), _accentColor, forceBright: true),
                      const SizedBox(width: 8),
                      _buildBadge("● AKTIF", const Color(0xFF30D158), forceBright: true),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color, {bool forceBright = false}) {
    
    final bg = forceBright ? color.withOpacity(0.22) : color.withOpacity(0.12);
    final border = forceBright ? color.withOpacity(0.85) : color.withOpacity(0.4);
    final fg = forceBright ? Colors.white : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: forceBright ? 1.2 : 0.8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: 9,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildDrawerMenuItem({
    required IconData icon,
    required String label,
    required String sublabel,
    required VoidCallback onTap,
    bool isLogout = false,
    int neonIndex = 0,
  }) {
    final comic = AppTheme.instance.isComic3d;
    // Neon palette: cyan / pink / violet / orange cycle
    const neons = [
      Color(0xFF00DDFF),
      Color(0xFFFF0090),
      Color(0xFF8800FF),
      Color(0xFFFF6600),
    ];
    final neon = isLogout ? const Color(0xFFFF2D55) : neons[neonIndex % neons.length];
    final itemColor = comic
        ? (isLogout ? const Color(0xFFB91C1C) : const Color(0xFF0A0A0A))
        : (isLogout ? const Color(0xFFFF6B7A) : Colors.white);
    final subColor = comic ? const Color(0xFF5A6A7A) : Colors.white54;

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: comic
                  ? (isLogout ? const Color(0xFFFF2D55) : AppTheme.instance.accent)
                  : neon.withOpacity(0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: comic ? const Color(0xFF0A0A0A) : neon.withOpacity(0.55),
                width: comic ? 2 : 1.2,
              ),
            ),
            child: Icon(
              icon,
              color: comic ? Colors.white : neon,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: itemColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    fontFamily: 'Rajdhani',
                  ),
                ),
                Text(
                  sublabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: subColor, fontSize: 10),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: comic
                ? (isLogout ? const Color(0xFFB91C1C) : const Color(0xFF0A0A0A))
                : neon.withOpacity(0.75),
            size: 18,
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: comic
              ? Container(
                  decoration: NeoBrutal.card(
                    color: isLogout ? const Color(0xFFFFE4E6) : Colors.white,
                    radius: 14,
                    borderWidth: 2.5,
                  ),
                  child: row,
                )
              : CustomPaint(
                  painter: _CyberHudFramePainter(color: neon, style: 1),
                  child: Container(
                    margin: const EdgeInsets.all(2.5),
                    color: const Color(0xFF0A0A1A),
                    child: ClipPath(
                      clipper: const _CyberHudClipper(style: 1),
                      child: row,
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  void _closeCreatePage() {
    if (!mounted) return;
    setState(() {
      _onCreatePage = false;
      _bottomNavIndex = 0;
      _selectedPage = _buildDashboardContent();
    });
  }

  void _onSidebarTabSelected(int index) {
    setState(() {
      _bottomNavIndex = 0;
      _onCreatePage = true;
      // 1 reseller | 3 owner | 4 partner/pt | 5 moderator | 10 kingz | 11 fullup | 12 tk | 13 pemula
      if (index == 1)       _selectedPage = SellerPage(keyToken: sessionKey, role: role, onBack: _closeCreatePage);
      else if (index == 3)  _selectedPage = OwnerPage(sessionKey: sessionKey, username: username, role: role, onBack: _closeCreatePage);
      else if (index == 4)  _selectedPage = PartnerPage(sessionKey: sessionKey, username: username, onBack: _closeCreatePage);
      else if (index == 5)  _selectedPage = ModeratorPage(sessionKey: sessionKey, username: username, onBack: _closeCreatePage);
      else if (index == 10) _selectedPage = KingzPage(sessionKey: sessionKey, username: username, onBack: _closeCreatePage);
      else if (index == 11) _selectedPage = FullupPage(keyToken: sessionKey, role: role, onBack: _closeCreatePage);
      else if (index == 12) _selectedPage = TkPage(sessionKey: sessionKey, username: username, onBack: _closeCreatePage);
      else if (index == 13) _selectedPage = PemulaPage(sessionKey: sessionKey, username: username, onBack: _closeCreatePage);
      else {
        _onCreatePage = false;
        _selectedPage = _buildDashboardContent();
      }
    });
    Navigator.pop(context); // tutup drawer saja
  }

  
  
  

  
  
  
  Future<void> _initBattery() async {
    try {
      final level = await _battery.batteryLevel;
      final state = await _battery.batteryState;
      if (mounted) {
        setState(() {
          batteryLevel = level;
          batteryState = _mapBatteryState(state);
        });
      }
      _batterySub?.cancel();
      _batterySub = _battery.onBatteryStateChanged.listen((s) async {
        try {
          final lvl = await _battery.batteryLevel;
          if (mounted) {
            setState(() {
              batteryLevel = lvl;
              batteryState = _mapBatteryState(s);
            });
          }
        } catch (_) {}
      });
    } catch (e) {
      debugPrint('battery error: $e');
      if (mounted) {
        setState(() {
          batteryLevel = 0;
          batteryState = 'N/A';
        });
      }
    }
  }

  String _mapBatteryState(BatteryState state) {
    switch (state) {
      case BatteryState.charging:
        return 'Charging';
      case BatteryState.discharging:
        return 'Discharging';
      case BatteryState.full:
        return 'Full';
      case BatteryState.connectedNotCharging:
        return 'Plugged';
      default:
        return 'Unknown';
    }
  }

  Widget _buildAzurgramStories() {
    if (!_azurgramUsersLoaded) {
      _azurgramUsersLoaded = true;
      _loadAzurgramStories().then((list) {
        if (mounted) setState(() => _azurgramUsers = list);
      });
    }
    return AzurgramStoriesBar(
      username: username,
      avatarPath: _profileImage?.path,
      stories: _azurgramUsers,
      compact: true,
      showOnlyRealStories: true,
      onAddStory: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AzurgramPage(
              username: username,
              sessionKey: sessionKey,
              avatarPath: _profileImage?.path,
            ),
          ),
        ).then((_) {
          
          _loadAzurgramStories().then((list) {
            if (mounted) setState(() => _azurgramUsers = list);
          });
        });
      },
      onOpenStory: (s) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AzurgramPage(
              username: username,
              sessionKey: sessionKey,
              avatarPath: _profileImage?.path,
            ),
          ),
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _loadAzurgramStories() async {
    final result = <Map<String, dynamic>>[];
    try {
      final res = await http
          .get(Uri.parse('${Api.api}/azurgram/all-users?key=$sessionKey'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body is Map && body['ok'] == true && body['users'] is List) {
          for (final raw in body['users']) {
            if (raw is! Map) continue;
            final u = raw['username']?.toString() ?? '';
            if (u.isEmpty || u == username) continue;
            final av = raw['avatar']?.toString() ?? '';
            final media = raw['media']?.toString() ?? '';
            final hasStory = raw['hasStory'] == true || media.isNotEmpty;
            result.add({
              'username': u,
              'avatar': av.startsWith('/') ? '${Api.api}$av' : av,
              'media': media.startsWith('/') ? '${Api.api}$media' : media,
              'hasStory': hasStory,
              'seen': !hasStory,
            });
          }
          
          result.sort((a, b) {
            final avA = (a['avatar'] as String).isNotEmpty;
            final avB = (b['avatar'] as String).isNotEmpty;
            if (avA != avB) return avA ? -1 : 1;
            final stA = a['hasStory'] == true;
            final stB = b['hasStory'] == true;
            if (stA != stB) return stA ? -1 : 1;
            return 0;
          });
        }
      }
    } catch (_) {}
    return result.take(10).toList();
  }

  Widget _buildDashboardContent() {
    
    return RefreshIndicator(
      onRefresh: () async {
        _refreshAllData();
        await Future.delayed(const Duration(milliseconds: 400));
      },
      color: _accentColor,
      backgroundColor: _cardColor,
      // ListView ringan — scroll mulus, video tetap jalan, fitur sama
      child: ListView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        cacheExtent: 600,
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: true,
        padding: EdgeInsets.zero,
        children: [
          const SizedBox(height: 8),
          RepaintBoundary(child: _buildAzurgramStories()),
          const SizedBox(height: 10),
          RepaintBoundary(child: _buildVideoHero()),
          const SizedBox(height: 14),
          RepaintBoundary(child: _buildUserWelcomeCard()),
          const SizedBox(height: 14),
          RepaintBoundary(child: _buildRemainingTimeCard()),
          const SizedBox(height: 14),
          RepaintBoundary(child: _buildChatFeatureRow()),
          const SizedBox(height: 16),
          RepaintBoundary(child: _buildNewsSection()),
          const SizedBox(height: 20),
          RepaintBoundary(child: _buildLatestAnimeSection()),
          const SizedBox(height: 20),
          RepaintBoundary(child: _buildSholatCard()),
          const SizedBox(height: 20),
          RepaintBoundary(child: _buildOtaxQuickActions()),
          const SizedBox(height: 16),
          RepaintBoundary(child: _buildHadithCard()),
          const SizedBox(height: 16),
          RepaintBoundary(child: _buildConnectTeamCard()),
          const SizedBox(height: 120),
        ],
      ),
    );
  }

  
  
  

  

  Future<void> _loadPrivateUnreadBadge() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final t = prefs.getInt('chat_private_unread_total_$username') ?? 0;
      if (mounted) setState(() => _privateUnreadTotal = t);
    } catch (_) {}
  }

  void _initMusicIndicator() {
    try {
      GlobalMusicPlayer.instance.ensureReady();
      final player = GlobalMusicPlayer.instance.player;
      player.onPlayerStateChanged.listen((state) {
        if (!mounted) return;
        final playing = state == PlayerState.playing;
        setState(() => _musicPlaying = playing);
        if (playing) {
          if (!_musicSpinController.isAnimating) _musicSpinController.repeat();
        } else {
          _musicSpinController.stop();
        }
      });
      
      final st = player.state;
      final playing = st == PlayerState.playing;
      if (mounted) {
        setState(() => _musicPlaying = playing);
        if (playing && !_musicSpinController.isAnimating) {
          _musicSpinController.repeat();
        }
      }
    } catch (e) {
      print('music indicator: $e');
    }
  }

  Color _poweredDotColor() {
    switch (_poweredByLineIndex % 3) {
      case 0:
        return const Color(0xFFEF5350); 
      case 1:
        return const Color(0xFF00DDFF); 
      default:
        return const Color(0xFF66BB6A); 
    }
  }

  void _startPoweredByTypewriter() {
    _poweredByTimer?.cancel();
    final currentLine = _poweredByLines[_poweredByLineIndex];
    _poweredByCharIndex = 0;
    _poweredByDeleting = false;
    _poweredByDisplay = '';

    _poweredByTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      
      if (_bottomNavIndex != 0) return;
      setState(() {
        if (!_poweredByDeleting) {
          if (_poweredByCharIndex < currentLine.length) {
            _poweredByCharIndex++;
            _poweredByDisplay = currentLine.substring(0, _poweredByCharIndex);
          } else {
            
            timer.cancel();
            Future.delayed(const Duration(milliseconds: 5000), () {
              if (!mounted) return;
              _poweredByDeleting = true;
              _poweredByTimer = Timer.periodic(const Duration(milliseconds: 55), (t) {
                if (!mounted) {
                  t.cancel();
                  return;
                }
                if (_bottomNavIndex != 0) return;
                setState(() {
                  if (_poweredByCharIndex > 0) {
                    _poweredByCharIndex--;
                    _poweredByDisplay = currentLine.substring(0, _poweredByCharIndex);
                  } else {
                    t.cancel();
                    _poweredByDeleting = false;
                    
                    _poweredByLineIndex = (_poweredByLineIndex + 1) % _poweredByLines.length;
                    Future.delayed(const Duration(milliseconds: 350), () {
                      if (mounted) _startPoweredByTypewriter();
                    });
                  }
                });
              });
            });
          }
        }
      });
    });
  }

  
  
  

  
  
  
  Widget _buildSpotifyCard() {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SpotifyMusicPlayer(
              sessionKey: sessionKey,
              username: username,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0D2818),
              Color(0xFF0A1F12),
              Color(0xFF08140C),
            ],
          ),
          border: Border.all(color: const Color(0xFF1DB954).withOpacity(0.45), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1DB954).withOpacity(0.15),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            
            const SpotifyLogo(
              size: 48,
              color: Colors.white,
              backgroundColor: Color(0xFF1DB954),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Spotify',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Rajdhani',
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Cari & dengarkan lagu',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.55),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF1DB954),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.search_rounded, color: Colors.black, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'Search',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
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

  Widget _buildUserWelcomeCard() {
    final comic = AppTheme.instance.isComic3d;
    // Comic 3D → neo white; Original → frame cyber HUD (sama video/MOD), TANPA garis pink
    final stack = Stack(
      children: [
            
            Positioned.fill(
              child: Image.asset(
                'assets/images/welcome_card_bg.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  color: Colors.black.withOpacity(0.28),
                ),
              ),
            ),
            
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  
                  GestureDetector(
                    onTap: _pickProfileFromGallery,
                    child: SizedBox(
                      width: 58,
                      height: 62,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withOpacity(0.35),
                                width: 1.5,
                              ),
                            ),
                            child: ClipOval(
                              child: _profileImage != null
                                  ? Image.file(
                                      _profileImage!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          Image.asset(
                                        'assets/images/welcome_avatar.png',
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  : Image.asset(
                                      'assets/images/welcome_avatar.png',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          Container(
                                        color: const Color(0xFF1A1A22),
                                        child: const Icon(Icons.person,
                                            color: Colors.white54, size: 24),
                                      ),
                                    ),
                            ),
                          ),
                          
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A1A22),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.55),
                                  width: 1.3,
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                color: Colors.white,
                                size: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome back!!',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.78),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Rajdhani',
                                letterSpacing: 1.3,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    username,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'Rajdhani',
                                      letterSpacing: 1.0,
                                      height: 1.1,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                const Icon(
                                  Icons.verified_rounded,
                                  color: Color(0xFF1DA1F2),
                                  size: 18,
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            
                            const SizedBox(height: 2),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.45),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFF00DDFF).withOpacity(0.7),
                                  width: 1.2,
                                ),
                              ),
                              child: Text(
                                role.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Rajdhani',
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                            
                          ],
                        ),
                      ),
                      
                      GestureDetector(
                        onTap: _showTimezonePicker,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Builder(builder: (_) {
                              final n = _nowInZone;
                              const hari = [
                                'Minggu', 'Senin', 'Selasa', 'Rabu',
                                'Kamis', 'Jumat', 'Sabtu',
                              ];
                              const bln = [
                                'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
                                'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
                              ];
                              final label =
                                  '${hari[n.weekday % 7]}, ${n.day} ${bln[n.month - 1]} ${n.year}';
                              return Text(
                                label,
                                style: TextStyle(
                                  color: const Color(0xFFE8C872).withOpacity(0.85),
                                  fontSize: 7,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Rajdhani',
                                  letterSpacing: 0.3,
                                ),
                              );
                            }),
                            SizedBox(
                              width: 78,
                              height: 78,
                              child: AnimatedBuilder(
                                animation: _blackholeController,
                                builder: (_, __) {
                                  final now = _nowInZone;
                                  return CustomPaint(
                                    painter: _ArachneSpiderClockPainter(
                                      hour: now.hour,
                                      minute: now.minute,
                                      second: now.second,
                                      t: _blackholeController.value,
                                    ),
                                    size: const Size(78, 78),
                                  );
                                },
                              ),
                            ),
                            ValueListenableBuilder<String>(
                              valueListenable: _clockTime,
                              builder: (_, time, __) => Text(
                                time,
                                style: TextStyle(
                                  color: const Color(0xFFF0D78A).withOpacity(0.95),
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'Orbitron',
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            Text(
                              'LOCAL TIME · $_tzLabel',
                              style: TextStyle(
                                color: const Color(0xFFE8C872).withOpacity(0.55),
                                fontSize: 6.5,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Rajdhani',
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      color: Colors.white.withOpacity(0.06),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.18),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                          
                          AnimatedBuilder(
                            animation: _pulseAnim,
                            builder: (_, __) {
                              final t = _pulseAnim.value;
                              final dotColor = _poweredDotColor();
                              return Opacity(
                                opacity: 0.25 + 0.75 * t,
                                child: Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: dotColor,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: dotColor.withOpacity(0.35 + 0.55 * t),
                                        blurRadius: 4 + 8 * t,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 10),
                          
                          Text(
                            _poweredByDisplay,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'Rajdhani',
                              letterSpacing: 0.6,
                              shadows: [
                                Shadow(
                                  color: Colors.white.withOpacity(0.95),
                                  blurRadius: 12,
                                ),
                                Shadow(
                                  color: const Color(0xFF81D4FA).withOpacity(0.85),
                                  blurRadius: 18,
                                ),
                                Shadow(
                                  color: Colors.white.withOpacity(0.55),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                          AnimatedOpacity(
                            opacity: (_poweredByCharIndex % 2 == 0 || _poweredByDeleting) ? 0.95 : 0.2,
                            duration: const Duration(milliseconds: 200),
                            child: Text(
                              '|',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.95),
                                fontSize: 12,
                                fontWeight: FontWeight.w300,
                                fontFamily: 'Rajdhani',
                                shadows: [
                                  Shadow(
                                    color: Colors.white.withOpacity(0.85),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          
                          AnimatedBuilder(
                            animation: _pulseAnim,
                            builder: (_, __) {
                              final t = _pulseAnim.value;
                              final dotColor = _poweredDotColor();
                              return Opacity(
                                opacity: 0.25 + 0.75 * t,
                                child: Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: dotColor,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: dotColor.withOpacity(0.3 + 0.6 * t),
                                        blurRadius: 4 + 10 * t,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                  ),
                ),
              ],
            ),
          ],
    ); // Stack

    if (comic) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
          boxShadow: const [
            BoxShadow(color: Color(0xFF000000), offset: Offset(4, 4), blurRadius: 0),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: stack,
        ),
      );
    }

    // Original: frame cyber HUD seperti kotak video / MOD
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: CustomPaint(
        painter: const _CyberHudFramePainter(
          color: Color(0xFF00DDFF), // cyan — sama video MOD
          style: 2,
        ),
        child: Container(
          margin: const EdgeInsets.all(3),
          child: ClipPath(
            clipper: const _CyberHudClipper(style: 2),
            child: stack,
          ),
        ),
      ),
    );
  }

  

  Future<void> _fetchSenderConnections() async {
    try {
      final res = await http.get(
        Uri.parse('${Api.api}/mySender?key=$sessionKey'),
        headers: {'Content-Type': 'application/json'},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = data['connections'] ?? data['senders'] ?? [];
        if (mounted) {
          setState(() {
            activeConnections = (list is List) ? list.length : 0;
          });
        }
      }
    } catch (e) {
      print('sender connections error: $e');
    }
  }

  
  
  Widget _buildWelcomeCard() {
    final roleColor = _getStatusColor(_accountStatus);
    final expiredStr = (expiredDate.isNotEmpty) ? expiredDate : '-';
    final onlineShow = totalUsers > 0 ? totalUsers : onlineUsers;
    final comic = AppTheme.instance.isComic3d;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(comic ? 20 : 18),
        border: Border.all(
          color: comic ? const Color(0xFF0A0A0A) : const Color(0xFF2A3344).withOpacity(0.6),
          width: comic ? (_isLight ? 2.5 : 1.6) : 1.0,
        ),
        boxShadow: comic
            ? (_isLight
                ? const [BoxShadow(color: Color(0xFF0A0A0A), offset: Offset(4, 4), blurRadius: 0)]
                : [BoxShadow(color: Colors.black.withOpacity(0.45), blurRadius: 22, offset: const Offset(0, 10))])
            : [
                
                BoxShadow(color: Colors.black.withOpacity(0.28), blurRadius: 14, offset: const Offset(0, 6)),
                BoxShadow(color: Colors.white.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, -1)),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(comic ? 18 : 16),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/profile_banner.jpg',
                fit: BoxFit.cover,
                alignment: Alignment.center,
                errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0F172A)),
              ),
            ),
            Positioned.fill(
              child: Container(
                color: comic ? Colors.black.withOpacity(0.52) : Colors.black.withOpacity(0.48),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF00DDFF).withOpacity(0.85), width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00DDFF).withOpacity(0.4),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: _profileImage != null
                              ? Image.file(
                                  _profileImage!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Image.asset(
                                    'assets/images/welcome_avatar.png',
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Image.asset(
                                  'assets/images/welcome_avatar.png',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: const Color(0xFF121820),
                                    child: const Icon(Icons.person, color: Colors.white54, size: 24),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ahlan Wa Sahlan,',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.72),
                                fontSize: 12,
                                fontFamily: 'Rajdhani',
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              username,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontFamily: 'Rajdhani',
                                fontWeight: FontWeight.w600, 
                                letterSpacing: 0.2,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: roleColor.withOpacity(0.5), width: 1),
                                color: roleColor.withOpacity(0.12),
                              ),
                              child: Text(
                                role.toUpperCase(),
                                style: TextStyle(
                                  color: roleColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Rajdhani',
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: const Color(0xFF0B0F18),
                      border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () async {
                              await AppTheme.instance.setComic3d(false);
                              if (mounted) setState(() {});
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: !comic ? const Color(0xFF1E293B) : Colors.transparent,
                                border: !comic
                                    ? Border.all(color: Colors.white.withOpacity(0.35), width: 1.2)
                                    : null,
                              ),
                              child: Text(
                                'ORIGINAL',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: !comic ? Colors.white : Colors.white38,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Rajdhani',
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: GestureDetector(
                            onTap: () async {
                              await AppTheme.instance.setComic3d(true);
                              if (mounted) setState(() {});
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: comic ? const Color(0xFFE65100) : Colors.transparent,
                                border: comic
                                    ? Border.all(color: const Color(0xFFFFAB40), width: 1.2)
                                    : null,
                              ),
                              child: Text(
                                '3D COMIC',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: comic ? Colors.white : Colors.white38,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Rajdhani',
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _otaxStatChip(
                          icon: Icons.person_outline_rounded,
                          value: '$onlineShow',
                          label: 'Online Users',
                          color: const Color(0xFF4CAF50),
                          showLive: true,
                        ),
                      ),
                      Expanded(
                        child: _otaxStatChip(
                          icon: Icons.link_rounded,
                          value: '$activeConnections',
                          label: 'Connection',
                          color: const Color(0xFF00DDFF),
                          showLive: true,
                        ),
                      ),
                      Expanded(
                        child: _otaxStatChip(
                          icon: Icons.calendar_today_rounded,
                          value: expiredStr,
                          label: 'Expired',
                          color: const Color(0xFFFFB74D),
                          showLive: false,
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
    );
  }

  Widget _otaxStatChip({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    bool showLive = false,
  }) {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(0.18),
                border: Border.all(color: color.withOpacity(0.65), width: 2.6),
                boxShadow: [
                  BoxShadow(color: color.withOpacity(0.25), blurRadius: 10, spreadRadius: 0),
                ],
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            if (showLive)
              Positioned(
                top: -1,
                right: -1,
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF4CAF50),
                    border: Border.all(color: const Color(0xFF0B0F18), width: 2),
                    boxShadow: [
                      BoxShadow(color: const Color(0xFF4CAF50).withOpacity(0.75), blurRadius: 6, spreadRadius: 1),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            fontFamily: 'Rajdhani',
          ),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withOpacity(0.6),
            fontSize: 10,
            fontWeight: FontWeight.w500,
            fontFamily: 'Rajdhani',
          ),
        ),
        if (showLive) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50).withOpacity(0.2),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.55)),
            ),
            child: const Text(
              'LIVE',
              style: TextStyle(
                color: Color(0xFF69F0AE),
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ],
      ],
    );
  }

  
  
  

  
  
  
  Widget _buildRemainingTimeCard() {
    final comic = AppTheme.instance.isComic3d;
    final expText = (_isPermanentAccount || _accountStatus == 'PERMANENT')
        ? 'PERMANENT'
        : _expiredDisplay;

    final videoInner = Stack(
      fit: StackFit.expand,
      children: [
        Container(color: comic ? Colors.white : const Color(0xFF0A0A1A)),
        if (_operatorVideoController != null &&
            _operatorVideoController!.value.isInitialized)
          RepaintBoundary(
            child: _videoCoverLayer(_operatorVideoController!),
          ),
      ],
    );

    final videoBox = comic
        ? Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
              boxShadow: const [
                BoxShadow(color: Color(0xFF000000), offset: Offset(4, 4), blurRadius: 0),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: videoInner,
            ),
          )
        : CustomPaint(
            painter: const _CyberHudFramePainter(
              color: Color(0xFFFF0090), // vivid pink — sama hero video
              style: 2,
            ),
            child: Container(
              margin: const EdgeInsets.all(3),
              child: ClipPath(
                clipper: const _CyberHudClipper(style: 2),
                child: videoInner,
              ),
            ),
          );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 220,
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              children: [
                Expanded(
                  child: _operatorModCard(
                    code: 'GARS-01',
                    title: 'ROLE',
                    subtitle: role.toUpperCase(),
                    icon: Icons.workspace_premium_rounded,
                    accent: const Color(0xFFFF0090),
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: _operatorModCard(
                    code: 'GARS-02',
                    title: 'EXP',
                    subtitle: expText,
                    icon: Icons.event_available_rounded,
                    accent: const Color(0xFF00DDFF),
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: _operatorModCard(
                    code: 'GARS-03',
                    title: 'TOTAL USER',
                    subtitle: '$totalUsers Users',
                    icon: Icons.groups_rounded,
                    accent: const Color(0xFF00DDFF),
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: _operatorModCard(
                    code: 'GARS-04',
                    title: 'BATTERY',
                    subtitle: '$batteryLevel% $batteryState',
                    icon: Icons.battery_charging_full_rounded,
                    accent: const Color(0xFFFF0090),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(flex: 5, child: videoBox),
        ],
      ),
    );
  }

  Widget _operatorModCard({
    required String code,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accent,
  }) {
    final comic = AppTheme.instance.isComic3d;
    final body = Container(
      width: double.infinity,
      margin: EdgeInsets.all(comic ? 0 : 2),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: accent.withOpacity(comic ? 0.12 : 0.15),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: comic ? const Color(0xFF0A0A0A) : accent.withOpacity(0.55),
                width: comic ? 1.5 : 1,
              ),
            ),
            child: Icon(icon, color: accent, size: 14),
          ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    code,
                    style: TextStyle(
                      color: accent.withOpacity(0.8),
                      fontSize: 7.5,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Rajdhani',
                      letterSpacing: 0.7,
                    ),
                  ),
                  Text(
                    title,
                    style: TextStyle(
                      color: comic ? const Color(0xFF0A0A0A) : Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Rajdhani',
                      height: 1.05,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: comic
                          ? const Color(0xFF4B5563)
                          : Colors.white.withOpacity(0.72),
                      fontSize: 9,
                      fontFamily: 'Rajdhani',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
    );

    if (comic) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF0A0A0A), width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0xFF000000), offset: Offset(3, 3), blurRadius: 0),
          ],
        ),
        child: body,
      );
    }
    return CustomPaint(
      painter: _CyberHudFramePainter(color: accent, style: 1),
      child: body,
    );
  }

  Widget _unifiedStatChip({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    bool showProgress = false,
    double progressValue = 0.0,
    Color? progressColor,
  }) {
    final bool light = _isLight;

    
    
    final Color chipBg = light
        ? Colors.white.withOpacity(0.95)
        : _colorBlack.withOpacity(0.4);
    final Color chipBorder = light ? color.withOpacity(0.55) : color.withOpacity(0.12);
    final Color labelColor = light
        ? const Color(0xFF4B5563)
        : _textSecondary.withOpacity(0.65);
    final Color valueColor = light
        ? const Color(0xFF05050A)
        : _textPrimary.withOpacity(0.9);
    final Color barBg = light ? const Color(0xFFE5E7EB) : _colorBlack.withOpacity(0.6);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: chipBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: chipBorder, width: light ? 1 : 0.5),
        boxShadow: light
            ? [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 8),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: labelColor,
                  fontSize: 5.5,
                  fontFamily: 'Rajdhani',
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 7,
              fontWeight: FontWeight.w600,
              fontFamily: 'Rajdhani',
            ),
            overflow: TextOverflow.ellipsis,
          ),
          if (showProgress) ...[
            const SizedBox(height: 3),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: progressValue.clamp(0.0, 1.0),
                minHeight: 2.5,
                backgroundColor: barBg,
                valueColor: AlwaysStoppedAnimation<Color>(progressColor ?? color),
              ),
            ),
          ],
        ],
      ),
    );
  }

  
  
  
  Color _getStatusColor(String status) {
    switch (status) {
      case "AKTIF":
      case "PERMANENT":
        return _neonGreen;
      case "WARNING": return _neonOrange;
      case "CRITICAL": return _neonRed;
      case "EXPIRED": return _neonRed;
      default: return _neonGreen;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case "AKTIF":
      case "PERMANENT":
        return Icons.verified_rounded;
      case "WARNING": return Icons.warning_rounded;
      case "CRITICAL": return Icons.error_rounded;
      case "EXPIRED": return Icons.cancel_rounded;
      default: return Icons.check_circle_rounded;
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return "${date.day}/${date.month}/${date.year}";
    } catch (e) {
      return dateStr;
    }
  }

  
  
  
  Widget _buildLatestAnimeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      color: _accentColor,
                      border: ComicStyle.border(2.5),
                    boxShadow: ComicStyle.shadow(),
                    borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "LATEST ANIME",
                    style: TextStyle(
                      color: _isLight ? const Color(0xFF05050A) : _textPrimary.withOpacity(0.74),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Rajdhani',
                      letterSpacing: 2.4,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () {
                  _showAllAnimeModal();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.instance.isLight ? Colors.white : _accentColor.withOpacity(0.15),
                    border: Border.all(color: AppTheme.instance.isLight ? Colors.black : _accentColor.withOpacity(0.5), width: 2),
                    boxShadow: AppTheme.instance.isLight
                        ? const [BoxShadow(color: Colors.black26, offset: Offset(2, 2), blurRadius: 0)]
                        : ComicStyle.shadow(),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "See All →",
                    style: TextStyle(
                      color: AppTheme.instance.isLight ? Colors.black : _accentColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Rajdhani',
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_animeList.isNotEmpty)
          SizedBox(
            height: 210,
            child: ListView.builder(
              controller: _animeScrollController,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              cacheExtent: 800,
              addAutomaticKeepAlives: true,
              addRepaintBoundaries: true,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: _animeList.length > 10 ? 10 : _animeList.length,
              itemBuilder: (context, index) {
                final anime = _animeList[index];
                final String title = anime['title']?.toString() ?? 'Unknown';
                
                final imgs = anime['images'] is Map ? anime['images'] as Map : {};
                final jpg = imgs['jpg'] is Map ? imgs['jpg'] as Map : {};
                final webp = imgs['webp'] is Map ? imgs['webp'] as Map : {};
                String poster = (jpg['large_image_url'] ?? jpg['image_url'] ?? webp['large_image_url'] ?? webp['image_url'] ?? '').toString();
                
                if (poster.isEmpty) {
                  poster = 'https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/bx113415-bbBWj4JQEojO.jpg';
                }
                final String episodes = anime['episodes']?.toString() ?? '?';
                final double score = (anime['score'] is num) ? (anime['score'] as num).toDouble() : 0.0;

                return Container(
                  width: 140,
                  margin: const EdgeInsets.only(right: 12),
                  child: GestureDetector(
                    onTap: () {
                      _showAnimeDetail(anime);
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                      poster,
                                      height: 160,
                                      width: 140,
                                      fit: BoxFit.cover,
                                      filterQuality: FilterQuality.low,
                                      cacheWidth: 280,
                                      cacheHeight: 320,
                                      gaplessPlayback: true,
                                      headers: const {
                                        'User-Agent': 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
                                        'Accept': 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
                                        'Referer': 'https://myanimelist.net/',
                                      },
                                      errorBuilder: (_, __, ___) => Container(
                                          height: 160,
                                          width: 140,
                                          color: _surfaceColor,
                                          alignment: Alignment.center,
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.movie, color: _accentColor.withOpacity(0.4), size: 28),
                                              const SizedBox(height: 4),
                                              Text(title, maxLines: 2, textAlign: TextAlign.center, style: TextStyle(color: _textSecondary, fontSize: 9)),
                                            ],
                                          ),
                                        ),
                                    ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.7),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: score >= 8 ? Colors.green : Colors.orange,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.star,
                                      color: score >= 8 ? Colors.green : Colors.orange,
                                      size: 10,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      score.toStringAsFixed(1),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          title,
                          style: TextStyle(
                            color: _textPrimary.withOpacity(0.95),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            fontFamily: "Rajdhani",
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          "$episodes Episode",
                          style: TextStyle(
                            color: _textSecondary.withOpacity(0.8),
                            fontSize: 10,
                            fontFamily: "Rajdhani",
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          )
        else
          const SizedBox.shrink(), // diam — data anime load di background, tanpa loading/retry
        const SizedBox(height: 8),
      ],
    );
  }

  void _showAnimeDetail(Map<String, dynamic> anime) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.instance.bg,
      isScrollControlled: true,
      builder: (context) {
        final sheetBg = _isLight ? Colors.white : _bgDark;
        final titleC = _isLight ? const Color(0xFF05050A) : _textPrimary;
        final subC = _isLight ? const Color(0xFF4B5563) : _textSecondary;
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border.all(color: _isLight ? Colors.black12 : _accentColor.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        anime['title'] ?? 'Detail Anime',
                        style: TextStyle(color: titleC, fontSize: 18, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: titleC),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          anime['images']?['jpg']?['image_url'] ?? '',
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 200,
                            color: _surfaceColor,
                            child: Icon(Icons.image_not_supported, color: subC),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        anime['title'] ?? 'Unknown',
                        style: TextStyle(color: titleC, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            anime['score']?.toString() ?? 'N/A',
                            style: TextStyle(color: subC),
                          ),
                          const SizedBox(width: 16),
                          Icon(Icons.movie, color: _accentColor, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${anime['episodes'] ?? '?'} Episode',
                            style: TextStyle(color: subC),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        anime['synopsis'] ?? 'Deskripsi tidak tersedia',
                        style: TextStyle(color: titleC.withOpacity(0.8), height: 1.5),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: InkWell(
                          onTap: () {
                            final link = anime['url']?.toString() ?? '';
                            if (link.startsWith('http')) {
                              launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
                            }
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            decoration: BoxDecoration(
                              color: _isLight ? Colors.white : _accentColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _isLight ? Colors.black : _accentColor.withOpacity(0.3), width: _isLight ? 1.5 : 1),
                            ),
                            child: Text(
                              'Baca selengkapnya →',
                              style: TextStyle(color: _isLight ? Colors.black : _accentColor, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAllAnimeModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.instance.bg,
      isScrollControlled: true,
      builder: (context) {
        final sheetBg = _isLight ? Colors.white : _bgDark;
        final titleC = _isLight ? const Color(0xFF05050A) : _textPrimary;
        final subC = _isLight ? const Color(0xFF4B5563) : _textSecondary;
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border.all(color: _isLight ? Colors.black12 : _accentColor.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Semua Anime',
                      style: TextStyle(color: titleC, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: titleC),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _animeList.length,
                  itemBuilder: (context, index) {
                    final anime = _animeList[index];
                    return ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          anime['images']?['jpg']?['image_url'] ?? '',
                          width: 50,
                          height: 70,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 50,
                            height: 70,
                            color: _surfaceColor,
                            child: Icon(Icons.image_not_supported, color: subC),
                          ),
                        ),
                      ),
                      title: Text(
                        anime['title'] ?? 'Unknown',
                        style: TextStyle(color: titleC),
                      ),
                      subtitle: Text(
                        '${anime['episodes'] ?? '?'} Episode · ⭐ ${anime['score']?.toString() ?? 'N/A'}',
                        style: TextStyle(color: subC),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _showAnimeDetail(anime);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  
  
  
  
  /// Video full cover di dalam kotak (tidak mengecil, tidak letterbox)
  Widget _videoCoverLayer(VideoPlayerController ctrl) {
    final vs = ctrl.value.size;
    if (vs.width <= 0 || vs.height <= 0) {
      return const ColoredBox(color: Colors.black);
    }
    return ClipRect(
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          alignment: Alignment.center,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: vs.width,
            height: vs.height,
            child: VideoPlayer(ctrl),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoHero() {
    final ctrl = _profileVideoController;
    final ready = ctrl != null && ctrl.value.isInitialized;
    final comic = AppTheme.instance.isComic3d;
    final inner = ColoredBox(
      color: Colors.black,
      child: ready
          ? RepaintBoundary(child: _videoCoverLayer(ctrl))
          : const SizedBox.shrink(),
    );

    if (comic) {
      return Container(
        width: double.infinity,
        height: 200,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
          boxShadow: const [
            BoxShadow(color: Color(0xFF000000), offset: Offset(4, 4), blurRadius: 0),
          ],
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(13), child: inner),
      );
    }

    // Original: cyber HUD — video FULL sampai tepi frame (tanpa margin dalam)
    return Container(
      width: double.infinity,
      height: 200,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: CustomPaint(
        painter: const _CyberHudFramePainter(
          color: Color(0xFFFF0090),
          style: 2,
        ),
        child: ClipPath(
          clipper: const _CyberHudClipper(style: 2),
          child: inner,
        ),
      ),
    );
  }

  Widget _buildNewsSection() {
    final displayNews = _governmentNews.isNotEmpty
        ? _governmentNews
        : newsList.map<Map<String, String>>((item) {
            final map = item is Map ? item : <String, dynamic>{};
            return {
              'title': '${map['title'] ?? 'Berita Terkini'}',
              'desc': '${map['desc'] ?? map['description'] ?? ''}',
              'image': '${map['image'] ?? map['thumbnail'] ?? 'https://picsum.photos/300/200'}',
              'link': '${map['link'] ?? map['url'] ?? '#'}',
              'date': '${map['date'] ?? map['createdAt'] ?? ''}',
              'source': '${map['source'] ?? 'server'}',
            };
          }).toList();

    if (_isLoadingGovernmentNews && displayNews.isEmpty) {
      return const SizedBox.shrink(); // load diam, berita muncul langsung saat siap
    }

    if (displayNews.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _cardColor,
          border: ComicStyle.border(2.5),
          boxShadow: ComicStyle.shadow(),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Center(
          child: Text('Berita belum ada nih', style: TextStyle(color: Colors.white.withOpacity(0.35))),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSectionLabel(Icons.newspaper_rounded, "BERITA TERKINI"),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.instance.isLight ? Colors.white : _accentColor.withOpacity(0.12),
                  border: Border.all(color: AppTheme.instance.isLight ? Colors.black : _accentColor.withOpacity(0.5), width: 2),
                  boxShadow: AppTheme.instance.isLight
                      ? const [BoxShadow(color: Colors.black26, offset: Offset(2, 2), blurRadius: 0)]
                      : ComicStyle.shadow(),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${displayNews.length} Berita',
                  style: TextStyle(
                    color: AppTheme.instance.isLight ? Colors.black : _accentColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Rajdhani',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 140,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: displayNews.length,
            itemBuilder: (context, index) {
              final item = displayNews[index];
              final image = item['image'] ?? '';
              return GestureDetector(
                onTap: () {
                  _showNewsDetail(item);
                },
                child: Container(
                  width: 300,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.instance.isLight ? const Color(0xFFF5F8FB) : _cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF0A0A0A), width: AppTheme.instance.isLight ? 3 : 2),
                    boxShadow: AppTheme.instance.isLight
                        ? const [BoxShadow(color: Color(0xFF0A0A0A), offset: Offset(4, 4), blurRadius: 0)]
                        : [BoxShadow(color: Colors.black.withOpacity(0.30), blurRadius: 12, offset: const Offset(0, 4))],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: image.isNotEmpty
                              ? Image.network(
                                  image,
                                  fit: BoxFit.cover,
                                  cacheWidth: 600,
                                  filterQuality: FilterQuality.low,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: _surfaceColor,
                                    child: Center(child: Icon(Icons.newspaper_rounded, color: _accentColor.withOpacity(0.18), size: 36)),
                                  ),
                                )
                              : Container(
                                  color: _surfaceColor,
                                  child: Center(child: Icon(Icons.newspaper_rounded, color: _accentColor.withOpacity(0.18), size: 38)),
                                ),
                        ),
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, _bgDark.withOpacity(0.92)],
                                stops: const [0.35, 1.0],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _bgDark.withOpacity(0.58),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _accentColor.withOpacity(0.18)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.open_in_new_rounded, color: _accentColor.withOpacity(0.72), size: 10),
                                const SizedBox(width: 3),
                                Text('BACA', style: TextStyle(color: Colors.white.withOpacity(0.80), fontSize: 7, fontFamily: 'Rajdhani', fontWeight: FontWeight.w900)),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 10,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item['title'] ?? 'Berita Terkini',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900, fontFamily: 'Rajdhani', letterSpacing: 0.3),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item['desc'] ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 9, fontFamily: 'Rajdhani', fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showNewsDetail(Map<String, String> news) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.instance.bg,
      isScrollControlled: true,
      builder: (context) {
        final sheetBg = _isLight ? Colors.white : _bgDark;
        final titleC = _isLight ? const Color(0xFF05050A) : _textPrimary;
        final subC = _isLight ? const Color(0xFF4B5563) : _textSecondary;
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border.all(color: _isLight ? Colors.black12 : _accentColor.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Detail Berita',
                      style: TextStyle(color: titleC, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: titleC),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          news['image'] ?? '',
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 200,
                            color: _surfaceColor,
                            child: Icon(Icons.image_not_supported, color: subC),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        news['title'] ?? 'Berita',
                        style: TextStyle(color: titleC, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sumber: ${news['source'] ?? 'Unknown'}',
                        style: TextStyle(color: subC, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        news['desc'] ?? 'Deskripsi tidak tersedia',
                        style: TextStyle(color: titleC.withOpacity(0.85), height: 1.6),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: TextButton(
                          onPressed: () {
                            final link = news['link'] ?? '#';
                            if (link != '#') {
                              launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                            decoration: BoxDecoration(
                              color: _isLight ? Colors.white : _accentColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _isLight ? Colors.black : _accentColor.withOpacity(0.3), width: _isLight ? 1.5 : 1),
                            ),
                            child: Text(
                              'Baca Selengkapnya →',
                              style: TextStyle(color: _isLight ? Colors.black : _accentColor),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  
  
  
  Widget _buildSholatCard() {
    final currentSholat = _getCurrentSholatName();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.instance.isLight ? const Color(0xFFF3F4F6) : const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(20),
          border: ComicStyle.border(2.6),
          boxShadow: ComicStyle.shadow(),
        ),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                color: Colors.transparent,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _accentColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.mosque_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                      SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "JADWAL SHOLAT",
                            style: TextStyle(
                              color: AppTheme.instance.isLight ? const Color(0xFF1A1A1A) : const Color(0xFFFFF5EB),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                              fontFamily: 'Rajdhani',
                              height: 1.15,
                            ),
                          ),
                          SizedBox(height: 2),
                          GestureDetector(
                            onTap: _showCitySelector,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  size: 13,
                                  color: AppTheme.instance.isLight
                                      ? const Color(0xFF4B5563)
                                      : const Color(0xFF89C2D9),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  _jadwalSholat?['lokasi'] ?? _selectedCityName,
                                  style: TextStyle(
                                    color: AppTheme.instance.isLight
                                        ? const Color(0xFF4B5563)
                                        : const Color(0xFF89C2D9),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.search_rounded,
                                  size: 13,
                                  color: _accentColor.withOpacity(0.85),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: _showCitySelector,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _accentColor.withOpacity(0.18),
                            _accentColor.withOpacity(0.08),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _accentColor.withOpacity(0.45),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search_rounded,
                            size: 16,
                            color: _accentColor,
                          ),
                          SizedBox(width: 5),
                          Text(
                            "WILAYAH",
                            style: TextStyle(
                              color: _accentColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      _accentColor.withOpacity(0.15),
                      _accentSoft.withOpacity(0.1),
                      _accentColor.withOpacity(0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _accentColor.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    
                    AnimatedBuilder(
                      animation: _pulseAnim,
                      builder: (_, __) {
                        final t = _pulseAnim.value;
                        return Opacity(
                          opacity: 0.35 + 0.65 * t,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [_accentColor, _accentSoft],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _accentColor.withOpacity(0.25 + 0.5 * t),
                                  blurRadius: 4 + 8 * t,
                                  spreadRadius: 0.3 * t,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Row(
                        children: [
                          Icon(Icons.timer_outlined, color: _accentSoft, size: 13),
                          const SizedBox(width: 6),
                          Expanded(
                            child: ValueListenableBuilder<String>(
                              valueListenable: _sholatCountdown,
                              builder: (_, cd, __) => Text(
                                '${_getNextSholatTime()}  $cd',
                                style: TextStyle(
                                  color: AppTheme.instance.isLight ? const Color(0xFF1A1A1A) : Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                  fontFamily: 'Rajdhani',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.green.withOpacity(0.2),
                            Colors.green.withOpacity(0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.green.withOpacity(0.5),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.withOpacity(0.3),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          
                          AnimatedBuilder(
                            animation: _pulseAnim,
                            builder: (_, __) {
                              final t = _pulseAnim.value;
                              return Opacity(
                                opacity: 0.35 + 0.65 * t,
                                child: Transform.scale(
                                  scale: 0.85 + 0.25 * t,
                                  child: Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.greenAccent.shade400,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.green.withOpacity(0.4 + 0.5 * t),
                                          blurRadius: 4 + 8 * t,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          SizedBox(width: 6),
                          Text(
                            "LIVE",
                            style: TextStyle(
                              color: Colors.green,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: [
                  _buildSholatTimeItem('Subuh', _getSholatTime('subuh'), Icons.nights_stay_rounded, _sholatPeriodColor('Subuh'), isActive: currentSholat == 'Subuh'),
                  _buildSholatTimeItem('Dzuhur', _getSholatTime('dzuhur'), Icons.wb_sunny_rounded, _sholatPeriodColor('Dzuhur'), isActive: currentSholat == 'Dzuhur'),
                  _buildSholatTimeItem('Ashar', _getSholatTime('ashar'), Icons.wb_cloudy_rounded, _sholatPeriodColor('Ashar'), isActive: currentSholat == 'Ashar'),
                  _buildSholatTimeItem('Maghrib', _getSholatTime('maghrib'), Icons.nightlight_round, _sholatPeriodColor('Maghrib'), isActive: currentSholat == 'Maghrib'),
                  _buildSholatTimeItem('Isya', _getSholatTime('isya'), Icons.bedtime_rounded, _sholatPeriodColor('Isya'), isActive: currentSholat == 'Isya'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _sholatPeriodColor(String name) {
    
    switch (name.toLowerCase()) {
      case 'subuh':
        return const Color(0xFF4FC3F7); 
      case 'dzuhur':
        return const Color(0xFFFFC107); 
      case 'ashar':
        return const Color(0xFFFF9800); 
      case 'maghrib':
        return const Color(0xFFE64A19); 
      case 'isya':
        return const Color(0xFF3949AB); 
      default:
        return const Color(0xFF2A2A35);
    }
  }

  Widget _buildSholatTimeItem(String name, String time, IconData icon, Color color, {required bool isActive}) {
    final n = name.toLowerCase();
    final isNight = n == 'isya' || n == 'maghrib';
    final isDawn = n == 'subuh';
    final activeColor = color;
    final inactiveBg = _isLight ? const Color(0xFFF0F0F0) : const Color(0xFF171717);
    final inactiveBorder = color.withOpacity(_isLight ? 0.18 : 0.14);
    final inactiveIcon = color.withOpacity(_isLight ? 0.55 : 0.42);
    final textColor = isActive
        ? Colors.white
        : (_isLight ? const Color(0xFF0A0A0A) : Colors.white.withOpacity(0.75));

    
    final List<Color> activeGradient = isDawn
        ? [activeColor.withOpacity(1.0), activeColor.withOpacity(0.75)]
        : isNight
            ? [activeColor.withOpacity(0.85), activeColor.withOpacity(0.45)]
            : [activeColor.withOpacity(0.98), activeColor.withOpacity(0.62)];

    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
        decoration: BoxDecoration(
          color: isActive ? null : (_isLight ? const Color(0xFFF5F8FB) : inactiveBg),
          gradient: isActive
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: activeGradient,
                )
              : null,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isLight
                ? const Color(0xFF0A0A0A)
                : (isActive ? activeColor.withOpacity(0.95) : inactiveBorder),
            width: _isLight ? (isActive ? 2.5 : 2) : (isActive ? 2 : 1),
          ),
          boxShadow: _isLight
              ? [BoxShadow(color: const Color(0xFF0A0A0A), blurRadius: 0, offset: Offset(isActive ? 3 : 2, isActive ? 3 : 2))]
              : (isActive
                  ? [
                      BoxShadow(
                        color: activeColor.withOpacity(isNight ? 0.28 : 0.38),
                        blurRadius: isNight ? 10 : 12,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : const []),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isActive ? Colors.white : inactiveIcon, size: 17),
            const SizedBox(height: 4),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: textColor,
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.25,
                fontFamily: 'Rajdhani',
              ),
            ),
            const SizedBox(height: 2),
            Text(
              time,
              style: TextStyle(
                color: textColor,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                fontFamily: 'Rajdhani',
                letterSpacing: 0.3,
              ),
            ),
            if (isActive) ...[
              const SizedBox(height: 4),
              Container(
                width: 22,
                height: 2,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActiveSholatTimeItem(String currentSholat) {
    
    final Map<String, Map<String, dynamic>> sholatMap = {
      'Subuh': {
        'icon': Icons.nights_stay_rounded,
        'time': _getSholatTime('subuh'),
        'color': _sholatPeriodColor('Subuh'),
      },
      'Dzuhur': {
        'icon': Icons.wb_sunny_rounded,
        'time': _getSholatTime('dzuhur'),
        'color': _sholatPeriodColor('Dzuhur'),
      },
      'Ashar': {
        'icon': Icons.wb_cloudy_rounded,
        'time': _getSholatTime('ashar'),
        'color': _sholatPeriodColor('Ashar'),
      },
      'Maghrib': {
        'icon': Icons.nightlight_round,
        'time': _getSholatTime('maghrib'),
        'color': _sholatPeriodColor('Maghrib'),
      },
      'Isya': {
        'icon': Icons.bedtime_rounded,
        'time': _getSholatTime('isya'),
        'color': _sholatPeriodColor('Isya'),
      },
    };

    
    final data = sholatMap[currentSholat];
    if (data == null) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _accentColor.withOpacity(0.3), width: 1.5),
        ),
        child: Center(
          child: Text(
            'Loading...',
            style: TextStyle(color: _textSecondary, fontSize: 12),
          ),
        ),
      );
    }

    final icon = data['icon'] as IconData;
    final time = data['time'] as String;
    final color = data['color'] as Color;
    final isNight = currentSholat.toLowerCase() == 'isya' || currentSholat.toLowerCase() == 'maghrib';
    final fg = isNight ? Colors.white.withOpacity(0.9) : Colors.white;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withOpacity(isNight ? 0.95 : 0.88),
            color.withOpacity(isNight ? 0.7 : 0.55),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.9), width: 2.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.4),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: fg, size: 32),
          const SizedBox(height: 8),
          Text(
            currentSholat,
            style: TextStyle(
              color: fg.withOpacity(0.9),
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            time,
            style: TextStyle(
              color: fg,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              fontFamily: 'Rajdhani',
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Icon(icon, color: _accentColor, size: 14),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: _isLight ? const Color(0xFF05050A) : _textPrimary,
              fontSize: 11,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_accentColor.withOpacity(0.5), Colors.transparent],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNewsCarousel() {
    if (newsList.isEmpty) {
      return Container(
        height: 160,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(20),
          border: ComicStyle.border(2.5),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.newspaper, color: _textSecondary.withOpacity(0.3), size: 32),
              const SizedBox(height: 8),
              Text("No announcements", style: TextStyle(color: _textSecondary.withOpacity(0.5), fontSize: 12)),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 220,
      child: PageView.builder(
        controller: PageController(viewportFraction: 0.88),
        itemCount: newsList.length,
        itemBuilder: (context, index) {
          final item = newsList[index];
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: _cardColor,
              border: ComicStyle.border(2.5),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 16, offset: const Offset(0, 6)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                children: [
                  if (item['image'] != null && item['image'].toString().isNotEmpty)
                    Positioned.fill(
                      child: Image.network(
                        item['image'],
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(color: _surfaceColor),
                      ),
                    )
                  else
                    Positioned.fill(child: Container(color: _surfaceColor)),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            _bgDark.withOpacity(0.6),
                            _bgDark.withOpacity(0.95),
                          ],
                          stops: const [0.3, 0.65, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _accentColor.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "${index + 1} / ${newsList.length}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 18,
                    left: 18,
                    right: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['title'] ?? "Announcement",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(color: _accentColor.withOpacity(0.4), blurRadius: 8),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item['desc'] ?? "",
                          style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.4),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  
  
  
  
  
  int _lastHadithNumber = 0;
  Future<void> _fetchHadith() async {
    if (!mounted) return;
    setState(() => _isLoadingHadith = true);
    try {
      int randomNumber;
      do {
        randomNumber = math.Random().nextInt(100) + 1;
      } while (randomNumber == _lastHadithNumber);
      _lastHadithNumber = randomNumber;
      final res = await http
          .get(Uri.parse(
              'https://api.hadith.gading.dev/books/muslim/$randomNumber'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200 && mounted) {
        final data = json.decode(res.body);
        final content = data is Map ? (data['data'] ?? data) : null;
        String indo = '';
        String arab = '';
        String num = randomNumber.toString();
        String grade = 'Sahih Muslim';
        if (content is Map) {
          if (content['contents'] is Map) {
            indo = (content['contents']['id'] ?? '').toString();
            arab = (content['contents']['arab'] ?? '').toString();
          } else if (content['text'] is Map) {
            indo = (content['text']['id'] ?? '').toString();
            arab = (content['text']['ar'] ?? content['text']['arab'] ?? '')
                .toString();
          } else {
            indo = (content['id'] ?? content['text'] ?? '').toString();
            arab = (content['arab'] ?? content['ar'] ?? '').toString();
          }
          num = (content['number'] ?? content['id'] ?? num).toString();
          grade = (content['grade'] ?? content['source'] ?? grade).toString();
        }
        if (indo.isNotEmpty) {
          setState(() {
            _hadithFull = indo;
            _hadithText =
                indo.length > 150 ? '${indo.substring(0, 150)}…' : indo;
            _hadithArab = arab;
            _hadithNumber = num;
            _hadithSource = '$grade • Ketuk buat baca lengkap';
            _isLoadingHadith = false;
          });
          return;
        }
      }
    } catch (e) {
    }
    const fallbacks = [
      {
        'n': '1',
        'a': 'إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ',
        't': 'Sesungguhnya amal itu tergantung niatnya, dan setiap orang hanya akan mendapatkan sesuai dengan apa yang diniatkannya.',
      },
      {
        'n': '2',
        'a': 'مَنْ كَانَ يُؤْمِنُ بِاللَّهِ وَالْيَوْمِ الْآخِرِ فَلْيَقُلْ خَيْرًا أَوْ لِيَصْمُتْ',
        't': 'Barangsiapa beriman kepada Allah dan hari akhir, hendaklah ia berkata baik atau diam.',
      },
      {
        'n': '3',
        'a': 'الْمُسْلِمُ مَنْ سَلِمَ الْمُسْلِمُونَ مِنْ لِسَانِهِ وَيَدِهِ',
        't': 'Muslim yang baik adalah yang kaum muslimin lain selamat dari lisan dan tangannya.',
      },
      {
        'n': '4',
        'a': 'تَبَسُّمُكَ فِي وَجْهِ أَخِيكَ صَدَقَةٌ',
        't': 'Senyummu kepada saudaramu adalah sedekah.',
      },
      {
        'n': '5',
        'a': 'لَا يَحِلُّ لِمُسْلِمٍ أَنْ يَهْجُرَ أَخَاهُ فَوْقَ ثَلَاثِ لَيَالٍ',
        't': 'Janganlah salah seorang dari kalian membenci saudaranya lebih dari tiga hari.',
      },
      {
        'n': '6',
        'a': 'إِنَّ اللَّهَ جَمِيلٌ يُحِبُّ الْجَمَالَ',
        't': 'Sesungguhnya Allah itu indah dan menyukai keindahan.',
      },
      {
        'n': '7',
        'a': 'لَيْسَ الْغِنَى عَنْ كَثْرَةِ الْعَرَضِ وَلَكِنَّ الْغِنَى غِنَى النَّفْسِ',
        't': 'Bukanlah kekayaan itu karena banyaknya harta, tetapi kekayaan adalah kaya hati.',
      },
    ];
    final i = DateTime.now().day % fallbacks.length;
    if (mounted) {
      setState(() {
        _hadithFull = fallbacks[i]['t']!;
        _hadithText = fallbacks[i]['t']!;
        _hadithArab = fallbacks[i]['a']!;
        _hadithNumber = fallbacks[i]['n']!;
        _hadithSource = 'Sahih Muslim • Ketuk buat baca lengkap';
        _isLoadingHadith = false;
      });
    }
  }

  void _showHadithFull() {
    final body = _hadithFull.isNotEmpty ? _hadithFull : _hadithText;
    final t = AppTheme.instance;
    showModalBottomSheet(
      context: context,
      backgroundColor: t.isLight ? const Color(0xFFF5F8FB) : t.card,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: t.isLight ? const Color(0xFF0A0A0A) : Colors.white24, width: t.isLight ? 2.5 : 0),
      ),
      builder: (ctx) {
        final textC = t.isLight ? const Color(0xFF0A0A0A) : Colors.white;
        final muted = t.isLight ? const Color(0xFF3F3F46) : Colors.white70;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(width: 40, height: 4, decoration: BoxDecoration(color: muted.withOpacity(0.4), borderRadius: BorderRadius.circular(4))),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.menu_book_rounded, color: Color(0xFF00DDFF), size: 20),
                  const SizedBox(width: 8),
                  Text('Muslim #$_hadithNumber', style: TextStyle(color: textC, fontWeight: FontWeight.w800, fontSize: 16)),
                ],
              ),
              const SizedBox(height: 14),
              Text(body, style: TextStyle(color: textC, fontSize: 14, height: 1.55, fontWeight: FontWeight.w600)),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(backgroundColor: const Color(0xFF1E88E5)),
                  child: const Text('Tutup', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHadithCard() {
    final isLight = AppTheme.instance.isLight;
    final cardBg = isLight ? const Color(0xFFF0F4F8) : const Color(0xFF12151C);
    final borderC = isLight ? const Color(0xFFE2E8F0) : Colors.white.withOpacity(0.08);
    final titleC = isLight ? const Color(0xFF0F172A) : Colors.white;
    final mutedC = isLight ? const Color(0xFF64748B) : Colors.white.withOpacity(0.55);
    final arab = _hadithArab.trim();
    final indo = _hadithText.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HadisPage()),
          );
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderC),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isLight ? 0.06 : 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E88E5), Color(0xFF00BCD4)],
                      ),
                    ),
                    child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hadist hari ini',
                          style: TextStyle(
                            color: titleC,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isLoadingHadith
                              ? 'Sahih Muslim · Loading...'
                              : (_hadithSource.isNotEmpty
                                  ? _hadithSource
                                  : 'Sahih Muslim · Ketuk buat baca lengkap'),
                          style: TextStyle(color: mutedC, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                decoration: BoxDecoration(
                  color: isLight ? Colors.white : const Color(0xFF0A0C12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderC),
                ),
                child: _isLoadingHadith
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF00DDFF),
                            ),
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          if (arab.isNotEmpty) ...[
                            Text(
                              arab,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                color: titleC,
                                fontSize: 18,
                                height: 1.7,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'serif',
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              height: 1,
                              width: 48,
                              color: const Color(0xFF1E88E5).withOpacity(0.35),
                            ),
                            const SizedBox(height: 12),
                          ],
                          Text(
                            indo.isNotEmpty ? indo : 'Sempatkan waktumu membaca 1 hadis',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isLight
                                  ? const Color(0xFF334155)
                                  : Colors.white.withOpacity(0.88),
                              fontSize: 13.5,
                              height: 1.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E88E5).withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  _hadithNumber.isEmpty
                                      ? 'Muslim'
                                      : 'Muslim #$_hadithNumber',
                                  style: const TextStyle(
                                    color: Color(0xFF64B5F6),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                'Baca lengkap →',
                                style: TextStyle(
                                  color: mutedC,
                                  fontSize: 11.5,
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
    );
  }

  Widget _buildConnectTeamCard() {
    // DAZXNELTRAZ V3 TEAM — 2 kartu: Developer + Pemilik (style core crew)
    final members = [
      {
        'name': 'danzvr21',
        'role': 'Pengembang',
        'badge': 'DEVELOPER',
        'handle': '@dazxneltraz12',
        'url': 'https://t.me/dazxneltraz12',
        'icon': Icons.code_rounded,
        'color': const Color(0xFFE11D48), // merah
        'badgeBorder': const Color(0xFFE11D48),
      },
      {
        'name': 'danzvr21',
        'role': 'Pemilik',
        'badge': 'FOUNDER',
        'handle': '@dazxneltraz12',
        'url': 'https://t.me/dazxneltraz12',
        'icon': Icons.workspace_premium_rounded,
        'color': const Color(0xFFEAB308), // kuning
        'badgeBorder': const Color(0xFFEAB308),
      },
    ];

    final isLight = AppTheme.instance.isLight;
    final panelBg = isLight ? const Color(0xFFF5F8FB) : const Color(0xFF14121C);
    final cardBg = isLight ? Colors.white : const Color(0xFF1C1826);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
        decoration: BoxDecoration(
          color: panelBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isLight ? const Color(0xFFE2E8F0) : Colors.white.withOpacity(0.08),
          ),
        ),
        child: Column(
          children: [
            // Badge header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: isLight ? const Color(0xFF1E1B4B) : const Color(0xFF2A2150),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome, size: 14, color: const Color(0xFFFBBF24)),
                  const SizedBox(width: 6),
                  Text(
                    'DAZXNELTRAZ V3 TEAM',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.95),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: members.map((m) {
                final c = m['color'] as Color;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () async {
                          final uri = Uri.parse(m['url'] as String);
                          try {
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          } catch (_) {}
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(10, 16, 10, 12),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: c.withOpacity(0.25)),
                            boxShadow: [
                              BoxShadow(
                                color: c.withOpacity(0.12),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: c,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(m['icon'] as IconData, color: Colors.white, size: 24),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                m['role'] as String,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isLight ? const Color(0xFF0F172A) : Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                m['handle'] as String,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isLight
                                      ? const Color(0xFF64748B)
                                      : Colors.white.withOpacity(0.55),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: c, width: 1.4),
                                ),
                                child: Text(
                                  m['badge'] as String,
                                  style: TextStyle(
                                    color: c,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOtaxQuickActions() {
    final actions = <Map<String, dynamic>>[
      {
        'title': 'Manage Bug Sender',
        'sub': 'Pasang & atur sender',
        'icon': Icons.bug_report_rounded,
        'colors': [const Color(0xFF00DDFF), const Color(0xFF8000FF)],
        'onTap': () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BugSenderPage(sessionKey: sessionKey, username: username, role: role),
            ),
          );
        },
      },
      {
        'title': "Al-QUR'AN",
        'sub': 'Al-Quran lengkap + terjemahan',
        'icon': Icons.menu_book_rounded,
        'colors': [const Color(0xFF43A047), const Color(0xFF66BB6A)],
        'onTap': () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => AlQuranPage()));
        },
      },
      {
        'title': 'Ruang chat',
        'sub': 'Ngobrol bareng semua user',
        'icon': Icons.chat_bubble_rounded,
        'colors': [const Color(0xFF00DDFF), const Color(0xFF8000FF)],
        'onTap': () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatGlobalPage(sessionKey: sessionKey, username: username, role: role),
            ),
          );
        },
      },
      {
        'title': 'Crash',
        'sub': 'Modul crash WhatsApp',
        'icon': Icons.chat_rounded,
        'colors': [const Color(0xFF25D366), const Color(0xFF128C7E)],
        'onTap': () => _onBottomNavTapped(1),
      },
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    border: ComicStyle.border(2.5),
                    boxShadow: ComicStyle.shadow(),
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      colors: [AppTheme.instance.accent, AppTheme.instance.accent],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Icon(Icons.bolt_rounded, color: AppTheme.instance.iconOnAccent, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('QUICK ACCES',
                          style: TextStyle(
                            color: _textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                            fontFamily: 'Rajdhani',
                          )),
                      const SizedBox(height: 3),
                      Text('Beberapa menu tambahan', style: TextStyle(color: _textSecondary, fontSize: 11)),
                    ],
                  ),
                ),
                
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppTheme.instance.isComic3d
                        ? const Color(0xFFE8EEF3)
                        : Colors.black.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.instance.isComic3d
                          ? const Color(0xFF0A0A0A)
                          : Colors.white.withOpacity(0.12),
                      width: AppTheme.instance.isComic3d ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _qaModeChip(
                        icon: Icons.grid_view_rounded,
                        label: 'GRID',
                        active: _qaGridMode,
                        onTap: () => setState(() => _qaGridMode = true),
                      ),
                      const SizedBox(width: 3),
                      _qaModeChip(
                        icon: Icons.view_carousel_rounded,
                        label: 'SLIDE',
                        active: !_qaGridMode,
                        onTap: () => setState(() => _qaGridMode = false),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_qaGridMode)
            _buildQaGrid(actions)
          else
          CarouselSlider.builder(
            itemCount: actions.length,
            options: CarouselOptions(
              height: 195,
              viewportFraction: 0.82,
              enlargeCenterPage: true,
              enlargeFactor: 0.22,
              enlargeStrategy: CenterPageEnlargeStrategy.scale,
              padEnds: true,
              enableInfiniteScroll: true,
              autoPlay: true,
              autoPlayInterval: const Duration(seconds: 5),
              autoPlayAnimationDuration: const Duration(milliseconds: 900),
              autoPlayCurve: Curves.easeInOutCubic,
              scrollPhysics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              pageSnapping: true,
              pauseAutoPlayOnTouch: true,
              pauseAutoPlayOnManualNavigate: true,
              onPageChanged: (i, _) {
                if (mounted) setState(() => _quickActionPage = i);
              },
            ),
            itemBuilder: (context, index, realIndex) {
              final a = actions[index];
              final title = a['title'] as String? ?? '';
              final isCenter = index == _quickActionPage;
              Color cardBg;
              IconData mainIcon;
              // Warna isi kartu (hijau/cyan/dll) + frame Cyber HUD
              if (title == 'Manage Bug Sender') {
                cardBg = const Color(0xFF00DDFF); // cyan
                mainIcon = Icons.bug_report_rounded;
              } else if (title == "Al-QUR'AN") {
                cardBg = const Color(0xFF43A047); // hijau
                mainIcon = Icons.menu_book_rounded;
              } else if (title == 'Ruang chat') {
                cardBg = const Color(0xFFFF0090); // pink
                mainIcon = Icons.chat_bubble_rounded;
              } else if (title == 'Crash') {
                cardBg = const Color(0xFF25D366); // hijau WA
                mainIcon = Icons.chat_rounded;
              } else {
                cardBg = const Color(0xFF8800FF); // violet
                mainIcon = a['icon'] as IconData;
              }
              return GestureDetector(
                onTap: a['onTap'] as void Function(),
                child: Container(
                  width: double.infinity,
                  margin: EdgeInsets.symmetric(
                    vertical: isCenter ? 4 : 14,
                    horizontal: 6,
                  ),
                  // Cyber HUD: frame di luar, isi di-clip biar tidak keluar dari sudut HUD
                  child: CustomPaint(
                    painter: _CyberHudFramePainter(color: cardBg, style: 2),
                    child: ClipPath(
                      clipper: const _CyberHudClipper(style: 2),
                      child: Container(
                        margin: const EdgeInsets.all(2.5),
                        color: cardBg,
                        child: Stack(
                      children: [
                        Positioned(
                          right: -18,
                          bottom: -22,
                          child: Opacity(
                            opacity: 0.18,
                            child: title == 'Crash'
                                ? const Icon(Icons.send_rounded,
                                    size: 120,
                                    color: Colors.white,
                                  )
                                : Icon(
                                    mainIcon,
                                    size: 120,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                        
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                          child: Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.25),
                                    width: 1.5,
                                  ),
                                ),
                                child: Center(
                                  child: title == 'Crash'
                                      ? const Icon(Icons.send_rounded,
                                          color: Colors.white,
                                          size: 26,
                                        )
                                      : Icon(mainIcon,
                                          color: Colors.white, size: 28),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      a['sub'] as String,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.88),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Text(
                                  'Tap →',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                        ), // Stack
                      ), // Container color
                    ), // ClipPath
                  ), // CustomPaint
                ), // outer Container
              ); // GestureDetector
            },
          ),
          if (!_qaGridMode) ...[
          const SizedBox(height: 10),
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, __) {
              final t = _pulseAnim.value;
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(actions.length, (i) {
                  final active = i == _quickActionPage;
                  final col = active
                      ? AppTheme.instance.accent.withOpacity(0.45 + 0.55 * t)
                      : Colors.white24;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: col,
                      boxShadow: active
                          ? [BoxShadow(color: AppTheme.instance.accent.withOpacity(0.3 + 0.4 * t), blurRadius: 4 + 4 * t)]
                          : null,
                    ),
                  );
                }),
              );
            },
          ),
          ], 
        ],
      ),
    );
  }

  Widget _qaModeChip({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFFFC107) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 13,
                color: active ? Colors.black : Colors.white54),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.black : Colors.white54,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                fontFamily: 'Rajdhani',
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQaGrid(List<Map<String, dynamic>> actions) {
    Color cardBg(String title) {
      if (title == 'Manage Bug Sender') return const Color(0xFF00DDFF);
      if (title == "Al-QUR'AN") return const Color(0xFF43A047);
      if (title == 'Ruang chat') return const Color(0xFFFF0090);
      if (title == 'Crash') return const Color(0xFF25D366);
      return const Color(0xFF8800FF);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: actions.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.35,
        ),
        itemBuilder: (context, index) {
          final a = actions[index];
          final title = a['title'] as String? ?? '';
          final bg = cardBg(title);
          final icon = a['icon'] as IconData;
          final comic = AppTheme.instance.isComic3d;
          final body = Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: bg.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: bg.withOpacity(0.55), width: 1.2),
                      ),
                      child: Icon(icon, color: Colors.white, size: 18),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: bg.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: bg.withOpacity(0.4), width: 1),
                      ),
                      child: Text(
                        title.split(' ').first.toUpperCase(),
                        style: TextStyle(
                          color: bg,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Rajdhani',
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'Rajdhani',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  a['sub'] as String? ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 10,
                    fontFamily: 'Rajdhani',
                  ),
                ),
              ],
            ),
          );

          if (comic) {
            return GestureDetector(
              onTap: a['onTap'] as void Function(),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFF000000), offset: Offset(4, 4), blurRadius: 0),
                  ],
                ),
                child: body,
              ),
            );
          }

          return GestureDetector(
            onTap: a['onTap'] as void Function(),
            child: CustomPaint(
              painter: _CyberHudFramePainter(color: bg, style: 1),
              child: Container(
                margin: const EdgeInsets.all(2.5),
                color: bg, // isi warna (hijau/cyan/pink)
                child: ClipPath(
                  clipper: const _CyberHudClipper(style: 1),
                  child: body,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  
  
  
  Widget _buildChatFeatureRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _buildChatFeatureCard(
              icon: Icons.mark_chat_unread_rounded,
              badge: 'Private',
              title: 'Chat Private',
              subtitle: 'Chat antar user',
              color: const Color(0xFFFF0090), // Vivid Pink
              unread: _privateUnreadTotal,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatPrivatePage(
                      sessionKey: sessionKey,
                      username: username,
                      role: role,
                    ),
                  ),
                ).then((_) => _loadPrivateUnreadBadge());
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildChatFeatureCard(
              icon: Icons.mark_chat_unread_rounded,
              badge: 'Global',
              title: 'Chat Global',
              subtitle: 'Chat semua user',
              color: const Color(0xFF00DDFF), // Cyan
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatGlobalPage(
                      sessionKey: sessionKey,
                      username: username,
                      role: role,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatFeatureCard({
    required IconData icon,
    required String badge,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    int unread = 0,
  }) {
    final comic = AppTheme.instance.isComic3d;
    final inner = Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 108),
      margin: EdgeInsets.all(comic ? 0 : 3),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: comic ? const Color(0xFF0A0A0A) : color.withOpacity(0.6),
                    width: comic ? 2 : 1,
                  ),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: color.withOpacity(0.5)),
                          ),
                          child: Text(
                            badge.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: color,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              fontFamily: 'Rajdhani',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: comic ? const Color(0xFF0A0A0A) : Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              fontFamily: 'Rajdhani',
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: comic
                  ? const Color(0xFF4B5563)
                  : Colors.white.withOpacity(0.68),
              fontSize: 11,
              fontFamily: 'Rajdhani',
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ],
      ),
    );

    final framed = comic
        ? Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
              boxShadow: const [
                BoxShadow(color: Color(0xFF000000), offset: Offset(4, 4), blurRadius: 0),
              ],
            ),
            child: inner,
          )
        : CustomPaint(
            painter: _CyberHudFramePainter(color: color, style: 2),
            child: inner,
          );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(comic ? 14 : 4),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          framed,
          if (unread > 0)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF25D366),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color, width: 1.2),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF25D366).withOpacity(0.45), blurRadius: 8),
                  ],
                ),
                child: Text(
                  unread > 99 ? '99+' : '$unread',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
            ),
        ],
      ),
    );
  }

  
  
  Widget _buildActionGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _buildActionButton(
              icon: Icons.send_rounded,
              label: "JOIN CHANNEL",
              sublabel: "Channel information",
              onTap: () => _openUrl("https://t.me/dazxneltraz12"),
              color: const Color(0xFF00DDFF),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: _buildActionButton(
              icon: Icons.bug_report_rounded,
              label: "BUG SENDER",
              sublabel: "Pairing sender",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BugSenderPage(
                      sessionKey: sessionKey,
                      username: username,
                      role: role,
                    ),
                  ),
                );
              },
              color: _accentColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required String sublabel,
    required VoidCallback onTap,
    required Color color,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black, width: 2.5),
          boxShadow: [
            const BoxShadow(color: Colors.black, blurRadius: 0, offset: Offset(4, 4)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sublabel,
                    style: TextStyle(color: _textSecondary, fontSize: 9),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 10, color: color.withOpacity(0.6)),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterNote() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        decoration: BoxDecoration(
          color: _surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: ComicStyle.border(2.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shield_moon_rounded, color: _accentColor.withOpacity(0.5), size: 12),
            const SizedBox(width: 8),
            Text(
              "GACOR •  TERUPDATE  •  STABIL",
              style: TextStyle(
                color: _textSecondary.withOpacity(0.4),
                fontSize: 8,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception("Could not launch $uri");
    }
  }

  
  
  

  void _startTitleTypewriter() {
    
    _titleTimer?.cancel();
    _titleText = 'Dazxneltraz V3';
  }

  void _showThemePicker() {
    final t = AppTheme.instance;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return ListenableBuilder(
          listenable: t,
          builder: (_, __) {
            return Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              decoration: t.neoBox(color: t.card, radius: 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TEMA WARNA',
                    style: TextStyle(
                      color: t.textPrimary,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ubah tampilan)',
                    style: TextStyle(color: t.textSecondary, fontSize: 11),
                  ),
                  const SizedBox(height: 16),
                  ...List.generate(AppTheme.themes.length, (i) {
                    final th = AppTheme.themes[i];
                    final selected = t.index == i;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GestureDetector(
                        onTap: () async {
                          await t.setIndex(i);
                          if (mounted) setState(() {});
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Container(
                          height: 56,
                          decoration: BoxDecoration(
                            color: th.bg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected ? th.accent : th.border,
                              width: selected ? 3.5 : 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: th.border,
                                offset: selected ? const Offset(2, 2) : const Offset(4, 4),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 12),
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: th.accent,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: th.border, width: 2.5),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      th.name.toUpperCase(),
                                      style: TextStyle(
                                        color: th.textPrimary,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    Text(
                                      i == 0 ? 'Hitam + Oranye' : 'Latar penuh ${th.name.toLowerCase()}',
                                      style: TextStyle(
                                        color: th.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (selected)
                                Padding(
                                  padding: const EdgeInsets.only(right: 14),
                                  child: Icon(Icons.check_circle, color: th.accent, size: 24),
                                )
                              else
                                const SizedBox(width: 14),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: t.card,
                        foregroundColor: t.textPrimary,
                        elevation: 0,
                        side: BorderSide(color: t.border, width: 2.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () async {
                        await t.resetDefault();
                        if (mounted) setState(() {});
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('KEMBALI KE DEFAULT', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFloatingTopBar() {
    final t = AppTheme.instance;
    final comic = t.isComic3d;
    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
          child: SizedBox(
            height: 48,
            child: Row(
              children: [
                // Kiri: menu — cyber HUD pink
                Builder(
                  builder: (context) => GestureDetector(
                    onTap: () => Scaffold.of(context).openDrawer(),
                    child: comic
                        ? Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFF0A0A0A), width: 2.2),
                              boxShadow: const [
                                BoxShadow(color: Color(0xFF000000), offset: Offset(3, 3), blurRadius: 0),
                              ],
                            ),
                            child: const Icon(Icons.menu_rounded, color: Color(0xFF0A0A0A), size: 22),
                          )
                        : SizedBox(
                            width: 42,
                            height: 42,
                            child: CustomPaint(
                              painter: const _CyberHudFramePainter(
                                color: Color(0xFFFF0090),
                                style: 1,
                              ),
                              child: Container(
                                margin: const EdgeInsets.all(2.5),
                                color: const Color(0xFF0A0A1A),
                                child: const Icon(Icons.menu_rounded, color: Colors.white, size: 20),
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 8),
                // Tengah: banner foto + teks DAZXNELTRAZ V3 APPS
                Expanded(
                  child: Container(
                    height: 42,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: comic ? const Color(0xFF0A0A0A) : Colors.white.withOpacity(0.15),
                        width: comic ? 2 : 1,
                      ),
                      boxShadow: comic
                          ? const [
                              BoxShadow(color: Color(0xFF000000), offset: Offset(3, 3), blurRadius: 0),
                            ]
                          : [
                              BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 2)),
                            ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(comic ? 20 : 21),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/images/appbar_banner.jpg',
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            errorBuilder: (_, __, ___) => Container(
                              color: comic ? const Color(0xFFE0F2FE) : const Color(0xFF1A1A2E),
                            ),
                          ),
                          Container(
                            color: Colors.black.withOpacity(0.28),
                          ),
                          const Center(
                            child: Text(
                              'DAZXNELTRAZ V3 APPS',
                              maxLines: 1,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                letterSpacing: 1.4,
                                fontFamily: 'Rajdhani',
                                shadows: [
                                  Shadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 1)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Kanan: CUACA — cyber HUD pink
                GestureDetector(
                  onTap: _showWeatherDetail,
                  onLongPress: _showWeatherCitySelector,
                  child: comic
                      ? Container(
                          height: 42,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF0A0A0A), width: 2.2),
                            boxShadow: const [
                              BoxShadow(color: Color(0xFF000000), offset: Offset(3, 3), blurRadius: 0),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _weatherMaterialIconWidget(
                                (_weatherData?['code'] is int) ? _weatherData!['code'] as int : 0,
                                size: 18,
                                night: _isNightNow(),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _weatherData != null
                                    ? '${(_weatherData!['temp'] as num?)?.toStringAsFixed(0) ?? '--'}°'
                                    : (_isWeatherLoading ? '…' : '--°'),
                                style: const TextStyle(
                                  color: Color(0xFF0A0A0A),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'Rajdhani',
                                ),
                              ),
                            ],
                          ),
                        )
                      : SizedBox(
                          height: 42,
                          child: CustomPaint(
                            painter: const _CyberHudFramePainter(
                              color: Color(0xFFFF0090),
                              style: 1,
                            ),
                            child: Container(
                              margin: const EdgeInsets.all(2.5),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              color: const Color(0xFF0A0A1A),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _weatherMaterialIconWidget(
                                    (_weatherData?['code'] is int) ? _weatherData!['code'] as int : 0,
                                    size: 18,
                                    night: _isNightNow(),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _weatherData != null
                                        ? '${(_weatherData!['temp'] as num?)?.toStringAsFixed(0) ?? '--'}°'
                                        : (_isWeatherLoading ? '…' : '--°'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'Rajdhani',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _neoIconBtn({required IconData icon, required Color color, required VoidCallback onTap}) {
    final neo = AppTheme.instance;
    final comic = neo.isComic3d;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: comic
              ? Colors.white
              : (neo.isLight ? neo.surface : const Color(0xFF141820)),
          borderRadius: BorderRadius.circular(12),
          // tanpa border cyan/biru di appbar
          border: Border.all(
            color: comic
                ? const Color(0xFF0A0A0A)
                : (neo.isLight ? const Color(0xFF0A0A0A) : const Color(0xFF1E1E2A)),
            width: comic ? 2.2 : 1.0,
          ),
          boxShadow: comic
              ? const [
                  BoxShadow(color: Color(0xFF000000), offset: Offset(4, 4), blurRadius: 0),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.18),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }

  Widget _buildAppBarAction(IconData icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: AppTheme.instance.textPrimary, size: 20),
        ),
      ),
    );
  }

  
  
  
  // Warna floating circle
  static const _navColors = <Color>[
    Color(0xFFE11D48),
    Color(0xFF22C55E),
    Color(0xFF0080FF),
    Color(0xFFF59E0B),
  ];
  static const _navColorsDeep = <Color>[
    Color(0xFFBE123C),
    Color(0xFF16A34A),
    Color(0xFF2563EB),
    Color(0xFFD97706),
  ];
  // warna icon per tab — campuran modern (bukan 1 warna doang)
  static const _navIconColors = <Color>[
    Color(0xFFFF6B8A), // beranda soft red
    Color(0xFF25D366), // WhatsApp green
    Color(0xFF60A5FA), // rules blue
    Color(0xFFFBBF24), // tools amber
  ];

  Widget _buildBottomNav() {
    final items = <({IconData icon, String label, bool isFa})>[
      (icon: Icons.home_rounded, label: 'Beranda', isFa: false),
      (icon: Icons.chat_rounded, label: 'wa menu', isFa: true), // isFa → render FontAwesomeIcons.whatsapp
      (icon: Icons.info_rounded, label: 'rules', isFa: false),
      (icon: Icons.build_rounded, label: 'Tools', isFa: false),
    ];

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.only(left: 18, right: 18, bottom: bottomInset + 12),
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutQuart,
        tween: Tween<double>(
          begin: _navAnimIndex,
          end: _bottomNavIndex.clamp(0, 3).toDouble(),
        ),
        onEnd: () {
          _navAnimIndex = _bottomNavIndex.clamp(0, 3).toDouble();
        },
        builder: (context, animIndex, _) {
          final fi = animIndex.floor().clamp(0, 3);
          final ci = animIndex.ceil().clamp(0, 3);
          final frac = animIndex - fi;
          final activeColor =
              Color.lerp(_navColors[fi], _navColors[ci], frac)!;
          final deepColor =
              Color.lerp(_navColorsDeep[fi], _navColorsDeep[ci], frac)!;
          final iconIdx = (animIndex + 0.5).floor().clamp(0, 3);

          const barH = 58.0;
          const topGap = 30.0;
          const circleR = 27.0;

          return SizedBox(
            height: barH + topGap,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final itemW = w / 4;
                final cx = itemW * animIndex + itemW / 2;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: barH,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragEnd: (d) {
                          final v = d.primaryVelocity ?? 0;
                          if (v < -320 && _bottomNavIndex < 3) {
                            _onBottomNavTapped(_bottomNavIndex + 1);
                          } else if (v > 320 && _bottomNavIndex > 0) {
                            _onBottomNavTapped(_bottomNavIndex - 1);
                          }
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(30),
                          clipBehavior: Clip.antiAlias,
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(30),
                                color: const Color(0x99101824),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.08),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: List.generate(4, (i) {
                                  final near = (animIndex - i).abs() < 0.4;
                                  final it = items[i];
                                  return Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => _onBottomNavTapped(i),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          SizedBox(
                                            height: 22,
                                            child: near
                                                ? const SizedBox.shrink()
                                                : (i == 1
                                                    ? FaIcon(
                                                        FontAwesomeIcons.whatsapp,
                                                        size: 18,
                                                        color: Colors.white.withOpacity(0.55),
                                                      )
                                                    : Icon(
                                                        it.icon,
                                                        size: 22,
                                                        color: Colors.white.withOpacity(0.55),
                                                      )),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            it.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              // hanya buletan yang berwarna — teks netral
                                              color: near
                                                  ? Colors.white.withOpacity(0.95)
                                                  : Colors.white.withOpacity(0.55),
                                              fontSize: 10,
                                              fontWeight: near
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: cx - circleR,
                      bottom: barH - circleR * 0.48,
                      child: GestureDetector(
                        onTap: () => _onBottomNavTapped(iconIdx),
                        child: Container(
                          width: circleR * 2,
                          height: circleR * 2,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [activeColor, deepColor],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: activeColor.withOpacity(0.50),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                            border: Border.all(
                              color: Colors.white.withOpacity(0.22),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: items[iconIdx].isFa
                                ? const FaIcon(
                                    FontAwesomeIcons.whatsapp,
                                    size: 22,
                                    color: Colors.white,
                                  )
                                : Icon(
                                    items[iconIdx].icon,
                                    size: 26,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildNotchNavItem({
    required int index,
    required IconData icon,
    required String label,
    required Color activeColor,
    bool isFa = false,
  }) {
    final selected = _bottomNavIndex == index;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onBottomNavTapped(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              transform: Matrix4.translationValues(0, selected ? -18 : 0, 0),
              width: selected ? 48 : 36,
              height: selected ? 48 : 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                
                color: isFa
                    ? (selected ? const Color(0xFF25D366) : (AppTheme.instance.isLight ? Colors.white : Colors.black.withOpacity(0.55)))
                    : (selected
                        ? Colors.black
                        : (AppTheme.instance.isLight ? Colors.white : Colors.black.withOpacity(0.35))),
                border: Border.all(
                  color: Colors.black,
                  width: selected ? 2.5 : 2.0,
                ),
                boxShadow: selected && !isFa
                    ? [
                        BoxShadow(
                          color: activeColor.withOpacity(0.45),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : (selected && isFa
                        ? [
                            BoxShadow(
                              color: const Color(0xFF25D366).withOpacity(0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : (AppTheme.instance.isLight
                            ? const [BoxShadow(color: Colors.black26, offset: Offset(1, 1), blurRadius: 2)]
                            : null)),
              ),
              child: Icon(
                icon,
                size: selected ? 24 : 20,
                color: selected
                    ? Colors.white
                    : (AppTheme.instance.isLight ? Colors.black87 : Colors.white.withOpacity(0.85)),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppTheme.instance.isLight
                    ? (selected ? Colors.black : Colors.black54)
                    : (selected ? Colors.white : Colors.white.withOpacity(0.75)),
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                shadows: AppTheme.instance.isLight
                    ? null
                    : const [Shadow(color: Colors.black87, blurRadius: 4, offset: Offset(0, 1))],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCyberNavItem({
    required int index,
    required IconData icon,
    required String label,
    bool isCenter = false,
  }) {
    final selected = _bottomNavIndex == index;
    final accentColor = isCenter ? const Color(0xFF43F0A4) : const Color(0xFF00A884);
    final iconSize = isCenter ? 30.0 : 21.0;
    final bubbleSize = isCenter ? 66.0 : 52.0;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onBottomNavTapped(index),
        child: Transform.translate(
          offset: Offset(0, isCenter ? -16 : 0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: selected || isCenter ? bubbleSize : 36,
                height: selected || isCenter ? bubbleSize : 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected || isCenter
                      ? accentColor.withOpacity(isCenter ? 0.28 : 0.18)
                      : Colors.transparent,
                  border: selected || isCenter
                      ? Border.all(
                          color: accentColor.withOpacity(isCenter ? 0.9 : 0.24),
                          width: isCenter ? 2.2 : 1,
                        )
                      : null,
                  boxShadow: selected || isCenter
                      ? [
                          BoxShadow(
                            color: accentColor.withOpacity(isCenter ? 0.55 : 0.2),
                            blurRadius: isCenter ? 26 : 16,
                            
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  icon,
                  color: selected || isCenter ? AppTheme.instance.textPrimary : AppTheme.instance.textPrimary.withOpacity(0.6),
                  size: iconSize,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: selected || isCenter ? AppTheme.instance.textPrimary : AppTheme.instance.textPrimary.withOpacity(0.55),
                  fontSize: 10,
                  fontWeight: selected || isCenter ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _wallpaperLayer() {
    if (_bottomNavIndex != 0) return const SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(child: _dashWallpaperImage()),
    );
  }

  Widget _dashWallpaperImage() {
    final comic = AppTheme.instance.isComic3d;
    final wm = WallpaperManager.instance;
    final mode = wm.modeOf(WallpaperTarget.dashboard);
    final path = wm.pathOf(WallpaperTarget.dashboard);
    final url = wm.urlOf(WallpaperTarget.dashboard);
    // Custom user wallpaper tetap dipakai di semua tema
    if (mode == 'file' && path != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.file(File(path), fit: BoxFit.cover, alignment: Alignment.center,
              filterQuality: FilterQuality.high, gaplessPlayback: true,
              width: double.infinity, height: double.infinity,
              errorBuilder: (_, __, ___) => comic ? _defaultComicBg() : _defaultCyberBg()),
          Container(
            color: comic
                ? Colors.white.withOpacity(0.35)
                : const Color(0xFF0A0A1A).withOpacity(0.45),
          ),
        ],
      );
    }
    if (mode == 'url' && url != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.network(url, fit: BoxFit.cover, alignment: Alignment.center,
              filterQuality: FilterQuality.high, width: double.infinity, height: double.infinity,
              errorBuilder: (_, __, ___) => comic ? _defaultComicBg() : _defaultCyberBg()),
          Container(
            color: comic
                ? Colors.white.withOpacity(0.35)
                : const Color(0xFF0A0A1A).withOpacity(0.45),
          ),
        ],
      );
    }
    // Default: Comic 3D → soft light; Original → cyber bg
    if (comic) return _defaultComicBg();
    return _defaultCyberBg();
  }

  Widget _defaultComicBg() {
    // Comic Soft light — tanpa cyber image
    return const ColoredBox(color: Color(0xFFF5F8FB));
  }

  Widget _defaultCyberBg() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/dashboard_bg_cyber.jpg',
          fit: BoxFit.cover,
          alignment: Alignment.center,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0A0A1A)),
        ),
        Container(color: const Color(0xFF0A0A1A).withOpacity(0.55)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final neo = AppTheme.instance;
    final isLight = neo.isLight;
    // selalu ada bg cyber di beranda (default / custom)
    final hasDashWp = _bottomNavIndex == 0;
    final bgColor = neo.isComic3d ? const Color(0xFFF5F8FB) : neo.bg;
    
    // transparan supaya di bawah navbar tembus ke konten (tanpa strip hitam full)
    final scaffoldBg = Colors.transparent;

    // Status bar selalu transparan — wallpaper full, tanpa strip hitam
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: (neo.isComic3d && isLight) ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: PopScope(
        canPop: _bottomNavIndex == 0,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (_bottomNavIndex != 0) {
            _onBottomNavTapped(0);
          }
        },
        child: Scaffold(
          backgroundColor: scaffoldBg,
          extendBodyBehindAppBar: true, // full wallpaper ke status bar
          extendBody: true,
          appBar: null,
          drawer: _buildDrawer(),
          body: Stack(
            fit: StackFit.expand,
            children: [
              // BG full-screen — comic 3d tetap light, jangan flash gelap pas WA menu
              Positioned.fill(
                child: ColoredBox(
                  color: (_bottomNavIndex == 1 && !neo.isComic3d)
                      ? const Color(0xFF05050A)
                      : bgColor,
                ),
              ),
              _wallpaperLayer(),
              
              
              // Sparkle hanya di Original (gelap); Comic 3D biar bersih putih
              // density rendah + RepaintBoundary = hemat GPU saat scroll
              if (_bottomNavIndex == 0 && !neo.isComic3d)
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _SparkleDotsPainter(
                          seed: 11,
                          density: 45,
                        ),
                      ),
                    ),
                  ),
                ),
              
              Positioned.fill(
                child: SafeArea(
                  // top false = wallpaper full sampai status bar (tanpa strip hitam)
                  top: false,
                  bottom: false,
                  child: _onCreatePage || _onHomePage
                      ? Padding(
                          padding: EdgeInsets.zero,
                          child: _selectedPage,
                        )
                      : IndexedStack(
                          // IndexedStack = tab tetap hidup, switch WA menu langsung halus (no blank/patah)
                          index: _bottomNavIndex.clamp(0, 3),
                          sizing: StackFit.expand,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 56, bottom: 0),
                              child: _safeDashboardContent(),
                            ),
                            // WA menu — pre-cached, reveal skip saat embedded
                            (_cachedCarousel ?? const SizedBox.shrink()),
                            (_cachedInfo ?? const SizedBox.shrink()),
                            (_cachedTools ?? const SizedBox.shrink()),
                          ],
                        ),
                ),
              ),
              
              if (_bottomNavIndex == 0 && !_onCreatePage)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _buildFloatingTopBar(),
                ),
              
              // Navbar tampil di Dashboard/Crash/Rules/Tools
              // Disembunyikan di create akun & home page (AttackPage)
              if (!_onCreatePage && !_onHomePage)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _buildBottomNav(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  
  Widget _safeDashboardContent() {
    try {
      final c = _buildDashboardContent();
      return Column(
        children: [
          Container(
            color: Colors.red,
            width: double.infinity,
            padding: const EdgeInsets.all(4),
            child: Text(
              'DBG HOME: news=${newsList.length} bottom=${_bottomNavIndex} onHome=$_onHomePage',
              style: const TextStyle(color: Colors.white, fontSize: 10),
            ),
          ),
          Expanded(child: c),
        ],
      );
    } catch (e, st) {
      debugPrint('Dashboard content error: $e\n$st');
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 40),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black, width: 2.5),
            ),
            child: Text(
              'Dashboard error:\n$e',
              style: const TextStyle(color: Colors.black, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _profileVideoController;
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.resumed) {
      c.play();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      
      
    }
  }

  void _onThemeChanged() {
    if (!mounted) return;
    setState(() {
      // rebuild konten dashboard biar Comic 3D / Original langsung ikut
      if (_bottomNavIndex == 0) {
        _selectedPage = _buildDashboardContent();
      }
    });
  }

  @override
  void dispose() {
    AppTheme.instance.removeListener(_onThemeChanged);
    _pasarBgTimer?.cancel();
    _clockTimer?.cancel();
    _sholatTimer?.cancel();
    _poweredByTimer?.cancel();
    _animeScrollTimer?.cancel();
    _batterySub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    try {
      channel.sink.close(status.goingAway);
    } catch (e) {}
    _controller.dispose();
    _pulseController.dispose();
    _musicSpinController.dispose();
    _blackholeController.dispose();
    _searchCityController.dispose();
    _animeScrollController.dispose();
    _clockTime.dispose();
    _sholatCountdown.dispose();
    if (_profileVideoController != null) {
      try {
        _profileVideoController!.pause();
        _profileVideoController!.dispose();
      } catch (e) {}
      _profileVideoController = null;
    }
    if (_operatorVideoController != null) {
      try {
        _operatorVideoController!.pause();
        _operatorVideoController!.dispose();
      } catch (e) {}
      _operatorVideoController = null;
    }
    super.dispose();
  }
}

/// Cyber HUD frame (mirip foto frame sci-fi cyan)
class _CyberHudFramePainter extends CustomPainter {
  final Color color;
  final int style; // 1 = mod kecil, 2 = video besar
  const _CyberHudFramePainter({required this.color, this.style = 1});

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

    // fill gelap semi
    canvas.drawPath(
      path,
      Paint()..color = const Color(0xFF050A12).withOpacity(0.55),
    );

    final border = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, border);

    // accent corner ticks
    final tick = Paint()
      ..color = color
      ..strokeWidth = stroke + 0.6
      ..strokeCap = StrokeCap.square;

    // top-left
    canvas.drawLine(Offset(0, cut + 2), Offset(0, cut + 10), tick);
    canvas.drawLine(Offset(cut + 2, 0), Offset(cut + 10, 0), tick);
    // top-right
    canvas.drawLine(Offset(w, cut + 2), Offset(w, cut + 10), tick);
    canvas.drawLine(Offset(w - cut - 2, 0), Offset(w - cut - 10, 0), tick);
    // bottom-left
    canvas.drawLine(Offset(0, h - cut - 2), Offset(0, h - cut - 10), tick);
    canvas.drawLine(Offset(cut + 2, h), Offset(cut + 10, h), tick);
    // bottom-right
    canvas.drawLine(Offset(w, h - cut - 2), Offset(w, h - cut - 10), tick);
    canvas.drawLine(Offset(w - cut - 2, h), Offset(w - cut - 10, h), tick);

    // small tech bars top edge
    if (style == 2) {
      final bar = Paint()..color = color.withOpacity(0.9);
      canvas.drawRect(Rect.fromLTWH(w * 0.62, 0, 8, 3), bar);
      canvas.drawRect(Rect.fromLTWH(w * 0.62 + 11, 0, 8, 3), bar);
      canvas.drawRect(Rect.fromLTWH(w * 0.62 + 22, 0, 8, 3), bar);
    } else {
      final bar = Paint()..color = color.withOpacity(0.85);
      canvas.drawRect(Rect.fromLTWH(w * 0.72, 1, 5, 2.2), bar);
      canvas.drawRect(Rect.fromLTWH(w * 0.72 + 7, 1, 5, 2.2), bar);
    }
  }

  @override
  bool shouldRepaint(covariant _CyberHudFramePainter old) =>
      old.color != color || old.style != style;
}

class _CyberHudClipper extends CustomClipper<Path> {
  final int style;
  const _CyberHudClipper({this.style = 1});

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
  bool shouldReclip(covariant _CyberHudClipper old) => old.style != style;
}

class _WeatherIconPainter extends CustomPainter {
  final int code;
  final bool night;
  const _WeatherIconPainter({required this.code, required this.night});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.28;

    if (code == 0 || code == 1) {
      if (night) {
        
        final moon = Paint()..color = const Color(0xFFE8F0FF);
        canvas.drawCircle(Offset(cx, cy), r * 1.1, moon);
        final cut = Paint()..color = const Color(0xFF1A2740); 
        canvas.drawCircle(Offset(cx + r * 0.45, cy - r * 0.2), r * 0.95, Paint()..color = const Color(0xFF0B1228).withOpacity(0.0));
        
        final path = Path()
          ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r * 1.05));
        final hole = Path()
          ..addOval(Rect.fromCircle(center: Offset(cx + r * 0.42, cy - r * 0.15), radius: r * 0.9));
        final crescent = Path.combine(PathOperation.difference, path, hole);
        canvas.drawPath(crescent, Paint()..color = const Color(0xFFFFF8E7));
        return;
      }
      
      final rayPaint = Paint()
        ..color = const Color(0xFFFFC107)
        ..strokeWidth = size.width * 0.06
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 8; i++) {
        final a = i * 3.14159265 / 4;
        final x1 = cx + (r + size.width * 0.08) * math.cos(a);
        final y1 = cy + (r + size.width * 0.08) * math.sin(a);
        final x2 = cx + (r + size.width * 0.22) * math.cos(a);
        final y2 = cy + (r + size.width * 0.22) * math.sin(a);
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), rayPaint);
      }
      final sun = Paint()
        ..shader = RadialGradient(
          colors: const [Color(0xFFFFF59D), Color(0xFFFFB300), Color(0xFFFF8F00)],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r));
      canvas.drawCircle(Offset(cx, cy), r, sun);
      return;
    }

    
    final cloud = Paint()..color = const Color(0xFFECEFF1);
    canvas.drawCircle(Offset(cx - r * 0.5, cy + r * 0.15), r * 0.7, cloud);
    canvas.drawCircle(Offset(cx + r * 0.35, cy + r * 0.2), r * 0.65, cloud);
    canvas.drawCircle(Offset(cx, cy - r * 0.15), r * 0.85, cloud);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + r * 0.35), width: r * 2.2, height: r * 0.9),
        Radius.circular(r * 0.4),
      ),
      cloud,
    );

    if (code >= 51 && code <= 82) {
      
      final drop = Paint()
        ..color = const Color(0xFF64B5F6)
        ..strokeWidth = size.width * 0.05
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 3; i++) {
        final dx = cx - r * 0.6 + i * r * 0.6;
        canvas.drawLine(Offset(dx, cy + r * 0.9), Offset(dx - 2, cy + r * 1.35), drop);
      }
    } else if (code >= 95) {
      final bolt = Paint()..color = const Color(0xFFFFD54F);
      final path = Path()
        ..moveTo(cx + r * 0.1, cy + r * 0.5)
        ..lineTo(cx - r * 0.15, cy + r * 1.1)
        ..lineTo(cx + r * 0.05, cy + r * 1.1)
        ..lineTo(cx - r * 0.1, cy + r * 1.55)
        ..lineTo(cx + r * 0.35, cy + r * 0.95)
        ..lineTo(cx + r * 0.1, cy + r * 0.95)
        ..close();
      canvas.drawPath(path, bolt);
    }
  }

  @override
  bool shouldRepaint(covariant _WeatherIconPainter old) =>
      old.code != code || old.night != night;
}

class _RainAnimation extends StatefulWidget {
  final bool heavy;
  const _RainAnimation({this.heavy = true});
  @override
  State<_RainAnimation> createState() => _RainAnimationState();
}

class _RainAnimationState extends State<_RainAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  final _drops = <_RainDrop>[];
  final _rng = math.Random(7);

  @override
  void initState() {
    super.initState();
    final n = widget.heavy ? 70 : 40;
    for (int i = 0; i < n; i++) {
      _drops.add(_RainDrop(
        x: _rng.nextDouble(),
        y: _rng.nextDouble(),
        len: 8 + _rng.nextDouble() * (widget.heavy ? 18 : 10),
        speed: 0.35 + _rng.nextDouble() * (widget.heavy ? 0.9 : 0.5),
        opacity: 0.25 + _rng.nextDouble() * 0.45,
      ));
    }
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        return CustomPaint(
          painter: _RainPainter(drops: _drops, t: _c.value, heavy: widget.heavy),
          size: Size.infinite,
        );
      },
    );
  }
}

class _RainDrop {
  double x, y, len, speed, opacity;
  _RainDrop({
    required this.x,
    required this.y,
    required this.len,
    required this.speed,
    required this.opacity,
  });
}

class _RainPainter extends CustomPainter {
  final List<_RainDrop> drops;
  final double t;
  final bool heavy;
  _RainPainter({required this.drops, required this.t, required this.heavy});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = heavy ? 1.8 : 1.2;
    for (final d in drops) {
      final y = ((d.y + t * d.speed) % 1.2) - 0.1;
      final x = d.x * size.width + (heavy ? math.sin((t + d.x) * 6) * 4 : 0);
      final y1 = y * size.height;
      final y2 = y1 + d.len * (heavy ? 1.4 : 1.0);
      paint.color = Colors.white.withOpacity(d.opacity * (heavy ? 0.85 : 0.6));
      canvas.drawLine(Offset(x, y1), Offset(x - 2, y2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RainPainter old) => old.t != t;
}

class _BlackholePainter extends CustomPainter {
  final double t;
  const _BlackholePainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.shortestSide * 0.28;

    
    canvas.drawCircle(
      Offset(cx, cy + 3),
      r * 1.15,
      Paint()
        ..color = Colors.black.withOpacity(0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    
    canvas.drawCircle(
      Offset(cx, cy),
      r * 1.18,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withOpacity(0.08),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r * 1.2)),
    );

    
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..shader = RadialGradient(
          colors: const [
            Color(0xFF000000),
            Color(0xFF050508),
            Color(0xFF0C0C12),
          ],
          stops: const [0.0, 0.7, 1.0],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
    );

    
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withOpacity(0.12),
    );

    
    const starCount = 12;
    for (int i = 0; i < starCount; i++) {
      final base = (i / starCount) * 2 * math.pi;
      final ang = base + t * 2 * math.pi; 
      final orbitR = r * (1.55 + 0.35 * (i % 3)); 
      final x = cx + orbitR * math.cos(ang);
      final y = cy + orbitR * math.sin(ang) * 0.72; 

      final twinkle = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(t * 2 * math.pi * 2 + i));
      final starSize = 1.2 + (i % 3) * 0.7;

      
      canvas.drawCircle(
        Offset(x, y),
        starSize * 1.8,
        Paint()
          ..color = Colors.white.withOpacity(0.15 * twinkle)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
      
      canvas.drawCircle(
        Offset(x, y),
        starSize,
        Paint()..color = Colors.white.withOpacity(0.55 + 0.4 * twinkle),
      );

      
      if (i % 4 == 0) {
        final sp = Paint()
          ..color = Colors.white.withOpacity(0.35 * twinkle)
          ..strokeWidth = 0.8
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(x - starSize * 2.2, y), Offset(x + starSize * 2.2, y), sp);
        canvas.drawLine(Offset(x, y - starSize * 2.2), Offset(x, y + starSize * 2.2), sp);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BlackholePainter old) => old.t != t;
}

class _ArachneSpiderClockPainter extends CustomPainter {
  final int hour;
  final int minute;
  final int second;
  final double t;

  const _ArachneSpiderClockPainter({
    required this.hour,
    required this.minute,
    required this.second,
    required this.t,
  });

  static const Color _brass = Color(0xFFE6C86A);
  static const Color _brassDeep = Color(0xFFB8873F);
  static const Color _brassSoft = Color(0xFFF6E4A0);
  static const Color _ink = Color(0xFF06060A);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;

    
    canvas.drawCircle(
      c,
      r * 0.98,
      Paint()
        ..color = _brass.withOpacity(0.10 + 0.05 * math.sin(t * 2 * math.pi))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    
    canvas.drawCircle(
      c,
      r * 0.94,
      Paint()
        ..shader = RadialGradient(
          colors: const [
            Color(0xFF16161F),
            Color(0xFF0A0A10),
            Color(0xFF040406),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.94)),
    );

    
    _drawGear(canvas, Offset(c.dx - r * 0.28, c.dy + r * 0.12), r * 0.32,
        10, t * 0.35, _brass.withOpacity(0.18));
    _drawGear(canvas, Offset(c.dx + r * 0.30, c.dy - r * 0.08), r * 0.26,
        8, -t * 0.45, _brass.withOpacity(0.15));
    _drawGear(canvas, Offset(c.dx + r * 0.08, c.dy + r * 0.34), r * 0.20,
        9, t * 0.55, _brass.withOpacity(0.14));

    
    final web = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = _brass.withOpacity(0.22);
    for (final fr in [0.28, 0.42, 0.56, 0.70]) {
      canvas.drawCircle(c, r * fr, web);
    }
    for (int i = 0; i < 12; i++) {
      final a = (i * 30 - 90) * math.pi / 180;
      canvas.drawLine(
        Offset(c.dx + r * 0.12 * math.cos(a), c.dy + r * 0.12 * math.sin(a)),
        Offset(c.dx + r * 0.74 * math.cos(a), c.dy + r * 0.74 * math.sin(a)),
        web,
      );
    }

    
    canvas.drawCircle(
      c,
      r * 0.90,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = _brass.withOpacity(0.65),
    );
    canvas.drawCircle(
      c,
      r * 0.86,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = _brass.withOpacity(0.28),
    );

    
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (int i = 0; i < 12; i++) {
      final a = (i * 30 - 90) * math.pi / 180;
      final isCardinal = i % 3 == 0;
      
      final outer = Offset(c.dx + r * 0.84 * math.cos(a), c.dy + r * 0.84 * math.sin(a));
      final inner = Offset(
        c.dx + r * (isCardinal ? 0.74 : 0.78) * math.cos(a),
        c.dy + r * (isCardinal ? 0.74 : 0.78) * math.sin(a),
      );
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = isCardinal ? _brassSoft : _brass.withOpacity(0.55)
          ..strokeWidth = isCardinal ? 2.4 : 1.2
          ..strokeCap = StrokeCap.round,
      );
      
      if (isCardinal) {
        final num = i == 0 ? 12 : i;
        tp.text = TextSpan(
          text: '$num',
          style: TextStyle(
            color: _brassSoft.withOpacity(0.9),
            fontSize: r * 0.15,
            fontWeight: FontWeight.w700,
            fontFamily: 'Orbitron',
          ),
        );
        tp.layout();
        final pos = Offset(
          c.dx + r * 0.66 * math.cos(a) - tp.width / 2,
          c.dy + r * 0.66 * math.sin(a) - tp.height / 2,
        );
        tp.paint(canvas, pos);
      }
    }

    
    final hourAngle =
        ((hour % 12) + minute / 60.0 + second / 3600.0) * 30 - 90;
    final minuteAngle = (minute + second / 60.0) * 6 - 90;
    final secondAngle = second * 6.0 - 90;

    
    _drawSpiderLegHand(canvas, c, hourAngle, r * 0.50, 5.8, _brassDeep, segments: 2);
    _drawSpiderLegHand(canvas, c, minuteAngle, r * 0.70, 4.0, _brass, segments: 3);
    _drawSpiderLegHand(canvas, c, secondAngle, r * 0.82, 2.0, _brassSoft, segments: 3, tipDot: true);

    
    _drawSpider(canvas, c, r * 0.22);
  }

  void _drawGear(Canvas canvas, Offset center, double radius, int teeth,
      double rot, Color color) {
    final path = Path();
    final step = (2 * math.pi) / teeth;
    for (int i = 0; i < teeth; i++) {
      final a0 = rot * 2 * math.pi + i * step;
      final a1 = a0 + step * 0.35;
      final a2 = a0 + step * 0.5;
      final a3 = a0 + step * 0.85;
      final rOut = radius;
      final rIn = radius * 0.72;
      if (i == 0) {
        path.moveTo(center.dx + rIn * math.cos(a0), center.dy + rIn * math.sin(a0));
      }
      path.lineTo(center.dx + rOut * math.cos(a1), center.dy + rOut * math.sin(a1));
      path.lineTo(center.dx + rOut * math.cos(a2), center.dy + rOut * math.sin(a2));
      path.lineTo(center.dx + rIn * math.cos(a3), center.dy + rIn * math.sin(a3));
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = color,
    );
    canvas.drawCircle(
      center,
      radius * 0.35,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = color,
    );
  }

  
  void _drawSpiderLegHand(
    Canvas canvas,
    Offset center,
    double angleDeg,
    double length,
    double baseWidth,
    Color color, {
    int segments = 3,
    bool tipDot = false,
  }) {
    final a = angleDeg * math.pi / 180;
    final dir = Offset(math.cos(a), math.sin(a));
    final perp = Offset(-dir.dy, dir.dx);

    
    final pts = <Offset>[center];
    for (int s = 1; s <= segments; s++) {
      final frac = s / segments;
      
      final kinkAmt = baseWidth * (s.isOdd ? 0.55 : -0.35) * (1.0 - frac * 0.4);
      final p = center + dir * (length * frac) + perp * kinkAmt;
      pts.add(p);
    }

    
    for (int s = 0; s < segments; s++) {
      final p0 = pts[s];
      final p1 = pts[s + 1];
      final segDir = (p1 - p0);
      final segLen = segDir.distance;
      if (segLen < 0.1) continue;
      final sd = Offset(segDir.dx / segLen, segDir.dy / segLen);
      final sp = Offset(-sd.dy, sd.dx);

      final w0 = baseWidth * (1.0 - s / segments * 0.72);
      final w1 = baseWidth * (1.0 - (s + 1) / segments * 0.72).clamp(0.6, baseWidth);

      final path = Path()
        ..moveTo(p0.dx + sp.dx * w0 * 0.5, p0.dy + sp.dy * w0 * 0.5)
        ..lineTo(p0.dx - sp.dx * w0 * 0.5, p0.dy - sp.dy * w0 * 0.5)
        ..lineTo(p1.dx - sp.dx * w1 * 0.5, p1.dy - sp.dy * w1 * 0.5)
        ..lineTo(p1.dx + sp.dx * w1 * 0.5, p1.dy + sp.dy * w1 * 0.5)
        ..close();

      canvas.drawPath(
        path,
        Paint()
          ..color = color.withOpacity(0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.55
          ..color = _brassSoft.withOpacity(0.45),
      );

      
      if (s < segments - 1) {
        canvas.drawCircle(p1, w1 * 0.55, Paint()..color = color);
        canvas.drawCircle(p1, w1 * 0.28, Paint()..color = _brassSoft.withOpacity(0.7));
      }
    }

    if (tipDot) {
      final tip = pts.last;
      canvas.drawCircle(tip, 2.0, Paint()..color = color);
      canvas.drawCircle(tip, 1.0, Paint()..color = _brassSoft);
    }
  }

  void _drawSpider(Canvas canvas, Offset c, double bodyR) {
    
    final legPaint = Paint()
      ..color = _brass.withOpacity(0.92)
      ..strokeWidth = 1.35
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    
    final specs = <List<double>>[
      
      [-62, 1.65, -0.35],
      [-42, 1.85, -0.28],
      [-22, 1.95, -0.18],
      [-8, 1.55, -0.12],
      [8, 1.55, 0.12],
      [22, 1.95, 0.18],
      [42, 1.85, 0.28],
      [62, 1.65, 0.35],
    ];
    for (final s in specs) {
      final a = (s[0] - 90) * math.pi / 180;
      final len = bodyR * s[1];
      final kink = s[2];
      final perp = Offset(-math.sin(a), math.cos(a));
      final p1 = Offset(
        c.dx + len * 0.38 * math.cos(a) + perp.dx * bodyR * kink,
        c.dy + len * 0.38 * math.sin(a) + perp.dy * bodyR * kink,
      );
      final p2 = Offset(
        c.dx + len * 0.72 * math.cos(a) - perp.dx * bodyR * kink * 0.5,
        c.dy + len * 0.72 * math.sin(a) - perp.dy * bodyR * kink * 0.5,
      );
      final tip = Offset(
        c.dx + len * math.cos(a),
        c.dy + len * math.sin(a),
      );
      final path = Path()
        ..moveTo(c.dx + bodyR * 0.35 * math.cos(a), c.dy + bodyR * 0.28 * math.sin(a))
        ..quadraticBezierTo(p1.dx, p1.dy, p2.dx, p2.dy)
        ..quadraticBezierTo(
          (p2.dx + tip.dx) / 2 + perp.dx * bodyR * 0.08,
          (p2.dy + tip.dy) / 2 + perp.dy * bodyR * 0.08,
          tip.dx,
          tip.dy,
        );
      canvas.drawPath(path, legPaint);
      
      canvas.drawCircle(p1, 1.1, Paint()..color = _brassDeep);
      canvas.drawCircle(p2, 0.9, Paint()..color = _brassDeep);
    }

    
    final abdomen = Offset(c.dx, c.dy + bodyR * 0.28);
    canvas.drawOval(
      Rect.fromCenter(center: abdomen, width: bodyR * 1.65, height: bodyR * 1.5),
      Paint()
        ..shader = RadialGradient(
          colors: [_brassSoft, _brass, _brassDeep],
          stops: const [0.0, 0.35, 1.0],
        ).createShader(Rect.fromCircle(center: abdomen, radius: bodyR * 0.9)),
    );
    
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(abdomen.dx - bodyR * 0.15, abdomen.dy - bodyR * 0.2),
        width: bodyR * 0.55,
        height: bodyR * 0.4,
      ),
      Paint()..color = _brassSoft.withOpacity(0.35),
    );

    
    final head = Offset(c.dx, c.dy - bodyR * 0.28);
    canvas.drawOval(
      Rect.fromCenter(center: head, width: bodyR * 1.25, height: bodyR * 1.05),
      Paint()
        ..shader = RadialGradient(
          colors: [_brassSoft, _brass, _brassDeep],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: head, radius: bodyR * 0.7)),
    );

    
    final jaw = Paint()
      ..color = _brassDeep
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(head.dx - bodyR * 0.2, head.dy + bodyR * 0.35),
      Offset(head.dx - bodyR * 0.08, head.dy + bodyR * 0.55),
      jaw,
    );
    canvas.drawLine(
      Offset(head.dx + bodyR * 0.2, head.dy + bodyR * 0.35),
      Offset(head.dx + bodyR * 0.08, head.dy + bodyR * 0.55),
      jaw,
    );

    
    final eye = Paint()..color = _ink;
    for (final dx in [-0.28, -0.12, 0.12, 0.28]) {
      canvas.drawCircle(
        Offset(head.dx + bodyR * dx, head.dy - bodyR * 0.12),
        bodyR * 0.06,
        eye,
      );
    }

    
    canvas.drawCircle(c, bodyR * 0.16, Paint()..color = _ink);
    canvas.drawCircle(c, bodyR * 0.08, Paint()..color = _brassSoft);
  }

  @override
  bool shouldRepaint(covariant _ArachneSpiderClockPainter old) =>
      old.hour != hour ||
      old.minute != minute ||
      old.second != second ||
      old.t != t;
}

class _WelcomeModernPatternPainter extends CustomPainter {
  final Color color;
  const _WelcomeModernPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    
    const gap = 18.0;
    for (double x = -size.height; x < size.width + size.height; x += gap) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        line,
      );
    }
    
    final dot = Paint()..color = color.withOpacity(0.9);
    for (int i = 0; i < 12; i++) {
      final dx = (i * 37) % size.width;
      final dy = (i * 53) % size.height;
      canvas.drawCircle(Offset(dx, dy), 0.9, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _WelcomeModernPatternPainter old) =>
      old.color != color;
}

class _DefaultPersonAvatar extends StatelessWidget {
  const _DefaultPersonAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF2A2E38),
      child: CustomPaint(
        painter: _PersonSilhouettePainter(),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _PersonSilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9CA3AF)
      ..style = PaintingStyle.fill;
    final cx = size.width / 2;
    final headR = size.width * 0.22;
    
    canvas.drawCircle(Offset(cx, size.height * 0.32), headR, paint);
    
    final body = Path()
      ..moveTo(size.width * 0.12, size.height)
      ..quadraticBezierTo(
        size.width * 0.12,
        size.height * 0.52,
        cx,
        size.height * 0.50,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.52,
        size.width * 0.88,
        size.height,
      )
      ..close();
    canvas.drawPath(body, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WelcomeHexGrayPainter extends CustomPainter {
  final double opacity;
  const _WelcomeHexGrayPainter({this.opacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    
    final hexPaint = Paint()
      ..color = const Color(0xFF6B7280).withOpacity(0.28 * opacity)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    
    const double radius = 18.0;
    final double w = radius * math.sqrt(3);
    final double h = radius * 2;
    final double rowH = h * 0.75;

    for (double y = -h; y < size.height + h; y += rowH) {
      final bool offsetRow = ((y / rowH).round()) % 2 == 1;
      for (double x = -w; x < size.width + w; x += w) {
        final double cx = x + (offsetRow ? w / 2 : 0);
        final double cy = y;
        final path = Path();
        for (int i = 0; i < 6; i++) {
          final angle = math.pi / 3 * i - math.pi / 2;
          final px = cx + radius * math.cos(angle);
          final py = cy + radius * math.sin(angle);
          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
        canvas.drawPath(path, hexPaint);
      }
    }

    
    final fillPaint = Paint()
      ..style = PaintingStyle.fill;
    int cell = 0;
    for (double y = -h; y < size.height + h; y += rowH) {
      final bool offsetRow = ((y / rowH).round()) % 2 == 1;
      for (double x = -w; x < size.width + w; x += w) {
        cell++;
        if (cell % 7 != 0) continue;
        final double cx = x + (offsetRow ? w / 2 : 0);
        final double cy = y;
        final path = Path();
        for (int i = 0; i < 6; i++) {
          final angle = math.pi / 3 * i - math.pi / 2;
          final px = cx + radius * 0.92 * math.cos(angle);
          final py = cy + radius * 0.92 * math.sin(angle);
          if (i == 0) path.moveTo(px, py);
          else path.lineTo(px, py);
        }
        path.close();
        fillPaint.color = const Color(0xFF8A9BB0).withOpacity(0.06 * opacity);
        canvas.drawPath(path, fillPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WelcomeHexGrayPainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}

class _WelcomeAnimeBgPainter extends CustomPainter {
  final double density;
  const _WelcomeAnimeBgPainter({this.density = 1.0});
  @override
  void paint(Canvas canvas, Size size) {
    const _WelcomeHexGrayPainter().paint(canvas, size);
  }
  @override
  bool shouldRepaint(covariant _WelcomeAnimeBgPainter oldDelegate) => false;
}


/// Bar gelap dengan lengkung (notch) di posisi circle aktif — tanpa strip ekstra.
/// Navbar pill ala MantaX: rounded bar + notch circular yang pas dengan circle
/// Pill MantaX: HANYA path rounded + notch. Tidak draw apa pun di luar path.
class _MantaNavPainter extends CustomPainter {
  final double centerX;
  final double circleRadius;

  _MantaNavPainter({
    required this.centerX,
    required this.circleRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const cornerR = 28.0;
    final nr = circleRadius + 8;
    final cx = centerX.clamp(nr + cornerR, w - nr - cornerR);
    // notch dangkal biar label tidak ketutup
    final depth = circleRadius * 0.48;

    final path = Path();
    path.moveTo(0, cornerR);
    path.quadraticBezierTo(0, 0, cornerR, 0);

    final left = cx - nr;
    final right = cx + nr;
    path.lineTo(left, 0);

    // lengkungan halus MantaX
    path.cubicTo(
      left + nr * 0.35, 0,
      cx - nr * 0.5, depth,
      cx, depth,
    );
    path.cubicTo(
      cx + nr * 0.5, depth,
      right - nr * 0.35, 0,
      right, 0,
    );

    path.lineTo(w - cornerR, 0);
    path.quadraticBezierTo(w, 0, w, cornerR);
    path.lineTo(w, h - 1);
    path.lineTo(0, h - 1);
    path.close();

    // glass gelap semi-transparan — HANYA di dalam path
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xD912121A)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withOpacity(0.06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _MantaNavPainter old) =>
      old.centerX != centerX || old.circleRadius != circleRadius;
}

class _NotchedNavBarPainter extends CustomPainter {
  final double selectedIndex;
  final int itemCount;
  final Color color;

  _NotchedNavBarPainter({
    required this.selectedIndex,
    required this.itemCount,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (itemCount <= 0) return;
    final itemW = w / itemCount;
    final centerX = itemW * selectedIndex + itemW / 2;

    
    const notchRadius = 38.0;
    const notchDepth = 32.0;
    const cornerR = 28.0;

    final path = Path();
    path.moveTo(0, cornerR);
    path.quadraticBezierTo(0, 0, cornerR, 0);

    final left = (centerX - notchRadius - 16).clamp(cornerR, w).toDouble();
    final right = (centerX + notchRadius + 16).clamp(0.0, w - cornerR).toDouble();

    path.lineTo(left, 0);

    
    path.cubicTo(
      left + 18, 0,
      centerX - notchRadius * 0.85, notchDepth,
      centerX, notchDepth,
    );
    
    path.cubicTo(
      centerX + notchRadius * 0.85, notchDepth,
      right - 18, 0,
      right, 0,
    );

    path.lineTo(w - cornerR, 0);
    path.quadraticBezierTo(w, 0, w, cornerR);
    path.lineTo(w, h);
    path.lineTo(0, h);
    path.close();

    
    if (color.alpha > 8) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, paint);
    }

    
    final outline = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8;
    canvas.drawPath(path, outline);
  }

  @override
  bool shouldRepaint(covariant _NotchedNavBarPainter old) =>
      old.selectedIndex != selectedIndex ||
      old.itemCount != itemCount ||
      old.color != color;
}

class _BottomMenuLinePainter extends CustomPainter {
  final Color color;
  _BottomMenuLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final basePaint = Paint()
      ..color = Colors.white.withOpacity(0.07)
      ..strokeWidth = 0.8;
    final glowPaint = Paint()
      ..color = color.withOpacity(0.35)
      ..strokeWidth = 1.2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawLine(
      Offset(size.width * 0.06, size.height * 0.22),
      Offset(size.width * 0.94, size.height * 0.22),
      basePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.46, size.height * 0.22),
      Offset(size.width * 0.54, size.height * 0.22),
      glowPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.01, 0),
      Offset(size.width * 0.01, size.height * 0.5),
      glowPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.99, 0),
      Offset(size.width * 0.99, size.height * 0.5),
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _BottomMenuLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _AnalogClockPainter extends CustomPainter {
  final int hour;
  final int minute;
  final int second;
  final Color accent;

  _AnalogClockPainter({
    required this.hour,
    required this.minute,
    required this.second,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    
    final ring = Paint()
      ..color = accent.withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(center, radius - 1.5, ring);

    final glow = Paint()
      ..color = accent.withOpacity(0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(center, radius - 4, glow);

    final face = Paint()..color = const Color(0xFF0B1220);
    canvas.drawCircle(center, radius - 4, face);

    
    final tickPaint = Paint()
      ..color = Colors.white.withOpacity(0.55)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 12; i++) {
      final angle = (i * 30 - 90) * 3.1415926535 / 180;
      final outer = Offset(
        center.dx + (radius - 10) * cos(angle),
        center.dy + (radius - 10) * sin(angle),
      );
      final inner = Offset(
        center.dx + (radius - 18) * cos(angle),
        center.dy + (radius - 18) * sin(angle),
      );
      canvas.drawLine(inner, outer, tickPaint);
    }

    
    final hourAngle = ((hour % 12) + minute / 60.0) * 30 - 90;
    final minuteAngle = (minute + second / 60.0) * 6 - 90;
    final secondAngle = second * 6.0 - 90;

    void drawHand(double angleDeg, double len, Color color, double width) {
      final a = angleDeg * 3.1415926535 / 180;
      final end = Offset(center.dx + len * cos(a), center.dy + len * sin(a));
      final p = Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(center, end, p);
    }

    drawHand(hourAngle, radius * 0.45, Colors.white, 3.5);
    drawHand(minuteAngle, radius * 0.62, accent.withOpacity(0.95), 2.6);
    drawHand(secondAngle, radius * 0.72, const Color(0xFF00DDFF), 1.4);

    
    canvas.drawCircle(center, 4, Paint()..color = accent);
    canvas.drawCircle(center, 2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _AnalogClockPainter old) =>
      old.hour != hour || old.minute != minute || old.second != second || old.accent != accent;
}

class _SparkleDotsPainter extends CustomPainter {
  final int seed;
  final int density;
  _SparkleDotsPainter({this.seed = 1, this.density = 40});

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = _SeedRandom(seed + size.width.toInt() * 17 + size.height.toInt() * 3);

    
    final ink = const Color(0xFFE85A4F);
    final inkSoft = const Color(0xFFFF8A80);
    final gold = const Color(0xFFFFB74D);
    final blue = const Color(0xFF64B5F6);
    final dark = const Color(0xFF5D4037);

    
    final dotPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < density + 20; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final r = 0.7 + rnd.nextDouble() * 2.2;
      final t = rnd.nextDouble();
      if (t < 0.55) {
        dotPaint.color = dark.withOpacity(0.06 + rnd.nextDouble() * 0.10);
      } else if (t < 0.8) {
        dotPaint.color = ink.withOpacity(0.07 + rnd.nextDouble() * 0.10);
      } else {
        dotPaint.color = gold.withOpacity(0.08 + rnd.nextDouble() * 0.10);
      }
      canvas.drawCircle(Offset(x, y), r, dotPaint);
    }

    
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (int i = 0; i < 8; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final r = 6 + rnd.nextDouble() * 14;
      ring.color = (rnd.nextDouble() > 0.5 ? ink : gold).withOpacity(0.12 + rnd.nextDouble() * 0.12);
      canvas.drawCircle(Offset(x, y), r, ring);
    }

    
    final fill = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 10; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final s = 3.0 + rnd.nextDouble() * 5;
      fill.color = (i % 3 == 0 ? blue : (i % 3 == 1 ? inkSoft : gold))
          .withOpacity(0.14 + rnd.nextDouble() * 0.12);
      final path = Path()
        ..moveTo(x, y - s)
        ..lineTo(x + s * 0.7, y)
        ..lineTo(x, y + s)
        ..lineTo(x - s * 0.7, y)
        ..close();
      canvas.drawPath(path, fill);
    }

    
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (int a = 0; a < 4; a++) {
      final cx = rnd.nextDouble() * size.width;
      final cy = rnd.nextDouble() * size.height;
      final radius = 40 + rnd.nextDouble() * 90;
      final startAng = rnd.nextDouble() * math.pi * 2;
      final sweep = 0.6 + rnd.nextDouble() * 1.2;
      dash.color = ink.withOpacity(0.10 + rnd.nextDouble() * 0.10);
      
      const segs = 18;
      for (int s = 0; s < segs; s += 2) {
        final t0 = startAng + sweep * (s / segs);
        final t1 = startAng + sweep * ((s + 1) / segs);
        canvas.drawLine(
          Offset(cx + radius * math.cos(t0), cy + radius * math.sin(t0)),
          Offset(cx + radius * math.cos(t1), cy + radius * math.sin(t1)),
          dash,
        );
      }
    }

    
    for (int b = 0; b < 6; b++) {
      final cx = rnd.nextDouble() * size.width;
      final cy = rnd.nextDouble() * size.height;
      final rays = 5 + rnd.nextInt(5);
      final col = Color.lerp(ink, gold, rnd.nextDouble())!
          .withOpacity(0.16 + rnd.nextDouble() * 0.18);
      fill.color = col;
      for (int k = 0; k < rays; k++) {
        final ang = (k / rays) * math.pi * 2 + rnd.nextDouble() * 0.4;
        final len = 5.0 + rnd.nextDouble() * 12;
        canvas.drawCircle(
          Offset(cx + len * math.cos(ang), cy + len * math.sin(ang)),
          0.8 + rnd.nextDouble() * 1.3,
          fill,
        );
      }
      fill.color = Colors.white.withOpacity(0.22);
      canvas.drawCircle(Offset(cx, cy), 1.5, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleDotsPainter old) =>
      old.seed != seed || old.density != density;
}

class _SeedRandom {
  int _s;
  _SeedRandom(int seed) : _s = seed & 0x7fffffff;
  int nextInt(int max) {
    _s = (_s * 1103515245 + 12345) & 0x7fffffff;
    return max == 0 ? 0 : _s % max;
  }
  double nextDouble() {
    _s = (_s * 1103515245 + 12345) & 0x7fffffff;
    return _s / 0x7fffffff;
  }
}

