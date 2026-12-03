import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';
import '../../providers/auth_provider.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  EMAIL VERIFICATION SCREEN
//
//  User can either:
//    A) Click the link in their email then tap "I have verified"
//    B) Paste the full verification link here
//
//  Back button signs out and returns to Welcome.
// ═══════════════════════════════════════════════════════════════════════════════
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;

  final _codeCtrl = TextEditingController();
  bool _isVerifying = false;
  bool _isResending = false;
  bool _pasteMode = false;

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
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _grainCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  // ── Check verified by reloading Firebase user ─────────────────────────────
  Future<void> _checkVerified() async {
    setState(() => _isVerifying = true);
    try {
      final verified = await context.read<AuthProvider>().checkEmailVerified();
      if (!mounted) return;
      if (!verified) {
        AppHelpers.showInfo(
          context,
          'Not verified yet. Check your inbox and click the link.',
        );
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  // ── Verify by pasting the full link ──────────────────────────────────────
  Future<void> _verifyWithCode() async {
    final input = _codeCtrl.text.trim();
    if (input.isEmpty) {
      AppHelpers.showInfo(context, 'Paste the link from your email first.');
      return;
    }

    setState(() => _isVerifying = true);
    try {
      String oobCode = input;
      if (input.contains('oobCode=')) {
        final uri = Uri.tryParse(input);
        oobCode = uri?.queryParameters['oobCode'] ?? input;
      }

      await FirebaseAuth.instance.applyActionCode(oobCode);
      await FirebaseAuth.instance.currentUser?.reload();

      if (!mounted) return;

      final refreshed = FirebaseAuth.instance.currentUser;
      if (refreshed?.emailVerified == true) {
        await context.read<AuthProvider>().checkEmailVerified();
      } else {
        AppHelpers.showError(
          context,
          'Verification failed. Try clicking the link directly.',
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final msg = switch (e.code) {
        'invalid-action-code' =>
          'This link is invalid or has already been used.',
        'expired-action-code' =>
          'This link has expired. Request a new one below.',
        _ => e.message ?? 'Verification failed.',
      };
      AppHelpers.showError(context, msg);
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  // ── Resend ────────────────────────────────────────────────────────────────
  Future<void> _resend() async {
    setState(() => _isResending = true);
    try {
      final ok = await context.read<AuthProvider>().resendVerificationEmail();
      if (!mounted) return;
      if (ok) {
        AppHelpers.showSuccess(context, 'Verification email sent again.');
      } else {
        AppHelpers.showError(context, 'Could not resend. Try again later.');
      }
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final email = FirebaseAuth.instance.currentUser?.email ?? 'your email';

    // FIX: WillPopScope replaced with PopScope (Flutter 3.x).
    // Back gesture signs out and lets the navigator pop naturally.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await context.read<AuthProvider>().signOut();
      },
      child: Scaffold(
        backgroundColor: AppTheme.navy,
        resizeToAvoidBottomInset: true,
        body: Stack(
          children: [
            _VerifyBackground(size: size),
            AnimatedBuilder(
              animation: _grainCtrl,
              builder: (_, __) => _GrainOverlay(
                opacity: 0.018 + (_grainCtrl.value * 0.010),
              ),
            ),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppTheme.defaultPadding),
                child: FadeTransition(
                  opacity: CurvedAnimation(
                    parent: _entryCtrl,
                    curve: Curves.easeIn,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),

                      // Back — signs out
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: AppTheme.gold,
                          size: 20,
                        ),
                        onPressed: () async {
                          await context.read<AuthProvider>().signOut();
                        },
                      ),

                      const SizedBox(height: 24),

                      Text(
                        'Verify your\nemail.',
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: 40,
                          fontWeight: FontWeight.w300,
                          color: AppTheme.white,
                          letterSpacing: 1.0,
                          height: 1.15,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        'We sent a verification link to:',
                        style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w300,
                          color: AppTheme.midText,
                          letterSpacing: 0.3,
                        ),
                      ),

                      const SizedBox(height: 4),

                      ShaderMask(
                        shaderCallback: (bounds) =>
                            AppTheme.goldGradient.createShader(bounds),
                        child: Text(
                          email,
                          style: GoogleFonts.jost(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      _StepsCard(),

                      const SizedBox(height: 24),

                      _VerifyPillButton(
                        label: 'I HAVE VERIFIED MY EMAIL',
                        isLoading: _isVerifying && !_pasteMode,
                        onPressed: _checkVerified,
                      ),

                      const SizedBox(height: 16),

                      Center(
                        child: GestureDetector(
                          onTap: () => setState(() => _pasteMode = !_pasteMode),
                          child: Text(
                            _pasteMode
                                ? 'Hide paste field'
                                : 'Paste the link instead',
                            style: GoogleFonts.jost(
                              fontSize: 12,
                              fontWeight: FontWeight.w300,
                              letterSpacing: 0.3,
                              color: AppTheme.blueAccent.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                      ),

                      if (_pasteMode) ...[
                        const SizedBox(height: 14),
                        _PasteCard(
                          controller: _codeCtrl,
                          isVerifying: _isVerifying && _pasteMode,
                          onVerify: _verifyWithCode,
                        ),
                      ],

                      const SizedBox(height: 28),

                      Center(
                        child: GestureDetector(
                          onTap: _isResending ? null : _resend,
                          child: _isResending
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.5,
                                    color: AppTheme.midText,
                                  ),
                                )
                              : Text(
                                  'Did not receive it? Resend email',
                                  style: GoogleFonts.jost(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w300,
                                    letterSpacing: 0.3,
                                    color: AppTheme.midText,
                                  ),
                                ),
                        ),
                      ),

                      const SizedBox(height: 24),
                    ],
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

// ── Steps card ────────────────────────────────────────────────────────────────
class _StepsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0x0AFFFFFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x26E8A030), width: 1),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Step(number: '1', text: 'Open your email inbox.'),
          SizedBox(height: 14),
          _Step(
            number: '2',
            text:
                'Find the email from Mewahdi and click the verification link.',
          ),
          SizedBox(height: 14),
          _Step(
            number: '3',
            text: 'Come back here and tap the button below.',
          ),
        ],
      ),
    );
  }
}

// ── Step row ──────────────────────────────────────────────────────────────────
class _Step extends StatelessWidget {
  final String number;
  final String text;
  const _Step({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(
            gradient: AppTheme.goldGradient,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: GoogleFonts.jost(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.navy,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              text,
              style: GoogleFonts.jost(
                fontSize: 13,
                fontWeight: FontWeight.w300,
                color: AppTheme.whiteDim,
                letterSpacing: 0.2,
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Paste card ────────────────────────────────────────────────────────────────
class _PasteCard extends StatelessWidget {
  final TextEditingController controller;
  final bool isVerifying;
  final VoidCallback onVerify;

  const _PasteCard({
    required this.controller,
    required this.isVerifying,
    required this.onVerify,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0x0AFFFFFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x26E8A030), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PASTE VERIFICATION LINK',
            style: GoogleFonts.jost(
              fontSize: 9,
              fontWeight: FontWeight.w500,
              letterSpacing: 3.0,
              color: AppTheme.champagne,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Copy the full link from the email and paste it below.',
            style: GoogleFonts.jost(
              fontSize: 11,
              fontWeight: FontWeight.w300,
              letterSpacing: 0.2,
              color: AppTheme.midText,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: const Color(0x08FFFFFF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0x1AE8A030), width: 1),
            ),
            child: TextField(
              controller: controller,
              maxLines: 3,
              style: GoogleFonts.jost(
                fontSize: 12,
                fontWeight: FontWeight.w300,
                color: AppTheme.white,
                letterSpacing: 0.2,
              ),
              cursorColor: AppTheme.gold,
              decoration: InputDecoration(
                hintText: 'https://mewahdi.app/?oobCode=...',
                hintStyle: GoogleFonts.jost(
                  fontSize: 11,
                  fontWeight: FontWeight.w300,
                  color: AppTheme.midText,
                ),
                prefixIcon: const Icon(Icons.link_rounded,
                    color: AppTheme.midText, size: 18),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.gold, width: 1),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _VerifyPillButton(
            label: 'VERIFY WITH LINK',
            isLoading: isVerifying,
            onPressed: onVerify,
          ),
        ],
      ),
    );
  }
}

// ── Pill button ───────────────────────────────────────────────────────────────
class _VerifyPillButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  const _VerifyPillButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: Container(
        height: AppTheme.buttonHeight,
        decoration: BoxDecoration(
          gradient: AppTheme.goldGradient,
          borderRadius: BorderRadius.circular(AppTheme.pillRadius),
          boxShadow: [
            BoxShadow(
              color: AppTheme.gold.withValues(alpha: 0.25),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: AppTheme.navy,
                  ),
                )
              : Text(
                  label,
                  style: GoogleFonts.jost(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 2.5,
                    color: AppTheme.navy,
                  ),
                ),
        ),
      ),
    );
  }
}

// ── Background ────────────────────────────────────────────────────────────────
class _VerifyBackground extends StatelessWidget {
  final Size size;
  const _VerifyBackground({required this.size});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: size, painter: _VerifyBgPainter());
}

class _VerifyBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF060F1C),
          Color(0xFF0A1828),
          Color(0xFF040C16),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    final bloom = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.6),
        radius: 0.7,
        colors: [
          const Color(0xFF0A2040).withValues(alpha: 0.4),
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
