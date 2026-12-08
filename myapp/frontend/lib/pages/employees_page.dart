import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/app_theme.dart';
import '../widgets/common/app_ui.dart';
import '../widgets/form_dialog.dart';

class EmployeesPage extends StatefulWidget {
  const EmployeesPage({super.key});

  @override
  State<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends State<EmployeesPage> {
  List<Map<String, dynamic>> employees = <Map<String, dynamic>>[];
  bool loading = true;
  bool saving = false;
  final TextEditingController search = TextEditingController();
  String roleFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    load();
  }

  final ScrollController _hEmpScrollCtrl = ScrollController();
  final ScrollController _vEmpScrollCtrl = ScrollController();

  @override
  void dispose() {
    search.dispose();
    _hEmpScrollCtrl.dispose();
    _vEmpScrollCtrl.dispose();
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
            children: <Widget>[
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

  Future<void> load() async {
    if (mounted) setState(() => loading = true);
    try {
      final dynamic data = await Api.get('/employees');
      final List<dynamic> list = data is List<dynamic> ? data : <dynamic>[];
      employees = list
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (Map<dynamic, dynamic> e) => e.map(
              (dynamic k, dynamic v) => MapEntry<String, dynamic>('$k', v),
            ),
          )
          .toList();
    } catch (e) {
      _notify('$e', isError: true);
    }
    if (mounted) setState(() => loading = false);
  }

  List<Map<String, dynamic>> get _filteredEmployees {
    final String q = search.text.trim().toLowerCase();
    return employees.where((Map<String, dynamic> emp) {
      final String empRole = '${emp['role'] ?? ''}'.trim().toUpperCase();
      if (roleFilter != 'ALL' && empRole != roleFilter) return false;
      if (q.isEmpty) return true;
      final String fullName = '${emp['full_name'] ?? ''}'.toLowerCase();
      final String email = '${emp['email'] ?? ''}'.toLowerCase();
      final String phone = '${emp['phone'] ?? ''}'.toLowerCase();
      return fullName.contains(q) || email.contains(q) || phone.contains(q);
    }).toList();
  }

  Future<void> addEmployee() async {
    final String? createdName = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddEmployeeDialog(
        onSubmitAsync: (Map<String, dynamic> payload) async {
          await Api.post('/employees', payload);
        },
      ),
    );

    if (createdName == null || !mounted) return;
    _notify('Đã tạo tài khoản nhân viên "$createdName" thành công');
    await load();
  }

  Future<void> editEmployee(Map<String, dynamic> emp) async {
    final int? empId = int.tryParse('${emp['id'] ?? ''}');
    if (empId == null || empId <= 0) return;

    final String? updatedName = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddEmployeeDialog(
        initialEmployee: emp,
        onSubmitAsync: (Map<String, dynamic> payload) async {
          await Api.put('/employees/$empId', payload);
        },
      ),
    );

    if (updatedName == null || !mounted) return;
    _notify('Đã cập nhật thông tin nhân viên "$updatedName"');
    await load();
  }

  Future<void> toggleEmployeeActive(Map<String, dynamic> emp) async {
    final int? empId = int.tryParse('${emp['id'] ?? ''}');
    if (empId == null || empId <= 0) return;
    final bool currentlyActive = emp['is_active'] == true ||
        emp['is_active'] == 1 ||
        emp['is_active'] == '1';
    final bool nextActive = !currentlyActive;
    final String fullName = '${emp['full_name'] ?? 'Nhân viên'}'.trim();

    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: nextActive ? 'Mở khóa tài khoản?' : 'Khóa tài khoản nhân viên?',
      message: nextActive
          ? 'Cho phép "$fullName" đăng nhập và làm việc trở lại trên hệ thống.'
          : 'Tài khoản "$fullName" sẽ bị thu hồi quyền đăng nhập và phiên làm việc hiện tại ngay lập tức.',
      confirmLabel: nextActive ? 'Mở khóa ngay' : 'Khóa tài khoản',
      isDanger: !nextActive,
    );
    if (!confirmed || !mounted) return;

    setState(() => saving = true);
    try {
      await Api.put('/employees/$empId', <String, dynamic>{
        'is_active': nextActive ? 1 : 0,
      });
      _notify(
        nextActive
            ? 'Đã mở khóa tài khoản "$fullName"'
            : 'Đã khóa tài khoản "$fullName"',
      );
      await load();
    } catch (e) {
      _notify('$e', isError: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String _initials(String name) {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'NV';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Widget _buildRoleBadge(String rawRole) {
    final String normalized = rawRole.trim().toUpperCase();
    late final String label;
    late final Color fg;
    late final Color bg;
    late final IconData icon;

    switch (normalized) {
      case 'ADMIN':
        label = 'Quản trị viên';
        fg = const Color(0xFF7C3AED);
        bg = const Color(0xFFEDE9FE);
        icon = Icons.verified_user_outlined;
        break;
      case 'MANAGER':
        label = 'Quản lý';
        fg = const Color(0xFF2563EB);
        bg = const Color(0xFFDBEAFE);
        icon = Icons.manage_accounts_outlined;
        break;
      case 'CASHIER':
        label = 'Thu ngân';
        fg = AppTheme.primaryDark;
        bg = AppTheme.primarySoft;
        icon = Icons.point_of_sale_rounded;
        break;
      default:
        label = rawRole.isEmpty ? 'Nhân viên' : rawRole;
        fg = AppTheme.textSecondary;
        bg = AppTheme.surfaceAlt;
        icon = Icons.badge_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(Object? isActive) {
    final bool active = isActive == true || isActive == 1 || isActive == '1';
    final Color fg = active ? AppTheme.success : AppTheme.danger;
    final Color bg = active ? AppTheme.successBg : AppTheme.dangerBg;
    final String label = active ? 'Đang hoạt động' : 'Đã khóa';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileEmployeeCard(Map<String, dynamic> emp) {
    final String fullName = '${emp['full_name'] ?? ''}'.trim();
    final String email = '${emp['email'] ?? ''}'.trim();
    final String phone = '${emp['phone'] ?? ''}'.trim();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 21,
                  backgroundColor: AppTheme.primarySoft,
                  child: Text(
                    _initials(fullName),
                    style: const TextStyle(
                      color: AppTheme.primaryDark,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        fullName.isEmpty ? 'Nhân viên' : fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '#${emp['id'] ?? ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                _buildRoleBadge('${emp['role'] ?? ''}'),
                _buildStatusBadge(emp['is_active']),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1),
            ),
            Row(
              children: <Widget>[
                const Icon(
                  Icons.mail_outline_rounded,
                  size: 16,
                  color: AppTheme.textMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    email.isEmpty ? '—' : email,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                const Icon(
                  Icons.phone_outlined,
                  size: 16,
                  color: AppTheme.textMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    phone.isEmpty ? 'Chưa cập nhật SĐT' : phone,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: phone.isEmpty
                          ? AppTheme.textMuted
                          : AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                TextButton.icon(
                  onPressed: saving ? null : () => editEmployee(emp),
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Sửa'),
                ),
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: saving ? null : () => toggleEmployeeActive(emp),
                  style: TextButton.styleFrom(
                    foregroundColor: (emp['is_active'] == true ||
                            emp['is_active'] == 1 ||
                            emp['is_active'] == '1')
                        ? AppTheme.danger
                        : AppTheme.success,
                  ),
                  icon: Icon(
                    (emp['is_active'] == true ||
                            emp['is_active'] == 1 ||
                            emp['is_active'] == '1')
                        ? Icons.lock_outline_rounded
                        : Icons.lock_open_rounded,
                    size: 17,
                  ),
                  label: Text(
                    (emp['is_active'] == true ||
                            emp['is_active'] == 1 ||
                            emp['is_active'] == '1')
                        ? 'Khóa'
                        : 'Mở khóa',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> filtered = _filteredEmployees;
    final bool hasFilter = search.text.trim().isNotEmpty || roleFilter != 'ALL';

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final bool isMobile = box.maxWidth < 680;
        final bool useScrollLayout = isMobile || box.maxHeight < 560;
        final Widget tableCard = Card(
          clipBehavior: Clip.antiAlias,
          child: loading
              ? const SizedBox(
                  height: 240,
                  child: Center(child: CircularProgressIndicator()),
                )
              : filtered.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(28),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              width: 68,
                              height: 68,
                              decoration: const BoxDecoration(
                                color: AppTheme.primarySoft,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                hasFilter
                                    ? Icons.search_off_rounded
                                    : Icons.group_add_outlined,
                                color: AppTheme.primary,
                                size: 32,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              hasFilter
                                  ? 'Không tìm thấy nhân viên phù hợp'
                                  : 'Chưa có tài khoản nhân viên nào',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              hasFilter
                                  ? 'Hãy thử thay đổi vai trò lọc hoặc từ khóa tìm kiếm.'
                                  : 'Nhấn "Thêm mới" để tạo tài khoản đăng nhập đầu tiên.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 18),
                            if (hasFilter)
                              OutlinedButton.icon(
                                onPressed: () => setState(() {
                                  search.clear();
                                  roleFilter = 'ALL';
                                }),
                                icon: const Icon(
                                  Icons.filter_alt_off_rounded,
                                  size: 18,
                                ),
                                label: const Text('Xóa bộ lọc'),
                              )
                            else
                              FilledButton.icon(
                                onPressed: saving ? null : addEmployee,
                                icon: const Icon(
                                  Icons.person_add_alt_1_rounded,
                                  size: 18,
                                ),
                                label: const Text('Thêm mới'),
                              ),
                          ],
                        ),
                      ),
                    )
                  : Builder(
                      builder: (_) {
                        final horizontalTable = Scrollbar(
                          controller: _hEmpScrollCtrl,
                          thumbVisibility: true,
                          notificationPredicate: (ScrollNotification n) =>
                              n.metrics.axis == Axis.horizontal,
                          child: SingleChildScrollView(
                            controller: _hEmpScrollCtrl,
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minWidth: (box.maxWidth - 48).clamp(0.0, 4000.0),
                              ),
                              child: DataTable(
                              headingRowColor: WidgetStateProperty.all(
                                AppTheme.surfaceAlt,
                              ),
                              headingRowHeight: 48,
                              dataRowMinHeight: 58,
                              dataRowMaxHeight: 68,
                              columns: const <DataColumn>[
                                DataColumn(label: Text('ID')),
                                DataColumn(label: Text('Nhân viên')),
                                DataColumn(label: Text('Email đăng nhập')),
                                DataColumn(label: Text('Điện thoại')),
                                DataColumn(label: Text('Vai trò')),
                                DataColumn(label: Text('Trạng thái')),
                                DataColumn(label: Text('Thao tác')),
                              ],
                              rows: <DataRow>[
                                for (final Map<String, dynamic> emp in filtered)
                                  DataRow(
                                    cells: <DataCell>[
                                      DataCell(
                                        Text(
                                          '#${emp['id'] ?? ''}',
                                          style: const TextStyle(
                                            color: AppTheme.textMuted,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            CircleAvatar(
                                              radius: 17,
                                              backgroundColor:
                                                  AppTheme.primarySoft,
                                              child: Text(
                                                _initials(
                                                  '${emp['full_name'] ?? ''}',
                                                ),
                                                style: const TextStyle(
                                                  color: AppTheme.primaryDark,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                              '${emp['full_name'] ?? ''}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      DataCell(Text('${emp['email'] ?? ''}')),
                                      DataCell(
                                        Text(
                                          ('${emp['phone'] ?? ''}'
                                                  .trim()
                                                  .isEmpty)
                                              ? '—'
                                              : '${emp['phone']}',
                                        ),
                                      ),
                                      DataCell(
                                        _buildRoleBadge('${emp['role'] ?? ''}'),
                                      ),
                                      DataCell(
                                        _buildStatusBadge(emp['is_active']),
                                      ),
                                      DataCell(
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            IconButton(
                                              tooltip: 'Chỉnh sửa nhân viên',
                                              onPressed: saving
                                                  ? null
                                                  : () => editEmployee(emp),
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                size: 19,
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: (emp['is_active'] ==
                                                          true ||
                                                      emp['is_active'] == 1 ||
                                                      emp['is_active'] == '1')
                                                  ? 'Khóa tài khoản'
                                                  : 'Mở khóa tài khoản',
                                              onPressed: saving
                                                  ? null
                                                  : () =>
                                                      toggleEmployeeActive(emp),
                                              icon: Icon(
                                                (emp['is_active'] == true ||
                                                        emp['is_active'] == 1 ||
                                                        emp['is_active'] == '1')
                                                    ? Icons.lock_outline_rounded
                                                    : Icons.lock_open_rounded,
                                                size: 19,
                                                color: (emp['is_active'] ==
                                                            true ||
                                                        emp['is_active'] == 1 ||
                                                        emp['is_active'] == '1')
                                                    ? AppTheme.danger
                                                    : AppTheme.success,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                          ),
                        );
                        if (useScrollLayout) return horizontalTable;
                        return Scrollbar(
                          controller: _vEmpScrollCtrl,
                          thumbVisibility: true,
                          child: SingleChildScrollView(
                            controller: _vEmpScrollCtrl,
                            child: horizontalTable,
                          ),
                        );
                      },
                    ),
        );

        final List<Widget> topChildren = <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.badge_outlined,
                  color: AppTheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Danh sách Nhân viên',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Quản lý tài khoản đăng nhập, vai trò công việc và trạng thái hoạt động của nhân sự.',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 300),
                            child: TextField(
                              controller: search,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                ),
                                hintText: 'Tìm theo họ tên, email, SĐT...',
                                isDense: true,
                                suffixIcon: search.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Xóa tìm kiếm',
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
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceAlt,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Text(
                              hasFilter
                                  ? 'Hiển thị ${filtered.length} / ${employees.length} nhân viên'
                                  : 'Đang hiển thị ${employees.length} nhân viên',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: <Widget>[
                          OutlinedButton.icon(
                            onPressed: loading ? null : load,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Làm mới'),
                          ),
                          FilledButton.icon(
                            onPressed: saving ? null : addEmployee,
                            icon: const Icon(
                              Icons.person_add_alt_1_rounded,
                              size: 19,
                            ),
                            label: const Text('Thêm mới'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppFilterPicker<String>(
                    title: 'Lọc theo vai trò nhân viên',
                    prefixLabel: 'Vai trò',
                    icon: Icons.badge_outlined,
                    value: roleFilter,
                    options: const <AppFilterOption<String>>[
                      AppFilterOption<String>(
                        value: 'ALL',
                        label: 'Tất cả vai trò',
                      ),
                      AppFilterOption<String>(
                        value: 'ADMIN',
                        label: 'Quản trị viên',
                      ),
                      AppFilterOption<String>(
                        value: 'MANAGER',
                        label: 'Quản lý',
                      ),
                      AppFilterOption<String>(
                        value: 'CASHIER',
                        label: 'Thu ngân',
                      ),
                    ],
                    onChanged: (String next) =>
                        setState(() => roleFilter = next),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ];

        if (useScrollLayout) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: <Widget>[
              ...topChildren,
              if (isMobile && !loading && filtered.isNotEmpty)
                for (final Map<String, dynamic> emp in filtered)
                  _buildMobileEmployeeCard(emp)
              else
                tableCard,
            ],
          );
        }

        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ...topChildren,
              Expanded(child: tableCard),
            ],
          ),
        );
      },
    );
  }
}

class _AddEmployeeDialog extends StatefulWidget {
  final Future<void> Function(Map<String, dynamic> payload) onSubmitAsync;
  final Map<String, dynamic>? initialEmployee;

  const _AddEmployeeDialog({
    required this.onSubmitAsync,
    this.initialEmployee,
  });

  @override
  State<_AddEmployeeDialog> createState() => _AddEmployeeDialogState();
}

class _AddEmployeeDialogState extends State<_AddEmployeeDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  final TextEditingController _password = TextEditingController();
  late String _role;
  late bool _isActive;
  bool _hidePassword = true;
  bool _submitting = false;
  String? _submitError;

  bool get _isEdit => widget.initialEmployee != null;

  @override
  void initState() {
    super.initState();
    final emp = widget.initialEmployee;
    _name = TextEditingController(text: '${emp?['full_name'] ?? ''}');
    _email = TextEditingController(text: '${emp?['email'] ?? ''}');
    _phone = TextEditingController(text: '${emp?['phone'] ?? ''}');
    final r = '${emp?['role'] ?? 'CASHIER'}'.trim().toUpperCase();
    _role = <String>{'ADMIN', 'MANAGER', 'CASHIER'}.contains(r) ? r : 'CASHIER';
    final rawActive = emp?['is_active'];
    _isActive = rawActive == null ||
        rawActive == true ||
        rawActive == 1 ||
        rawActive == '1';
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    final payload = <String, dynamic>{
      'full_name': _name.text.trim(),
      if (!_isEdit) 'email': _email.text.trim(),
      'phone': _phone.text.trim(),
      if (!_isEdit || _password.text.isNotEmpty) 'password': _password.text,
      'role': _role,
      if (_isEdit) 'is_active': _isActive ? 1 : 0,
    };
    try {
      await widget.onSubmitAsync(payload);
      if (!mounted) return;
      Navigator.of(context).pop(payload['full_name']);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormDialogShell(
      title: _isEdit ? 'Chỉnh sửa nhân viên' : 'Thêm tài khoản nhân viên',
      subtitle: _isEdit
          ? 'Cập nhật thông tin, vai trò, mật khẩu hoặc trạng thái hoạt động.'
          : 'Cấp tài khoản đăng nhập và phân vai trò làm việc tại quán.',
      icon: _isEdit
          ? Icons.manage_accounts_outlined
          : Icons.person_add_alt_1_rounded,
      submitLabel: 'Lưu thay đổi',
      isSubmitting: _submitting,
      errorText: _submitError,
      onCancel: () {
        FocusScope.of(context).unfocus();
        Navigator.of(context).pop();
      },
      onSubmit: _handleSubmit,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextFormField(
              controller: _name,
              maxLength: 150,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Họ và tên nhân viên *',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              validator: (String? v) => (v == null || v.trim().length < 2)
                  ? 'Vui lòng nhập họ tên từ 2 ký tự trở lên'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              enabled: !_isEdit,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Email đăng nhập *',
                helperText: _isEdit
                    ? 'Email định danh không thay đổi sau khi tạo'
                    : 'Nhân viên sẽ dùng email này để đăng nhập',
                prefixIcon: const Icon(Icons.alternate_email_rounded),
              ),
              validator: (String? v) =>
                  _isEdit ||
                      (v != null &&
                          RegExp(
                            r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                          ).hasMatch(v.trim()))
                  ? null
                  : 'Nhập email hợp lệ, ví dụ: thu.ngan@cuahang.vn',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Số điện thoại liên hệ',
                helperText: 'Không bắt buộc (8–15 chữ số)',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (String? v) {
                final String value = (v ?? '').trim();
                if (value.isEmpty) return null;
                final String digits = value.replaceAll(RegExp(r'\D'), '');
                return digits.length >= 8 &&
                        digits.length <= 15 &&
                        RegExp(r'^[+\d() .-]+$').hasMatch(value)
                    ? null
                    : 'Số điện thoại cần từ 8 đến 15 chữ số';
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _handleSubmit(),
              decoration: InputDecoration(
                labelText: _isEdit
                    ? 'Đặt lại mật khẩu mới (bỏ trống nếu giữ nguyên)'
                    : 'Mật khẩu khởi tạo *',
                helperText: 'Tối thiểu 8 ký tự',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _hidePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (String? v) {
                final val = v ?? '';
                if (_isEdit && val.isEmpty) return null;
                return val.length >= 8
                    ? null
                    : 'Mật khẩu cần ít nhất 8 ký tự';
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _role,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Vai trò công việc *',
                helperText:
                    'Quyết định phạm vi màn hình và chức năng được phép truy cập',
                prefixIcon: Icon(Icons.admin_panel_settings_outlined),
              ),
              items: const <DropdownMenuItem<String>>[
                DropdownMenuItem<String>(
                  value: 'CASHIER',
                  child: Text('Thu ngân / Bán hàng POS'),
                ),
                DropdownMenuItem<String>(
                  value: 'MANAGER',
                  child: Text('Quản lý cửa hàng'),
                ),
                DropdownMenuItem<String>(
                  value: 'ADMIN',
                  child: Text('Quản trị viên toàn quyền'),
                ),
              ],
              onChanged: (String? value) =>
                  setState(() => _role = value ?? 'CASHIER'),
            ),
            if (_isEdit) ...<Widget>[
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Cho phép đăng nhập hệ thống',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  _isActive
                      ? 'Đang hoạt động bình thường'
                      : 'Tài khoản bị khóa, không thể truy cập POS/Quản trị',
                  style: const TextStyle(fontSize: 12.5),
                ),
                value: _isActive,
                onChanged: (bool next) => setState(() => _isActive = next),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
