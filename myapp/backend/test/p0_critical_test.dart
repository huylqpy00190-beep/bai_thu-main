// backend/test/p0_critical_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:mysql1/mysql1.dart';

class _HttpRes {
  final int statusCode;
  final dynamic body;
  _HttpRes(this.statusCode, this.body);
}

Future<_HttpRes> _req(
  HttpClient client,
  String method,
  String baseUrl,
  String path, {
  String? token,
  Map<String, dynamic>? jsonBody,
}) async {
  final uri = Uri.parse('$baseUrl$path');
  final request = await client.openUrl(method, uri);
  request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
  if (token != null && token.isNotEmpty) {
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
  }
  if (jsonBody != null) {
    request.add(utf8.encode(jsonEncode(jsonBody)));
  }
  final response = await request.close();
  final raw = await utf8.decoder.bind(response).join();
  dynamic parsed;
  try {
    parsed = raw.isEmpty ? null : jsonDecode(raw);
  } catch (_) {
    parsed = raw;
  }
  return _HttpRes(response.statusCode, parsed);
}

void _expect(bool condition, String message) {
  if (!condition) {
    throw StateError('KIỂM THỬ THẤT BẠI: $message');
  }
}

Future<void> main() async {
  final env = Platform.environment;
  final baseUrl = env['TEST_API_BASE'] ?? 'http://127.0.0.1:8080';
  final adminEmail = (env['ADMIN_EMAIL'] ?? 'admin@restaurant.local').trim();
  final adminPassword = env['ADMIN_PASSWORD'] ?? 'Admin123456';

  final dbSettings = ConnectionSettings(
    host: env['DB_HOST'] ?? 'db',
    port: int.tryParse(env['DB_PORT'] ?? '3306') ?? 3306,
    user: env['DB_USER'] ?? 'root',
    password: env['DB_PASS'] ?? '',
    db: env['DB_NAME'] ?? 'restaurant_pos',
    characterSet: CharacterSet.UTF8MB4,
  );

  final http = HttpClient();
  MySqlConnection? db;

  int? testTaxId;
  int? testCategoryId;
  int? testProductId;
  int? testAreaId;
  int? testTableId;
  int? openedSessionId;
  bool closedExistingSession = false;
  final createdOrderIds = <int>[];
  final pausedHappyHourIds = <int>[];

  try {
    print('=== BẮT ĐẦU BỘ KIỂM THỬ NHÓM 1A (P0 CRITICAL) ===');
    db = await MySqlConnection.connect(dbSettings);

    // 1. Kiểm thử CRIT-01: Chặn tự đăng ký trái phép khi hệ thống đã có user
    final unauthReg = await _req(
      http,
      'POST',
      baseUrl,
      '/register',
      jsonBody: <String, dynamic>{
        'name': 'Kẻ Tấn Công',
        'email': 'attacker_${DateTime.now().millisecondsSinceEpoch}@test.local',
        'password': 'AttackerPassword123',
      },
    );
    _expect(
      unauthReg.statusCode == 403,
      '[CRIT-01] POST /register không có token phải trả 403, nhận được: ${unauthReg.statusCode}',
    );
    print('✔ [PASS] CRIT-01: Đã chặn đăng ký trái phép qua /register (HTTP 403)');

    // 2. Đăng nhập tài khoản ADMIN hợp lệ & xác nhận trả danh sách permissions
    final loginRes = await _req(
      http,
      'POST',
      baseUrl,
      '/login',
      jsonBody: <String, dynamic>{
        'email': adminEmail,
        'password': adminPassword,
      },
    );
    _expect(
      loginRes.statusCode == 200 && loginRes.body is Map,
      'Đăng nhập Admin thất bại: ${loginRes.statusCode} ${loginRes.body}',
    );
    final token = '${loginRes.body['token'] ?? ''}';
    final adminUid = int.parse('${loginRes.body['id']}');
    _expect(token.isNotEmpty, 'Token đăng nhập rỗng');
    _expect(
      loginRes.body['permissions'] is List &&
          (loginRes.body['permissions'] as List).isNotEmpty,
      'POST /login phải trả về danh sách permissions',
    );
    print('✔ [PASS] Auth: Đăng nhập Admin (#$adminUid) và nạp permissions thành công');

    // 3. Chuẩn bị dữ liệu thử nghiệm có gắn thuế VAT 10%
    final taxInsert = await db.query(
      'INSERT INTO tax_rates(tax_name, tax_percent, is_active) VALUES(?, ?, TRUE)',
      <Object?>['[TEST-P0] VAT 10%', 10],
    );
    testTaxId = taxInsert.insertId;

    final catInsert = await db.query(
      "INSERT INTO categories(category_name, food_type, tax_rate_id, is_active) VALUES(?, 'FOOD', ?, TRUE)",
      <Object?>['[TEST-P0] Nhóm kiểm thử', testTaxId],
    );
    testCategoryId = catInsert.insertId;

    final prodInsert = await db.query(
      '''INSERT INTO products(category_id, product_name, price, stock_quantity, is_available)
         VALUES(?, ?, 100000, 20, TRUE)''',
      <Object?>[testCategoryId, '[TEST-P0] Món kiểm thử VAT 10%'],
    );
    testProductId = prodInsert.insertId;

    final areaInsert = await db.query(
      'INSERT INTO table_areas(area_name) VALUES(?)',
      <Object?>['[TEST-P0] Khu kiểm thử'],
    );
    testAreaId = areaInsert.insertId;

    final tblInsert = await db.query(
      "INSERT INTO dining_tables(area_id, table_name, capacity, status) VALUES(?, ?, 4, 'AVAILABLE')",
      <Object?>[testAreaId, 'P0-T1'],
    );
    testTableId = tblInsert.insertId;

    // 4. Kiểm thử CRIT-02: GET /products bắt buộc trả về tax_percent chính xác (= 10)
    final prodsRes = await _req(
      http,
      'GET',
      baseUrl,
      '/products?q=%5BTEST-P0%5D',
      token: token,
    );
    _expect(
      prodsRes.statusCode == 200 && prodsRes.body is List,
      '[CRIT-02] GET /products thất bại: ${prodsRes.statusCode}',
    );
    final matchedProd = (prodsRes.body as List)
        .cast<Map>()
        .firstWhere((p) => '${p['id']}' == '$testProductId');
    final returnedTax = double.tryParse('${matchedProd['tax_percent']}') ?? -1;
    _expect(
      returnedTax == 10.0,
      '[CRIT-02] GET /products phải trả về tax_percent = 10.0, nhận được: ${matchedProd['tax_percent']}',
    );
    print('✔ [PASS] CRIT-02: GET /products trả về chính xác tax_percent = 10%');

    // 5. Lấy ID phương thức Tiền mặt và Chuyển khoản
    final methodsRes = await _req(
      http,
      'GET',
      baseUrl,
      '/payment-methods',
      token: token,
    );
    _expect(
      methodsRes.statusCode == 200 && methodsRes.body is List,
      'Không lấy được payment-methods',
    );
    final methods = (methodsRes.body as List).cast<Map>();
    final cashMethod = methods.firstWhere(
      (m) => '${m['method_name']}'.toLowerCase().contains('tiền mặt'),
      orElse: () => methods.first,
    );
    final transferMethod = methods.firstWhere(
      (m) => !'${m['method_name']}'.toLowerCase().contains('tiền mặt'),
      orElse: () => methods.last,
    );
    final cashMethodId = int.parse('${cashMethod['id']}');
    final transferMethodId = int.parse('${transferMethod['id']}');

    // Đảm bảo chưa có ca mở cũ trước khi mở ca test
    final curSession = await _req(
      http,
      'GET',
      baseUrl,
      '/sessions/current',
      token: token,
    );
    if (curSession.statusCode == 200) {
      await _req(
        http,
        'POST',
        baseUrl,
        '/sessions/close',
        token: token,
        jsonBody: <String, dynamic>{},
      );
      closedExistingSession = true;
    }

    final openSessionRes = await _req(
      http,
      'POST',
      baseUrl,
      '/sessions/open',
      token: token,
      jsonBody: <String, dynamic>{'opening_balance': 500000},
    );
    _expect(
      openSessionRes.statusCode == 201,
      'Mở ca làm việc thất bại: ${openSessionRes.body}',
    );
    openedSessionId = int.tryParse('${openSessionRes.body['id']}');

    // Cô lập ảnh hưởng của Giờ vàng toàn cục đang bật trong cửa hàng khi đo lường VAT thuần (BUG-19)
    final activeHhRows = await db.query(
      'SELECT happy_hour_id FROM happy_hours WHERE deleted_at IS NULL AND COALESCE(is_active, TRUE) = TRUE',
    );
    for (final row in activeHhRows) {
      final hid = int.tryParse('${row['happy_hour_id']}');
      if (hid != null) pausedHappyHourIds.add(hid);
    }
    if (pausedHappyHourIds.isNotEmpty) {
      final ph = pausedHappyHourIds.map((_) => '?').join(',');
      await db.query(
        'UPDATE happy_hours SET is_active = FALSE WHERE happy_hour_id IN ($ph)',
        pausedHappyHourIds,
      );
    }

    // 6. Kiểm thử CRIT-03: POST /orders gắn đúng mã POS-..., đúng cashier_id và tính đủ VAT
    final posOrder1 = await _req(
      http,
      'POST',
      baseUrl,
      '/orders',
      token: token,
      jsonBody: <String, dynamic>{
        'table_id': testTableId,
        'items': <Map<String, dynamic>>[
          <String, dynamic>{'product_id': testProductId, 'quantity': 1},
        ],
        'note': '[TEST-P0] Đơn Tiền mặt',
        'checkout_method_id': cashMethodId,
      },
    );
    _expect(
      posOrder1.statusCode == 201 && posOrder1.body is Map,
      '[CRIT-03] POST /orders thất bại: ${posOrder1.statusCode} ${posOrder1.body}',
    );
    final order1Obj = posOrder1.body['order'] as Map;
    createdOrderIds.add(int.parse('${posOrder1.body['id']}'));

    _expect(
      '${order1Obj['order_code']}'.startsWith('POS-'),
      '[CRIT-03] Đơn nội bộ phải có mã POS-..., nhận được: ${order1Obj['order_code']}',
    );
    _expect(
      int.parse('${order1Obj['cashier_id']}') == adminUid,
      '[CRIT-03] cashier_id phải bằng $adminUid, nhận được: ${order1Obj['cashier_id']}',
    );
    _expect(
      double.parse('${order1Obj['total_amount']}') == 110000.0,
      '[CRIT-02] Tổng tiền (100k + 10% VAT) phải bằng 110000, nhận được: ${order1Obj['total_amount']}',
    );
    _expect(
      '${order1Obj['status']}' == 'COMPLETED',
      'Đơn truyền checkout_method_id phải được chốt COMPLETED nguyên tử ngay',
    );
    print(
      '✔ [PASS] CRIT-02 & CRIT-03: POST /orders sinh mã ${order1Obj['order_code']}, cashier_id=$adminUid, tổng có VAT=110.000đ',
    );

    // Tạo thêm 1 đơn thanh toán bằng Chuyển khoản (110.000đ) để kiểm tra tách dòng tiền đóng ca
    if (transferMethodId != cashMethodId) {
      final posOrder2 = await _req(
        http,
        'POST',
        baseUrl,
        '/orders',
        token: token,
        jsonBody: <String, dynamic>{
          'table_id': testTableId,
          'items': <Map<String, dynamic>>[
            <String, dynamic>{'product_id': testProductId, 'quantity': 1},
          ],
          'note': '[TEST-P0] Đơn Chuyển khoản',
          'checkout_method_id': transferMethodId,
        },
      );
      _expect(posOrder2.statusCode == 201, 'Tạo đơn chuyển khoản thất bại');
      createdOrderIds.add(int.parse('${posOrder2.body['id']}'));
    }

    // 7. Kiểm thử CRIT-03 (Đóng ca): expected_closing_balance chỉ cộng Tiền mặt (500k + 110k = 610k)
    final closeRes = await _req(
      http,
      'POST',
      baseUrl,
      '/sessions/close',
      token: token,
      jsonBody: <String, dynamic>{'actual_balance': 610000},
    );
    _expect(
      closeRes.statusCode == 200 && closeRes.body is Map,
      '[CRIT-03] Đóng ca thất bại: ${closeRes.statusCode} ${closeRes.body}',
    );
    final expectedCash =
        double.parse('${closeRes.body['expected_closing_balance']}');
    final nonCash = double.parse('${closeRes.body['non_cash_sales']}');
    _expect(
      expectedCash == 610000.0,
      '[CRIT-03] Tiền mặt kỳ vọng phải là 610000.0 (500k đầu ca + 110k tiền mặt), nhận được: $expectedCash',
    );
    if (transferMethodId != cashMethodId) {
      _expect(
        nonCash == 110000.0,
        '[CRIT-03] Doanh thu không tiền mặt phải là 110000.0, nhận được: $nonCash',
      );
    }
    print(
      '✔ [PASS] CRIT-03: Chốt ca tách chuẩn Tiền mặt ($expectedCash đ) và Chuyển khoản ($nonCash đ)',
    );

    print('=== TẤT CẢ KIỂM THỬ NHÓM 1A (P0 BACKEND) ĐỀU ĐẠT 100% ===');
  } finally {
    // Dọn dẹp sạch 100% dữ liệu kiểm thử để không ảnh hưởng số liệu cửa hàng
    if (db != null) {
      try {
        for (final oid in createdOrderIds) {
          await db.query('DELETE FROM payments WHERE order_id = ?', <Object?>[oid]);
          await db.query(
            'DELETE FROM inventory_transactions WHERE order_id = ?',
            <Object?>[oid],
          );
          await db.query(
            'DELETE FROM activity_logs WHERE entity_type = ? AND entity_id = ?',
            <Object?>['orders', oid],
          );
          await db.query('DELETE FROM order_items WHERE order_id = ?', <Object?>[oid]);
          await db.query('DELETE FROM orders WHERE order_id = ?', <Object?>[oid]);
        }
        if (openedSessionId != null) {
          await db.query(
            'DELETE FROM work_sessions WHERE session_id = ?',
            <Object?>[openedSessionId],
          );
        }
        if (testTableId != null) {
          await db.query(
            'DELETE FROM dining_tables WHERE table_id = ?',
            <Object?>[testTableId],
          );
        }
        if (testAreaId != null) {
          await db.query(
            'DELETE FROM table_areas WHERE area_id = ?',
            <Object?>[testAreaId],
          );
        }
        if (testProductId != null) {
          await db.query(
            'DELETE FROM products WHERE product_id = ?',
            <Object?>[testProductId],
          );
        }
        if (testCategoryId != null) {
          await db.query(
            'DELETE FROM categories WHERE category_id = ?',
            <Object?>[testCategoryId],
          );
        }
        if (testTaxId != null) {
          await db.query(
            'DELETE FROM tax_rates WHERE tax_rate_id = ?',
            <Object?>[testTaxId],
          );
        }
        if (pausedHappyHourIds.isNotEmpty) {
          final ph = pausedHappyHourIds.map((_) => '?').join(',');
          await db.query(
            'UPDATE happy_hours SET is_active = TRUE WHERE happy_hour_id IN ($ph)',
            pausedHappyHourIds,
          );
        }
        if (closedExistingSession) {
          print('Lưu ý: Đã đóng ca cũ trước khi chạy test.');
        }
      } catch (cleanupErr) {
        print('Cảnh báo khi dọn dữ liệu test: $cleanupErr');
      }
      await db.close();
    }
    http.close(force: true);
  }
}
