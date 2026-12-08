import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_i18n.dart';
import '../core/app_theme.dart';
import '../core/auth_store.dart';
import '../core/menu.dart';
import '../widgets/common/app_ui.dart';

class AppShell extends StatefulWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool _sidebarCollapsed = false;
  final ScrollController _desktopNavScrollCtrl = ScrollController();

  @override
  void dispose() {
    _desktopNavScrollCtrl.dispose();
    super.dispose();
  }

  void _navigate(BuildContext context, String path, bool compact) {
    FocusManager.instance.primaryFocus?.unfocus();
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    if (compact) Navigator.of(context).pop();
    context.go(path);
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: tr('Konto abmelden?', 'Sign out?', 'Đăng xuất tài khoản?'),
      message: tr(
        'Möchten Sie die aktuelle Mitarbeitersitzung wirklich beenden?',
        'Are you sure you want to end your current staff session?',
        'Bạn có chắc muốn kết thúc phiên làm việc nhân viên hiện tại không?',
      ),
      confirmLabel: tr('Abmelden', 'Sign Out', 'Đăng xuất'),
      cancelLabel: tr('Bleiben', 'Stay', 'Ở lại'),
      isDanger: true,
      icon: Icons.logout_rounded,
    );
    if (!confirmed) return;
    await AuthStore.clear();
    if (context.mounted) context.go('/login');
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'NV';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _roleLabel(String role) {
    switch (role.trim().toUpperCase()) {
      case 'ADMIN':
        return td('Quản trị viên');
      case 'MANAGER':
        return td('Quản lý cửa hàng');
      case 'CASHIER':
        return td('Thu ngân / POS');
      default:
        return role.isEmpty ? tr('Mitarbeiter', 'Staff', 'Nhân viên') : role;
    }
  }

  String _resolvePageTitle(String loc) {
    if (loc == '/dashboard') return td('Tổng quan kinh doanh');
    for (final g in menu) {
      for (final i in g.items) {
        if (i.path == loc) return td(i.title);
      }
    }
    return td('Không gian làm việc');
  }

  String _resolveGroupTitle(String loc) {
    if (loc == '/dashboard') return td('Báo cáo & Điều hành');
    for (final g in menu) {
      for (final i in g.items) {
        if (i.path == loc) return td(g.title);
      }
    }
    return td('Hệ thống quản trị');
  }

  Widget _navigation(
    BuildContext context,
    String loc,
    bool canViewDashboard, {
    bool compact = false,
  }) {
    final collapsed = !compact && _sidebarCollapsed;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: compact ? null : (collapsed ? 76 : 268),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: compact
            ? null
            : const Border(right: BorderSide(color: AppColors.border)),
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                collapsed ? AppSpacing.md : AppSpacing.lg,
                AppSpacing.lg + 2,
                collapsed ? AppSpacing.md : AppSpacing.md + 2,
                AppSpacing.sm + 4,
              ),
              child: InkWell(
                borderRadius: AppRadius.mdAll,
                onTap: () => _navigate(
                  context,
                  canViewDashboard ? '/dashboard' : '/layout',
                  compact,
                ),
                child: Row(
                  mainAxisAlignment: collapsed
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: AppShadows.primaryGlow,
                      ),
                      child: const Icon(
                        Icons.restaurant_menu_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                    if (!collapsed) ...[
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Restaurant POS',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              td('Quản trị & Bán hàng'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (!collapsed)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.md + 2),
                child: FutureBuilder<SharedPreferences>(
                  future: SharedPreferences.getInstance(),
                  builder: (_, snapshot) {
                    final prefs = snapshot.data;
                    final staffName =
                        (prefs?.getString('name') ?? 'Nhân viên').trim();
                    final staffRole = (prefs?.getString('role') ?? '').trim();
                    return Tooltip(
                      message:
                          '${staffName.isEmpty ? 'Nhân viên' : staffName} • ${_roleLabel(staffRole)}',
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: AppRadius.mdAll,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: AppColors.primarySoft,
                                  child: Text(
                                    _initials(staffName),
                                    style: const TextStyle(
                                      color: AppColors.primaryDark,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: -1,
                                  bottom: -1,
                                  child: Container(
                                    width: 11,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      color: AppColors.success,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.surface,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    staffName.isEmpty
                                        ? tr('Mitarbeiter', 'Staff', 'Nhân viên')
                                        : td(staffName),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _roleLabel(staffRole),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.primaryDark,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<SharedPreferences>(
                future: SharedPreferences.getInstance(),
                builder: (_, permSnap) {
                  final prefs = permSnap.data;
                  final staffRole = prefs?.getString('role') ?? '';
                  final staffPerms = prefs?.getStringList('permissions');
                  final navList = ListView(
                    controller: compact ? null : _desktopNavScrollCtrl,
                    padding: EdgeInsets.fromLTRB(
                      collapsed ? AppSpacing.sm : AppSpacing.sm + 2,
                      AppSpacing.xs + 2,
                      collapsed ? AppSpacing.sm : AppSpacing.sm + 4,
                      AppSpacing.xs,
                    ),
                    children: [
                      if (canViewDashboard) ...[
                        if (!collapsed)
                          _groupHeader(Icons.insights_rounded, td('Điều hành')),
                        _navTile(
                          icon: Icons.dashboard_rounded,
                          label: td('Tổng quan kinh doanh'),
                          selected: loc == '/dashboard',
                          compact: compact,
                          collapsed: collapsed,
                          onTap: () =>
                              _navigate(context, '/dashboard', compact),
                        ),
                      ],
                      for (final group in menu)
                        Builder(
                          builder: (_) {
                            final allowedItems = group.items
                                .where(
                                  (item) => AuthStore.canAccessPathSync(
                                    path: item.path,
                                    role: staffRole,
                                    permissions: staffPerms,
                                  ),
                                )
                                .toList();
                            if (allowedItems.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (!collapsed)
                                  _groupHeader(group.icon, td(group.title))
                                else
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 4),
                                    child: Divider(height: 1),
                                  ),
                                for (final item in allowedItems)
                                  _navTile(
                                    icon: item.icon,
                                    label: td(item.title),
                                    selected: loc == item.path,
                                    highlightBadge: item.path == '/layout',
                                    compact: compact,
                                    collapsed: collapsed,
                                    onTap: () =>
                                        _navigate(context, item.path, compact),
                                  ),
                              ],
                            );
                          },
                        ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  );
                  if (compact) return navList;
                  return Scrollbar(
                    controller: _desktopNavScrollCtrl,
                    thumbVisibility: true,
                    child: navList,
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.all(
                collapsed ? AppSpacing.sm : AppSpacing.md - 2,
              ),
              child: collapsed
                  ? Column(
                      children: [
                        IconButton(
                          tooltip: 'Quản lý Đặt bàn',
                          onPressed: () =>
                              _navigate(context, '/reservations', compact),
                          icon: const Icon(Icons.event_seat_outlined, size: 20),
                        ),
                        const SizedBox(height: 4),
                        IconButton(
                          tooltip: 'Đăng xuất',
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.dangerBg,
                          ),
                          onPressed: () => _confirmLogout(context),
                          icon: const Icon(
                            Icons.logout_rounded,
                            size: 19,
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        AppSecondaryButton(
                          label: td('Quản lý Đặt bàn'),
                          icon: Icons.event_seat_outlined,
                          fullWidth: true,
                          minHeight: 40,
                          onPressed: () =>
                              _navigate(context, '/reservations', compact),
                        ),
                        const SizedBox(height: AppSpacing.xs + 2),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton.icon(
                            onPressed: () {
                              if (compact) Navigator.of(context).pop();
                              _confirmLogout(context);
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              backgroundColor: AppColors.dangerBg,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.sm,
                              ),
                              minimumSize: const Size(double.infinity, 40),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadius.mdAll,
                              ),
                            ),
                            icon: const Icon(Icons.logout_rounded, size: 18),
                            label: Text(
                              tr('Abmelden', 'Sign Out', 'Đăng xuất'),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _groupHeader(IconData icon, String title) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm + 2,
          AppSpacing.md + 4,
          AppSpacing.sm + 2,
          AppSpacing.xs,
        ),
        child: Row(
          children: [
            Icon(icon, size: 13.5, color: AppColors.textMuted),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                title.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _navTile({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    bool highlightBadge = false,
    bool compact = false,
    bool collapsed = false,
  }) {
    if (collapsed) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Tooltip(
          message: label,
          child: Material(
            color: selected ? AppColors.navyDark : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: SizedBox(
                height: 42,
                child: Center(
                  child: Icon(
                    icon,
                    size: 20,
                    color: selected
                        ? AppColors.primaryLight
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Tooltip(
        message: label,
        waitDuration: const Duration(milliseconds: 500),
        child: Material(
          color: selected ? AppColors.navyDark : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: ListTile(
            dense: !compact,
            minTileHeight: compact ? AppSpacing.minTouchTarget : 38,
            horizontalTitleGap: 10,
            minLeadingWidth: 20,
            contentPadding: const EdgeInsets.symmetric(horizontal: 10),
            visualDensity: compact
                ? VisualDensity.standard
                : const VisualDensity(horizontal: -1, vertical: -0.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            leading: Icon(
              icon,
              size: 19.5,
              color:
                  selected ? AppColors.primaryLight : AppColors.textSecondary,
            ),
            title: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 14 : 13.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            trailing: highlightBadge
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color:
                          selected ? AppColors.primary : AppColors.primarySoft,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Text(
                      'POS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color:
                            selected ? Colors.white : AppColors.primaryDark,
                      ),
                    ),
                  )
                : null,
            onTap: onTap,
          ),
        ),
      ),
    );
  }

  Widget _topbar(BuildContext context, String loc) {
    final currentTitle = _resolvePageTitle(loc);
    final groupTitle = _resolveGroupTitle(loc);

    return LayoutBuilder(
      builder: (context, tbBox) {
        final compactBar = tbBox.maxWidth < 760;
        return Container(
          height: 64,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: compactBar ? AppSpacing.md : AppSpacing.lg,
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: _sidebarCollapsed
                    ? 'Mở rộng thanh menu'
                    : 'Thu gọn thanh menu (tăng không gian bảng)',
                onPressed: () =>
                    setState(() => _sidebarCollapsed = !_sidebarCollapsed),
                icon: Icon(
                  _sidebarCollapsed
                      ? Icons.menu_rounded
                      : Icons.menu_open_rounded,
                  size: 22,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      groupTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      currentTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppLanguageSwitcher(compact: compactBar),
              const SizedBox(width: AppSpacing.xs + 2),
              if (loc != '/layout') ...[
                FilledButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
                    context.go('/layout');
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: compactBar ? 12 : 15,
                      vertical: 9,
                    ),
                    minimumSize: const Size(0, 39),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.pillAll,
                    ),
                  ),
                  icon: const Icon(Icons.point_of_sale_rounded, size: 17),
                  label: Text(
                    compactBar ? 'POS' : td('Bán hàng POS'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs + 2),
              ],
              if (compactBar) ...[
                IconButton(
                  tooltip: td('Quản lý Đặt bàn'),
                  onPressed: () {
                    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
                    context.go('/reservations');
                  },
                  icon: const Icon(Icons.event_seat_outlined, size: 20),
                ),
              ] else ...[
                OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
                    context.go('/reservations');
                  },
                  style: AppButtonStyles.compactOutlined.copyWith(
                    minimumSize:
                        const WidgetStatePropertyAll<Size>(Size(0, 39)),
                    shape: const WidgetStatePropertyAll<OutlinedBorder>(
                      RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
                    ),
                  ),
                  icon: const Icon(Icons.event_seat_outlined, size: 17),
                  label: Text(td('Lịch đặt bàn')),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              IconButton(
                tooltip: tr('Abmelden', 'Sign Out', 'Đăng xuất'),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.dangerBg,
                ),
                onPressed: () => _confirmLogout(context),
                icon: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.danger,
                  size: 19,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  int _mobileNavIndex(String loc, bool canViewDashboard) {
    if (canViewDashboard) {
      if (loc == '/dashboard') return 0;
      if (loc == '/layout') return 1;
      if (loc == '/products') return 2;
      if (loc == '/tables') return 3;
      return 4;
    }
    if (loc == '/layout') return 0;
    if (loc == '/products') return 1;
    if (loc == '/tables') return 2;
    return 3;
  }

  @override
  Widget build(BuildContext context) {
    final loc = GoRouterState.of(context).uri.path;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return FutureBuilder<bool>(
      future: AuthStore.canViewDashboard(),
      builder: (context, dashSnap) {
        final canViewDashboard = dashSnap.data ?? false;
        return LayoutBuilder(
          builder: (context, c) {
            if (!AppBreakpoints.isDesktopWidth(c.maxWidth)) {
              final destinations = <NavigationDestination>[
                if (canViewDashboard)
                  NavigationDestination(
                    icon: const Icon(Icons.dashboard_outlined),
                    selectedIcon: const Icon(Icons.dashboard_rounded),
                    label: td('Tổng quan'),
                  ),
                NavigationDestination(
                  icon: const Icon(Icons.point_of_sale_outlined),
                  selectedIcon: const Icon(Icons.point_of_sale_rounded),
                  label: td('Bán POS'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.restaurant_menu_outlined),
                  selectedIcon: const Icon(Icons.restaurant_menu_rounded),
                  label: td('Mặt hàng'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.table_restaurant_outlined),
                  selectedIcon: const Icon(Icons.table_restaurant_rounded),
                  label: td('Bàn ăn'),
                ),
                const NavigationDestination(
                  icon: Icon(Icons.menu_rounded),
                  selectedIcon: Icon(Icons.menu_open_rounded),
                  label: 'Menu',
                ),
              ];
              final selectedIdx = _mobileNavIndex(loc, canViewDashboard);
              final drawerWidth = (c.maxWidth * 0.84).clamp(268.0, 320.0);

              return Scaffold(
                backgroundColor: AppColors.background,
                resizeToAvoidBottomInset: true,
                drawer: Drawer(
                  width: drawerWidth,
                  backgroundColor: AppColors.surface,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.horizontal(
                      right: Radius.circular(AppRadius.xl),
                    ),
                  ),
                  child: Builder(
                    builder: (drawerContext) => SafeArea(
                      child: _navigation(
                        drawerContext,
                        loc,
                        canViewDashboard,
                        compact: true,
                      ),
                    ),
                  ),
                ),
                appBar: AppBar(
                  titleSpacing: 4,
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _resolveGroupTitle(loc),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                        ),
                      ),
                      Text(
                        _resolvePageTitle(loc),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                  bottom: const PreferredSize(
                    preferredSize: Size.fromHeight(1),
                    child: Divider(height: 1),
                  ),
                  actions: [
                    const Center(
                      child: AppLanguageSwitcher(compact: true),
                    ),
                    IconButton(
                      tooltip: td('Quản lý Đặt bàn'),
                      icon: const Icon(Icons.event_seat_outlined),
                      onPressed: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        context.go('/reservations');
                      },
                    ),
                    IconButton(
                      tooltip: tr('Abmelden', 'Sign Out', 'Đăng xuất'),
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: AppColors.danger,
                      ),
                      onPressed: () => _confirmLogout(context),
                    ),
                  ],
                ),
                body: SafeArea(
                  top: false,
                  bottom: false,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                    child: widget.child,
                  ),
                ),
                bottomNavigationBar: keyboardOpen
                    ? null
                    : DecoratedBox(
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          border: Border(
                            top: BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          child: Builder(
                            builder: (scaffoldCtx) => NavigationBar(
                              selectedIndex: selectedIdx,
                              onDestinationSelected: (index) {
                                FocusManager.instance.primaryFocus?.unfocus();
                                final paths = <String>[
                                  if (canViewDashboard) '/dashboard',
                                  '/layout',
                                  '/products',
                                  '/tables',
                                ];
                                if (index < paths.length) {
                                  ScaffoldMessenger.maybeOf(context)
                                      ?.clearSnackBars();
                                  context.go(paths[index]);
                                } else {
                                  Scaffold.of(scaffoldCtx).openDrawer();
                                }
                              },
                              destinations: destinations,
                            ),
                          ),
                        ),
                      ),
              );
            }

            return Scaffold(
              backgroundColor: AppColors.background,
              body: SafeArea(
                child: Row(
                  children: [
                    _navigation(context, loc, canViewDashboard),
                    Expanded(
                      child: Column(
                        children: [
                          _topbar(context, loc),
                          Expanded(child: widget.child),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
