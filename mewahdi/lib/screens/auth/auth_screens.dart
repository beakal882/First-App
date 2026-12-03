import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/helpers.dart';
import '../../providers/auth_provider.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  SIGN IN SCREEN
// ═══════════════════════════════════════════════════════════════════════════════
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;

  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscurePass = true;
  String? _inlineError;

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
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() => _inlineError = null);
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final ok = await auth.signIn(
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
    );

    if (!mounted) return;

    if (!ok) {
      setState(() {
        _inlineError = AppHelpers.firebaseErrorMessage(
          auth.rawErrorCode ?? '',
        );
      });
    } else {
      // Pop SignInScreen off the stack so AppEntry underneath becomes visible
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() => _inlineError = null);
    final auth = context.read<AuthProvider>();
    final ok = await auth.signInWithGoogle();

    if (!mounted) return;

    if (!ok) {
      setState(() {
        _inlineError = AppHelpers.firebaseErrorMessage(
          auth.rawErrorCode ?? '',
        );
      });
    } else {
      // Pop SignInScreen off the stack so AppEntry underneath becomes visible
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppTheme.navy,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          _AuthBackground(size: size),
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
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: AppTheme.gold,
                          size: 20,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Welcome\nback.',
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: 40,
                          fontWeight: FontWeight.w300,
                          color: AppTheme.white,
                          letterSpacing: 1.0,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sign in to continue.',
                        style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w300,
                          color: AppTheme.midText,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 36),
                      _AuthCard(
                        children: [
                          _AuthField(
                            controller: _emailCtrl,
                            label: 'Email',
                            icon: Icons.mail_outline_rounded,
                            inputType: TextInputType.emailAddress,
                            validator: AppHelpers.validateEmail,
                          ),
                          const SizedBox(height: 14),
                          _AuthField(
                            controller: _passCtrl,
                            label: 'Password',
                            icon: Icons.lock_outline_rounded,
                            obscureText: _obscurePass,
                            validator: AppHelpers.validatePassword,
                            suffix: IconButton(
                              icon: Icon(
                                _obscurePass
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppTheme.midText,
                                size: 18,
                              ),
                              onPressed: () =>
                                  setState(() => _obscurePass = !_obscurePass),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: GestureDetector(
                              onTap: () => Navigator.pushNamed(
                                  context, AppRoutes.forgotPassword),
                              child: Text(
                                'Forgot password?',
                                style: GoogleFonts.jost(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w300,
                                  letterSpacing: 0.3,
                                  color: AppTheme.gold.withValues(alpha: 0.7),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_inlineError != null) ...[
                        const SizedBox(height: 12),
                        _InlineError(message: _inlineError!),
                      ],
                      const SizedBox(height: 20),
                      _AuthPillButton(
                        label: 'SIGN IN',
                        isLoading: auth.isLoading,
                        onPressed: _signIn,
                        filled: true,
                      ),
                      const SizedBox(height: 16),
                      _AuthDivider(),
                      const SizedBox(height: 16),
                      _GooglePillButton(
                        isLoading: auth.isLoading,
                        onPressed: _googleSignIn,
                      ),
                      const SizedBox(height: 28),
                      Center(
                        child: GestureDetector(
                          onTap: () => Navigator.pushReplacementNamed(
                              context, AppRoutes.signUp),
                          child: RichText(
                            text: TextSpan(
                              text: 'New here?  ',
                              style: GoogleFonts.jost(
                                fontSize: 13,
                                fontWeight: FontWeight.w300,
                                color: AppTheme.midText,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Create Account',
                                  style: GoogleFonts.jost(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.gold,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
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
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  SIGN UP SCREEN
// ═══════════════════════════════════════════════════════════════════════════════
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  String? _inlineError;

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
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    setState(() => _inlineError = null);
    if (!_formKey.currentState!.validate()) return;
    if (_passCtrl.text != _confirmCtrl.text) {
      setState(() => _inlineError = 'Passwords do not match.');
      return;
    }

    final auth = context.read<AuthProvider>();
    final ok = await auth.signUp(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
    );

    if (!mounted) return;

    if (!ok) {
      setState(() {
        _inlineError = AppHelpers.firebaseErrorMessage(
          auth.rawErrorCode ?? '',
        );
      });
    } else {
      // Pop SignUpScreen off the stack so AppEntry underneath becomes visible
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _googleSignUp() async {
    setState(() => _inlineError = null);
    final auth = context.read<AuthProvider>();
    final ok = await auth.signInWithGoogle();

    if (!mounted) return;

    if (!ok) {
      setState(() {
        _inlineError = AppHelpers.firebaseErrorMessage(
          auth.rawErrorCode ?? '',
        );
      });
    } else {
      // Pop SignUpScreen off the stack so AppEntry underneath becomes visible
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppTheme.navy,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          _AuthBackground(size: size),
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
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: AppTheme.gold,
                          size: 20,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Join\nMewahdi.',
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: 40,
                          fontWeight: FontWeight.w300,
                          color: AppTheme.white,
                          letterSpacing: 1.0,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Create your account.',
                        style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w300,
                          color: AppTheme.midText,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 36),
                      _AuthCard(
                        children: [
                          _AuthField(
                            controller: _nameCtrl,
                            label: 'Full Name',
                            icon: Icons.person_outline_rounded,
                            validator: AppHelpers.validateName,
                          ),
                          const SizedBox(height: 14),
                          _AuthField(
                            controller: _emailCtrl,
                            label: 'Email',
                            icon: Icons.mail_outline_rounded,
                            inputType: TextInputType.emailAddress,
                            validator: AppHelpers.validateEmail,
                          ),
                          const SizedBox(height: 14),
                          _AuthField(
                            controller: _passCtrl,
                            label: 'Password',
                            icon: Icons.lock_outline_rounded,
                            obscureText: _obscurePass,
                            validator: AppHelpers.validatePassword,
                            suffix: IconButton(
                              icon: Icon(
                                _obscurePass
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppTheme.midText,
                                size: 18,
                              ),
                              onPressed: () =>
                                  setState(() => _obscurePass = !_obscurePass),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _AuthField(
                            controller: _confirmCtrl,
                            label: 'Confirm Password',
                            icon: Icons.lock_outline_rounded,
                            obscureText: _obscureConfirm,
                            validator: (v) => v != _passCtrl.text
                                ? 'Passwords do not match'
                                : null,
                            suffix: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppTheme.midText,
                                size: 18,
                              ),
                              onPressed: () => setState(
                                  () => _obscureConfirm = !_obscureConfirm),
                            ),
                          ),
                        ],
                      ),
                      if (_inlineError != null) ...[
                        const SizedBox(height: 12),
                        _InlineError(message: _inlineError!),
                      ],
                      const SizedBox(height: 20),
                      _AuthPillButton(
                        label: 'CREATE ACCOUNT',
                        isLoading: auth.isLoading,
                        onPressed: _signUp,
                        filled: true,
                      ),
                      const SizedBox(height: 16),
                      _AuthDivider(),
                      const SizedBox(height: 16),
                      _GooglePillButton(
                        isLoading: auth.isLoading,
                        onPressed: _googleSignUp,
                      ),
                      const SizedBox(height: 28),
                      Center(
                        child: GestureDetector(
                          onTap: () => Navigator.pushReplacementNamed(
                              context, AppRoutes.signIn),
                          child: RichText(
                            text: TextSpan(
                              text: 'Already have an account?  ',
                              style: GoogleFonts.jost(
                                fontSize: 13,
                                fontWeight: FontWeight.w300,
                                color: AppTheme.midText,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Sign In',
                                  style: GoogleFonts.jost(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.gold,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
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
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  FORGOT PASSWORD SCREEN
// ═══════════════════════════════════════════════════════════════════════════════
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;

  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _sent = false;
  String? _inlineError;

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
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendReset() async {
    setState(() => _inlineError = null);
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.sendPasswordReset(_emailCtrl.text.trim());
    if (!mounted) return;
    if (ok) {
      setState(() => _sent = true);
    } else {
      setState(() {
        _inlineError = AppHelpers.firebaseErrorMessage(
          auth.rawErrorCode ?? '',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppTheme.navy,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          _AuthBackground(size: size),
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
                child: _sent
                    ? _SentView(email: _emailCtrl.text)
                    : Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),
                            IconButton(
                              icon: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: AppTheme.gold,
                                size: 20,
                              ),
                              onPressed: () => Navigator.pop(context),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Reset your\npassword.',
                              style: GoogleFonts.cormorantGaramond(
                                fontSize: 40,
                                fontWeight: FontWeight.w300,
                                color: AppTheme.white,
                                letterSpacing: 1.0,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Enter your email and we will send a reset link.',
                              style: GoogleFonts.jost(
                                fontSize: 13,
                                fontWeight: FontWeight.w300,
                                color: AppTheme.midText,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 36),
                            _AuthCard(
                              children: [
                                _AuthField(
                                  controller: _emailCtrl,
                                  label: 'Email',
                                  icon: Icons.mail_outline_rounded,
                                  inputType: TextInputType.emailAddress,
                                  validator: AppHelpers.validateEmail,
                                ),
                              ],
                            ),
                            if (_inlineError != null) ...[
                              const SizedBox(height: 12),
                              _InlineError(message: _inlineError!),
                            ],
                            const SizedBox(height: 20),
                            _AuthPillButton(
                              label: 'SEND RESET LINK',
                              isLoading: auth.isLoading,
                              onPressed: _sendReset,
                              filled: true,
                            ),
                            const SizedBox(height: 24),
                          ],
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

// ── Sent confirmation ─────────────────────────────────────────────────────────
class _SentView extends StatelessWidget {
  final String email;
  const _SentView({required this.email});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.85,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Check your inbox.',
            style: GoogleFonts.cormorantGaramond(
              fontSize: 32,
              fontWeight: FontWeight.w300,
              color: AppTheme.white,
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'Reset link sent to\n$email',
            style: GoogleFonts.jost(
              fontSize: 13,
              fontWeight: FontWeight.w300,
              color: AppTheme.midText,
              letterSpacing: 0.3,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 36),
          _AuthPillButton(
            label: 'BACK TO SIGN IN',
            isLoading: false,
            onPressed: () => Navigator.pushNamedAndRemoveUntil(
              context,
              AppRoutes.signIn,
              (r) => false,
            ),
            filled: true,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  SHARED AUTH WIDGETS
// ═══════════════════════════════════════════════════════════════════════════════

// ── Auth card container ───────────────────────────────────────────────────────
class _AuthCard extends StatelessWidget {
  final List<Widget> children;
  const _AuthCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0x0AFFFFFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0x26E8A030),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

// ── Auth field ────────────────────────────────────────────────────────────────
class _AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscureText;
  final TextInputType? inputType;
  final String? Function(String?)? validator;
  final Widget? suffix;

  const _AuthField({
    required this.controller,
    required this.label,
    required this.icon,
    this.obscureText = false,
    this.inputType,
    this.validator,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: inputType,
      validator: validator,
      style: GoogleFonts.jost(
        fontSize: 14,
        fontWeight: FontWeight.w300,
        color: AppTheme.white,
        letterSpacing: 0.2,
      ),
      cursorColor: AppTheme.gold,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.jost(
          fontSize: 12,
          fontWeight: FontWeight.w300,
          color: AppTheme.midText,
          letterSpacing: 0.5,
        ),
        prefixIcon: Icon(icon, color: AppTheme.midText, size: 18),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.transparent,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.glassBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.glassBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.gold, width: 1),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.errorRed, width: 1),
        ),
        errorStyle: GoogleFonts.jost(
          fontSize: 11,
          color: AppTheme.errorRed,
          letterSpacing: 0.2,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}

// ── Inline error ──────────────────────────────────────────────────────────────
class _InlineError extends StatelessWidget {
  final String message;
  const _InlineError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.errorRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.errorRed.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 16,
            color: AppTheme.errorRed,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.jost(
                fontSize: 12,
                fontWeight: FontWeight.w300,
                color: AppTheme.errorRed,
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

// ── Pill button ───────────────────────────────────────────────────────────────
class _AuthPillButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;
  final bool filled;

  const _AuthPillButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
    required this.filled,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: Container(
        height: AppTheme.buttonHeight,
        decoration: BoxDecoration(
          gradient: filled ? AppTheme.goldGradient : null,
          color: filled ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.pillRadius),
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

// ── Google pill button ────────────────────────────────────────────────────────
class _GooglePillButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPressed;

  const _GooglePillButton({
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
          color: const Color(0x0AFFFFFF),
          borderRadius: BorderRadius.circular(AppTheme.pillRadius),
          border: Border.all(
            color: const Color(0x26FFFFFF),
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

// ── Divider ───────────────────────────────────────────────────────────────────
class _AuthDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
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
              color: AppTheme.champagne.withValues(alpha: 0.45),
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
    );
  }
}

// ── Background ────────────────────────────────────────────────────────────────
class _AuthBackground extends StatelessWidget {
  final Size size;
  const _AuthBackground({required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: size,
      painter: _AuthBgPainter(),
    );
  }
}

class _AuthBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0E0A04),
          Color(0xFF0A0D16),
          Color(0xFF060A14),
          Color(0xFF040C16),
        ],
        stops: [0.0, 0.35, 0.65, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    final bloom = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.7),
        radius: 0.75,
        colors: [
          const Color(0xFFB06010).withValues(alpha: 0.08),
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
