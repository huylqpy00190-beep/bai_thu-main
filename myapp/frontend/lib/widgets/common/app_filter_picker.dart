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
/// - Trên máy tính/tablet: tự động xuống dòng (Wrap) để không bị cắt khuất mục ở rìa phải,
///   kèm chế độ Mở rộng / Thu gọn và hộp thoại chọn nhanh khi danh sách rất dài.
class AppFilterPicker<T> extends StatefulWidget {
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

  @override
  State<AppFilterPicker<T>> createState() => _AppFilterPickerState<T>();
}

class _AppFilterPickerState<T> extends State<AppFilterPicker<T>> {
  bool _expanded = false;
  final ScrollController _wrapScrollCtrl = ScrollController();

  @override
  void dispose() {
    _wrapScrollCtrl.dispose();
    super.dispose();
  }

  AppFilterOption<T>? get _selectedOption {
    for (final opt in widget.options) {
      if (opt.value == widget.value) return opt;
    }
    return widget.options.isEmpty ? null : widget.options.first;
  }

  Future<void> _openSheet(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final options = widget.options;
    final pickedIndex = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetCtx) {
        final maxHeight = MediaQuery.sizeOf(sheetCtx).height * 0.72;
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
                          '${widget.title} (${options.length})',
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
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xxs),
                    itemBuilder: (_, idx) {
                      final opt = options[idx];
                      final isSelected = opt.value == widget.value;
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
      if (selectedVal != widget.value) {
        widget.onChanged(selectedVal);
      }
    }
  }

  Widget _buildChip(AppFilterOption<T> opt) {
    final isSelected = opt.value == widget.value;
    return ChoiceChip(
      avatar: opt.icon != null
          ? Icon(
              opt.icon,
              size: 16,
              color:
                  isSelected ? AppColors.textOnPrimary : AppColors.primary,
            )
          : null,
      label: Text(opt.label),
      selected: isSelected,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.border,
      ),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
      labelStyle: TextStyle(
        color:
            isSelected ? AppColors.textOnPrimary : AppColors.textPrimary,
        fontSize: 12.5,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
      ),
      onSelected: (_) => widget.onChanged(opt.value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final options = widget.options;

    if (isMobile) {
      final current = _selectedOption;
      final displayLabel = current == null
          ? widget.title
          : (widget.prefixLabel != null && widget.prefixLabel!.isNotEmpty
              ? '${widget.prefixLabel}: ${current.label}'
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
            mainAxisSize:
                widget.fullWidthMobile ? MainAxisSize.max : MainAxisSize.min,
            children: <Widget>[
              Icon(
                current?.icon ?? widget.icon,
                size: 18,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: AppSpacing.sm),
              if (widget.fullWidthMobile)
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

      return widget.fullWidthMobile
          ? SizedBox(width: double.infinity, child: button)
          : button;
    }

    const int previewCap = 10;
    final bool canCollapse =
        widget.scrollableDesktop && options.length > previewCap;

    final List<AppFilterOption<T>> displayedOptions;
    if (canCollapse && !_expanded) {
      final topSlice = options.take(previewCap - 1).toList();
      final selectedOpt = _selectedOption;
      if (selectedOpt != null &&
          !topSlice.any((o) => o.value == selectedOpt.value)) {
        topSlice.add(selectedOpt);
      }
      displayedOptions = topSlice;
    } else {
      displayedOptions = options;
    }

    final int hiddenCount = options.length - displayedOptions.length;

    final wrapWidget = Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        for (final opt in displayedOptions) _buildChip(opt),
        if (canCollapse && hiddenCount > 0)
          ActionChip(
            avatar: const Icon(
              Icons.unfold_more_rounded,
              size: 16,
              color: AppColors.primaryDark,
            ),
            label: Text('+$hiddenCount mục khác'),
            backgroundColor: AppColors.primarySoft,
            side: BorderSide(
              color: AppColors.primary.withValues(alpha: 0.35),
            ),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
            labelStyle: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
            onPressed: () => setState(() => _expanded = true),
          ),
        if (canCollapse && _expanded) ...<Widget>[
          ActionChip(
            avatar: const Icon(
              Icons.unfold_less_rounded,
              size: 16,
              color: AppColors.textSecondary,
            ),
            label: const Text('Thu gọn'),
            backgroundColor: AppColors.surfaceAlt,
            side: const BorderSide(color: AppColors.border),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
            labelStyle: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
            onPressed: () => setState(() => _expanded = false),
          ),
          ActionChip(
            avatar: const Icon(
              Icons.list_alt_rounded,
              size: 16,
              color: AppColors.primaryDark,
            ),
            label: Text('Danh sách (${options.length})'),
            backgroundColor: AppColors.surface,
            side: BorderSide(
              color: AppColors.primary.withValues(alpha: 0.4),
            ),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
            labelStyle: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
            onPressed: () => _openSheet(context),
          ),
        ],
      ],
    );

    if (canCollapse && _expanded && options.length > 16) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 168),
        child: Scrollbar(
          controller: _wrapScrollCtrl,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _wrapScrollCtrl,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: wrapWidget,
            ),
          ),
        ),
      );
    }

    return wrapWidget;
  }
}
