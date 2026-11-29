import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_spacing.dart';

enum AppButtonVariant { primary, outlined, danger, tonal }

/// Tombol pill konsisten sesuai Figma (`radius: 40`, tinggi `52` atau `40` untuk compact).
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool isCompact;
  final bool expand;
  final IconData? icon;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.isCompact = false,
    this.expand = true,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final height = isCompact ? 40.0 : 52.0;
    final horizontalPadding = isCompact ? 16.0 : 22.0;
    final fontSize = isCompact ? 14.0 : 15.0;

    final effectiveOnPressed = isLoading ? null : onPressed;

    final child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: _foregroundColor,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: isCompact ? 18 : 20),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
    );

    Widget button;
    switch (variant) {
      case AppButtonVariant.primary:
        button = FilledButton(
          onPressed: effectiveOnPressed,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: Size(expand ? double.infinity : 0, height),
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            shape: shape,
            elevation: 0,
          ),
          child: child,
        );
      case AppButtonVariant.outlined:
        button = OutlinedButton(
          onPressed: effectiveOnPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary, width: 1.3),
            minimumSize: Size(expand ? double.infinity : 0, height),
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            shape: shape,
          ),
          child: child,
        );
      case AppButtonVariant.danger:
        button = FilledButton(
          onPressed: effectiveOnPressed,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
            minimumSize: Size(expand ? double.infinity : 0, height),
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            shape: shape,
            elevation: 0,
          ),
          child: child,
        );
      case AppButtonVariant.tonal:
        button = FilledButton.tonal(
          onPressed: effectiveOnPressed,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryLight,
            foregroundColor: AppColors.primaryDark,
            minimumSize: Size(expand ? double.infinity : 0, height),
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            shape: shape,
            elevation: 0,
          ),
          child: child,
        );
    }

    return SizedBox(
      height: height,
      width: expand ? double.infinity : null,
      child: button,
    );
  }

  Color get _foregroundColor {
    return switch (variant) {
      AppButtonVariant.primary || AppButtonVariant.danger => Colors.white,
      AppButtonVariant.outlined => AppColors.primary,
      AppButtonVariant.tonal => AppColors.primaryDark,
    };
  }
}

