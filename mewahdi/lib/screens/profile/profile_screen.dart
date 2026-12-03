import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/storage_service.dart';
import '../../services/firestore_service.dart';
import '../../widgets/phone_field.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with TickerProviderStateMixin {
  final FirestoreService _db = FirestoreService();

  late final AnimationController _grainCtrl;
  late final AnimationController _entryCtrl;

  // Phone
  final _phoneCtrl = TextEditingController();
  String _fullPhone = '';
  bool _editingPhone = false;

  // Bio
  final _bioCtrl = TextEditingController();
  bool _editingBio = false;

  // Username
  final _usernameCtrl = TextEditingController();
  bool _editingUsername = false;
  bool _generatingUsername = false;
  bool _savingUsername = false;

  bool _uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _grainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat(reverse: true);

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    )..forward();

    final user = context.read<AuthProvider>().user;
    _phoneCtrl.text = _digitsOnly(user?.phone ?? '');
    _bioCtrl.text = user?.bio ?? '';
    _fullPhone = user?.phone ?? '';
    _usernameCtrl.text = user?.username ?? '';
  }

  @override
  void dispose() {
    _grainCtrl.dispose();
    _entryCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    _usernameCtrl.dispose();
    super.dispose();
  }

  String _digitsOnly(String e164) {
    if (e164.startsWith('+')) {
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
        if (e164.startsWith(prefix)) {
          return e164.substring(prefix.length);
        }
      }
    }
    return e164;
  }

  void _showToast(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: GoogleFonts.jost(color: AppTheme.white, fontSize: 13),
        ),
        backgroundColor: isError ? AppTheme.errorRed : AppTheme.navyLight,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ── Photo upload ──────────────────────────────────────────────────────────
  Future<void> _pickAndUploadPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 800,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingPhoto = true);
    try {
      final auth = context.read<AuthProvider>();
      final url = await StorageService().uploadProfilePhoto(
        auth.user!.uid,
        File(picked.path),
      );
      await _db.updateUser(auth.user!.uid, {'photoUrl': url});
      await auth.reloadUser();
      if (mounted) _showToast('Profile photo updated');
    } catch (e) {
      if (mounted) _showToast('Upload failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  // ── Username generator & custom save ──────────────────────────────────────
  Future<void> _generateUsername({bool saveImmediately = true}) async {
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null || _generatingUsername) return;

    setState(() => _generatingUsername = true);
    try {
      final seed =
          user.name.trim().isNotEmpty ? user.name : user.email.split('@').first;
      final generated = await _db.generateUniqueUsername(seed);
      _usernameCtrl.text = generated;

      if (saveImmediately) {
        await _db.updateUser(user.uid, {'username': generated});
        await auth.reloadUser();
        if (mounted) _showToast('Handle set to @$generated');
      }
    } catch (e) {
      if (mounted) _showToast('Could not generate username', isError: true);
    } finally {
      if (mounted) setState(() => _generatingUsername = false);
    }
  }

  Future<void> _saveCustomUsername() async {
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null || _savingUsername) return;

    final cleaned = _usernameCtrl.text
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'^@+'), '')
        .replaceAll(RegExp(r'[^a-z0-9_]'), '');

    if (cleaned.length < 3) {
      _showToast('Username must be at least 3 characters', isError: true);
      return;
    }

    setState(() => _savingUsername = true);
    try {
      final existing = await _db.getUserByUsername(cleaned);
      if (existing != null && existing.uid != user.uid) {
        if (mounted) _showToast('@$cleaned is already taken', isError: true);
        return;
      }

      await _db.updateUser(user.uid, {'username': cleaned});
      await auth.reloadUser();
      if (!mounted) return;
      setState(() => _editingUsername = false);
      _showToast('Handle updated to @$cleaned');
    } catch (e) {
      if (mounted) _showToast('Could not save username', isError: true);
    } finally {
      if (mounted) setState(() => _savingUsername = false);
    }
  }

  // ── Save phone ────────────────────────────────────────────────────────────
  Future<void> _savePhone() async {
    final auth = context.read<AuthProvider>();
    await _db.updateUser(auth.user!.uid, {'phone': _fullPhone});
    await auth.reloadUser();
    if (!mounted) return;
    setState(() => _editingPhone = false);
    _showToast('Phone number saved');
  }

  // ── Save bio ──────────────────────────────────────────────────────────────
  Future<void> _saveBio() async {
    final auth = context.read<AuthProvider>();
    await _db.updateUser(auth.user!.uid, {'bio': _bioCtrl.text.trim()});
    await auth.reloadUser();
    if (!mounted) return;
    setState(() => _editingBio = false);
    _showToast('Bio saved');
  }

// ── Switch role (Requester <-> Hoster) ────────────────────────────────────
  Future<void> _switchRole() async {
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null) return;

    final currentRole = user.role;
    final nextRole =
        currentRole == 'hoster' ? 'requester' : 'hoster';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.navyMid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.glassBorder),
        ),
        title: Text(
          'Switch Role',
          style: GoogleFonts.cormorantGaramond(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AppTheme.white,
          ),
        ),
        content: Text(
          'Switch your active role from ${currentRole.toUpperCase()} to ${nextRole.toUpperCase()}?',
          style: GoogleFonts.jost(
            fontSize: 13,
            fontWeight: FontWeight.w300,
            color: AppTheme.midText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'CANCEL',
              style: GoogleFonts.jost(
                fontSize: 11,
                letterSpacing: 1.5,
                color: AppTheme.midText,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'SWITCH',
              style: GoogleFonts.jost(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.5,
                color: AppTheme.gold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final ok = await auth.setRole(nextRole);
      if (!mounted) return;
      if (ok) {
        _showToast('Switched to ${nextRole.toUpperCase()}');
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        _showToast('Could not switch role', isError: true);
      }
    }
  }
  // ── Sign out ──────────────────────────────────────────────────────────────
  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.navyMid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.glassBorder),
        ),
        title: Text(
          'Sign Out',
          style: GoogleFonts.cormorantGaramond(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AppTheme.white,
          ),
        ),
        content: Text(
          'Are you sure you want to sign out of your account?',
          style: GoogleFonts.jost(
            fontSize: 13,
            fontWeight: FontWeight.w300,
            color: AppTheme.midText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'CANCEL',
              style: GoogleFonts.jost(
                fontSize: 11,
                letterSpacing: 1.5,
                color: AppTheme.midText,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'SIGN OUT',
              style: GoogleFonts.jost(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.5,
                color: AppTheme.errorRed,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<AuthProvider>().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final user = context.watch<AuthProvider>().user;
    final hasUsername = user?.username.isNotEmpty == true;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppTheme.navy,
        body: Stack(
          children: [
            _ProfileBackground(size: size),
            AnimatedBuilder(
              animation: _grainCtrl,
              builder: (_, __) => _GrainOverlay(
                opacity: 0.018 + (_grainCtrl.value * 0.010),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  // ── Top Bar ──────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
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
                        const Spacer(),
                        Text(
                          'PROFILE',
                          style: AppTheme.labelStyle,
                        ),
                        const Spacer(),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),

                  // ── Body ─────────────────────────────────────────────────
                  Expanded(
                    child: FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _entryCtrl,
                        curve: Curves.easeOutCubic,
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
                        child: Column(
                          children: [
                            // ── Hero Identity Card ─────────────────────────
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 24),
                              decoration: BoxDecoration(
                                color: AppTheme.glassSurface,
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: AppTheme.glassBorder,
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        AppTheme.gold.withValues(alpha: 0.07),
                                    blurRadius: 30,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  Stack(
                                    children: [
                                      _Avatar(
                                        photoUrl: user?.photoUrl,
                                        name: user?.name ?? '',
                                      ),
                                      Positioned(
                                        bottom: 2,
                                        right: 2,
                                        child: GestureDetector(
                                          onTap: _pickAndUploadPhoto,
                                          child: Container(
                                            width: 30,
                                            height: 30,
                                            decoration: BoxDecoration(
                                              gradient: AppTheme.goldGradient,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppTheme.navy,
                                                width: 2,
                                              ),
                                            ),
                                            child: _uploadingPhoto
                                                ? const Padding(
                                                    padding: EdgeInsets.all(6),
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: AppTheme.navy,
                                                    ),
                                                  )
                                                : const Icon(
                                                    Icons.camera_alt_rounded,
                                                    color: AppTheme.navy,
                                                    size: 14,
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  ShaderMask(
                                    shaderCallback: (bounds) =>
                                        const LinearGradient(
                                      colors: [
                                        AppTheme.champagne,
                                        AppTheme.gold,
                                      ],
                                    ).createShader(bounds),
                                    child: Text(
                                      user?.name ?? 'Member',
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.cormorantGaramond(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 4),
                                    decoration: BoxDecoration(
                                      color:
                                          AppTheme.gold.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: AppTheme.gold
                                            .withValues(alpha: 0.30),
                                      ),
                                    ),
                                    child: Text(
                                      hasUsername
                                          ? '@${user!.username}'
                                          : 'no username yet',
                                      style: GoogleFonts.jost(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                        color: hasUsername
                                            ? AppTheme.champagne
                                            : AppTheme.midText,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),
                                  if (user?.role.isNotEmpty == true) ...[
                                    const SizedBox(height: 10),
                                    Text(
                                      user!.role.toUpperCase(),
                                      style: GoogleFonts.jost(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 2.5,
                                        color: AppTheme.blueLight,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),

                            const SizedBox(height: 26),

                            // ── Username Generator & Handle Section ─────────
                            const _SectionLabel('PUBLIC HANDLE'),
                            const SizedBox(height: 8),
                            if (_editingUsername)
                              _UsernameEditTile(
                                controller: _usernameCtrl,
                                isGenerating: _generatingUsername,
                                isSaving: _savingUsername,
                                onGenerate: () =>
                                    _generateUsername(saveImmediately: false),
                                onSave: _saveCustomUsername,
                                onCancel: () {
                                  _usernameCtrl.text = user?.username ?? '';
                                  setState(() => _editingUsername = false);
                                },
                              )
                            else
                              _InfoTile(
                                icon: Icons.alternate_email_rounded,
                                label: 'Handle',
                                value: hasUsername
                                    ? '@${user!.username}'
                                    : 'Tap Generate for a unique handle',
                                valueMuted: !hasUsername,
                                onTap: () {
                                  _usernameCtrl.text = user?.username ?? '';
                                  setState(() => _editingUsername = true);
                                },
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    GestureDetector(
                                      onTap: _generatingUsername
                                          ? null
                                          : () => _generateUsername(
                                              saveImmediately: true),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          gradient: AppTheme.goldGradient,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _generatingUsername
                                                ? const SizedBox(
                                                    width: 12,
                                                    height: 12,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 1.5,
                                                      color: AppTheme.navy,
                                                    ),
                                                  )
                                                : const Icon(
                                                    Icons.auto_awesome_rounded,
                                                    size: 13,
                                                    color: AppTheme.navy,
                                                  ),
                                            const SizedBox(width: 4),
                                            Text(
                                              hasUsername
                                                  ? 'Reroll'
                                                  : 'Generate',
                                              style: GoogleFonts.jost(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                                color: AppTheme.navy,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (hasUsername) ...[
                                      const SizedBox(width: 6),
                                      GestureDetector(
                                        onTap: () {
                                          Clipboard.setData(ClipboardData(
                                              text: '@${user!.username}'));
                                          _showToast('Username copied');
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: AppTheme.glassSurface,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: AppTheme.glassBorder,
                                              width: 1,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.copy_rounded,
                                            size: 14,
                                            color: AppTheme.champagne,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                            const SizedBox(height: 24),

                            // ── Account Section ────────────────────────────
                            const _SectionLabel('ACCOUNT'),
                            const SizedBox(height: 8),

                            _InfoTile(
                              icon: Icons.mail_outline_rounded,
                              label: 'Email',
                              value: user?.email ?? '',
                              trailing: const Icon(
                                Icons.verified_outlined,
                                color: AppTheme.successGreen,
                                size: 16,
                              ),
                            ),
                            const SizedBox(height: 10),

                            if (_editingPhone)
                              _PhoneEditTile(
                                controller: _phoneCtrl,
                                initialPhone: _fullPhone,
                                onChanged: (e164) => _fullPhone = e164,
                                onSave: _savePhone,
                                onCancel: () =>
                                    setState(() => _editingPhone = false),
                              )
                            else
                              _InfoTile(
                                icon: Icons.phone_outlined,
                                label: 'Phone',
                                value: _fullPhone.isNotEmpty
                                    ? _fullPhone
                                    : 'Add phone number',
                                valueMuted: _fullPhone.isEmpty,
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppTheme.midText,
                                  size: 18,
                                ),
                                onTap: () =>
                                    setState(() => _editingPhone = true),
                              ),
                            const SizedBox(height: 10),

                            if (_editingBio)
                              _EditTile(
                                icon: Icons.person_outline_rounded,
                                label: 'Bio',
                                controller: _bioCtrl,
                                onSave: _saveBio,
                                onCancel: () =>
                                    setState(() => _editingBio = false),
                                multiline: true,
                              )
                            else
                              _InfoTile(
                                icon: Icons.person_outline_rounded,
                                label: 'Bio',
                                value: _bioCtrl.text.isNotEmpty
                                    ? _bioCtrl.text
                                    : 'Add a short bio',
                                valueMuted: _bioCtrl.text.isEmpty,
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppTheme.midText,
                                  size: 18,
                                ),
                                onTap: () => setState(() => _editingBio = true),
                              ),

                            const SizedBox(height: 36),
                            
                            if (_editingBio)
                              _EditTile(
                                icon: Icons.person_outline_rounded,
                                label: 'Bio',
                                controller: _bioCtrl,
                                onSave: _saveBio,
                                onCancel: () =>
                                    setState(() => _editingBio = false),
                                multiline: true,
                              )
                            else
                              _InfoTile(
                                icon: Icons.person_outline_rounded,
                                label: 'Bio',
                                value: _bioCtrl.text.isNotEmpty
                                    ? _bioCtrl.text
                                    : 'Add a short bio',
                                valueMuted: _bioCtrl.text.isEmpty,
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppTheme.midText,
                                  size: 18,
                                ),
                                onTap: () => setState(() => _editingBio = true),
                              ),

                            // ── PLACE STEP 2 RIGHT HERE ───────────────────
                            const SizedBox(height: 10),

                            _InfoTile(
                              icon: Icons.swap_horiz_rounded,
                              label: 'Role',
                              value: (user?.role.isNotEmpty == true)
                                  ? user!.role.toUpperCase()
                                  : 'Select a role',
                              onTap: _switchRole,
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppTheme.gold.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppTheme.gold.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  'Switch',
                                  style: GoogleFonts.jost(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.champagne,
                                  ),
                                ),
                              ),
                            ),
                            

                            const SizedBox(height: 36),

                            
                            // ── Sign out ───────────────────────────────────
                            GestureDetector(
                              onTap: _signOut,
                              child: Container(
                                width: double.infinity,
                                height: AppTheme.buttonHeight,
                                decoration: BoxDecoration(
                                  color:
                                      AppTheme.errorRed.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(
                                      AppTheme.pillRadius),
                                  border: Border.all(
                                    color: AppTheme.errorRed
                                        .withValues(alpha: 0.30),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.logout_rounded,
                                      size: 16,
                                      color: AppTheme.errorRed,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'SIGN OUT',
                                      style: GoogleFonts.jost(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 2.5,
                                        color: AppTheme.errorRed,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
      ),
    );
  }
}

// ── Avatar ─────────────────────────────────────────────────────────────────────
class _Avatar extends StatelessWidget {
  final String? photoUrl;
  final String name;

  const _Avatar({required this.photoUrl, required this.name});

  String _initials() {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts.isNotEmpty) return parts[0][0].toUpperCase();
    return '?';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppTheme.goldGradient,
        boxShadow: [
          BoxShadow(
            color: AppTheme.gold.withValues(alpha: 0.25),
            blurRadius: 20,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.navySurface,
          image: photoUrl != null
              ? DecorationImage(
                  image: NetworkImage(photoUrl!),
                  fit: BoxFit.cover,
                )
              : null,
        ),
        child: photoUrl == null
            ? Center(
                child: ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [AppTheme.champagne, AppTheme.gold],
                  ).createShader(bounds),
                  child: Text(
                    _initials(),
                    style: GoogleFonts.cormorantGaramond(
                      fontSize: 34,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

// ── Section label ──────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(text, style: AppTheme.labelStyle),
      ),
    );
  }
}

// ── Info tile ──────────────────────────────────────────────────────────────────
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool valueMuted;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueMuted = false,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.glassSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.glassBorder, width: 0.8),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppTheme.gold.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppTheme.champagne, size: 17),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: GoogleFonts.jost(
                      fontSize: 9,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.midText,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: GoogleFonts.jost(
                      fontSize: 14,
                      fontWeight: FontWeight.w300,
                      color: valueMuted
                          ? AppTheme.midText.withValues(alpha: 0.5)
                          : AppTheme.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

// ── Username edit & generator tile ─────────────────────────────────────────────
class _UsernameEditTile extends StatelessWidget {
  final TextEditingController controller;
  final bool isGenerating;
  final bool isSaving;
  final VoidCallback onGenerate;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  const _UsernameEditTile({
    required this.controller,
    required this.isGenerating,
    required this.isSaving,
    required this.onGenerate,
    required this.onSave,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppTheme.glassSurface,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: AppTheme.gold.withValues(alpha: 0.5), width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.alternate_email_rounded,
              color: AppTheme.gold, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: true,
              style: GoogleFonts.jost(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AppTheme.white,
              ),
              cursorColor: AppTheme.gold,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'username_1234',
                hintStyle: GoogleFonts.jost(color: AppTheme.midText),
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
              ),
            ),
          ),
          GestureDetector(
            onTap: isGenerating ? null : onGenerate,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.gold.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.gold.withValues(alpha: 0.4)),
              ),
              child: isGenerating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: AppTheme.gold,
                      ),
                    )
                  : const Icon(Icons.auto_awesome_rounded,
                      color: AppTheme.gold, size: 16),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: isSaving ? null : onSave,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppTheme.goldGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.check_rounded,
                  color: AppTheme.navy, size: 16),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onCancel,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.glassSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.glassBorder),
              ),
              child: const Icon(Icons.close_rounded,
                  color: AppTheme.midText, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Phone edit tile ────────────────────────────────────────────────────────────
class _PhoneEditTile extends StatelessWidget {
  final TextEditingController controller;
  final String initialPhone;
  final ValueChanged<String> onChanged;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  const _PhoneEditTile({
    required this.controller,
    required this.initialPhone,
    required this.onChanged,
    required this.onSave,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(0, 4, 8, 4),
      decoration: BoxDecoration(
        color: AppTheme.glassSurface,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: AppTheme.gold.withValues(alpha: 0.4), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: PhoneField(
              controller: controller,
              onChanged: onChanged,
              showValidator: false,
              initialDialCode: initialPhone.startsWith('+')
                  ? _extractDialCode(initialPhone)
                  : null,
            ),
          ),
          const SizedBox(width: 4),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: onSave,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: AppTheme.goldGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: AppTheme.navy, size: 16),
                ),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: onCancel,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.glassSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.glassBorder, width: 1),
                  ),
                  child: const Icon(Icons.close_rounded,
                      color: AppTheme.midText, size: 16),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String? _extractDialCode(String e164) {
    const prefixes = [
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
    ];
    for (final p in prefixes) {
      if (e164.startsWith(p)) return p;
    }
    return null;
  }
}

// ── Generic text edit tile (bio) ───────────────────────────────────────────────
class _EditTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final TextEditingController controller;
  final VoidCallback onSave;
  final VoidCallback onCancel;
  final bool multiline;

  const _EditTile({
    required this.icon,
    required this.label,
    required this.controller,
    required this.onSave,
    required this.onCancel,
    this.multiline = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppTheme.glassSurface,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: AppTheme.gold.withValues(alpha: 0.4), width: 1),
      ),
      child: Row(
        crossAxisAlignment:
            multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: multiline ? 10 : 0),
            child: Icon(icon, color: AppTheme.midText, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.jost(
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    color: AppTheme.midText,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: controller,
                  autofocus: true,
                  maxLines: multiline ? 3 : 1,
                  style: GoogleFonts.jost(
                    fontSize: 14,
                    fontWeight: FontWeight.w300,
                    color: AppTheme.white,
                    letterSpacing: 0.2,
                  ),
                  cursorColor: AppTheme.gold,
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: onSave,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: AppTheme.goldGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: AppTheme.navy, size: 16),
                ),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: onCancel,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.glassSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.glassBorder, width: 1),
                  ),
                  child: const Icon(Icons.close_rounded,
                      color: AppTheme.midText, size: 16),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Background ────────────────────────────────────────────────────────────────
class _ProfileBackground extends StatelessWidget {
  final Size size;
  const _ProfileBackground({required this.size});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: size, painter: _ProfileBgPainter());
}

class _ProfileBgPainter extends CustomPainter {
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
        center: const Alignment(0, -0.8),
        radius: 0.7,
        colors: [
          const Color(0xFFB06010).withValues(alpha: 0.06),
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
