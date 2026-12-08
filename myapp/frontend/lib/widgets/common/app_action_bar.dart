import 'package:flutter/material.dart';
import '../../core/app_i18n.dart';
import '../../core/app_theme.dart';
import 'app_buttons.dart';
import 'app_search_bar.dart';
import 'app_status_chip.dart';

/// Thanh công cụ dùng chung: Tìm kiếm, đếm bản ghi, bộ lọc chip, Làm mới và Thêm mới.
/// Tự thích ứng gọn trên điện thoại (không tràn ngang, vùng chạm >= 44px).
class AppActionBar extends StatelessWidget {
  final TextEditingController? searchController;
  final String searchHint;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final String? countLabel;
  final VoidCallback? onRefresh;
  final bool refreshing;
  final VoidCallback? onAdd;
  final String addLabel;
  final IconData addIcon;
  final List<Widget> filters;
  final List<Widget> extraActions;

  const AppActionBar({
    super.key,
    this.searchController,
    this.searchHint = 'Tìm kiếm nhanh theo từ khóa...',
    this.onSearchChanged,
    this.onSearchSubmitted,
    this.countLabel,
    this.onRefresh,
    this.refreshing = false,
    this.onAdd,
    this.addLabel = 'Thêm mới',
    this.addIcon = Icons.add_rounded,
    this.filters = const <Widget>[],
    this.extraActions = const <Widget>[],
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);

    final List<Widget> actionButtons = <Widget>[
      if (onRefresh != null)
        AppSecondaryButton(
          label: td('Làm mới'),
          icon: Icons.refresh_rounded,
          onPressed: refreshing ? null : onRefresh,
          minHeight: AppSpacing.minTouchTarget,
        ),
      ...extraActions,
      if (onAdd != null)
        AppPrimaryButton(
          label: td(addLabel),
          icon: addIcon,
          onPressed: onAdd,
          minHeight: AppSpacing.minTouchTarget,
        ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md + 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (isMobile) ...<Widget>[
              if (searchController != null) ...<Widget>[
                AppSearchBar(
                  controller: searchController!,
                  hintText: searchHint,
                  onChanged: onSearchChanged,
                  onSubmitted: onSearchSubmitted,
                ),
                const SizedBox(height: AppSpacing.sm + 2),
              ],
              if (countLabel != null || actionButtons.isNotEmpty)
                Wrap(
                  spacing: AppSpacing.sm + 2,
                  runSpacing: AppSpacing.sm + 2,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (countLabel != null) AppStatusChip.count(countLabel!),
                    if (actionButtons.isNotEmpty)
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: actionButtons,
                      ),
                  ],
                ),
            ] else
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.sm + 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      if (searchController != null)
                        AppSearchBar(
                          controller: searchController!,
                          hintText: searchHint,
                          onChanged: onSearchChanged,
                          onSubmitted: onSearchSubmitted,
                          maxWidth: 320,
                        ),
                      if (countLabel != null) AppStatusChip.count(countLabel!),
                    ],
                  ),
                  if (actionButtons.isNotEmpty)
                    Wrap(
                      spacing: AppSpacing.sm + 2,
                      runSpacing: AppSpacing.sm + 2,
                      children: actionButtons,
                    ),
                ],
              ),
            if (filters.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: filters,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
