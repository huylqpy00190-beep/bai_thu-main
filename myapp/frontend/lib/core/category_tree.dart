class CategoryTree {
  static int? idOf(Map<String, dynamic> cat) {
    return int.tryParse('${cat['id'] ?? cat['category_id'] ?? ''}');
  }

  static int? parentIdOf(Map<String, dynamic> cat) {
    final raw = cat['parent_id'];
    if (raw == null || '$raw'.trim().isEmpty) return null;
    final parsed = int.tryParse('$raw');
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  static String nameOf(Map<String, dynamic> cat) {
    return '${cat['category_name'] ?? cat['name'] ?? ''}'.trim();
  }

  static Set<int> parentIdsWithChildren(
    List<Map<String, dynamic>> categories,
  ) {
    final validIds = <int>{
      for (final c in categories)
        if (idOf(c) != null) idOf(c)!,
    };
    final result = <int>{};
    for (final c in categories) {
      final pid = parentIdOf(c);
      if (pid != null && validIds.contains(pid)) {
        result.add(pid);
      }
    }
    return result;
  }

  static bool hasChildren(
    List<Map<String, dynamic>> categories,
    int? categoryId,
  ) {
    if (categoryId == null) return false;
    return parentIdsWithChildren(categories).contains(categoryId);
  }

  static List<Map<String, dynamic>> rootCategories(
    List<Map<String, dynamic>> categories,
  ) {
    final validIds = <int>{
      for (final c in categories)
        if (idOf(c) != null) idOf(c)!,
    };
    return categories.where((c) {
      final pid = parentIdOf(c);
      return pid == null || !validIds.contains(pid);
    }).toList();
  }

  static List<Map<String, dynamic>> childrenOf(
    List<Map<String, dynamic>> categories,
    int parentId,
  ) {
    return categories.where((c) => parentIdOf(c) == parentId).toList();
  }

  /// Sắp xếp danh sách nhóm hàng theo đúng cây phân cấp: Nhóm cha -> các Nhóm con ngay bên dưới.
  static List<Map<String, dynamic>> sortTreeOrder(
    List<Map<String, dynamic>> categories,
  ) {
    final roots = rootCategories(categories);
    final ordered = <Map<String, dynamic>>[];
    final visited = <int>{};

    for (final root in roots) {
      final rid = idOf(root);
      if (rid == null || !visited.add(rid)) continue;
      ordered.add(root);
      for (final child in childrenOf(categories, rid)) {
        final cid = idOf(child);
        if (cid != null && visited.add(cid)) {
          ordered.add(child);
        }
      }
    }
    for (final c in categories) {
      final cid = idOf(c);
      if (cid == null || visited.add(cid)) {
        ordered.add(c);
      }
    }
    return ordered;
  }

  /// Dựng danh sách cho ô chọn "Nhóm món" khi Thêm/Sửa Mặt hàng:
  /// - Nhóm cha đã có nhóm con: hiện làm tiêu đề phân nhóm (không cho bấm chọn trực tiếp).
  /// - Nhóm con: thụt lề bên dưới nhóm cha, khi chọn hiển thị "Nhóm cha › Nhóm con".
  /// - Nhóm độc lập chưa có nhóm con: cho phép chọn trực tiếp bình thường.
  static List<Map<String, dynamic>> buildProductCategoryOptions(
    List<Map<String, dynamic>> categories,
  ) {
    final roots = rootCategories(categories);
    final result = <Map<String, dynamic>>[];

    for (final root in roots) {
      final rid = idOf(root);
      if (rid == null) continue;
      final rName = nameOf(root);
      final kids = childrenOf(categories, rid);

      if (kids.isNotEmpty) {
        result.add(<String, dynamic>{
          'id': -rid,
          '_real_id': rid,
          'category_name': rName,
          '_selected_label': rName,
          '_disabled': true,
          '_is_parent_header': true,
          '_child_count': kids.length,
        });
        for (final child in kids) {
          final cid = idOf(child);
          if (cid == null) continue;
          final cName = nameOf(child);
          result.add(<String, dynamic>{
            'id': cid,
            'category_name': cName,
            '_parent_name': rName,
            '_selected_label': '$rName › $cName',
            '_is_child': true,
          });
        }
      } else {
        result.add(<String, dynamic>{
          'id': rid,
          'category_name': rName,
          '_selected_label': rName,
        });
      }
    }
    return result;
  }

  /// Dựng danh sách hợp lệ cho ô chọn "Nhóm cha" khi Thêm/Sửa Nhóm hàng:
  /// Chỉ các nhóm gốc (chưa có parent_id) và khác chính bản ghi đang sửa mới được làm Nhóm cha.
  static List<Map<String, dynamic>> buildValidParentOptions(
    List<Map<String, dynamic>> categories, {
    int? editingCategoryId,
  }) {
    return rootCategories(categories).where((c) {
      final cid = idOf(c);
      return cid != null && cid != editingCategoryId;
    }).toList();
  }

  /// Khi chọn 1 nhóm trên thanh lọc POS / Khách hàng:
  /// Nếu chọn Nhóm cha thì trả về tập ID gồm cả Nhóm cha và toàn bộ các Nhóm con của nó.
  static Set<int> matchingCategoryIds(
    List<Map<String, dynamic>> categories,
    int selectedCategoryId,
  ) {
    final ids = <int>{selectedCategoryId};
    for (final c in categories) {
      final cid = idOf(c);
      final pid = parentIdOf(c);
      if (cid != null && pid == selectedCategoryId) {
        ids.add(cid);
      }
    }
    return ids;
  }

  static Map<int, String> buildBreadcrumbLabelMap(
    List<Map<String, dynamic>> categories,
  ) {
    final byId = <int, Map<String, dynamic>>{
      for (final c in categories)
        if (idOf(c) != null) idOf(c)!: c,
    };
    final result = <int, String>{};
    for (final entry in byId.entries) {
      final c = entry.value;
      final cName = nameOf(c);
      final pid = parentIdOf(c);
      final parent = pid != null ? byId[pid] : null;
      if (parent != null && nameOf(parent).isNotEmpty) {
        result[entry.key] = '${nameOf(parent)} › $cName';
      } else {
        result[entry.key] = cName;
      }
    }
    return result;
  }

  static String formatProductCategoryLabel(
    Map<String, dynamic> product,
    List<Map<String, dynamic>> categories,
  ) {
    final rawName = '${product['category_name'] ?? ''}'.trim();
    if (rawName.contains('›')) return rawName;
    final cid = int.tryParse('${product['category_id'] ?? ''}');
    if (cid != null && categories.isNotEmpty) {
      final map = buildBreadcrumbLabelMap(categories);
      final mapped = map[cid];
      if (mapped != null && mapped.isNotEmpty) return mapped;
    }
    return rawName;
  }
}
