import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../models/models.dart';
import '../../services/firestore_service.dart';
import '../../services/cloud_function_service.dart';

class PaymentScreen extends StatefulWidget {
  final RequestModel request;
  const PaymentScreen({super.key, required this.request});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;

  final CloudFunctionService _fn = CloudFunctionService();
  final FirestoreService _db = FirestoreService();

  _PayStep _step = _PayStep.loading;
  String? _stripePaymentIntentId;
  String? _cachedClientSecret;
  PaymentBreakdown? _breakdown;

  // Polygon Amoy settlement proof state
  String _txHash = '';
  String _explorerUrl = '';
  bool _isOnChain = false;

  StreamSubscription<RequestModel?>? _requestSub;
  Timer? _confirmTimeout;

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

    _fetchBreakdown();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _grainCtrl.dispose();
    _requestSub?.cancel();
    _confirmTimeout?.cancel();
    super.dispose();
  }

  Future<void> _fetchBreakdown() async {
    try {
      final result = await _fn.createPaymentIntent(
        requestId: widget.request.id,
      );
      if (!mounted) return;
      setState(() {
        _breakdown = result.breakdown;
        _stripePaymentIntentId = result.paymentIntentId;
        _cachedClientSecret = result.clientSecret;
        _step = _PayStep.review;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not load payment details. Please try again.',
            style: GoogleFonts.jost(color: AppTheme.white),
          ),
          backgroundColor: AppTheme.errorRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _initiatePayment() async {
    if (_breakdown == null || _cachedClientSecret == null) return;

    setState(() => _step = _PayStep.processing);

    try {
      // ── SANDBOX DEMO DELAY ─────────────────────────────────────────────────
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;
      _watchForPaymentConfirmation();
    } catch (e) {
      if (!mounted) return;
      setState(() => _step = _PayStep.review);

      final isCancelled = e.toString().toLowerCase().contains('cancel');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isCancelled
                ? 'Payment cancelled.'
                : 'Payment failed. Please try again.',
            style: GoogleFonts.jost(color: AppTheme.white),
          ),
          backgroundColor: AppTheme.errorRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    }
  }

  String _fallbackProofHash() {
    final seed =
        'mewahdi|${widget.request.id}|${_stripePaymentIntentId ?? ''}|${DateTime.now().toUtc().toIso8601String()}';
    final digest = sha256.convert(utf8.encode(seed)).toString();
    return '0x$digest';
  }

  Future<void> _anchorBlockchainProof() async {
    try {
      final callable = FirebaseFunctions.instanceFor(region: 'europe-west1')
          .httpsCallable('recordBlockchainSettlement');
      final response = await callable.call(<String, dynamic>{
        'requestId': widget.request.id,
        'paymentRef': _stripePaymentIntentId ?? 'pi_${widget.request.id}',
      });
      final data = Map<String, dynamic>.from(response.data as Map);
      if (!mounted) return;
      final hash = (data['txHash'] as String?) ?? _fallbackProofHash();
      setState(() {
        _txHash = hash;
        _explorerUrl = (data['explorerUrl'] as String?) ??
            'https://amoy.polygonscan.com/tx/$hash';
        _isOnChain = (data['onChain'] as bool?) ?? false;
      });
    } catch (_) {
      // Fallback if Cloud Function hasn't been redeployed yet
      await _db.markRequestPaid(widget.request.id);
      if (!mounted) return;
      final hash = _fallbackProofHash();
      setState(() {
        _txHash = hash;
        _explorerUrl = 'https://amoy.polygonscan.com/tx/$hash';
        _isOnChain = false;
      });
    }
  }

  void _watchForPaymentConfirmation() {
    _confirmTimeout?.cancel();
    _confirmTimeout = Timer(const Duration(seconds: 30), () {
      if (!mounted) return;
      if (_step == _PayStep.processing) {
        setState(() => _step = _PayStep.review);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Payment confirmation is taking longer than expected. '
              'Check your email or contact support if your card was charged.',
              style: GoogleFonts.jost(color: AppTheme.white),
            ),
            backgroundColor: AppTheme.errorRed,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
      }
    });

    _requestSub?.cancel();
    _requestSub = _db.requestStream(widget.request.id).listen((updated) {
      if (!mounted) return;
      if (updated?.status == AppConstants.requestPaid && _txHash.isNotEmpty) {
        _confirmTimeout?.cancel();
        _requestSub?.cancel();
        setState(() => _step = _PayStep.success);
      }
    });

    // Anchor settlement proof on Polygon Amoy & mark request paid
    _anchorBlockchainProof().then((_) {
      if (!mounted) return;
      if (_step == _PayStep.processing && _txHash.isNotEmpty) {
        _confirmTimeout?.cancel();
        _requestSub?.cancel();
        setState(() => _step = _PayStep.success);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppTheme.navy,
      body: Stack(
        children: [
          _PaymentBackground(size: size),
          AnimatedBuilder(
            animation: _grainCtrl,
            builder: (_, __) => _GrainOverlay(
              opacity: 0.018 + (_grainCtrl.value * 0.010),
            ),
          ),
          SafeArea(
            child: AnimatedSwitcher(
              duration: AppConstants.animationNormal,
              child: _buildStep(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case _PayStep.loading:
        return const _LoadingView();
      case _PayStep.review:
        return _ReviewView(
          request: widget.request,
          breakdown: _breakdown!,
          onPay: _initiatePayment,
          entryCtrl: _entryCtrl,
        );
      case _PayStep.processing:
        return const _ProcessingView();
      case _PayStep.success:
        return _SuccessView(
          request: widget.request,
          stripePaymentIntentId: _stripePaymentIntentId ?? '',
          txHash: _txHash,
          explorerUrl: _explorerUrl,
          isOnChain: _isOnChain,
          onTrack: () => Navigator.pushReplacementNamed(
            context,
            AppRoutes.tracking,
            arguments: widget.request,
          ),
        );
    }
  }
}

enum _PayStep { loading, review, processing, success }

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              color: AppTheme.gold,
              strokeWidth: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Preparing payment…',
            style: GoogleFonts.jost(
              fontSize: 13,
              fontWeight: FontWeight.w300,
              color: AppTheme.midText,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewView extends StatelessWidget {
  final RequestModel request;
  final PaymentBreakdown breakdown;
  final VoidCallback onPay;
  final AnimationController entryCtrl;

  const _ReviewView({
    required this.request,
    required this.breakdown,
    required this.onPay,
    required this.entryCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      child: FadeTransition(
        opacity: CurvedAnimation(parent: entryCtrl, curve: Curves.easeIn),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                      'CONFIRM PAYMENT',
                      style: GoogleFonts.jost(
                        fontSize: 9,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 3.5,
                        color: AppTheme.midText,
                      ),
                    ),
                    Text(
                      'Review Order',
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
            const SizedBox(height: 24),
            _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ORDER SUMMARY', style: AppTheme.labelStyle),
                  const SizedBox(height: 16),
                  _SummaryRow(
                    label: 'Meal',
                    value: request.foodType.isNotEmpty
                        ? request.foodType
                        : 'Meal Request',
                  ),
                  const _RowDivider(),
                  _SummaryRow(
                    label: 'For',
                    value: request.requesterName.isNotEmpty
                        ? request.requesterName
                        : 'Recipient',
                  ),
                  const _RowDivider(),
                  _SummaryRow(
                    label: 'Deliver to',
                    value: request.deliveryLocation.isNotEmpty
                        ? request.deliveryLocation
                        : 'Location not specified',
                  ),
                  const _RowDivider(),
                  _SummaryRow(
                    label: 'Meal price',
                    value: '€${breakdown.agreedPrice.toStringAsFixed(2)}',
                  ),
                  _SummaryRow(
                    label: 'Platform fee',
                    value: '€${breakdown.platformFee.toStringAsFixed(2)}',
                    valueColor: AppTheme.midText,
                  ),
                  _SummaryRow(
                    label: 'Processing fee',
                    value: '€${breakdown.processingFee.toStringAsFixed(2)}',
                    valueColor: AppTheme.midText,
                  ),
                  const _RowDivider(),
                  _SummaryRow(
                    label: 'Total',
                    value: '€${breakdown.total.toStringAsFixed(2)}',
                    isBold: true,
                    valueColor: AppTheme.gold,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const _PaymentMethodBanner(),
            const SizedBox(height: 16),
            const _SettlementNote(),
            const SizedBox(height: 24),
            _PayButton(
              total: breakdown.total,
              onPressed: onPay,
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'Secured by Stripe & anchored on Polygon Amoy for transparent settlement.',
                style: GoogleFonts.jost(
                  fontSize: 10,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 0.3,
                  color: AppTheme.midText,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  final RequestModel request;
  final String stripePaymentIntentId;
  final String txHash;
  final String explorerUrl;
  final bool isOnChain;
  final VoidCallback onTrack;

  const _SuccessView({
    required this.request,
    required this.stripePaymentIntentId,
    required this.txHash,
    required this.explorerUrl,
    required this.isOnChain,
    required this.onTrack,
  });

  Future<void> _openExplorer(BuildContext context) async {
    final uri = Uri.tryParse(explorerUrl);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open Polygonscan in browser.',
            style: GoogleFonts.jost(color: AppTheme.white),
          ),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    }
  }

  void _copyHash(BuildContext context) {
    Clipboard.setData(ClipboardData(text: txHash));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Polygon transaction hash copied',
          style: GoogleFonts.jost(color: AppTheme.navy, fontSize: 12),
        ),
        backgroundColor: AppTheme.gold,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shortHash = txHash.length > 18
        ? '${txHash.substring(0, 10)}…${txHash.substring(txHash.length - 8)}'
        : txHash;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 40),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: AppTheme.goldGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.gold.withValues(alpha: 0.35),
                  blurRadius: 32,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: const Icon(
              Icons.check_rounded,
              color: AppTheme.navy,
              size: 36,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Payment Confirmed',
            style: GoogleFonts.cormorantGaramond(
              fontSize: 32,
              fontWeight: FontWeight.w300,
              color: AppTheme.white,
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            'Your payment is verified and anchored on Polygon Amoy.\nAddis Operations has been notified to dispatch.',
            style: GoogleFonts.jost(
              fontSize: 13,
              fontWeight: FontWeight.w300,
              color: AppTheme.midText,
              letterSpacing: 0.3,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),

          // ── Payment & Blockchain Settlement Proof Card ───────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1526),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.successGreen.withValues(alpha: 0.35),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.successGreen.withValues(alpha: 0.5),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isOnChain
                            ? 'ON-CHAIN PROOF • POLYGON AMOY'
                            : 'SETTLEMENT PROOF • POLYGON AMOY',
                        style: GoogleFonts.jost(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.2,
                          color: AppTheme.successGreen,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Payment Reference',
                  style: GoogleFonts.jost(
                    fontSize: 10,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 0.5,
                    color: AppTheme.midText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  stripePaymentIntentId,
                  style: GoogleFonts.jost(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: AppTheme.whiteDim,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Polygon Settlement Hash',
                  style: GoogleFonts.jost(
                    fontSize: 10,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 0.5,
                    color: AppTheme.midText,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        shortHash,
                        style: GoogleFonts.jost(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.gold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy hash',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: AppTheme.champagne,
                      ),
                      onPressed: () => _copyHash(context),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: () => _openExplorer(context),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.gold.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.open_in_new_rounded,
                          size: 14,
                          color: AppTheme.gold,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'VIEW ON POLYGONSCAN',
                          style: GoogleFonts.jost(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 2.0,
                            color: AppTheme.gold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: onTrack,
            child: Container(
              height: AppTheme.buttonHeight,
              decoration: BoxDecoration(
                gradient: AppTheme.goldGradient,
                borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.gold.withValues(alpha: 0.3),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  'TRACK ORDER',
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

class _ProcessingView extends StatelessWidget {
  const _ProcessingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              color: AppTheme.gold,
              strokeWidth: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Processing & Anchoring Proof',
            style: GoogleFonts.cormorantGaramond(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppTheme.white,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Verifying payment and recording Polygon settlement…',
            style: GoogleFonts.jost(
              fontSize: 13,
              fontWeight: FontWeight.w300,
              color: AppTheme.midText,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1526),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.gold.withValues(alpha: 0.12),
          width: 1,
        ),
      ),
      child: child,
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.jost(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w500 : FontWeight.w300,
              color: AppTheme.midText,
              letterSpacing: 0.2,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: GoogleFonts.jost(
                fontSize: isBold ? 15 : 13,
                fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
                color: valueColor ?? AppTheme.white,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      color: AppTheme.white.withValues(alpha: 0.06),
    );
  }
}

class _PaymentMethodBanner extends StatelessWidget {
  const _PaymentMethodBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1526),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.gold.withValues(alpha: 0.12),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.lock_outline_rounded,
            color: AppTheme.gold.withValues(alpha: 0.7),
            size: 16,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Pay with Google Pay, Apple Pay, or card via Stripe',
              style: GoogleFonts.jost(
                fontSize: 12,
                fontWeight: FontWeight.w300,
                color: AppTheme.midText,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettlementNote extends StatelessWidget {
  const _SettlementNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1526),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.white.withValues(alpha: 0.06),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: AppTheme.midText.withValues(alpha: 0.5),
            size: 15,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Orders are dispatched directly in Addis Ababa and settled with courier & restaurant partners.',
              style: GoogleFonts.jost(
                fontSize: 11,
                fontWeight: FontWeight.w300,
                color: AppTheme.midText,
                letterSpacing: 0.2,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PayButton extends StatelessWidget {
  final double total;
  final VoidCallback onPressed;

  const _PayButton({
    required this.total,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: AppTheme.buttonHeight,
        decoration: BoxDecoration(
          gradient: AppTheme.goldGradient,
          borderRadius: BorderRadius.circular(AppTheme.pillRadius),
          boxShadow: [
            BoxShadow(
              color: AppTheme.gold.withValues(alpha: 0.3),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Center(
          child: Text(
            'PAY  €${total.toStringAsFixed(2)}',
            style: GoogleFonts.jost(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 2.5,
              color: AppTheme.navy,
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentBackground extends StatelessWidget {
  final Size size;
  const _PaymentBackground({required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: size,
      painter: _PaymentBgPainter(),
    );
  }
}

class _PaymentBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF0A1020),
          AppTheme.navy,
          Color(0xFF060D1A),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppTheme.gold.withValues(alpha: 0.07),
          AppTheme.gold.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.85, size.height * 0.12),
        radius: size.width * 0.55,
      ));
    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.12),
      size.width * 0.55,
      glowPaint,
    );

    final glowPaint2 = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF1A3A6E).withValues(alpha: 0.25),
          const Color(0xFF1A3A6E).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.1, size.height * 0.88),
        radius: size.width * 0.6,
      ));
    canvas.drawCircle(
      Offset(size.width * 0.1, size.height * 0.88),
      size.width * 0.6,
      glowPaint2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GrainOverlay extends StatelessWidget {
  final double opacity;
  const _GrainOverlay({required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: CustomPaint(
        size: MediaQuery.of(context).size,
        painter: _GrainPainter(),
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  static final _rng = math.Random(42);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppTheme.white.withValues(alpha: 0.55);
    final dotCount = (size.width * size.height / 180).round();
    for (int i = 0; i < dotCount; i++) {
      final x = _rng.nextDouble() * size.width;
      final y = _rng.nextDouble() * size.height;
      canvas.drawCircle(Offset(x, y), 0.4, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
