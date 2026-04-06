import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Modern button variations
class ModernButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final ModernButtonType type;
  final IconData? icon;
  final bool isLoading;
  final Size? size;

  const ModernButton({
    super.key,
    required this.text,
    this.onPressed,
    this.type = ModernButtonType.primary,
    this.icon,
    this.isLoading = false,
    this.size,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildLoadingButton();
    }

    switch (type) {
      case ModernButtonType.primary:
        return _buildPrimaryButton();
      case ModernButtonType.secondary:
        return _buildSecondaryButton();
      case ModernButtonType.text:
        return _buildTextButton();
      case ModernButtonType.icon:
        return _buildIconButton();
    }
  }

  Widget _buildPrimaryButton() {
    return Container(
      height: size?.height ?? 48,
      width: size?.width,
      decoration: BoxDecoration(
        gradient: AppColors.orangeYellowGradient,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryOrange.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white),
              const SizedBox(width: 8),
            ],
            Text(
              text,
              style: AppTextStyles.button.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecondaryButton() {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: size ?? const Size(double.infinity, 48),
        side: BorderSide(color: AppColors.primaryOrange, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.primaryOrange),
            const SizedBox(width: 8),
          ],
          Text(
            text,
            style: AppTextStyles.button.copyWith(color: AppColors.primaryOrange),
          ),
        ],
      ),
    );
  }

  Widget _buildTextButton() {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: size ?? const Size(double.infinity, 48),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.primaryOrange),
            const SizedBox(width: 8),
          ],
          Text(
            text,
            style: AppTextStyles.button.copyWith(color: AppColors.primaryOrange),
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton() {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon ?? Icons.add),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.neutral100,
        foregroundColor: AppColors.primaryOrange,
      ),
    );
  }

  Widget _buildLoadingButton() {
    return Container(
      height: size?.height ?? 48,
      width: size?.width ?? double.infinity,
      decoration: BoxDecoration(
        color: AppColors.neutral200,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(
        child: SizedBox(
          height: 24,
          width: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

enum ModernButtonType {
  primary,
  secondary,
  text,
  icon,
}
