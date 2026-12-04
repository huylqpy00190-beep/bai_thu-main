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
    return Container(
      width: compact ? null : 276,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[Color(0xFF0E172E), Color(0xFF16264E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Material(
        color: Colors.transparent,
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
                          colors: <Color>[Color(0xFFE0A84B), Color(0xFFC98A2C)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.28),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.restaurant_menu_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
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
                              color: Colors.white,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Không gian Nhân viên',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.white.withValues(alpha: 0.62),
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
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: AppRadius.mdAll,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.11),
                      ),
                    ),
                    child: Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor:
                                  AppColors.primaryLight.withValues(alpha: 0.25),
                              child: Text(
                                _initials(staffName),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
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
                                  color: const Color(0xFF34D399),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFF132042),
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
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF6C979)
                                      .withValues(alpha: 0.16),
                                  borderRadius: AppRadius.pillAll,
                                ),
                                child: Text(
                                  _roleLabel(staffRole),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFF9DBA1),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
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
                  horizontal: AppSpacing.sm + 4,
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
            Divider(height: 1, color: Colors.white.withValues(alpha: 0.10)),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _navigate(context, '/customer', compact),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.06),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                        minimumSize: const Size(
                          double.infinity,
                          AppSpacing.minTouchTarget,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.mdAll,
                        ),
                      ),
                      icon: const Icon(Icons.storefront_outlined, size: 18),
                      label: const Text(
                        'Trang chủ Khách',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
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
                        foregroundColor: const Color(0xFFFCA5A5),
                        backgroundColor:
                            const Color(0xFFEF4444).withValues(alpha: 0.14),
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
          AppSpacing.md + 4,
          AppSpacing.sm + 2,
          AppSpacing.xs,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 13.5,
              color: Colors.white.withValues(alpha: 0.45),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                title.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.48),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.85,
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
          gradient: selected
              ? const LinearGradient(
                  colors: <Color>[AppColors.primary, Color(0xFF3E5FE2)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: ListTile(
          dense: !compact,
          minTileHeight: compact ? AppSpacing.minTouchTarget : 41,
          visualDensity: compact
              ? VisualDensity.standard
              : const VisualDensity(horizontal: -1, vertical: -0.5),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          leading: Icon(
            icon,
            size: 19.5,
            color: selected
                ? Colors.white
                : Colors.white.withValues(alpha: 0.72),
          ),
          title: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 14 : 13.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.84),
            ),
          ),
          trailing: highlightBadge
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.22)
                        : const Color(0xFFF6C979).withValues(alpha: 0.2),
                    borderRadius: AppRadius.pillAll,
                  ),
                  child: Text(
                    'POS',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? Colors.white
                          : const Color(0xFFF9DBA1),
                    ),
                  ),
                )
              : null,
          onTap: onTap,
        ),
      );

  Widget _topbar(BuildContext context, String loc) {
    final currentTitle = _resolvePageTitle(loc);
    final groupTitle = _resolveGroupTitle(loc);

    return Container(
      height: 66,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
        boxShadow: AppShadows.sm,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl + 4),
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
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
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
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          if (loc != '/layout') ...[
            FilledButton.icon(
              onPressed: () => context.go('/layout'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 9,
                ),
                minimumSize: const Size(0, 39),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.pillAll,
                ),
              ),
              icon: const Icon(Icons.point_of_sale_rounded, size: 17),
              label: const Text(
                'Bán hàng POS',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
          ],
          OutlinedButton.icon(
            onPressed: () => context.go('/customer'),
            style: AppButtonStyles.compactOutlined.copyWith(
              minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 39)),
              shape: const WidgetStatePropertyAll<OutlinedBorder>(
                RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
              ),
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
            style: IconButton.styleFrom(
              backgroundColor: AppColors.dangerBg.withValues(alpha: 0.7),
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
                  backgroundColor: AppColors.navyDark,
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
                          boxShadow: AppShadows.sm,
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
                    Expanded(
                      child: Column(
                        children: [
                          _topbar(context, loc),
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
