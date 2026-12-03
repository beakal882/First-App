import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_theme.dart';

/// Tappable profile avatar.
/// Shows initials (or photo if [photoUrl] is supplied).
/// Tapping pushes to [route] — no popup, no dropdown, ever.
class MewahdiAvatar extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final String route;
  final double size;

  const MewahdiAvatar({
    super.key,
    required this.name,
    required this.route,
    this.photoUrl,
    this.size = 40,
  });

  String get _initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, route),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.navyLight,
          border: Border.all(color: AppTheme.glassBorder, width: 1.5),
          image: photoUrl != null
              ? DecorationImage(
                  image: NetworkImage(photoUrl!),
                  fit: BoxFit.cover,
                )
              : null,
        ),
        child: photoUrl == null
            ? Center(
                child: Text(
                  _initials,
                  style: GoogleFonts.jost(
                    fontSize: size * 0.36,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.white,
                    letterSpacing: 0.5,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
