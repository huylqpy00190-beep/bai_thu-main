import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class Api {
  // Ưu tiên 1: Biến môi trường truyền lúc build (--dart-define=API_BASE=... hoặc API_URL=...)
  static const String _envBase = String.fromEnvironment('API_BASE');
  static const String _envUrl = String.fromEnvironment('API_URL');

  // Ưu tiên 2: Khi chạy Web release (Nginx/Docker proxy /api -> backend:8080)
  // Ưu tiên 3: Khi chạy dev trực tiếp trên máy cá nhân (cổng 8082 từ docker-compose)
  static const String _localDevBase = 'http://localhost:8082';

  /// Callback kích hoạt khi Backend trả 401 trên phiên nội bộ để xóa AuthStore & về /login (BUG-24)
  static FutureOr<void> Function()? onUnauthorized;

  static String get base {
    if (_envBase.isNotEmpty) return _envBase;
    if (_envUrl.isNotEmpty) return _envUrl;
    if (kIsWeb && kReleaseMode) return '/api';
    return _localDevBase;
  }

  static const Duration _timeout = Duration(seconds: 15);
  static http.Client httpClient = http.Client();

  static Future<Map<String, String>> _authHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    return <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Map<String, String> _publicHeaders() => const <String, String>{
        'Content-Type': 'application/json',
      };

  static Uri _buildUri(
    String path, [
    Map<String, String>? queryParameters,
  ]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final targetBase = base;
    final fullUrl = targetBase.endsWith('/')
        ? '${targetBase.substring(0, targetBase.length - 1)}$normalizedPath'
        : '$targetBase$normalizedPath';

    final parsed = Uri.parse(fullUrl);
    if (queryParameters == null || queryParameters.isEmpty) {
      return parsed;
    }
    return parsed.replace(
      queryParameters: <String, String>{
        ...parsed.queryParameters,
        ...queryParameters,
      },
    );
  }

  static Future<dynamic> _send(
    Future<http.Response> Function(Uri uri) requestBuilder,
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    try {
      final uri = _buildUri(path, queryParameters);
      final response = await requestBuilder(uri).timeout(_timeout);
      return _handle(response);
    } on TimeoutException {
      throw 'Kết nối tới máy chủ quá thời gian chờ (15 giây). Vui lòng kiểm tra mạng và thử lại.';
    } on http.ClientException {
      throw 'Không thể kết nối tới máy chủ. Vui lòng kiểm tra kết nối mạng hoặc trạng thái dịch vụ Backend.';
    } catch (e) {
      if (e is String) rethrow;
      throw 'Lỗi kết nối mạng không xác định. Vui lòng thử lại.';
    }
  }

  static dynamic _handle(http.Response r) {
    final body = utf8.decode(r.bodyBytes).trim();
    dynamic data;
    try {
      data = body.isEmpty ? null : jsonDecode(body);
    } on FormatException {
      if (r.statusCode == 404) {
        throw 'Không tìm thấy đường dẫn API (${r.request?.url.path ?? ''}). Hãy kiểm tra lại dịch vụ Backend.';
      }
      if (r.statusCode == 502 || r.statusCode == 503 || r.statusCode == 504) {
        throw 'Máy chủ tạm thời không phản hồi (HTTP ${r.statusCode}). Vui lòng thử lại sau giây lát.';
      }
      if (r.statusCode >= 400) {
        throw 'Máy chủ trả lỗi HTTP ${r.statusCode}: ${body.isEmpty ? 'không có nội dung' : body}';
      }
      throw 'Phản hồi từ máy chủ không đúng định dạng dữ liệu JSON.';
    }

    if (r.statusCode >= 400) {
      final reqPath = r.request?.url.path ?? '';
      final isAuthAttempt =
          reqPath.endsWith('/login') || reqPath.endsWith('/register');
      final isPublicRoute = reqPath.contains('/public/');
      if (r.statusCode == 401 && !isAuthAttempt && !isPublicRoute) {
        SharedPreferences.getInstance().then((prefs) async {
          await prefs.remove('token');
          await prefs.remove('name');
          await prefs.remove('role');
          await prefs.remove('permissions');
          onUnauthorized?.call();
        });
      }
      final serverMessage = data is Map ? data['error'] : null;
      if (serverMessage != null && serverMessage.toString().trim().isNotEmpty) {
        throw serverMessage.toString();
      }
      if (r.statusCode == 401) {
        throw 'Phiên đăng nhập đã hết hạn hoặc chưa hợp lệ. Vui lòng đăng nhập lại.';
      }
      if (r.statusCode == 403) {
        throw 'Tài khoản của bạn không có quyền thực hiện thao tác này.';
      }
      if (r.statusCode == 404) {
        throw 'Không tìm thấy dữ liệu yêu cầu.';
      }
      if (r.statusCode >= 500) {
        throw 'Hệ thống đang gặp sự cố (HTTP ${r.statusCode}). Vui lòng thử lại sau.';
      }
      throw 'Không thể thực hiện yêu cầu (HTTP ${r.statusCode}).';
    }
    return data;
  }

  static Map<String, dynamic> _asMap(dynamic data, String fallbackError) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) {
      return data.map((k, v) => MapEntry(k.toString(), v));
    }
    throw fallbackError;
  }

  // ---------- NHÓM API QUẢN TRỊ / NHÂN VIÊN (CÓ TOKEN) ----------

  static Future<dynamic> get(
    String p, {
    Map<String, String>? queryParameters,
  }) async =>
      _send(
        (uri) async => httpClient.get(uri, headers: await _authHeaders()),
        p,
        queryParameters: queryParameters,
      );

  static Future<dynamic> post(String p, Map b) async => _send(
        (uri) async => httpClient.post(
          uri,
          headers: await _authHeaders(),
          body: jsonEncode(b),
        ),
        p,
      );

  static Future<dynamic> put(String p, Map b) async => _send(
        (uri) async => httpClient.put(
          uri,
          headers: await _authHeaders(),
          body: jsonEncode(b),
        ),
        p,
      );

  static Future<dynamic> delete(String p, [Map? body]) async => _send(
        (uri) async => httpClient.delete(
          uri,
          headers: await _authHeaders(),
          body: body == null ? null : jsonEncode(body),
        ),
        p,
      );

  static Future<Map<String, dynamic>> checkoutOrder(
    int orderId,
    int methodId, {
    String? couponCode,
  }) async {
    final cleanCoupon = couponCode?.trim() ?? '';
    final data = await post(
      '/orders/$orderId/checkout',
      <String, dynamic>{
        'method_id': methodId,
        if (cleanCoupon.isNotEmpty) 'coupon_code': cleanCoupon,
      },
    );
    return _asMap(data, 'Dữ liệu phản hồi thanh toán không hợp lệ.');
  }

  static Future<Map<String, dynamic>> checkoutTable(
    int tableId,
    int methodId, {
    String? couponCode,
  }) async {
    final cleanCoupon = couponCode?.trim() ?? '';
    final data = await post(
      '/tables/$tableId/checkout',
      <String, dynamic>{
        'method_id': methodId,
        if (cleanCoupon.isNotEmpty) 'coupon_code': cleanCoupon,
      },
    );
    return _asMap(data, 'Dữ liệu phản hồi thanh toán bàn không hợp lệ.');
  }

  // ---------- NHÓM API CÔNG KHAI / KHÁCH HÀNG (KHÔNG TOKEN) ----------

  static Future<dynamic> publicGet(
    String p, {
    Map<String, String>? queryParameters,
  }) async =>
      _send(
        (uri) => httpClient.get(uri, headers: _publicHeaders()),
        p,
        queryParameters: queryParameters,
      );

  static Future<dynamic> publicPost(String p, Map<String, dynamic> b) async =>
      _send(
        (uri) => httpClient.post(
          uri,
          headers: _publicHeaders(),
          body: jsonEncode(b),
        ),
        p,
      );

  static Future<Map<String, dynamic>> getPublicStore() async {
    final data = await publicGet('/public/store');
    return _asMap(data, 'Không đọc được thông tin cửa hàng.');
  }

  static Future<Map<String, dynamic>> getPublicMenu({
    int? categoryId,
    String? query,
  }) async {
    final qp = <String, String>{};
    if (categoryId != null && categoryId > 0) {
      qp['category_id'] = '$categoryId';
    }
    final cleanQuery = query?.trim() ?? '';
    if (cleanQuery.isNotEmpty) {
      qp['q'] = cleanQuery;
    }
    final data = await publicGet(
      '/public/menu',
      queryParameters: qp.isEmpty ? null : qp,
    );
    return _asMap(data, 'Không đọc được danh sách thực đơn.');
  }

  static Future<Map<String, dynamic>> getPublicTables() async {
    final data = await publicGet('/public/tables');
    return _asMap(data, 'Không đọc được danh sách bàn.');
  }

  static Future<Map<String, dynamic>> createPublicOrder({
    required int tableId,
    List<Map<String, dynamic>> items = const <Map<String, dynamic>>[],
    String orderType = 'DINE_IN',
    String? customerName,
    String? customerPhone,
    String? note,
    String? clientToken,
    String? couponCode,
  }) async {
    final payload = <String, dynamic>{
      'table_id': tableId,
      'order_type': orderType,
      'items': items,
    };
    final cleanName = customerName?.trim() ?? '';
    final cleanPhone = customerPhone?.trim() ?? '';
    final cleanNote = note?.trim() ?? '';
    final cleanToken = clientToken?.trim() ?? '';
    final cleanCoupon = couponCode?.trim() ?? '';
    if (cleanName.isNotEmpty) payload['customer_name'] = cleanName;
    if (cleanPhone.isNotEmpty) payload['customer_phone'] = cleanPhone;
    if (cleanNote.isNotEmpty) payload['note'] = cleanNote;
    if (cleanToken.isNotEmpty) payload['client_token'] = cleanToken;
    if (cleanCoupon.isNotEmpty) payload['coupon_code'] = cleanCoupon;

    final data = await publicPost('/public/orders', payload);
    return _asMap(data, 'Phản hồi gửi yêu cầu gọi món không hợp lệ.');
  }

  static Future<Map<String, dynamic>> createPosOrder({
    required int tableId,
    required List<Map<String, dynamic>> items,
    String? note,
    int? checkoutMethodId,
    String? couponCode,
  }) async {
    final cleanCoupon = couponCode?.trim() ?? '';
    final payload = <String, dynamic>{
      'table_id': tableId,
      'items': items,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      if (checkoutMethodId != null && checkoutMethodId > 0)
        'checkout_method_id': checkoutMethodId,
      if (cleanCoupon.isNotEmpty) 'coupon_code': cleanCoupon,
    };
    final data = await post('/orders', payload);
    return _asMap(data, 'Phản hồi lưu đơn POS không hợp lệ.');
  }

  static Future<Map<String, dynamic>> getPublicOrder(
    Object orderIdOrCode, {
    String? clientToken,
  }) async {
    final raw = '$orderIdOrCode'.trim();
    if (raw.isEmpty) {
      throw 'Vui lòng nhập mã đơn hàng cần tra cứu.';
    }
    final encoded = Uri.encodeComponent(raw);
    final cleanToken = clientToken?.trim() ?? '';
    final data = await publicGet(
      '/public/orders/$encoded',
      queryParameters: cleanToken.isEmpty
          ? null
          : <String, String>{'client_token': cleanToken},
    );
    return _asMap(data, 'Không đọc được trạng thái đơn hàng.');
  }

  static Future<Map<String, dynamic>> getOrderDetail(Object orderIdOrCode) async {
    final raw = '$orderIdOrCode'.trim();
    if (raw.isEmpty) {
      throw 'Thiếu mã đơn hàng.';
    }
    final encoded = Uri.encodeComponent(raw);
    final data = await get('/public/orders/$encoded');
    return _asMap(data, 'Không đọc được chi tiết đơn hàng.');
  }

  static String resolveMediaUrl(Object? rawUrl) {
    final raw = '${rawUrl ?? ''}'.trim();
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://') ||
        raw.startsWith('https://') ||
        raw.startsWith('data:image/')) {
      return raw;
    }
    if (raw.startsWith('/')) {
      final b = base;
      return b.endsWith('/') ? '${b.substring(0, b.length - 1)}$raw' : '$b$raw';
    }
    return raw;
  }

  static Future<String> uploadProductImage({
    required String filename,
    required List<int> bytes,
  }) async {
    final res = await post('/uploads/image', <String, dynamic>{
      'filename': filename,
      'data_base64': base64Encode(bytes),
    });
    final map = _asMap(res, 'Phản hồi tải ảnh lên không hợp lệ.');
    final url = '${map['url'] ?? ''}'.trim();
    if (url.isEmpty) {
      throw 'Máy chủ không trả về đường dẫn hình ảnh.';
    }
    return url;
  }
}
