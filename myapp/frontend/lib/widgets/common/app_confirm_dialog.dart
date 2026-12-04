import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import 'app_buttons.dart';

/// Hộp thoại xác nhận thao tác chuẩn Design System, chống tràn nút trên màn hình nhỏ.
class AppConfirmDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final bool isDanger;
  final IconData? icon;

  const AppConfirmDialog({
    super.key,
    required this.title,
    this.message = 'Bạn có chắc muốn thực hiện thao tác này?',
    this.confirmLabel = 'Xác nhận',
    this.cancelLabel = 'Hủy',
    this.isDanger = false,
    this.icon,
  });

  static Future<bool> show(
    BuildContext context, {
    required String title,
    String message = 'Bạn có chắc muốn thực hiện thao tác này?',
    String confirmLabel = 'Xác nhận',
    String cancelLabel = 'Hủy',
    bool isDanger = false,
    IconData? icon,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        isDanger: isDanger,
        icon: icon,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = isDanger ? AppColors.danger : AppColors.primary;
    final accentBg = isDanger ? AppColors.dangerBg : AppColors.primarySoft;
    final resolvedIcon = icon ??
        (isDanger ? Icons.warning_amber_rounded : Icons.help_outline_rounded);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xxl,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: AppSpacing.dialogPadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accentBg,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Icon(resolvedIcon, color: accentColor, size: 24),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(title, style: AppTextStyles.sectionTitle),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(message, style: AppTextStyles.bodySecondary),
              const SizedBox(height: AppSpacing.xxl),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: AppSpacing.sm + 2,
                  runSpacing: AppSpacing.sm + 2,
                  alignment: WrapAlignment.end,
                  children: <Widget>[
                    AppSecondaryButton(
                      label: cancelLabel,
                      minHeight: AppSpacing.minTouchTarget,
                      onPressed: () {
                        FocusScope.of(context).unfocus();
                        Navigator.of(context).pop(false);
                      },
                    ),
                    AppPrimaryButton(
                      label: confirmLabel,
                      icon: isDanger
                          ? Icons.check_circle_outline_rounded
                          : Icons.check_rounded,
                      isDanger: isDanger,
                      minHeight: AppSpacing.minTouchTarget,
                      onPressed: () {
                        FocusScope.of(context).unfocus();
                        Navigator.of(context).pop(true);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
