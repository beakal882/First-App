import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/helpers.dart';
import '../../models/models.dart';
import '../../services/firestore_service.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  TRACKING SCREEN  — Sprint 5
//
//  Changes from original:
//    - Removed _simulateProgress() Timer — was faking status with a countdown
//    - Added real Firestore stream on request.id via FirestoreService.requestStream()
//    - Status → step mapping driven by actual Firestore status field
//    - Added dispatched step between paid and delivered
//    - Steps: pending/matched → paid → dispatched → delivered
// ═══════════════════════════════════════════════════════════════════════════════
class TrackingScreen extends StatefulWidget {
  final RequestModel request;
  const TrackingScreen({super.key, required this.request});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;

  // Sprint 5 — real Firestore stream replaces Timer simulation
  final FirestoreService _db = FirestoreService();
  StreamSubscription<RequestModel?>? _requestSub;
  RequestModel? _liveRequest;

  bool _notificationsEnabled = false;
  bool _notifPromptShown = false;

  // ── Step definitions ──────────────────────────────────────────────────────
  // Four steps matching the real status flow:
  // pending/matched → paid → dispatched → delivered
  static const _steps = [
    _OrderStep(
      title: 'Order Received',
      subtitle: 'Your order has been confirmed and sent to the kitchen.',
    ),
    _OrderStep(
      title: 'Being Prepared',
      subtitle: 'The restaurant is preparing the meal.',
    ),
    _OrderStep(
      title: 'On the Way',
      subtitle: 'The courier has picked up the meal and is heading to Gorash.',
    ),
    _OrderStep(
      title: 'Delivered',
      subtitle: 'The meal has arrived. Enjoy.',
    ),
  ];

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

    // Sprint 5 — subscribe to real Firestore stream
    _requestSub = _db.requestStream(widget.request.id).listen((updated) {
      if (!mounted) return;
      setState(() => _liveRequest = updated ?? widget.request);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showNotificationPrompt();
    });
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _grainCtrl.dispose();
    _requestSub?.cancel();
    super.dispose();
  }

  // ── Status → step index mapping ───────────────────────────────────────────
  int _stepFromStatus(String status) {
    switch (status) {
      case AppConstants.requestPending:
      case AppConstants.requestMatched:
        return 0; // Order Received
      case AppConstants.requestPaid:
        return 1; // Being Prepared
      case AppConstants.requestDispatched:
        return 2; // On the Way
      case AppConstants.requestDelivered:
        return 3; // Delivered
      default:
        return 0;
    }
  }

  void _showNotificationPrompt() {
    if (_notifPromptShown) return;
    _notifPromptShown = true;

    showDialog(
      context: context,
      barrierDismissible: false,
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
                'Stay Updated',
                style: GoogleFonts.cormorantGaramond(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.white,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Would you like a notification when the meal is delivered?',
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
                            'NOT NOW',
                            style: GoogleFonts.jost(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 2.0,
                              color: AppTheme.midText,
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
                        setState(() => _notificationsEnabled = true);
                        AppHelpers.showSuccess(
                          context,
                          'You will be notified when the meal arrives.',
                        );
                      },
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
                            'NOTIFY ME',
                            style: GoogleFonts.jost(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 2.0,
                              color: AppTheme.navy,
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    // Use live Firestore data if available, fall back to initial request
    final request = _liveRequest ?? widget.request;
    final currentStep = _stepFromStatus(request.status);
    final isDelivered = request.isDelivered;

    return Scaffold(
      backgroundColor: AppTheme.navy,
      body: Stack(
        children: [
          _TrackingBackground(size: size),
          AnimatedBuilder(
            animation: _grainCtrl,
            builder: (_, __) => _GrainOverlay(
              opacity: 0.018 + (_grainCtrl.value * 0.010),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // App bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 16, 0),
                  child: FadeTransition(
                    opacity: CurvedAnimation(
                        parent: _entryCtrl, curve: Curves.easeIn),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded,
                              color: AppTheme.gold, size: 20),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TRACKING ORDER',
                                style: GoogleFonts.jost(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w300,
                                  letterSpacing: 3.5,
                                  color: AppTheme.midText,
                                ),
                              ),
                              Text(
                                request.foodType.isNotEmpty
                                    ? request.foodType
                                    : 'Your Meal',
                                style: GoogleFonts.cormorantGaramond(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Notification toggle
                        GestureDetector(
                          onTap: () {
                            setState(() =>
                                _notificationsEnabled = !_notificationsEnabled);
                            AppHelpers.showInfo(
                              context,
                              _notificationsEnabled
                                  ? 'Notifications enabled'
                                  : 'Notifications disabled',
                            );
                          },
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: _notificationsEnabled
                                  ? AppTheme.gold.withValues(alpha: 0.12)
                                  : AppTheme.glassSurface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _notificationsEnabled
                                    ? AppTheme.gold.withValues(alpha: 0.4)
                                    : AppTheme.glassBorder,
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              _notificationsEnabled
                                  ? Icons.notifications_active_outlined
                                  : Icons.notifications_off_outlined,
                              size: 18,
                              color: _notificationsEnabled
                                  ? AppTheme.gold
                                  : AppTheme.midText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                    child: Column(
                      children: [
                        FadeTransition(
                          opacity: CurvedAnimation(
                            parent: _entryCtrl,
                            curve:
                                const Interval(0.1, 0.8, curve: Curves.easeIn),
                          ),
                          child: _OrderBanner(request: request),
                        ),
                        const SizedBox(height: 24),
                        Text('ORDER STATUS', style: AppTheme.labelStyle),
                        const SizedBox(height: 16),
                        ...List.generate(
                          _steps.length,
                          (i) => FadeTransition(
                            opacity: CurvedAnimation(
                              parent: _entryCtrl,
                              curve: Interval(
                                0.2 + (i * 0.08).clamp(0.0, 0.6),
                                1.0,
                                curve: Curves.easeIn,
                              ),
                            ),
                            child: _StepTile(
                              step: _steps[i],
                              index: i,
                              currentStep: currentStep,
                              isLast: i == _steps.length - 1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        FadeTransition(
                          opacity: CurvedAnimation(
                            parent: _entryCtrl,
                            curve:
                                const Interval(0.5, 1.0, curve: Curves.easeIn),
                          ),
                          child: _ConnectedUsersCard(request: request),
                        ),
                        const SizedBox(height: 24),
                        if (isDelivered) _DeliveredBanner(request: request),
                      ],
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

// ── Order banner ──────────────────────────────────────────────────────────────
class _OrderBanner extends StatelessWidget {
  final RequestModel request;
  const _OrderBanner({required this.request});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.glassCard(),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppTheme.gold.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: AppTheme.gold.withValues(alpha: 0.25), width: 1),
            ),
            child: const Icon(Icons.restaurant_rounded,
                color: AppTheme.gold, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.foodType.isNotEmpty
                      ? request.foodType
                      : 'Meal Request',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.white,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Order #${request.id.isNotEmpty ? request.id.substring(0, 8).toUpperCase() : '--------'}',
                  style: GoogleFonts.jost(
                    fontSize: 10,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 1.5,
                    color: AppTheme.midText,
                  ),
                ),
                const SizedBox(height: 4),
                if (request.deliveryLocation.isNotEmpty)
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          color: AppTheme.blueAccent, size: 12),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          request.deliveryLocation,
                          style: GoogleFonts.jost(
                            fontSize: 11,
                            fontWeight: FontWeight.w300,
                            letterSpacing: 0.2,
                            color: AppTheme.midText,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (request.agreedPrice != null) ...[
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ShaderMask(
                  shaderCallback: (bounds) =>
                      AppTheme.goldGradient.createShader(bounds),
                  child: Text(
                    '€${request.agreedPrice!.toStringAsFixed(2)}',
                    style: GoogleFonts.cormorantGaramond(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                Text(
                  'PAID',
                  style: GoogleFonts.jost(
                    fontSize: 8,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 2.0,
                    color: AppTheme.successGreen.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ── Step tile ─────────────────────────────────────────────────────────────────
class _StepTile extends StatelessWidget {
  final _OrderStep step;
  final int index;
  final int currentStep;
  final bool isLast;

  const _StepTile({
    required this.step,
    required this.index,
    required this.currentStep,
    required this.isLast,
  });

  bool get _isDone => index < currentStep;
  bool get _isActive => index == currentStep;
  bool get _isPending => index > currentStep;

  @override
  Widget build(BuildContext context) {
    final glowColor = _isDone
        ? AppTheme.successGreen
        : _isActive
            ? AppTheme.gold
            : AppTheme.midText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            AnimatedContainer(
              duration: AppConstants.animationNormal,
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _isDone
                    ? AppTheme.successGreen.withValues(alpha: 0.15)
                    : _isActive
                        ? AppTheme.gold.withValues(alpha: 0.12)
                        : AppTheme.glassSurface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: glowColor.withValues(alpha: _isPending ? 0.2 : 0.6),
                  width: 1,
                ),
                boxShadow: _isActive
                    ? [
                        BoxShadow(
                          color: AppTheme.gold.withValues(alpha: 0.25),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ]
                    : [],
              ),
              child: Center(
                child: _isDone
                    ? const Icon(Icons.check_rounded,
                        color: AppTheme.successGreen, size: 18)
                    : _isActive
                        ? Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              gradient: AppTheme.goldGradient,
                              shape: BoxShape.circle,
                            ),
                          )
                        : Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: AppTheme.midText.withValues(alpha: 0.3),
                              shape: BoxShape.circle,
                            ),
                          ),
              ),
            ),
            if (!isLast)
              AnimatedContainer(
                duration: AppConstants.animationNormal,
                width: 1,
                height: 44,
                color: _isDone
                    ? AppTheme.successGreen.withValues(alpha: 0.4)
                    : AppTheme.glassBorder.withValues(alpha: 0.3),
              ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 8, bottom: isLast ? 0 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: _isPending
                        ? AppTheme.midText.withValues(alpha: 0.4)
                        : AppTheme.white,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  step.subtitle,
                  style: GoogleFonts.jost(
                    fontSize: 11,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 0.2,
                    color: _isPending
                        ? AppTheme.midText.withValues(alpha: 0.3)
                        : AppTheme.midText,
                    height: 1.5,
                  ),
                ),
                if (_isActive) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppTheme.gold.withValues(alpha: 0.2),
                          width: 1),
                    ),
                    child: Text(
                      'In progress',
                      style: GoogleFonts.jost(
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 1.5,
                        color: AppTheme.gold.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Connected users card ──────────────────────────────────────────────────────
class _ConnectedUsersCard extends StatelessWidget {
  final RequestModel request;
  const _ConnectedUsersCard({required this.request});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.glassCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('CONNECTED', style: AppTheme.labelStyle),
          const SizedBox(height: 14),
          _UserRow(
            name: request.requesterName.isNotEmpty
                ? request.requesterName
                : 'Gorash',
            role: 'GORASH',
            color: AppTheme.blueAccent,
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 12),
          _UserRow(
            name: request.hosterId != null
                ? 'Your Agurash'
                : 'Waiting for Agurash',
            role: 'AGURASH',
            color: AppTheme.gold,
            icon: Icons.favorite_border_rounded,
          ),
          Container(
            height: 0.5,
            color: AppTheme.glassBorder,
            margin: const EdgeInsets.symmetric(vertical: 14),
          ),
          Row(
            children: [
              const Icon(Icons.info_outline_rounded,
                  color: AppTheme.midText, size: 14),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Status updates in real time as the order moves.',
                  style: GoogleFonts.jost(
                    fontSize: 11,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 0.2,
                    color: AppTheme.midText,
                    height: 1.5,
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

class _UserRow extends StatelessWidget {
  final String name;
  final String role;
  final Color color;
  final IconData icon;

  const _UserRow({
    required this.name,
    required this.role,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.25), width: 1),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: GoogleFonts.cormorantGaramond(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.white,
                  letterSpacing: 0.3,
                ),
              ),
              Text(
                role,
                style: GoogleFonts.jost(
                  fontSize: 9,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 2.5,
                  color: color.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
          ),
          child: Text(
            role,
            style: GoogleFonts.jost(
              fontSize: 9,
              fontWeight: FontWeight.w400,
              letterSpacing: 2.0,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Delivered banner ──────────────────────────────────────────────────────────
class _DeliveredBanner extends StatelessWidget {
  final RequestModel request;
  const _DeliveredBanner({required this.request});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppTheme.glassCard(
        borderColor: AppTheme.successGreen.withValues(alpha: 0.4),
        surfaceColor: AppTheme.successGreen.withValues(alpha: 0.06),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.successGreen.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppTheme.successGreen.withValues(alpha: 0.4),
                  width: 1),
            ),
            child: const Icon(Icons.check_rounded,
                color: AppTheme.successGreen, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            'Meal Delivered',
            style: GoogleFonts.cormorantGaramond(
              fontSize: 26,
              fontWeight: FontWeight.w600,
              color: AppTheme.white,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your ${request.foodType.isNotEmpty ? request.foodType : 'meal'} has arrived. Enjoy.',
            style: GoogleFonts.jost(
              fontSize: 13,
              fontWeight: FontWeight.w300,
              color: AppTheme.midText,
              letterSpacing: 0.3,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => Navigator.popUntil(context, (r) => r.isFirst),
            child: Container(
              height: AppTheme.buttonHeight,
              decoration: BoxDecoration(
                gradient: AppTheme.goldGradient,
                borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.gold.withValues(alpha: 0.28),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  'DONE',
                  style: GoogleFonts.jost(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 2.5,
                    color: AppTheme.navy,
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

// ── Data class ────────────────────────────────────────────────────────────────
class _OrderStep {
  final String title;
  final String subtitle;
  const _OrderStep({required this.title, required this.subtitle});
}

// ── Background ────────────────────────────────────────────────────────────────
class _TrackingBackground extends StatelessWidget {
  final Size size;
  const _TrackingBackground({required this.size});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: size, painter: _TrackingBgPainter());
}

class _TrackingBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF060F1C), Color(0xFF0A1828), Color(0xFF040C16)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    final bloom = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.5),
        radius: 0.75,
        colors: [
          const Color(0xFF0A2040).withValues(alpha: 0.35),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bloom);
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
    final paint = Paint()..color = Colors.white;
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
