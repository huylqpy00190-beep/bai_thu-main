import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'core/app_theme.dart';
import 'core/auth_store.dart';
import 'core/menu.dart';
import 'pages/backup_page.dart';
import 'pages/crud_page.dart';
import 'pages/customer_home_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/employees_page.dart';
import 'pages/landing_page.dart';
import 'pages/login_page.dart';
import 'pages/roles_page.dart';
import 'pages/sale_layout_page.dart';
import 'pages/store_settings_page.dart';
import 'shell/app_shell.dart';

void main() => runApp(const MyApp());

const _publicPaths = <String>{'/', '/customer', '/login', '/register'};

final router = GoRouter(
  initialLocation: '/',
  redirect: (context, state) async {
    final path = state.uri.path;
    final loggedIn = await AuthStore.isLoggedIn();
    final isPublic = _publicPaths.contains(path);

    if (!loggedIn && !isPublic) {
      return '/login';
    }
    if (loggedIn && (path == '/login' || path == '/register')) {
      return AuthStore.landingRouteForStaff();
    }
    if (loggedIn && path == '/dashboard') {
      final canViewDashboard = await AuthStore.canViewDashboard();
      if (!canViewDashboard) {
        return '/layout';
      }
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      builder: (_, __) => const LandingPage(),
    ),
    GoRoute(
      path: '/customer',
      builder: (_, __) => const CustomerHomePage(),
    ),
    GoRoute(
      path: '/login',
      builder: (_, __) => const LoginPage(),
    ),
    GoRoute(
      path: '/register',
      redirect: (_, __) => '/login',
    ),
    ShellRoute(
      builder: (_, __, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: '/dashboard',
          builder: (_, __) => const DashboardPage(),
        ),
        GoRoute(
          path: '/store-settings',
          builder: (_, __) => const StoreSettingsPage(),
        ),
        GoRoute(
          path: '/roles',
          builder: (_, __) => const RolesPage(),
        ),
        GoRoute(
          path: '/backup',
          builder: (_, __) => const BackupPage(),
        ),
        GoRoute(
          path: '/layout',
          builder: (_, __) => const SaleLayoutPage(),
        ),
        GoRoute(
          path: '/employees',
          builder: (_, __) => const EmployeesPage(),
        ),
        for (final g in menu)
          for (final i in g.items)
            if (![
              '/store-settings',
              '/roles',
              '/backup',
              '/layout',
              '/employees',
            ].contains(i.path))
              GoRoute(
                path: i.path,
                builder: (_, __) => CrudPage(i, key: ValueKey(i.path)),
              ),
      ],
    ),
  ],
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        routerConfig: router,
        title: 'Restaurant POS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
      );
}
