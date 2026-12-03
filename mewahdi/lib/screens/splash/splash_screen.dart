import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/auth_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _wordmarkCtrl;
  late final AnimationController _taglineCtrl;
  late final AnimationController _sweepCtrl;
  late final AnimationController _reflectionCtrl;
  late final AnimationController _grainCtrl;

  late final Animation<double> _wordmarkOpacity;
  late final Animation<double> _wordmarkBloom;
  late final Animation<double> _taglineOpacity;
  late final Animation<double> _sweepPosition;
  late final Animation<double> _reflectionOpacity;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _wordmarkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _wordmarkOpacity = CurvedAnimation(
      parent: _wordmarkCtrl,
      curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
    );
    _wordmarkBloom = CurvedAnimation(
      parent: _wordmarkCtrl,
      curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
    );

    _taglineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _taglineOpacity = CurvedAnimation(
      parent: _taglineCtrl,
      curve: Curves.easeIn,
    );

    _sweepCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
    _sweepPosition = CurvedAnimation(
      parent: _sweepCtrl,
      curve: Curves.easeInOut,
    );

    _reflectionCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _reflectionOpacity = CurvedAnimation(
      parent: _reflectionCtrl,
      curve: Curves.easeIn,
    );

    _grainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat(reverse: true);

    _startSequence();
  }

  Future<void> _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    _wordmarkCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    _taglineCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    _reflectionCtrl.forward();

    await Future.delayed(AppConstants.splashDuration);
    if (!mounted) return;
    _navigate();
  }

  void _navigate() {
    final auth = context.read<AuthProvider>();
    switch (auth.status) {
      case AuthStatus.authenticated:
        final user = auth.user;
        if (user == null || user.role.isEmpty) {
          Navigator.pushReplacementNamed(context, AppRoutes.roleSelection);
        } else {
          Navigator.pushReplacementNamed(
            context,
            user.role == AppConstants.roleRequester
                ? AppRoutes.requesterHome
                : AppRoutes.hosterHome,
          );
        }
        break;
      case AuthStatus.emailUnverified:
        Navigator.pushReplacementNamed(context, AppRoutes.emailVerification);
        break;
      default:
        Navigator.pushReplacementNamed(context, AppRoutes.welcome);
    }
  }

  @override
  void dispose() {
    _wordmarkCtrl.dispose();
    _taglineCtrl.dispose();
    _sweepCtrl.dispose();
    _reflectionCtrl.dispose();
    _grainCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppTheme.navy,
      body: Stack(
        children: [
          _WorldBackground(size: size),

          AnimatedBuilder(
            animation: _grainCtrl,
            builder: (_, __) => _GrainOverlay(
              opacity: 0.025 + (_grainCtrl.value * 0.015),
            ),
          ),

          // Horizon glow line
          Positioned(
            top: size.height * 0.5 - 0.5,
            left: 0,
            right: 0,
            child: Container(height: 1, decoration: AppTheme.horizonLine),
          ),

          // Horizon atmospheric bleed — upward
          Positioned(
            top: size.height * 0.5 - 60,
            left: 0,
            right: 0,
            child: Container(
              height: 60,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0x33E8A030), Colors.transparent],
                ),
              ),
            ),
          ),

          // Horizon atmospheric bleed — downward
          Positioned(
            top: size.height * 0.5,
            left: 0,
            right: 0,
            child: Container(
              height: 60,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x264AADE8), Colors.transparent],
                ),
              ),
            ),
          ),

          // Ambient bloom behind wordmark
          AnimatedBuilder(
            animation: _wordmarkBloom,
            builder: (_, __) => Positioned(
              top: size.height * 0.30,
              left: size.width * 0.1,
              right: size.width * 0.1,
              child: Opacity(
                opacity: _wordmarkBloom.value * 0.35,
                child: Container(
                  height: 200,
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      colors: [Color(0xFFD4993A), Colors.transparent],
                      radius: 0.8,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Center content
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Wordmark
                AnimatedBuilder(
                  animation: _wordmarkCtrl,
                  builder: (_, __) => Opacity(
                    opacity: _wordmarkOpacity.value,
                    child: const _Wordmark(),
                  ),
                ),

                const SizedBox(height: 6),

                // Reflection — FIX: Matrix4.diagonal3Values replaces deprecated scale()
                AnimatedBuilder(
                  animation: _reflectionCtrl,
                  builder: (_, __) => Opacity(
                    opacity: _reflectionOpacity.value * 0.22,
                    child: Transform(
                      alignment: Alignment.topCenter,
                      transform: Matrix4.diagonal3Values(1.0, -1.0, 1.0),
                      child: ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [AppTheme.gold, Colors.transparent],
                        ).createShader(bounds),
                        child: const _Wordmark(fontSize: 38),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Tagline
                AnimatedBuilder(
                  animation: _taglineCtrl,
                  builder: (_, __) => Opacity(
                    opacity: _taglineOpacity.value,
                    child: Text(
                      'LOVE DELIVERED · NO MATTER THE DISTANCE',
                      style: GoogleFonts.jost(
                        fontSize: 9,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 4.5,
                        color: AppTheme.champagne.withValues(alpha: 0.75),
                        height: 1.6,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),

                const SizedBox(height: 56),

                // Loading sweep line
                _SweepLine(animation: _sweepPosition),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Wordmark ──────────────────────────────────────────────────────────────────
class _Wordmark extends StatelessWidget {
  final double fontSize;
  const _Wordmark({this.fontSize = 52});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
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
          fontSize: fontSize,
          fontWeight: FontWeight.w300,
          letterSpacing: 8.0,
          color: Colors.white,
          height: 1.0,
        ),
      ),
    );
  }
}

// ── Sweep loading line ────────────────────────────────────────────────────────
class _SweepLine extends StatelessWidget {
  final Animation<double> animation;
  const _SweepLine({required this.animation});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 1,
      child: AnimatedBuilder(
        animation: animation,
        builder: (_, __) => CustomPaint(
          painter: _SweepPainter(progress: animation.value),
        ),
      ),
    );
  }
}

class _SweepPainter extends CustomPainter {
  final double progress;
  const _SweepPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final basePaint = Paint()
      ..color = const Color(0x26E8A030)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      basePaint,
    );

    final sweepX = progress * size.width;
    final glowWidth = size.width * 0.35;
    final sweepPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Colors.transparent,
          Color(0xBFE8A030),
          Color(0xFFFFDC78),
          Color(0xBFE8A030),
          Colors.transparent,
        ],
        stops: [0.0, 0.3, 0.5, 0.7, 1.0],
      ).createShader(
        Rect.fromLTWH(sweepX - glowWidth / 2, 0, glowWidth, size.height),
      )
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      sweepPaint,
    );
  }

  @override
  bool shouldRepaint(_SweepPainter old) => old.progress != progress;
}

// ── World background ──────────────────────────────────────────────────────────
class _WorldBackground extends StatelessWidget {
  final Size size;
  const _WorldBackground({required this.size});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: size, painter: _WorldPainter());
}

class _WorldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = size.width;
    final midY = h / 2;

    final upperPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF180800),
          Color(0xFF2A1000),
          Color(0xFF3D1A00),
          Color(0xFF4A2200),
        ],
        stops: [0.0, 0.4, 0.75, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, midY));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, midY), upperPaint);

    final lowerPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF3A1800),
          Color(0xFF1A0E00),
          Color(0xFF07101C),
          Color(0xFF040C16),
        ],
        stops: [0.0, 0.25, 0.6, 1.0],
      ).createShader(Rect.fromLTWH(0, midY, w, h - midY));
    canvas.drawRect(Rect.fromLTWH(0, midY, w, h - midY), lowerPaint);

    final upperBloom = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, 0.6),
        radius: 0.8,
        colors: [
          const Color(0xFFB06010).withValues(alpha: 0.22),
          const Color(0xFF6B3008).withValues(alpha: 0.12),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, midY));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, midY), upperBloom);

    final lowerReflection = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -0.6),
        radius: 0.7,
        colors: [
          const Color(0xFF0A2040).withValues(alpha: 0.5),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, midY, w, h - midY));
    canvas.drawRect(Rect.fromLTWH(0, midY, w, h - midY), lowerReflection);

    final leftVignette = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Colors.black.withValues(alpha: 0.4), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, w * 0.3, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.3, h), leftVignette);

    final rightVignette = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerRight,
        end: Alignment.centerLeft,
        colors: [Colors.black.withValues(alpha: 0.4), Colors.transparent],
      ).createShader(Rect.fromLTWH(w * 0.7, 0, w * 0.3, h));
    canvas.drawRect(Rect.fromLTWH(w * 0.7, 0, w * 0.3, h), rightVignette);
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
