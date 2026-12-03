import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/helpers.dart';
import '../../providers/auth_provider.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  LOYALTY TIER MODEL
// ═══════════════════════════════════════════════════════════════════════════════
class LoyaltyTier {
  final String name;
  final String label; // display label replacing emoji
  final int minPoints;
  final Color color;
  final String perk;

  const LoyaltyTier({
    required this.name,
    required this.label,
    required this.minPoints,
    required this.color,
    required this.perk,
  });

  static const List<LoyaltyTier> tiers = [
    LoyaltyTier(
      name: 'Seed',
      label: 'I',
      minPoints: 0,
      color: Color(0xFF5A8A6A),
      perk: 'Welcome to Mewahdi',
    ),
    LoyaltyTier(
      name: 'Sprout',
      label: 'II',
      minPoints: 50,
      color: Color(0xFF4AADE8),
      perk: '5% discount on platform fee',
    ),
    LoyaltyTier(
      name: 'Harvest',
      label: 'III',
      minPoints: 150,
      color: Color(0xFFE8A030),
      perk: '10% discount + priority matching',
    ),
    LoyaltyTier(
      name: 'Feast',
      label: 'IV',
      minPoints: 350,
      color: Color(0xFFC97820),
      perk: '15% discount + featured host badge',
    ),
    LoyaltyTier(
      name: 'Legend',
      label: 'V',
      minPoints: 700,
      color: Color(0xFFB69CF1),
      perk: 'Free delivery + VIP support + 20% off',
    ),
  ];

  static LoyaltyTier forPoints(int points) {
    LoyaltyTier current = tiers.first;
    for (final tier in tiers) {
      if (points >= tier.minPoints) current = tier;
    }
    return current;
  }

  static LoyaltyTier? nextTier(int points) {
    for (final tier in tiers) {
      if (points < tier.minPoints) return tier;
    }
    return null;
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  LOYALTY TRANSACTION MODEL
// ═══════════════════════════════════════════════════════════════════════════════
class LoyaltyTransaction {
  final String id;
  final String userId;
  final int points;
  final String reason;
  final String? requestId;
  final DateTime createdAt;

  const LoyaltyTransaction({
    required this.id,
    required this.userId,
    required this.points,
    required this.reason,
    this.requestId,
    required this.createdAt,
  });

  factory LoyaltyTransaction.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return LoyaltyTransaction(
      id: doc.id,
      userId: d['user_id'] ?? '',
      points: d['points'] ?? 0,
      reason: d['reason'] ?? '',
      requestId: d['request_id'],
      createdAt: (d['created_at'] as Timestamp).toDate(),
    );
  }

  String get label {
    switch (reason) {
      case 'host_completed':
        return 'Hosting Completed';
      case 'bonus':
        return 'Bonus Points';
      case 'redeemed':
        return 'Points Redeemed';
      case 'signup_bonus':
        return 'Welcome Bonus';
      default:
        return 'Points Earned';
    }
  }

  bool get isPositive => points > 0;
}

// ═══════════════════════════════════════════════════════════════════════════════
//  LOYALTY SERVICE
// ═══════════════════════════════════════════════════════════════════════════════
class LoyaltyService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const int pointsPerHost = 25;
  static const int signupBonusPoints = 10;

  Future<void> awardPoints({
    required String userId,
    required int points,
    required String reason,
    String? requestId,
  }) async {
    final batch = _db.batch();

    final txRef = _db.collection('loyalty_transactions').doc();
    batch.set(txRef, {
      'user_id': userId,
      'points': points,
      'reason': reason,
      'request_id': requestId,
      'created_at': FieldValue.serverTimestamp(),
    });

    final userRef = _db.collection(AppConstants.usersCollection).doc(userId);
    batch.update(userRef, {
      'loyalty_points': FieldValue.increment(points),
    });

    await batch.commit();
  }

  Future<void> awardSignupBonus(String userId) async {
    await awardPoints(
      userId: userId,
      points: signupBonusPoints,
      reason: 'signup_bonus',
    );
  }

  Future<void> awardHostPoints(String hosterId, String requestId) async {
    await awardPoints(
      userId: hosterId,
      points: pointsPerHost,
      reason: 'host_completed',
      requestId: requestId,
    );
  }

  Stream<List<LoyaltyTransaction>> transactionsStream(String userId) {
    return _db
        .collection('loyalty_transactions')
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .limit(50)
        .snapshots()
        .map((s) =>
            s.docs.map((d) => LoyaltyTransaction.fromFirestore(d)).toList());
  }

  Future<int> getPoints(String userId) async {
    final doc =
        await _db.collection(AppConstants.usersCollection).doc(userId).get();
    return (doc.data()?['loyalty_points'] as int?) ?? 0;
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  LOYALTY PROVIDER
// ═══════════════════════════════════════════════════════════════════════════════
class LoyaltyProvider extends ChangeNotifier {
  final LoyaltyService _service = LoyaltyService();

  int _points = 0;
  List<LoyaltyTransaction> _history = [];
  bool _isLoading = false;

  int get points => _points;
  List<LoyaltyTransaction> get history => _history;
  bool get isLoading => _isLoading;
  LoyaltyTier get tier => LoyaltyTier.forPoints(_points);
  LoyaltyTier? get nextTier => LoyaltyTier.nextTier(_points);

  int get pointsToNextTier {
    final next = nextTier;
    if (next == null) return 0;
    return next.minPoints - _points;
  }

  double get tierProgress {
    final next = nextTier;
    if (next == null) return 1.0;
    final prev = tier.minPoints;
    return (_points - prev) / (next.minPoints - prev);
  }

  void init(String userId) {
    _loadPoints(userId);
    _service.transactionsStream(userId).listen((txs) {
      _history = txs;
      notifyListeners();
    });
  }

  Future<void> _loadPoints(String userId) async {
    _isLoading = true;
    notifyListeners();
    _points = await _service.getPoints(userId);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> awardHostPoints(String hosterId, String requestId) async {
    await _service.awardHostPoints(hosterId, requestId);
    _points += LoyaltyService.pointsPerHost;
    notifyListeners();
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  LOYALTY SCREEN
// ═══════════════════════════════════════════════════════════════════════════════
class LoyaltyScreen extends StatefulWidget {
  const LoyaltyScreen({super.key});

  @override
  State<LoyaltyScreen> createState() => _LoyaltyScreenState();
}

class _LoyaltyScreenState extends State<LoyaltyScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;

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

    final uid = context.read<AuthProvider>().user?.uid;
    if (uid != null) {
      context.read<LoyaltyProvider>().init(uid);
    }
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _grainCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final loyalty = context.watch<LoyaltyProvider>();
    final tier = loyalty.tier;
    final next = loyalty.nextTier;

    return Scaffold(
      backgroundColor: AppTheme.navy,
      body: Stack(
        children: [
          // ── Background ─────────────────────────────────────────────────────
          _LoyaltyBackground(size: size, tierColor: tier.color),

          // ── Grain ──────────────────────────────────────────────────────────
          AnimatedBuilder(
            animation: _grainCtrl,
            builder: (_, __) => _GrainOverlay(
              opacity: 0.018 + (_grainCtrl.value * 0.010),
            ),
          ),

          // ── Content ────────────────────────────────────────────────────────
          SafeArea(
            child: loyalty.isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.gold,
                      strokeWidth: 1.5,
                    ),
                  )
                : CustomScrollView(
                    slivers: [
                      // App bar
                      SliverToBoxAdapter(
                        child: _LoyaltyAppBar(entryCtrl: _entryCtrl),
                      ),

                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ── Hero card ───────────────────────────────
                              FadeTransition(
                                opacity: CurvedAnimation(
                                  parent: _entryCtrl,
                                  curve: const Interval(0.0, 0.6,
                                      curve: Curves.easeOut),
                                ),
                                child: _HeroCard(
                                  loyalty: loyalty,
                                  tier: tier,
                                  next: next,
                                ),
                              ),

                              const SizedBox(height: 32),

                              // ── Section: Tiers ──────────────────────────
                              _SectionLabel(
                                  label: 'HONOUR TIERS',
                                  ctrl: _entryCtrl,
                                  interval: 0.15),

                              const SizedBox(height: 14),
                            ],
                          ),
                        ),
                      ),

                      // Tier list
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, i) {
                            final t = LoyaltyTier.tiers[i];
                            final isUnlocked = loyalty.points >= t.minPoints;
                            final isCurrent = t.name == tier.name;
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
                              child: _TierRow(
                                tier: t,
                                isUnlocked: isUnlocked,
                                isCurrent: isCurrent,
                              )
                                  .animate(
                                    delay: Duration(milliseconds: 60 * i + 200),
                                  )
                                  .fadeIn(duration: 350.ms)
                                  .slideX(begin: 0.08, end: 0),
                            );
                          },
                          childCount: LoyaltyTier.tiers.length,
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ── Section: Earn ───────────────────────────
                              _SectionLabel(
                                  label: 'HOW TO EARN',
                                  ctrl: _entryCtrl,
                                  interval: 0.35),

                              const SizedBox(height: 14),

                              _EarnCard()
                                  .animate(delay: 400.ms)
                                  .fadeIn(duration: 300.ms),

                              const SizedBox(height: 32),

                              // ── Section: History ────────────────────────
                              _SectionLabel(
                                  label: 'POINTS HISTORY',
                                  ctrl: _entryCtrl,
                                  interval: 0.45),

                              const SizedBox(height: 14),
                            ],
                          ),
                        ),
                      ),

                      // History list
                      loyalty.history.isEmpty
                          ? SliverToBoxAdapter(
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(24, 0, 24, 32),
                                child: _EmptyHistory(),
                              ),
                            )
                          : SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (_, i) {
                                  final tx = loyalty.history[i];
                                  return Padding(
                                    padding:
                                        const EdgeInsets.fromLTRB(24, 0, 24, 8),
                                    child: _HistoryTile(tx: tx)
                                        .animate(
                                          delay: Duration(
                                              milliseconds: 30 * i + 500),
                                        )
                                        .fadeIn(duration: 250.ms),
                                  );
                                },
                                childCount: loyalty.history.length,
                              ),
                            ),

                      const SliverToBoxAdapter(child: SizedBox(height: 32)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ── App bar ───────────────────────────────────────────────────────────────────
class _LoyaltyAppBar extends StatelessWidget {
  final AnimationController entryCtrl;
  const _LoyaltyAppBar({required this.entryCtrl});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 24, 20),
      child: FadeTransition(
        opacity: CurvedAnimation(
          parent: entryCtrl,
          curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppTheme.gold,
                size: 20,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(width: 4),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MEWAHDI',
                  style: GoogleFonts.jost(
                    fontSize: 9,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 3.5,
                    color: AppTheme.midText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Loyalty',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.white,
                    letterSpacing: 0.5,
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

// ── Section label ─────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  final AnimationController ctrl;
  final double interval;

  const _SectionLabel({
    required this.label,
    required this.ctrl,
    required this.interval,
  });

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: ctrl,
        curve: Interval(interval, interval + 0.4, curve: Curves.easeIn),
      ),
      child: Row(
        children: [
          Container(
            width: 2,
            height: 14,
            decoration: BoxDecoration(
              gradient: AppTheme.goldGradient,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: GoogleFonts.jost(
              fontSize: 9,
              fontWeight: FontWeight.w400,
              letterSpacing: 3.5,
              color: AppTheme.champagne,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Hero card ─────────────────────────────────────────────────────────────────
class _HeroCard extends StatelessWidget {
  final LoyaltyProvider loyalty;
  final LoyaltyTier tier;
  final LoyaltyTier? next;

  const _HeroCard({
    required this.loyalty,
    required this.tier,
    required this.next,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x0DFFFFFF),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: tier.color.withValues(alpha: 0.45),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: tier.color.withValues(alpha: 0.14),
            blurRadius: 36,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Tier color top glow
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 80,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    tier.color.withValues(alpha: 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tier name + points
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tier badge
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: tier.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: tier.color.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          tier.label,
                          style: GoogleFonts.cormorantGaramond(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: tier.color,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 16),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tier.name.toUpperCase(),
                            style: GoogleFonts.jost(
                              fontSize: 9,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 3.0,
                              color: tier.color.withValues(alpha: 0.8),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tier.perk,
                            style: GoogleFonts.jost(
                              fontSize: 12,
                              fontWeight: FontWeight.w300,
                              color: AppTheme.whiteDim,
                              letterSpacing: 0.2,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Points count
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        ShaderMask(
                          shaderCallback: (bounds) =>
                              AppTheme.goldGradient.createShader(bounds),
                          child: Text(
                            '${loyalty.points}',
                            style: GoogleFonts.cormorantGaramond(
                              fontSize: 38,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              height: 1.0,
                            ),
                          ),
                        ),
                        Text(
                          'pts',
                          style: GoogleFonts.jost(
                            fontSize: 10,
                            fontWeight: FontWeight.w300,
                            letterSpacing: 1.5,
                            color: AppTheme.midText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Progress bar (only when next tier exists)
                if (next != null) ...[
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${loyalty.pointsToNextTier} pts to ${next!.name}',
                        style: GoogleFonts.jost(
                          fontSize: 10,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 0.5,
                          color: AppTheme.midText,
                        ),
                      ),
                      Text(
                        '${(loyalty.tierProgress * 100).toStringAsFixed(0)}%',
                        style: GoogleFonts.jost(
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.5,
                          color: AppTheme.champagne,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.whiteFaint,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: loyalty.tierProgress.clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [tier.color, AppTheme.gold],
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 20),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppTheme.gold.withValues(alpha: 0.25),
                        width: 0.5,
                      ),
                    ),
                    child: Text(
                      'You have reached the highest honour',
                      style: GoogleFonts.jost(
                        fontSize: 11,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 0.3,
                        color: AppTheme.gold.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Tier row ──────────────────────────────────────────────────────────────────
class _TierRow extends StatelessWidget {
  final LoyaltyTier tier;
  final bool isUnlocked;
  final bool isCurrent;

  const _TierRow({
    required this.tier,
    required this.isUnlocked,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      decoration: BoxDecoration(
        color: isCurrent
            ? tier.color.withValues(alpha: 0.08)
            : const Color(0x0AFFFFFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCurrent
              ? tier.color.withValues(alpha: 0.5)
              : AppTheme.glassBorder.withValues(alpha: 0.4),
          width: isCurrent ? 1 : 0.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            // Tier numeral badge
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isUnlocked
                    ? tier.color.withValues(alpha: 0.15)
                    : const Color(0x0AFFFFFF),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isUnlocked
                      ? tier.color.withValues(alpha: 0.35)
                      : AppTheme.midText.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              child: Center(
                child: Text(
                  tier.label,
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isUnlocked ? tier.color : AppTheme.midText,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tier.name,
                    style: GoogleFonts.cormorantGaramond(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isUnlocked ? AppTheme.white : AppTheme.midText,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tier.perk,
                    style: GoogleFonts.jost(
                      fontSize: 11,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.2,
                      color: AppTheme.midText,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 10),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${tier.minPoints}',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: isUnlocked ? tier.color : AppTheme.midText,
                  ),
                ),
                Text(
                  'pts',
                  style: GoogleFonts.jost(
                    fontSize: 8,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 1.0,
                    color: AppTheme.midText,
                  ),
                ),
                if (isCurrent) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      gradient: AppTheme.goldGradient,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'CURRENT',
                      style: GoogleFonts.jost(
                        fontSize: 7,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.5,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Earn card ─────────────────────────────────────────────────────────────────
class _EarnCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.glassCard(),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const _EarnRow(
            icon: Icons.restaurant_rounded,
            action: 'Complete a hosting',
            points: '+${LoyaltyService.pointsPerHost} pts',
            iconColor: AppTheme.gold,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
              height: 0.5,
              color: AppTheme.glassBorder,
            ),
          ),
          const _EarnRow(
            icon: Icons.person_add_rounded,
            action: 'Sign up bonus',
            points: '+${LoyaltyService.signupBonusPoints} pts',
            iconColor: AppTheme.blueAccent,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
              height: 0.5,
              color: AppTheme.glassBorder,
            ),
          ),
          const _EarnRow(
            icon: Icons.star_rounded,
            action: 'Bonus events',
            points: 'Variable',
            iconColor: AppTheme.champagne,
          ),
        ],
      ),
    );
  }
}

class _EarnRow extends StatelessWidget {
  final IconData icon;
  final String action;
  final String points;
  final Color iconColor;

  const _EarnRow({
    required this.icon,
    required this.action,
    required this.points,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: iconColor.withValues(alpha: 0.25),
              width: 0.5,
            ),
          ),
          child: Icon(icon, color: iconColor, size: 16),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            action,
            style: GoogleFonts.jost(
              fontSize: 13,
              fontWeight: FontWeight.w300,
              letterSpacing: 0.2,
              color: AppTheme.whiteDim,
            ),
          ),
        ),
        Text(
          points,
          style: GoogleFonts.cormorantGaramond(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.gold,
          ),
        ),
      ],
    );
  }
}

// ── History tile ──────────────────────────────────────────────────────────────
class _HistoryTile extends StatelessWidget {
  final LoyaltyTransaction tx;
  const _HistoryTile({required this.tx});

  @override
  Widget build(BuildContext context) {
    final isPos = tx.isPositive;
    final accentColor = isPos ? AppTheme.successGreen : AppTheme.errorRed;

    return Container(
      decoration: AppTheme.glassCard(radius: 16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.25),
                  width: 0.5,
                ),
              ),
              child: Icon(
                isPos
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                color: accentColor,
                size: 14,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.label,
                    style: GoogleFonts.jost(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.white,
                      letterSpacing: 0.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppHelpers.timeAgo(tx.createdAt),
                    style: GoogleFonts.jost(
                      fontSize: 10,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.3,
                      color: AppTheme.midText,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              isPos ? '+${tx.points}' : '${tx.points}',
              style: GoogleFonts.cormorantGaramond(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: accentColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty history ─────────────────────────────────────────────────────────────
class _EmptyHistory extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.glassCard(),
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.gold.withValues(alpha: 0.08),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.gold.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.history_rounded,
                color: AppTheme.gold,
                size: 22,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'No points yet',
              style: GoogleFonts.cormorantGaramond(
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: AppTheme.white,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Complete your first hosting to begin earning.',
              style: GoogleFonts.jost(
                fontSize: 12,
                fontWeight: FontWeight.w300,
                letterSpacing: 0.2,
                color: AppTheme.midText,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Background ────────────────────────────────────────────────────────────────
class _LoyaltyBackground extends StatelessWidget {
  final Size size;
  final Color tierColor;

  const _LoyaltyBackground({required this.size, required this.tierColor});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: size,
      painter: _LoyaltyBgPainter(tierColor: tierColor),
    );
  }
}

class _LoyaltyBgPainter extends CustomPainter {
  final Color tierColor;
  const _LoyaltyBgPainter({required this.tierColor});

  @override
  void paint(Canvas canvas, Size size) {
    // Deep dark base
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF060A14),
          Color(0xFF080D18),
          Color(0xFF040C16),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    // Tier colour radial tint at top
    final tint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.3, -0.7),
        radius: 0.7,
        colors: [
          tierColor.withValues(alpha: 0.09),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), tint);

    // Warm gold radial tint at bottom-left
    final goldTint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.6, 0.8),
        radius: 0.55,
        colors: [
          const Color(0xFFE8A030).withValues(alpha: 0.06),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), goldTint);

    // Bottom vignette
    final vignette = Paint()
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
        vignette);
  }

  @override
  bool shouldRepaint(covariant _LoyaltyBgPainter old) =>
      old.tierColor != tierColor;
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
        size: MediaQuery.of(context).size,
        painter: _GrainPainter(),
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
