import 'package:flutter/material.dart';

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
  });

  @override
  Widget build(BuildContext context) {
    final parsedItems = <DropdownMenuItem<int?>>[
      if (allowNull)
        DropdownMenuItem<int?>(value: null, child: Text(nullLabel)),
    ];

    final validIds = <int>{};
    for (final item in options) {
      final rawId = item[idKey] ?? item['id'];
      final parsedId = int.tryParse('$rawId');
      if (parsedId == null || !validIds.add(parsedId)) continue;
      final itemText = '${item[labelKey] ?? ''}'.trim();
      parsedItems.add(
        DropdownMenuItem<int?>(
          value: parsedId,
          child: Text(
            itemText.isEmpty ? '#$parsedId' : '$itemText (#$parsedId)',
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    final safeValue =
        (value != null && validIds.contains(value)) ? value : null;
    final resolvedHelper = validIds.isEmpty && !allowNull
        ? 'Chưa có dữ liệu tham chiếu để chọn – vui lòng tạo danh mục liên quan trước.'
        : ((helperText != null && helperText!.trim().isNotEmpty)
              ? helperText
              : null);

    return DropdownButtonFormField<int?>(
      initialValue: safeValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        helperText: resolvedHelper,
        prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
      ),
      items: parsedItems,
      validator: validator,
      onChanged: onChanged,
    );
  }
}
