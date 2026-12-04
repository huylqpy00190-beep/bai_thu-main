import 'package:flutter/material.dart';
import '../../core/app_theme.dart';

/// Chip hiển thị trạng thái hoặc nhãn đếm số lượng gọn đẹp, chống tràn chữ.
class AppStatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;
  final Color? borderColor;
  final IconData? icon;
  final bool showDot;

  const AppStatusChip({
    super.key,
    required this.label,
    required this.color,
    required this.backgroundColor,
    this.borderColor,
    this.icon,
    this.showDot = false,
  });

  factory AppStatusChip.fromStatus(
    StatusStyle style, {
    Key? key,
    IconData? icon,
    bool showDot = false,
  }) =>
      AppStatusChip(
        key: key,
        label: style.label,
        color: style.color,
        backgroundColor: style.background,
        icon: icon,
        showDot: showDot,
      );

  factory AppStatusChip.count(String label, {Key? key}) => AppStatusChip(
        key: key,
        label: label,
        color: AppColors.textSecondary,
        backgroundColor: AppColors.surfaceAlt,
        borderColor: AppColors.border,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md - 2,
        vertical: AppSpacing.xs - 1,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.pillAll,
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (showDot) ...<Widget>[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppSpacing.xs),
          ] else if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: AppSpacing.xs - 1),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.badge.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
