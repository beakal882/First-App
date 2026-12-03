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

class HosterHomeScreen extends StatefulWidget {
  const HosterHomeScreen({super.key});

  @override
  State<HosterHomeScreen> createState() => _HosterHomeScreenState();
}

class _HosterHomeScreenState extends State<HosterHomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;
  late final TabController _tabCtrl;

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
      context.read<RequestProvider>().listenMyHostings(uid);
    }
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _grainCtrl.dispose();
    _tabCtrl.dispose();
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

    // Incoming: still needs action from hoster
    final incoming =
        reqs.myHostings.where((r) => r.isPending || r.isMatched).toList();

    // Active / Completed / Declined history (includes paid & dispatched in transit)
    final history = reqs.myHostings
        .where((r) =>
            r.isPaid ||
            r.isDispatched ||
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
            _HosterBackground(size: size),
            AnimatedBuilder(
              animation: _grainCtrl,
              builder: (_, __) => _GrainOverlay(
                opacity: 0.018 + (_grainCtrl.value * 0.010),
              ),
            ),

            // Top ambient gold bloom
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: size.height * 0.30,
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.4),
                    radius: 0.85,
                    colors: [Color(0x12E8A030), Colors.transparent],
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
                        _IncomingTab(
                          requests: incoming,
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

            // Host Someone FAB
            Positioned(
              bottom: 32,
              right: 24,
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: _entryCtrl,
                  curve: const Interval(0.6, 1.0, curve: Curves.easeIn),
                ),
                child: _HostSomeoneFab(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.menuSelection,
                    arguments: true,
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
                      colors: [Color(0xFFF5C870), Color(0xFFE8A030)],
                    ).createShader(bounds),
                    child: Text(
                      'Selam, $firstName',
                      style: GoogleFonts.cormorantGaramond(
                        fontSize: 32,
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
                          colors: [AppTheme.gold, Colors.transparent],
                        ).createShader(bounds),
                        child: Text(
                          'Selam, $firstName',
                          style: GoogleFonts.cormorantGaramond(
                            fontSize: 32,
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
            Tab(text: 'INCOMING'),
            Tab(text: 'HISTORY'),
          ],
        ),
      ),
    );
  }
}

// ── Incoming tab ──────────────────────────────────────────────────────────────
class _IncomingTab extends StatelessWidget {
  final List<RequestModel> requests;
  final AnimationController entryCtrl;

  const _IncomingTab({required this.requests, required this.entryCtrl});

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return _EmptyState(
        entryCtrl: entryCtrl,
        title: 'No incoming requests',
        subtitle: 'When someone reaches out, they will appear here.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
      itemCount: requests.length,
      itemBuilder: (_, i) => _IncomingCard(request: requests[i]),
    );
  }
}

// ── Incoming card ─────────────────────────────────────────────────────────────
class _IncomingCard extends StatelessWidget {
  final RequestModel request;
  const _IncomingCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final timeAgo = AppHelpers.timeAgo(request.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0x0DFFFFFF),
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
          // Left edge gold line
          Positioned(
            left: 0,
            top: 16,
            bottom: 16,
            child: Container(
              width: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppTheme.gold.withValues(alpha: 0.4),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Requester name + time ago
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        request.requesterName.isNotEmpty
                            ? request.requesterName
                            : 'Guest',
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    Text(
                      timeAgo,
                      style: GoogleFonts.jost(
                        fontSize: 10,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 0.5,
                        color: AppTheme.gold.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Meal name
                Text(
                  request.foodType.isNotEmpty
                      ? request.foodType
                      : 'Meal Request',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.gold,
                    letterSpacing: 0.3,
                  ),
                ),

                const SizedBox(height: 4),

                // Delivery location
                if (request.deliveryLocation.isNotEmpty)
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 12, color: AppTheme.midText),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          request.deliveryLocation,
                          style: GoogleFonts.jost(
                            fontSize: 11,
                            fontWeight: FontWeight.w300,
                            letterSpacing: 0.3,
                            color: AppTheme.midText,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                const SizedBox(height: 8),

                // Personal note — letter style
                if (request.message.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0x08E8A030),
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: const Color(0x12E8A030), width: 1),
                    ),
                    child: Text(
                      request.message,
                      style: GoogleFonts.cormorantGaramond(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        fontStyle: FontStyle.italic,
                        color: AppTheme.whiteDim,
                        letterSpacing: 0.2,
                        height: 1.6,
                      ),
                    ),
                  ),

                const SizedBox(height: 8),

                // Phone number
                if (request.requesterPhone != null &&
                    request.requesterPhone!.isNotEmpty)
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined,
                          size: 12, color: AppTheme.midText),
                      const SizedBox(width: 4),
                      Text(
                        request.requesterPhone!,
                        style: GoogleFonts.jost(
                          fontSize: 11,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 0.5,
                          color: AppTheme.midText,
                        ),
                      ),
                    ],
                  ),

                const SizedBox(height: 18),

                // Action buttons
                Row(
                  children: [
                    // Accept and Pay
                    Expanded(
                      flex: 2,
                      child: GestureDetector(
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.payment,
                          arguments: request,
                        ),
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: AppTheme.goldGradient,
                            borderRadius: BorderRadius.circular(50),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.gold.withValues(alpha: 0.28),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              'ACCEPT AND PAY',
                              style: GoogleFonts.jost(
                                fontSize: 9,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 1.8,
                                color: AppTheme.navy,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    // Decline
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _handleDecline(context),
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(50),
                            border: Border.all(
                              color: AppTheme.errorRed.withValues(alpha: 0.35),
                              width: 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              'DECLINE',
                              style: GoogleFonts.jost(
                                fontSize: 9,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 1.8,
                                color: AppTheme.errorRed.withValues(alpha: 0.7),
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
        ],
      ),
    );
  }

  void _handleDecline(BuildContext context) {
    final reqProvider = context.read<RequestProvider>();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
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
                'Decline Request',
                style: GoogleFonts.cormorantGaramond(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.white,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${request.requesterName} will be notified and can send their request to another hoster.',
                style: GoogleFonts.jost(
                  fontSize: 13,
                  fontWeight: FontWeight.w300,
                  color: AppTheme.whiteDim,
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx),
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
                            'CANCEL',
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
                      onTap: () {
                        Navigator.pop(ctx);
                        reqProvider.declineRequest(request.id);
                      },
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
                            'DECLINE',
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
      ),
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
        subtitle: 'Your completed and declined hostings will appear here.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
      itemCount: requests.length,
      itemBuilder: (_, i) => _HistoryCard(request: requests[i]),
    );
  }
}

// ── History card ──────────────────────────────────────────────────────────────
class _HistoryCard extends StatelessWidget {
  final RequestModel request;
  const _HistoryCard({required this.request});

  _HistoryStyle get _style {
    switch (request.status) {
      case AppConstants.requestDelivered:
        return const _HistoryStyle(
          label: 'DELIVERED',
          color: AppTheme.successGreen,
        );
      case AppConstants.requestDispatched:
        return const _HistoryStyle(
          label: 'ON THE WAY',
          color: AppTheme.gold,
        );
      case AppConstants.requestPaid:
        return const _HistoryStyle(
          label: 'PAID',
          color: AppTheme.blueAccent,
        );
      case AppConstants.requestDeclined:
        return const _HistoryStyle(
          label: 'DECLINED',
          color: AppTheme.errorRed,
        );
      case AppConstants.requestCancelled:
        return const _HistoryStyle(
          label: 'CANCELLED',
          color: AppTheme.errorRed,
        );
      case AppConstants.requestExpired:
        return const _HistoryStyle(
          label: 'EXPIRED',
          color: AppTheme.midText,
        );
      default:
        return _HistoryStyle(
          label: request.status.toUpperCase(),
          color: AppTheme.midText,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = AppHelpers.formatDateShort(
      request.updatedAt ?? request.createdAt,
    );
    final s = _style;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0x08FFFFFF),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(
          color: s.color.withValues(alpha: 0.12),
          width: 1,
        ),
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
                color: s.color.withValues(alpha: 0.7),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: s.color.withValues(alpha: 0.4),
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
                    request.requesterName.isNotEmpty
                        ? request.requesterName
                        : 'Guest',
                    style: GoogleFonts.cormorantGaramond(
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.white.withValues(alpha: 0.75),
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    request.foodType.isNotEmpty ? request.foodType : 'Meal',
                    style: GoogleFonts.jost(
                      fontSize: 11,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.3,
                      color: AppTheme.midText,
                    ),
                  ),
                ],
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  s.label,
                  style: GoogleFonts.jost(
                    fontSize: 8,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 2.0,
                    color: s.color.withValues(alpha: 0.75),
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

class _HistoryStyle {
  final String label;
  final Color color;
  const _HistoryStyle({required this.label, required this.color});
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
        curve: const Interval(0.4, 1.0, curve: Curves.easeIn),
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

// ── Host Someone FAB ──────────────────────────────────────────────────────────
class _HostSomeoneFab extends StatelessWidget {
  final VoidCallback onPressed;
  const _HostSomeoneFab({required this.onPressed});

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
              'Host Someone',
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
class _HosterBackground extends StatelessWidget {
  final Size size;
  const _HosterBackground({required this.size});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: size, painter: _HosterBgPainter());
}

class _HosterBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF1C0A00),
          Color(0xFF160800),
          Color(0xFF100600),
          Color(0xFF0D0500),
        ],
        stops: [0.0, 0.3, 0.65, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    final bloom = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.5),
        radius: 0.8,
        colors: [
          const Color(0xFFB06010).withValues(alpha: 0.14),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bloom);

    final gloss = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.7, -0.7),
        radius: 0.6,
        colors: [
          const Color(0xFF3D1A00).withValues(alpha: 0.3),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), gloss);

    final bottomV = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          Colors.black.withValues(alpha: 0.45),
          Colors.transparent,
        ],
      ).createShader(
          Rect.fromLTWH(0, size.height * 0.55, size.width, size.height * 0.45));
    canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.55, size.width, size.height * 0.45),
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
