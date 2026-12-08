import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/api.dart';
import 'package:frontend/core/app_i18n.dart';
import 'package:frontend/core/app_theme.dart';
import 'package:frontend/core/format.dart';
import 'package:frontend/core/local_image_picker.dart';
import 'package:frontend/core/menu.dart';
import 'package:frontend/pages/backup_page.dart';
import 'package:frontend/pages/crud_page.dart';
import 'package:frontend/pages/customer_home_page.dart';
import 'package:frontend/pages/dashboard_page.dart';
import 'package:frontend/pages/employees_page.dart';
import 'package:frontend/pages/landing_page.dart';
import 'package:frontend/pages/login_page.dart';
import 'package:frontend/pages/reservations_page.dart';
import 'package:frontend/pages/roles_page.dart';
import 'package:frontend/pages/sale_layout_page.dart';
import 'package:frontend/pages/store_settings_page.dart';
import 'package:frontend/pages/void_reasons_page.dart';
import 'package:frontend/shell/app_shell.dart';
import 'package:frontend/widgets/common/app_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Client _createMockMobileApiClient() {
  return MockClient((http.Request req) async {
    final path = req.url.path;
    Object body = <String, dynamic>{};

    if (path.endsWith('/public/store') || path.endsWith('/settings')) {
      body = <String, dynamic>{
        'store_name': 'Restaurant POS',
        'address': '123 Nguyễn Huệ, Quận 1',
        'phone': '0901234567',
        'hotline': '0901234567',
        'email': 'contact@nhahang.vn',
        'currency': 'VND',
        'receipt_footer': 'Cảm ơn Quý khách!',
        'display_config': <String, dynamic>{'is_open': true},
      };
    } else if (path.endsWith('/public/menu')) {
      body = <String, dynamic>{
        'categories': <Map<String, dynamic>>[
          <String, dynamic>{'id': 1, 'category_name': 'Táo'},
        ],
        'products': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'product_id': 1,
            'product_name': 'Táo đỏ',
            'category_id': 1,
            'category_name': 'Táo',
            'price': 10000,
            'tax_percent': 8,
            'food_type': 'FOOD',
          },
        ],
        'item_notes': <Map<String, dynamic>>[
          <String, dynamic>{'content': 'Ít đá'},
        ],
      };
    } else if (path.endsWith('/public/tables')) {
      body = <String, dynamic>{
        'areas': <Map<String, dynamic>>[
          <String, dynamic>{'id': 1, 'area_name': 'Tầng 1'},
        ],
        'tables': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'table_id': 1,
            'area_id': 1,
            'table_name': 'Bàn 01',
            'capacity': 4,
            'status': 'OCCUPIED',
          },
          <String, dynamic>{
            'id': 2,
            'table_id': 2,
            'area_id': 1,
            'table_name': 'Bàn 02',
            'capacity': 4,
            'status': 'AVAILABLE',
          },
        ],
      };
    } else if (path.contains('/public/orders/')) {
      body = <String, dynamic>{
        'order_id': 10,
        'order_code': 'KH-1796356001',
        'table_id': 1,
        'table_name': '01',
        'status': 'COMPLETED',
        'total_amount': 10800,
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'product_id': 1,
            'product_name': 'Táo đỏ',
            'quantity': 1,
            'total_price': 10000,
          },
        ],
      };
    } else if (path.endsWith('/dashboard/summary')) {
      body = <String, dynamic>{
        'revenue': 64800,
        'orders': 5,
        'average_order': 12960,
        'customers': 3,
        'daily': <Map<String, dynamic>>[
          <String, dynamic>{'day': '2026-12-03', 'revenue': 21600},
          <String, dynamic>{'day': '2026-12-04', 'revenue': 43200},
        ],
        'top': <Map<String, dynamic>>[
          <String, dynamic>{'name': 'Táo đỏ', 'qty': 6},
        ],
      };
    } else if (path.endsWith('/layout')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'product_id': 1,
          'page_no': 1,
          'position': 1,
          'color': 'orange',
        },
      ];
    } else if (path.endsWith('/products')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'product_name': 'Táo đỏ thượng hạng bốn mùa',
          'category_id': 1,
          'price': 10000,
          'stock_quantity': 25,
          'is_available': 1,
        },
      ];
    } else if (path.endsWith('/categories')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{'id': 1, 'category_name': 'Táo'},
      ];
    } else if (path.endsWith('/tax-rates')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{'id': 1, 'tax_name': 'VAT 8%', 'tax_percent': 8},
      ];
    } else if (path.endsWith('/tables')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'area_id': 1,
          'table_name': 'Bàn 01',
          'capacity': 4,
          'status': 'OCCUPIED',
        },
        <String, dynamic>{
          'id': 2,
          'area_id': 1,
          'table_name': 'Bàn 02',
          'capacity': 4,
          'status': 'RESERVED',
        },
      ];
    } else if (path.endsWith('/areas')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{'id': 1, 'area_name': 'Tầng 1'},
      ];
    } else if (path.endsWith('/employees')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'full_name': 'Nguyễn Văn Quản Lý',
          'email': 'admin@restaurant.local',
          'phone': '0901234567',
          'role': 'ADMIN',
          'is_active': 1,
        },
      ];
    } else if (path.endsWith('/permissions')) {
      body = <String, dynamic>{
        'roles': <Map<String, dynamic>>[
          <String, dynamic>{'role_id': 1, 'role_name': 'ADMIN'},
          <String, dynamic>{'role_id': 2, 'role_name': 'CASHIER'},
        ],
        'permissions': <Map<String, dynamic>>[
          <String, dynamic>{
            'permission_id': 1,
            'permission_code': 'pos.sale',
            'permission_name': 'Bán hàng tại quầy POS',
            'roles': <int>[1, 2],
          },
        ],
      };
    } else if (path.endsWith('/backups')) {
      body = <Map<String, dynamic>>[
        <String, dynamic>{
          'file': 'backup_2026_12_04_100000.sql',
          'size': '142 KB',
          'created_at': '2026-12-04T10:00:00Z',
        },
      ];
    } else if (path.endsWith('/reports/orders') ||
        path.endsWith('/payment-methods')) {
      body = <Map<String, dynamic>>[];
    }

    return http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      200,
      headers: const <String, String>{
        'content-type': 'application/json; charset=utf-8',
      },
    );
  });
}

Future<void> _setMobileViewport(
  WidgetTester tester, {
  Size size = const Size(375, 812),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _wrapWithMaterial(Widget child) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    );

void main() {
  setUp(() {
    Api.httpClient = _createMockMobileApiClient();
  });

  testWidgets(
    'DashboardPage trên màn hình điện thoại 375x812 không bị tràn lề (RenderFlex overflow)',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'test-jwt',
        'role': 'ADMIN',
      });
      await _setMobileViewport(tester, size: const Size(375, 812));

      await tester.pumpWidget(_wrapWithMaterial(const DashboardPage()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Chi tiết doanh thu theo ngày'), findsOneWidget);
      expect(find.text('2 ngày'), findsOneWidget);
      expect(find.text('Top món bán chạy'), findsOneWidget);
      expect(find.text('Táo đỏ'), findsOneWidget);
    },
  );

  testWidgets(
    'CustomerHomePage trên màn hình điện thoại 360x780 hiển thị rõ tên quán, không tràn khung và không lặp dấu +',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'customer_last_order_code': 'KH-1796356001',
      });
      await _setMobileViewport(tester, size: const Size(360, 780));

      await tester.pumpWidget(_wrapWithMaterial(const CustomerHomePage()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
      expect(find.text('Restaurant POS'), findsOneWidget);
      expect(find.textContaining('Tổng đơn:'), findsOneWidget);
      expect(find.text('Thêm'), findsOneWidget);
      expect(find.text('+ Thêm'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'SaleLayoutPage và LandingPage trên màn hình điện thoại 360x780 không bị tràn lề',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'test-jwt',
        'role': 'ADMIN',
        'name': 'Quản trị viên',
      });
      await _setMobileViewport(tester, size: const Size(360, 780));

      await tester.pumpWidget(_wrapWithMaterial(const LandingPage()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(_wrapWithMaterial(const SaleLayoutPage()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('Sơ đồ bàn phục vụ'), findsOneWidget);

      await tester.tap(find.text('Chọn món'));
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Bố trí nút bán'));
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Các trang Quản trị (Login, Nhân sự, Phân quyền, Cửa hàng, Sao lưu, CRUD) trên màn 360x780 không bị tràn lề',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'test-jwt',
        'role': 'ADMIN',
      });
      await _setMobileViewport(tester, size: const Size(360, 780));

      final productMenu = menu
          .expand((g) => g.items)
          .firstWhere((item) => item.path == '/products');

      final pages = <Widget>[
        const LoginPage(),
        const EmployeesPage(),
        const RolesPage(),
        const StoreSettingsPage(),
        const BackupPage(),
        CrudPage(productMenu),
      ];

      for (final page in pages) {
        await tester.pumpWidget(_wrapWithMaterial(page));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Thêm nhân viên & CRUD Dialog đóng/mở kèm bàn phím ảo không bị lỗi TextEditingController disposed hay _dependents.isEmpty',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'test-jwt',
        'role': 'ADMIN',
      });
      await _setMobileViewport(tester, size: const Size(390, 844));
      addTearDown(() => tester.view.resetViewInsets());

      await tester.pumpWidget(_wrapWithMaterial(const EmployeesPage()));
      await tester.pumpAndSettle();

      // Lần 1: Mở hộp thoại Thêm nhân viên, bật bàn phím ảo iOS, nhập thử rồi bấm Hủy giữa hiệu ứng đóng
      await tester.tap(find.text('Thêm mới'));
      await tester.pumpAndSettle();
      expect(find.text('Thêm tài khoản nhân viên'), findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 336);
      await tester.pump();

      final dialogFields = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(dialogFields.at(0), 'Trần Thị Thu Ngân');
      await tester.enterText(dialogFields.at(1), 'thungan@nhahang.vn');
      await tester.enterText(dialogFields.at(2), '0909123456');
      await tester.enterText(dialogFields.at(3), 'MatKhau123');
      await tester.pump();

      // Bấm Hủy và mô phỏng bàn phím ảo iOS thu dần trong lúc Dialog đang chạy hiệu ứng đóng (150ms)
      await tester.tap(find.text('Hủy'));
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: 180);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Lần 2: Mở lại hộp thoại Thêm nhân viên, nhập đầy đủ và bấm Lưu thay đổi
      await tester.tap(find.text('Thêm mới'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 336);
      await tester.pump();

      final submitFields = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(submitFields.at(0), 'Lê Văn Thu Ngân');
      await tester.enterText(submitFields.at(1), 'levan@nhahang.vn');
      await tester.enterText(submitFields.at(2), '0912345678');
      await tester.enterText(submitFields.at(3), 'MatKhau123');
      await tester.pump();

      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: 140);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '12 Reusable UI Components hiển thị mượt trên điện thoại siêu nhỏ 320x640 không bị tràn khung',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(320, 640));
      final searchCtrl = TextEditingController();
      addTearDown(searchCtrl.dispose);

      await tester.pumpWidget(
        _wrapWithMaterial(
          AppResponsiveLayout(
            mobile: (_) => ListView(
              padding: AppSpacing.pagePaddingMobile,
              children: <Widget>[
                const AppPageHeader(
                  title: 'Quản lý Mặt hàng',
                  subtitle: 'Danh sách món ăn & đồ uống',
                  icon: Icons.fastfood_outlined,
                ),
                const SizedBox(height: AppSpacing.md),
                AppActionBar(
                  searchController: searchCtrl,
                  countLabel: 'Đang hiển thị 12 bản ghi',
                  onRefresh: () {},
                  onAdd: () {},
                ),
                const SizedBox(height: AppSpacing.md),
                AppListCard(
                  title: const Text('Phở bò tái nạm đặc biệt'),
                  subtitle: const Text('#101'),
                  badges: <Widget>[
                    AppStatusChip.fromStatus(
                      AppColors.tableStatusStyle('AVAILABLE'),
                      showDot: true,
                    ),
                  ],
                  fields: const <AppListCardField>[
                    AppListCardField(label: 'Giá bán', value: Text('65.000 đ')),
                    AppListCardField(label: 'Tồn kho', value: Text('24 phần')),
                  ],
                  onEdit: () {},
                  onDelete: () {},
                ),
                const SizedBox(height: AppSpacing.md),
                AppErrorState(
                  message: 'Không thể kết nối tới máy chủ Backend.',
                  onRetry: () {},
                ),
                const SizedBox(height: AppSpacing.md),
                const AppLoading(linear: true),
                const SizedBox(height: AppSpacing.md),
                AppEmptyState(
                  title: 'Chưa có dữ liệu',
                  subtitle: 'Nhấn nút bên dưới để thêm mới.',
                  actionLabel: 'Thêm mới',
                  onAction: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Quản lý Mặt hàng'), findsOneWidget);
      expect(find.text('Phở bò tái nạm đặc biệt'), findsOneWidget);

      // Kiểm tra AppConfirmDialog trên màn 320px
      final ctx = tester.element(find.byType(AppResponsiveLayout));
      AppConfirmDialog.show(
        ctx,
        title: 'Xóa mặt hàng này?',
        message: 'Thao tác này không thể hoàn tác.',
        confirmLabel: 'Xác nhận xóa ngay',
        isDanger: true,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Hủy'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AppShell hiển thị chuẩn trên Mobile (360x780, tự ẩn BottomNav khi mở bàn phím) và Desktop (1280x800)',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'test-jwt',
        'role': 'ADMIN',
        'name': 'Nguyễn Quản Lý',
      });

      GoRouter createTestRouter() => GoRouter(
            initialLocation: '/dashboard',
            routes: [
              ShellRoute(
                builder: (_, _, child) => AppShell(child: child),
                routes: [
                  GoRoute(
                    path: '/dashboard',
                    builder: (_, _) => const Center(child: Text('Nội dung trang')),
                  ),
                ],
              ),
            ],
          );

      // 1. Mobile 360x780
      await _setMobileViewport(tester, size: const Size(360, 780));
      addTearDown(() => tester.view.resetViewInsets());

      final mobileRouter = createTestRouter();
      addTearDown(mobileRouter.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: mobileRouter,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Menu'), findsOneWidget);
      expect(find.text('Tổng quan kinh doanh'), findsOneWidget);

      // Mở bàn phím ảo -> Bottom NavigationBar tự ẩn để không che nút chức năng
      tester.view.viewInsets = const FakeViewPadding(bottom: 336);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);
      expect(tester.takeException(), isNull);

      // Đóng bàn phím -> Bottom NavigationBar hiện lại và bấm Menu mở Drawer
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      expect(find.text('Restaurant POS'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Desktop 1280x800
      await _setMobileViewport(tester, size: const Size(1280, 800));
      final desktopRouter = createTestRouter();
      addTearDown(desktopRouter.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: desktopRouter,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Bán hàng POS'), findsOneWidget);
    },
  );

  testWidgets(
    'DashboardPage (Giai đoạn 5) hiển thị đầy đủ KPI, biểu đồ, hoạt động gần đây và lọc thời gian trên Mobile & Desktop',
    (WidgetTester tester) async {
      var loadCount = 0;
      Future<DashboardSnapshot> sampleLoader(DateTimeRange _) async {
        loadCount++;
        return const DashboardSnapshot(
          summary: <String, dynamic>{
            'revenue': '12500000',
            'orders': 42,
            'average_order': '297619',
            'customers': 18,
            'daily': <Map<String, dynamic>>[
              <String, dynamic>{'day': '2026-12-01', 'revenue': 3500000},
              <String, dynamic>{'day': '2026-12-02', 'revenue': 4200000},
              <String, dynamic>{'day': '2026-12-03', 'revenue': 4800000},
            ],
            'top': <Map<String, dynamic>>[
              <String, dynamic>{'name': 'Phở bò đặc biệt', 'qty': 28},
              <String, dynamic>{'name': 'Trà đào cam sả', 'qty': 19},
            ],
          },
          totalProducts: 36,
          activeProducts: 32,
          totalTables: 12,
          occupiedTables: 5,
          tableNames: <int, String>{1: 'Bàn 01', 2: 'Bàn 02'},
          recentOrders: <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 101,
              'order_code': 'ORD-101',
              'table_id': 1,
              'total': 320000,
              'status': 'COMPLETED',
              'created_at': '2026-12-03T12:15:00',
            },
            <String, dynamic>{
              'id': 102,
              'order_code': 'ORD-102',
              'table_id': null,
              'total': 145000,
              'status': 'OPEN',
              'created_at': '2026-12-03T12:30:00',
            },
          ],
        );
      }

      // 1. Mobile 360x780
      await _setMobileViewport(tester, size: const Size(360, 780));
      await tester.pumpWidget(
        _wrapWithMaterial(DashboardPage(loader: sampleLoader)),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Doanh thu thuần'), findsOneWidget);
      expect(find.text('Đơn hoàn tất'), findsOneWidget);
      expect(find.text('Bàn đang dùng'), findsOneWidget);
      expect(find.text('5/12'), findsOneWidget);
      expect(find.text('Sản phẩm'), findsOneWidget);
      expect(find.text('32'), findsOneWidget);
      expect(find.text('Biểu đồ doanh thu theo ngày'), findsOneWidget);
      expect(find.text('Top món bán chạy'), findsOneWidget);
      expect(find.text('Hoạt động gần đây'), findsOneWidget);
      expect(find.text('ORD-101'), findsOneWidget);
      expect(find.text('ORD-102'), findsOneWidget);

      // Chuyển bộ lọc thời gian qua AppFilterPicker trên Mobile -> gọi lại loader
      await tester.tap(find.text('Kỳ xem: 7 ngày qua'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hôm nay'));
      await tester.pumpAndSettle();
      expect(loadCount, greaterThanOrEqualTo(2));
      expect(tester.takeException(), isNull);

      // 2. Desktop 1280x800
      await _setMobileViewport(tester, size: const Size(1280, 800));
      await tester.pumpWidget(
        _wrapWithMaterial(DashboardPage(loader: sampleLoader)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Tổng quan kinh doanh'), findsOneWidget);
      expect(find.text('Hoạt động gần đây'), findsOneWidget);

      // 3. Trạng thái lỗi hiển thị AppErrorState có nút Thử lại
      await tester.pumpWidget(
        _wrapWithMaterial(
          DashboardPage(
            key: const ValueKey<String>('error-dashboard'),
            loader: (_) async => throw Exception('Mất kết nối máy chủ'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Thử lại'), findsOneWidget);
    },
  );

  testWidgets(
    'Giai đoạn 6 - Module 1 (CrudPage): Quản lý bàn, Sản phẩm, Danh mục, Khách hàng, Khuyến mãi chuẩn hóa trên Mobile',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(360, 780));
      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/tables')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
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
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/areas')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{'id': 1, 'area_name': 'Tầng 1'},
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/products')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{
                'id': 10,
                'product_name': 'Bún bò Huế đặc biệt',
                'category_id': 1,
                'price': 65000,
                'cost_price': 30000,
                'stock_quantity': 3,
              },
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/categories')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{
                'id': 1,
                'category_name': 'Món nước',
                'food_type': 'FOOD',
              },
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '[]',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      final allItems = menu.expand((g) => g.items).toList();
      final tablesMenu = allItems.firstWhere((i) => i.path == '/tables');
      final productsMenu = allItems.firstWhere((i) => i.path == '/products');

      // 1. Quản lý bàn: hiển thị AppListCard, chip trạng thái và lọc nhanh
      await tester.pumpWidget(_wrapWithMaterial(CrudPage(tablesMenu)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AppActionBar), findsOneWidget);
      expect(find.byType(AppListCard), findsNWidgets(2));
      expect(find.text('Bàn VIP 01'), findsOneWidget);
      expect(find.text('Bàn Sảnh 02'), findsOneWidget);

      // Mở bộ lọc trạng thái gọn 1 nút trên mobile -> chọn "Bàn trống"
      await tester.tap(find.text('Trạng thái: Tất cả'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bàn trống').last);
      await tester.pumpAndSettle();
      expect(find.byType(AppListCard), findsOneWidget);
      expect(find.text('Bàn Sảnh 02'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Quản lý sản phẩm: hiển thị cảnh báo tồn kho sắp hết & mở form thêm mới
      await tester.pumpWidget(
        _wrapWithMaterial(CrudPage(productsMenu, key: const ValueKey('prod'))),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Bún bò Huế đặc biệt'), findsOneWidget);
      expect(find.text('Sắp hết (3)'), findsOneWidget);

      await tester.tap(find.text('Thêm mới'));
      await tester.pumpAndSettle();
      expect(find.text('Thêm Mặt hàng'), findsOneWidget);
      expect(
        find.text('Hình ảnh món ăn (hiển thị cho khách hàng)'),
        findsOneWidget,
      );
      expect(find.text('Chọn ảnh mẫu'), findsOneWidget);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Giai đoạn 7 - POS Mobile (SaleLayoutPage): chọn bàn, tìm kiếm, thêm/tăng/giảm món, mở hóa đơn và xem lịch sử đơn',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'test-jwt',
        'role': 'ADMIN',
      });
      await _setMobileViewport(tester, size: const Size(360, 780));
      addTearDown(() => tester.view.resetViewInsets());

      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/tables')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{
                'id': 1,
                'area_id': 1,
                'table_name': 'Bàn 01',
                'capacity': 4,
                'status': 'AVAILABLE',
              },
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/areas')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{'id': 1, 'area_name': 'Sảnh chính'},
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/categories')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{'id': 1, 'category_name': 'Món chính'},
              <String, dynamic>{'id': 2, 'category_name': 'Đồ uống'},
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/products')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{
                'id': 10,
                'product_name': 'Phở bò tái nạm',
                'category_id': 1,
                'price': 55000,
                'stock_quantity': 20,
                'is_available': 1,
              },
              <String, dynamic>{
                'id': 11,
                'product_name': 'Trà đào cam sả',
                'category_id': 2,
                'price': 35000,
                'stock_quantity': 15,
                'is_available': 1,
              },
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/reports/orders')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{
                'id': 201,
                'order_code': 'POS-201',
                'table_id': 1,
                'total': 110000,
                'status': 'COMPLETED',
                'created_at': '2026-12-04T11:30:00',
              },
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '[]',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      await tester.pumpWidget(_wrapWithMaterial(const SaleLayoutPage()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Bàn (1)'), findsOneWidget);
      expect(find.text('Chọn món'), findsOneWidget);
      expect(find.text('Đơn (1)'), findsOneWidget);

      // Chuyển sang tab Chọn món -> thêm Phở bò tái nạm vào giỏ
      await tester.tap(find.text('Chọn món'));
      await tester.pumpAndSettle();
      expect(find.text('Phở bò tái nạm'), findsOneWidget);
      expect(find.text('Trà đào cam sả'), findsOneWidget);

      await tester.tap(find.text('Phở bò tái nạm'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 món mới'), findsOneWidget);

      // Mở hóa đơn -> thấy món vừa chọn và nút Lưu đơn / Thanh toán
      await tester.tap(find.text('Xem hóa đơn'));
      await tester.pumpAndSettle();
      expect(find.text('Lưu đơn'), findsOneWidget);
      expect(find.text('Thanh toán'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Đóng BottomSheet hóa đơn
      Navigator.of(tester.element(find.text('Thanh toán'))).pop();
      await tester.pumpAndSettle();

      // Mở tab Đơn (lịch sử đơn hàng)
      await tester.tap(find.text('Đơn (1)'));
      await tester.pumpAndSettle();
      expect(find.text('POS-201'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Giai đoạn 8 - Form & Dialog: giữ nguyên dữ liệu khi API lỗi, không bị bàn phím che nút Lưu và hiển thị thông báo',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'test-jwt',
        'role': 'ADMIN',
      });
      await _setMobileViewport(tester, size: const Size(360, 780));
      addTearDown(() => tester.view.resetViewInsets());

      var shouldFailPost = true;
      Api.httpClient = MockClient((http.Request req) async {
        if (req.url.path.endsWith('/employees') && req.method == 'POST') {
          if (shouldFailPost) {
            return http.Response(
              jsonEncode(<String, String>{'error': 'Email đã tồn tại'}),
              400,
              headers: <String, String>{'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode(<String, dynamic>{'id': 99}),
            201,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '[]',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      await tester.pumpWidget(_wrapWithMaterial(const EmployeesPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Thêm mới').first);
      await tester.pumpAndSettle();

      // Bật bàn phím ảo iOS -> nút Lưu thay đổi vẫn hiển thị rõ, không tràn khung
      tester.view.viewInsets = const FakeViewPadding(bottom: 336);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Lưu thay đổi'), findsOneWidget);

      final fields = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.at(0), 'Nguyễn Bảo Long');
      await tester.enterText(fields.at(1), 'trung@nhahang.vn');
      await tester.enterText(fields.at(2), '0901234567');
      await tester.enterText(fields.at(3), 'MatKhau123');
      await tester.pump();

      // Lần 1: API trả lỗi 400 -> Dialog vẫn mở, hiện thông báo lỗi và giữ nguyên dữ liệu đã nhập
      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.textContaining('Email đã tồn tại'), findsOneWidget);
      expect(find.text('Nguyễn Bảo Long'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Lần 2: Sửa thành công -> Dialog đóng và hiện SnackBar thành công
      shouldFailPost = false;
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(
        find.textContaining('Đã tạo tài khoản nhân viên "Nguyễn Bảo Long"'),
        findsOneWidget,
      );
      // Trang đăng nhập nhân viên/quản lý không có nút Đăng ký
      await tester.pumpWidget(_wrapWithMaterial(const LoginPage()));
      await tester.pumpAndSettle();
      expect(find.text('Đăng ký'), findsNothing);
      expect(find.text('Đăng nhập'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CustomerHomePage khóa chọn món khi tồn kho hết (stock_quantity <= 0) và giới hạn số lượng theo tồn kho',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(360, 780));
      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/public/store')) {
          return http.Response(
            jsonEncode(<String, dynamic>{'store_name': 'Restaurant POS'}),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/menu')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'categories': <Map<String, dynamic>>[
                <String, dynamic>{'id': 1, 'category_name': 'Trái cây'},
              ],
              'products': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 1,
                  'product_id': 1,
                  'product_name': 'Táo đỏ',
                  'category_id': 1,
                  'category_name': 'Trái cây',
                  'price': 10000,
                  'stock_quantity': '0.00',
                  'tax_percent': 8,
                  'food_type': 'FOOD',
                },
                <String, dynamic>{
                  'id': 2,
                  'product_id': 2,
                  'product_name': 'Cam sành',
                  'category_id': 1,
                  'category_name': 'Trái cây',
                  'price': 15000,
                  'stock_quantity': '2.00',
                  'tax_percent': 8,
                  'food_type': 'DRINK',
                },
              ],
              'item_notes': <dynamic>[],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/tables')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'areas': <Map<String, dynamic>>[
                <String, dynamic>{'id': 1, 'area_name': 'Sảnh'},
              ],
              'tables': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 1,
                  'table_id': 1,
                  'area_id': 1,
                  'table_name': '1',
                  'status': 'OCCUPIED',
                },
                <String, dynamic>{
                  'id': 2,
                  'table_id': 2,
                  'area_id': 1,
                  'table_name': '2',
                  'status': 'AVAILABLE',
                },
              ],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.contains('/public/orders/')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'order_code': 'KH-999888',
              'status': 'OPEN',
              'total_amount': 16200,
              'items': <Map<String, dynamic>>[
                <String, dynamic>{'product_name': 'Cam sành', 'quantity': 1},
              ],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '{}',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      SharedPreferences.setMockInitialValues(<String, Object>{
        'customer_last_order_code': 'KH-999888',
      });

      await tester.pumpWidget(_wrapWithMaterial(const CustomerHomePage()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Khung đơn khách hàng chỉ hiện Mã đơn, Món đặt và Tổng đơn
      expect(find.text('Mã đơn: KH-999888'), findsOneWidget);
      expect(find.text('Cam sành x1'), findsOneWidget);
      expect(find.textContaining('Tổng đơn:'), findsOneWidget);
      expect(find.text('Đã gửi'), findsNothing);
      expect(find.text('Tự động cập nhật định kỳ mỗi 6 giây'), findsNothing);

      // Mở hộp thoại chọn bàn -> Bàn 1 (OCCUPIED) không chọn được, Bàn 2 (AVAILABLE) chọn được
      await tester.tap(find.text('Chọn bàn'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bàn 1'));
      await tester.pumpAndSettle();
      expect(find.text('Chọn bàn đang ngồi'), findsOneWidget); // Vẫn chưa đóng vì Bàn 1 bị khóa
      await tester.tap(find.text('Bàn 2'));
      await tester.pumpAndSettle();
      expect(find.text('Chọn bàn đang ngồi'), findsNothing); // Đã chọn Bàn 2 thành công

      // Táo đỏ (stock 0.00): hiện "Hết hàng" (trên ảnh + nút bị khóa), không thể thêm vào giỏ
      expect(find.text('Hết hàng'), findsNWidgets(2));
      expect(find.text('Thêm'), findsOneWidget); // Chỉ Cam sành có nút Thêm

      final disabledBtn = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Hết hàng'),
      );
      expect(disabledBtn.onPressed, isNull);

      // Cam sành (stock 2.00): hiện "Còn 2", thêm tối đa 2 phần
      expect(find.text('Còn 2'), findsOneWidget);
      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);

      // Khi đạt tối đa 2 phần, nút + bị vô hiệu hóa
      final plusBtn = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.add_rounded),
      );
      expect(plusBtn.onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Bảo mật mã đơn khách hàng: chỉ máy đặt đơn mới thấy mã đơn, máy khách khác không thấy và không tra cứu được',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(390, 844));
      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/public/store')) {
          return http.Response(
            jsonEncode(<String, dynamic>{'store_name': 'Restaurant POS'}),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/menu')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'categories': <Map<String, dynamic>>[
                <String, dynamic>{'id': 1, 'category_name': 'Táo'},
              ],
              'products': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 1,
                  'product_id': 1,
                  'product_name': 'Táo đỏ',
                  'category_id': 1,
                  'category_name': 'Táo',
                  'price': 10000,
                  'stock_quantity': '5.00',
                  'tax_percent': 8,
                  'food_type': 'FOOD',
                },
              ],
              'item_notes': <dynamic>[],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/tables')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'areas': <Map<String, dynamic>>[
                <String, dynamic>{'id': 1, 'area_name': 'Sảnh'},
              ],
              'tables': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 1,
                  'table_id': 1,
                  'area_id': 1,
                  'table_name': '1',
                  'status': 'AVAILABLE',
                },
              ],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.contains('/public/orders/KH-5823')) {
          final reqToken = req.url.queryParameters['client_token'] ?? '';
          if (reqToken != 'ct_khach_A_rieng_biet_12345') {
            return http.Response(
              jsonEncode(<String, String>{
                'error':
                    'Mã đơn này thuộc về khách hàng khác, bạn không thể xem trên thiết bị này.',
              }),
              403,
              headers: <String, String>{'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode(<String, dynamic>{
              'order_code': 'KH-5823',
              'status': 'OPEN',
              'total_amount': 10800,
              'items': <Map<String, dynamic>>[
                <String, dynamic>{'product_name': 'Táo đỏ', 'quantity': 1},
              ],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '{}',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      // 1. Máy của Khách A (có đúng client_token của đơn KH-5823) -> nhìn thấy Mã đơn: KH-5823
      SharedPreferences.setMockInitialValues(<String, Object>{
        'customer_client_token': 'ct_khach_A_rieng_biet_12345',
        'customer_last_order_code': 'KH-5823',
      });
      await tester.pumpWidget(
        _wrapWithMaterial(
          const CustomerHomePage(key: ValueKey<String>('device_A')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mã đơn: KH-5823'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      // 2. Máy của Khách B (khóa định danh khác) -> không thấy mã đơn KH-5823, kể cả khi cố nhập tra cứu
      SharedPreferences.setMockInitialValues(<String, Object>{
        'customer_client_token': 'ct_khach_B_khac_may_99999',
      });
      await tester.pumpWidget(
        _wrapWithMaterial(
          const CustomerHomePage(key: ValueKey<String>('device_B')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mã đơn: KH-5823'), findsNothing);

      // Khách B mở hộp thoại tra cứu và cố tình gõ mã KH-5823 của Khách A -> bị từ chối
      await tester.tap(find.byTooltip('Tra cứu mã đơn'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'KH-5823',
      );
      await tester.tap(find.text('Xem đơn'));
      await tester.pumpAndSettle();

      expect(find.text('Mã đơn: KH-5823'), findsNothing);
      expect(
        find.textContaining('Mã đơn này thuộc về khách hàng khác'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Mặt hàng: nút Chọn ảnh từ máy tải ảnh lên /uploads/image và tự điền đường dẫn hiển thị cho khách',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(390, 844));
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'staff-jwt',
        'role': 'ADMIN',
      });

      final oneByOnePng = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
      );
      LocalImagePicker.debugMockPicker = () async => PickedLocalImage(
            filename: 'tao_do_tuoi.png',
            bytes: oneByOnePng,
          );
      addTearDown(() => LocalImagePicker.debugMockPicker = null);

      String? uploadedFilename;
      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/uploads/image') && req.method == 'POST') {
          final payload = jsonDecode(req.body) as Map<String, dynamic>;
          uploadedFilename = '${payload['filename']}';
          return http.Response(
            jsonEncode(<String, String>{
              'url': '/public/uploads/dish_local_999.png',
            }),
            201,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/categories')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{'id': 2, 'category_name': 'Táo'},
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/products')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{
                'id': 2,
                'product_name': 'Táo đỏ',
                'category_id': 2,
                'price': 10000,
                'cost_price': 9000,
                'stock_quantity': 5,
                'image_url': '',
              },
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '[]',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      final productsItem = menu
          .expand((g) => g.items)
          .firstWhere((item) => item.path == '/products');
      await tester.pumpWidget(_wrapWithMaterial(CrudPage(productsItem)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Thêm mới').first);
      await tester.pumpAndSettle();

      expect(find.text('Chọn ảnh từ máy'), findsOneWidget);
      await tester.tap(find.text('Chọn ảnh từ máy'));
      await tester.pumpAndSettle();

      expect(uploadedFilename, 'tao_do_tuoi.png');
      expect(find.text('Đã tải ảnh từ máy lên thành công!'), findsOneWidget);
      expect(find.text('/public/uploads/dish_local_999.png'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Phân cấp Nhóm cha - Nhóm con: không cho chọn Nhóm cha đã có nhóm con làm nhóm món trực tiếp, và trang Khách lọc gộp nhóm con khi bấm Nhóm cha',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(1280, 820));
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'staff-jwt',
        'role': 'ADMIN',
      });

      final mockCategories = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 4,
          'category_id': 4,
          'category_name': 'Trái cây',
          'parent_id': null,
          'food_type': 'FOOD',
        },
        <String, dynamic>{
          'id': 5,
          'category_id': 5,
          'category_name': 'bơ',
          'parent_id': 4,
          'food_type': 'FOOD',
        },
        <String, dynamic>{
          'id': 2,
          'category_id': 2,
          'category_name': 'Táo',
          'parent_id': null,
          'food_type': 'FOOD',
        },
      ];

      final mockProducts = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 4,
          'product_id': 4,
          'product_name': 'Bơ sáp Đà Lạt',
          'category_id': 5,
          'parent_category_id': 4,
          'category_name': 'Trái cây › bơ',
          'price': 20000,
          'cost_price': 12000,
          'stock_quantity': 9,
          'tax_percent': 0,
        },
      ];

      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/categories')) {
          return http.Response(
            jsonEncode(mockCategories),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/products')) {
          return http.Response(
            jsonEncode(mockProducts),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/store')) {
          return http.Response(
            jsonEncode(<String, dynamic>{'store_name': 'Restaurant POS'}),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/menu')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'categories': mockCategories,
              'products': mockProducts,
              'item_notes': <dynamic>[],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/tables')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'areas': <dynamic>[],
              'tables': <dynamic>[],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '[]',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      // 1. Kiểm tra hộp thoại Mặt hàng -> ô Nhóm món khóa Nhóm cha "Trái cây", chỉ cho chọn nhóm con "bơ" hoặc "Táo"
      final productsItem = menu
          .expand((g) => g.items)
          .firstWhere((item) => item.path == '/products');
      await tester.pumpWidget(_wrapWithMaterial(CrudPage(productsItem)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Thêm mới').first);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<int?>));
      await tester.pumpAndSettle();

      expect(find.text('Nhóm cha'), findsWidgets);
      final parentMenuItem = tester.widget<DropdownMenuItem<int?>>(
        find.byWidgetPredicate(
          (w) => w is DropdownMenuItem<int?> && w.value == -4,
        ),
      );
      expect(parentMenuItem.enabled, isFalse);

      // Bấm chọn nhóm con "bơ (Trái cây)" -> hiển thị breadcrumb "Trái cây › bơ"
      await tester.tap(find.textContaining('bơ  (Trái cây)').last);
      await tester.pumpAndSettle();
      expect(find.text('Trái cây › bơ'), findsWidgets);

      Navigator.of(tester.element(find.text('Hủy'))).pop();
      await tester.pumpAndSettle();

      // 2. Kiểm tra trang Khách hàng -> bấm "Trái cây" hiện đầy đủ món thuộc nhóm con "bơ" và hiện chip lọc nhóm con
      await tester.pumpWidget(_wrapWithMaterial(const CustomerHomePage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Trái cây'));
      await tester.pumpAndSettle();

      expect(find.text('Bơ sáp Đà Lạt'), findsOneWidget);
      expect(find.text('Tất cả Trái cây'), findsOneWidget);
      expect(find.text('bơ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Mã giảm giá: hiển thị mã ưu đãi sẵn có trong giỏ hàng, bấm chọn tự trừ tiền và gửi coupon_code lên máy chủ',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(1280, 820));
      SharedPreferences.setMockInitialValues(<String, Object>{});

      String? sentCouponCode;
      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/public/store')) {
          return http.Response(
            jsonEncode(<String, dynamic>{'store_name': 'Restaurant POS'}),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/menu')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'categories': <Map<String, dynamic>>[
                <String, dynamic>{'id': 2, 'category_name': 'Táo'},
              ],
              'products': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 2,
                  'product_id': 2,
                  'product_name': 'Táo đỏ',
                  'category_id': 2,
                  'category_name': 'Táo',
                  'price': 10000,
                  'stock_quantity': 10,
                  'tax_percent': 8,
                },
              ],
              'item_notes': <dynamic>[],
              'coupons': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 1,
                  'coupon_id': 1,
                  'code': '3',
                  'discount_type': 'AMOUNT',
                  'discount_value': 5000,
                  'min_order': 0,
                  'end_date': '2030-12-31',
                  'is_active': true,
                },
              ],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/tables')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'areas': <Map<String, dynamic>>[
                <String, dynamic>{'id': 1, 'area_name': 'Sảnh'},
              ],
              'tables': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 1,
                  'table_id': 1,
                  'area_id': 1,
                  'table_name': '1',
                  'status': 'AVAILABLE',
                },
              ],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/orders') && req.method == 'POST') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          sentCouponCode = '${body['coupon_code'] ?? ''}';
          return http.Response(
            jsonEncode(<String, dynamic>{
              'id': 88,
              'order_id': 88,
              'order_code': 'KH-8800',
              'client_token': 'ct_test_coupon_12345',
              'order': <String, dynamic>{
                'order_id': 88,
                'order_code': 'KH-8800',
                'total_amount': 16600,
                'discount_amount': 5000,
                'items': <Map<String, dynamic>>[
                  <String, dynamic>{'product_name': 'Táo đỏ', 'quantity': 2},
                ],
              },
            }),
            201,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '{}',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      await tester.pumpWidget(_wrapWithMaterial(const CustomerHomePage()));
      await tester.pumpAndSettle();

      // Thêm 2 phần Táo đỏ (20.000đ + 1.600đ VAT = 21.600đ)
      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text(formatMoney(21600)), findsWidgets);

      // Thấy chip gợi ý nhanh "Mã 3 (-5.000 đ)" ngay trong giỏ hàng -> chạm chọn
      final chipLabel = 'Mã 3 (-${formatMoney(5000)})';
      expect(find.text(chipLabel), findsOneWidget);
      await tester.tap(find.text(chipLabel));
      await tester.pumpAndSettle();

      // Tổng cộng tự động trừ 5.000đ còn 16.600đ
      expect(find.text('-${formatMoney(5000)}'), findsOneWidget);
      expect(find.text(formatMoney(16600)), findsOneWidget);

      // Chọn bàn 1 và gửi đơn -> gửi kèm coupon_code = "3"
      await tester.tap(find.text('Chọn bàn'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bàn 1'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Gửi yêu cầu gọi món'));
      await tester.pumpAndSettle();

      expect(sentCouponCode, '3');
      expect(find.text('Đã giảm ${formatMoney(5000)}'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Giờ vàng (Happy Hour): tự động hiện băng rôn ưu đãi, gạch ngang giá gốc và tính giá đã giảm trong giỏ hàng',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(1280, 820));
      SharedPreferences.setMockInitialValues(<String, Object>{});

      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/public/store')) {
          return http.Response(
            jsonEncode(<String, dynamic>{'store_name': 'Restaurant POS'}),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/menu')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'categories': <Map<String, dynamic>>[
                <String, dynamic>{'id': 2, 'category_name': 'Táo'},
              ],
              'products': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 2,
                  'product_id': 2,
                  'product_name': 'Táo đỏ',
                  'category_id': 2,
                  'category_name': 'Táo',
                  'original_price': 10000,
                  'price': 9000,
                  'happy_hour_percent': 10,
                  'happy_hour_name': 'Ưu đãi chiều',
                  'stock_quantity': 10,
                  'tax_percent': 8,
                },
              ],
              'item_notes': <dynamic>[],
              'coupons': <dynamic>[],
              'active_happy_hour': <String, dynamic>{
                'id': 1,
                'name': 'Ưu đãi chiều',
                'start_label': '14:00',
                'end_label': '18:00',
                'discount_percent': 10,
                'status': 'ACTIVE',
              },
              'today_happy_hours': <dynamic>[],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/tables')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'areas': <dynamic>[],
              'tables': <dynamic>[],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '{}',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      await tester.pumpWidget(_wrapWithMaterial(const CustomerHomePage()));
      await tester.pumpAndSettle();

      // Thấy băng rôn Giờ vàng, nhãn -10% Giờ vàng, giá mới 9.000đ và giá gốc 10.000đ gạch ngang
      expect(
        find.text('GIỜ VÀNG ĐANG DIỄN RA: Ưu đãi chiều • Giảm -10%'),
        findsOneWidget,
      );
      expect(find.text('-10% Giờ vàng'), findsOneWidget);
      expect(find.text(formatMoney(9000)), findsOneWidget);
      expect(find.text(formatMoney(10000)), findsOneWidget);

      // Thêm vào giỏ -> Tổng cộng tính đúng theo giá Giờ vàng (9.000đ + 8% VAT = 9.720đ)
      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();
      expect(find.text(formatMoney(9720)), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Ghi chú món ăn: gợi ý mẫu nhanh F&B khi tạo mới, tự lọc đúng theo Đồ ăn / Đồ uống và chọn gộp nhiều khẩu vị',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(1280, 820));
      SharedPreferences.setMockInitialValues(<String, Object>{});

      Map<String, dynamic>? createdNoteBody;
      final mockCategories = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'category_id': 1,
          'category_name': 'Món nước',
          'food_type': 'FOOD',
        },
        <String, dynamic>{
          'id': 2,
          'category_id': 2,
          'category_name': 'Trà sữa',
          'food_type': 'DRINK',
        },
      ];
      final mockItemNotes = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'content': 'Ít đá',
          'apply_to': 'DRINK',
          'category_id': null,
          'is_active': true,
        },
        <String, dynamic>{
          'id': 2,
          'content': 'Ít cay',
          'apply_to': 'FOOD',
          'category_id': null,
          'is_active': true,
        },
        <String, dynamic>{
          'id': 3,
          'content': 'Không hành',
          'apply_to': 'FOOD',
          'category_id': 1,
          'is_active': true,
        },
        <String, dynamic>{
          'id': 4,
          'content': 'Mang lên trước',
          'apply_to': 'ALL',
          'category_id': null,
          'is_active': true,
        },
      ];

      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/categories')) {
          return http.Response(
            jsonEncode(mockCategories),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/item-notes') && req.method == 'GET') {
          return http.Response(
            jsonEncode(mockItemNotes),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/item-notes') && req.method == 'POST') {
          createdNoteBody = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode(<String, dynamic>{'id': 5, ...createdNoteBody!}),
            201,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/store')) {
          return http.Response(
            jsonEncode(<String, dynamic>{'store_name': 'Restaurant POS'}),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/menu')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'categories': mockCategories,
              'products': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 10,
                  'product_id': 10,
                  'product_name': 'Phở bò tái',
                  'category_id': 1,
                  'category_name': 'Món nước',
                  'food_type': 'FOOD',
                  'price': 55000,
                  'stock_quantity': 12,
                  'tax_percent': 0,
                },
              ],
              'item_notes': mockItemNotes,
              'coupons': <dynamic>[],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/public/tables')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'areas': <dynamic>[],
              'tables': <dynamic>[],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '[]',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      // 1. Trang Quản trị Ghi chú món ăn: bấm mẫu nhanh "Ít đá" tự điền nội dung và chọn "Chỉ Đồ uống" (DRINK)
      final itemNotesMenu = menu
          .expand((g) => g.items)
          .firstWhere((item) => item.path == '/item-notes');
      await tester.pumpWidget(_wrapWithMaterial(CrudPage(itemNotesMenu)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Thêm mới').first);
      await tester.pumpAndSettle();

      expect(
        find.text('Chạm chọn nhanh mẫu ghi chú phổ biến:'),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Ít đá'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();

      expect(createdNoteBody, isNotNull);
      expect(createdNoteBody!['content'], 'Ít đá');
      expect(createdNoteBody!['apply_to'], 'DRINK');

      // 2. Trang Khách hàng: gọi "Phở bò tái" (Đồ ăn) -> chỉ hiện ghi chú Đồ ăn / Tất cả (ẩn "Ít đá"), chọn gộp 2 chip
      await tester.pumpWidget(_wrapWithMaterial(const CustomerHomePage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Ghi chú riêng cho món'));
      await tester.pumpAndSettle();

      expect(find.text('Ghi chú món: Phở bò tái'), findsOneWidget);
      expect(find.text('Ít đá'), findsNothing);
      expect(find.text('Ít cay'), findsOneWidget);
      expect(find.text('Không hành'), findsOneWidget);
      expect(find.text('Mang lên trước'), findsOneWidget);

      await tester.tap(find.text('Ít cay'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Không hành'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lưu ghi chú'));
      await tester.pumpAndSettle();

      expect(find.text('Ghi chú: Ít cay, Không hành'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Lý do xóa/trả: không có nút Thêm mới, hiện mục đã xóa kèm lý do, hỗ trợ Hoàn lại và Xóa luôn kèm kiểm tra liên kết (Xóa / Hủy)',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(1280, 820));
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'admin-jwt',
        'role': 'ADMIN',
        'name': 'Quản trị viên',
      });

      final trashList = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'trash_id': 1,
          'entity_path': 'products',
          'entity_label': 'Mặt hàng',
          'entity_id': 2,
          'record_title': 'Táo đỏ',
          'reason': 'Ngưng kinh doanh món này',
          'deleted_by_name': 'Quản trị viên',
          'details_summary': 'Giá bán: 10000 đ',
          'deleted_at': '2026-12-05T09:30:00Z',
        },
        <String, dynamic>{
          'id': 2,
          'trash_id': 2,
          'entity_path': 'item-notes',
          'entity_label': 'Ghi chú món ăn',
          'entity_id': 5,
          'record_title': 'Ít đá',
          'reason': 'Nhập nhầm thông tin',
          'deleted_by_name': 'Quản trị viên',
          'details_summary': null,
          'deleted_at': '2026-12-05T09:35:00Z',
        },
      ];

      int? restoredTrashId;
      int? permanentlyDeletedTrashId;

      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/void-reasons') && req.method == 'GET') {
          return http.Response(
            jsonEncode(trashList),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/void-reasons/2/restore') && req.method == 'POST') {
          restoredTrashId = 2;
          trashList.removeWhere((e) => e['trash_id'] == 2);
          return http.Response(
            jsonEncode(<String, dynamic>{
              'message': 'Đã hoàn lại Ghi chú món ăn "Ít đá" thành công',
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/void-reasons/1/relations') && req.method == 'GET') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'trash_id': 1,
              'relations': <Map<String, dynamic>>[
                <String, dynamic>{
                  'label': 'Thuộc nhóm hàng: Trái cây › Táo',
                  'count': 1,
                },
                <String, dynamic>{
                  'label': 'Đã xuất hiện trong 2 đơn hàng (tổng 3 phần)',
                  'count': 2,
                  'samples': 'KH-2120, KH-9927',
                  'impact':
                      'Tên món và doanh thu trên hóa đơn cũ vẫn được giữ nguyên an toàn.',
                },
              ],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/void-reasons/1') && req.method == 'DELETE') {
          permanentlyDeletedTrashId = 1;
          trashList.removeWhere((e) => e['trash_id'] == 1);
          return http.Response(
            jsonEncode(<String, dynamic>{
              'message': 'Đã xóa vĩnh viễn Mặt hàng "Táo đỏ"',
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '[]',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      await tester.pumpWidget(_wrapWithMaterial(const VoidReasonsPage()));
      await tester.pumpAndSettle();

      // 1. Không có nút "Thêm mới"
      expect(find.text('Thêm mới'), findsNothing);
      expect(find.text('Táo đỏ'), findsOneWidget);
      expect(find.text('Ngưng kinh doanh món này'), findsOneWidget);
      expect(find.text('Ít đá'), findsOneWidget);
      expect(find.text('Hoàn lại'), findsNWidgets(2));
      expect(find.text('Xóa luôn'), findsNWidgets(2));

      // 2. Bấm "Hoàn lại" cho mục thứ 2 ("Ít đá") -> khôi phục và biến mất khỏi thùng rác
      await tester.tap(find.text('Hoàn lại').last);
      await tester.pumpAndSettle();
      expect(restoredTrashId, 2);
      expect(find.text('Ít đá'), findsNothing);

      // 3. Bấm "Xóa luôn" cho mục "Táo đỏ" -> hiện hộp thoại thông báo liên kết với cái gì + nút "Hủy" và "Xóa"
      await tester.tap(find.text('Xóa luôn').first);
      await tester.pumpAndSettle();

      expect(find.text('Xác nhận xóa luôn'), findsOneWidget);
      expect(find.text('• Thuộc nhóm hàng: Trái cây › Táo'), findsOneWidget);
      expect(
        find.text('• Đã xuất hiện trong 2 đơn hàng (tổng 3 phần)'),
        findsOneWidget,
      );
      expect(find.text('Ví dụ: KH-2120, KH-9927'), findsOneWidget);
      expect(find.text('Hủy'), findsOneWidget);
      expect(find.text('Xóa'), findsOneWidget);

      // Bấm "Hủy" -> đóng hộp thoại, chưa xóa
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(permanentlyDeletedTrashId, isNull);
      expect(find.text('Táo đỏ'), findsOneWidget);

      // Mở lại "Xóa luôn" và bấm "Xóa" -> xóa vĩnh viễn thành công
      await tester.tap(find.text('Xóa luôn').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xóa'));
      await tester.pumpAndSettle();

      expect(permanentlyDeletedTrashId, 1);
      expect(find.text('Táo đỏ'), findsNothing);
      expect(find.text('Chưa có mục nào bị xóa'), findsOneWidget);
      expect(find.text('Thêm mới'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Điện thoại (375x667): hộp thoại Thêm Ghi chú món ăn luôn tải đủ 4 trường (kể cả khi Hot Reload) và vuốt kéo xuống mượt mà',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(375, 667));
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'admin-jwt',
        'role': 'ADMIN',
      });

      // Giả lập trường hợp máy ảo giữ instance MenuItem cũ trước khi Hot Reload
      const staleItemNotesMenu = MenuItem(
        'Ghi chú món ăn',
        '/item-notes',
        '/item-notes',
        Icons.sticky_note_2_outlined,
        <Col>[idCol, Col('content', 'Nội dung')],
      );

      await tester.pumpWidget(_wrapWithMaterial(CrudPage(staleItemNotesMenu)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Thêm mới').first);
      await tester.pumpAndSettle();

      // Vẫn tự động nhận đủ cấu hình mới nhất từ menu.dart (đổi từ "Nội dung" sang "Nội dung ghi chú" + đủ 4 trường)
      expect(find.text('Nội dung ghi chú'), findsWidgets);
      expect(find.text('Áp dụng cho'), findsWidgets);

      // Vuốt kéo từ ngay vùng thẻ gợi ý lên trên để cuộn xuống cuối hộp thoại trên màn hình nhỏ 375x667
      await tester.drag(find.text('Ít đá'), const Offset(0, -240));
      await tester.pumpAndSettle();

      expect(find.text('Nhóm hàng riêng'), findsOneWidget);
      expect(find.text('Trạng thái'), findsOneWidget);
      expect(find.text('Đang sử dụng'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Định dạng Euro chuẩn Đức (15,50 €) và chuyển đổi đa ngôn ngữ DE (mặc định) / EN / VI',
    (WidgetTester tester) async {
      addTearDown(() async {
        await AppI18n.instance.setLang(AppLang.vi);
      });

      expect(formatMoney(15.5), equals('15,50 €'));
      expect(formatMoney(1250), equals('1.250,00 €'));

      SharedPreferences.setMockInitialValues(<String, Object>{});
      await AppI18n.instance.init(defaultLang: AppLang.de);
      expect(AppI18n.instance.value, equals(AppLang.de));

      await tester.pumpWidget(
        ValueListenableBuilder<AppLang>(
          valueListenable: AppI18n.instance,
          builder: (_, lang, _) => MaterialApp(
            home: KeyedSubtree(
              key: ValueKey<AppLang>(lang),
              child: const LoginPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Mặc định Tiếng Đức (Deutsch)
      expect(find.text('Mitarbeiter-Anmeldung'), findsOneWidget);
      expect(find.text('Anmelden'), findsOneWidget);

      // Chuyển sang Tiếng Anh (English)
      await AppI18n.instance.setLang(AppLang.en);
      await tester.pumpAndSettle();
      expect(find.text('Staff Portal Sign In'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);

      // Chuyển sang Tiếng Việt
      await AppI18n.instance.setLang(AppLang.vi);
      await tester.pumpAndSettle();
      expect(find.text('Đăng nhập nội bộ'), findsOneWidget);
      expect(find.text('Đăng nhập'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ReservationsPage trên điện thoại (360x780 & 390x844): cuộn toàn trang, 4 KPI gọn, lọc 1 hàng ngang và hộp thoại xếp bàn không tràn lề (DE/EN/VI)',
    (WidgetTester tester) async {
      addTearDown(() async {
        await AppI18n.instance.setLang(AppLang.vi);
      });

      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/reservations')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'summary': <String, dynamic>{
                'pending': 1,
                'confirmed': 1,
                'seated': 1,
                'today_active': 3,
              },
              'reservations': <Map<String, dynamic>>[
                <String, dynamic>{
                  'reservation_id': 101,
                  'reservation_code': 'RSV-166635',
                  'guest_name': 'Nguyễn Hoa',
                  'guest_phone': '0359011264',
                  'reservation_date': '2026-12-08',
                  'reservation_time': '11:00',
                  'party_size': 2,
                  'area_id': 1,
                  'area_name': 'Sân Vườn Thượng Uyển',
                  'table_id': 1,
                  'table_name': 'Bàn Thượng Uyển G-03',
                  'occasion': 'Bữa tối thân mật',
                  'status': 'CONFIRMED',
                  'items': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'product_name': 'Thăn Ngoại Bò Wagyu A5 Miyazaki Nướng Than Binchotan',
                      'quantity': 1,
                      'unit_price': 53.90,
                    },
                  ],
                },
                <String, dynamic>{
                  'reservation_id': 102,
                  'reservation_code': 'RSV-200999',
                  'guest_name': 'Thomas Müller',
                  'guest_phone': '+49 170 889900',
                  'reservation_date': '2026-12-08',
                  'reservation_time': '19:30',
                  'party_size': 4,
                  'area_id': 2,
                  'area_name': 'Phòng Rượu Bordeaux Private VIP',
                  'status': 'PENDING',
                  'items': const <dynamic>[],
                },
              ],
            }),
            200,
            headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/areas')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{'area_id': 1, 'area_name': 'Sân Vườn Thượng Uyển'},
              <String, dynamic>{'area_id': 2, 'area_name': 'Phòng Rượu Bordeaux Private VIP'},
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/tables')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{
                'table_id': 1,
                'area_id': 1,
                'table_name': 'Bàn Thượng Uyển G-03',
                'capacity': 6,
                'status': 'AVAILABLE',
              },
              <String, dynamic>{
                'table_id': 2,
                'area_id': 2,
                'table_name': 'Phòng VIP Bordeaux 01',
                'capacity': 8,
                'status': 'AVAILABLE',
              },
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{}', 200);
      });

      await _setMobileViewport(tester, size: const Size(360, 780));
      await AppI18n.instance.setLang(AppLang.vi);

      await tester.pumpWidget(
        ValueListenableBuilder<AppLang>(
          valueListenable: AppI18n.instance,
          builder: (_, lang, _) => MaterialApp(
            home: Scaffold(
              body: KeyedSubtree(
                key: ValueKey<AppLang>(lang),
                child: const ReservationsPage(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Cả thẻ đặt bàn đầu tiên lẫn các nút thao tác đều hiển thị rõ trên màn hình điện thoại 360x780
      expect(find.text('RSV-166635'), findsOneWidget);
      expect(find.text('Đổi bàn'), findsOneWidget);
      expect(find.text('Nhận khách'), findsWidgets);

      // Mở hộp thoại xếp bàn trên màn hình hẹp 360px -> tự chọn đúng khu vực & không tràn lề
      await tester.tap(find.text('Đổi bàn'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();

      // Kiểm tra chuyển sang Tiếng Đức (DE) và Tiếng Anh (EN) trên màn hình điện thoại 390x844
      await _setMobileViewport(tester, size: const Size(390, 844));
      await AppI18n.instance.setLang(AppLang.de);
      await tester.pumpAndSettle();
      expect(find.text('Empfang & Reservierungen'), findsOneWidget);
      expect(find.text('RSV-166635'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await AppI18n.instance.setLang(AppLang.en);
      await tester.pumpAndSettle();
      expect(find.text('Host & Reservations'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'LoginPage trên App: bấm Trang khách hàng tự động gọi openExternalUrl mở http://localhost:8084/',
    (WidgetTester tester) async {
      const MethodChannel channel = MethodChannel('app.pos/local_image_picker');
      String? openedUrl;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
        if (call.method == 'openExternalUrl') {
          final Map<dynamic, dynamic>? args =
              call.arguments as Map<dynamic, dynamic>?;
          openedUrl = '${args?['url'] ?? ''}';
          return true;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      await AppI18n.instance.setLang(AppLang.vi);
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Trang khách hàng'), findsOneWidget);
      await tester.tap(find.text('Trang khách hàng'));
      await tester.pumpAndSettle();

      expect(openedUrl, equals('http://localhost:8084/'));
      expect(
        find.textContaining('Website khách hàng đang hoạt động tại'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Mặt hàng: cho phép chọn trực tiếp Mở bán và Món nổi bật trong Chi tiết Mặt hàng và biểu mẫu Chỉnh sửa',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(1440, 900));
      await AppI18n.instance.setLang(AppLang.vi);
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'staff-jwt',
        'role': 'ADMIN',
      });

      final List<Map<String, dynamic>> putBodies = <Map<String, dynamic>>[];

      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/categories')) {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{'id': 1, 'category_name': 'Tráng Miệng Nghệ Thuật'},
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/products') && req.method == 'GET') {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{
                'id': 7,
                'product_name': 'Quả Cầu Cacao Đắk Lắk 72%',
                'product_code': 'DES-01',
                'category_id': 1,
                'price': 9.8,
                'cost_price': 3.2,
                'stock_quantity': 35,
                'low_stock_threshold': 5,
                'is_available': 1,
                'is_featured': 0,
                'dietary_tags': 'Signature',
                'description': 'Vỏ chocolate đen đơn nguồn Đắk Lắk 72%.',
              },
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/products/7') && req.method == 'PUT') {
          final decoded = jsonDecode(req.body) as Map<String, dynamic>;
          putBodies.add(decoded);
          return http.Response(
            jsonEncode(<String, String>{'message': 'Đã cập nhật'}),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '[]',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      final productsItem = menu
          .expand((g) => g.items)
          .firstWhere((item) => item.path == '/products');
      await tester.pumpWidget(_wrapWithMaterial(CrudPage(productsItem)));
      await tester.pumpAndSettle();

      // Cuộn ngang tới nút Xem chi tiết và mở hộp thoại Chi tiết Mặt hàng
      final eyeBtn = find.byIcon(Icons.visibility_outlined).first;
      await tester.ensureVisible(eyeBtn);
      await tester.pumpAndSettle();
      await tester.tap(eyeBtn);
      await tester.pumpAndSettle();

      expect(find.text('Chi tiết Mặt hàng'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Đang mở bán'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Tạm ngưng bán'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Món thường'),
        ),
        findsOneWidget,
      );

      // Cuộn tới nút chọn và bấm chọn Tạm ngưng bán + Món nổi bật ngay trong Chi tiết Mặt hàng
      final pauseOption = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Tạm ngưng bán'),
      );
      await tester.ensureVisible(pauseOption);
      await tester.tap(pauseOption);
      await tester.pumpAndSettle();

      final featuredOption = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(InkWell, 'Món nổi bật'),
      );
      await tester.ensureVisible(featuredOption.first);
      await tester.tap(featuredOption.first);
      await tester.pumpAndSettle();

      expect(
        putBodies.any((b) => b['is_available'] == 0),
        isTrue,
      );
      expect(
        putBodies.any((b) => b['is_featured'] == 1),
        isTrue,
      );

      // Chuyển sang biểu mẫu Chỉnh sửa Mặt hàng từ nút Chỉnh sửa trong hộp thoại Chi tiết
      await tester.tap(find.text('Chỉnh sửa'));
      await tester.pumpAndSettle();

      expect(find.text('Chỉnh sửa Mặt hàng'), findsOneWidget);
      expect(find.text('Đang mở bán'), findsWidgets);
      expect(find.text('Món thường'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Đã bỏ Đánh giá khách hàng khỏi menu và Hộp thư liên hệ cho phép chọn trực tiếp 4 trạng thái xử lý',
    (WidgetTester tester) async {
      await _setMobileViewport(tester, size: const Size(1440, 900));
      await AppI18n.instance.setLang(AppLang.vi);
      SharedPreferences.setMockInitialValues(<String, Object>{
        'token': 'staff-jwt',
        'role': 'ADMIN',
      });

      final allPaths = menu.expand((g) => g.items).map((i) => i.path).toList();
      expect(allPaths.contains('/reviews'), isFalse);

      final List<Map<String, dynamic>> putBodies = <Map<String, dynamic>>[];

      Api.httpClient = MockClient((http.Request req) async {
        final path = req.url.path;
        if (path.endsWith('/contacts') && req.method == 'GET') {
          return http.Response(
            jsonEncode(<Map<String, dynamic>>[
              <String, dynamic>{
                'id': 1,
                'full_name': 'Hoàng Gia Bảo',
                'phone': '0903112233',
                'email': 'giabao@enterprise.vn',
                'subject': 'Đặt tiệc VIP',
                'message': 'Tư vấn phòng Bordeaux VIP tối thứ Sáu.',
                'status': 'REPLIED',
                'admin_reply_note': 'Đã gọi xác nhận thực đơn VIP với khách.',
              },
            ]),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (path.endsWith('/contacts/1') && req.method == 'PUT') {
          final decoded = jsonDecode(req.body) as Map<String, dynamic>;
          putBodies.add(decoded);
          return http.Response(
            jsonEncode(<String, String>{'message': 'Đã cập nhật'}),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          '[]',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      final contactsItem = menu
          .expand((g) => g.items)
          .firstWhere((item) => item.path == '/contacts');
      await tester.pumpWidget(_wrapWithMaterial(CrudPage(contactsItem)));
      await tester.pumpAndSettle();

      // Hộp thư liên hệ không có nút Thêm mới và hiển thị đúng nhãn Đã phản hồi (không phải Đang xử lý)
      expect(find.text('Thêm mới'), findsNothing);
      expect(find.text('Đã phản hồi'), findsWidgets);
      expect(find.text('Đang xử lý'), findsNothing);

      // Mở hộp thoại Chỉnh sửa Hộp thư liên hệ
      final editBtn = find.byIcon(Icons.edit_outlined).first;
      await tester.ensureVisible(editBtn);
      await tester.pumpAndSettle();
      await tester.tap(editBtn);
      await tester.pumpAndSettle();

      expect(find.text('Chỉnh sửa Hộp thư liên hệ'), findsOneWidget);
      expect(find.text('Mới nhận'), findsWidgets);
      expect(find.text('Đã xem'), findsWidgets);
      expect(find.text('Đã phản hồi'), findsWidgets);
      expect(find.text('Đã lưu trữ'), findsWidgets);

      // Chọn trạng thái Đã lưu trữ và bấm Lưu thay đổi
      final archivedTile = find.widgetWithText(InkWell, 'Đã lưu trữ').last;
      await tester.tap(archivedTile);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();

      expect(putBodies, isNotEmpty);
      expect(putBodies.last['status'], equals('ARCHIVED'));
      expect(tester.takeException(), isNull);
    },
  );
}
