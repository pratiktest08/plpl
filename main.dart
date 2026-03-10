import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const PLCapitalApp());
}

// ─── Design Tokens ──────────────────────────────────────────────
class AppColors {
  static const background = Color(0xFF0E1018);
  static const card = Color(0xFF161A28);
  static const foreground = Color(0xFFCDD2DC);
  static const primary = Color(0xFF4A8FE7);
  static const primaryForeground = Color(0xFFFFFFFF);
  static const positive = Color(0xFF22C55E);
  static const negative = Color(0xFFDC2626);
  static const muted = Color(0xFF1F2436);
  static const mutedForeground = Color(0xFF6B7280);
  static const border = Color(0xFF1E2333);
  static const accent = Color(0xFF22C55E);
  static const navCenter = Color(0xFF0000A0);
  static const newsHeadline = Color(0xFF272756);
  static const headerGradientStart = Color(0xFF0B0B60);
  static const headerGradientMid = Color(0xFF0F0F83);
  static const headerGradientEnd = Color(0xFF3838B8);
}

// ─── App ────────────────────────────────────────────────────────
class PLCapitalApp extends StatelessWidget {
  const PLCapitalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PL Capital',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        fontFamily: 'Figtree',
        colorScheme: ColorScheme.dark(
          primary: AppColors.primary,
          surface: AppColors.card,
          onSurface: AppColors.foreground,
        ),
      ),
      home: const MainShell(),
      onGenerateRoute: (settings) {
        final uri = Uri.parse(settings.name ?? '');
        final path = uri.path;
        
        if (path.startsWith('/stock/')) {
          final symbol = Uri.decodeComponent(path.substring(7));
          return MaterialPageRoute(builder: (_) => StockDetailScreen(symbol: symbol));
        }
        if (path.startsWith('/buy/')) {
          final symbol = Uri.decodeComponent(path.substring(5));
          return MaterialPageRoute(builder: (_) => BuyOrderScreen(symbol: symbol));
        }
        if (path == '/profile') {
          return MaterialPageRoute(builder: (_) => const ProfileScreen());
        }
        if (path == '/mutual-funds') {
          return MaterialPageRoute(builder: (_) => const MutualFundsScreen());
        }
        if (path.startsWith('/mutual-funds/category/')) {
          final cat = path.substring(23);
          return MaterialPageRoute(builder: (_) => MutualFundCategoryScreen(category: cat));
        }
        if (path.contains('/invest')) {
          final fundId = path.split('/')[2];
          final type = uri.queryParameters['type'] ?? 'sip';
          return MaterialPageRoute(builder: (_) => MutualFundInvestScreen(fundId: fundId, investType: type));
        }
        if (path.startsWith('/mutual-funds/')) {
          final fundId = path.substring(14);
          return MaterialPageRoute(builder: (_) => MutualFundDetailScreen(fundId: fundId));
        }
        return MaterialPageRoute(builder: (_) => const MainShell());
      },
    );
  }
}

// ─── Main Shell (Navigation) ────────────────────────────────────
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _navIndex = 0;

  void _showAIChat(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        builder: (_, controller) => Column(
          children: [
            const SizedBox(height: 8),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.mutedForeground.withOpacity(0.4), borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            const Text('Trade AI', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.foreground)),
            const SizedBox(height: 8),
            Text('Ask me anything about stocks, markets, or trading', style: TextStyle(fontSize: 12, color: AppColors.mutedForeground)),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                child: Row(
                  children: [
                    Expanded(child: Text('Type your question...', style: TextStyle(fontSize: 13, color: AppColors.mutedForeground))),
                    Icon(Icons.send_rounded, color: AppColors.primary, size: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _navIndex == 1 ? 1 : _navIndex == 3 ? 2 : 0,
            children: [
              HomeScreen(navIndex: _navIndex, onNavChanged: (i) => setState(() => _navIndex = i)),
              const WatchlistScreen(),
              const PortfolioScreen(),
            ],
          ),
          Positioned(
            bottom: 16, left: 16, right: 16,
            child: _BottomNav(
              activeIndex: _navIndex,
              onTap: (i) {
                if (i == 2) {
                  _showAIChat(context);
                } else {
                  setState(() => _navIndex = i);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}


class HomeScreen extends StatefulWidget {
  final int navIndex;
  final ValueChanged<int> onNavChanged;
  const HomeScreen({super.key, required this.navIndex, required this.onNavChanged});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  bool _topUpVisible = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _loading = false);
    });
  }

  Future<void> _onRefresh() async {
    setState(() => _loading = true);
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppColors.primary,
          backgroundColor: AppColors.card,
          child: _loading ? const _HomeSkeleton() : _buildContent(),
        ),
        if (!_loading && _topUpVisible)
          Positioned(
            bottom: 80, left: 16, right: 16,
            child: _TopUpBanner(onDismiss: () => setState(() => _topUpVisible = false)),
          ),
      ],
    );
  }

  Widget _buildContent() {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        const SliverToBoxAdapter(child: _MarketTicker()),
        const SliverToBoxAdapter(child: _HeaderPortfolio()),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 112),
            child: Column(
              children: const [
                _QuickActions(),
                SizedBox(height: 24),
                _PromoBanner(),
                SizedBox(height: 24),
                _TopMovers(),
                SizedBox(height: 24),
                _MutualFunds(),
                SizedBox(height: 24),
                _IPOSection(),
                SizedBox(height: 24),
                _ResearchIdeas(),
                SizedBox(height: 24),
                _CuratedScreens(),
                SizedBox(height: 24),
                _InvestmentProducts(),
                SizedBox(height: 24),
                _MostTrackedSmallcaps(),
                SizedBox(height: 24),
                _WealthBaskets(),
                SizedBox(height: 24),
                _NewsInsights(),
              ],
            ),
          ),
        ),
      ],
    );
}

// ─── Portfolio Screen ───────────────────────────────────────────
class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key});
  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  bool _visible = true;
  int _tab = 0; // 0=holdings, 1=positions

  static const _holdings = [
    {'name': 'RELIANCE', 'fullName': 'Reliance Industries', 'qty': 25, 'avg': 2450.0, 'ltp': 2890.45, 'init': 'R', 'color': 0xFF3B82F6},
    {'name': 'TCS', 'fullName': 'Tata Consultancy', 'qty': 10, 'avg': 3600.0, 'ltp': 3945.20, 'init': 'T', 'color': 0xFF06B6D4},
    {'name': 'INFY', 'fullName': 'Infosys Ltd', 'qty': 30, 'avg': 1750.0, 'ltp': 1892.30, 'init': 'I', 'color': 0xFF10B981},
    {'name': 'HDFC BANK', 'fullName': 'HDFC Bank Ltd', 'qty': 15, 'avg': 1580.0, 'ltp': 1654.80, 'init': 'H', 'color': 0xFFEF4444},
    {'name': 'TATA STEEL', 'fullName': 'Tata Steel Ltd', 'qty': 100, 'avg': 125.0, 'ltp': 148.50, 'init': 'T', 'color': 0xFF8B5CF6},
    {'name': 'BAJAJ FIN', 'fullName': 'Bajaj Finance', 'qty': 5, 'avg': 7100.0, 'ltp': 7234.15, 'init': 'B', 'color': 0xFFF59E0B},
    {'name': 'BHARTI', 'fullName': 'Bharti Airtel', 'qty': 20, 'avg': 980.0, 'ltp': 1120.75, 'init': 'B', 'color': 0xFF6366F1},
  ];

  static const _positions = [
    {'name': 'NIFTY 24-Feb-26 49000 CE', 'qty': 400, 'avg': 0.60, 'ltp': 16.4, 'ltpChange': -3.11, 'value': 71193.0, 'type': 'Sell', 'margin': 'NRML', 'exchange': 'NSE', 'color': 0xFFEF4444},
    {'name': 'BANKNIFTY 24-Feb-26 50500 CE', 'qty': 400, 'avg': 0.60, 'ltp': 14.50, 'ltpChange': -3.11, 'value': 63730.0, 'type': 'Buy', 'margin': 'CF', 'exchange': 'NSE', 'color': 0xFF10B981},
    {'name': 'ASTRAL', 'qty': 1000, 'avg': 1274.86, 'ltp': 122.68, 'ltpChange': -3.11, 'value': 12258.0, 'type': 'Buy', 'margin': 'Normal', 'exchange': 'BSE', 'color': 0xFF3B82F6},
  ];

  String _fmt(double n) => '₹${n.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

  double get _totalInvested => _holdings.fold(0.0, (s, h) => s + (h['qty'] as int) * (h['avg'] as double));
  double get _totalCurrent => _holdings.fold(0.0, (s, h) => s + (h['qty'] as int) * (h['ltp'] as double));
  double get _totalPnL => _totalCurrent - _totalInvested;
  String get _totalPnLPct => ((_totalPnL / _totalInvested) * 100).toStringAsFixed(2);

  static const double _overallMTM = 36472;
  static const double _realizedPnL = 48230;
  static const double _unrealizedPnL = 8215;
  static const double _charges = 1245;
  static const double _todayPnL = 4521.30;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: CustomScrollView(
        slivers: [
          // Header
          SliverToBoxAdapter(child: _buildHeader()),
          // Tabs
          SliverToBoxAdapter(child: _buildTabs()),
          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              child: _tab == 0 ? _buildHoldings() : _buildPositions(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [AppColors.headerGradientStart, AppColors.headerGradientMid, AppColors.headerGradientEnd],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Title bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Portfolio', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                  Row(children: [
                    _headerIcon(_visible ? Icons.visibility_rounded : Icons.visibility_off_rounded, () => setState(() => _visible = !_visible)),
                    _headerIcon(Icons.settings_rounded, () {}),
                  ]),
                ],
              ),
            ),
            // Summary card
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _tab == 1 ? 'OVERALL MTM' : 'CURRENT VALUE',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.45), letterSpacing: 0.8),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.trending_up_rounded, size: 12, color: AppColors.accent),
                            const SizedBox(width: 4),
                            Text('+$_totalPnLPct%', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.accent)),
                          ]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _tab == 1
                          ? (_visible ? '${_overallMTM >= 0 ? '+' : ''}${_fmt(_overallMTM)}' : '₹ ••••••')
                          : (_visible ? _fmt(_totalCurrent) : '₹ ••••••'),
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5),
                    ),
                    const SizedBox(height: 12),
                    Container(height: 1, color: Colors.white.withOpacity(0.08)),
                    const SizedBox(height: 12),
                    _tab == 1 ? _buildPositionStats() : _buildHoldingStats(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHoldingStats() {
    return Row(children: [
      _statItem('INVESTED', _visible ? _fmt(_totalInvested) : '••••', Colors.white.withOpacity(0.8)),
      _statItem('TOTAL P&L', _visible ? '+${_fmt(_totalPnL)}' : '••••', AppColors.accent),
      _statItem('TODAY', _visible ? '+${_fmt(_todayPnL)}' : '••••', AppColors.accent),
    ]);
  }

  Widget _buildPositionStats() {
    return Row(children: [
      _statItem('REALIZED', _visible ? '+${_fmt(_realizedPnL)}' : '••••', AppColors.accent),
      _statItem('UNREALIZED', _visible ? '+${_fmt(_unrealizedPnL)}' : '••••', AppColors.accent),
      _statItem('CHARGES', _visible ? _fmt(_charges) : '••••', Colors.white.withOpacity(0.8)),
    ]);
  }

  Widget _statItem(String label, String value, Color valueColor) {
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: Colors.white.withOpacity(0.35), letterSpacing: 0.5)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: valueColor)),
      ]),
    );
  }

  Widget _headerIcon(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36, width: 36,
        margin: const EdgeInsets.only(left: 4),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: 18, color: Colors.white.withOpacity(0.7)),
      ),
    );
  }

  Widget _buildTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(8)),
        child: Row(children: [
          _tabButton('Holdings (${_holdings.length})', Icons.bar_chart_rounded, 0),
          _tabButton('Positions (${_positions.length})', Icons.pie_chart_rounded, 1),
        ]),
      ),
    );
  }

  Widget _tabButton(String label, IconData icon, int index) {
    final active = _tab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? AppColors.card : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            boxShadow: active ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)] : null,
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 14, color: active ? AppColors.foreground : AppColors.mutedForeground),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? AppColors.foreground : AppColors.mutedForeground)),
          ]),
        ),
      ),
    );
  }

  Widget _buildHoldings() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: _holdings.asMap().entries.map((e) {
          final i = e.key;
          final h = e.value;
          final qty = h['qty'] as int;
          final avg = h['avg'] as double;
          final ltp = h['ltp'] as double;
          final invested = qty * avg;
          final current = qty * ltp;
          final pnl = current - invested;
          final pnlPct = ((pnl / invested) * 100).toStringAsFixed(1);
          final isUp = pnl >= 0;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              border: i < _holdings.length - 1 ? Border(bottom: BorderSide(color: AppColors.border.withOpacity(0.5))) : null,
            ),
            child: Row(children: [
              Container(
                height: 32, width: 32,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Color(h['color'] as int)),
                child: Center(child: Text(h['init'] as String, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(h['name'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                  const SizedBox(height: 2),
                  Text('$qty shares · Avg ${_fmt(avg)}', style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(_visible ? _fmt(current) : '••••', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                const SizedBox(height: 2),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(isUp ? Icons.arrow_outward_rounded : Icons.south_east_rounded, size: 12, color: isUp ? AppColors.positive : AppColors.negative),
                  const SizedBox(width: 2),
                  Text(
                    _visible ? '${isUp ? '+' : ''}${_fmt(pnl)} ($pnlPct%)' : '••••',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isUp ? AppColors.positive : AppColors.negative),
                  ),
                ]),
              ]),
            ]),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPositions() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: _positions.asMap().entries.map((e) {
          final i = e.key;
          final p = e.value;
          final isBuy = p['type'] == 'Buy';

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              border: i < _positions.length - 1 ? Border(bottom: BorderSide(color: AppColors.border.withOpacity(0.5))) : null,
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(p['name'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.foreground))),
                Text(_fmt((p['value'] as num).toDouble()), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.foreground)),
              ]),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('${p['qty']} Qty × Avg ${(p['avg'] as num).toStringAsFixed(2)}', style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
                Text(
                  'LTP ${p['ltp']} (${p['ltpChange']}%)',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: (p['ltpChange'] as num) >= 0 ? AppColors.positive : AppColors.negative),
                ),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                _positionTag(p['type'] as String, isBuy ? AppColors.positive : AppColors.negative),
                const SizedBox(width: 6),
                _positionTag(p['margin'] as String, null),
                const SizedBox(width: 6),
                _positionTag(p['exchange'] as String, null),
              ]),
            ]),
          );
        }).toList(),
      ),
    );
  }

  Widget _positionTag(String label, Color? color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color != null ? color.withOpacity(0.1) : AppColors.muted,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color ?? AppColors.mutedForeground)),
    );
  }
}

// ─── Skeleton ───────────────────────────────────────────────────
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();
  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Container(height: 36, color: AppColors.card),
        Container(
          height: 200,
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [AppColors.headerGradientStart, AppColors.headerGradientEnd]),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _shimmer(120, 14),
                const SizedBox(height: 24),
                _shimmer(double.infinity, 60, radius: 12),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: List.generate(5, (_) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _shimmer(double.infinity, 48, radius: 12),
            )),
          ),
        ),
      ],
    );
  }

  static Widget _shimmer(double w, double h, {double radius = 8}) {
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: AppColors.muted.withOpacity(0.6),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

// ─── 1. Market Ticker ───────────────────────────────────────────
class _MarketTicker extends StatelessWidget {
  const _MarketTicker();

  static const _indices = [
    {'name': 'NIFTY 50', 'value': '24,857', 'change': '+0.62%', 'up': true},
    {'name': 'SENSEX', 'value': '81,709', 'change': '+0.58%', 'up': true},
    {'name': 'BANK NIFTY', 'value': '51,243', 'change': '-0.23%', 'up': false},
    {'name': 'NIFTY IT', 'value': '38,120', 'change': '+1.12%', 'up': true},
    {'name': 'NIFTY FIN', 'value': '23,456', 'change': '-0.41%', 'up': false},
  ];

  @override
  Widget build(BuildContext context) {
    final items = [..._indices, ..._indices];
    return Container(
      color: AppColors.card,
      height: 36,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        itemBuilder: (_, i) {
          final idx = items[i];
          final up = idx['up'] as bool;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border(right: BorderSide(color: AppColors.border.withOpacity(0.4), width: 1)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(idx['name'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.foreground)),
                const SizedBox(width: 8),
                Text(idx['value'] as String, style: TextStyle(fontSize: 12, color: AppColors.mutedForeground)),
                const SizedBox(width: 4),
                Icon(up ? Icons.trending_up : Icons.trending_down, size: 12, color: up ? AppColors.positive : AppColors.negative),
                const SizedBox(width: 2),
                Text(idx['change'] as String, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: up ? AppColors.positive : AppColors.negative)),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─── 2. Header Portfolio ────────────────────────────────────────
class _HeaderPortfolio extends StatefulWidget {
  const _HeaderPortfolio();
  @override
  State<_HeaderPortfolio> createState() => _HeaderPortfolioState();
}

class _HeaderPortfolioState extends State<_HeaderPortfolio> {
  bool _visible = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.headerGradientStart, AppColors.headerGradientMid, AppColors.headerGradientEnd],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: Column(
        children: [
          // Header row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Container(
                  height: 36, width: 36,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.15), border: Border.all(color: Colors.white.withOpacity(0.1), width: 2)),
                  child: const Center(child: Text('RS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12))),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Good morning', style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.4), fontWeight: FontWeight.w500)),
                    const Text('Rahul S.', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                  ],
                ),
                const Spacer(),
                _headerIcon(Icons.wb_sunny_outlined),
                _headerIcon(Icons.search),
                Stack(
                  children: [
                    _headerIcon(Icons.notifications_outlined),
                    Positioned(top: 6, right: 6, child: Container(height: 8, width: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.accent, border: Border.all(color: AppColors.headerGradientMid, width: 2)))),
                  ],
                ),
              ],
            ),
          ),
          // Portfolio card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('PORTFOLIO VALUE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.45), letterSpacing: 1.2)),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => setState(() => _visible = !_visible),
                        child: Icon(_visible ? Icons.visibility : Icons.visibility_off, size: 14, color: Colors.white.withOpacity(0.35)),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.trending_up, size: 12, color: AppColors.accent),
                            SizedBox(width: 4),
                            Text('+2.01%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.accent)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(_visible ? '₹12,45,890' : '₹ ••••••', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5)),
                  const SizedBox(height: 12),
                  Container(height: 1, color: Colors.white.withOpacity(0.08)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _portfolioStat('INVESTED', _visible ? '₹10,21,540' : '••••', false),
                      const SizedBox(width: 20),
                      _portfolioStat('RETURNS', _visible ? '+₹2,24,350' : '••••', true),
                      const Spacer(),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('View Portfolio', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.45))),
                          Icon(Icons.chevron_right, size: 14, color: Colors.white.withOpacity(0.45)),
                        ],
                      ),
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

  Widget _headerIcon(IconData icon) {
    return SizedBox(
      height: 36, width: 36,
      child: IconButton(
        onPressed: () {},
        icon: Icon(icon, size: 18, color: Colors.white.withOpacity(0.7)),
        padding: EdgeInsets.zero,
      ),
    );
  }

  Widget _portfolioStat(String label, String value, bool accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: Colors.white.withOpacity(0.35), letterSpacing: 0.8)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: accent ? AppColors.accent : Colors.white.withOpacity(0.8))),
      ],
    );
  }
}

// ─── 3. Quick Actions ──────────────────────────────────────────
class _QuickActions extends StatelessWidget {
  const _QuickActions();

  static const _actions = [
    {'icon': Icons.bar_chart, 'label': 'Stocks', 'c1': 0xFF3B82F6, 'c2': 0xFF2563EB},
    {'icon': Icons.swap_horiz, 'label': 'Mutual Funds', 'c1': 0xFF10B981, 'c2': 0xFF059669},
    {'icon': Icons.account_balance_wallet, 'label': 'IPO', 'c1': 0xFFF97316, 'c2': 0xFFEA580C},
    {'icon': Icons.pie_chart, 'label': 'F&O', 'c1': 0xFF8B5CF6, 'c2': 0xFF7C3AED},
    {'icon': Icons.trending_up, 'label': 'SIP', 'c1': 0xFF06B6D4, 'c2': 0xFF0891B2},
    {'icon': Icons.description, 'label': 'Research', 'c1': 0xFFEC4899, 'c2': 0xFFDB2777},
    {'icon': Icons.bolt, 'label': 'Trade', 'c1': 0xFFF59E0B, 'c2': 0xFFD97706},
    {'icon': Icons.business, 'label': 'Baskets', 'c1': 0xFF6366F1, 'c2': 0xFF4F46E5},
    {'icon': Icons.card_giftcard, 'label': 'Refer', 'c1': 0xFFF43F5E, 'c2': 0xFFE11D48},
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('PRODUCTS & TOOLS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 1.5)),
          const SizedBox(height: 12),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16),
              itemCount: _actions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (_, i) {
                final a = _actions[i];
                return Column(
                  children: [
                    Container(
                      height: 48, width: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(a['c1'] as int), Color(a['c2'] as int)]),
                        boxShadow: [BoxShadow(color: Color(a['c1'] as int).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
                      ),
                      child: Icon(a['icon'] as IconData, size: 20, color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    Text(a['label'] as String, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.mutedForeground), textAlign: TextAlign.center),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 4. Promo Banner ────────────────────────────────────────────
class _PromoBanner extends StatefulWidget {
  const _PromoBanner();
  @override
  State<_PromoBanner> createState() => _PromoBannerState();
}

class _PromoBannerState extends State<_PromoBanner> {
  final _controller = PageController(viewportFraction: 0.85);
  int _active = 0;

  static const _banners = [
    {'title': 'Activate your MTF Now', 'subtitle': 'Get up to 4x leverage on 700+ stocks. Trade bigger!', 'c1': 0xFF0F0F83, 'c2': 0xFF2D2DB0, 'c3': 0xFF4C4CCC, 'icon': Icons.bolt, 'cta': 'Activate'},
    {'title': 'Start SIP with ₹100', 'subtitle': 'Build wealth systematically. Top funds, zero commission.', 'c1': 0xFF0B6E4F, 'c2': 0xFF0F9D6E, 'c3': 0xFF14CC8E, 'icon': Icons.trending_up, 'cta': 'Start Now'},
    {'title': 'Refer & Earn ₹500', 'subtitle': 'Invite friends to PL Capital. Both of you earn rewards!', 'c1': 0xFF8B3A0F, 'c2': 0xFFCC6B2E, 'c3': 0xFFE89A4C, 'icon': Icons.card_giftcard, 'cta': 'Refer Now'},
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 120,
          child: PageView.builder(
            controller: _controller,
            onPageChanged: (i) => setState(() => _active = i),
            itemCount: _banners.length,
            itemBuilder: (_, i) {
              final b = _banners[i];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(colors: [Color(b['c1'] as int), Color(b['c2'] as int), Color(b['c3'] as int)]),
                  ),
                  child: Stack(
                    children: [
                      Positioned(top: -32, right: -32, child: Container(width: 112, height: 112, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.05)))),
                      Positioned(bottom: -24, left: -16, child: Container(width: 64, height: 64, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.05)))),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        height: 24, width: 24,
                                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: Colors.white.withOpacity(0.15)),
                                        child: Icon(b['icon'] as IconData, size: 14, color: Colors.white),
                                      ),
                                      const SizedBox(width: 6),
                                      Text('PROMO', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.5), letterSpacing: 1.2)),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(b['title'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white, height: 1.2)),
                                  const SizedBox(height: 4),
                                  Text(b['subtitle'] as String, style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.55), height: 1.4), maxLines: 2),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(b['cta'] as String, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
                                        const SizedBox(width: 4),
                                        const Icon(Icons.chevron_right, size: 12, color: Colors.white),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              width: 80, height: 80,
                              decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: Colors.white.withOpacity(0.1), border: Border.all(color: Colors.white.withOpacity(0.1), width: 2)),
                              child: Icon(b['icon'] as IconData, size: 32, color: Colors.white.withOpacity(0.3)),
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
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (i) => AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            height: 6,
            width: _active == i ? 20 : 6,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              color: _active == i ? AppColors.primary : AppColors.mutedForeground.withOpacity(0.3),
            ),
          )),
        ),
      ],
    );
  }
}

// ─── 5. Top Movers ──────────────────────────────────────────────
class _TopMovers extends StatefulWidget {
  const _TopMovers();
  @override
  State<_TopMovers> createState() => _TopMoversState();
}

class _TopMoversState extends State<_TopMovers> {
  bool _showGainers = true;

  static const _logoColors = [Color(0xFF3B82F6), Color(0xFF10B981), Color(0xFFF97316), Color(0xFF8B5CF6)];

  static const _gainers = [
    {'name': 'TATA STEEL', 'cap': 'Large Cap', 'price': '₹148.50', 'change': '+5.2%', 'init': 'T', 'data': [10,12,11,15,14,18,20,22]},
    {'name': 'INFOSYS', 'cap': 'Large Cap', 'price': '₹1,892', 'change': '+3.8%', 'init': 'I', 'data': [20,19,22,21,24,23,26,28]},
    {'name': 'HDFC BANK', 'cap': 'Large Cap', 'price': '₹1,654', 'change': '+2.9%', 'init': 'H', 'data': [15,16,14,17,18,17,19,20]},
    {'name': 'RELIANCE', 'cap': 'Large Cap', 'price': '₹2,890', 'change': '+2.1%', 'init': 'R', 'data': [30,29,31,32,31,33,34,35]},
  ];

  static const _losers = [
    {'name': 'WIPRO', 'cap': 'Mid Cap', 'price': '₹412.60', 'change': '-3.1%', 'init': 'W', 'data': [25,24,22,23,20,19,18,17]},
    {'name': 'ADANI ENT', 'cap': 'Large Cap', 'price': '₹2,340', 'change': '-2.8%', 'init': 'A', 'data': [40,38,39,36,35,33,34,32]},
    {'name': 'BHARTI TEL', 'cap': 'Large Cap', 'price': '₹1,120', 'change': '-2.3%', 'init': 'B', 'data': [28,27,26,27,25,24,23,22]},
    {'name': 'ICICI BANK', 'cap': 'Large Cap', 'price': '₹1,087', 'change': '-1.9%', 'init': 'I', 'data': [22,21,22,20,21,19,20,19]},
  ];

  @override
  Widget build(BuildContext context) {
    final stocks = _showGainers ? _gainers : _losers;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Row(
            children: [
              const Text('Markets & Watchlist', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    _tabButton('Gainers', _showGainers, AppColors.positive, () => setState(() => _showGainers = true)),
                    _tabButton('Losers', !_showGainers, AppColors.negative, () => setState(() => _showGainers = false)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _cardContainer(
            children: stocks.asMap().entries.map((e) {
              final i = e.key;
              final s = e.value;
              final data = (s['data'] as List).cast<int>().map((v) => v.toDouble()).toList();
              return _listTile(
                leading: _circleInitial(s['init'] as String, _logoColors[i % 4]),
                title: s['name'] as String,
                subtitle: s['cap'] as String,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 50, height: 24, child: CustomPaint(painter: _SparklinePainter(data: data, positive: _showGainers))),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(s['price'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                        Text(s['change'] as String, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _showGainers ? AppColors.positive : AppColors.negative)),
                      ],
                    ),
                  ],
                ),
                isLast: i == stocks.length - 1,
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Text('View All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
              SizedBox(width: 2),
              Icon(Icons.chevron_right, size: 14, color: AppColors.primary),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tabButton(String label, bool active, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: active ? color : Colors.transparent, borderRadius: BorderRadius.circular(6)),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: active ? Colors.white : AppColors.mutedForeground)),
      ),
    );
  }
}

// ─── Sparkline Painter ──────────────────────────────────────────
class _SparklinePainter extends CustomPainter {
  final List<double> data;
  final bool positive;
  _SparklinePainter({required this.data, required this.positive});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final mn = data.reduce(min);
    final mx = data.reduce(max);
    final range = mx - mn == 0 ? 1.0 : mx - mn;
    final paint = Paint()
      ..color = positive ? AppColors.positive : AppColors.negative
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    for (var i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final y = size.height - ((data[i] - mn) / range) * (size.height - 4) - 2;
      if (i == 0) path.moveTo(x, y); else path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) => old.data != data || old.positive != positive;
}

// ─── 6. Mutual Funds ────────────────────────────────────────────
class _MutualFunds extends StatelessWidget {
  const _MutualFunds();

  static const _colors = [Color(0xFFEF4444), Color(0xFF2563EB), Color(0xFFF59E0B), Color(0xFF16A34A)];
  static const _funds = [
    {'name': 'Axis Bluechip Fund', 'category': 'Large Cap', 'nav': '₹52.34', 'returns': '+18.4%', 'init': 'A'},
    {'name': 'Mirae Asset Emerging', 'category': 'Large & Mid', 'nav': '₹98.12', 'returns': '+22.7%', 'init': 'M'},
    {'name': 'SBI Small Cap Fund', 'category': 'Small Cap', 'nav': '₹142.80', 'returns': '+28.1%', 'init': 'S'},
    {'name': 'HDFC Mid-Cap Opp.', 'category': 'Mid Cap', 'nav': '₹76.45', 'returns': '+19.8%', 'init': 'H'},
  ];

  @override
  Widget build(BuildContext context) {
    return _sectionWithHeader(
      title: 'Mutual Funds',
      action: 'Explore',
      child: _cardContainer(
        children: _funds.asMap().entries.map((e) {
          final i = e.key;
          final f = e.value;
          return _listTile(
            leading: _circleInitial(f['init'] as String, _colors[i]),
            title: f['name'] as String,
            subtitle: '${f['category']} · NAV ${f['nav']}',
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.trending_up, size: 12, color: AppColors.positive),
                  const SizedBox(width: 2),
                  Text(f['returns'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.positive)),
                ]),
                Text('3Y Returns', style: TextStyle(fontSize: 10, color: AppColors.mutedForeground)),
              ],
            ),
            isLast: i == _funds.length - 1,
          );
        }).toList(),
      ),
    );
  }
}

// ─── 7. IPO Section ─────────────────────────────────────────────
class _IPOSection extends StatelessWidget {
  const _IPOSection();

  static const _ipos = [
    {'name': 'Hyundai Motor India', 'price': '₹1,960', 'size': '₹27,870 Cr', 'status': 'open', 'days': '2 days left', 'subscribed': '3.2x', 'init': 'H', 'color': 0xFF3B82F6},
    {'name': 'Swiggy Ltd', 'price': '₹390', 'size': '₹11,700 Cr', 'status': 'upcoming', 'days': 'Opens Mar 10', 'subscribed': null, 'init': 'S', 'color': 0xFFF97316},
    {'name': 'NTPC Green Energy', 'price': '₹108', 'size': '₹10,000 Cr', 'status': 'open', 'days': '1 day left', 'subscribed': '6.8x', 'init': 'N', 'color': 0xFF16A34A},
  ];

  @override
  Widget build(BuildContext context) {
    return _sectionWithHeader(
      title: 'IPOs',
      action: 'View All',
      child: _cardContainer(
        children: _ipos.asMap().entries.map((e) {
          final i = e.key;
          final ipo = e.value;
          final isOpen = ipo['status'] == 'open';
          return _listTile(
            leading: _circleInitial(ipo['init'] as String, Color(ipo['color'] as int)),
            titleWidget: Row(
              children: [
                Flexible(child: Text(ipo['name'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.foreground), overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: isOpen ? AppColors.positive.withOpacity(0.15) : AppColors.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(isOpen ? 'OPEN' : 'UPCOMING', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: isOpen ? AppColors.positive : AppColors.primary)),
                ),
              ],
            ),
            subtitle: '${ipo['price']} · ${ipo['size']}${ipo['subscribed'] != null ? ' · ${ipo['subscribed']} subscribed' : ''}',
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.access_time, size: 12, color: AppColors.mutedForeground),
                  const SizedBox(width: 2),
                  Text(ipo['days'] as String, style: TextStyle(fontSize: 10, color: AppColors.mutedForeground)),
                ]),
                if (isOpen) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: const [
                      Icon(Icons.bolt, size: 12, color: Colors.white),
                      SizedBox(width: 2),
                      Text('Apply', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
                    ]),
                  ),
                ],
              ],
            ),
            isLast: i == _ipos.length - 1,
          );
        }).toList(),
      ),
    );
  }
}

// ─── 8. Research Ideas ──────────────────────────────────────────
class _ResearchIdeas extends StatelessWidget {
  const _ResearchIdeas();

  static const _ideas = [
    {'type': 'BUY', 'stock': 'RELIANCE', 'target': '₹3,100', 'current': '₹2,890', 'upside': '+7.3%', 'reason': 'Strong Q3 results, Jio subscriber growth', 'date': '04 Mar'},
    {'type': 'BUY', 'stock': 'TATA MOTORS', 'target': '₹780', 'current': '₹698', 'upside': '+11.7%', 'reason': 'EV segment momentum, JLR recovery', 'date': '03 Mar'},
    {'type': 'SELL', 'stock': 'PAYTM', 'target': '₹320', 'current': '₹410', 'upside': '-22.0%', 'reason': 'Regulatory concerns, profitability timeline', 'date': '02 Mar'},
  ];

  @override
  Widget build(BuildContext context) {
    return _sectionWithHeader(
      title: 'Research Ideas',
      action: 'View All',
      child: _cardContainer(
        children: _ideas.asMap().entries.map((e) {
          final i = e.key;
          final idea = e.value;
          final isBuy = idea['type'] == 'BUY';
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              border: i < _ideas.length - 1 ? Border(bottom: BorderSide(color: AppColors.border.withOpacity(0.5))) : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isBuy ? AppColors.positive.withOpacity(0.15) : AppColors.negative.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(idea['type'] as String, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isBuy ? AppColors.positive : AppColors.negative)),
                    ),
                    const SizedBox(width: 8),
                    Text(idea['stock'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                    const Spacer(),
                    Text(idea['date'] as String, style: TextStyle(fontSize: 10, color: AppColors.mutedForeground)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(idea['reason'] as String, style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _priceCol('Current', idea['current'] as String),
                    const SizedBox(width: 16),
                    _priceCol('Target', idea['target'] as String),
                    const Spacer(),
                    Text(idea['upside'] as String, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: isBuy ? AppColors.positive : AppColors.negative)),
                  ],
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _priceCol(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: AppColors.mutedForeground)),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.foreground)),
      ],
    );
  }
}

// ─── 9. Curated Screens ─────────────────────────────────────────
class _CuratedScreens extends StatelessWidget {
  const _CuratedScreens();

  static const _screens = [
    {'name': 'Stock Screener', 'icon': Icons.bar_chart, 'desc': 'Filter stocks by fundamentals'},
    {'name': 'Mutual Funds', 'icon': Icons.pie_chart, 'desc': 'Compare and analyze funds'},
    {'name': 'Market Heatmap', 'icon': Icons.show_chart, 'desc': 'Visualize market movements'},
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Row(
            children: [
              const Text('Curated Screens & Shots', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
              const Spacer(),
              Container(
                height: 24, width: 24,
                decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.muted),
                child: const Icon(Icons.add, size: 14, color: AppColors.foreground),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _cardContainer(
            children: _screens.asMap().entries.map((e) {
              final i = e.key;
              final s = e.value;
              return _listTile(
                leading: Container(
                  height: 36, width: 36,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: AppColors.primary.withOpacity(0.1)),
                  child: Icon(s['icon'] as IconData, size: 16, color: AppColors.primary),
                ),
                title: s['name'] as String,
                subtitle: s['desc'] as String,
                trailing: Icon(Icons.keyboard_arrow_down, size: 16, color: AppColors.mutedForeground),
                isLast: i == _screens.length - 1,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ─── 10. Investment Products ────────────────────────────────────
class _InvestmentProducts extends StatelessWidget {
  const _InvestmentProducts();

  static const _products = [
    {'name': 'Ready-made Portfolios', 'icon': Icons.work, 'color': 0xFF8B5CF6},
    {'name': 'Fixed Deposits', 'icon': Icons.business, 'color': 0xFF10B981},
    {'name': 'Insurance', 'icon': Icons.shield, 'color': 0xFFF97316},
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Investment Products', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16),
              itemCount: _products.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final p = _products[i];
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 32, width: 32,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: Color(p['color'] as int)),
                        child: Icon(p['icon'] as IconData, size: 16, color: Colors.white),
                      ),
                      const SizedBox(width: 8),
                      Text(p['name'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.foreground)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 11. Most Tracked Smallcaps ─────────────────────────────────
class _MostTrackedSmallcaps extends StatelessWidget {
  const _MostTrackedSmallcaps();

  static const _stocks = [
    {'name': 'Deepak Nitrite', 'price': '₹2,145', 'change': '+4.2%', 'up': true, 'init': 'D', 'color': 0xFFEC4899},
    {'name': 'Navin Fluorine', 'price': '₹3,890', 'change': '+3.1%', 'up': true, 'init': 'N', 'color': 0xFF06B6D4},
    {'name': 'Clean Science', 'price': '₹1,456', 'change': '-1.8%', 'up': false, 'init': 'C', 'color': 0xFFF59E0B},
    {'name': 'Astral Ltd', 'price': '₹1,987', 'change': '+2.5%', 'up': true, 'init': 'A', 'color': 0xFF6366F1},
    {'name': 'Alkyl Amines', 'price': '₹2,340', 'change': '+1.9%', 'up': true, 'init': 'A', 'color': 0xFF10B981},
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              children: const [
                Text('Most Tracked Smallcaps', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                Spacer(),
                Text('See All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                SizedBox(width: 2),
                Icon(Icons.chevron_right, size: 14, color: AppColors.primary),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 110,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16),
              itemCount: _stocks.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final s = _stocks[i];
                final up = s['up'] as bool;
                return Container(
                  width: 144,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            height: 32, width: 32,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: Color(s['color'] as int)),
                            child: Center(child: Text(s['init'] as String, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(s['name'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.foreground), overflow: TextOverflow.ellipsis)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(s['price'] as String, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(up ? Icons.trending_up : Icons.trending_down, size: 12, color: up ? AppColors.positive : AppColors.negative),
                          const SizedBox(width: 2),
                          Text(s['change'] as String, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: up ? AppColors.positive : AppColors.negative)),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 12. Wealth Baskets ─────────────────────────────────────────
class _WealthBaskets extends StatefulWidget {
  const _WealthBaskets();
  @override
  State<_WealthBaskets> createState() => _WealthBasketsState();
}

class _WealthBasketsState extends State<_WealthBaskets> {
  bool _expanded = true;

  static const _baskets = [
    {'name': 'Blue Chip Leaders', 'stocks': 15, 'returns': '+18.4%', 'minInvest': '₹50,000'},
    {'name': 'IT Growth Pack', 'stocks': 10, 'returns': '+24.1%', 'minInvest': '₹25,000'},
    {'name': 'Green Energy', 'stocks': 8, 'returns': '+31.2%', 'minInvest': '₹15,000'},
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Row(
              children: [
                const Text('Wealth Baskets', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                const Spacer(),
                Text('Explore', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                const SizedBox(width: 2),
                Icon(_expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 14, color: AppColors.primary),
              ],
            ),
          ),
          if (_expanded) ...[
            const SizedBox(height: 12),
            _cardContainer(
              children: _baskets.asMap().entries.map((e) {
                final i = e.key;
                final b = e.value;
                return _listTile(
                  title: b['name'] as String,
                  subtitle: '${b['stocks']} Stocks · Min ${b['minInvest']}',
                  trailing: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.trending_up, size: 12, color: AppColors.positive),
                        const SizedBox(width: 2),
                        Text(b['returns'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.positive)),
                      ]),
                      Text('1Y Returns', style: TextStyle(fontSize: 10, color: AppColors.mutedForeground)),
                    ],
                  ),
                  isLast: i == _baskets.length - 1,
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── 13. News & Insights ────────────────────────────────────────
class _NewsInsights extends StatefulWidget {
  const _NewsInsights();
  @override
  State<_NewsInsights> createState() => _NewsInsightsState();
}

class _NewsInsightsState extends State<_NewsInsights> {
  String _activeTab = 'All';

  static const _tabs = ['All', 'Earnings', 'Corp Actions', 'Dividends'];
  static const _news = [
    {'tag': 'Markets', 'title': 'Nifty crosses 23,000 for first time amid strong FII inflows', 'time': '2h ago', 'trending': true, 'category': 'All'},
    {'tag': 'Earnings', 'title': 'Tata Steel Q3 results: Net profit jumps 42% YoY on better realisations', 'time': '4h ago', 'trending': false, 'category': 'Earnings'},
    {'tag': 'Economy', 'title': 'RBI keeps repo rate unchanged at 6.5% for 6th consecutive time', 'time': '6h ago', 'trending': true, 'category': 'All'},
    {'tag': 'IPO', 'title': 'Hyundai India IPO subscribed 3.2x on day 2; retail portion fills up', 'time': '8h ago', 'trending': false, 'category': 'Corp Actions'},
    {'tag': 'Dividends', 'title': 'Infosys declares ₹18 per share interim dividend for FY26', 'time': '10h ago', 'trending': false, 'category': 'Dividends'},
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _activeTab == 'All' ? _news : _news.where((n) => n['category'] == _activeTab || n['tag'] == _activeTab).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Row(
            children: [
              const Text("Today's News & Events", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
              const Spacer(),
              const Text('More', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
              const SizedBox(width: 2),
              const Icon(Icons.chevron_right, size: 14, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _tabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final tab = _tabs[i];
                final active = _activeTab == tab;
                return GestureDetector(
                  onTap: () => setState(() => _activeTab = tab),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : AppColors.muted,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(tab, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: active ? Colors.white : AppColors.mutedForeground)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          _cardContainer(
            children: filtered.asMap().entries.map((e) {
              final i = e.key;
              final item = e.value;
              final trending = item['trending'] as bool;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  border: i < filtered.length - 1 ? Border(bottom: BorderSide(color: AppColors.border.withOpacity(0.5))) : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                          child: Text(item['tag'] as String, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary)),
                        ),
                        if (trending) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.trending_up, size: 12, color: AppColors.positive),
                          const SizedBox(width: 2),
                          const Text('Trending', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.positive)),
                        ],
                        const Spacer(),
                        Icon(Icons.access_time, size: 12, color: AppColors.mutedForeground),
                        const SizedBox(width: 2),
                        Text(item['time'] as String, style: TextStyle(fontSize: 10, color: AppColors.mutedForeground)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(item['title'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.newsHeadline, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ─── 14. TopUp Banner ───────────────────────────────────────────
class _TopUpBanner extends StatelessWidget {
  final VoidCallback onDismiss;
  const _TopUpBanner({required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            height: 40, width: 40,
            decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.accent.withOpacity(0.15)),
            child: const Icon(Icons.school, size: 20, color: AppColors.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Learn Options Trading', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                const SizedBox(height: 2),
                Text('Click here for a quick crash course', style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
              ],
            ),
          ),
          GestureDetector(
            onTap: onDismiss,
            child: Container(
              height: 24, width: 24,
              decoration: const BoxDecoration(shape: BoxShape.circle),
              child: Icon(Icons.close, size: 14, color: AppColors.mutedForeground),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 15. Bottom Nav ─────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int> onTap;
  const _BottomNav({required this.activeIndex, required this.onTap});

  static const _tabs = [
    {'icon': Icons.home_rounded, 'label': 'Home'},
    {'icon': Icons.bar_chart_rounded, 'label': 'Watchlist'},
    {'icon': Icons.auto_awesome, 'label': 'Trade AI'},
    {'icon': Icons.pie_chart_rounded, 'label': 'Portfolio'},
    {'icon': Icons.menu_rounded, 'label': 'More'},
  ];

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: AppColors.card.withOpacity(0.8),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.border.withOpacity(0.5)),
            boxShadow: [BoxShadow(color: AppColors.background.withOpacity(0.6), blurRadius: 24, offset: const Offset(0, 8))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _tabs.asMap().entries.map((e) {
              final i = e.key;
              final tab = e.value;
              final isActive = activeIndex == i;
              final isCenter = i == 2;

              return GestureDetector(
                onTap: () => onTap(i),
                behavior: HitTestBehavior.opaque,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isCenter)
                      Transform.translate(
                        offset: const Offset(0, -12),
                        child: Container(
                          height: 44, width: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.navCenter,
                            boxShadow: [BoxShadow(color: AppColors.navCenter.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
                            border: Border.all(color: AppColors.card.withOpacity(0.9), width: 3),
                          ),
                          child: Icon(tab['icon'] as IconData, size: 20, color: Colors.white),
                        ),
                      )
                    else
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          if (isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(tab['icon'] as IconData, size: 18, color: AppColors.primary),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(tab['icon'] as IconData, size: 18, color: AppColors.mutedForeground),
                            ),
                        ],
                      ),
                    if (isActive || isCenter)
                      Padding(
                        padding: EdgeInsets.only(top: isCenter ? 0 : 2),
                        child: Text(
                          tab['label'] as String,
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: isCenter ? AppColors.primary : AppColors.primary),
                        ),
                      )
                    else
                      const SizedBox(height: 11),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

// ─── Shared Helpers ─────────────────────────────────────────────
Widget _sectionWithHeader({required String title, required String action, required Widget child}) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      children: [
        Row(
          children: [
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
            const Spacer(),
            Text(action, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
            const SizedBox(width: 2),
            const Icon(Icons.chevron_right, size: 14, color: AppColors.primary),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

Widget _cardContainer({required List<Widget> children}) {
  return Container(
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(children: children),
  );
}

Widget _circleInitial(String initial, Color color) {
  return Container(
    height: 28, width: 28,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    child: Center(child: Text(initial, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white))),
  );
}

Widget _listTile({
  Widget? leading,
  String? title,
  Widget? titleWidget,
  String? subtitle,
  required Widget trailing,
  required bool isLast,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      border: !isLast ? Border(bottom: BorderSide(color: AppColors.border.withOpacity(0.5))) : null,
    ),
    child: Row(
      children: [
        if (leading != null) ...[leading, const SizedBox(width: 12)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (titleWidget != null) titleWidget
              else if (title != null) Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.foreground), overflow: TextOverflow.ellipsis),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
              ],
            ],
          ),
        ),
        trailing,
      ],
    ),
  );
}

// ═══════════════════════════════════════════════════════════════
// ─── WATCHLIST SCREEN ───────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});
  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  String _search = '';
  bool _searchOpen = false;
  List<String> _watchlists = ['Watchlist 01', 'Watchlist 02', 'Watchlist 03', 'Watchlist 04', 'Watchlist 05'];
  String _activeWatchlist = 'Watchlist 01';

  static const _stocks = [
    {'name': 'RELIANCE', 'fullName': 'Reliance Industries', 'price': '₹2,890.45', 'change': '+2.1%', 'up': true, 'init': 'R', 'color': 0xFF3B82F6, 'sector': 'Energy', 'data': [30.0,29,31,32,31,33,34,35]},
    {'name': 'TCS', 'fullName': 'Tata Consultancy', 'price': '₹3,945.20', 'change': '+1.4%', 'up': true, 'init': 'T', 'color': 0xFF06B6D4, 'sector': 'IT', 'data': [40.0,41,39,42,43,44,43,45]},
    {'name': 'INFY', 'fullName': 'Infosys Ltd', 'price': '₹1,892.30', 'change': '+3.8%', 'up': true, 'init': 'I', 'color': 0xFF10B981, 'sector': 'IT', 'data': [20.0,19,22,21,24,23,26,28]},
    {'name': 'HDFC BANK', 'fullName': 'HDFC Bank Ltd', 'price': '₹1,654.80', 'change': '+2.9%', 'up': true, 'init': 'H', 'color': 0xFFEF4444, 'sector': 'Banking', 'data': [15.0,16,14,17,18,17,19,20]},
    {'name': 'ICICI BANK', 'fullName': 'ICICI Bank Ltd', 'price': '₹1,087.60', 'change': '-1.9%', 'up': false, 'init': 'I', 'color': 0xFFF97316, 'sector': 'Banking', 'data': [22.0,21,22,20,21,19,20,19]},
    {'name': 'TATA STEEL', 'fullName': 'Tata Steel Ltd', 'price': '₹148.50', 'change': '+5.2%', 'up': true, 'init': 'T', 'color': 0xFF8B5CF6, 'sector': 'Metals', 'data': [10.0,12,11,15,14,18,20,22]},
    {'name': 'BAJAJ FIN', 'fullName': 'Bajaj Finance', 'price': '₹7,234.15', 'change': '-0.8%', 'up': false, 'init': 'B', 'color': 0xFFF59E0B, 'sector': 'NBFC', 'data': [35.0,36,34,35,33,34,33,32]},
    {'name': 'WIPRO', 'fullName': 'Wipro Ltd', 'price': '₹412.60', 'change': '-3.1%', 'up': false, 'init': 'W', 'color': 0xFFEC4899, 'sector': 'IT', 'data': [25.0,24,22,23,20,19,18,17]},
    {'name': 'ADANI ENT', 'fullName': 'Adani Enterprises', 'price': '₹2,340.00', 'change': '-2.8%', 'up': false, 'init': 'A', 'color': 0xFF16A34A, 'sector': 'Conglomerate', 'data': [40.0,38,39,36,35,33,34,32]},
    {'name': 'BHARTI', 'fullName': 'Bharti Airtel', 'price': '₹1,120.75', 'change': '+1.5%', 'up': true, 'init': 'B', 'color': 0xFF6366F1, 'sector': 'Telecom', 'data': [28.0,27,29,30,29,31,32,33]},
  ];

  List<Map<String, dynamic>> get _filtered => _stocks.where((s) {
    if (_search.isEmpty) return true;
    final q = _search.toLowerCase();
    return (s['name'] as String).toLowerCase().contains(q) || (s['fullName'] as String).toLowerCase().contains(q);
  }).toList();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // Header
          Container(
            color: AppColors.card.withOpacity(0.95),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Watchlist', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.foreground)),
                  Text('${_stocks.length} stocks tracked', style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
                ]),
                Row(children: [
                  _iconBtn(Icons.search_rounded, () => setState(() => _searchOpen = !_searchOpen)),
                  _iconBtn(Icons.notifications_rounded, () {}, badge: true),
                  _iconBtn(Icons.add_rounded, () => _showCreateDialog()),
                ]),
              ],
            ),
          ),
          // Search
          if (_searchOpen)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  style: const TextStyle(fontSize: 14, color: AppColors.foreground),
                  decoration: InputDecoration(
                    hintText: 'Search stocks...',
                    hintStyle: TextStyle(color: AppColors.mutedForeground),
                    border: InputBorder.none,
                    icon: Icon(Icons.search, size: 16, color: AppColors.mutedForeground),
                  ),
                ),
              ),
            ),
          // Watchlist tabs
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ..._watchlists.map((wl) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _activeWatchlist = wl),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: _activeWatchlist == wl ? AppColors.primary : AppColors.muted,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(child: Text(wl, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _activeWatchlist == wl ? Colors.white : AppColors.mutedForeground))),
                    ),
                  ),
                )),
                GestureDetector(
                  onTap: () => _showCreateDialog(),
                  child: Container(
                    height: 28, width: 28,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.muted),
                    child: const Icon(Icons.add, size: 14, color: AppColors.mutedForeground),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Stock list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              itemCount: 1,
              itemBuilder: (_, __) => Container(
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                child: Column(
                  children: _filtered.asMap().entries.map((e) {
                    final i = e.key;
                    final s = e.value;
                    final data = (s['data'] as List).cast<num>().map((n) => n.toDouble()).toList();
                    return GestureDetector(
                      onTap: () => Navigator.pushNamed(context, '/stock/${s['name']}'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(border: i < _filtered.length - 1 ? Border(bottom: BorderSide(color: AppColors.border.withOpacity(0.5))) : null),
                        child: Row(children: [
                          Container(
                            height: 28, width: 28,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: Color(s['color'] as int)),
                            child: Center(child: Text(s['init'] as String, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white))),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(s['name'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                            Text('${s['fullName']} · ${s['sector']}', style: TextStyle(fontSize: 10, color: AppColors.mutedForeground), overflow: TextOverflow.ellipsis),
                          ])),
                          SizedBox(width: 50, height: 24, child: CustomPaint(painter: _SparklinePainter(data, s['up'] as bool))),
                          const SizedBox(width: 8),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(s['price'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                            Text(s['change'] as String, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: (s['up'] as bool) ? AppColors.positive : AppColors.negative)),
                          ]),
                        ]),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap, {bool badge = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36, width: 36, margin: const EdgeInsets.only(left: 4),
        child: Stack(children: [
          Center(child: Icon(icon, size: 18, color: AppColors.foreground)),
          if (badge) Positioned(top: 6, right: 6, child: Container(height: 8, width: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.accent, border: Border.all(color: AppColors.card, width: 2)))),
        ]),
      ),
    );
  }

  void _showCreateDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: EdgeInsets.zero,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [AppColors.primary.withOpacity(0.1), Colors.transparent]),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('New Watchlist', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.foreground)),
              const SizedBox(height: 4),
              Text('Organize your favourite stocks', style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              TextField(
                controller: controller,
                style: const TextStyle(fontSize: 14, color: AppColors.foreground),
                decoration: InputDecoration(
                  hintText: 'e.g. Tech Stocks, Blue Chips',
                  hintStyle: TextStyle(color: AppColors.mutedForeground.withOpacity(0.6)),
                  filled: true, fillColor: AppColors.muted.withOpacity(0.5),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
                ),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: GestureDetector(
                  onTap: () => Navigator.pop(ctx),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(12)),
                    child: Center(child: Text('Cancel', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.mutedForeground))),
                  ),
                )),
                const SizedBox(width: 10),
                Expanded(child: GestureDetector(
                  onTap: () {
                    if (controller.text.trim().isNotEmpty) {
                      setState(() {
                        _watchlists.add(controller.text.trim());
                        _activeWatchlist = controller.text.trim();
                      });
                    }
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
                    child: const Center(child: Text('Create', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white))),
                  ),
                )),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> data;
  final bool positive;
  _SparklinePainter(this.data, this.positive);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final mn = data.reduce(min);
    final mx = data.reduce(max);
    final range = mx - mn == 0 ? 1.0 : mx - mn;
    final paint = Paint()..color = positive ? AppColors.positive : AppColors.negative..strokeWidth = 1.5..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final path = Path();
    for (var i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final y = 2 + (size.height - 4) - ((data[i] - mn) / range) * (size.height - 4);
      if (i == 0) path.moveTo(x, y); else path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ═══════════════════════════════════════════════════════════════
// ─── STOCK DETAIL SCREEN ────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════

class StockDetailScreen extends StatelessWidget {
  final String symbol;
  const StockDetailScreen({super.key, required this.symbol});

  static const _stockData = {
    'RELIANCE': {'name': 'RELIANCE', 'fullName': 'Reliance Industries', 'price': '2,890.45', 'change': '+14.52', 'changePct': '+2.1%', 'up': true, 'sector': 'Energy', 'open': '2,876.00', 'close': '2,875.93', 'volume': '18.72L', 'turnover': '54.12Cr', 'marketCap': '195420L', 'eps': '98.50', 'dayLow': '2,870.10', 'dayHigh': '2,895.60', 'weekLow': '2,220.00', 'weekHigh': '3,024.90', 'dayPos': 0.8, 'weekPos': 0.83},
    'TCS': {'name': 'TCS', 'fullName': 'Tata Consultancy', 'price': '3,945.20', 'change': '+54.60', 'changePct': '+1.4%', 'up': true, 'sector': 'IT', 'open': '3,890.55', 'close': '3,890.60', 'volume': '12.34L', 'turnover': '48.70Cr', 'marketCap': '143200L', 'eps': '124.30', 'dayLow': '3,885.00', 'dayHigh': '3,952.40', 'weekLow': '3,310.00', 'weekHigh': '4,240.00', 'dayPos': 0.89, 'weekPos': 0.68},
    'INFY': {'name': 'INFY', 'fullName': 'Infosys Ltd', 'price': '1,892.30', 'change': '+69.30', 'changePct': '+3.8%', 'up': true, 'sector': 'IT', 'open': '1,823.00', 'close': '1,823.00', 'volume': '22.60L', 'turnover': '42.10Cr', 'marketCap': '78500L', 'eps': '62.40', 'dayLow': '1,818.50', 'dayHigh': '1,898.00', 'weekLow': '1,350.00', 'weekHigh': '1,980.00', 'dayPos': 0.93, 'weekPos': 0.86},
  };

  static const _defaultStock = {'name': 'STOCK', 'fullName': 'Stock Company', 'price': '100.00', 'change': '+1.00', 'changePct': '+1.0%', 'up': true, 'sector': 'General', 'open': '99.00', 'close': '99.00', 'volume': '10L', 'turnover': '10Cr', 'marketCap': '10000L', 'eps': '10.00', 'dayLow': '98.00', 'dayHigh': '102.00', 'weekLow': '80.00', 'weekHigh': '120.00', 'dayPos': 0.5, 'weekPos': 0.5};

  @override
  Widget build(BuildContext context) {
    final stock = _stockData[symbol] ?? _defaultStock;
    final up = stock['up'] as bool? ?? true;

    return Scaffold(
      body: Column(
        children: [
          // Header
          SafeArea(
            bottom: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: AppColors.card, border: Border(bottom: BorderSide(color: AppColors.border))),
              child: Row(children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(height: 32, width: 32, decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.muted.withOpacity(0.6)), child: const Icon(Icons.chevron_left, size: 16, color: AppColors.foreground)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(stock['name'] as String, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.foreground)),
                    const SizedBox(width: 8),
                    _exchangeTag('NSE'), const SizedBox(width: 4), _exchangeTag('BSE'),
                  ]),
                  Text(stock['fullName'] as String, style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
                ])),
                ...[Icons.bar_chart_rounded, Icons.share_rounded, Icons.bookmark_border_rounded].map((ic) =>
                  Padding(padding: const EdgeInsets.only(left: 6), child: Container(height: 32, width: 32, decoration: BoxDecoration(shape: BoxShape.circle), child: Icon(ic, size: 14, color: AppColors.mutedForeground)))
                ),
              ]),
            ),
          ),
          // Body
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
              children: [
                // Price hero
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('₹${stock['price']}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.foreground, letterSpacing: -0.5)),
                    const SizedBox(height: 4),
                    Row(children: [
                      Icon(up ? Icons.trending_up : Icons.trending_down, size: 14, color: up ? AppColors.positive : AppColors.negative),
                      const SizedBox(width: 4),
                      Text('${stock['change']} (${stock['changePct']})', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: up ? AppColors.positive : AppColors.negative)),
                    ]),
                  ]),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: (up ? AppColors.positive : AppColors.negative).withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                    child: Text(stock['sector'] as String, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: up ? AppColors.positive : AppColors.negative)),
                  ),
                ]),
                const SizedBox(height: 20),
                // Quick stats
                Row(children: [
                  _quickStat('Open', stock['open'] as String),
                  _quickStat('Close', stock['close'] as String),
                  _quickStat('Volume', stock['volume'] as String),
                  _quickStat('Turnover', stock['turnover'] as String),
                ].map((w) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: w))).toList()),
                const SizedBox(height: 16),
                // Range bars
                _rangeCard(stock),
                const SizedBox(height: 16),
                // Market & Trade info
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _infoCard('Market Info', [
                    ['Market Cap', '₹${stock['marketCap']} Cr'],
                    ['Sector', stock['sector'] as String],
                    ['EPS', '₹${stock['eps']}'],
                  ])),
                  const SizedBox(width: 12),
                  Expanded(child: _infoCard('Trade Info', [
                    ['Open', stock['open'] as String],
                    ['Close', stock['close'] as String],
                    ['Volume', stock['volume'] as String],
                  ])),
                ]),
                const SizedBox(height: 16),
                // Bid/Ask
                _bidAskBar(),
                const SizedBox(height: 16),
                _depthTable(),
              ],
            ),
          ),
          // Bottom buy/sell
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: AppColors.card.withOpacity(0.95), border: Border(top: BorderSide(color: AppColors.border))),
            child: SafeArea(
              top: false,
              child: Row(children: [
                Expanded(child: GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/buy/${Uri.encodeComponent(stock['name'] as String)}'),
                  child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: AppColors.negative, borderRadius: BorderRadius.circular(12)),
                    child: const Center(child: Text('Sell', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)))),
                )),
                const SizedBox(width: 12),
                Expanded(child: GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/buy/${Uri.encodeComponent(stock['name'] as String)}'),
                  child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: AppColors.positive, borderRadius: BorderRadius.circular(12)),
                    child: const Center(child: Text('Buy', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)))),
                )),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _exchangeTag(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
    child: Text(label, style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: AppColors.primary)),
  );

  Widget _quickStat(String label, String value) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
    child: Column(children: [
      Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w500, color: AppColors.mutedForeground, letterSpacing: 0.5)),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.foreground)),
    ]),
  );

  Widget _rangeCard(Map<String, dynamic> stock) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Column(children: [
        _rangeBar(stock['dayLow'] as String, stock['dayHigh'] as String, (stock['dayPos'] as num).toDouble(), "Day's Range"),
        const SizedBox(height: 16),
        _rangeBar(stock['weekLow'] as String, stock['weekHigh'] as String, (stock['weekPos'] as num).toDouble(), '52W Range'),
      ]),
    );
  }

  Widget _rangeBar(String low, String high, double pos, String label) {
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(low, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.foreground)),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 0.5)),
        Text(high, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.foreground)),
      ]),
      const SizedBox(height: 8),
      LayoutBuilder(builder: (_, constraints) {
        final w = constraints.maxWidth;
        return SizedBox(
          height: 12,
          child: Stack(children: [
            Positioned(top: 5, left: 0, right: 0, child: Container(height: 4, decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(2)))),
            Positioned(top: 5, left: 0, width: w * pos, child: Container(height: 4, decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              gradient: const LinearGradient(colors: [AppColors.negative, AppColors.positive]),
            ))),
            Positioned(left: w * pos - 6, top: 0, child: Container(height: 12, width: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.card, border: Border.all(color: AppColors.primary, width: 2)))),
          ]),
        );
      }),
    ]);
  }

  Widget _infoCard(String title, List<List<String>> rows) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 0.5)),
      const SizedBox(height: 12),
      ...rows.map((r) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(r[0], style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
          Text(r[1], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.foreground)),
        ]),
      )),
    ]),
  );

  Widget _bidAskBar() {
    const bidPct = 44;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Buyers $bidPct%', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.positive)),
          Text('Sellers ${100 - bidPct}%', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.negative)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(borderRadius: BorderRadius.circular(4), child: Row(children: [
          Expanded(flex: bidPct, child: Container(height: 8, color: AppColors.positive)),
          Expanded(flex: 100 - bidPct, child: Container(height: 8, color: AppColors.negative)),
        ])),
      ]),
    );
  }

  Widget _depthTable() {
    const bids = [['131.20', '625'], ['131.19', '153'], ['131.17', '572'], ['131.16', '4,228'], ['131.15', '4,390']];
    const asks = [['131.20', '1,454'], ['131.19', '71'], ['131.17', '572'], ['131.16', '4,228'], ['131.15', '4,390']];
    return Container(
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(children: [
          Container(padding: const EdgeInsets.all(8), color: AppColors.positive.withOpacity(0.05),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('BID', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.positive)),
              Text('QTY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.mutedForeground)),
            ])),
          ...bids.map((b) => Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(b[0], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.positive)),
              Text(b[1], style: TextStyle(fontSize: 11, color: AppColors.foreground)),
            ]))),
        ])),
        Container(width: 1, color: AppColors.border),
        Expanded(child: Column(children: [
          Container(padding: const EdgeInsets.all(8), color: AppColors.negative.withOpacity(0.05),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('ASK', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.negative)),
              Text('QTY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.mutedForeground)),
            ])),
          ...asks.map((a) => Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(a[0], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.negative)),
              Text(a[1], style: TextStyle(fontSize: 11, color: AppColors.foreground)),
            ]))),
        ])),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// ─── BUY ORDER SCREEN ───────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════

class BuyOrderScreen extends StatefulWidget {
  final String symbol;
  const BuyOrderScreen({super.key, required this.symbol});
  @override
  State<BuyOrderScreen> createState() => _BuyOrderScreenState();
}

class _BuyOrderScreenState extends State<BuyOrderScreen> {
  bool _isBuy = true;
  String _exchange = 'NSE';
  String _productType = 'delivery';
  String _orderType = 'limit';
  late String _qty;
  late String _price;
  bool _showConfirm = false;
  bool _showSuccess = false;

  static const _stockData = {
    'RELIANCE': {'nsePrice': '2,890.45', 'bsePrice': '2,890.10', 'qty': '40'},
    'TCS': {'nsePrice': '3,945.20', 'bsePrice': '3,944.80', 'qty': '25'},
    'INFY': {'nsePrice': '1,892.30', 'bsePrice': '1,891.90', 'qty': '60'},
  };

  Map<String, String> get _stock => _stockData[widget.symbol] ?? {'nsePrice': '100.00', 'bsePrice': '100.00', 'qty': '10'};

  @override
  void initState() {
    super.initState();
    _qty = _stock['qty']!;
    _price = _stock['nsePrice']!;
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = _isBuy ? AppColors.positive : AppColors.negative;
    final actionText = _isBuy ? 'Buy' : 'Sell';

    return Scaffold(
      body: Stack(
        children: [
          Column(children: [
            // Header
            SafeArea(
              bottom: false,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: AppColors.card, border: Border(bottom: BorderSide(color: accentColor, width: 2))),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Row(children: [
                      GestureDetector(onTap: () => Navigator.pop(context), child: Container(height: 32, width: 32, decoration: BoxDecoration(shape: BoxShape.circle), child: const Icon(Icons.chevron_left, size: 20, color: AppColors.foreground))),
                      const SizedBox(width: 8),
                      Text(widget.symbol, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.foreground)),
                    ]),
                    Row(children: [
                      _toggleBtn('Sell', !_isBuy, AppColors.negative, () => setState(() => _isBuy = false), isLeft: true),
                      _toggleBtn('Buy', _isBuy, AppColors.positive, () => setState(() => _isBuy = true), isLeft: false),
                    ]),
                  ]),
                  const SizedBox(height: 12),
                  // Exchange
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: AppColors.muted.withOpacity(0.4), borderRadius: BorderRadius.circular(12)),
                    child: Row(children: ['NSE', 'BSE'].map((ex) {
                      final active = _exchange == ex;
                      final p = ex == 'NSE' ? _stock['nsePrice']! : _stock['bsePrice']!;
                      return GestureDetector(
                        onTap: () => setState(() { _exchange = ex; _price = p; }),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 20),
                          child: Row(children: [
                            Container(height: 14, width: 14, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: active ? AppColors.primary : AppColors.mutedForeground.withOpacity(0.3), width: 2)),
                              child: active ? Center(child: Container(height: 7, width: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.primary))) : null),
                            const SizedBox(width: 6),
                            Text('$ex: $p', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: active ? AppColors.foreground : AppColors.mutedForeground)),
                          ]),
                        ),
                      );
                    }).toList()),
                  ),
                ]),
              ),
            ),
            // Body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 160),
                children: [
                  // Product type
                  Row(children: ['delivery', 'intraday', 'mtf'].map((pt) {
                    final active = _productType == pt;
                    return Expanded(child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _productType = pt),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            border: Border.all(color: active ? accentColor : AppColors.border, width: 2),
                            borderRadius: BorderRadius.circular(12),
                            color: AppColors.card,
                          ),
                          child: Center(child: Text(pt == 'mtf' ? 'MTF 4x' : pt[0].toUpperCase() + pt.substring(1), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: active ? accentColor : AppColors.mutedForeground))),
                        ),
                      ),
                    ));
                  }).toList()),
                  const SizedBox(height: 20),
                  // Qty & Price
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                    child: Column(children: [
                      Row(children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('QTY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.mutedForeground, letterSpacing: 0.5)),
                          const SizedBox(height: 6),
                          Container(
                            decoration: BoxDecoration(border: Border.all(color: AppColors.border, width: 2), borderRadius: BorderRadius.circular(12)),
                            child: Row(children: [
                              GestureDetector(onTap: () { final q = int.tryParse(_qty) ?? 0; if (q > 1) setState(() => _qty = (q - 1).toString()); },
                                child: Padding(padding: const EdgeInsets.all(10), child: Icon(Icons.remove, size: 14, color: AppColors.mutedForeground))),
                              Expanded(child: Center(child: Text(_qty, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.foreground)))),
                              GestureDetector(onTap: () { final q = int.tryParse(_qty) ?? 0; setState(() => _qty = (q + 1).toString()); },
                                child: Padding(padding: const EdgeInsets.all(10), child: Icon(Icons.add, size: 14, color: AppColors.mutedForeground))),
                            ]),
                          ),
                        ])),
                        const SizedBox(width: 12),
                        Expanded(child: Opacity(
                          opacity: _orderType == 'market' ? 0.4 : 1,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('PRICE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.mutedForeground, letterSpacing: 0.5)),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(border: Border.all(color: AppColors.border, width: 2), borderRadius: BorderRadius.circular(12)),
                              child: Row(children: [
                                Text('₹', style: TextStyle(fontSize: 13, color: AppColors.mutedForeground)),
                                const SizedBox(width: 4),
                                Text(_orderType == 'market' ? 'Market' : _price, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                              ]),
                            ),
                          ]),
                        )),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  // Order type
                  Text('Order', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                  const SizedBox(height: 8),
                  Row(children: ['limit', 'market', 'sl', 'slm'].map((ot) {
                    final active = _orderType == ot;
                    return Expanded(child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: GestureDetector(
                        onTap: () => setState(() => _orderType = ot),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            border: Border.all(color: active ? accentColor : AppColors.border, width: 2),
                            borderRadius: BorderRadius.circular(12), color: AppColors.card,
                          ),
                          child: Center(child: Text(ot == 'slm' ? 'SLM' : ot == 'sl' ? 'SL' : ot[0].toUpperCase() + ot.substring(1), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: active ? accentColor : AppColors.mutedForeground))),
                        ),
                      ),
                    ));
                  }).toList()),
                ],
              ),
            ),
          ]),
          // Bottom bar
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: AppColors.card.withOpacity(0.95), border: Border(top: BorderSide(color: AppColors.border))),
              child: SafeArea(
                top: false,
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Payable', style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
                    Text('Avail. ₹15,625.55', style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
                  ]),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => setState(() => _showConfirm = true),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(color: accentColor, borderRadius: BorderRadius.circular(16)),
                      child: Center(child: Text(actionText, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white))),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          // Confirm overlay
          if (_showConfirm) _buildConfirmOverlay(actionText, accentColor),
          if (_showSuccess) _buildSuccessOverlay(actionText),
        ],
      ),
    );
  }

  Widget _toggleBtn(String label, bool active, Color color, VoidCallback onTap, {required bool isLeft}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active ? color : Colors.transparent,
          border: Border.all(color: active ? color : AppColors.border),
          borderRadius: BorderRadius.horizontal(left: isLeft ? const Radius.circular(8) : Radius.zero, right: !isLeft ? const Radius.circular(8) : Radius.zero),
        ),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.mutedForeground)),
      ),
    );
  }

  Widget _buildConfirmOverlay(String actionText, Color accentColor) {
    return GestureDetector(
      onTap: () => setState(() => _showConfirm = false),
      child: Container(
        color: Colors.black54,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            onTap: () {},
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
              child: SafeArea(
                top: false,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.mutedForeground.withOpacity(0.2), borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 16),
                  Text('Confirm $actionText Order', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.foreground)),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppColors.muted.withOpacity(0.3), borderRadius: BorderRadius.circular(12)),
                    child: Column(children: [
                      _confirmRow('Stock', widget.symbol),
                      _confirmRow('Exchange', _exchange),
                      _confirmRow('Quantity', _qty),
                      _confirmRow('Order Type', _orderType.toUpperCase()),
                      _confirmRow('Price', _orderType == 'market' ? 'Market' : '₹$_price'),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(child: GestureDetector(
                      onTap: () => setState(() => _showConfirm = false),
                      child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(border: Border.all(color: AppColors.border, width: 2), borderRadius: BorderRadius.circular(16)),
                        child: const Center(child: Text('Cancel', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)))),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: GestureDetector(
                      onTap: () => setState(() { _showConfirm = false; _showSuccess = true; }),
                      child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: accentColor, borderRadius: BorderRadius.circular(16)),
                        child: Center(child: Text('Confirm $actionText', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)))),
                    )),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _confirmRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
      Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.foreground)),
    ]),
  );

  Widget _buildSuccessOverlay(String actionText) {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.85,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.border)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.check_circle, size: 64, color: AppColors.positive),
            const SizedBox(height: 16),
            const Text('Order Placed Successfully', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.foreground)),
            const SizedBox(height: 8),
            Text('$actionText $_qty shares of ${widget.symbol}', style: TextStyle(fontSize: 11, color: AppColors.mutedForeground), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(border: Border.all(color: AppColors.border, width: 2), borderRadius: BorderRadius.circular(16)),
                  child: const Center(child: Text('Done', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.foreground)))),
              )),
              const SizedBox(width: 12),
              Expanded(child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(16)),
                  child: const Center(child: Text('View Orders', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)))),
              )),
            ]),
          ]),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// ─── PROFILE SCREEN ─────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _menuItems = [
    {'icon': Icons.person_rounded, 'label': 'Personal Details', 'desc': 'Name, email, phone'},
    {'icon': Icons.credit_card_rounded, 'label': 'Bank & Payment', 'desc': 'Linked accounts & UPI'},
    {'icon': Icons.shield_rounded, 'label': 'Security', 'desc': 'Password, PIN, biometrics'},
    {'icon': Icons.notifications_rounded, 'label': 'Notifications', 'desc': 'Alerts & preferences'},
    {'icon': Icons.description_rounded, 'label': 'Reports & Statements', 'desc': 'Tax reports, P&L'},
    {'icon': Icons.star_rounded, 'label': 'Refer & Earn', 'desc': 'Invite friends, earn rewards'},
    {'icon': Icons.settings_rounded, 'label': 'App Settings', 'desc': 'Theme, language, defaults'},
    {'icon': Icons.help_rounded, 'label': 'Help & Support', 'desc': 'FAQs, chat, call us'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.headerGradientStart, AppColors.headerGradientMid, AppColors.headerGradientEnd]),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(children: [
                    GestureDetector(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, size: 20, color: Colors.white70)),
                    const SizedBox(width: 12),
                    const Text('Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                  ]),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 80, width: 80,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.15), border: Border.all(color: Colors.white.withOpacity(0.1), width: 4)),
                  child: const Center(child: Text('RS', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white))),
                ),
                const SizedBox(height: 12),
                const Text('Rahul Sharma', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                const SizedBox(height: 4),
                Text('rahul.sharma@email.com', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.5))),
                Text('+91 98765 43210', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.4))),
                const SizedBox(height: 24),
              ]),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ..._menuItems.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      Container(
                        height: 40, width: 40,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: AppColors.primary.withOpacity(0.1)),
                        child: Icon(item['icon'] as IconData, size: 20, color: AppColors.primary),
                      ),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item['label'] as String, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.foreground)),
                        Text(item['desc'] as String, style: TextStyle(fontSize: 12, color: AppColors.mutedForeground)),
                      ])),
                      Icon(Icons.chevron_right, size: 16, color: AppColors.mutedForeground),
                    ]),
                  ),
                )),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    Container(height: 40, width: 40, decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: AppColors.negative.withOpacity(0.1)),
                      child: const Icon(Icons.logout_rounded, size: 20, color: AppColors.negative)),
                    const SizedBox(width: 14),
                    const Text('Log Out', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.negative)),
                  ]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// ─── MUTUAL FUNDS SCREEN ────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════

class MutualFundsScreen extends StatelessWidget {
  const MutualFundsScreen({super.key});

  static const _categories = [
    {'label': 'Equity', 'icon': Icons.trending_up_rounded, 'color': 0xFF3B82F6, 'count': '245 Funds'},
    {'label': 'Debt', 'icon': Icons.shield_rounded, 'color': 0xFF10B981, 'count': '180 Funds'},
    {'label': 'Hybrid', 'icon': Icons.bar_chart_rounded, 'color': 0xFF8B5CF6, 'count': '92 Funds'},
    {'label': 'Index', 'icon': Icons.account_balance_rounded, 'color': 0xFFF59E0B, 'count': '68 Funds'},
  ];

  static const _popularFunds = [
    {'id': 'axis-bluechip', 'name': 'Axis Bluechip Fund', 'category': 'Large Cap', 'returns1Y': '+18.4%', 'risk': 'Moderate', 'rating': 5, 'aum': '₹32,450 Cr'},
    {'id': 'mirae-emerging', 'name': 'Mirae Asset Emerging Bluechip', 'category': 'Large & Mid Cap', 'returns1Y': '+22.7%', 'risk': 'Moderate-High', 'rating': 5, 'aum': '₹28,100 Cr'},
    {'id': 'sbi-smallcap', 'name': 'SBI Small Cap Fund', 'category': 'Small Cap', 'returns1Y': '+28.1%', 'risk': 'High', 'rating': 4, 'aum': '₹18,600 Cr'},
    {'id': 'hdfc-midcap', 'name': 'HDFC Mid-Cap Opportunities', 'category': 'Mid Cap', 'returns1Y': '+19.8%', 'risk': 'Moderate-High', 'rating': 4, 'aum': '₹42,800 Cr'},
  ];

  static const _fundColors = [0xFFEF4444, 0xFF3B82F6, 0xFFF59E0B, 0xFF16A34A, 0xFF8B5CF6, 0xFF06B6D4];

  static const _riskColors = {
    'Low': 0xFF22C55E, 'Moderate': 0xFF3B82F6, 'Moderate-High': 0xFFF59E0B, 'High': 0xFFF97316, 'Very High': 0xFFEF4444,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        // Header
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.headerGradientStart, AppColors.headerGradientMid, AppColors.headerGradientEnd]),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(children: [
                  GestureDetector(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, size: 20, color: Colors.white70)),
                  const SizedBox(width: 12),
                  const Text('Mutual Funds', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    Icon(Icons.search, size: 16, color: Colors.white.withOpacity(0.5)),
                    const SizedBox(width: 10),
                    Text('Search mutual funds...', style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.4))),
                  ]),
                ),
              ),
            ]),
          ),
        ),
        // Body
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('📊 Categories', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
              const SizedBox(height: 12),
              Wrap(spacing: 10, runSpacing: 10, children: _categories.asMap().entries.map((e) {
                final cat = e.value;
                return GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/mutual-funds/category/${(cat['label'] as String).toLowerCase()}'),
                  child: Container(
                    width: (MediaQuery.of(context).size.width - 42) / 2,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                    child: Row(children: [
                      Container(height: 40, width: 40, decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: Color(cat['color'] as int)),
                        child: Icon(cat['icon'] as IconData, size: 20, color: Colors.white)),
                      const SizedBox(width: 12),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(cat['label'] as String, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                        Text(cat['count'] as String, style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
                      ]),
                    ]),
                  ),
                );
              }).toList()),
              const SizedBox(height: 24),
              const Text('⭐ Popular Funds', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                child: Column(children: _popularFunds.asMap().entries.map((e) {
                  final i = e.key;
                  final fund = e.value;
                  final initials = (fund['name'] as String).split(' ').take(2).map((w) => w[0]).join();
                  return GestureDetector(
                    onTap: () => Navigator.pushNamed(context, '/mutual-funds/${fund['id']}'),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(border: i < _popularFunds.length - 1 ? Border(bottom: BorderSide(color: AppColors.border.withOpacity(0.5))) : null),
                      child: Row(children: [
                        Container(height: 36, width: 36, decoration: BoxDecoration(shape: BoxShape.circle, color: Color(_fundColors[i % _fundColors.length])),
                          child: Center(child: Text(initials, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)))),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(fund['name'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.foreground), overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Row(children: [
                            Text(fund['category'] as String, style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
                            const SizedBox(width: 6),
                            ...List.generate(fund['rating'] as int, (_) => const Icon(Icons.star, size: 10, color: Color(0xFFFBBF24))),
                          ]),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: Color(_riskColors[fund['risk']] ?? 0xFF3B82F6).withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                            child: Text(fund['risk'] as String, style: TextStyle(fontSize: 10, color: Color(_riskColors[fund['risk']] ?? 0xFF3B82F6))),
                          ),
                        ])),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.trending_up, size: 12, color: AppColors.positive),
                            const SizedBox(width: 4),
                            Text(fund['returns1Y'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.positive)),
                          ]),
                          Text('1Y Returns', style: TextStyle(fontSize: 10, color: AppColors.mutedForeground)),
                        ]),
                      ]),
                    ),
                  );
                }).toList()),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// ─── MUTUAL FUND CATEGORY SCREEN ────────────────────────────────
// ═══════════════════════════════════════════════════════════════

class MutualFundCategoryScreen extends StatelessWidget {
  final String category;
  const MutualFundCategoryScreen({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final title = '${category[0].toUpperCase()}${category.substring(1)} Mutual Funds';
    return Scaffold(
      body: Column(children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.headerGradientStart, AppColors.headerGradientMid, AppColors.headerGradientEnd]),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(children: [
                  GestureDetector(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, size: 20, color: Colors.white70)),
                  const SizedBox(width: 12),
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    Icon(Icons.search, size: 16, color: Colors.white.withOpacity(0.5)),
                    const SizedBox(width: 10),
                    Text('Search funds...', style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.4))),
                  ]),
                ),
              ),
            ]),
          ),
        ),
        Expanded(
          child: Center(child: Text('$title — Coming soon', style: TextStyle(color: AppColors.mutedForeground))),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// ─── MUTUAL FUND DETAIL SCREEN ──────────────────────────────────
// ═══════════════════════════════════════════════════════════════

class MutualFundDetailScreen extends StatefulWidget {
  final String fundId;
  const MutualFundDetailScreen({super.key, required this.fundId});
  @override
  State<MutualFundDetailScreen> createState() => _MutualFundDetailScreenState();
}

class _MutualFundDetailScreenState extends State<MutualFundDetailScreen> {
  int _activePeriod = 2; // 1Y default
  static const _periods = ['1M', '6M', '1Y', '3Y', '5Y'];

  static const _defaultFund = {
    'name': 'Mutual Fund', 'category': 'Equity', 'rating': 4, 'nav': '₹85.20', 'navDate': '06 Mar 2026',
    'holdings': [['Reliance Industries', '8.5%'], ['HDFC Bank', '7.2%'], ['Infosys', '6.8%'], ['TCS', '5.5%'], ['Bharti Airtel', '4.9%']],
    'sectors': [['Banking', '25%', 0.25], ['IT', '20%', 0.20], ['Energy', '15%', 0.15], ['Telecom', '8%', 0.08], ['FMCG', '7%', 0.07]],
    'manager': 'Fund Manager',
    'objective': 'Long-term capital appreciation through diversified equity investments.',
  };

  static const _returns = {0: '+1.8%', 1: '+7.2%', 2: '+20.5%', 3: '+16.8%', 4: '+14.2%'};
  static const _info = [['Expense Ratio', '1.55%'], ['AUM', '₹22,100 Cr'], ['Risk Level', 'Moderate-High'], ['Min SIP', '₹500'], ['Min Lump Sum', '₹5,000'], ['Exit Load', '1% (if < 1Y)']];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        // Header
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.headerGradientStart, AppColors.headerGradientMid, AppColors.headerGradientEnd]),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(children: [
                  GestureDetector(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, size: 20, color: Colors.white70)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_defaultFund['name'] as String, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white), overflow: TextOverflow.ellipsis),
                    Text(_defaultFund['category'] as String, style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.5))),
                  ])),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_defaultFund['nav'] as String, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
                    Text('NAV as on ${_defaultFund['navDate']}', style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.4))),
                  ]),
                  Row(children: List.generate(_defaultFund['rating'] as int, (_) => const Icon(Icons.star, size: 16, color: Color(0xFFFBBF24)))),
                ]),
              ),
            ]),
          ),
        ),
        // Body
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            children: [
              // Performance
              _card('Performance', Column(children: [
                // Period selector
                Row(children: List.generate(5, (i) => Expanded(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: () => setState(() => _activePeriod = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(color: _activePeriod == i ? AppColors.primary : AppColors.muted, borderRadius: BorderRadius.circular(8)),
                      child: Center(child: Text(_periods[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _activePeriod == i ? Colors.white : AppColors.mutedForeground))),
                    ),
                  ),
                )))),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('${_periods[_activePeriod]} Returns', style: TextStyle(fontSize: 12, color: AppColors.mutedForeground)),
                  Text(_returns[_activePeriod]!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.positive)),
                ]),
              ])),
              const SizedBox(height: 16),
              // Key Info
              _card('Key Information', Wrap(spacing: 0, runSpacing: 12, children: _info.map((kv) => SizedBox(
                width: (MediaQuery.of(context).size.width - 64) / 2,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(kv[0], style: TextStyle(fontSize: 10, color: AppColors.mutedForeground)),
                  const SizedBox(height: 2),
                  Text(kv[1], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.foreground)),
                ]),
              )).toList())),
              const SizedBox(height: 16),
              // Holdings
              _card('Top Holdings', Column(children: (_defaultFund['holdings'] as List).asMap().entries.map((e) {
                final h = e.value as List;
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(border: e.key < 4 ? Border(bottom: BorderSide(color: AppColors.border.withOpacity(0.5))) : null),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(h[0] as String, style: const TextStyle(fontSize: 13, color: AppColors.foreground)),
                    Text(h[1] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.foreground)),
                  ]),
                );
              }).toList())),
              const SizedBox(height: 16),
              // Sectors
              _card('Sector Allocation', Column(children: (_defaultFund['sectors'] as List).map((s) {
                final sec = s as List;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(sec[0] as String, style: const TextStyle(fontSize: 12, color: AppColors.foreground)),
                      Text(sec[1] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.foreground)),
                    ]),
                    const SizedBox(height: 4),
                    ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: (sec[2] as num).toDouble(), backgroundColor: AppColors.muted, color: AppColors.primary, minHeight: 6)),
                  ]),
                );
              }).toList())),
              const SizedBox(height: 16),
              // About
              _card('About Fund', Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_defaultFund['objective'] as String, style: TextStyle(fontSize: 12, color: AppColors.mutedForeground)),
                const SizedBox(height: 8),
                RichText(text: TextSpan(style: TextStyle(fontSize: 12, color: AppColors.mutedForeground), children: [
                  const TextSpan(text: 'Fund Manager: '),
                  TextSpan(text: _defaultFund['manager'] as String, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.foreground)),
                ])),
              ])),
            ],
          ),
        ),
        // Bottom CTA
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: AppColors.card.withOpacity(0.95), border: Border(top: BorderSide(color: AppColors.border))),
          child: SafeArea(
            top: false,
            child: Row(children: [
              Expanded(child: GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/mutual-funds/${widget.fundId}/invest?type=sip'),
                child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: AppColors.positive, borderRadius: BorderRadius.circular(12)),
                  child: const Center(child: Text('Start SIP', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)))),
              )),
              const SizedBox(width: 12),
              Expanded(child: GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/mutual-funds/${widget.fundId}/invest?type=lumpsum'),
                child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
                  child: const Center(child: Text('Lumpsum', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)))),
              )),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _card(String title, Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
      const SizedBox(height: 12),
      child,
    ]),
  );
}

// ═══════════════════════════════════════════════════════════════
// ─── MUTUAL FUND INVEST SCREEN ──────────────────────────────────
// ═══════════════════════════════════════════════════════════════

class MutualFundInvestScreen extends StatefulWidget {
  final String fundId;
  final String investType;
  const MutualFundInvestScreen({super.key, required this.fundId, required this.investType});
  @override
  State<MutualFundInvestScreen> createState() => _MutualFundInvestScreenState();
}

class _MutualFundInvestScreenState extends State<MutualFundInvestScreen> {
  String _step = 'input'; // input, review, payment, success
  late String _amount;
  String _sipDate = '1';

  bool get _isSIP => widget.investType == 'sip';

  @override
  void initState() {
    super.initState();
    _amount = _isSIP ? '5000' : '25000';
  }

  String get _fundName => widget.fundId.replaceAll('-', ' ').split(' ').map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '').join(' ');

  @override
  Widget build(BuildContext context) {
    if (_step == 'success') return _buildSuccess();
    if (_step == 'payment') return _buildPayment();
    if (_step == 'review') return _buildReview();
    return _buildInput();
  }

  Widget _buildInput() {
    final quickAmounts = _isSIP ? ['1000', '2500', '5000', '10000'] : ['5000', '10000', '25000', '50000'];
    return Scaffold(
      body: Column(children: [
        _header(_isSIP ? 'Start SIP' : 'Invest Lump Sum', subtitle: _fundName, onBack: () => Navigator.pop(context)),
        Expanded(child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(_isSIP ? 'Monthly SIP Amount' : 'Investment Amount', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
              child: Row(children: [
                const Text('₹', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                const SizedBox(width: 8),
                Expanded(child: Text(_amount, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.foreground))),
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: quickAmounts.map((a) => Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: GestureDetector(
                onTap: () => setState(() => _amount = a),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(color: _amount == a ? AppColors.primary : AppColors.muted, borderRadius: BorderRadius.circular(8)),
                  child: Center(child: Text('₹${int.parse(a).toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _amount == a ? Colors.white : AppColors.mutedForeground))),
                ),
              ),
            ))).toList()),
            if (_isSIP) ...[
              const SizedBox(height: 24),
              const Text('SIP Date', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
              const SizedBox(height: 8),
              Row(children: ['1', '5', '10', '15', '25'].map((d) => Expanded(child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: GestureDetector(
                  onTap: () => setState(() => _sipDate = d),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(color: _sipDate == d ? AppColors.primary : AppColors.card, borderRadius: BorderRadius.circular(8), border: _sipDate != d ? Border.all(color: AppColors.border) : null),
                    child: Center(child: Text('${d}${d == '1' ? 'st' : d == '2' ? 'nd' : d == '3' ? 'rd' : 'th'}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _sipDate == d ? Colors.white : AppColors.foreground))),
                  ),
                ),
              ))).toList()),
            ],
          ],
        )),
        _bottomButton('Review ${_isSIP ? 'SIP' : 'Investment'} · ₹${int.tryParse(_amount) ?? 0}', () => setState(() => _step = 'review')),
      ]),
    );
  }

  Widget _buildReview() {
    return Scaffold(
      body: Column(children: [
        _header('Review Order', onBack: () => setState(() => _step = 'input')),
        Expanded(child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
              child: Column(children: [
                _reviewRow('Fund Name', _fundName),
                _reviewRow('Type', _isSIP ? 'SIP (Monthly)' : 'One-Time'),
                _reviewRow(_isSIP ? 'Monthly Amount' : 'Amount', '₹${int.tryParse(_amount) ?? 0}'),
                if (_isSIP) _reviewRow('SIP Date', '${_sipDate}st of every month'),
              ]),
            ),
          ],
        )),
        _bottomButton('Confirm Investment', () => setState(() => _step = 'payment')),
      ]),
    );
  }

  Widget _buildPayment() {
    return Scaffold(
      body: Column(children: [
        _header('Payment', onBack: () => setState(() => _step = 'review')),
        Expanded(child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Select Payment Method', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
            const SizedBox(height: 12),
            ...[
              ['UPI', 'Google Pay, PhonePe, Paytm', Icons.smartphone_rounded],
              ['Net Banking', 'All major banks', Icons.account_balance_rounded],
              ['Auto-Pay Mandate', _isSIP ? 'Recommended for SIP' : 'Setup auto-debit', Icons.credit_card_rounded],
            ].map((pm) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                child: Row(children: [
                  Container(height: 40, width: 40, decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: AppColors.muted),
                    child: Icon(pm[2] as IconData, size: 20, color: AppColors.mutedForeground)),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(pm[0] as String, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                    Text(pm[1] as String, style: TextStyle(fontSize: 11, color: AppColors.mutedForeground)),
                  ])),
                ]),
              ),
            )),
          ],
        )),
        _bottomButton('Pay ₹${int.tryParse(_amount) ?? 0}', () => setState(() => _step = 'success')),
      ]),
    );
  }

  Widget _buildSuccess() {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.check_circle, size: 80, color: AppColors.positive),
            const SizedBox(height: 16),
            const Text('Investment Successful! 🎉', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.foreground)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
              child: Column(children: [
                _reviewRow('Fund', _fundName),
                _reviewRow('Amount', '₹${int.tryParse(_amount) ?? 0}'),
                _reviewRow('Type', _isSIP ? 'SIP' : 'Lump Sum'),
              ]),
            ),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(child: GestureDetector(
                onTap: () => Navigator.popUntil(context, (r) => r.isFirst),
                child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
                  child: const Center(child: Text('View Portfolio', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)))),
              )),
              const SizedBox(width: 12),
              Expanded(child: GestureDetector(
                onTap: () => Navigator.popUntil(context, (r) => r.isFirst),
                child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                  child: const Center(child: Text('Explore More', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground)))),
              )),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _header(String title, {String? subtitle, required VoidCallback onBack}) {
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
        child: Row(children: [
          GestureDetector(onTap: onBack, child: const Icon(Icons.arrow_back, size: 20, color: AppColors.foreground)),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.foreground)),
            if (subtitle != null) Text(subtitle, style: TextStyle(fontSize: 11, color: AppColors.mutedForeground), overflow: TextOverflow.ellipsis),
          ]),
        ]),
      ),
    );
  }

  Widget _bottomButton(String label, VoidCallback onTap) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: AppColors.background, border: Border(top: BorderSide(color: AppColors.border))),
      child: SafeArea(
        top: false,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
            child: Center(child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white))),
          ),
        ),
      ),
    );
  }

  Widget _reviewRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(fontSize: 12, color: AppColors.mutedForeground)),
      Flexible(child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.foreground), textAlign: TextAlign.right, overflow: TextOverflow.ellipsis)),
    ]),
  );
}
