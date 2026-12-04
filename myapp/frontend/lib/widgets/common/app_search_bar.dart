import 'package:flutter/material.dart';
import '../../core/app_theme.dart';

/// Ô tìm kiếm chuẩn hóa, tự co giãn theo màn hình nhỏ và có nút xóa nhanh.
class AppSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final double? maxWidth;

  const AppSearchBar({
    super.key,
    required this.controller,
    this.hintText = 'Tìm kiếm nhanh theo từ khóa...',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final field = ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (_, value, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        decoration: AppTheme.searchDecoration(
          hintText: hintText,
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Xóa từ khóa',
                  onPressed: () {
                    controller.clear();
                    onChanged?.call('');
                    onClear?.call();
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
        ),
      ),
    );

    if (maxWidth != null) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth!),
        child: field,
      );
    }
    return field;
  }
}
