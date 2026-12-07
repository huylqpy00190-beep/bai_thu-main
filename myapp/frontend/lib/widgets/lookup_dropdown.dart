import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class LookupDropdown extends StatelessWidget {
  final String label;
  final int? value;
  final List<Map<String, dynamic>> options;
  final String idKey;
  final String labelKey;
  final ValueChanged<int?> onChanged;
  final String? helperText;
  final bool allowNull;
  final String nullLabel;
  final IconData? prefixIcon;
  final FormFieldValidator<int?>? validator;
  final bool enabled;

  const LookupDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.idKey = 'id',
    this.labelKey = 'name',
    this.helperText,
    this.allowNull = false,
    this.nullLabel = 'Không chọn',
    this.prefixIcon,
    this.validator,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final parsedItems = <DropdownMenuItem<int?>>[];
    final selectedItemWidgets = <Widget>[];

    if (allowNull) {
      parsedItems.add(
        DropdownMenuItem<int?>(value: null, child: Text(nullLabel)),
      );
      selectedItemWidgets.add(
        Align(
          alignment: Alignment.centerLeft,
          child: Text(nullLabel, overflow: TextOverflow.ellipsis),
        ),
      );
    }

    final seenValues = <int>{};
    final selectableIds = <int>{};
    String? disabledCurrentParentName;

    for (final item in options) {
      final rawId = item[idKey] ?? item['id'];
      final parsedId = int.tryParse('$rawId');
      if (parsedId == null || !seenValues.add(parsedId)) continue;

      final isDisabled = item['_disabled'] == true;
      final isParentHeader = item['_is_parent_header'] == true;
      final isChild = item['_is_child'] == true;
      final itemText = '${item[labelKey] ?? ''}'.trim();
      final displayText = itemText.isEmpty ? '#$parsedId' : itemText;
      final selectedText =
          '${item['_selected_label'] ?? displayText}'.trim();

      if (isDisabled) {
        final realId = int.tryParse('${item['_real_id'] ?? ''}');
        if (value != null && realId == value) {
          disabledCurrentParentName = displayText;
        }
      } else {
        selectableIds.add(parsedId);
      }

      Widget menuChild;
      if (isParentHeader) {
        menuChild = Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: <Widget>[
              const Icon(
                Icons.folder_outlined,
                size: 17,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  displayText,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.border.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Text(
                  'Nhóm cha',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        );
      } else if (isChild) {
        final parentName = '${item['_parent_name'] ?? ''}'.trim();
        menuChild = Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Row(
            children: <Widget>[
              const Icon(
                Icons.subdirectory_arrow_right_rounded,
                size: 17,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  parentName.isEmpty
                      ? displayText
                      : '$displayText  ($parentName)',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        );
      } else {
        menuChild = Text(
          displayText,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        );
      }

      parsedItems.add(
        DropdownMenuItem<int?>(
          value: parsedId,
          enabled: !isDisabled,
          child: menuChild,
        ),
      );
      selectedItemWidgets.add(
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            selectedText.isEmpty ? displayText : selectedText,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    final safeValue =
        (value != null && selectableIds.contains(value)) ? value : null;

    String? resolvedHelper;
    if (disabledCurrentParentName != null) {
      resolvedHelper =
          '"$disabledCurrentParentName" là Nhóm cha đã có nhóm con — vui lòng chọn nhóm con bên dưới.';
    } else if (selectableIds.isEmpty && !allowNull) {
      resolvedHelper =
          'Chưa có dữ liệu tham chiếu để chọn – vui lòng tạo danh mục liên quan trước.';
    } else if (helperText != null && helperText!.trim().isNotEmpty) {
      resolvedHelper = helperText;
    }

    return DropdownButtonFormField<int?>(
      initialValue: safeValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        helperText: resolvedHelper,
        helperMaxLines: 2,
        prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
      ),
      items: parsedItems,
      selectedItemBuilder: (_) => selectedItemWidgets,
      validator: validator,
      onChanged: enabled ? onChanged : null,
    );
  }
}
