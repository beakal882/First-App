import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen>
    with TickerProviderStateMixin {
  String? _selectedRole; // 'hoster' | 'requester'
  bool _loading = false;

  // ── Animation controllers ─────────────────────────────────────────────────
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;
  late final AnimationController _agurashGlowCtrl;
  late final AnimationController _gorashGlowCtrl;
  late final AnimationController _buttonCtrl;

  late final Animation<double> _wordmarkOpacity;
  late final Animation<double> _agurashSlide;
  late final Animation<double> _gorashSlide;
  late final Animation<double> _agurashOpacity;
  late final Animation<double> _gorashOpacity;
  late final Animation<double> _agurashGlow;
  late final Animation<double> _gorashGlow;
  late final Animation<double> _buttonOpacity;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _grainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat(reverse: true);

    _agurashGlowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _gorashGlowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _buttonCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _wordmarkOpacity = CurvedAnimation(
      parent: _entryCtrl,
      curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
    );

    _agurashOpacity = CurvedAnimation(
      parent: _entryCtrl,
      curve: const Interval(0.25, 0.7, curve: Curves.easeOut),
    );

    _agurashSlide = Tween<double>(begin: -30.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entryCtrl,
        curve: const Interval(0.25, 0.7, curve: Curves.easeOutCubic),
      ),
    );

    _gorashOpacity = CurvedAnimation(
      parent: _entryCtrl,
      curve: const Interval(0.45, 0.9, curve: Curves.easeOut),
    );

    _gorashSlide = Tween<double>(begin: 30.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entryCtrl,
        curve: const Interval(0.45, 0.9, curve: Curves.easeOutCubic),
      ),
    );

    _agurashGlow = CurvedAnimation(
      parent: _agurashGlowCtrl,
      curve: Curves.easeOut,
    );

    _gorashGlow = CurvedAnimation(
      parent: _gorashGlowCtrl,
      curve: Curves.easeOut,
    );

    _buttonOpacity = CurvedAnimation(
      parent: _buttonCtrl,
      curve: Curves.easeIn,
    );

    _entryCtrl.forward();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _grainCtrl.dispose();
    _agurashGlowCtrl.dispose();
    _gorashGlowCtrl.dispose();
    _buttonCtrl.dispose();
    super.dispose();
  }

  void _selectRole(String role) {
    if (_selectedRole == role) return;
    setState(() => _selectedRole = role);

    if (role == 'hoster') {
      _agurashGlowCtrl.forward();
      _gorashGlowCtrl.reverse();
    } else {
      _gorashGlowCtrl.forward();
      _agurashGlowCtrl.reverse();
    }

    if (_selectedRole != null) {
      _buttonCtrl.forward();
    }
  }

  Future<void> _continue() async {
    if (_selectedRole == null || _loading) return;
    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    await auth.setRole(_selectedRole!);
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppTheme.navy,
      body: Stack(
        children: [
          // ── World background ──────────────────────────────────────────────
          _RoleWorldBackground(size: size),

          // ── Grain ─────────────────────────────────────────────────────────
          AnimatedBuilder(
            animation: _grainCtrl,
            builder: (_, __) => _GrainOverlay(
              opacity: 0.022 + (_grainCtrl.value * 0.012),
            ),
          ),

          // ── Horizon line ──────────────────────────────────────────────────
          Positioned(
            top: size.height * 0.5,
            left: 0,
            right: 0,
            child: Container(
              height: 1,
              decoration: AppTheme.horizonLine,
            ),
          ),

          // ── Horizon ambient bloom — center ────────────────────────────────
          Positioned(
            top: size.height * 0.5 - 100,
            left: 0,
            right: 0,
            child: Container(
              height: 200,
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 0.6,
                  colors: [
                    Color(0x1AE8A030),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // ── Safe area content ─────────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 32),

                // Wordmark
                AnimatedBuilder(
                  animation: _wordmarkOpacity,
                  builder: (_, __) => Opacity(
                    opacity: _wordmarkOpacity.value,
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
                          fontSize: 42,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 7.0,
                          color: Colors.white,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // ── Cards area ────────────────────────────────────────────
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        // Agurash card — upper warm world
                        Expanded(
                          child: AnimatedBuilder(
                            animation: _entryCtrl,
                            builder: (_, __) => Transform.translate(
                              offset: Offset(0, _agurashSlide.value),
                              child: Opacity(
                                opacity: _agurashOpacity.value,
                                child: AnimatedBuilder(
                                  animation: _agurashGlow,
                                  builder: (_, __) => _RoleCard(
                                    title: 'Agurash',
                                    sublabel: 'HOST  ·  SEND',
                                    isSelected: _selectedRole == 'hoster',
                                    glowProgress: _agurashGlow.value,
                                    isWarm: true,
                                    onTap: () => _selectRole('hoster'),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Gorash card — lower navy world
                        Expanded(
                          child: AnimatedBuilder(
                            animation: _entryCtrl,
                            builder: (_, __) => Transform.translate(
                              offset: Offset(0, _gorashSlide.value),
                              child: Opacity(
                                opacity: _gorashOpacity.value,
                                child: AnimatedBuilder(
                                  animation: _gorashGlow,
                                  builder: (_, __) => _RoleCard(
                                    title: 'Gorash',
                                    sublabel: 'RECEIVE  ·  ENJOY',
                                    isSelected: _selectedRole == 'requester',
                                    glowProgress: _gorashGlow.value,
                                    isWarm: false,
                                    onTap: () => _selectRole('requester'),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Continue button
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                  child: AnimatedBuilder(
                    animation: _buttonCtrl,
                    builder: (_, __) => _ContinueButton(
                      isActive: _selectedRole != null,
                      isLoading: _loading,
                      opacity: _selectedRole != null
                          ? 0.35 + (_buttonOpacity.value * 0.65)
                          : 0.35,
                      onPressed: _continue,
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

// ── Role card ─────────────────────────────────────────────────────────────────
class _RoleCard extends StatelessWidget {
  final String title;
  final String sublabel;
  final bool isSelected;
  final double glowProgress;
  final bool isWarm;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.sublabel,
    required this.isSelected,
    required this.glowProgress,
    required this.isWarm,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final glowColor = isWarm ? AppTheme.gold : AppTheme.blueAccent;
    final borderColor = isWarm
        ? AppTheme.gold.withValues(alpha: 0.15 + glowProgress * 0.65)
        : AppTheme.blueAccent.withValues(alpha: 0.12 + glowProgress * 0.55);
    final surfaceColor = isWarm
        ? Color.lerp(
            const Color(0x0AFFFFFF),
            const Color(0x1AE8A030),
            glowProgress,
          )!
        : Color.lerp(
            const Color(0x0A0A1828),
            const Color(0x1A4AADE8),
            glowProgress,
          )!;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: glowColor.withValues(alpha: glowProgress * 0.2),
                    blurRadius: 40,
                    spreadRadius: 2,
                    offset: const Offset(0, 8),
                  ),
                ]
              : [],
        ),
        child: Stack(
          children: [
            // Internal glow near top edge when selected
            if (isSelected)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(AppTheme.cardRadius),
                      topRight: Radius.circular(AppTheme.cardRadius),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        glowColor.withValues(alpha: glowProgress * 0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

            // Left accent bar
            Positioned(
              left: 0,
              top: 24,
              bottom: 24,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                width: 2,
                decoration: BoxDecoration(
                  color: glowColor.withValues(alpha: glowProgress),
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(2),
                    bottomRight: Radius.circular(2),
                  ),
                ),
              ),
            ),

            // Reflected shimmer beneath title when selected
            if (isSelected)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(AppTheme.cardRadius),
                      bottomRight: Radius.circular(AppTheme.cardRadius),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        glowColor.withValues(alpha: glowProgress * 0.06),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

            // Card content — title and sublabel only
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Role title
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 350),
                    style: GoogleFonts.cormorantGaramond(
                      fontSize: 48,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                      height: 1.0,
                      color: isSelected
                          ? (isWarm ? AppTheme.gold : AppTheme.blueAccent)
                          : AppTheme.white.withValues(alpha: 0.75),
                    ),
                    child: Text(title),
                  ),

                  const SizedBox(height: 10),

                  // Sublabel
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 350),
                    style: GoogleFonts.jost(
                      fontSize: 10,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 4.0,
                      color: isSelected
                          ? glowColor.withValues(alpha: 0.7)
                          : AppTheme.midText.withValues(alpha: 0.5),
                    ),
                    child: Text(sublabel),
                  ),
                ],
              ),
            ),

            // Ambient glow orb — right side
            Positioned(
              right: 28,
              top: 0,
              bottom: 0,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        glowColor.withValues(alpha: glowProgress * 0.2),
                        Colors.transparent,
                      ],
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: glowColor.withValues(
                                  alpha: glowProgress * 0.25),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ]
                        : [],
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

// ── Continue button ───────────────────────────────────────────────────────────
class _ContinueButton extends StatelessWidget {
  final bool isActive;
  final bool isLoading;
  final double opacity;
  final VoidCallback onPressed;

  const _ContinueButton({
    required this.isActive,
    required this.isLoading,
    required this.opacity,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: GestureDetector(
        onTap: isActive && !isLoading ? onPressed : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          height: AppTheme.buttonHeight,
          decoration: BoxDecoration(
            gradient:
                isActive ? AppTheme.goldGradient : AppTheme.goldDimGradient,
            borderRadius: BorderRadius.circular(AppTheme.pillRadius),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: AppTheme.gold.withValues(alpha: 0.3),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : [],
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
                    'CONTINUE',
                    style: GoogleFonts.jost(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 3.0,
                      color: isActive ? AppTheme.navy : AppTheme.champagne,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

// ── World background ──────────────────────────────────────────────────────────
class _RoleWorldBackground extends StatelessWidget {
  final Size size;
  const _RoleWorldBackground({required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: size,
      painter: _RoleWorldPainter(),
    );
  }
}

class _RoleWorldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = size.width;
    final midY = h * 0.5;

    // Upper warm world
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
        stops: [0.0, 0.3, 0.65, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, midY));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, midY), upper);

    // Lower navy world
    final lower = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF3D1A00),
          Color(0xFF0D1826),
          Color(0xFF07101C),
          Color(0xFF040C16),
        ],
        stops: [0.0, 0.28, 0.6, 1.0],
      ).createShader(Rect.fromLTWH(0, midY, w, h - midY));
    canvas.drawRect(Rect.fromLTWH(0, midY, w, h - midY), lower);

    // Upper atmospheric bloom
    final upperBloom = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, 0.7),
        radius: 0.85,
        colors: [
          const Color(0xFFB06010).withValues(alpha: 0.16),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, midY));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, midY), upperBloom);

    // Lower cold reflection
    final lowerReflect = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -0.7),
        radius: 0.75,
        colors: [
          const Color(0xFF0A2040).withValues(alpha: 0.4),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, midY, w, h - midY));
    canvas.drawRect(Rect.fromLTWH(0, midY, w, h - midY), lowerReflect);

    // Side vignettes
    final leftV = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.black.withValues(alpha: 0.38),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w * 0.28, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.28, h), leftV);

    final rightV = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerRight,
        end: Alignment.centerLeft,
        colors: [
          Colors.black.withValues(alpha: 0.38),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(w * 0.72, 0, w * 0.28, h));
    canvas.drawRect(Rect.fromLTWH(w * 0.72, 0, w * 0.28, h), rightV);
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
