import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/helpers.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  ADMIN DASHBOARD SCREEN  — Sprint 5
//
//  Who sees this: You — the founder on the board.
//  Role gate:     role == 'admin' in Firestore users collection.
//
//  What you see:
//    - Live order counts by status
//    - Platform revenue this month
//    - Monthly wire calculator (food float + Ethiopian co. costs + buffer)
//    - Full order list with status filters
// ═══════════════════════════════════════════════════════════════════════════════
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;
  late final TabController _tabCtrl;

  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    _grainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat(reverse: true);

    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _grainCtrl.dispose();
    _tabCtrl.dispose();
    super.dispose();
  }

  List<RequestModel> _filtered(List<RequestModel> all) {
    if (_selectedFilter == 'all') return all;
    return all.where((r) => r.status == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final auth = context.watch<AuthProvider>();
    final admin = context.watch<AdminProvider>();
    final user = auth.user;
    final first = user?.name.split(' ').first ?? 'there';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.navy,
        body: Stack(
          children: [
            _AdminBackground(size: size),
            AnimatedBuilder(
              animation: _grainCtrl,
              builder: (_, __) =>
                  _GrainOverlay(opacity: 0.018 + (_grainCtrl.value * 0.010)),
            ),
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AdminHeader(
                    firstName: first,
                    entryCtrl: _entryCtrl,
                  ),
                  const SizedBox(height: 20),
                  FadeTransition(
                    opacity: CurvedAnimation(
                      parent: _entryCtrl,
                      curve: const Interval(0.2, 0.8, curve: Curves.easeIn),
                    ),
                    child: _AdminTabBar(controller: _tabCtrl),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: TabBarView(
                      controller: _tabCtrl,
                      children: [
                        _OverviewTab(
                          admin: admin,
                          entryCtrl: _entryCtrl,
                        ),
                        _OrdersTab(
                          orders: _filtered(admin.allOrders),
                          selectedFilter: _selectedFilter,
                          onFilterChanged: (f) =>
                              setState(() => _selectedFilter = f),
                          entryCtrl: _entryCtrl,
                        ),
                      ],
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
}

// ── Header ────────────────────────────────────────────────────────────────────
class _AdminHeader extends StatelessWidget {
  final String firstName;
  final AnimationController entryCtrl;

  const _AdminHeader({
    required this.firstName,
    required this.entryCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: FadeTransition(
        opacity: CurvedAnimation(
          parent: entryCtrl,
          curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ADMIN DASHBOARD',
              style: AppTheme.labelStyle,
            ),
            const SizedBox(height: 4),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [AppTheme.champagne, AppTheme.gold],
              ).createShader(bounds),
              child: Text(
                'Selam, $firstName',
                style: GoogleFonts.cormorantGaramond(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  // White is required here: ShaderMask blends over it.
                  // This is intentional and not a theme violation.
                  color: AppTheme.white,
                  height: 1.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Tab bar ───────────────────────────────────────────────────────────────────
class _AdminTabBar extends StatelessWidget {
  final TabController controller;
  const _AdminTabBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: AppTheme.glassSurface,
          borderRadius: BorderRadius.circular(AppTheme.pillRadius),
          border: Border.all(color: AppTheme.glassBorder, width: 1),
        ),
        child: TabBar(
          controller: controller,
          indicator: BoxDecoration(
            gradient: AppTheme.goldGradient,
            borderRadius: BorderRadius.circular(AppTheme.pillRadius),
            boxShadow: [
              BoxShadow(
                color: AppTheme.gold.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: AppTheme.navy,
          unselectedLabelColor: AppTheme.midText,
          labelStyle: GoogleFonts.jost(
              fontSize: 10, fontWeight: FontWeight.w500, letterSpacing: 2.0),
          unselectedLabelStyle: GoogleFonts.jost(
              fontSize: 10, fontWeight: FontWeight.w300, letterSpacing: 2.0),
          tabs: const [
            Tab(text: 'OVERVIEW'),
            Tab(text: 'ORDERS'),
          ],
        ),
      ),
    );
  }
}

// ── Overview tab ──────────────────────────────────────────────────────────────
class _OverviewTab extends StatelessWidget {
  final AdminProvider admin;
  final AnimationController entryCtrl;

  const _OverviewTab({
    required this.admin,
    required this.entryCtrl,
  });

  @override
  Widget build(BuildContext context) {
    if (admin.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 1.5,
          color: AppTheme.gold,
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FadeTransition(
            opacity: CurvedAnimation(
              parent: entryCtrl,
              curve: const Interval(0.2, 0.8, curve: Curves.easeIn),
            ),
            child: _StatusGrid(admin: admin),
          ),
          const SizedBox(height: 24),
          FadeTransition(
            opacity: CurvedAnimation(
              parent: entryCtrl,
              curve: const Interval(0.3, 0.9, curve: Curves.easeIn),
            ),
            child: _RevenueCard(admin: admin),
          ),
          const SizedBox(height: 24),
          FadeTransition(
            opacity: CurvedAnimation(
              parent: entryCtrl,
              curve: const Interval(0.4, 1.0, curve: Curves.easeIn),
            ),
            child: _WireCalculatorCard(admin: admin),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () async {
              await context.read<AuthProvider>().signOut();
            },
            child: Container(
              height: AppTheme.buttonHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                border: Border.all(
                  color: AppTheme.errorRed.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              child: Center(
                child: Text(
                  'SIGN OUT',
                  style: GoogleFonts.jost(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 2.5,
                    color: AppTheme.errorRed.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Status grid ───────────────────────────────────────────────────────────────
class _StatusGrid extends StatelessWidget {
  final AdminProvider admin;
  const _StatusGrid({required this.admin});

  @override
  Widget build(BuildContext context) {
    final items = [
      _GridItem(
          label: 'PENDING', count: admin.pendingCount, color: AppTheme.gold),
      _GridItem(
          label: 'PAID', count: admin.paidCount, color: AppTheme.blueAccent),
      _GridItem(
          label: 'DISPATCHED',
          count: admin.dispatchedCount,
          color: AppTheme.warningAmber),
      _GridItem(
          label: 'DELIVERED',
          count: admin.deliveredCount,
          color: AppTheme.successGreen),
      _GridItem(
          label: 'DECLINED',
          count: admin.declinedCount,
          color: AppTheme.errorRed),
      _GridItem(
          label: 'ALL TIME',
          count: admin.totalOrders,
          color: AppTheme.champagne),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ORDER STATUS', style: AppTheme.labelStyle),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.2,
          ),
          itemCount: items.length,
          itemBuilder: (_, i) => _StatusCell(item: items[i]),
        ),
      ],
    );
  }
}

class _GridItem {
  final String label;
  final int count;
  final Color color;
  const _GridItem(
      {required this.label, required this.count, required this.color});
}

class _StatusCell extends StatelessWidget {
  final _GridItem item;
  const _StatusCell({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.glassSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.color.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [
                item.color,
                item.color.withValues(alpha: 0.7),
              ],
            ).createShader(bounds),
            child: Text(
              '${item.count}',
              style: GoogleFonts.cormorantGaramond(
                fontSize: 30,
                fontWeight: FontWeight.w600,
                // White required: ShaderMask renders through it.
                color: AppTheme.white,
                height: 1.0,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.label,
            style: GoogleFonts.jost(
              fontSize: 7,
              fontWeight: FontWeight.w300,
              letterSpacing: 2.0,
              color: item.color.withValues(alpha: 0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Revenue card ──────────────────────────────────────────────────────────────
class _RevenueCard extends StatelessWidget {
  final AdminProvider admin;
  const _RevenueCard({required this.admin});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.glassCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('THIS MONTH', style: AppTheme.labelStyle),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _RevenueLine(
                  label: 'Orders',
                  value: '${admin.monthOrderCount}',
                  color: AppTheme.champagne,
                  large: true,
                ),
              ),
              Expanded(
                child: _RevenueLine(
                  label: 'Platform Revenue',
                  value: 'EUR ${admin.monthPlatformRevenue.toStringAsFixed(2)}',
                  color: AppTheme.gold,
                  large: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(height: 0.5, color: AppTheme.glassBorder),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _RevenueLine(
                  label: 'Stripe Fees (est.)',
                  value: '- EUR ${admin.monthlyStripeFees.toStringAsFixed(2)}',
                  color: AppTheme.errorRed,
                  large: false,
                ),
              ),
              Expanded(
                child: _RevenueLine(
                  label: 'Ethiopian Co. Cost',
                  value:
                      '- EUR ${admin.ethiopianCoMonthlyCost.toStringAsFixed(2)}',
                  color: AppTheme.errorRed,
                  large: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.successGreen.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.successGreen.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'NET THIS MONTH',
                  style: GoogleFonts.jost(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 2.0,
                    color: AppTheme.successGreen.withValues(alpha: 0.8),
                  ),
                ),
                Text(
                  'EUR ${admin.monthlyNetRevenue.toStringAsFixed(2)}',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.successGreen,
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

class _RevenueLine extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool large;

  const _RevenueLine({
    required this.label,
    required this.value,
    required this.color,
    required this.large,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.jost(
            fontSize: 10,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.5,
            color: AppTheme.midText,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: large
              ? GoogleFonts.cormorantGaramond(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: color,
                )
              : GoogleFonts.jost(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: color,
                ),
        ),
      ],
    );
  }
}

// ── Monthly wire calculator ───────────────────────────────────────────────────
class _WireCalculatorCard extends StatelessWidget {
  final AdminProvider admin;
  const _WireCalculatorCard({required this.admin});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.glassCard(
        borderColor: AppTheme.gold.withValues(alpha: 0.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('MONTHLY WIRE TO ETHIOPIA', style: AppTheme.labelStyle),
              const Spacer(),
              const Icon(Icons.calculate_outlined,
                  color: AppTheme.gold, size: 18),
            ],
          ),
          const SizedBox(height: 16),
          _WireLine(
            label:
                'Food float (${admin.monthOrderCount} orders × EUR ${admin.foodCostPerOrderEur})',
            value: 'EUR ${admin.monthFoodFloat.toStringAsFixed(2)}',
            color: AppTheme.champagne,
          ),
          const SizedBox(height: 10),
          _WireLine(
            label: 'Ethiopian company costs',
            value: 'EUR ${admin.ethiopianCoMonthlyCost.toStringAsFixed(2)}',
            color: AppTheme.champagne,
          ),
          const SizedBox(height: 10),
          _WireLine(
            label: 'FX movement buffer',
            value: 'EUR ${admin.monthlyWireBuffer.toStringAsFixed(2)}',
            color: AppTheme.champagne,
          ),
          const SizedBox(height: 14),
          Container(height: 0.5, color: AppTheme.gold.withValues(alpha: 0.2)),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SEND THIS MONTH',
                style: GoogleFonts.jost(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 2.0,
                  color: AppTheme.gold.withValues(alpha: 0.8),
                ),
              ),
              ShaderMask(
                shaderCallback: (bounds) =>
                    AppTheme.goldGradient.createShader(bounds),
                child: Text(
                  'EUR ${admin.monthlyWireAmount.toStringAsFixed(2)}',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    // White required: ShaderMask renders through it.
                    color: AppTheme.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.gold.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppTheme.gold.withValues(alpha: 0.15),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded,
                    size: 14, color: AppTheme.gold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Wire via SEPA / SWIFT settlement on the last day of each month. NBE conversion happens automatically on receipt.',
                    style: GoogleFonts.jost(
                      fontSize: 10,
                      fontWeight: FontWeight.w300,
                      color: AppTheme.champagne.withValues(alpha: 0.6),
                      height: 1.5,
                      letterSpacing: 0.2,
                    ),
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

class _WireLine extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _WireLine({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.jost(
              fontSize: 11,
              fontWeight: FontWeight.w300,
              color: AppTheme.midText,
              letterSpacing: 0.2,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: GoogleFonts.jost(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: color,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

// ── Orders tab ────────────────────────────────────────────────────────────────
class _OrdersTab extends StatelessWidget {
  final List<RequestModel> orders;
  final String selectedFilter;
  final void Function(String) onFilterChanged;
  final AnimationController entryCtrl;

  const _OrdersTab({
    required this.orders,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.entryCtrl,
  });

  static const _filters = [
    _Filter(label: 'ALL', value: 'all'),
    _Filter(label: 'PENDING', value: AppConstants.requestPending),
    _Filter(label: 'PAID', value: AppConstants.requestPaid),
    _Filter(label: 'DISPATCHED', value: AppConstants.requestDispatched),
    _Filter(label: 'DELIVERED', value: AppConstants.requestDelivered),
    _Filter(label: 'DECLINED', value: AppConstants.requestDeclined),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 36,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final f = _filters[i];
              final isSelected = selectedFilter == f.value;
              return GestureDetector(
                onTap: () => onFilterChanged(f.value),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.gold.withValues(alpha: 0.12)
                        : AppTheme.glassSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.gold.withValues(alpha: 0.4)
                          : AppTheme.glassBorder,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    f.label,
                    style: GoogleFonts.jost(
                      fontSize: 9,
                      fontWeight:
                          isSelected ? FontWeight.w500 : FontWeight.w300,
                      letterSpacing: 1.8,
                      color: isSelected ? AppTheme.champagne : AppTheme.midText,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: orders.isEmpty
              ? Center(
                  child: Text(
                    'No orders for this filter.',
                    style: AppTheme.bodyStyle,
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                  itemCount: orders.length,
                  itemBuilder: (_, i) => _AdminOrderCard(request: orders[i]),
                ),
        ),
      ],
    );
  }
}

class _Filter {
  final String label;
  final String value;
  const _Filter({required this.label, required this.value});
}

// ── Admin order card ──────────────────────────────────────────────────────────
class _AdminOrderCard extends StatelessWidget {
  final RequestModel request;
  const _AdminOrderCard({required this.request});

  Color get _statusColor {
    switch (request.status) {
      case AppConstants.requestPending:
        return AppTheme.gold;
      case AppConstants.requestMatched:
        return AppTheme.blueAccent;
      case AppConstants.requestPaid:
        return AppTheme.warningAmber;
      case AppConstants.requestDispatched:
        return AppTheme.blueAccent;
      case AppConstants.requestDelivered:
        return AppTheme.successGreen;
      case AppConstants.requestDeclined:
      case AppConstants.requestCancelled:
      case AppConstants.requestExpired:
        return AppTheme.errorRed;
      default:
        return AppTheme.midText;
    }
  }

  @override
  Widget build(BuildContext context) {
    final date =
        AppHelpers.formatDateShort(request.updatedAt ?? request.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.glassSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _statusColor.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: _statusColor.withValues(alpha: 0.8),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.requesterName.isNotEmpty
                      ? request.requesterName
                      : 'Guest',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.white.withValues(alpha: 0.8),
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  request.foodType.isNotEmpty ? request.foodType : 'Meal',
                  style: GoogleFonts.jost(
                    fontSize: 11,
                    fontWeight: FontWeight.w300,
                    color: AppTheme.midText,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                request.status.toUpperCase(),
                style: GoogleFonts.jost(
                  fontSize: 8,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.8,
                  color: _statusColor.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                date,
                style: GoogleFonts.jost(
                  fontSize: 10,
                  fontWeight: FontWeight.w300,
                  color: AppTheme.midText,
                ),
              ),
              if (request.agreedPrice != null) ...[
                const SizedBox(height: 2),
                Text(
                  'EUR ${request.agreedPrice!.toStringAsFixed(2)}',
                  style: GoogleFonts.jost(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: AppTheme.champagne,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ── Background ────────────────────────────────────────────────────────────────
class _AdminBackground extends StatelessWidget {
  final Size size;
  const _AdminBackground({required this.size});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: size, painter: _AdminBgPainter());
}

class _AdminBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);

    // Gradient background — inline colors intentional in CustomPainter
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0E0A04),
          Color(0xFF0A0D16),
          Color(0xFF060A14),
          Color(0xFF040C16),
        ],
        stops: [0.0, 0.35, 0.65, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    // Bloom — inline colors intentional in CustomPainter
    final bloom = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.6),
        radius: 0.7,
        colors: [
          const Color(0xFFB06010).withValues(alpha: 0.10),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bloom);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── Grain overlay ─────────────────────────────────────────────────────────────
class _GrainOverlay extends StatelessWidget {
  final double opacity;
  const _GrainOverlay({required this.opacity});

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: opacity,
        child: CustomPaint(
            size: MediaQuery.of(context).size, painter: _GrainPainter()),
      );
}

class _GrainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // White grain dots — intentional, not a theme violation
    final paint = Paint()..color = AppTheme.white;
    for (double x = 0; x < size.width; x += 3.5) {
      for (double y = 0; y < size.height; y += 3.5) {
        if (((x * 127 + y * 311) % 7) < 1) {
          canvas.drawCircle(Offset(x, y), 0.5, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
