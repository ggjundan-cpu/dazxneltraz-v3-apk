import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Market live — tampilan realistis ala app investasi.
/// List aset + detail chart candlestick, BUY / SELL.
class MarketPage extends StatefulWidget {
  const MarketPage({super.key});

  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage>
    with SingleTickerProviderStateMixin {
  int _tab = 0; // 0 crypto, 1 saham, 2 index
  late List<_Asset> _assets;
  _Asset? _selected;
  Timer? _ticker;
  late AnimationController _pulse;
  String _tf = '5m'; // timeframe detail

  static final _rnd = math.Random();

  @override
  void initState() {
    super.initState();
    _assets = _buildCrypto();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    // Tick lebih sering biar terasa live seperti app trading
    _ticker = Timer.periodic(const Duration(milliseconds: 900), (_) => _tickPrices());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  void _switchTab(int i) {
    if (_tab == i) return;
    HapticFeedback.selectionClick();
    setState(() {
      _tab = i;
      _selected = null;
      if (i == 0) {
        _assets = _buildCrypto();
      } else if (i == 1) {
        _assets = _buildStocks();
      } else {
        _assets = _buildIndex();
      }
    });
  }

  void _tickPrices() {
    if (!mounted) return;
    setState(() {
      for (final a in _assets) {
        final vol = a.kind == 'index'
            ? 0.06
            : (a.kind == 'stock' ? 0.28 : 0.75);
        final changePct = (_rnd.nextDouble() - 0.49) * vol;
        final next = a.price * (1 + changePct / 100);
        a.prevPrice = a.price;
        a.price = next;
        a.change24h = (a.change24h + changePct * 0.12).clamp(-18.0, 22.0);
        a.spark.add(next);
        if (a.spark.length > 24) a.spark.removeAt(0);

        // Update candle terakhir + kadang buka candle baru
        if (a.candles.isNotEmpty) {
          final last = a.candles.last;
          last.close = next;
          last.high = math.max(last.high, next);
          last.low = math.min(last.low, next);
          // buka candle baru sesekali
          if (_rnd.nextDouble() < 0.08) {
            a.candles.add(_Candle(
              open: next,
              high: next,
              low: next,
              close: next,
            ));
            if (a.candles.length > 40) a.candles.removeAt(0);
          }
        }
      }
      if (_selected != null) {
        final match = _assets.where((x) => x.symbol == _selected!.symbol);
        if (match.isNotEmpty) _selected = match.first;
      }
    });
  }

  List<_Asset> _buildCrypto() => [
        _Asset('BTC', 'Bitcoin', 97420.50, 1.84, 'crypto', const Color(0xFFF7931A)),
        _Asset('ETH', 'Ethereum', 3421.80, -0.62, 'crypto', const Color(0xFF627EEA)),
        _Asset('SOL', 'Solana', 178.45, 3.21, 'crypto', const Color(0xFF9945FF)),
        _Asset('BNB', 'BNB', 612.30, 0.45, 'crypto', const Color(0xFFF3BA2F)),
        _Asset('XRP', 'Ripple', 2.48, -1.12, 'crypto', const Color(0xFF94A3B8)),
        _Asset('ADA', 'Cardano', 0.92, 2.05, 'crypto', const Color(0xFF0033AD)),
        _Asset('DOGE', 'Dogecoin', 0.34, 5.67, 'crypto', const Color(0xFFC2A633)),
        _Asset('AVAX', 'Avalanche', 38.70, -0.88, 'crypto', const Color(0xFFE84142)),
      ];

  List<_Asset> _buildStocks() => [
        _Asset('AAPL', 'Apple Inc.', 228.40, 0.72, 'stock', const Color(0xFFA2AAAD)),
        _Asset('NVDA', 'NVIDIA', 142.80, 2.14, 'stock', const Color(0xFF76B900)),
        _Asset('TSLA', 'Tesla', 248.90, -1.35, 'stock', const Color(0xFFE31937)),
        _Asset('MSFT', 'Microsoft', 428.50, 0.41, 'stock', const Color(0xFF00A4EF)),
        _Asset('GOOGL', 'Alphabet', 178.20, 0.28, 'stock', const Color(0xFF4285F4)),
        _Asset('AMZN', 'Amazon', 198.60, -0.55, 'stock', const Color(0xFFFF9900)),
        _Asset('META', 'Meta', 572.10, 1.08, 'stock', const Color(0xFF0668E1)),
        _Asset('BBCA', 'Bank Central Asia', 10250, 0.98, 'stock', const Color(0xFF1B5E20)),
      ];

  List<_Asset> _buildIndex() => [
        _Asset('IHSG', 'IHSG Indonesia', 7428.50, 0.42, 'index', const Color(0xFF0080FF)),
        _Asset('SPX', 'S&P 500', 5892.30, 0.31, 'index', const Color(0xFF8000FF)),
        _Asset('NDX', 'Nasdaq 100', 20845.60, 0.67, 'index', const Color(0xFF6A1B9A)),
        _Asset('DJI', 'Dow Jones', 43210.80, -0.12, 'index', const Color(0xFF37474F)),
        _Asset('N225', 'Nikkei 225', 39850.20, 0.55, 'index', const Color(0xFFC62828)),
        _Asset('HSI', 'Hang Seng', 20145.70, -0.38, 'index', const Color(0xFF00695C)),
      ];

  String _fmtPrice(double p) {
    if (p >= 10000) return p.toStringAsFixed(0);
    if (p >= 1000) return p.toStringAsFixed(2);
    if (p >= 1) return p.toStringAsFixed(2);
    return p.toStringAsFixed(4);
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    if (_selected != null) {
      return _buildDetail(topPad);
    }

    return Scaffold(
      backgroundColor: const Color(0xFF06060C),
      body: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.fromLTRB(16, topPad + 12, 16, 12),
            decoration: BoxDecoration(
              color: const Color(0xFF0C0C14),
              border: Border(
                bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
              ),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.06),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white70, size: 16),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MARKET',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                      Text(
                        'Live · data real-time',
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, __) => Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: const Color(0xFF00E676)
                          .withOpacity(0.12 + _pulse.value * 0.08),
                      border: Border.all(
                        color: const Color(0xFF00E676).withOpacity(0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF00E676),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Color(0xFF00E676),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Tabs
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                _tabBtn(0, 'Crypto', Icons.currency_bitcoin),
                const SizedBox(width: 8),
                _tabBtn(1, 'Saham', Icons.business_center_rounded),
                const SizedBox(width: 8),
                _tabBtn(2, 'Index', Icons.insights_rounded),
              ],
            ),
          ),

          // Info tip
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: const Color(0xFF0080FF).withOpacity(0.08),
                border: Border.all(
                  color: const Color(0xFF0080FF).withOpacity(0.28),
                ),
              ),
              child: Text(
                _tab == 0
                    ? 'Crypto bergerak cepat. Naik-turun 1–3% dalam menit masih wajar. Cek fundamental dulu sebelum entry.'
                    : _tab == 1
                        ? 'Saham biasanya lebih tenang dari crypto. Perhatikan laporan keuangan dan sentimen sektor.'
                        : 'Index rata-rata sekumpulan saham. Cocok baca arah pasar secara keseluruhan.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.72),
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            ),
          ),

          // List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
              itemCount: _assets.length,
              itemBuilder: (context, i) {
                final a = _assets[i];
                final up = a.change24h >= 0;
                final flashUp = a.price >= a.prevPrice;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selected = a);
                  },
                  child: _AssetTile(
                    asset: a,
                    up: up,
                    flashUp: flashUp,
                    priceText: _fmtPrice(a.price),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetail(double topPad) {
    final a = _selected!;
    final up = a.change24h >= 0;
    final chColor = up ? const Color(0xFF00E676) : const Color(0xFFFF1744);
    final buyPx = a.price * 1.00002;
    final sellPx = a.price * 0.99998;

    return Scaffold(
      backgroundColor: const Color(0xFF06060C),
      body: Column(
        children: [
          // Top bar detail
          Container(
            padding: EdgeInsets.fromLTRB(12, topPad + 8, 12, 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0C0C14),
              border: Border(
                bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
              ),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => setState(() => _selected = null),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.06),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white70, size: 15),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: a.color.withOpacity(0.2),
                    border: Border.all(color: a.color.withOpacity(0.45)),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    a.symbol.length > 3 ? a.symbol.substring(0, 3) : a.symbol,
                    style: TextStyle(
                      color: a.color,
                      fontWeight: FontWeight.w900,
                      fontSize: 9,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${a.symbol}/USDT',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        a.name,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.45),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, __) => Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: const Color(0xFF00E676).withOpacity(0.12),
                      border: Border.all(
                        color: const Color(0xFF00E676).withOpacity(0.45),
                      ),
                    ),
                    child: const Text(
                      'LIVE',
                      style: TextStyle(
                        color: Color(0xFF00E676),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Chart / Riwayat tabs
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                _pill('Chart', true, Icons.show_chart_rounded),
                const SizedBox(width: 8),
                _pill('Riwayat', false, Icons.history_rounded),
                const Spacer(),
                // timeframe
                for (final tf in ['1m', '5m', '15m', '1h']) ...[
                  GestureDetector(
                    onTap: () => setState(() => _tf = tf),
                    child: Container(
                      margin: const EdgeInsets.only(left: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        color: _tf == tf
                            ? const Color(0xFF0080FF).withOpacity(0.25)
                            : Colors.white.withOpacity(0.04),
                        border: Border.all(
                          color: _tf == tf
                              ? const Color(0xFF0080FF)
                              : Colors.white.withOpacity(0.08),
                        ),
                      ),
                      child: Text(
                        tf,
                        style: TextStyle(
                          color: _tf == tf
                              ? const Color(0xFF93C5FD)
                              : Colors.white54,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Price header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _fmtPrice(a.price),
                  style: TextStyle(
                    color: chColor,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: chColor.withOpacity(0.14),
                    ),
                    child: Text(
                      '${up ? '+' : ''}${a.change24h.toStringAsFixed(2)}%',
                      style: TextStyle(
                        color: chColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Candlestick chart
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: CustomPaint(
                painter: _CandlePainter(
                  candles: a.candles,
                  linePrice: a.price,
                ),
                size: Size.infinite,
              ),
            ),
          ),

          // Balance row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                _miniStat('BALANCE', '\$0.00'),
                const SizedBox(width: 8),
                _miniStat('EQUITY', '\$0.00'),
                const SizedBox(width: 8),
                _miniStat('FLOATING', '+\$0.00', green: true),
              ],
            ),
          ),

          // Lots
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Text(
                  'Lots',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.55),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: Colors.white.withOpacity(0.08),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.15,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: const Color(0xFFFBBF24),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.white.withOpacity(0.06),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: const Text(
                    '0.01',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // BUY / SELL
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'BUY ${_fmtPrice(buyPx)} · ${a.symbol}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            backgroundColor: const Color(0xFF0D9488),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF14B8A6), Color(0xFF0D9488)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF14B8A6).withOpacity(0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'BUY',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                letterSpacing: 1,
                              ),
                            ),
                            Text(
                              _fmtPrice(buyPx),
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.85),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'SELL ${_fmtPrice(sellPx)} · ${a.symbol}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            backgroundColor: const Color(0xFFDC2626),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF87171), Color(0xFFDC2626)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFDC2626).withOpacity(0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'SELL',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                letterSpacing: 1,
                              ),
                            ),
                            Text(
                              _fmtPrice(sellPx),
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.85),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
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

  Widget _miniStat(String label, String value, {bool green = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Colors.white.withOpacity(0.04),
          border: Border.all(color: Colors.white.withOpacity(0.07)),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.4),
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                color: green ? const Color(0xFF00E676) : Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String label, bool active, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: active
            ? const Color(0xFFFBBF24)
            : Colors.white.withOpacity(0.05),
        border: Border.all(
          color: active
              ? const Color(0xFFFBBF24)
              : Colors.white.withOpacity(0.08),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 14,
              color: active ? Colors.black87 : Colors.white54),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: active ? Colors.black87 : Colors.white60,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabBtn(int i, String label, IconData icon) {
    final active = _tab == i;
    return Expanded(
      child: GestureDetector(
        onTap: () => _switchTab(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: active
                ? const LinearGradient(
                    colors: [Color(0xFF0080FF), Color(0xFF1D4ED8)],
                  )
                : null,
            color: active ? null : Colors.white.withOpacity(0.05),
            border: Border.all(
              color: active
                  ? const Color(0xFF0080FF).withOpacity(0.6)
                  : Colors.white.withOpacity(0.08),
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: const Color(0xFF0080FF).withOpacity(0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    )
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 15, color: active ? Colors.white : Colors.white54),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : Colors.white60,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Candle {
  double open;
  double high;
  double low;
  double close;
  _Candle({
    required this.open,
    required this.high,
    required this.low,
    required this.close,
  });
  bool get bullish => close >= open;
}

class _Asset {
  final String symbol;
  final String name;
  double price;
  double prevPrice;
  double change24h;
  final String kind;
  final Color color;
  final List<double> spark;
  final List<_Candle> candles;

  _Asset(this.symbol, this.name, this.price, this.change24h, this.kind,
      this.color)
      : prevPrice = price,
        spark = List.generate(
          18,
          (i) => price *
              (1 +
                  (math.Random(symbol.hashCode + i).nextDouble() - 0.5) * 0.02),
        ),
        candles = _genCandles(price, symbol.hashCode);

  static List<_Candle> _genCandles(double base, int seed) {
    final r = math.Random(seed);
    final list = <_Candle>[];
    var p = base * (1 - 0.04);
    for (int i = 0; i < 32; i++) {
      final open = p;
      final move = (r.nextDouble() - 0.48) * base * 0.012;
      final close = open + move;
      final high = math.max(open, close) + r.nextDouble() * base * 0.004;
      final low = math.min(open, close) - r.nextDouble() * base * 0.004;
      list.add(_Candle(open: open, high: high, low: low, close: close));
      p = close;
    }
    // pastikan candle terakhir mendekati harga sekarang
    if (list.isNotEmpty) {
      list.last.close = base;
      list.last.high = math.max(list.last.high, base);
      list.last.low = math.min(list.last.low, base);
    }
    return list;
  }
}

class _AssetTile extends StatelessWidget {
  final _Asset asset;
  final bool up;
  final bool flashUp;
  final String priceText;

  const _AssetTile({
    required this.asset,
    required this.up,
    required this.flashUp,
    required this.priceText,
  });

  @override
  Widget build(BuildContext context) {
    final chColor = up ? const Color(0xFF00E676) : const Color(0xFFFF1744);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: const Color(0xFF0E0E16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: asset.color.withOpacity(0.18),
              border: Border.all(color: asset.color.withOpacity(0.4)),
            ),
            alignment: Alignment.center,
            child: Text(
              asset.symbol.length > 4
                  ? asset.symbol.substring(0, 3)
                  : asset.symbol,
              style: TextStyle(
                color: asset.color,
                fontWeight: FontWeight.w900,
                fontSize: asset.symbol.length > 3 ? 9 : 11,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  asset.symbol,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                Text(
                  asset.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          // Sparkline
          SizedBox(
            width: 64,
            height: 28,
            child: CustomPaint(
              painter: _SparkPainter(
                points: asset.spark,
                color: chColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: TextStyle(
                  color: flashUp
                      ? const Color(0xFF00E676)
                      : (asset.price < asset.prevPrice
                          ? const Color(0xFFFF1744)
                          : Colors.white),
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
                child: Text(priceText),
              ),
              const SizedBox(height: 2),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: chColor.withOpacity(0.12),
                ),
                child: Text(
                  '${up ? '+' : ''}${asset.change24h.toStringAsFixed(2)}%',
                  style: TextStyle(
                    color: chColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> points;
  final Color color;

  _SparkPainter({required this.points, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final minV = points.reduce(math.min);
    final maxV = points.reduce(math.max);
    final range = (maxV - minV).abs() < 1e-9 ? 1.0 : (maxV - minV);

    final path = Path();
    for (int i = 0; i < points.length; i++) {
      final x = i / (points.length - 1) * size.width;
      final y = size.height - ((points[i] - minV) / range) * size.height * 0.9 - size.height * 0.05;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) =>
      old.points != points || old.color != color;
}

class _CandlePainter extends CustomPainter {
  final List<_Candle> candles;
  final double linePrice;

  _CandlePainter({required this.candles, required this.linePrice});

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;

    double minP = candles.first.low;
    double maxP = candles.first.high;
    for (final c in candles) {
      minP = math.min(minP, c.low);
      maxP = math.max(maxP, c.high);
    }
    // padding
    final pad = (maxP - minP) * 0.08;
    minP -= pad;
    maxP += pad;
    final range = (maxP - minP).abs() < 1e-9 ? 1.0 : (maxP - minP);

    double yOf(double p) =>
        size.height - ((p - minP) / range) * size.height;

    // grid lines
    final grid = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..strokeWidth = 1;
    for (int i = 1; i < 5; i++) {
      final y = size.height * i / 5;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final n = candles.length;
    final slot = size.width / n;
    final bodyW = slot * 0.55;

    for (int i = 0; i < n; i++) {
      final c = candles[i];
      final cx = slot * i + slot / 2;
      final yOpen = yOf(c.open);
      final yClose = yOf(c.close);
      final yHigh = yOf(c.high);
      final yLow = yOf(c.low);
      final bull = c.bullish;
      final col = bull ? const Color(0xFF14B8A6) : const Color(0xFFEF4444);

      // wick
      canvas.drawLine(
        Offset(cx, yHigh),
        Offset(cx, yLow),
        Paint()
          ..color = col
          ..strokeWidth = 1.2,
      );

      // body
      final top = math.min(yOpen, yClose);
      final bot = math.max(yOpen, yClose);
      final h = math.max(bot - top, 1.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, top + h / 2),
            width: bodyW,
            height: h,
          ),
          const Radius.circular(1.5),
        ),
        Paint()..color = col,
      );
    }

    // current price dashed line
    final yPrice = yOf(linePrice);
    final dash = Paint()
      ..color = const Color(0xFFFBBF24).withOpacity(0.85)
      ..strokeWidth = 1.2;
    const dashW = 6.0;
    const gap = 4.0;
    double x = 0;
    while (x < size.width - 50) {
      canvas.drawLine(Offset(x, yPrice), Offset(x + dashW, yPrice), dash);
      x += dashW + gap;
    }

    // price tag
    final tag = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width - 72, yPrice - 11, 68, 22),
      const Radius.circular(6),
    );
    canvas.drawRRect(tag, Paint()..color = const Color(0xFFFBBF24));
    final tp = TextPainter(
      text: TextSpan(
        text: linePrice >= 1000
            ? linePrice.toStringAsFixed(linePrice >= 10000 ? 0 : 2)
            : linePrice.toStringAsFixed(linePrice >= 1 ? 2 : 4),
        style: const TextStyle(
          color: Colors.black,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(size.width - 72 + (68 - tp.width) / 2, yPrice - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _CandlePainter old) => true;
}
