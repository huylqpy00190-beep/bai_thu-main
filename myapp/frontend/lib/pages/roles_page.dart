import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/app_theme.dart';
import '../widgets/common/app_ui.dart';

class RolesPage extends StatefulWidget {
  const RolesPage({super.key});

  @override
  State<RolesPage> createState() => _RolesPageState();
}

class _RolesPageState extends State<RolesPage> {
  List<Map<String, dynamic>> roles = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> permissions = <Map<String, dynamic>>[];
  int? selectedRoleId;
  bool loading = true;
  bool updating = false;
  final TextEditingController search = TextEditingController();

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void _notify(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? AppTheme.danger : AppTheme.success,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  List<int> _roleIds(dynamic value) {
    dynamic decoded = value;
    if (decoded is String) {
      try {
        decoded = jsonDecode(decoded);
      } catch (_) {
        return <int>[];
      }
    }
    if (decoded is! List) return <int>[];
    return decoded
        .map((item) => item is int ? item : int.tryParse('$item'))
        .whereType<int>()
        .toList();
  }

  Future<void> load() async {
    if (mounted) setState(() => loading = true);
    try {
      final data = await Api.get('/permissions') as Map;
      final rawRoles = data['roles'] is List ? data['roles'] as List : [];
      final rawPerms = data['permissions'] is List
          ? data['permissions'] as List
          : [];

      roles = rawRoles
          .map(
            (e) => e is Map<String, dynamic>
                ? e
                : (e as Map).map((k, v) => MapEntry('$k', v)),
          )
          .toList();
      permissions = rawPerms
          .map(
            (e) => e is Map<String, dynamic>
                ? e
                : (e as Map).map((k, v) => MapEntry('$k', v)),
          )
          .where(
            (e) => !'${e['permission_code'] ?? ''}'
                .trim()
                .toLowerCase()
                .startsWith('reviews.'),
          )
          .toList();

      if (roles.isNotEmpty) {
        final existingIds = roles
            .map((r) => int.tryParse('${r['role_id']}'))
            .whereType<int>()
            .toSet();
        if (selectedRoleId == null || !existingIds.contains(selectedRoleId)) {
          final nonAdmin = roles.firstWhere(
            (r) => '${r['role_name']}'.toUpperCase() != 'ADMIN',
            orElse: () => roles.first,
          );
          selectedRoleId = int.tryParse('${nonAdmin['role_id']}');
        }
      }
    } catch (e) {
      _notify('$e', isError: true);
    }
    if (mounted) setState(() => loading = false);
  }

  Map<String, dynamic>? get _currentRole {
    for (final r in roles) {
      if (int.tryParse('${r['role_id']}') == selectedRoleId) return r;
    }
    return roles.isNotEmpty ? roles.first : null;
  }

  bool _isAdminRole(Map<String, dynamic>? role) =>
      '${role?['role_name'] ?? ''}'.trim().toUpperCase() == 'ADMIN';

  bool _hasPermission(Map<String, dynamic> permission, int? roleId) {
    if (roleId == null) return false;
    final role = roles.firstWhere(
      (r) => int.tryParse('${r['role_id']}') == roleId,
      orElse: () => const <String, dynamic>{},
    );
    if (_isAdminRole(role)) return true;
    return _roleIds(permission['roles']).contains(roleId);
  }

  Future<void> toggleSingle(int roleId, int permissionId, bool enabled) async {
    setState(() => updating = true);
    try {
      await Api.put('/permissions/$roleId/$permissionId', {'enabled': enabled});
      await load();
    } catch (e) {
      _notify('$e', isError: true);
    }
    if (mounted) setState(() => updating = false);
  }

  Future<void> toggleBatch(
    int roleId,
    List<Map<String, dynamic>> targetPermissions,
    bool enabled,
  ) async {
    final toUpdate = <int>[];
    for (final perm in targetPermissions) {
      final permId = int.tryParse('${perm['permission_id']}');
      if (permId == null) continue;
      final currentlyEnabled = _hasPermission(perm, roleId);
      if (currentlyEnabled != enabled) {
        toUpdate.add(permId);
      }
    }
    if (toUpdate.isEmpty) {
      _notify(
        enabled
            ? 'Tất cả quyền trong mục này đã được bật sẵn'
            : 'Tất cả quyền trong mục này đã được bỏ chọn',
      );
      return;
    }

    setState(() => updating = true);
    try {
      for (final permId in toUpdate) {
        await Api.put('/permissions/$roleId/$permId', {'enabled': enabled});
      }
      await load();
      _notify(
        enabled
            ? 'Đã bật ${toUpdate.length} quyền cho vai trò đang chọn'
            : 'Đã bỏ chọn ${toUpdate.length} quyền của vai trò đang chọn',
      );
    } catch (e) {
      _notify('$e', isError: true);
    }
    if (mounted) setState(() => updating = false);
  }

  String _roleDisplayName(String code) {
    switch (code.trim().toUpperCase()) {
      case 'ADMIN':
        return 'Quản trị viên (ADMIN)';
      case 'MANAGER':
        return 'Quản lý (MANAGER)';
      case 'CASHIER':
        return 'Thu ngân (CASHIER)';
      default:
        return code;
    }
  }

  ({String title, IconData icon}) _groupInfoFor(Map<String, dynamic> perm) {
    final code = '${perm['permission_code'] ?? ''}'.toLowerCase();
    if (code.startsWith('dashboard') ||
        code.startsWith('report') ||
        code.startsWith('range') ||
        code.startsWith('monthly')) {
      return (
        title: 'Tổng quan & Báo cáo doanh thu',
        icon: Icons.analytics_outlined,
      );
    }
    if (code.startsWith('layout') ||
        code.startsWith('pos') ||
        code.startsWith('sale') ||
        code.startsWith('order') ||
        code.startsWith('payment') ||
        code.startsWith('table') ||
        code.startsWith('area')) {
      return (
        title: 'Nghiệp vụ Bán hàng POS & Bàn',
        icon: Icons.point_of_sale_rounded,
      );
    }
    if (code.startsWith('product') ||
        code.startsWith('category') ||
        code.startsWith('menu') ||
        code.startsWith('spice') ||
        code.startsWith('item-note') ||
        code.startsWith('coupon') ||
        code.startsWith('happy') ||
        code.startsWith('tax') ||
        code.startsWith('customer')) {
      return (
        title: 'Thực đơn, Mặt hàng & Khuyến mãi',
        icon: Icons.restaurant_menu_rounded,
      );
    }
    if (code.startsWith('employee') ||
        code.startsWith('user') ||
        code.startsWith('role') ||
        code.startsWith('permission')) {
      return (
        title: 'Nhân sự & Phân quyền tài khoản',
        icon: Icons.admin_panel_settings_outlined,
      );
    }
    if (code.startsWith('setting') ||
        code.startsWith('store') ||
        code.startsWith('backup') ||
        code.startsWith('device') ||
        code.startsWith('void')) {
      return (
        title: 'Cấu hình Hệ thống & Sao lưu',
        icon: Icons.settings_suggest_outlined,
      );
    }
    return (title: 'Quyền chức năng chung', icon: Icons.tune_rounded);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final activeRole = _currentRole;
    final activeRoleId = int.tryParse('${activeRole?['role_id']}');
    final isAdmin = _isAdminRole(activeRole);
    final q = search.text.trim().toLowerCase();
    final isMobile = MediaQuery.sizeOf(context).width < 680;

    final visiblePermissions = permissions.where((p) {
      if (q.isEmpty) return true;
      final name = '${p['permission_name'] ?? ''}'.toLowerCase();
      final code = '${p['permission_code'] ?? ''}'.toLowerCase();
      return name.contains(q) || code.contains(q);
    }).toList();

    final grouped = <String, List<Map<String, dynamic>>>{};
    final groupIcons = <String, IconData>{};
    for (final perm in visiblePermissions) {
      final info = _groupInfoFor(perm);
      grouped.putIfAbsent(info.title, () => <Map<String, dynamic>>[]).add(perm);
      groupIcons[info.title] = info.icon;
    }

    final enabledCount = permissions
        .where((p) => _hasPermission(p, activeRoleId))
        .length;

    final pad = isMobile ? 16.0 : 24.0;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(pad, pad, pad, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppTheme.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_outlined,
                        color: AppTheme.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Phân quyền theo Vai trò',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Chọn một vai trò bên dưới để bật/tắt quyền hạn theo từng nhóm nghiệp vụ.',
                            style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: updating ? null : load,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Làm mới'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Vai trò đang thiết lập:',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      AppFilterPicker<int?>(
                        title: 'Chọn vai trò phân quyền',
                        prefixLabel: 'Vai trò',
                        icon: Icons.admin_panel_settings_outlined,
                        value: activeRoleId,
                        options: <AppFilterOption<int?>>[
                          for (final role in roles)
                            AppFilterOption<int?>(
                              value: int.tryParse('${role['role_id']}'),
                              label:
                                  '${_roleDisplayName('${role['role_name'] ?? ''}')} (${permissions.where((p) => _hasPermission(p, int.tryParse('${role['role_id']}'))).length}/${permissions.length})',
                            ),
                        ],
                        onChanged: (int? next) {
                          if (!updating && next != null) {
                            setState(() => selectedRoleId = next);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 290),
                            child: TextField(
                              controller: search,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                ),
                                hintText:
                                    'Tìm nhanh tên quyền hoặc mã quyền...',
                                isDense: true,
                                suffixIcon: search.text.isEmpty
                                    ? null
                                    : IconButton(
                                        onPressed: () =>
                                            setState(() => search.clear()),
                                        icon: const Icon(
                                          Icons.clear_rounded,
                                          size: 18,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: isAdmin
                                  ? AppTheme.successBg
                                  : AppTheme.surfaceAlt,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isAdmin
                                  ? 'ADMIN mặc định có toàn quyền ($enabledCount/${permissions.length})'
                                  : 'Đang cấp $enabledCount / ${permissions.length} quyền',
                              style: TextStyle(
                                color: isAdmin
                                    ? AppTheme.success
                                    : AppTheme.textSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (!isAdmin && activeRoleId != null)
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            OutlinedButton.icon(
                              onPressed: updating
                                  ? null
                                  : () => toggleBatch(
                                        activeRoleId,
                                        visiblePermissions,
                                        false,
                                      ),
                              icon: const Icon(
                                Icons.deselect_rounded,
                                size: 18,
                              ),
                              label: const Text('Bỏ chọn tất cả'),
                            ),
                            FilledButton.icon(
                              onPressed: updating
                                  ? null
                                  : () => toggleBatch(
                                        activeRoleId,
                                        visiblePermissions,
                                        true,
                                      ),
                              icon: const Icon(
                                Icons.select_all_rounded,
                                size: 18,
                              ),
                              label: const Text('Chọn tất cả'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (updating) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(minHeight: 3),
          ],
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(pad, 14, pad, pad),
          sliver: grouped.isEmpty
              ? SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      search.text.isEmpty
                          ? 'Chưa có danh mục phân quyền nào.'
                          : 'Không tìm thấy quyền phù hợp với từ khóa "${search.text}".',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.textMuted),
                    ),
                  ),
                )
              : SliverList.separated(
                  itemCount: grouped.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                      final groupTitle = grouped.keys.elementAt(index);
                      final items = grouped[groupTitle]!;
                      final checkedInGroup = items
                          .where((p) => _hasPermission(p, activeRoleId))
                          .length;
                      final allChecked = checkedInGroup == items.length;

                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              color: AppTheme.surfaceAlt,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 12,
                                runSpacing: 8,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        groupIcons[groupTitle] ??
                                            Icons.folder_outlined,
                                        color: AppTheme.primary,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: Text(
                                          groupTitle,
                                          style: const TextStyle(
                                            color: AppTheme.textPrimary,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.surface,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: AppTheme.border,
                                          ),
                                        ),
                                        child: Text(
                                          '$checkedInGroup/${items.length}',
                                          style: const TextStyle(
                                            color: AppTheme.textSecondary,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (!isAdmin && activeRoleId != null)
                                    TextButton.icon(
                                      onPressed: updating
                                          ? null
                                          : () => toggleBatch(
                                                activeRoleId,
                                                items,
                                                !allChecked,
                                              ),
                                      icon: Icon(
                                        allChecked
                                            ? Icons.remove_done_rounded
                                            : Icons.done_all_rounded,
                                        size: 17,
                                      ),
                                      label: Text(
                                        allChecked
                                            ? 'Bỏ chọn nhóm này'
                                            : 'Chọn cả nhóm',
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const Divider(height: 1),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final cols = constraints.maxWidth > 900
                                      ? 3
                                      : (constraints.maxWidth > 560 ? 2 : 1);
                                  final itemWidth =
                                      (constraints.maxWidth - (cols - 1) * 12) /
                                      cols;
                                  return Wrap(
                                    spacing: 12,
                                    runSpacing: 12,
                                    children: [
                                      for (final perm in items)
                                        Builder(
                                          builder: (_) {
                                            final permId = int.tryParse(
                                              '${perm['permission_id']}',
                                            );
                                            final checked = _hasPermission(
                                              perm,
                                              activeRoleId,
                                            );
                                            return SizedBox(
                                              width: itemWidth,
                                              child: InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                onTap:
                                                    (isAdmin ||
                                                        updating ||
                                                        activeRoleId == null ||
                                                        permId == null)
                                                    ? null
                                                    : () => toggleSingle(
                                                          activeRoleId,
                                                          permId,
                                                          !checked,
                                                        ),
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 10,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: checked
                                                        ? AppTheme.primarySoft
                                                              .withValues(
                                                                alpha: 0.5,
                                                              )
                                                        : AppTheme.surface,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                    border: Border.all(
                                                      color: checked
                                                          ? AppTheme.primary
                                                                .withValues(
                                                                  alpha: 0.45,
                                                                )
                                                          : AppTheme.border,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    children: [
                                                      Checkbox(
                                                        value: checked,
                                                        onChanged:
                                                            (isAdmin ||
                                                                updating ||
                                                                activeRoleId ==
                                                                    null ||
                                                                permId == null)
                                                            ? null
                                                            : (
                                                                val,
                                                              ) => toggleSingle(
                                                                activeRoleId,
                                                                permId,
                                                                val ?? false,
                                                              ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              '${perm['permission_name'] ?? ''}',
                                                              style:
                                                                  const TextStyle(
                                                                    color: AppTheme
                                                                        .textPrimary,
                                                                    fontSize:
                                                                        13.5,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w700,
                                                                  ),
                                                            ),
                                                            const SizedBox(
                                                              height: 2,
                                                            ),
                                                            Text(
                                                              '${perm['permission_code'] ?? ''}',
                                                              style:
                                                                  const TextStyle(
                                                                    color: AppTheme
                                                                        .textMuted,
                                                                    fontSize:
                                                                        11.5,
                                                                  ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                ),
        ),
      ],
    );
  }
}
