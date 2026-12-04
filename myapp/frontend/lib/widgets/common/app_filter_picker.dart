import 'package:flutter/material.dart';
import '../../core/app_theme.dart';

class AppFilterOption<T> {
  final T value;
  final String label;
  final IconData? icon;

  const AppFilterOption({
    required this.value,
    required this.label,
    this.icon,
  });
}

/// Bộ lọc đa năng:
/// - Trên điện thoại: gộp thành 1 nút duy nhất, chạm vào mở BottomSheet cho chọn.
/// - Trên máy tính/tablet: giữ nguyên dải ChoiceChip trực quan.
class AppFilterPicker<T> extends StatelessWidget {
  final String title;
  final String? prefixLabel;
  final T value;
  final List<AppFilterOption<T>> options;
  final ValueChanged<T> onChanged;
  final IconData icon;
  final bool scrollableDesktop;
  final bool fullWidthMobile;

  const AppFilterPicker({
    super.key,
    required this.title,
    this.prefixLabel,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon = Icons.tune_rounded,
    this.scrollableDesktop = false,
    this.fullWidthMobile = true,
  });

  AppFilterOption<T>? get _selectedOption {
    for (final opt in options) {
      if (opt.value == value) return opt;
    }
    return options.isEmpty ? null : options.first;
  }

  Future<void> _openSheet(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final pickedIndex = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetCtx) {
        final maxHeight = MediaQuery.sizeOf(sheetCtx).height * 0.65;
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: AppSpacing.sm + 2),
                    width: 40,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: AppColors.border,
                      borderRadius: AppRadius.pillAll,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg - 4,
                    AppSpacing.md,
                    AppSpacing.sm + 4,
                    AppSpacing.sm + 2,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          title,
                          style: AppTextStyles.sectionTitle.copyWith(
                            fontSize: 16.5,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Đóng',
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                      horizontal: AppSpacing.md - 4,
                    ),
                    itemCount: options.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.xxs),
                    itemBuilder: (_, idx) {
                      final opt = options[idx];
                      final isSelected = opt.value == value;
                      return ListTile(
                        minTileHeight: 48,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.mdAll,
                        ),
                        tileColor:
                            isSelected ? AppColors.primarySoft : null,
                        leading: opt.icon != null
                            ? Icon(
                                opt.icon,
                                size: 20,
                                color: isSelected
                                    ? AppColors.primaryDark
                                    : AppColors.textSecondary,
                              )
                            : null,
                        title: Text(
                          opt.label,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSelected
                                ? AppColors.primaryDark
                                : AppColors.textPrimary,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primary,
                                size: 22,
                              )
                            : null,
                        onTap: () => Navigator.of(sheetCtx).pop(idx),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (pickedIndex != null &&
        pickedIndex >= 0 &&
        pickedIndex < options.length) {
      final selectedVal = options[pickedIndex].value;
      if (selectedVal != value) {
        onChanged(selectedVal);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);

    if (isMobile) {
      final current = _selectedOption;
      final displayLabel = current == null
          ? title
          : (prefixLabel != null && prefixLabel!.isNotEmpty
              ? '$prefixLabel: ${current.label}'
              : current.label);

      final button = InkWell(
        borderRadius: AppRadius.mdAll,
        onTap: options.isEmpty ? null : () => _openSheet(context),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 2,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.35),
            ),
            boxShadow: AppShadows.sm,
          ),
          child: Row(
            mainAxisSize: fullWidthMobile ? MainAxisSize.max : MainAxisSize.min,
            children: <Widget>[
              Icon(
                current?.icon ?? icon,
                size: 18,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: AppSpacing.sm),
              if (fullWidthMobile)
                Expanded(
                  child: Text(
                    displayLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                Flexible(
                  child: Text(
                    displayLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: AppColors.primaryDark,
              ),
            ],
          ),
        ),
      );

      return fullWidthMobile
          ? SizedBox(width: double.infinity, child: button)
          : button;
    }

    final chips = <Widget>[
      for (final opt in options)
        ChoiceChip(
          avatar: opt.icon != null
              ? Icon(
                  opt.icon,
                  size: 16,
                  color: opt.value == value
                      ? AppColors.textOnPrimary
                      : AppColors.primary,
                )
              : null,
          label: Text(opt.label),
          selected: opt.value == value,
          showCheckmark: false,
          selectedColor: AppColors.primary,
          backgroundColor: AppColors.surface,
          side: BorderSide(
            color: opt.value == value ? AppColors.primary : AppColors.border,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
          labelStyle: TextStyle(
            color: opt.value == value
                ? AppColors.textOnPrimary
                : AppColors.textPrimary,
            fontSize: 12.5,
            fontWeight: opt.value == value ? FontWeight.w700 : FontWeight.w600,
          ),
          onSelected: (_) => onChanged(opt.value),
        ),
    ];

    if (scrollableDesktop) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: <Widget>[
            for (var i = 0; i < chips.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              chips[i],
            ],
          ],
        ),
      );
    }

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: chips,
    );
  }
}
