import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/api.dart';
import 'package:frontend/core/app_theme.dart';
import 'package:frontend/core/menu.dart';
import 'package:frontend/pages/backup_page.dart';
import 'package:frontend/pages/crud_page.dart';
import 'package:frontend/pages/customer_home_page.dart';
import 'package:frontend/pages/dashboard_page.dart';
import 'package:frontend/pages/employees_page.dart';
import 'package:frontend/pages/landing_page.dart';
import 'package:frontend/pages/login_page.dart';
import 'package:frontend/pages/roles_page.dart';
import 'package:frontend/pages/sale_layout_page.dart';
import 'package:frontend/pages/store_settings_page.dart';
import 'package:frontend/pages/void_reasons_page.dart';
import 'package:frontend/shell/app_shell.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Client _createAuditMockClient() {
  return MockClient((http.Request req) async {
    final path = req.url.path;
    Object body = <String, dynamic>{};

    if (path.endsWith('/public/store') || path.endsWith('/settings')) {
      body = <String, dynamic>{
        'store_name': 'Restaurant POS Signature',
        'address': '123 Nguyễn Huệ, Phường Bến Nghé, Quận 1, TP.HCM',
        'phone': '0901234567',
        'hotline': '0901234567',
        'open_hours': '08:00 - 22:00',
        'description': 'Phục vụ ẩm thực truyền thống và đồ uống hiện đại.',
        'bank_name': 'Vietcombank',
        'bank_account': '0123456789',
        'bank_owner': 'CONG TY RESTAURANT POS',
      };
    } else if (path.endsWith('/public/menu')) {
      body = <String, dynamic>{
        'categories': <Map<String, dynamic>>[
          <String, dynamic>{'id': 1, 'category_name': 'Món chính'},
          <String, dynamic>{'id': 2, 'category_name': 'Đồ uống'},
        ],
        'products': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'product_name': 'Phở bò đặc biệt tái nạm gầu gân',
            'category_id': 1,
            'price': 65000,
            'stock_quantity': 20,
            'is_available': 1,
          },
          <String, dynamic>{
            'id': 2,
            'product_name': 'Trà đào cam sả tươi',
            'category_id': 2,
            'price': 39000,
            'stock_quantity': 12,
            'is_available': 1,
          },
        ],
        'spices': <Map<String, dynamic>>[],
        'item_notes': <Map<String, dynamic>>[
          <String, dynamic>{'id': 1, 'content': 'Ít hành'},
        ],
      };
    } else if (path.endsWith('/public/tables') || path.endsWith('/tables')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'area_id': 1,
          'table_name': 'Bàn VIP 01',
          'capacity': 6,
          'status': 'OCCUPIED',
        },
        <String, dynamic>{
          'id': 2,
          'area_id': 1,
          'table_name': 'Bàn Sảnh 02',
          'capacity': 4,
          'status': 'AVAILABLE',
        },
      ];
    } else if (path.endsWith('/areas')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{'id': 1, 'area_name': 'Tầng 1 - Sảnh chính'},
      ];
    } else if (path.endsWith('/categories')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'category_name': 'Món nước đặc sản',
          'food_type': 'FOOD',
        },
      ];
    } else if (path.endsWith('/products')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 10,
          'product_name': 'Bún bò Huế đặc biệt',
          'category_id': 1,
          'price': 65000,
          'cost_price': 32000,
          'stock_quantity': 4,
          'is_available': 1,
        },
      ];
    } else if (path.endsWith('/employees')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'full_name': 'Nguyễn Văn Quản Lý',
          'email': 'quanly@nhahang.vn',
          'phone': '0909123456',
          'role': 'MANAGER',
          'is_active': 1,
        },
      ];
    } else if (path.endsWith('/permissions')) {
      body = <String, dynamic>{
        'roles': <String>['ADMIN', 'MANAGER', 'CASHIER'],
        'permissions': <Map<String, dynamic>>[
          <String, dynamic>{'code': 'dashboard.read', 'label': 'Xem tổng quan'},
          <String, dynamic>{'code': 'products.write', 'label': 'Sửa mặt hàng'},
        ],
        'matrix': <String, List<String>>{
          'ADMIN': <String>['dashboard.read', 'products.write'],
          'MANAGER': <String>['dashboard.read'],
          'CASHIER': <String>[],
        },
      };
    } else if (path.endsWith('/backups')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'backup_2026_12_04.sql',
          'size': 204800,
          'modified': '2026-12-04T10:00:00',
        },
      ];
    } else if (path.endsWith('/dashboard/summary')) {
      body = <String, dynamic>{
        'revenue': '18500000',
        'orders': 64,
        'average_order': '289062',
        'customers': 29,
        'daily': <Map<String, dynamic>>[
          <String, dynamic>{'day': '2026-12-02', 'revenue': 8200000},
          <String, dynamic>{'day': '2026-12-03', 'revenue': 10300000},
        ],
        'top': <Map<String, dynamic>>[
          <String, dynamic>{'name': 'Phở bò đặc biệt', 'qty': 34},
          <String, dynamic>{'name': 'Trà đào cam sả', 'qty': 22},
        ],
      };
    } else if (path.endsWith('/reports/orders')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 101,
          'order_code': 'ORD-2026-101',
          'table_id': 1,
          'total': 320000,
          'status': 'COMPLETED',
          'created_at': '2026-12-04T12:15:00',
        },
      ];
    } else {
      body = <dynamic>[];
    }

    return http.Response(
      jsonEncode(body),
      200,
      headers: <String, String>{'content-type': 'application/json'},
    );
  });
}

void main() {
  const viewports = <MapEntry<String, Size>>[
    MapEntry<String, Size>('360px Mobile', Size(360, 780)),
    MapEntry<String, Size>('375px Mobile', Size(375, 812)),
    MapEntry<String, Size>('390px Mobile', Size(390, 844)),
    MapEntry<String, Size>('430px Mobile', Size(430, 932)),
    MapEntry<String, Size>('Tablet 820px', Size(820, 1180)),
    MapEntry<String, Size>('Desktop 1280px', Size(1280, 800)),
  ];

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'token': 'audit-jwt',
      'role': 'ADMIN',
      'name': 'Quản trị viên',
    });
    Api.httpClient = _createAuditMockClient();
  });

  for (final vp in viewports) {
    testWidgets(
      'Responsive Audit [${vp.key}]: toàn bộ màn hình chính không RenderFlex overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = vp.value;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetViewInsets();
        });

        final allMenu = menu.expand((g) => g.items).toList();
        final tablesMenu = allMenu.firstWhere((i) => i.path == '/tables');
        final productsMenu = allMenu.firstWhere((i) => i.path == '/products');

        final screens = <MapEntry<String, Widget>>[
          const MapEntry<String, Widget>('LandingPage', LandingPage()),
          const MapEntry<String, Widget>('LoginPage', LoginPage()),
          const MapEntry<String, Widget>('CustomerHomePage', CustomerHomePage()),
          const MapEntry<String, Widget>('DashboardPage', DashboardPage()),
          const MapEntry<String, Widget>('SaleLayoutPage', SaleLayoutPage()),
          MapEntry<String, Widget>('CrudPage(/tables)', CrudPage(tablesMenu)),
          MapEntry<String, Widget>(
            'CrudPage(/products)',
            CrudPage(productsMenu),
          ),
          const MapEntry<String, Widget>('EmployeesPage', EmployeesPage()),
          const MapEntry<String, Widget>('RolesPage', RolesPage()),
          const MapEntry<String, Widget>(
            'StoreSettingsPage',
            StoreSettingsPage(),
          ),
          const MapEntry<String, Widget>('VoidReasonsPage', VoidReasonsPage()),
          const MapEntry<String, Widget>('BackupPage', BackupPage()),
        ];

        for (final entry in screens) {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(body: entry.value),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          final err = tester.takeException();
          expect(
            err,
            isNull,
            reason: '[${vp.key}] ${entry.key} gặp lỗi layout: $err',
          );
        }

        // Kiểm tra AppShell bọc DashboardPage trên kích thước hiện tại + bàn phím ảo
        final router = GoRouter(
          initialLocation: '/dashboard',
          routes: <RouteBase>[
            ShellRoute(
              builder: (_, _, child) => AppShell(child: child),
              routes: <RouteBase>[
                GoRoute(
                  path: '/dashboard',
                  builder: (_, _) => const DashboardPage(),
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '[${vp.key}] AppShell + DashboardPage lỗi layout',
        );

        if (vp.value.width < AppBreakpoints.desktop) {
          expect(find.byType(NavigationBar), findsOneWidget);
          tester.view.viewInsets = const FakeViewPadding(bottom: 336);
          await tester.pumpAndSettle();
          expect(find.byType(NavigationBar), findsNothing);
          expect(
            tester.takeException(),
            isNull,
            reason: '[${vp.key}] AppShell khi mở bàn phím ảo lỗi layout',
          );
          tester.view.viewInsets = FakeViewPadding.zero;
          await tester.pumpAndSettle();
        } else {
          expect(find.byType(NavigationBar), findsNothing);
        }
      },
    );
  }
}
