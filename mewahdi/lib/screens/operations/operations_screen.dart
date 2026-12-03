import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';

class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key});

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;
  late final TabController _tabCtrl;

  final FirestoreService _db = FirestoreService();

  List<RequestModel> _activeOrders = [];
  List<RequestModel> _historyOrders = [];
  String? _streamError;
  final Set<String> _updatingIds = {};

  StreamSubscription<List<RequestModel>>? _activeSub;
  StreamSubscription<List<RequestModel>>? _historySub;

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

    // ── ACTIVE ORDERS STREAM ───────────────────────────────────────────────
    _activeSub = _db.activeOperationsStream().listen(
      (orders) {
        if (!mounted) return;
        setState(() {
          _activeOrders = orders;
          _streamError = null;
        });
      },
      onError: (e) {
        if (!mounted) return;
        setState(() => _streamError = 'Active orders stream error: $e');
      },
    );

    // ── HISTORY STREAM ─────────────────────────────────────────────────────
    _historySub = _db.todayTerminalOrdersStream().listen(
      (orders) {
        if (!mounted) return;
        final now = DateTime.now().toUtc();

        setState(() {
          _historyOrders = orders.where((r) {
            final isTerminal =
                r.isDelivered || r.isCancelled || r.isDeclined || r.isExpired;

            final updated = r.updatedAt?.toUtc();
            final isToday = updated != null &&
                updated.year == now.year &&
                updated.month == now.month &&
                updated.day == now.day;

            return isTerminal && isToday;
          }).toList();
        });
      },
      onError: (e) {
        if (!mounted) return;
        setState(() => _streamError ??= 'History stream error: $e');
      },
    );
  }

  @override
  void dispose() {
    _activeSub?.cancel();
    _historySub?.cancel();

    _entryCtrl.dispose();
    _grainCtrl.dispose();
    _tabCtrl.dispose();

    super.dispose();
  }

  Future<void> _handleAdvanceStatus(RequestModel order) async {
    if (_updatingIds.contains(order.id)) return;
    setState(() => _updatingIds.add(order.id));

    try {
      if (order.isPaid) {
        await _db.dispatchRequest(order.id);
        if (mounted) {
          _showSnack('Order dispatched to courier', AppTheme.gold);
        }
      } else if (order.isDispatched) {
        await _db.markRequestDelivered(order.id);
        if (mounted) {
          _showSnack('Order marked as delivered', AppTheme.successGreen);
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnack('Update failed: $e', AppTheme.errorRed);
      }
    } finally {
      if (mounted) {
        setState(() => _updatingIds.remove(order.id));
      }
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: GoogleFonts.jost(color: AppTheme.navy, fontSize: 13),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final first = user?.name.split(' ').first ?? 'Operator';

    return Scaffold(
      backgroundColor: AppTheme.navy,
      body: Stack(
        children: [
          // Ambient background gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF060F1C),
                  Color(0xFF0A1828),
                  Color(0xFF040C16),
                ],
              ),
            ),
          ),

          // Subtle animated grain
          AnimatedBuilder(
            animation: _grainCtrl,
            builder: (_, __) => IgnorePointer(
              child: Opacity(
                opacity: 0.018 + (_grainCtrl.value * 0.010),
                child: CustomPaint(
                  size: MediaQuery.of(context).size,
                  painter: _GrainPainter(),
                ),
              ),
            ),
          ),

          SafeArea(
            child: FadeTransition(
              opacity: CurvedAnimation(
                parent: _entryCtrl,
                curve: Curves.easeOut,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header ───────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ADDIS OPERATIONS DESK',
                                style: GoogleFonts.jost(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 3.0,
                                  color: AppTheme.gold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Welcome, $first',
                                style: GoogleFonts.cormorantGaramond(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Sign out',
                          onPressed: () => auth.signOut(),
                          icon: const Icon(
                            Icons.logout_rounded,
                            color: AppTheme.midText,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Summary Metrics Bar ──────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        _MetricTile(
                          label: 'ACTIVE QUEUE',
                          value: '${_activeOrders.length}',
                          accent: AppTheme.gold,
                        ),
                        const SizedBox(width: 12),
                        _MetricTile(
                          label: 'COMPLETED TODAY',
                          value: '${_historyOrders.length}',
                          accent: AppTheme.successGreen,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Error Banner (if Firestore index/network issue) ──────
                  if (_streamError != null)
                    Container(
                      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.errorRed.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.errorRed.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        _streamError!,
                        style: GoogleFonts.jost(
                          fontSize: 12,
                          color: AppTheme.errorRed,
                        ),
                      ),
                    ),

                  // ── Tabs ─────────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0x0DFFFFFF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0x26E8A030)),
                      ),
                      child: TabBar(
                        controller: _tabCtrl,
                        indicator: BoxDecoration(
                          gradient: AppTheme.goldGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        dividerColor: Colors.transparent,
                        labelColor: AppTheme.navy,
                        unselectedLabelColor: AppTheme.midText,
                        labelStyle: GoogleFonts.jost(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.8,
                        ),
                        tabs: [
                          Tab(text: 'ACTIVE (${_activeOrders.length})'),
                          Tab(text: 'TODAY (${_historyOrders.length})'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Order Lists ──────────────────────────────────────────
                  Expanded(
                    child: TabBarView(
                      controller: _tabCtrl,
                      children: [
                        _OrdersList(
                          orders: _activeOrders,
                          emptyTitle: 'No active orders right now',
                          emptySubtitle:
                              'Paid hostings will appear here immediately for dispatch.',
                          updatingIds: _updatingIds,
                          onAdvance: _handleAdvanceStatus,
                        ),
                        _OrdersList(
                          orders: _historyOrders,
                          emptyTitle: 'No completed orders today',
                          emptySubtitle:
                              'Delivered and closed orders from today appear here.',
                          updatingIds: _updatingIds,
                          onAdvance: null,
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
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0x0AFFFFFF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.jost(
                fontSize: 9,
                fontWeight: FontWeight.w500,
                letterSpacing: 2.2,
                color: AppTheme.midText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.cormorantGaramond(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersList extends StatelessWidget {
  final List<RequestModel> orders;
  final String emptyTitle;
  final String emptySubtitle;
  final Set<String> updatingIds;
  final Future<void> Function(RequestModel)? onAdvance;

  const _OrdersList({
    required this.orders,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.updatingIds,
    required this.onAdvance,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                color: AppTheme.gold,
                size: 38,
              ),
              const SizedBox(height: 14),
              Text(
                emptyTitle,
                style: GoogleFonts.cormorantGaramond(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                emptySubtitle,
                style: GoogleFonts.jost(
                  fontSize: 12,
                  fontWeight: FontWeight.w300,
                  color: AppTheme.midText,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, index) {
        final order = orders[index];
        return _OrderCard(
          order: order,
          isUpdating: updatingIds.contains(order.id),
          onAdvance: onAdvance == null ? null : () => onAdvance!(order),
        );
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  final RequestModel order;
  final bool isUpdating;
  final VoidCallback? onAdvance;

  const _OrderCard({
    required this.order,
    required this.isUpdating,
    required this.onAdvance,
  });

  Color get _statusColor {
    if (order.isPaid) return AppTheme.gold;
    if (order.isDispatched) return Colors.lightBlueAccent;
    if (order.isDelivered) return AppTheme.successGreen;
    return AppTheme.errorRed;
  }

  String get _actionLabel {
    if (order.isPaid) return 'DISPATCH TO COURIER';
    if (order.isDispatched) return 'MARK AS DELIVERED';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final priceStr = order.agreedPrice != null
        ? '€${order.agreedPrice!.toStringAsFixed(2)}'
        : '—';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0x0DFFFFFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _statusColor.withValues(alpha: 0.32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Dish name + Status badge
          Row(
            children: [
              Expanded(
                child: Text(
                  order.foodType.isEmpty ? 'Meal Order' : order.foodType,
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.white,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _statusColor.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  order.status.toUpperCase(),
                  style: GoogleFonts.jost(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                    color: _statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Recipient & Price
          Row(
            children: [
              const Icon(Icons.person_outline,
                  size: 14, color: AppTheme.midText),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${order.requesterName}${order.requesterPhone != null && order.requesterPhone!.isNotEmpty ? ' • ${order.requesterPhone}' : ''}',
                  style: GoogleFonts.jost(
                    fontSize: 12,
                    color: AppTheme.whiteDim,
                  ),
                ),
              ),
              Text(
                priceStr,
                style: GoogleFonts.jost(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Delivery Location
          if (order.deliveryLocation.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 14, color: AppTheme.midText),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.deliveryLocation,
                    style: GoogleFonts.jost(
                      fontSize: 12,
                      fontWeight: FontWeight.w300,
                      color: AppTheme.midText,
                    ),
                  ),
                ),
              ],
            ),

          // Note if present
          if (order.message.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Note: ${order.message}',
              style: GoogleFonts.jost(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: AppTheme.champagne.withValues(alpha: 0.8),
              ),
            ),
          ],

          // Order ID & Action Button
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'ID: ${order.id.length > 8 ? order.id.substring(0, 8) : order.id}',
                style: GoogleFonts.jost(
                  fontSize: 10,
                  letterSpacing: 1.0,
                  color: AppTheme.midText,
                ),
              ),
              const Spacer(),
              if (onAdvance != null && _actionLabel.isNotEmpty)
                GestureDetector(
                  onTap: isUpdating ? null : onAdvance,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppTheme.goldGradient,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: isUpdating
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.5,
                              color: AppTheme.navy,
                            ),
                          )
                        : Text(
                            _actionLabel,
                            style: GoogleFonts.jost(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.5,
                              color: AppTheme.navy,
                            ),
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

class _GrainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    for (double x = 0; x < size.width; x += 3.5) {
      for (double y = 0; y < size.height; y += 3.5) {
        final v = ((x * 127 + y * 311) % 7);
        if (v < 1) canvas.drawCircle(Offset(x, y), 0.5, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
