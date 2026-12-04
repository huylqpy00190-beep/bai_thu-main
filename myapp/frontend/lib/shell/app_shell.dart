import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_theme.dart';
import '../core/auth_store.dart';
import '../core/menu.dart';
import '../widgets/common/app_ui.dart';

class AppShell extends StatelessWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  void _navigate(BuildContext context, String path, bool compact) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (compact) Navigator.of(context).pop();
    context.go(path);
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Đăng xuất tài khoản?',
      message:
          'Bạn có chắc muốn kết thúc phiên làm việc nhân viên hiện tại không?',
      confirmLabel: 'Đăng xuất',
      cancelLabel: 'Ở lại',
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
        return 'Quản trị viên';
      case 'MANAGER':
        return 'Quản lý cửa hàng';
      case 'CASHIER':
        return 'Thu ngân / POS';
      default:
        return role.isEmpty ? 'Nhân viên' : role;
    }
  }

  String _resolvePageTitle(String loc) {
    if (loc == '/dashboard') return 'Tổng quan kinh doanh';
    for (final g in menu) {
      for (final i in g.items) {
        if (i.path == loc) return i.title;
      }
    }
    return 'Không gian làm việc';
  }

  String _resolveGroupTitle(String loc) {
    if (loc == '/dashboard') return 'Báo cáo & Điều hành';
    for (final g in menu) {
      for (final i in g.items) {
        if (i.path == loc) return g.title;
      }
    }
    return 'Hệ thống quản trị';
  }

  Widget _navigation(
    BuildContext context,
    String loc,
    bool canViewDashboard, {
    bool compact = false,
  }) {
    return Material(
      color: AppColors.surface,
      child: SizedBox(
        width: compact ? null : 280,
        child: Column(
          children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg + 2,
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.md + 2,
            ),
            child: InkWell(
              borderRadius: AppRadius.mdAll,
              onTap: () => _navigate(
                context,
                canViewDashboard ? '/dashboard' : '/layout',
                compact,
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: AppRadius.mdAll,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.restaurant_menu_rounded,
                      color: AppColors.textOnPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Restaurant POS',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Không gian Nhân viên',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md + 2),
            child: FutureBuilder<SharedPreferences>(
              future: SharedPreferences.getInstance(),
              builder: (_, snapshot) {
                final prefs = snapshot.data;
                final staffName =
                    (prefs?.getString('name') ?? 'Nhân viên').trim();
                final staffRole = (prefs?.getString('role') ?? '').trim();
                return Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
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
                            radius: 21,
                            backgroundColor: AppColors.primarySoft,
                            child: Text(
                              _initials(staffName),
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          Positioned(
                            right: -1,
                            bottom: -1,
                            child: Container(
                              width: 12,
                              height: 12,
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
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              staffName.isEmpty ? 'Nhân viên' : staffName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            AppStatusChip(
                              label: _roleLabel(staffRole),
                              color: AppColors.primaryDark,
                              backgroundColor: AppColors.primarySoft,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 2,
                vertical: AppSpacing.xxs,
              ),
              children: [
                if (canViewDashboard) ...[
                  _groupHeader(Icons.insights_rounded, 'Điều hành'),
                  _navTile(
                    icon: Icons.dashboard_rounded,
                    label: 'Tổng quan kinh doanh',
                    selected: loc == '/dashboard',
                    compact: compact,
                    onTap: () => _navigate(context, '/dashboard', compact),
                  ),
                ],
                for (final group in menu) ...[
                  _groupHeader(group.icon, group.title),
                  for (final item in group.items)
                    _navTile(
                      icon: item.icon,
                      label: item.title,
                      selected: loc == item.path,
                      highlightBadge: item.path == '/layout',
                      compact: compact,
                      onTap: () => _navigate(context, item.path, compact),
                    ),
                ],
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                AppSecondaryButton(
                  label: 'Trang chủ Khách',
                  icon: Icons.storefront_outlined,
                  fullWidth: true,
                  minHeight: AppSpacing.minTouchTarget,
                  onPressed: () => _navigate(context, '/customer', compact),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () {
                      if (compact) Navigator.of(context).pop();
                      _confirmLogout(context);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      backgroundColor:
                          AppColors.dangerBg.withValues(alpha: 0.6),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md + 2,
                        vertical: AppSpacing.sm + 2,
                      ),
                      minimumSize: const Size(
                        double.infinity,
                        AppSpacing.minTouchTarget,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.mdAll,
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text(
                      'Đăng xuất',
                      style: TextStyle(fontWeight: FontWeight.w700),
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
          AppSpacing.md + 2,
          AppSpacing.sm + 2,
          AppSpacing.xs,
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: AppColors.textMuted),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                title.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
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
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 3),
        decoration: BoxDecoration(
          borderRadius: AppRadius.mdAll,
          border: selected
              ? Border.all(color: AppColors.primary.withValues(alpha: 0.28))
              : null,
        ),
        child: ListTile(
          dense: !compact,
          minTileHeight: compact ? AppSpacing.minTouchTarget : 40,
          visualDensity: compact
              ? VisualDensity.standard
              : const VisualDensity(horizontal: -1, vertical: -0.5),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          leading: Icon(
            icon,
            size: 20,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
          title: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 14 : 13.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.primaryDark : AppColors.textPrimary,
            ),
          ),
          trailing: highlightBadge
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.primarySoft,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(
                    'POS',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? AppColors.textOnPrimary
                          : AppColors.primaryDark,
                    ),
                  ),
                )
              : null,
          selected: selected,
          selectedTileColor: AppColors.primarySoft,
          onTap: onTap,
        ),
      );

  Widget _topbar(BuildContext context, String loc) {
    final currentTitle = _resolvePageTitle(loc);
    final groupTitle = _resolveGroupTitle(loc);

    return Container(
      height: 64,
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl + 2),
      child: Row(
        children: [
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
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
          if (loc != '/layout') ...[
            FilledButton.tonalIcon(
              onPressed: () => context.go('/layout'),
              style: AppButtonStyles.tonal.copyWith(
                padding: const WidgetStatePropertyAll<EdgeInsets>(
                  EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                ),
                minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 38)),
              ),
              icon: const Icon(Icons.point_of_sale_rounded, size: 17),
              label: const Text(
                'Bán hàng POS',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          OutlinedButton.icon(
            onPressed: () => context.go('/customer'),
            style: AppButtonStyles.compactOutlined.copyWith(
              minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 38)),
            ),
            icon: const Icon(Icons.storefront_outlined, size: 17),
            label: const Text('Trang chủ Khách'),
          ),
          const SizedBox(width: AppSpacing.xs),
          TextButton.icon(
            onPressed: () => context.go('/'),
            icon: const Icon(Icons.home_outlined, size: 18),
            label: const Text('Cổng chào'),
          ),
          const SizedBox(width: AppSpacing.xxs),
          IconButton(
            tooltip: 'Đăng xuất',
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
          ),
        ],
      ),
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
                  const NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard_rounded),
                    label: 'Tổng quan',
                  ),
                const NavigationDestination(
                  icon: Icon(Icons.point_of_sale_outlined),
                  selectedIcon: Icon(Icons.point_of_sale_rounded),
                  label: 'Bán POS',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.restaurant_menu_outlined),
                  selectedIcon: Icon(Icons.restaurant_menu_rounded),
                  label: 'Mặt hàng',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.table_restaurant_outlined),
                  selectedIcon: Icon(Icons.table_restaurant_rounded),
                  label: 'Bàn ăn',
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
                    IconButton(
                      tooltip: 'Trang chủ Khách',
                      icon: const Icon(Icons.storefront_outlined),
                      onPressed: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        context.go('/customer');
                      },
                    ),
                    IconButton(
                      tooltip: 'Đăng xuất',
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
                    child: child,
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
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: Column(
                        children: [
                          _topbar(context, loc),
                          const Divider(height: 1),
                          Expanded(child: child),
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
