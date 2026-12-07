// backend/test/e2e_luxury_sync_test.dart
import 'dart:convert';
import 'dart:io';

class _Res {
  final int status;
  final dynamic body;
  _Res(this.status, this.body);
}

Future<_Res> _call(
  HttpClient client,
  String method,
  String base,
  String path, {
  String? token,
  String? clientToken,
  Map<String, dynamic>? jsonBody,
}) async {
  final req = await client.openUrl(method, Uri.parse('$base$path'));
  req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
  if (token != null && token.isNotEmpty) {
    req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
  }
  if (clientToken != null && clientToken.isNotEmpty) {
    req.headers.set('X-Client-Token', clientToken);
  }
  if (jsonBody != null) {
    req.add(utf8.encode(jsonEncode(jsonBody)));
  }
  final resp = await req.close();
  final raw = await utf8.decoder.bind(resp).join();
  dynamic decoded;
  try {
    decoded = raw.isEmpty ? null : jsonDecode(raw);
  } catch (_) {
    decoded = raw;
  }
  return _Res(resp.statusCode, decoded);
}

void _assert(bool cond, String msg) {
  if (!cond) {
    throw StateError('E2E FAILED: $msg');
  }
}

Future<void> main() async {
  final env = Platform.environment;
  final base = env['TEST_API_BASE'] ?? 'http://127.0.0.1:8080';
  final adminEmail = (env['ADMIN_EMAIL'] ?? 'admin@restaurant.local').trim();
  final adminPassword = env['ADMIN_PASSWORD'] ?? 'Admin123456';
  final http = HttpClient();

  try {
    print('=== BẮT ĐẦU KIỂM THỬ ĐỒNG BỘ E2E (CUSTOMER WEB <-> REST API <-> ADMIN/POS) ===');

    // 1. Kiểm tra Public Showcase & Menu Filter
    final showcase = await _call(http, 'GET', base, '/public/showcase');
    _assert(showcase.status == 200, 'GET /public/showcase phải trả 200');
    final featured = (showcase.body['featured_products'] as List?) ?? [];
    _assert(featured.isNotEmpty, 'Showcase phải có danh sách món nổi bật từ MySQL');

    final firstDishId = featured.first['product_id'];
    final detail = await _call(http, 'GET', base, '/public/products/$firstDishId');
    _assert(detail.status == 200, 'GET /public/products/$firstDishId phải trả 200');
    _assert(detail.body['pairings'] is List, 'Chi tiết món phải kèm gợi ý kết hợp');
    print('✔ [PASS] Public Showcase, Menu Filtering & Dish Atelier Detail hoạt động chuẩn');

    // 2. Kiểm tra Availability & Đặt bàn trực tuyến kèm món đặt trước
    final tomorrow = DateTime.now()
        .add(const Duration(days: 1))
        .toIso8601String()
        .substring(0, 10);
    final avail = await _call(
      http,
      'GET',
      base,
      '/public/reservations/availability?date=$tomorrow&party_size=4',
    );
    _assert(avail.status == 200, 'Availability API phải trả 200');
    final slots = (avail.body['slots'] as List?) ?? [];
    _assert(slots.isNotEmpty, 'Phải trả về danh sách khung giờ đặt bàn');

    const guestClientToken = 'ct_e2e_luxury_test_998877';
    final createRes = await _call(
      http,
      'POST',
      base,
      '/public/reservations',
      clientToken: guestClientToken,
      jsonBody: <String, dynamic>{
        'guest_name': 'Thực Khách E2E Luxury',
        'guest_phone': '0918889999',
        'guest_email': 'e2e.guest@lameetlua.vn',
        'reservation_date': tomorrow,
        'reservation_time': '19:30',
        'party_size': 4,
        'occasion': 'Kỷ niệm ngày cưới',
        'dietary_notes': 'Không đậu phộng',
        'special_requests': 'Bàn góc yên tĩnh gần cửa sổ',
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'product_id': firstDishId,
            'quantity': 2,
            'note': 'Medium Rare',
          },
        ],
      },
    );
    _assert(
      createRes.status == 201,
      'POST /public/reservations phải trả 201 (thực tế: ${createRes.status} ${createRes.body})',
    );
    final resCode = '${createRes.body['reservation_code']}';
    final resId = createRes.body['reservation_id'];
    _assert(resCode.startsWith('RSV-'), 'Mã đặt bàn phải có tiền tố RSV-');

    // 3. Kiểm tra bảo mật cô lập phiên tra cứu giữa các khách hàng
    final unauthorizedLookup = await _call(
      http,
      'GET',
      base,
      '/public/reservations/$resCode',
      clientToken: 'ct_other_device_hacker',
    );
    _assert(
      unauthorizedLookup.status == 403,
      'Thiết bị khác không có client_token/SĐT phải bị chặn 403',
    );

    final ownerLookup = await _call(
      http,
      'GET',
      base,
      '/public/reservations/$resCode',
      clientToken: guestClientToken,
    );
    _assert(ownerLookup.status == 200, 'Chủ sở hữu phiếu đặt bàn tra cứu phải trả 200');
    print('✔ [PASS] Đặt bàn trực tuyến ($resCode) & Bảo mật cô lập client_token đạt chuẩn');

    // 4. Kiểm tra chặn truy cập Admin trái phép (RBAC 401)
    final unauthAdmin = await _call(http, 'GET', base, '/reservations');
    _assert(unauthAdmin.status == 401, 'GET /reservations không JWT phải trả 401');

    // 5. Admin đăng nhập -> Duyệt xếp bàn -> Nhận khách sang POS -> Thanh toán giải phóng bàn
    final login = await _call(
      http,
      'POST',
      base,
      '/login',
      jsonBody: <String, dynamic>{
        'email': adminEmail,
        'password': adminPassword,
      },
    );
    _assert(login.status == 200, 'Admin đăng nhập phải thành công');
    final adminJwt = '${login.body['token']}';

    final adminResList = await _call(
      http,
      'GET',
      base,
      '/reservations?q=$resCode',
      token: adminJwt,
    );
    _assert(adminResList.status == 200, 'Admin đọc danh sách đặt bàn phải trả 200');
    final foundList = (adminResList.body['reservations'] as List?) ?? [];
    _assert(foundList.length == 1, 'Admin phải thấy ngay lịch đặt bàn mới từ Customer Web');

    final publicTables = await _call(http, 'GET', base, '/public/tables');
    final availableTable = ((publicTables.body['tables'] as List?) ?? []).firstWhere(
      (t) => t['status'] == 'AVAILABLE',
    );
    final targetTableId = availableTable['table_id'];

    final confirmRes = await _call(
      http,
      'PUT',
      base,
      '/reservations/$resId',
      token: adminJwt,
      jsonBody: <String, dynamic>{
        'status': 'CONFIRMED',
        'table_id': targetTableId,
        'admin_note': 'Đã chuẩn bị rượu vang & nến bàn VIP',
      },
    );
    _assert(confirmRes.status == 200, 'Admin duyệt & xếp bàn phải trả 200');

    // Khách kiểm tra lại trên Website thấy trạng thái CONFIRMED & tên bàn
    final afterConfirmLookup = await _call(
      http,
      'GET',
      base,
      '/public/reservations/$resCode',
      clientToken: guestClientToken,
    );
    _assert(
      afterConfirmLookup.body['status'] == 'CONFIRMED',
      'Customer Web phải nhận trạng thái CONFIRMED đồng bộ',
    );

    // Khách tới nhà hàng -> Admin bấm "Nhận khách -> Mở POS"
    final seatRes = await _call(
      http,
      'POST',
      base,
      '/reservations/$resId/seat',
      token: adminJwt,
      jsonBody: <String, dynamic>{'table_id': targetTableId},
    );
    _assert(
      seatRes.status == 200,
      'Chuyển đặt bàn sang đơn POS phải trả 200 (thực tế: ${seatRes.status} ${seatRes.body})',
    );
    final posOrderId = seatRes.body['order_id'];
    _assert(posOrderId != null, 'Phải sinh ra order_id thực trên POS');

    // Thu ngân thanh toán đơn POS để hoàn tất chu trình & mở trống lại bàn
    final methods = await _call(http, 'GET', base, '/payment-methods', token: adminJwt);
    final methodId = ((methods.body as List).first)['method_id'];
    final checkout = await _call(
      http,
      'POST',
      base,
      '/orders/$posOrderId/checkout',
      token: adminJwt,
      jsonBody: <String, dynamic>{'method_id': methodId},
    );
    _assert(checkout.status == 200, 'Thanh toán đơn POS từ đặt bàn phải trả 200');
    await _call(
      http,
      'PUT',
      base,
      '/reservations/$resId',
      token: adminJwt,
      jsonBody: <String, dynamic>{'status': 'COMPLETED'},
    );
    print('✔ [PASS] Luồng khép kín: Đặt bàn Web -> Admin Duyệt -> Mở đơn POS -> Thanh toán hoàn tất');

    // 6. Kiểm tra Validation & Đồng bộ Form Liên hệ sang Hộp thư Admin
    final badContact = await _call(
      http,
      'POST',
      base,
      '/public/contacts',
      jsonBody: <String, dynamic>{
        'full_name': 'A',
        'email': 'invalid-email',
        'message': 'Ngắn',
      },
    );
    _assert(badContact.status == 400, 'Form liên hệ sai dữ liệu phải bị chặn 400');

    final goodContact = await _call(
      http,
      'POST',
      base,
      '/public/contacts',
      jsonBody: <String, dynamic>{
        'full_name': 'Hoàng Gia Bảo',
        'phone': '0903112233',
        'email': 'giabao@enterprise.vn',
        'subject': 'Đặt phòng VIP tiếp đối tác 10 khách',
        'message': 'Tôi muốn đặt phòng rượu Bordeaux VIP tối thứ Sáu tuần tới kèm thực đơn Wagyu.',
      },
    );
    _assert(goodContact.status == 201, 'Gửi liên hệ hợp lệ phải trả 201');
    final contactId = goodContact.body['id'];

    final adminContacts = await _call(
      http,
      'GET',
      base,
      '/contacts?q=Hoàng',
      token: adminJwt,
    );
    _assert(
      adminContacts.status == 200 && (adminContacts.body as List).isNotEmpty,
      'Admin phải nhìn thấy tin nhắn liên hệ mới trong Hộp thư',
    );
    await _call(
      http,
      'PUT',
      base,
      '/contacts/$contactId',
      token: adminJwt,
      jsonBody: <String, dynamic>{
        'status': 'REPLIED',
        'admin_reply_note': 'Đã gọi xác nhận thực đơn VIP với khách.',
      },
    );
    print('✔ [PASS] Form Liên hệ kiểm tra dữ liệu & đồng bộ sang Hộp thư Admin đạt 100%');

    print('=== TOÀN BỘ KIỂM THỬ TÍCH HỢP E2E ĐẠT 100% ===');
  } finally {
    http.close(force: true);
  }
}
