import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'core/api.dart';
import 'core/app_theme.dart';
import 'core/auth_store.dart';
import 'core/menu.dart';
import 'pages/backup_page.dart';
import 'pages/crud_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/employees_page.dart';
import 'pages/login_page.dart';
import 'pages/reservations_page.dart';
import 'pages/roles_page.dart';
import 'pages/sale_layout_page.dart';
import 'pages/store_settings_page.dart';
import 'pages/void_reasons_page.dart';
import 'shell/app_shell.dart';

void main() {
  Api.onUnauthorized = () => router.go('/login');
  runApp(const MyApp());
}

const _publicPaths = <String>{'/login', '/register'};

final router = GoRouter(
  initialLocation: '/login',
  redirect: (context, state) async {
    final path = state.uri.path;
    final loggedIn = await AuthStore.isLoggedIn();
    final isPublic = _publicPaths.contains(path);

    if (path == '/' || path == '/customer') {
      return loggedIn ? await AuthStore.landingRouteForStaff() : '/login';
    }
    if (!loggedIn && !isPublic) {
      return '/login';
    }
    if (loggedIn && (path == '/login' || path == '/register')) {
      return AuthStore.landingRouteForStaff();
    }
    if (loggedIn && !isPublic) {
      final allowed = await AuthStore.canAccessPath(path);
      if (!allowed) {
        return '/layout';
      }
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      redirect: (_, _) => '/login',
    ),
    GoRoute(
      path: '/login',
      builder: (_, _) => const LoginPage(),
    ),
    GoRoute(
      path: '/register',
      redirect: (_, _) => '/login',
    ),
    ShellRoute(
      builder: (_, _, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: '/dashboard',
          builder: (_, _) => const DashboardPage(),
        ),
        GoRoute(
          path: '/reservations',
          builder: (_, _) => const ReservationsPage(),
        ),
        GoRoute(
          path: '/store-settings',
          builder: (_, _) => const StoreSettingsPage(),
        ),
        GoRoute(
          path: '/roles',
          builder: (_, _) => const RolesPage(),
        ),
        GoRoute(
          path: '/backup',
          builder: (_, _) => const BackupPage(),
        ),
        GoRoute(
          path: '/layout',
          builder: (_, _) => const SaleLayoutPage(),
        ),
        GoRoute(
          path: '/employees',
          builder: (_, _) => const EmployeesPage(),
        ),
        GoRoute(
          path: '/void-reasons',
          builder: (_, _) => const VoidReasonsPage(),
        ),
        for (final g in menu)
          for (final i in g.items)
            if (![
              '/reservations',
              '/store-settings',
              '/roles',
              '/backup',
              '/layout',
              '/employees',
              '/void-reasons',
            ].contains(i.path))
              GoRoute(
                path: i.path,
                builder: (_, _) => CrudPage(i, key: ValueKey(i.path)),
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
        title: "L'Âme & Lửa — Admin & POS Dashboard",
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
      );
}
