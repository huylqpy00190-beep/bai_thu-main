import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import 'app_buttons.dart';

/// Trạng thái không có dữ liệu, tự cuộn an toàn khi bàn phím ảo mở trên điện thoại.
class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final bool secondaryAction;

  const AppEmptyState({
    super.key,
    this.icon = Icons.inbox_outlined,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.secondaryAction = false,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primary, size: 30),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.sectionTitle,
              ),
              if (subtitle != null && subtitle!.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySecondary,
                ),
              ],
              if (actionLabel != null && onAction != null) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                if (secondaryAction)
                  AppSecondaryButton(
                    label: actionLabel!,
                    icon: actionIcon,
                    onPressed: onAction,
                  )
                else
                  AppPrimaryButton(
                    label: actionLabel!,
                    icon: actionIcon ?? Icons.add_rounded,
                    onPressed: onAction,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Trạng thái đang tải thống nhất (dạng vòng xoay toàn khối hoặc thanh tiến trình).
class AppLoading extends StatelessWidget {
  final String? message;
  final bool linear;
  final double? minHeight;

  const AppLoading({
    super.key,
    this.message,
    this.linear = false,
    this.minHeight,
  });

  @override
  Widget build(BuildContext context) {
    if (linear) {
      return const LinearProgressIndicator(minHeight: 3);
    }
    final content = Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const CircularProgressIndicator(),
            if (message != null && message!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySecondary,
              ),
            ],
          ],
        ),
      ),
    );
    if (minHeight != null) {
      return SizedBox(height: minHeight, child: content);
    }
    return content;
  }
}

/// Hiển thị trạng thái lỗi (dạng banner gọn hoặc dạng thẻ toàn màn hình) có nút Thử lại.
class AppErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final bool compact;

  const AppErrorState({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Thử lại',
    this.compact = true,
  });

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: AppColors.dangerBg,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.danger,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.danger,
                  fontSize: 13.5,
                ),
              ),
            ),
            if (onRetry != null) ...<Widget>[
              const SizedBox(width: AppSpacing.sm),
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                child: Text(retryLabel),
              ),
            ],
          ],
        ),
      );
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      color: AppColors.dangerBg,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.wifi_off_rounded,
                      size: 30,
                      color: AppColors.danger,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium,
                  ),
                  if (onRetry != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.lg),
                    AppPrimaryButton(
                      label: retryLabel,
                      icon: Icons.refresh_rounded,
                      onPressed: onRetry,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
