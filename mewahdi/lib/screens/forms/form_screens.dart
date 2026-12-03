import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/helpers.dart';
import '../../providers/providers.dart';
import '../../models/models.dart';
import '../../services/firestore_service.dart';
import '../../widgets/phone_field.dart';

class RequesterFormScreen extends StatefulWidget {
  final RequestModel? request;
  final MenuItemModel menuItem;

  const RequesterFormScreen({
    super.key,
    this.request,
    required this.menuItem,
  });

  @override
  State<RequesterFormScreen> createState() => _RequesterFormScreenState();
}

class _RequesterFormScreenState extends State<RequesterFormScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;

  final _hosterUsernameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  final _phoneCtrl = TextEditingController();
  String _fullPhone = '';

  bool _searchingUsername = false;
  bool _usernameValid = false;
  bool _usernameNotFound = false;
  bool _usernameSelf = false;
  String? _resolvedHosterName;

  bool _submitting = false;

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

    final user = context.read<AuthProvider>().user;
    if (user?.phone != null && user!.phone!.isNotEmpty) {
      _fullPhone = user.phone!;
      _phoneCtrl.text = _digitsOnly(user.phone!);
    }
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _grainCtrl.dispose();
    _hosterUsernameCtrl.dispose();
    _locationCtrl.dispose();
    _noteCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  String _digitsOnly(String e164) {
    for (final prefix in [
      '+251',
      '+972',
      '+966',
      '+971',
      '+49',
      '+31',
      '+46',
      '+47',
      '+44',
      '+33',
      '+39',
      '+34',
      '+1'
    ]) {
      if (e164.startsWith(prefix)) return e164.substring(prefix.length);
    }
    return e164;
  }

  Future<void> _lookupUsername() async {
    final raw = _hosterUsernameCtrl.text.trim();
    if (raw.isEmpty) return;

    final username = raw.startsWith('@') ? raw.substring(1) : raw;
    final currentUid = context.read<AuthProvider>().user?.uid;

    setState(() {
      _searchingUsername = true;
      _usernameValid = false;
      _usernameNotFound = false;
      _usernameSelf = false;
      _resolvedHosterName = null;
    });

    try {
      final found = await FirestoreService().getUserByUsername(username);

      if (!mounted) return;

      if (found == null) {
        setState(() {
          _usernameNotFound = true;
        });
        return;
      }

      if (found.uid == currentUid) {
        setState(() {
          _usernameSelf = true;
        });
        return;
      }

      setState(() {
        _usernameValid = true;
        _resolvedHosterName = found.name;
      });
    } catch (_) {
      if (mounted) setState(() => _usernameNotFound = true);
    } finally {
      if (mounted) setState(() => _searchingUsername = false);
    }
  }

  void _resetUsernameState() {
    setState(() {
      _usernameValid = false;
      _usernameNotFound = false;
      _usernameSelf = false;
      _resolvedHosterName = null;
    });
  }

  Future<void> _submit() async {
    final location = _locationCtrl.text.trim();

    if (location.isEmpty) {
      AppHelpers.showError(context, 'Please enter your delivery location.');
      return;
    }

    if (_fullPhone.isEmpty) {
      AppHelpers.showError(context, 'Please enter your phone number.');
      return;
    }

    final usernameEntered = _hosterUsernameCtrl.text.trim().isNotEmpty;
    if (usernameEntered && _usernameSelf) {
      AppHelpers.showError(context, 'You cannot send a request to yourself.');
      return;
    }
    if (usernameEntered && !_usernameValid) {
      AppHelpers.showError(context, 'Please verify the hoster username first.');
      return;
    }

    setState(() => _submitting = true);

    try {
      final auth = context.read<AuthProvider>();
      final requests = context.read<RequestProvider>();
      final menu = context.read<MenuProvider>();
      final currency = context.read<CurrencyProvider>();
      final user = auth.user!;
      final price = currency.convert(widget.menuItem.priceEtb);

      final ok = await requests.createRequesterRequest(
        requester: user,
        menuItem: widget.menuItem,
        deliveryLocation: location,
        phone: _fullPhone,
        note: _noteCtrl.text.trim(),
        agreedPriceEur: price,
      );

      if (!mounted) return;

      if (ok) {
        menu.clearSelection();
        AppHelpers.showSuccess(context, 'Request sent successfully.');
        Navigator.popUntil(context, (r) => r.isFirst);
      } else {
        AppHelpers.showError(
            context, requests.error ?? 'Failed to send request.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final currency = context.watch<CurrencyProvider>();
    final eurPrice = currency.displayEur(widget.menuItem.priceEtb);

    return Scaffold(
      backgroundColor: AppTheme.navy,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          _FormBackground(size: size, isHosterFlow: false),
          AnimatedBuilder(
            animation: _grainCtrl,
            builder: (_, __) =>
                _GrainOverlay(opacity: 0.018 + (_grainCtrl.value * 0.010)),
          ),
          SafeArea(
            child: Column(
              children: [
                _FormAppBar(
                  title: 'Addis Gibzja',
                  subtitle: 'COMPLETE YOUR REQUEST',
                  entryCtrl: _entryCtrl,
                ),
                FadeTransition(
                  opacity: CurvedAnimation(
                    parent: _entryCtrl,
                    curve: const Interval(0.1, 0.7, curve: Curves.easeIn),
                  ),
                  child:
                      _MealBanner(name: widget.menuItem.name, price: eurPrice),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                    child: FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _entryCtrl,
                        curve: const Interval(0.2, 1.0, curve: Curves.easeIn),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FieldLabel(
                            label: 'HOSTER USERNAME',
                            sublabel:
                                'Optional — leave blank to send to any hoster',
                          ),
                          const SizedBox(height: 10),
                          _UsernameField(
                            controller: _hosterUsernameCtrl,
                            searching: _searchingUsername,
                            isValid: _usernameValid,
                            isNotFound: _usernameNotFound,
                            isSelf: _usernameSelf,
                            resolvedName: _resolvedHosterName,
                            onLookup: _lookupUsername,
                            onChanged: (_) => _resetUsernameState(),
                          ),
                          const SizedBox(height: 24),
                          const _FieldLabel(
                            label: 'DELIVERY LOCATION',
                            sublabel: 'Mandatory',
                          ),
                          const SizedBox(height: 10),
                          _CinematicTextField(
                            controller: _locationCtrl,
                            hint: 'Where should the meal be delivered?',
                            icon: Icons.location_on_outlined,
                            maxLines: 2,
                          ),
                          const SizedBox(height: 24),
                          const _FieldLabel(
                            label: 'NOTE TO HOSTER',
                            sublabel: 'Optional',
                          ),
                          const SizedBox(height: 10),
                          _CinematicTextField(
                            controller: _noteCtrl,
                            hint:
                                'Any special instructions or a personal note...',
                            icon: Icons.edit_outlined,
                            maxLines: 3,
                          ),
                          const SizedBox(height: 24),
                          const _FieldLabel(
                            label: 'YOUR PHONE NUMBER',
                            sublabel: 'Mandatory — shared with your hoster',
                          ),
                          const SizedBox(height: 10),
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0x0AFFFFFF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0x26E8A030),
                                width: 1,
                              ),
                            ),
                            child: PhoneField(
                              controller: _phoneCtrl,
                              onChanged: (e164) =>
                                  setState(() => _fullPhone = e164),
                              showValidator: false,
                            ),
                          ),
                          const SizedBox(height: 36),
                          _SubmitButton(
                            label: 'SEND REQUEST',
                            isLoading: _submitting,
                            onPressed: _submit,
                          ),
                        ],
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

class HosterFormScreen extends StatefulWidget {
  final MenuItemModel menuItem;

  const HosterFormScreen({super.key, required this.menuItem});

  @override
  State<HosterFormScreen> createState() => _HosterFormScreenState();
}

class _HosterFormScreenState extends State<HosterFormScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;

  final _nameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  final _phoneCtrl = TextEditingController();
  String _fullPhone = '';

  bool _submitting = false;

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
    _phoneCtrl.dispose();
    _locationCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();

    if (name.isEmpty) {
      AppHelpers.showError(context, 'Please enter the recipient name.');
      return;
    }
    if (_fullPhone.isEmpty) {
      AppHelpers.showError(context, 'Please enter the recipient phone number.');
      return;
    }

    setState(() => _submitting = true);

    try {
      final auth = context.read<AuthProvider>();
      final requests = context.read<RequestProvider>();
      final menu = context.read<MenuProvider>();
      final currency = context.read<CurrencyProvider>();
      final hoster = auth.user!;
      final price = currency.convert(widget.menuItem.priceEtb);

      final ok = await requests.createHosterInitiatedRequest(
        hoster: hoster,
        menuItem: widget.menuItem,
        recipientName: name,
        recipientPhone: _fullPhone,
        deliveryLocation: _locationCtrl.text.trim(),
        noteToMewahdi: _noteCtrl.text.trim(),
        agreedPriceEur: price,
      );

      if (!mounted) return;

      if (ok) {
        menu.clearSelection();
        final req = requests.lastCreatedRequest;
        if (req != null) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.payment,
            (r) => r.isFirst,
            arguments: req,
          );
        } else {
          Navigator.popUntil(context, (r) => r.isFirst);
        }
      } else {
        AppHelpers.showError(
            context, requests.error ?? 'Failed to create hosting.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final currency = context.watch<CurrencyProvider>();
    final eurPrice = currency.displayEur(widget.menuItem.priceEtb);

    return Scaffold(
      backgroundColor: AppTheme.navy,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          _FormBackground(size: size, isHosterFlow: true),
          AnimatedBuilder(
            animation: _grainCtrl,
            builder: (_, __) =>
                _GrainOverlay(opacity: 0.018 + (_grainCtrl.value * 0.010)),
          ),
          SafeArea(
            child: Column(
              children: [
                _FormAppBar(
                  title: 'Host Someone',
                  subtitle: 'COMPLETE YOUR HOSTING',
                  entryCtrl: _entryCtrl,
                ),
                FadeTransition(
                  opacity: CurvedAnimation(
                    parent: _entryCtrl,
                    curve: const Interval(0.1, 0.7, curve: Curves.easeIn),
                  ),
                  child:
                      _MealBanner(name: widget.menuItem.name, price: eurPrice),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                    child: FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _entryCtrl,
                        curve: const Interval(0.2, 1.0, curve: Curves.easeIn),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FieldLabel(
                            label: 'RECIPIENT NAME',
                            sublabel: 'Mandatory',
                          ),
                          const SizedBox(height: 10),
                          _CinematicTextField(
                            controller: _nameCtrl,
                            hint: 'Full name of the person you are hosting',
                            icon: Icons.person_outline,
                          ),
                          const SizedBox(height: 24),
                          const _FieldLabel(
                            label: 'RECIPIENT PHONE',
                            sublabel: 'Mandatory',
                          ),
                          const SizedBox(height: 10),
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0x0AFFFFFF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0x26E8A030),
                                width: 1,
                              ),
                            ),
                            child: PhoneField(
                              controller: _phoneCtrl,
                              onChanged: (e164) =>
                                  setState(() => _fullPhone = e164),
                              showValidator: false,
                              initialDialCode: '+251',
                            ),
                          ),
                          const SizedBox(height: 24),
                          const _FieldLabel(
                            label: 'DELIVERY LOCATION',
                            sublabel:
                                'Optional — your recipient knows their location',
                          ),
                          const SizedBox(height: 10),
                          _CinematicTextField(
                            controller: _locationCtrl,
                            hint: 'Area, neighbourhood or address...',
                            icon: Icons.location_on_outlined,
                            maxLines: 2,
                          ),
                          const SizedBox(height: 24),
                          const _FieldLabel(
                            label: 'NOTE TO MEWAHDI',
                            sublabel: 'Optional',
                          ),
                          const SizedBox(height: 10),
                          _CinematicTextField(
                            controller: _noteCtrl,
                            hint: 'Any special instructions for Mewahdi...',
                            icon: Icons.edit_outlined,
                            maxLines: 3,
                          ),
                          const SizedBox(height: 36),
                          _SubmitButton(
                            label: 'CONFIRM AND PAY',
                            isLoading: _submitting,
                            onPressed: _submit,
                          ),
                        ],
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

class _FormAppBar extends StatelessWidget {
  final String title;
  final String subtitle;
  final AnimationController entryCtrl;

  const _FormAppBar({
    required this.title,
    required this.subtitle,
    required this.entryCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 24, 0),
      child: FadeTransition(
        opacity: CurvedAnimation(
          parent: entryCtrl,
          curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: AppTheme.gold, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(width: 4),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subtitle,
                  style: GoogleFonts.jost(
                    fontSize: 9,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 3.5,
                    color: AppTheme.midText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  title,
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

class _MealBanner extends StatelessWidget {
  final String name;
  final String price;

  const _MealBanner({required this.name, required this.price});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        color: const Color(0x12E8A030),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.gold.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: GoogleFonts.cormorantGaramond(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppTheme.white,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(width: 12),
          ShaderMask(
            shaderCallback: (bounds) =>
                AppTheme.goldGradient.createShader(bounds),
            child: Text(
              price,
              style: GoogleFonts.cormorantGaramond(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  final String sublabel;

  const _FieldLabel({required this.label, required this.sublabel});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.jost(
            fontSize: 9,
            fontWeight: FontWeight.w500,
            letterSpacing: 3.0,
            color: AppTheme.champagne,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          sublabel,
          style: GoogleFonts.jost(
            fontSize: 10,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.3,
            color: AppTheme.midText,
          ),
        ),
      ],
    );
  }
}

class _CinematicTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final int maxLines;

  const _CinematicTextField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x0AFFFFFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x26E8A030), width: 1),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: GoogleFonts.jost(
          fontSize: 14,
          fontWeight: FontWeight.w300,
          color: AppTheme.white,
          letterSpacing: 0.2,
        ),
        cursorColor: AppTheme.gold,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.jost(
            fontSize: 13,
            fontWeight: FontWeight.w300,
            color: AppTheme.midText,
            letterSpacing: 0.2,
          ),
          prefixIcon: Icon(icon, color: AppTheme.midText, size: 18),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppTheme.gold, width: 1),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }
}

class _UsernameField extends StatelessWidget {
  final TextEditingController controller;
  final bool searching;
  final bool isValid;
  final bool isNotFound;
  final bool isSelf;
  final String? resolvedName;
  final VoidCallback onLookup;
  final ValueChanged<String> onChanged;

  const _UsernameField({
    required this.controller,
    required this.searching,
    required this.isValid,
    required this.isNotFound,
    required this.isSelf,
    required this.resolvedName,
    required this.onLookup,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isValid
        ? AppTheme.successGreen.withValues(alpha: 0.4)
        : (isNotFound || isSelf)
            ? AppTheme.errorRed.withValues(alpha: 0.4)
            : const Color(0x26E8A030);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0x0AFFFFFF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  style: GoogleFonts.jost(
                    fontSize: 14,
                    fontWeight: FontWeight.w300,
                    color: AppTheme.white,
                    letterSpacing: 0.2,
                  ),
                  cursorColor: AppTheme.gold,
                  decoration: InputDecoration(
                    hintText: '@hoster_username',
                    hintStyle: GoogleFonts.jost(
                      fontSize: 13,
                      fontWeight: FontWeight.w300,
                      color: AppTheme.midText,
                    ),
                    prefixIcon: const Icon(
                      Icons.alternate_email_rounded,
                      color: AppTheme.midText,
                      size: 18,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                  ),
                ),
              ),
              GestureDetector(
                onTap: searching ? null : onLookup,
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: searching || controller.text.isEmpty
                        ? AppTheme.goldDimGradient
                        : AppTheme.goldGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: searching
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: AppTheme.navy,
                          ),
                        )
                      : Text(
                          'FIND',
                          style: GoogleFonts.jost(
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 2.0,
                            color: AppTheme.navy,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        if (isValid && resolvedName != null) ...[
          const SizedBox(height: 8),
          _FeedbackBanner(
            icon: Icons.check_circle_outline_rounded,
            message: 'Sending to: $resolvedName',
            color: AppTheme.successGreen,
          ),
        ],
        if (isSelf) ...[
          const SizedBox(height: 8),
          const _FeedbackBanner(
            icon: Icons.block_rounded,
            message:
                'That is your own account. Please enter a different hoster.',
            color: AppTheme.errorRed,
          ),
        ],
        if (isNotFound) ...[
          const SizedBox(height: 8),
          const _FeedbackBanner(
            icon: Icons.error_outline_rounded,
            message: 'Username not found. Leave blank to send to any hoster.',
            color: AppTheme.errorRed,
          ),
        ],
      ],
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color color;

  const _FeedbackBanner({
    required this.icon,
    required this.message,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.jost(
                fontSize: 12,
                fontWeight: FontWeight.w300,
                color: color,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  const _SubmitButton({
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
              color: AppTheme.gold.withValues(alpha: 0.3),
              blurRadius: 24,
              offset: const Offset(0, 8),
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
                    fontSize: 11,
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

class _FormBackground extends StatelessWidget {
  final Size size;
  final bool isHosterFlow;

  const _FormBackground({required this.size, required this.isHosterFlow});

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: size, painter: _FormBgPainter(isHosterFlow: isHosterFlow));
}

class _FormBgPainter extends CustomPainter {
  final bool isHosterFlow;
  const _FormBgPainter({required this.isHosterFlow});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isHosterFlow
            ? const [Color(0xFF1C0A00), Color(0xFF130700), Color(0xFF0D0500)]
            : const [Color(0xFF060F1C), Color(0xFF0A1828), Color(0xFF040C16)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    final bloom = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.7),
        radius: 0.7,
        colors: [
          (isHosterFlow ? const Color(0xFFB06010) : const Color(0xFF0A2040))
              .withValues(alpha: 0.12),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bloom);
  }

  @override
  bool shouldRepaint(covariant _FormBgPainter old) =>
      old.isHosterFlow != isHosterFlow;
}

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
