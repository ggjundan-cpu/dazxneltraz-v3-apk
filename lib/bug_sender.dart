import 'dart:ui';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'comic_style.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'api.dart';

class BugSenderPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  const BugSenderPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  @override
  State<BugSenderPage> createState() => _BugSenderPageState();
}

class _BugSenderPageState extends State<BugSenderPage> {
  List<dynamic> senderList = [];
  bool isLoading = false;
  bool isRefreshing = false;
  String? errorMessage;
  Timer? _autoRefreshTimer;

  
  Color get _bgDark => AppTheme.instance.bg;
  Color get _surfaceColor => AppTheme.instance.surface;
  Color get _cardColor => AppTheme.instance.card;
  Color get _accentColor => AppTheme.instance.accent;
  Color get _accentSoft => AppTheme.instance.accentSoft;
  Color get _textPrimary => AppTheme.instance.textPrimary;
  Color get _textSecondary => AppTheme.instance.textSecondary;
  Color get _borderColor => const Color(0xFF00DDFF).withOpacity(0.22);
  final Color _glowColor = AppTheme.instance.accent;
  final Color _successGreen = const Color(0xFF10B981);
  final Color _warningOrange = AppTheme.instance.accent;

  @override
  void initState() {
    super.initState();
    _fetchSenders();
    
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) _fetchSenders();
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchSenders() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse("${Api.api}/mySender?key=${widget.sessionKey}"),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["valid"] == true) {
          setState(() {
            senderList = data["connections"] ?? [];
          });
        } else {
          setState(() {
            errorMessage = data["message"] ?? "Failed to fetch senders";
          });
        }
      } else {
        setState(() {
          errorMessage = "Server error: ${response.statusCode}";
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = "Connection failed: $e";
      });
    } finally {
      setState(() {
        isLoading = false;
        isRefreshing = false;
      });
    }
  }

  Future<void> _refreshSenders() async {
    setState(() => isRefreshing = true);
    await _fetchSenders();
  }

  Future<void> _registerToGlobalPool() async {
    try {
      await http.post(
        Uri.parse("${Api.api}/registerGlobalSender?key=${widget.sessionKey}"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'role': widget.role, 'username': widget.username}),
      );
    } catch (_) {}
  }

  void _showAddSenderDialog() {
    final phoneController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE8EEF7), width: 3),
        ),
        title: Row(
          children: [
            Icon(Icons.add_circle, color: _accentColor),
            const SizedBox(width: 12),
            Text("Add New Sender", style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontFamily: 'Rajdhani')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 56,
              decoration: AppTheme.instance.isComic3d
                  ? BoxDecoration(
                      color: const Color(0xFF0F1724),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
                      boxShadow: NeoBrutal.hardShadow(dx: 4, dy: 4),
                    )
                  : BoxDecoration(
                      color: const Color(0xFF0F1724),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF00DDFF).withOpacity(0.35), width: 1.2),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 3))],
                    ),
              child: TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                cursorColor: const Color(0xFF00DDFF),
                style: const TextStyle(
                  color: Color(0xFFE8EEF7),
                  fontFamily: 'Rajdhani',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  filled: true,
                  fillColor: Colors.transparent,
                  prefixIcon: Icon(Icons.phone_rounded, color: Color(0xFF00DDFF), size: 18),
                  hintText: '628xxxxxxx',
                  hintStyle: TextStyle(
                    color: Color(0xFF7A8BA0),
                    fontFamily: 'Rajdhani',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("CANCEL", style: TextStyle(color: _textSecondary)),
          ),
          Container(
            decoration: AppTheme.instance.isComic3d
                ? BoxDecoration(
                    color: const Color(0xFF00DDFF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
                    boxShadow: NeoBrutal.hardShadow(dx: 4, dy: 4),
                  )
                : BoxDecoration(
                    gradient: LinearGradient(colors: [const Color(0xFF00DDFF), const Color(0xFF42A5F6)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final number = phoneController.text.trim();
                if (number.isEmpty) {
                  _showSnackBar("Please enter phone number", isError: true);
                  return;
                }
                Navigator.pop(context);
                await _addSender(number);
              },
              child: Text("ADD SENDER", style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addSender(String number) async {
    setState(() => isLoading = true);

    try {
      final response = await http.get(
        Uri.parse("${Api.api}/getPairing?key=${widget.sessionKey}&number=$number"),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["valid"] == true) {
          _showPairingCodeDialog(number, data['pairingCode']);
          _showSnackBar("Pairing code generated successfully!", isError: false);
        } else {
          _showSnackBar(data['message'] ?? "Failed to generate pairing code", isError: true);
        }
      } else {
        _showSnackBar("Server error: ${response.statusCode}", isError: true);
      }
    } catch (e) {
      _showSnackBar("Connection failed: $e", isError: true);
    } finally {
      setState(() => isLoading = false);
      _fetchSenders();
    }
  }

  void _showPairingCodeDialog(String number, String code) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _accentColor, width: 2.5),
        ),
        title: Column(
          children: [
            Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _accentColor.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.qr_code_2, color: _accentColor, size: 40),
            ),
            const SizedBox(height: 15),
            Text("Pairing Required",
                style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 18, fontFamily: 'Rajdhani')),
          ],
        ),
        content: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _accentColor.withOpacity(0.4)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Number: $number", style: TextStyle(color: _textPrimary)),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _bgDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _accentColor, width: 2),
                  boxShadow: [BoxShadow(color: _glowColor.withOpacity(0.4), blurRadius: 15)],
                ),
                child: Text(
                  code,
                  style: TextStyle(
                    color: _accentColor,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                    fontFamily: 'Courier',
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: _surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _accentColor),
                ),
                child: OutlinedButton.icon(
                  icon: Icon(Icons.copy, color: _accentColor),
                  label: Text("COPY CODE", style: TextStyle(color: _accentColor, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("Code copied to clipboard!", style: TextStyle(color: _textPrimary)),
                        backgroundColor: _accentColor,
                        behavior: SnackBarBehavior.floating,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("CLOSE", style: TextStyle(color: _textSecondary)),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [const Color(0xFF00DDFF), const Color(0xFF42A5F6)]),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(context);
                _fetchSenders();
              },
              child: Text("REFRESH LIST", style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSender(String senderId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _accentColor, width: 2.5),
        ),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: _warningOrange),
            const SizedBox(width: 12),
            Text("Confirm Delete", style: TextStyle(color: _textPrimary)),
          ],
        ),
        content: Text(
          "Are you sure you want to delete this sender? This action cannot be undone.",
          style: TextStyle(color: _textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text("CANCEL", style: TextStyle(color: _textSecondary)),
          ),
          Container(
            decoration: BoxDecoration(
              color: _accentColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _accentColor),
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text("DELETE", style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => isLoading = true);
      try {
        final response = await http.delete(
          Uri.parse("${Api.api}/deleteSender?key=${widget.sessionKey}&id=$senderId"),
        );
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data["valid"] == true) {
            _showSnackBar("Sender deleted successfully!", isError: false);
            _fetchSenders();
          } else {
            _showSnackBar(data["message"] ?? "Failed to delete sender", isError: true);
          }
        } else {
          _showSnackBar("Server error: ${response.statusCode}", isError: true);
        }
      } catch (e) {
        _showSnackBar("Connection failed: $e", isError: true);
      } finally {
        setState(() => isLoading = false);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
        backgroundColor: isError ? _accentColor : _successGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Widget _buildSenderCard(Map<String, dynamic> sender, int index) {
    final name = sender['sessionName'] ?? 'WhatsApp Sender';
    final String senderId = sender['id']?.toString() ?? sender['sessionName']?.toString() ?? '-';

    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + (index * 50)),
      curve: Curves.easeOutCubic,
      builder: (context, double scale, child) => Transform.scale(scale: scale, child: child),
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: AppTheme.instance.isComic3d
            ? NeoBrutal.card(color: Colors.white, radius: 14, borderWidth: 2.5)
            : BoxDecoration(
                color: const Color(0xFF12121A),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _borderColor, width: 1),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4)),
                ],
              ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: Container(
                decoration: BoxDecoration(
                  color: _accentColor,
                  borderRadius: BorderRadius.only(topLeft: Radius.circular(20), bottomLeft: Radius.circular(20)),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _accentColor.withOpacity(0.15),
                          shape: BoxShape.circle,
                          border: Border.all(color: _accentColor.withOpacity(0.4)),
                        ),
                        child: Icon(Icons.phone_android, color: _accentColor),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Rajdhani'),
                            ),
                            Text(
                              "ID: $senderId",
                              style: TextStyle(color: _textSecondary, fontSize: 11, fontFamily: 'Rajdhani'),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _successGreen.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _successGreen.withOpacity(0.4)),
                        ),
                        child: Text(
                          "CONNECTED",
                          style: TextStyle(color: _successGreen, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: Icon(Icons.refresh, size: 16, color: _textPrimary),
                          label: Text("REFRESH", style: TextStyle(color: _textPrimary)),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: _borderColor),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => _refreshSenders(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: Icon(Icons.delete_outline, size: 16, color: _textPrimary),
                          label: Text("DELETE", style: TextStyle(color: _textPrimary)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _accentColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => _deleteSender(sender['id']),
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

  Widget _buildEmptyState() {
    final comic = AppTheme.instance.isComic3d;
    final titleC = comic ? const Color(0xFF0A0A0A) : _textPrimary;
    final subC = comic ? const Color(0xFF5A6A7A) : _textSecondary;
    final iconC = comic ? const Color(0xFF0D8B9E) : _accentColor;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(30),
              decoration: comic
                  ? BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
                      // Neo-brutalism: solid hitam offset 4px, blur 0
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFF000000),
                          blurRadius: 0,
                          offset: Offset(4, 4),
                        ),
                      ],
                    )
                  : BoxDecoration(
                      color: _surfaceColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: _borderColor),
                    ),
              child: Icon(Icons.phone_iphone, color: iconC, size: 80),
            ),
            const SizedBox(height: 24),
            Text(
              "No Senders Found",
              style: TextStyle(
                color: titleC,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                fontFamily: 'Rajdhani',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Add your first WhatsApp sender to get started",
              style: TextStyle(color: subC, fontSize: 14, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            Container(
              decoration: comic
                  ? BoxDecoration(
                      color: const Color(0xFF00DDFF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFF000000),
                          blurRadius: 0,
                          offset: Offset(4, 4),
                        ),
                      ],
                    )
                  : BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF00DDFF), Color(0xFF42A5F6)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: _glowColor.withOpacity(0.4), blurRadius: 15),
                      ],
                    ),
              child: ElevatedButton.icon(
                icon: Icon(Icons.add, color: comic ? const Color(0xFF0A0A0A) : Colors.white),
                label: Text(
                  "ADD FIRST SENDER",
                  style: TextStyle(
                    color: comic ? const Color(0xFF0A0A0A) : Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _showAddSenderDialog,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: _accentColor, size: 80),
            const SizedBox(height: 24),
            Text(
              "Failed to Load",
              style: TextStyle(color: _textPrimary, fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'Rajdhani'),
            ),
            const SizedBox(height: 12),
            Text(
              errorMessage ?? "Unknown error occurred",
              style: TextStyle(color: _textSecondary, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            Container(
              decoration: AppTheme.instance.isComic3d
                  ? BoxDecoration(
                      color: const Color(0xFF00DDFF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
                      boxShadow: NeoBrutal.hardShadow(dx: 4, dy: 4),
                    )
                  : BoxDecoration(
                      gradient: LinearGradient(colors: [const Color(0xFF00DDFF), const Color(0xFF42A5F6)]),
                      borderRadius: BorderRadius.circular(16),
                    ),
              child: ElevatedButton.icon(
                icon: Icon(Icons.refresh, color: _textPrimary),
                label: Text("TRY AGAIN", style: TextStyle(color: _textPrimary)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _fetchSenders,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final comic = AppTheme.instance.isComic3d;
    // Comic 3D: latar putih neo-brutalism; Original: gelap
    final scaffoldBg = comic ? const Color(0xFFF5F8FB) : const Color(0xFF0F1724);
    final titleColor = comic ? const Color(0xFF0A0A0A) : _textPrimary;
    final iconColor = comic ? const Color(0xFF0A0A0A) : _accentColor;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        title: Text(
          "BUGSENDER L=${isLoading?1:0} E=${errorMessage != null ? 'YES' : 'NO'} N=${senderList.length}",
          style: TextStyle(
            color: titleColor,
            fontFamily: 'Rajdhani',
            fontWeight: FontWeight.w900,
            fontSize: 18,
            letterSpacing: 1.5,
            shadows: comic
                ? null
                : [Shadow(color: _glowColor.withOpacity(0.4), blurRadius: 8)],
          ),
        ),
        backgroundColor: comic ? const Color(0xFFF5F8FB) : Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: iconColor),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: iconColor),
            onPressed: isLoading ? null : _refreshSenders,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(comic ? 3 : 1),
          child: Container(
            height: comic ? 2.5 : 1,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            color: comic ? const Color(0xFF0A0A0A) : null,
            decoration: comic
                ? null
                : BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.transparent, _accentColor, Colors.transparent],
                    ),
                  ),
          ),
        ),
      ),
      body: Stack(
        children: [
          if (!comic)
            Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: NetworkImage(
                    'https://www.transparenttextures.com/patterns/carbon-fiber.png',
                  ),
                  fit: BoxFit.cover,
                  repeat: ImageRepeat.repeat,
                  opacity: 0.03,
                ),
              ),
            ),
          if (!comic)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 200,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [_accentColor.withOpacity(0.05), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: isLoading && senderList.isEmpty
                ? Center(
                    child: CircularProgressIndicator(
                      color: comic ? const Color(0xFF0A0A0A) : _accentColor,
                    ),
                  )
                : errorMessage != null && senderList.isEmpty
                    ? _buildErrorState()
                    : senderList.isEmpty
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            color: comic ? const Color(0xFF0A0A0A) : _accentColor,
                            backgroundColor: comic ? Colors.white : _cardColor,
                            onRefresh: _refreshSenders,
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.only(bottom: 80),
                              itemCount: senderList.length,
                              itemBuilder: (context, index) => _buildSenderCard(
                                Map<String, dynamic>.from(senderList[index]),
                                index,
                              ),
                            ),
                          ),
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: comic
            ? BoxDecoration(
                color: const Color(0xFF00DDFF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF0A0A0A), width: 2.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xFF000000),
                    blurRadius: 0,
                    offset: Offset(4, 4),
                  ),
                ],
              )
            : BoxDecoration(
                color: const Color(0xFF00DDFF),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF00DDFF).withOpacity(0.3),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
        child: FloatingActionButton(
          onPressed: _showAddSenderDialog,
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Icon(
            Icons.add,
            color: comic ? const Color(0xFF0A0A0A) : Colors.white,
            size: 28,
          ),
        ),
      ),
    );
  }
}
