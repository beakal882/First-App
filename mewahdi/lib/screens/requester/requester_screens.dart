import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/helpers.dart';
import '../../providers/providers.dart';
import '../../models/models.dart';
import '../../models/user_model.dart';
import '../../widgets/mewahdi_avatar.dart';

class RequesterHomeScreen extends StatefulWidget {
  const RequesterHomeScreen({super.key});

  @override
  State<RequesterHomeScreen> createState() => _RequesterHomeScreenState();
}

class _RequesterHomeScreenState extends State<RequesterHomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;
  late final TabController _tabCtrl;
  Timer? _timerTick;

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();

    _grainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat(reverse: true);

    _tabCtrl = TabController(length: 2, vsync: this);

    final uid = context.read<AuthProvider>().user?.uid;
    if (uid != null) {
      context.read<RequestProvider>().listenMyRequests(uid);
    }

    // Refresh countdown timers every 30 s
    _timerTick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _grainCtrl.dispose();
    _tabCtrl.dispose();
    _timerTick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final auth = context.watch<AuthProvider>();
    final reqs = context.watch<RequestProvider>();
    final user = auth.user;
    final first = user?.name.split(' ').first ?? 'there';
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'GOOD MORNING'
        : hour < 17
            ? 'GOOD AFTERNOON'
            : 'GOOD EVENING';

    // Active requests (includes paid & dispatched orders in transit)
    final pending = reqs.myRequests
        .where((r) => r.isPending || r.isMatched || r.isPaid || r.isDispatched)
        .toList();

    final history = reqs.myRequests
        .where((r) =>
            r.isDelivered ||
            r.status == AppConstants.requestDeclined ||
            r.status == AppConstants.requestCancelled ||
            r.status == AppConstants.requestExpired)
        .toList();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final exit = await showDialog<bool>(
          context: context,
          builder: (_) => const _ExitDialog(),
        );
        if ((exit ?? false) && context.mounted) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.navy,
        body: Stack(
          children: [
            _RequesterBackground(size: size),
            AnimatedBuilder(
              animation: _grainCtrl,
              builder: (_, __) =>
                  _GrainOverlay(opacity: 0.018 + (_grainCtrl.value * 0.010)),
            ),

            // Top ambient glow
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: size.height * 0.28,
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.5),
                    radius: 0.8,
                    colors: [Color(0x0F4AADE8), Colors.transparent],
                  ),
                ),
              ),
            ),

            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(
                    greeting: greeting,
                    firstName: first,
                    user: user,
                    entryCtrl: _entryCtrl,
                  ),
                  const SizedBox(height: 24),
                  FadeTransition(
                    opacity: CurvedAnimation(
                      parent: _entryCtrl,
                      curve: const Interval(0.2, 0.8, curve: Curves.easeIn),
                    ),
                    child: _TabBar(controller: _tabCtrl),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: TabBarView(
                      controller: _tabCtrl,
                      children: [
                        _PendingTab(
                          requests: pending,
                          entryCtrl: _entryCtrl,
                        ),
                        _HistoryTab(
                          requests: history,
                          entryCtrl: _entryCtrl,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // FAB
            Positioned(
              bottom: 32,
              right: 24,
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: _entryCtrl,
                  curve: const Interval(0.6, 1.0, curve: Curves.easeIn),
                ),
                child: _AddisGibzjaFab(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.menuSelection,
                    arguments: false,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────
class _Header extends StatelessWidget {
  final String greeting;
  final String firstName;
  final UserModel? user;
  final AnimationController entryCtrl;

  const _Header({
    required this.greeting,
    required this.firstName,
    required this.user,
    required this.entryCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: FadeTransition(
              opacity: CurvedAnimation(
                parent: entryCtrl,
                curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    style: GoogleFonts.jost(
                      fontSize: 10,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 3.5,
                      color: AppTheme.midText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [AppTheme.champagne, AppTheme.gold],
                    ).createShader(bounds),
                    child: Text(
                      'Selam, $firstName',
                      style: GoogleFonts.cormorantGaramond(
                        fontSize: 30,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),
                  ),
                  // Reflection
                  Opacity(
                    opacity: 0.12,
                    child: Transform(
                      alignment: Alignment.topCenter,
                      transform: Matrix4.diagonal3Values(1.0, -1.0, 1.0),
                      child: ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [AppTheme.champagne, Colors.transparent],
                        ).createShader(bounds),
                        child: Text(
                          'Selam, $firstName',
                          style: GoogleFonts.cormorantGaramond(
                            fontSize: 30,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (user != null)
            MewahdiAvatar(
              name: user!.name,
              photoUrl: user!.photoUrl,
              route: AppRoutes.profile,
            ),
        ],
      ),
    );
  }
}

// ── Tab bar ───────────────────────────────────────────────────────────────────
class _TabBar extends StatelessWidget {
  final TabController controller;
  const _TabBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: const Color(0x0AFFFFFF),
          borderRadius: BorderRadius.circular(50),
          border: Border.all(color: const Color(0x26E8A030), width: 1),
        ),
        child: TabBar(
          controller: controller,
          indicator: BoxDecoration(
            gradient: AppTheme.goldGradient,
            borderRadius: BorderRadius.circular(50),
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
            fontSize: 10,
            fontWeight: FontWeight.w500,
            letterSpacing: 2.0,
          ),
          unselectedLabelStyle: GoogleFonts.jost(
            fontSize: 10,
            fontWeight: FontWeight.w300,
            letterSpacing: 2.0,
          ),
          tabs: const [
            Tab(text: 'PENDING'),
            Tab(text: 'HISTORY'),
          ],
        ),
      ),
    );
  }
}

// ── Pending tab ───────────────────────────────────────────────────────────────
class _PendingTab extends StatelessWidget {
  final List<RequestModel> requests;
  final AnimationController entryCtrl;

  const _PendingTab({required this.requests, required this.entryCtrl});

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return _EmptyState(
        entryCtrl: entryCtrl,
        title: 'No pending requests',
        subtitle: 'Tap the button below to request a meal.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
      itemCount: requests.length,
      itemBuilder: (_, i) => _PendingCard(request: requests[i]),
    );
  }
}

// ── History tab ───────────────────────────────────────────────────────────────
class _HistoryTab extends StatelessWidget {
  final List<RequestModel> requests;
  final AnimationController entryCtrl;

  const _HistoryTab({required this.requests, required this.entryCtrl});

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return _EmptyState(
        entryCtrl: entryCtrl,
        title: 'No history yet',
        subtitle: 'Completed and declined requests will appear here.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
      itemCount: requests.length,
      itemBuilder: (_, i) => _HistoryCard(request: requests[i]),
    );
  }
}

// ── Pending card ──────────────────────────────────────────────────────────────
class _PendingCard extends StatelessWidget {
  final RequestModel request;
  const _PendingCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final timeLeft = _timeLeft();
    final timerColor = _timerColor(timeLeft);
    final statusLabel = _statusLabel();
    final statusColor = _statusColor();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: const Color(0x0AFFFFFF),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: const Color(0x1AE8A030), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (request.isMatched || request.isPaid || request.isDispatched)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  gradient: const RadialGradient(
                    center: Alignment.topLeft,
                    radius: 1.2,
                    colors: [Color(0x0AE8A030), Colors.transparent],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Meal name + status pill
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        request.foodType.isNotEmpty
                            ? request.foodType
                            : 'Meal Request',
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _StatusPill(label: statusLabel, color: statusColor),
                  ],
                ),

                const SizedBox(height: 6),

                if (request.isDispatched)
                  Text(
                    'Courier is on the way with your meal',
                    style: GoogleFonts.jost(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.3,
                      color: AppTheme.gold,
                    ),
                  )
                else if (request.isMatched || request.isPaid)
                  Text(
                    'Hoster confirmed',
                    style: GoogleFonts.jost(
                      fontSize: 11,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.3,
                      color: AppTheme.successGreen.withValues(alpha: 0.8),
                    ),
                  ),

                const SizedBox(height: 14),

                // Expiry / transit status
                Row(
                  children: [
                    Text(
                      (request.isPaid || request.isDispatched)
                          ? 'Delivery status'
                          : 'Expires in',
                      style: GoogleFonts.jost(
                        fontSize: 10,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 1.5,
                        color: AppTheme.midText,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: timerColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: timerColor.withValues(alpha: 0.25),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        timeLeft,
                        style: GoogleFonts.jost(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.5,
                          color: timerColor,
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
    );
  }

  String _timeLeft() {
    if (request.isDelivered) return 'Delivered';
    if (request.isDispatched) return 'Out for delivery';
    if (request.isPaid) return 'Preparing order';
    if (request.status == AppConstants.requestCancelled) return 'Cancelled';
    if (request.status == AppConstants.requestDeclined) return 'Declined';
    final expiry =
        request.expiresAt ?? request.createdAt.add(const Duration(hours: 6));
    final remaining = expiry.difference(DateTime.now());
    if (remaining.isNegative) return 'Expired';
    if (remaining.inMinutes < 60) return '${remaining.inMinutes}m left';
    return '${remaining.inHours}h ${remaining.inMinutes % 60}m left';
  }

  Color _timerColor(String timeLeft) {
    if (timeLeft == 'Delivered' || timeLeft == 'Preparing order') {
      return AppTheme.successGreen;
    }
    if (timeLeft == 'Out for delivery') return AppTheme.gold;
    if (timeLeft == 'Expired' ||
        timeLeft == 'Cancelled' ||
        timeLeft == 'Declined') {
      return AppTheme.errorRed;
    }
    final expiry =
        request.expiresAt ?? request.createdAt.add(const Duration(hours: 6));
    final remaining = expiry.difference(DateTime.now());
    if (remaining.inMinutes < 30) return AppTheme.errorRed;
    if (remaining.inMinutes < 120) return AppTheme.warningAmber;
    return AppTheme.whiteDim;
  }

  String _statusLabel() {
    switch (request.status) {
      case AppConstants.requestPending:
        return 'PENDING';
      case AppConstants.requestMatched:
        return 'MATCHED';
      case AppConstants.requestPaid:
        return 'PAID';
      case AppConstants.requestDispatched:
        return 'ON THE WAY';
      case AppConstants.requestDelivered:
        return 'DELIVERED';
      case AppConstants.requestCancelled:
        return 'CANCELLED';
      case AppConstants.requestDeclined:
        return 'DECLINED';
      case AppConstants.requestExpired:
        return 'EXPIRED';
      default:
        return 'UNKNOWN';
    }
  }

  Color _statusColor() {
    switch (request.status) {
      case AppConstants.requestPending:
        return AppTheme.gold;
      case AppConstants.requestMatched:
      case AppConstants.requestDispatched:
        return AppTheme.blueAccent;
      case AppConstants.requestPaid:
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
}

// ── History card ──────────────────────────────────────────────────────────────
class _HistoryCard extends StatelessWidget {
  final RequestModel request;
  const _HistoryCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final date = AppHelpers.formatDateShort(
      request.updatedAt ?? request.createdAt,
    );

    final isDeclined = request.status == AppConstants.requestDeclined;
    final isCancelled = request.status == AppConstants.requestCancelled;
    final isExpired = request.status == AppConstants.requestExpired;
    final isDelivered = request.isDelivered;

    final dotColor = isDelivered
        ? AppTheme.successGreen
        : (isDeclined || isCancelled || isExpired)
            ? AppTheme.errorRed
            : AppTheme.midText;

    final statusLabel = isDelivered
        ? 'DELIVERED'
        : isDeclined
            ? 'DECLINED'
            : isCancelled
                ? 'CANCELLED'
                : isExpired
                    ? 'EXPIRED'
                    : '—';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0x08FFFFFF),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: const Color(0x0FE8A030), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            // Status dot
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor.withValues(alpha: 0.7),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: dotColor.withValues(alpha: 0.4),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.foodType.isNotEmpty
                        ? request.foodType
                        : 'Meal Request',
                    style: GoogleFonts.cormorantGaramond(
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.white.withValues(alpha: 0.75),
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    request.deliveryLocation.isNotEmpty
                        ? request.deliveryLocation
                        : 'No location set',
                    style: GoogleFonts.jost(
                      fontSize: 11,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.3,
                      color: AppTheme.midText,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  statusLabel,
                  style: GoogleFonts.jost(
                    fontSize: 8,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 2.0,
                    color: dotColor.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  date,
                  style: GoogleFonts.jost(
                    fontSize: 10,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 0.3,
                    color: AppTheme.midText,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Status pill ───────────────────────────────────────────────────────────────
class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Text(
        label,
        style: GoogleFonts.jost(
          fontSize: 9,
          fontWeight: FontWeight.w500,
          letterSpacing: 2.0,
          color: color,
        ),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final AnimationController entryCtrl;
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.entryCtrl,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: entryCtrl,
        curve: const Interval(0.5, 1.0, curve: Curves.easeIn),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: GoogleFonts.cormorantGaramond(
                fontSize: 22,
                fontWeight: FontWeight.w300,
                color: AppTheme.whiteDim,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              style: GoogleFonts.jost(
                fontSize: 12,
                fontWeight: FontWeight.w300,
                letterSpacing: 0.3,
                color: AppTheme.midText,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── FAB ───────────────────────────────────────────────────────────────────────
class _AddisGibzjaFab extends StatelessWidget {
  final VoidCallback onPressed;
  const _AddisGibzjaFab({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          gradient: AppTheme.goldGradient,
          borderRadius: BorderRadius.circular(AppTheme.pillRadius),
          boxShadow: [
            BoxShadow(
              color: AppTheme.gold.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: AppTheme.gold.withValues(alpha: 0.15),
              blurRadius: 40,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: AppTheme.navy.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, size: 13, color: AppTheme.navy),
            ),
            const SizedBox(width: 10),
            Text(
              'Addis Gibzja',
              style: GoogleFonts.jost(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.5,
                color: AppTheme.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Exit dialog ───────────────────────────────────────────────────────────────
class _ExitDialog extends StatelessWidget {
  const _ExitDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.navyMid,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppTheme.glassBorder, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Leave Mewahdi?',
              style: GoogleFonts.cormorantGaramond(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppTheme.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Are you sure you want to exit?',
              style: GoogleFonts.jost(
                fontSize: 13,
                fontWeight: FontWeight.w300,
                color: AppTheme.whiteDim,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context, false),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.glassSurface,
                        borderRadius: BorderRadius.circular(50),
                        border:
                            Border.all(color: AppTheme.glassBorder, width: 1),
                      ),
                      child: Center(
                        child: Text(
                          'STAY',
                          style: GoogleFonts.jost(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 2.0,
                            color: AppTheme.champagne,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context, true),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.errorRed.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(
                          color: AppTheme.errorRed.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          'EXIT',
                          style: GoogleFonts.jost(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 2.0,
                            color: AppTheme.errorRed,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Background ────────────────────────────────────────────────────────────────
class _RequesterBackground extends StatelessWidget {
  final Size size;
  const _RequesterBackground({required this.size});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: size, painter: _RequesterBgPainter());
}

class _RequesterBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF060F1C),
          Color(0xFF0A1828),
          Color(0xFF060E1A),
          Color(0xFF040C16),
        ],
        stops: [0.0, 0.35, 0.65, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    final gloss = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.6, -0.6),
        radius: 0.7,
        colors: [
          const Color(0xFF0A2040).withValues(alpha: 0.5),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), gloss);

    final bottomV = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          Colors.black.withValues(alpha: 0.4),
          Colors.transparent,
        ],
      ).createShader(
          Rect.fromLTWH(0, size.height * 0.6, size.width, size.height * 0.4));
    canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.6, size.width, size.height * 0.4),
        bottomV);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── Grain overlay ─────────────────────────────────────────────────────────────
class _GrainOverlay extends StatelessWidget {
  final double opacity;
  const _GrainOverlay({required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: CustomPaint(
          size: MediaQuery.of(context).size, painter: _GrainPainter()),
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
