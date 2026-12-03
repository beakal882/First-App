import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/helpers.dart';
import '../../providers/auth_provider.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  // ── Animation controllers ─────────────────────────────────────────────────
  late final AnimationController _backgroundCtrl;
  late final AnimationController _wordmarkCtrl;
  late final AnimationController _panelCtrl;
  late final AnimationController _grainCtrl;

  late final Animation<double> _wordmarkOpacity;
  late final Animation<double> _taglineOpacity;
  late final Animation<double> _panelSlide;
  late final Animation<double> _panelOpacity;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _backgroundCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..forward();

    _wordmarkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _panelCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _grainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat(reverse: true);

    _wordmarkOpacity = CurvedAnimation(
      parent: _wordmarkCtrl,
      curve: const Interval(0.0, 0.7, curve: Curves.easeIn),
    );

    _taglineOpacity = CurvedAnimation(
      parent: _wordmarkCtrl,
      curve: const Interval(0.5, 1.0, curve: Curves.easeIn),
    );

    _panelSlide = Tween<double>(begin: 40.0, end: 0.0).animate(
      CurvedAnimation(parent: _panelCtrl, curve: Curves.easeOutCubic),
    );

    _panelOpacity = CurvedAnimation(
      parent: _panelCtrl,
      curve: Curves.easeIn,
    );

    _startSequence();
  }

  Future<void> _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    _wordmarkCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    _panelCtrl.forward();
  }

  @override
  void dispose() {
    _backgroundCtrl.dispose();
    _wordmarkCtrl.dispose();
    _panelCtrl.dispose();
    _grainCtrl.dispose();
    super.dispose();
  }

  Future<void> _googleSignIn() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.signInWithGoogle();
    if (!mounted) return;
    if (!ok) {
      AppHelpers.showError(
        context,
        AppHelpers.firebaseErrorMessage(auth.error ?? ''),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppTheme.navy,
      body: Stack(
        children: [
          // ── World background ────────────────────────────────────────────
          _WelcomeWorldBackground(size: size),

          // ── Grain ───────────────────────────────────────────────────────
          AnimatedBuilder(
            animation: _grainCtrl,
            builder: (_, __) => _GrainOverlay(
              opacity: 0.022 + (_grainCtrl.value * 0.012),
            ),
          ),

          // ── Horizon line ─────────────────────────────────────────────────
          Positioned(
            top: size.height * 0.46,
            left: 0,
            right: 0,
            child: Container(
              height: 1,
              decoration: AppTheme.horizonLine,
            ),
          ),

          // ── Horizon upward haze ───────────────────────────────────────────
          Positioned(
            top: size.height * 0.46 - 80,
            left: 0,
            right: 0,
            child: Container(
              height: 80,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0x26E8A030), Colors.transparent],
                ),
              ),
            ),
          ),

          // ── Horizon downward haze ─────────────────────────────────────────
          Positioned(
            top: size.height * 0.46,
            left: 0,
            right: 0,
            child: Container(
              height: 80,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x1A4AADE8), Colors.transparent],
                ),
              ),
            ),
          ),

          // ── Light falloff behind wordmark ─────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: _wordmarkCtrl,
              builder: (_, __) => Opacity(
                opacity: _wordmarkOpacity.value * 0.4,
                child: Container(
                  height: size.height * 0.45,
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, -0.2),
                      radius: 0.7,
                      colors: [
                        Color(0xFFB06010),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Main content ──────────────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                // Top — wordmark section
                Expanded(
                  flex: 5,
                  child: _WordmarkSection(
                    wordmarkOpacity: _wordmarkOpacity,
                    taglineOpacity: _taglineOpacity,
                  ),
                ),

                // Bottom — auth panel
                AnimatedBuilder(
                  animation: _panelCtrl,
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, _panelSlide.value),
                    child: Opacity(
                      opacity: _panelOpacity.value,
                      child: _AuthPanel(
                        isLoading: auth.isLoading,
                        onGoogle: _googleSignIn,
                        onCreateAccount: () => Navigator.pushNamed(
                          context,
                          AppRoutes.signUp,
                        ),
                        onSignIn: () => Navigator.pushNamed(
                          context,
                          AppRoutes.signIn,
                        ),
                      ),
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

// ── Wordmark section ──────────────────────────────────────────────────────────
class _WordmarkSection extends StatelessWidget {
  final Animation<double> wordmarkOpacity;
  final Animation<double> taglineOpacity;

  const _WordmarkSection({
    required this.wordmarkOpacity,
    required this.taglineOpacity,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Small phrase above
          AnimatedBuilder(
            animation: taglineOpacity,
            builder: (_, __) => Opacity(
              opacity: taglineOpacity.value * 0.65,
              child: Text(
                'BRING LOVED ONES TOGETHER',
                style: GoogleFonts.jost(
                  fontSize: 9,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 4.0,
                  color: AppTheme.champagne,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Wordmark
          AnimatedBuilder(
            animation: wordmarkOpacity,
            builder: (_, __) => Opacity(
              opacity: wordmarkOpacity.value,
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFF5C870),
                    Color(0xFFE8A030),
                    Color(0xFFC97820),
                  ],
                  stops: [0.0, 0.5, 1.0],
                ).createShader(bounds),
                child: Text(
                  'Mewahdi',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 48,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 7.0,
                    color: Colors.white,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 6),

          // Reflection
          AnimatedBuilder(
            animation: wordmarkOpacity,
            builder: (_, __) => Opacity(
              opacity: wordmarkOpacity.value * 0.18,
              child: Transform(
                alignment: Alignment.topCenter,
                transform: Matrix4.diagonal3Values(2.0, 2.0, 1.0),
                child: ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppTheme.gold, Colors.transparent],
                  ).createShader(bounds),
                  child: Text(
                    'Mewahdi',
                    style: GoogleFonts.cormorantGaramond(
                      fontSize: 48,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 7.0,
                      color: Colors.white,
                      height: 1.0,
                    ),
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

// ── Auth panel ────────────────────────────────────────────────────────────────
class _AuthPanel extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onGoogle;
  final VoidCallback onCreateAccount;
  final VoidCallback onSignIn;

  const _AuthPanel({
    required this.isLoading,
    required this.onGoogle,
    required this.onCreateAccount,
    required this.onSignIn,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 36),
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 32),
      decoration: BoxDecoration(
        color: const Color(0x0DFFFFFF),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
        border: Border.all(
          color: const Color(0x33E8A030),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.gold.withValues(alpha: 0.08),
            blurRadius: 40,
            spreadRadius: 0,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Panel headline
          Text(
            'Host Love From Anywhere',
            style: GoogleFonts.cormorantGaramond(
              fontSize: 26,
              fontWeight: FontWeight.w600,
              color: AppTheme.white,
              letterSpacing: 0.5,
              height: 1.2,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 8),

          // Emotional subtext
          Text(
            'Because distance should never feel distant.',
            style: GoogleFonts.jost(
              fontSize: 12,
              fontWeight: FontWeight.w300,
              color: AppTheme.whiteDim,
              letterSpacing: 0.3,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 28),

          // Continue with Google — primary
          _GoogleButton(
            isLoading: isLoading,
            onPressed: onGoogle,
          ),

          const SizedBox(height: 16),

          // Divider
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 0.5,
                  color: const Color(0x26E8A030),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  'or',
                  style: GoogleFonts.jost(
                    fontSize: 11,
                    fontWeight: FontWeight.w300,
                    color: AppTheme.champagne.withValues(alpha: 0.5),
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  height: 0.5,
                  color: const Color(0x26E8A030),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Create Account
          _PillButton(
            label: 'CREATE ACCOUNT',
            onPressed: onCreateAccount,
            filled: true,
          ),

          const SizedBox(height: 10),

          // Sign In
          _PillButton(
            label: 'SIGN IN',
            onPressed: onSignIn,
            filled: false,
          ),
        ],
      ),
    );
  }
}

// ── Google button ─────────────────────────────────────────────────────────────
class _GoogleButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPressed;

  const _GoogleButton({
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0x0FFFFFFF),
          borderRadius: BorderRadius.circular(50),
          border: Border.all(
            color: const Color(0x33FFFFFF),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: AppTheme.gold,
                ),
              )
            else ...[
              // Google G — minimal, not branded
              Text(
                'G',
                style: GoogleFonts.jost(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF4285F4),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'CONTINUE WITH GOOGLE',
                style: GoogleFonts.jost(
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 2.0,
                  color: AppTheme.whiteDim,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Pill button ───────────────────────────────────────────────────────────────
class _PillButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  const _PillButton({
    required this.label,
    required this.onPressed,
    required this.filled,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: filled ? AppTheme.goldGradient : null,
          color: filled ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
          border: filled
              ? null
              : Border.all(
                  color: AppTheme.gold.withValues(alpha: 0.4), width: 1),
          boxShadow: filled
              ? [
                  BoxShadow(
                    color: AppTheme.gold.withValues(alpha: 0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.jost(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 2.5,
              color: filled ? AppTheme.navy : AppTheme.gold,
            ),
          ),
        ),
      ),
    );
  }
}

// ── World background ──────────────────────────────────────────────────────────
class _WelcomeWorldBackground extends StatelessWidget {
  final Size size;
  const _WelcomeWorldBackground({required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: size,
      painter: _WelcomeWorldPainter(),
    );
  }
}

class _WelcomeWorldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = size.width;
    final midY = h * 0.46;

    // Upper world — warm
    final upper = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF180800),
          Color(0xFF2E1400),
          Color(0xFF3D1A00),
          Color(0xFF4A2200),
        ],
        stops: [0.0, 0.35, 0.7, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, midY));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, midY), upper);

    // Lower world — navy
    final lower = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF3A1800),
          Color(0xFF0D1826),
          Color(0xFF07101C),
          Color(0xFF040C16),
        ],
        stops: [0.0, 0.3, 0.65, 1.0],
      ).createShader(Rect.fromLTWH(0, midY, w, h - midY));
    canvas.drawRect(Rect.fromLTWH(0, midY, w, h - midY), lower);

    // Upper bloom
    final upperBloom = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, 0.5),
        radius: 0.9,
        colors: [
          const Color(0xFFA05010).withValues(alpha: 0.18),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, midY));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, midY), upperBloom);

    // Lower navy gloss
    final lowerGloss = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.3, -0.5),
        radius: 0.8,
        colors: [
          const Color(0xFF0A2040).withValues(alpha: 0.45),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, midY, w, h - midY));
    canvas.drawRect(Rect.fromLTWH(0, midY, w, h - midY), lowerGloss);

    // Side vignettes
    final leftV = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.black.withValues(alpha: 0.35),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w * 0.25, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.25, h), leftV);

    final rightV = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerRight,
        end: Alignment.centerLeft,
        colors: [
          Colors.black.withValues(alpha: 0.35),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(w * 0.75, 0, w * 0.25, h));
    canvas.drawRect(Rect.fromLTWH(w * 0.75, 0, w * 0.25, h), rightV);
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
        if (v < 1) {
          canvas.drawCircle(Offset(x, y), 0.5, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
