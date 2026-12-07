import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'category_tree.dart';

class ItemNoteHelper {
  static const List<String> _defaultDrinkNotes = <String>[
    'Ít đá',
    'Không đá',
    'Ít đường',
    '50% đường',
    'Đóng gói mang về',
  ];

  static const List<String> _defaultFoodNotes = <String>[
    'Ít cay',
    'Không hành',
    'Để riêng nước sốt',
    'Mang lên trước',
    'Đóng gói mang về',
  ];

  static bool _isTruthy(Object? raw) {
    if (raw == null) return true;
    if (raw is bool) return raw;
    final s = '$raw'.trim().toLowerCase();
    return s != '0' && s != 'false';
  }

  static String resolveProductFoodType(
    Map<String, dynamic> product,
    List<Map<String, dynamic>> categories,
  ) {
    final direct = '${product['food_type'] ?? ''}'.trim().toUpperCase();
    if (direct == 'FOOD' || direct == 'DRINK' || direct == 'OTHER') {
      return direct;
    }
    final cid = int.tryParse('${product['category_id'] ?? ''}');
    if (cid != null) {
      for (final c in categories) {
        if (CategoryTree.idOf(c) == cid) {
          final cf = '${c['food_type'] ?? ''}'.trim().toUpperCase();
          if (cf.isNotEmpty) return cf;
        }
      }
    }
    return 'FOOD';
  }

  /// Lọc danh sách ghi chú nhanh phù hợp với đúng món ăn / đồ uống / nhóm hàng đang chọn.
  static List<String> suggestionsForProduct({
    required Map<String, dynamic> product,
    required List<Map<String, dynamic>> allItemNotes,
    required List<Map<String, dynamic>> categories,
  }) {
    final foodType = resolveProductFoodType(product, categories);
    final prodCatId = int.tryParse('${product['category_id'] ?? ''}');
    final prodParentCatId =
        int.tryParse('${product['parent_category_id'] ?? ''}');

    final activeNotes = allItemNotes.where((n) {
      if (!_isTruthy(n['is_active'])) return false;
      final content = '${n['content'] ?? ''}'.trim();
      return content.isNotEmpty;
    }).toList();

    if (activeNotes.isEmpty) {
      return foodType == 'DRINK' ? _defaultDrinkNotes : _defaultFoodNotes;
    }

    final matched = <String>[];
    final seenLower = <String>{};

    for (final n in activeNotes) {
      final content = '${n['content'] ?? ''}'.trim();
      final noteCatId = int.tryParse('${n['category_id'] ?? ''}');
      if (noteCatId != null && noteCatId > 0) {
        final allowedIds = CategoryTree.matchingCategoryIds(
          categories,
          noteCatId,
        );
        final catMatched =
            (prodCatId != null && allowedIds.contains(prodCatId)) ||
            (prodParentCatId != null && prodParentCatId == noteCatId);
        if (!catMatched) continue;
      }

      final applyTo = '${n['apply_to'] ?? 'ALL'}'.trim().toUpperCase();
      if (applyTo != 'ALL' && applyTo.isNotEmpty && applyTo != foodType) {
        continue;
      }

      if (seenLower.add(content.toLowerCase())) {
        matched.add(content);
      }
    }

    return matched;
  }
}

Future<String?> showSmartItemNoteDialog(
  BuildContext context, {
  required String itemName,
  required String initialNote,
  required List<String> suggestions,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _SmartItemNoteDialog(
      itemName: itemName,
      initialNote: initialNote,
      suggestions: suggestions,
    ),
  );
}

class _SmartItemNoteDialog extends StatefulWidget {
  final String itemName;
  final String initialNote;
  final List<String> suggestions;

  const _SmartItemNoteDialog({
    required this.itemName,
    required this.initialNote,
    required this.suggestions,
  });

  @override
  State<_SmartItemNoteDialog> createState() => _SmartItemNoteDialogState();
}

class _SmartItemNoteDialogState extends State<_SmartItemNoteDialog> {
  late final TextEditingController _ctrl;
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  List<String> _currentTokens() {
    return _ctrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  bool _isTokenSelected(String label) {
    final target = label.trim().toLowerCase();
    return _currentTokens().any((t) => t.toLowerCase() == target);
  }

  void _toggleSuggestion(String label) {
    final tokens = _currentTokens();
    final idx = tokens.indexWhere(
      (t) => t.toLowerCase() == label.trim().toLowerCase(),
    );
    if (idx >= 0) {
      tokens.removeAt(idx);
    } else {
      tokens.add(label.trim());
    }
    setState(() {
      _ctrl.text = tokens.join(', ');
      _ctrl.selection = TextSelection.fromPosition(
        TextPosition(offset: _ctrl.text.length),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final maxH =
        (media.size.height -
                media.viewInsets.bottom -
                media.padding.top -
                media.padding.bottom -
                24)
            .clamp(220.0, media.size.height * 0.9);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 460, maxHeight: maxH),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.sticky_note_2_outlined,
                      color: AppColors.primaryDark,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Ghi chú món: ${widget.itemName}',
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Chạm chọn nhiều khẩu vị cùng lúc hoặc nhập thêm bên dưới',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: Scrollbar(
                  controller: _scrollCtrl,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _scrollCtrl,
                    primary: false,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        if (widget.suggestions.isNotEmpty) ...<Widget>[
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              for (final s in widget.suggestions)
                                Builder(
                                  builder: (_) {
                                    final selected = _isTokenSelected(s);
                                    return FilterChip(
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      label: Text(s),
                                      selected: selected,
                                      selectedColor: AppColors.primarySoft,
                                      checkmarkColor: AppColors.primaryDark,
                                      labelStyle: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: selected
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: selected
                                            ? AppColors.primaryDark
                                            : AppColors.textPrimary,
                                      ),
                                      side: BorderSide(
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.border,
                                      ),
                                      onSelected: (_) => _toggleSuggestion(s),
                                    );
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextField(
                          controller: _ctrl,
                          maxLength: 200,
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (val) {
                            FocusScope.of(context).unfocus();
                            Navigator.of(context).pop(val.trim());
                          },
                          decoration: InputDecoration(
                            labelText: 'Nội dung dặn bếp / pha chế',
                            hintText: 'Ví dụ: Ít đá, ít đường, thêm muỗng...',
                            prefixIcon: const Icon(Icons.edit_note_rounded),
                            suffixIcon: _ctrl.text.trim().isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Xóa trắng ghi chú',
                                    onPressed: () =>
                                        setState(() => _ctrl.clear()),
                                    icon: const Icon(
                                      Icons.clear_rounded,
                                      size: 18,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton(
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      Navigator.of(context).pop();
                    },
                    child: const Text('Hủy'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      Navigator.of(context).pop(_ctrl.text.trim());
                    },
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Lưu ghi chú'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
