import 'package:flutter/material.dart';
import '../../core/app_theme.dart';

/// Đầu trang dùng chung: Huy hiệu icon Indigo chuyển sắc tinh tế, thoáng rộng và sang trọng.
class AppPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final bool hideTitleOnMobile;

  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.hideTitleOnMobile = false,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = AppBreakpoints.isMobileWidth(width);

    if (isMobile && hideTitleOnMobile) {
      if ((subtitle == null || subtitle!.trim().isEmpty) && trailing == null) {
        return const SizedBox.shrink();
      }
      return SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            if (subtitle != null && subtitle!.trim().isNotEmpty)
              Text(subtitle!, style: AppTextStyles.caption),
            if (trailing != null) trailing!,
          ],
        ),
      );
    }

    final titleBlock = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Container(
            width: isMobile ? 42 : 46,
            height: isMobile ? 42 : 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[AppColors.navyDark, AppColors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: AppRadius.mdAll,
              boxShadow: AppShadows.sm,
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: isMobile ? 20 : 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md + 2),
        ],
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: AppTextStyles.pageTitleFor(width)),
              if (subtitle != null && subtitle!.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 3),
                Text(subtitle!, style: AppTextStyles.caption),
              ],
            ],
          ),
        ),
      ],
    );

    if (trailing == null) {
      return titleBlock;
    }

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: titleBlock,
          ),
          trailing!,
        ],
      ),
    );
  }
}
