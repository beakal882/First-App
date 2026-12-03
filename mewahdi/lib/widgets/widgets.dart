import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../models/models.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  MEWAHDI BUTTON
// ═══════════════════════════════════════════════════════════════════════════════
class MewahdiButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final List<Color>? gradientColors;
  final IconData? icon;

  const MewahdiButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.gradientColors,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = gradientColors ?? [AppTheme.gold, AppTheme.amber];
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: AnimatedContainer(
        duration: AppConstants.animationFast,
        height: AppTheme.buttonHeight,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors),
          borderRadius: BorderRadius.circular(AppConstants.buttonRadius),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: AppTheme.navy,
                    strokeWidth: 2.5,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, color: AppTheme.navy, size: 20),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      label,
                      style: AppTheme.buttonStyle,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  MEWAHDI OUTLINE BUTTON
// ═══════════════════════════════════════════════════════════════════════════════
class MewahdiOutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;

  const MewahdiOutlineButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.blueAccent;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: AppTheme.buttonHeight,
        decoration: BoxDecoration(
          color: AppTheme.glassSurface,
          borderRadius: BorderRadius.circular(AppConstants.buttonRadius),
          border: Border.all(color: c, width: 1.5),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: c, size: 20),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: AppTheme.buttonOutlineStyle.copyWith(color: c),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  MEWAHDI TEXT FIELD
// ═══════════════════════════════════════════════════════════════════════════════
class MewahdiTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? prefixIcon;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;
  final int? maxLength;
  final Widget? suffix;

  const MewahdiTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.maxLines = 1,
    this.maxLength,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      maxLines: maxLines,
      maxLength: maxLength,
      style: GoogleFonts.jost(fontSize: 15, color: AppTheme.darkText),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: AppTheme.midText, size: 20)
            : null,
        suffixIcon: suffix,
        counterText: '',
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  FOOD MENU CARD
// ═══════════════════════════════════════════════════════════════════════════════
class FoodMenuCard extends StatelessWidget {
  final MenuItemModel item;
  final bool isSelected;
  final VoidCallback onTap;

  const FoodMenuCard({
    super.key,
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppConstants.animationFast,
        decoration: isSelected
            ? AppTheme.glassCardGold(radius: 20)
            : AppTheme.glassCard(radius: 20),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Emoji/icon representation of the menu item — use a themed icon
              Icon(
                Icons.restaurant_rounded,
                color: isSelected ? AppTheme.gold : AppTheme.midText,
                size: 36,
              ),
              const SizedBox(height: 8),
              Text(
                item.name,
                style: GoogleFonts.jost(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? AppTheme.white : AppTheme.darkText,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'ETB ${item.priceEtb.toStringAsFixed(2)}',
                style: GoogleFonts.jost(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? AppTheme.whiteDim : AppTheme.gold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  REQUEST CARD
// ═══════════════════════════════════════════════════════════════════════════════
class RequestCard extends StatelessWidget {
  final RequestModel request;
  final VoidCallback? onTap;
  final bool showStatus;

  const RequestCard({
    super.key,
    required this.request,
    this.onTap,
    this.showStatus = true,
  });

  Color get _statusColor {
    switch (request.status) {
      case AppConstants.requestPending:
        return AppTheme.warningAmber;
      case AppConstants.requestMatched:
        return AppTheme.blueAccent;
      case AppConstants.requestPaid:
        return AppTheme.successGreen;
      case AppConstants.requestDelivered:
        return AppTheme.successGreen;
      default:
        return AppTheme.midText;
    }
  }

  String get _statusLabel {
    switch (request.status) {
      case AppConstants.requestPending:
        return 'PENDING';
      case AppConstants.requestMatched:
        return 'MATCHED';
      case AppConstants.requestPaid:
        return 'PAID';
      case AppConstants.requestDelivered:
        return 'DELIVERED';
      default:
        return 'UNKNOWN';
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: AppTheme.whiteCard(),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppTheme.glassSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.glassBorder, width: 1),
                ),
                child: const Icon(
                  Icons.restaurant_rounded,
                  color: AppTheme.gold,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.foodType,
                      style: GoogleFonts.jost(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.darkText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      request.deliveryLocation,
                      style: AppTheme.labelStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      request.message,
                      style: AppTheme.bodyStyle.copyWith(fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (showStatus) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _statusLabel,
                    style: AppTheme.labelStyle.copyWith(
                      color: _statusColor,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  SKY BACKGROUND (wraps any screen with the themed gradient)
// ═══════════════════════════════════════════════════════════════════════════════
class SkyBackground extends StatelessWidget {
  final Widget child;
  final bool showClouds;

  const SkyBackground({super.key, required this.child, this.showClouds = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.skyGradient),
      child: Stack(
        children: [
          if (showClouds) ...[
            _cloudShape(top: 40, left: -30, scale: 1.3),
            _cloudShape(top: 120, right: -20, scale: 0.8),
            _cloudShape(top: 220, left: 60, scale: 1.0),
          ],
          child,
        ],
      ),
    );
  }

  Widget _cloudShape(
      {double? top, double? left, double? right, double scale = 1.0}) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      child: Opacity(
        opacity: 0.08,
        child: Transform.scale(
          scale: scale,
          child: Container(
            width: 120,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.white,
              borderRadius: BorderRadius.circular(48),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  SHIMMER LOADING CARD
// ═══════════════════════════════════════════════════════════════════════════════
class ShimmerCard extends StatelessWidget {
  final double height;
  final double? width;
  final double radius;

  const ShimmerCard({
    super.key,
    this.height = 80,
    this.width,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width ?? double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.navyLight,
        borderRadius: BorderRadius.circular(radius),
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(
        duration: 1200.ms, color: AppTheme.blueAccent.withValues(alpha: 0.3));
  }
}
