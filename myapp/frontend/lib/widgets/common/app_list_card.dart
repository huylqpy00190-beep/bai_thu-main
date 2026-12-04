import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import 'app_buttons.dart';

/// Một dòng thông tin nhãn – giá trị bên trong [AppListCard].
class AppListCardField {
  final String label;
  final Widget value;

  const AppListCardField({required this.label, required this.value});
}

/// Thẻ hiển thị dữ liệu dạng danh sách dọc tối ưu cho điện thoại (0 kéo ngang).
class AppListCard extends StatelessWidget {
  final Widget title;
  final Widget? leading;
  final Widget? trailing;
  final Widget? subtitle;
  final List<Widget> badges;
  final List<AppListCardField> fields;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final String editLabel;
  final String deleteLabel;
  final Widget? footer;

  const AppListCard({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
    this.subtitle,
    this.badges = const <Widget>[],
    this.fields = const <AppListCardField>[],
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.editLabel = 'Chỉnh sửa',
    this.deleteLabel = 'Xóa',
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final hasDefaultActions = onEdit != null || onDelete != null;

    final content = Padding(
      padding: AppSpacing.cardPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (leading != null) ...<Widget>[
                leading!,
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    DefaultTextStyle.merge(
                      style: AppTextStyles.cardTitle,
                      child: title,
                    ),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: 2),
                      DefaultTextStyle.merge(
                        style: AppTextStyles.caption,
                        child: subtitle!,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                trailing!,
              ],
            ],
          ),
          if (badges.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm + 2),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: badges,
            ),
          ],
          if (fields.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < fields.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: AppSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 132),
                    child: Text(
                      fields[i].label,
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: DefaultTextStyle.merge(
                        textAlign: TextAlign.end,
                        style: AppTextStyles.bodyMedium,
                        child: fields[i].value,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
          if (footer != null) ...<Widget>[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
              child: Divider(height: 1),
            ),
            footer!,
          ] else if (hasDefaultActions) ...<Widget>[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
              child: Divider(height: 1),
            ),
            Row(
              children: <Widget>[
                if (onEdit != null)
                  Expanded(
                    child: AppSecondaryButton(
                      label: editLabel,
                      icon: Icons.edit_outlined,
                      foregroundColor: AppColors.info,
                      minHeight: AppSpacing.minTouchTarget,
                      onPressed: onEdit,
                    ),
                  ),
                if (onEdit != null && onDelete != null)
                  const SizedBox(width: AppSpacing.sm + 2),
                if (onDelete != null)
                  Expanded(
                    child: AppSecondaryButton(
                      label: deleteLabel,
                      icon: Icons.delete_outline_rounded,
                      foregroundColor: AppColors.danger,
                      minHeight: AppSpacing.minTouchTarget,
                      onPressed: onDelete,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              borderRadius: AppRadius.lgAll,
              child: content,
            ),
    );
  }
}
