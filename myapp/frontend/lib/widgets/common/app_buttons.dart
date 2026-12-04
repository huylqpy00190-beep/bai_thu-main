import 'package:flutter/material.dart';
import '../../core/app_theme.dart';

/// Nút hành động chính chuẩn Design System (vùng chạm >= 44px).
class AppPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final bool isDanger;
  final bool fullWidth;
  final double? minHeight;

  const AppPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.loading = false,
    this.isDanger = false,
    this.fullWidth = false,
    this.minHeight,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveHeight = minHeight ??
        (fullWidth ? AppSpacing.primaryCtaHeight : AppSpacing.buttonHeight);
    final baseStyle =
        isDanger ? AppButtonStyles.danger : AppButtonStyles.filledPrimary;
    final style = baseStyle.copyWith(
      minimumSize: WidgetStatePropertyAll<Size>(
        Size(fullWidth ? double.infinity : AppSpacing.minTouchTarget, effectiveHeight),
      ),
    );

    final Widget contentLabel = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    final VoidCallback? handler = loading ? null : onPressed;

    final Widget button = (icon != null || loading)
        ? FilledButton.icon(
            style: style,
            onPressed: handler,
            icon: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.textOnPrimary,
                    ),
                  )
                : Icon(icon, size: 19),
            label: contentLabel,
          )
        : FilledButton(
            style: style,
            onPressed: handler,
            child: contentLabel,
          );

    if (fullWidth) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}

/// Nút hành động phụ (Outlined) chuẩn Design System (vùng chạm >= 44px).
class AppSecondaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final Color? foregroundColor;
  final Color? borderColor;
  final bool fullWidth;
  final double? minHeight;

  const AppSecondaryButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.loading = false,
    this.foregroundColor,
    this.borderColor,
    this.fullWidth = false,
    this.minHeight,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveHeight = minHeight ?? AppSpacing.buttonHeight;
    final fg = foregroundColor ?? AppColors.textPrimary;
    final border = borderColor ??
        (foregroundColor != null
            ? foregroundColor!.withValues(alpha: 0.35)
            : AppColors.border);

    final style = AppButtonStyles.secondary.copyWith(
      foregroundColor: WidgetStatePropertyAll<Color>(fg),
      side: WidgetStatePropertyAll<BorderSide>(BorderSide(color: border)),
      minimumSize: WidgetStatePropertyAll<Size>(
        Size(fullWidth ? double.infinity : AppSpacing.minTouchTarget, effectiveHeight),
      ),
    );

    final Widget contentLabel = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    final VoidCallback? handler = loading ? null : onPressed;

    final Widget button = (icon != null || loading)
        ? OutlinedButton.icon(
            style: style,
            onPressed: handler,
            icon: loading
                ? SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                  )
                : Icon(icon, size: 18),
            label: contentLabel,
          )
        : OutlinedButton(
            style: style,
            onPressed: handler,
            child: contentLabel,
          );

    if (fullWidth) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}
