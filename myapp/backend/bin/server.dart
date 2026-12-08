// backend/bin/server.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:bcrypt/bcrypt.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:mysql1/mysql1.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

part 'luxury_module.dart';

final Map<String, String> env = Platform.environment;

const String _defaultDevJwtSecret = 'dev-secret-dai-it-nhat-32-ky-tu-nhe';

final String secret = (() {
  final raw = (env['JWT_SECRET'] ?? '').trim();
  final isProd = (env['APP_ENV'] ?? '').trim().toLowerCase() == 'production';
  if (raw.isEmpty ||
      raw == 'pos_secret_key_2024' ||
      raw == _defaultDevJwtSecret) {
    if (isProd) {
      throw StateError(
        'APP_ENV=production yêu cầu cấu hình JWT_SECRET riêng biệt (>= 16 ký tự).',
      );
    }
    print(
      'CẢNH BÁO BẢO MẬT: Đang dùng JWT_SECRET mặc định cho môi trường dev. Hãy đặt JWT_SECRET mạnh trong file .env khi vận hành thực tế.',
    );
    return raw.isEmpty ? _defaultDevJwtSecret : raw;
  }
  if (isProd && raw.length < 16) {
    throw StateError('JWT_SECRET trên production cần tối thiểu 16 ký tự.');
  }
  return raw;
})();

final String dbName = (() {
  final n = env['DB_NAME'] ?? 'restaurant_pos';
  return RegExp(r'^[A-Za-z0-9_]+$').hasMatch(n) ? n : 'restaurant_pos';
})();

// ======================= REAL-TIME (WEBSOCKET) =======================

final Set<WebSocketChannel> _posClients = <WebSocketChannel>{};

void notifyPos(String type, [Map<String, dynamic>? extra]) {
  final message = jsonEncode(<String, dynamic>{
    'type': type,
    'timestamp': DateTime.now().toIso8601String(),
    if (extra != null) ...extra,
  });
  final disconnected = <WebSocketChannel>[];
  for (final client in _posClients) {
    try {
      client.sink.add(message);
    } catch (_) {
      disconnected.add(client);
    }
  }
  _posClients.removeAll(disconnected);

  // Đồng bộ an toàn các tín hiệu công khai sang Customer Website
  if (type == 'STORE_UPDATED' || type == 'REFRESH') {
    notifyPublic('STORE_UPDATED');
  } else if (type == 'DATA_CHANGED') {
    final entity = '${extra?['entity'] ?? ''}';
    if (<String>{'products', 'categories', 'happy-hours', 'coupons', 'spices', 'item-notes'}.contains(entity)) {
      notifyPublic('MENU_UPDATED', <String, dynamic>{'entity': entity});
    } else if (<String>{'tables', 'areas'}.contains(entity)) {
      notifyPublic('TABLES_UPDATED', <String, dynamic>{'entity': entity});
    } else if (<String>{'reviews', 'events'}.contains(entity)) {
      notifyPublic('STORE_UPDATED', <String, dynamic>{'entity': entity});
    }
  } else if (type == 'NEW_ORDER' || type == 'ORDER_PAID') {
    notifyPublic('TABLES_UPDATED');
  }
}

// ======================= TIỆN ÍCH =======================

final Map<String, List<DateTime>> _rateLimitBuckets =
    <String, List<DateTime>>{};

String _clientIpOf(Request req) {
  final realIp = (req.headers['x-real-ip'] ?? '').trim();
  if (realIp.isNotEmpty) return realIp;
  final fwd = (req.headers['x-forwarded-for'] ?? '').trim();
  if (fwd.isNotEmpty) return fwd.split(',').first.trim();
  final connInfo = req.context['shelf.io.connection_info'];
  if (connInfo is HttpConnectionInfo) {
    return connInfo.remoteAddress.address;
  }
  return 'local';
}

bool _isRateLimited(
  String bucketKey, {
  required int maxAttempts,
  required Duration window,
  bool recordHit = true,
}) {
  final now = DateTime.now();
  final cutoff = now.subtract(window);
  final list = _rateLimitBuckets.putIfAbsent(bucketKey, () => <DateTime>[]);
  list.removeWhere((t) => t.isBefore(cutoff));
  if (list.length >= maxAttempts) {
    return true;
  }
  if (recordHit) {
    list.add(now);
  }
  if (_rateLimitBuckets.length > 5000) {
    _rateLimitBuckets.removeWhere((_, v) {
      v.removeWhere((t) => t.isBefore(cutoff));
      return v.isEmpty;
    });
  }
  return false;
}

void _clearRateLimit(String bucketKey) {
  _rateLimitBuckets.remove(bucketKey);
}

String? _detectImageExtension(List<int> bytes) {
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A) {
    return 'png';
  }
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'jpg';
  }
  if (bytes.length >= 6 &&
      bytes[0] == 0x47 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x38 &&
      (bytes[4] == 0x37 || bytes[4] == 0x39) &&
      bytes[5] == 0x61) {
    return 'gif';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'webp';
  }
  return null;
}

bool _isValidIpv4OrHost(String value) {
  final v = value.trim();
  if (v.isEmpty || v.length > 100) return false;
  final ipv4 = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$')
      .firstMatch(v);
  if (ipv4 != null) {
    for (var i = 1; i <= 4; i++) {
      final octet = int.tryParse(ipv4.group(i)!) ?? -1;
      if (octet < 0 || octet > 255) return false;
    }
    return true;
  }
  if (RegExp(r'^[\d.]+$').hasMatch(v)) {
    return false;
  }
  return RegExp(r'^[a-zA-Z0-9]([a-zA-Z0-9.-]{0,98}[a-zA-Z0-9])?$').hasMatch(v);
}

int? _parseHhMmToMinutes(String raw) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})(?::(\d{2}))?$').firstMatch(raw.trim());
  if (m == null) return null;
  final hh = int.tryParse(m.group(1)!) ?? -1;
  final mm = int.tryParse(m.group(2)!) ?? -1;
  if (hh < 0 || hh > 23 || mm < 0 || mm > 59) return null;
  return hh * 60 + mm;
}

String? _validateCrudPayload(
  String path,
  Map<String, dynamic> body, {
  required bool isCreate,
}) {
  String? requireNonEmptyText(String key, String label, {int maxLen = 150}) {
    if (!isCreate && !body.containsKey(key)) return null;
    final val = '${body[key] ?? ''}'.trim();
    if (val.isEmpty) return '$label không được để trống';
    if (val.length > maxLen) return '$label tối đa $maxLen ký tự';
    body[key] = val;
    return null;
  }

  String? checkNumber(
    String key,
    String label, {
    bool requiredOnCreate = false,
    double minVal = 0,
    double? maxVal,
    bool strictlyPositive = false,
  }) {
    if (!body.containsKey(key) || body[key] == null || '${body[key]}'.trim().isEmpty) {
      if (isCreate && requiredOnCreate) {
        return 'Vui lòng nhập $label';
      }
      return null;
    }
    final numVal = double.tryParse('${body[key]}');
    if (numVal == null || numVal.isNaN || numVal.isInfinite) {
      return '$label phải là số hợp lệ';
    }
    if (strictlyPositive && numVal <= 0) {
      return '$label phải lớn hơn 0';
    }
    if (numVal < minVal) {
      return '$label không được nhỏ hơn ${minVal == minVal.roundToDouble() ? minVal.toInt() : minVal}';
    }
    if (maxVal != null && numVal > maxVal) {
      return '$label không được vượt quá ${maxVal == maxVal.roundToDouble() ? maxVal.toInt() : maxVal}';
    }
    return null;
  }

  switch (path) {
    case 'products':
      return requireNonEmptyText('product_name', 'Tên mặt hàng', maxLen: 200) ??
          checkNumber('price', 'Giá bán', requiredOnCreate: true, minVal: 0) ??
          checkNumber('cost_price', 'Giá vốn', minVal: 0) ??
          checkNumber('stock_quantity', 'Tồn kho', minVal: 0) ??
          checkNumber('low_stock_threshold', 'Ngưỡng cảnh báo tồn', minVal: 0);
    case 'categories':
      final nameErr =
          requireNonEmptyText('category_name', 'Tên nhóm hàng', maxLen: 150);
      if (nameErr != null) return nameErr;
      if (body.containsKey('food_type') && body['food_type'] != null) {
        final ft = '${body['food_type']}'.trim().toUpperCase();
        if (!<String>{'FOOD', 'DRINK', 'OTHER'}.contains(ft)) {
          return 'Phân loại nhóm hàng không hợp lệ';
        }
        body['food_type'] = ft;
      }
      return null;
    case 'tax-rates':
      return requireNonEmptyText('tax_name', 'Tên loại thuế', maxLen: 100) ??
          checkNumber(
            'tax_percent',
            'Thuế suất (%)',
            requiredOnCreate: true,
            minVal: 0,
            maxVal: 100,
          );
    case 'spices':
      return requireNonEmptyText('spice_name', 'Tên gia vị', maxLen: 100) ??
          checkNumber('extra_price', 'Giá cộng thêm', minVal: 0);
    case 'item-notes':
      final contentErr =
          requireNonEmptyText('content', 'Nội dung ghi chú', maxLen: 255);
      if (contentErr != null) return contentErr;
      if (body.containsKey('apply_to') && body['apply_to'] != null) {
        final at = '${body['apply_to']}'.trim().toUpperCase();
        if (!<String>{'ALL', 'FOOD', 'DRINK', 'OTHER', 'CATEGORY'}
            .contains(at)) {
          return 'Phạm vi áp dụng ghi chú không hợp lệ';
        }
        body['apply_to'] = at;
      }
      return null;
    case 'happy-hours':
      final err = requireNonEmptyText('name', 'Tên khung giờ vàng', maxLen: 150) ??
          checkNumber(
            'discount_percent',
            'Phần trăm giảm giá',
            requiredOnCreate: true,
            minVal: 0.01,
            maxVal: 100,
            strictlyPositive: true,
          );
      if (err != null) return err;
      if (isCreate || body.containsKey('start_time') || body.containsKey('end_time')) {
        final st = _parseHhMmToMinutes('${body['start_time'] ?? ''}');
        final et = _parseHhMmToMinutes('${body['end_time'] ?? ''}');
        if (st == null || et == null) {
          return 'Giờ bắt đầu và giờ kết thúc phải đúng định dạng HH:MM';
        }
        if (st == et) {
          return 'Giờ kết thúc không được trùng giờ bắt đầu';
        }
      }
      return null;
    case 'areas':
      return requireNonEmptyText('area_name', 'Tên khu vực', maxLen: 100);
    case 'tables':
      final err = requireNonEmptyText('table_name', 'Tên bàn', maxLen: 50) ??
          checkNumber('capacity', 'Sức chứa', minVal: 1, maxVal: 100);
      if (err != null) return err;
      if (body.containsKey('status') && body['status'] != null) {
        final st = '${body['status']}'.trim().toUpperCase();
        if (!<String>{'AVAILABLE', 'OCCUPIED', 'RESERVED', 'DISABLED'}
            .contains(st)) {
          return 'Trạng thái bàn không hợp lệ';
        }
        body['status'] = st;
      }
      return null;
    case 'payment-methods':
      return requireNonEmptyText(
        'method_name',
        'Tên hình thức thanh toán',
        maxLen: 100,
      );
    case 'customers':
      final err =
          requireNonEmptyText('full_name', 'Tên khách hàng', maxLen: 150);
      if (err != null) return err;
      if (body.containsKey('phone') && '${body['phone'] ?? ''}'.trim().isNotEmpty) {
        final p = '${body['phone']}'.trim();
        if (!RegExp(r'^\+?[0-9() .-]{8,20}$').hasMatch(p)) {
          return 'Số điện thoại khách hàng không hợp lệ';
        }
        body['phone'] = p;
      }
      if (body.containsKey('email') && '${body['email'] ?? ''}'.trim().isNotEmpty) {
        final em = '${body['email']}'.trim();
        if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(em) ||
            em.length > 150) {
          return 'Email khách hàng không hợp lệ';
        }
        body['email'] = em;
      }
      return null;
    case 'coupons':
      final err = requireNonEmptyText('code', 'Mã giảm giá', maxLen: 50) ??
          checkNumber(
            'discount_value',
            'Giá trị giảm',
            requiredOnCreate: true,
            minVal: 0.01,
            strictlyPositive: true,
          ) ??
          checkNumber('min_order', 'Đơn hàng tối thiểu', minVal: 0) ??
          checkNumber('max_uses', 'Số lượt dùng tối đa', minVal: 0);
      if (err != null) return err;
      final rawType = '${body['discount_type'] ?? 'PERCENT'}'.trim().toUpperCase();
      final dtype = rawType == 'FIXED' ? 'AMOUNT' : rawType;
      if (body.containsKey('discount_type')) {
        if (dtype != 'PERCENT' && dtype != 'AMOUNT') {
          return 'Loại giảm giá chỉ chấp nhận PERCENT hoặc AMOUNT';
        }
        body['discount_type'] = dtype;
      }
      if (dtype == 'PERCENT' && body.containsKey('discount_value')) {
        final dv = double.tryParse('${body['discount_value']}') ?? 0;
        if (dv > 100) {
          return 'Phần trăm mã giảm giá không được vượt quá 100%';
        }
      }
      return null;
    case 'devices':
      final err = requireNonEmptyText('device_name', 'Tên thiết bị', maxLen: 100);
      if (err != null) return err;
      if (body.containsKey('ip_address') &&
          '${body['ip_address'] ?? ''}'.trim().isNotEmpty) {
        final ip = '${body['ip_address']}'.trim();
        if (!_isValidIpv4OrHost(ip)) {
          return 'Địa chỉ IP / Host thiết bị không hợp lệ';
        }
        body['ip_address'] = ip;
      }
      return null;
    case 'contacts':
      final contactErr =
          requireNonEmptyText('full_name', 'Họ tên người gửi', maxLen: 150) ??
              requireNonEmptyText('email', 'Email liên hệ', maxLen: 150) ??
              requireNonEmptyText('message', 'Nội dung liên hệ', maxLen: 2000);
      if (contactErr != null) return contactErr;
      if (body.containsKey('status') && body['status'] != null) {
        final st = '${body['status']}'.trim().toUpperCase();
        if (!<String>{'NEW', 'READ', 'REPLIED', 'ARCHIVED'}.contains(st)) {
          return 'Trạng thái hộp thư liên hệ không hợp lệ';
        }
        body['status'] = st;
      }
      return null;
    case 'reviews':
      return requireNonEmptyText('author_name', 'Tên thực khách', maxLen: 150) ??
          requireNonEmptyText('content', 'Nội dung đánh giá', maxLen: 1500) ??
          checkNumber('rating', 'Số sao đánh giá', minVal: 1, maxVal: 5);
    case 'events':
      return requireNonEmptyText('title', 'Tiêu đề sự kiện', maxLen: 200);
  }
  return null;
}

const Map<String, String> _corsHeaders = <String, String>{
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'access-control-allow-headers':
      'Origin, Content-Type, Authorization, Accept, X-Client-Token',
};

Middleware cors() => (Handler inner) => (Request req) async {
      if (req.url.path == 'ws' || req.url.path.endsWith('/ws')) {
        return inner(req);
      }
      if (req.method == 'OPTIONS') {
        return Response.ok('', headers: _corsHeaders);
      }
      final resp = await inner(req);
      return resp.change(headers: <String, String>{
        ..._corsHeaders,
        ...resp.headers,
      });
    };

Response js(int code, Object? body) => Response(
      code,
      body: jsonEncode(_j(body)),
      headers: const <String, String>{
        'content-type': 'application/json; charset=utf-8',
      },
    );

Object? _j(Object? v) {
  if (v == null || v is num || v is String || v is bool) return v;
  if (v is Blob) return utf8.decode(v.toBytes(), allowMalformed: true);
  if (v is List) return v.map(_j).toList();
  if (v is Map) return v.map((k, val) => MapEntry(k.toString(), _j(val)));
  if (v is DateTime) return v.toIso8601String();
  if (v is Duration) {
    String t(int n) => n.toString().padLeft(2, '0');
    return '${t(v.inHours)}:${t(v.inMinutes % 60)}:${t(v.inSeconds % 60)}';
  }
  return v.toString();
}

Map<String, dynamic> toJson(Map<String, dynamic> m) =>
    m.map((k, v) => MapEntry(k, _j(v)));

Future<Map<String, dynamic>> readJson(Request r) async {
  final s = await r.readAsString();
  if (s.trim().isEmpty) return <String, dynamic>{};
  final decoded = jsonDecode(s);
  if (decoded is Map<String, dynamic>) return decoded;
  if (decoded is Map) {
    return decoded.map((k, v) => MapEntry(k.toString(), v));
  }
  throw const FormatException('JSON object expected');
}

double _roundMoney(num value) => double.parse(value.toStringAsFixed(2));

bool _isDbTrue(Object? value) =>
    value == true || value == 1 || value?.toString() == '1';

// ======================= DATABASE (CÓ AUTO-RECONNECT) =======================

class Db {
  final ConnectionSettings settings;
  MySqlConnection? _connection;
  DateTime _lastUsedAt = DateTime.fromMillisecondsSinceEpoch(0);
  Future<void> _tail = Future<void>.value();

  Db(this.settings, [this._connection]) {
    if (_connection != null) {
      _lastUsedAt = DateTime.now();
    }
  }

  bool _isConnectionFailure(Object error) {
    if (error is SocketException || error is TimeoutException) return true;
    final msg = error.toString().toLowerCase();
    return msg.contains('closed') ||
        msg.contains('broken pipe') ||
        msg.contains('connection reset') ||
        msg.contains('cannot write to socket') ||
        msg.contains('lost connection') ||
        msg.contains('gone away') ||
        msg.contains('bad state');
  }

  Future<void> _discardConnection() async {
    final old = _connection;
    _connection = null;
    if (old != null) {
      try {
        await old.close();
      } catch (_) {}
    }
  }

  Future<MySqlConnection> _ensureConnection() async {
    final now = DateTime.now();
    if (_connection != null) {
      if (now.difference(_lastUsedAt) > const Duration(seconds: 45)) {
        try {
          await _connection!.query('SELECT 1');
          _lastUsedAt = DateTime.now();
          return _connection!;
        } catch (e) {
          print('Kết nối MySQL nhàn rỗi đã đóng, đang tự động kết nối lại... ($e)');
          await _discardConnection();
        }
      } else {
        return _connection!;
      }
    }

    final fresh = await MySqlConnection.connect(settings);
    _connection = fresh;
    _lastUsedAt = DateTime.now();
    return fresh;
  }

  Future<T> _run<T>(Future<T> Function() f) {
    final run = _tail.then((_) => f());
    _tail = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<List<Map<String, dynamic>>> q(
    String sql, [
    List<Object?> p = const <Object?>[],
  ]) =>
      _run(() async {
        try {
          final conn = await _ensureConnection();
          final res =
              (await conn.query(sql, p)).map((r) => r.toColumnMap()).toList();
          _lastUsedAt = DateTime.now();
          return res;
        } catch (e) {
          if (_isConnectionFailure(e)) {
            print('Phát hiện đứt kết nối MySQL khi đọc, thử kết nối lại 1 lần...');
            await _discardConnection();
            final conn = await _ensureConnection();
            final res =
                (await conn.query(sql, p)).map((r) => r.toColumnMap()).toList();
            _lastUsedAt = DateTime.now();
            return res;
          }
          rethrow;
        }
      });

  Future<int?> exec(String sql, [List<Object?> p = const <Object?>[]]) =>
      _run(() async {
        try {
          final conn = await _ensureConnection();
          final id = (await conn.query(sql, p)).insertId;
          _lastUsedAt = DateTime.now();
          return id;
        } catch (e) {
          if (_isConnectionFailure(e)) {
            print('Phát hiện đứt kết nối MySQL khi ghi, thử kết nối lại 1 lần...');
            await _discardConnection();
            final conn = await _ensureConnection();
            final id = (await conn.query(sql, p)).insertId;
            _lastUsedAt = DateTime.now();
            return id;
          }
          rethrow;
        }
      });

  Future<T> transaction<T>(Future<T> Function(DbTx tx) action) => _run(() async {
        MySqlConnection conn = await _ensureConnection();
        try {
          await conn.query('START TRANSACTION');
        } catch (e) {
          if (_isConnectionFailure(e)) {
            await _discardConnection();
            conn = await _ensureConnection();
            await conn.query('START TRANSACTION');
          } else {
            rethrow;
          }
        }
        try {
          final result = await action(DbTx(conn));
          await conn.query('COMMIT');
          _lastUsedAt = DateTime.now();
          return result;
        } catch (e) {
          if (_isConnectionFailure(e)) {
            await _discardConnection();
          } else {
            try {
              await conn.query('ROLLBACK');
            } catch (_) {
              await _discardConnection();
            }
          }
          rethrow;
        }
      });
}

class DbTx {
  final MySqlConnection connection;
  DbTx(this.connection);

  Future<List<Map<String, dynamic>>> q(
    String sql, [
    List<Object?> p = const <Object?>[],
  ]) async =>
      (await connection.query(sql, p)).map((r) => r.toColumnMap()).toList();

  Future<int?> exec(String sql, [List<Object?> p = const <Object?>[]]) async =>
      (await connection.query(sql, p)).insertId;
}

Future<Db> connect() async {
  final host = env['DB_HOST'] ?? 'localhost';
  final port = int.tryParse(env['DB_PORT'] ?? '3306') ?? 3306;
  final user = env['DB_USER'] ?? 'root';
  final pass = env['DB_PASS'] ?? '';
  final settings = ConnectionSettings(
    host: host,
    port: port,
    user: user,
    password: pass,
    db: dbName,
    characterSet: CharacterSet.UTF8MB4,
  );

  for (var i = 0; i < 30; i++) {
    try {
      final conn = await MySqlConnection.connect(settings);
      print('Đã kết nối MySQL thành công! Database: $dbName');
      return Db(settings, conn);
    } catch (e) {
      print('Đang chờ MySQL... ($e)');
      await Future<void>.delayed(const Duration(seconds: 3));
    }
  }
  throw Exception('Không kết nối được MySQL');
}

Future<void> _ensureColumn(
  Db db,
  String table,
  String column,
  String definition,
) async {
  final exists = await db.q(
    '''SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = ? AND TABLE_NAME = ? AND COLUMN_NAME = ?
       LIMIT 1''',
    <Object?>[dbName, table, column],
  );
  if (exists.isEmpty) {
    await db.q('ALTER TABLE $table ADD COLUMN $column $definition');
  }
}

Future<void> _ensureNullableColumn(
  Db db,
  String table,
  String column,
  String definition,
) async {
  final rows = await db.q(
    '''SELECT IS_NULLABLE FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = ? AND TABLE_NAME = ? AND COLUMN_NAME = ?
       LIMIT 1''',
    <Object?>[dbName, table, column],
  );
  if (rows.isNotEmpty && '${rows.first['IS_NULLABLE']}'.toUpperCase() == 'NO') {
    await db.q('ALTER TABLE $table MODIFY COLUMN $column $definition');
  }
}

Future<void> initDatabase(Db db) async {
  print('Đang khởi tạo database...');

  final tables = <String>[
    'CREATE TABLE IF NOT EXISTS schema_versions (version INT PRIMARY KEY) ENGINE=InnoDB',

    '''CREATE TABLE IF NOT EXISTS roles (
      role_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      role_name VARCHAR(50) NOT NULL UNIQUE,
      description VARCHAR(255)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS users (
      user_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      full_name VARCHAR(150) NOT NULL,
      email VARCHAR(150) NOT NULL UNIQUE,
      password_hash VARCHAR(255) NOT NULL,
      phone VARCHAR(20),
      is_active BOOLEAN DEFAULT TRUE,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
      INDEX (email),
      INDEX (is_active)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS permissions (
      permission_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      permission_code VARCHAR(100) NOT NULL UNIQUE,
      permission_name VARCHAR(150) NOT NULL
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS user_roles (
      user_id BIGINT NOT NULL,
      role_id BIGINT NOT NULL,
      PRIMARY KEY (user_id, role_id),
      FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
      FOREIGN KEY (role_id) REFERENCES roles(role_id) ON DELETE CASCADE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS role_permissions (
      role_id BIGINT NOT NULL,
      permission_id BIGINT NOT NULL,
      PRIMARY KEY (role_id, permission_id),
      FOREIGN KEY (role_id) REFERENCES roles(role_id) ON DELETE CASCADE,
      FOREIGN KEY (permission_id) REFERENCES permissions(permission_id) ON DELETE CASCADE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS tax_rates (
      tax_rate_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      tax_name VARCHAR(100) NOT NULL,
      tax_percent DECIMAL(5,2) NOT NULL DEFAULT 0,
      is_active BOOLEAN DEFAULT TRUE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS categories (
      category_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      category_name VARCHAR(150) NOT NULL,
      parent_id BIGINT NULL,
      food_type ENUM('FOOD','DRINK','OTHER') DEFAULT 'FOOD',
      tax_rate_id BIGINT NULL,
      description TEXT,
      is_active BOOLEAN DEFAULT TRUE,
      FOREIGN KEY (parent_id) REFERENCES categories(category_id) ON DELETE SET NULL,
      FOREIGN KEY (tax_rate_id) REFERENCES tax_rates(tax_rate_id) ON DELETE SET NULL,
      INDEX (is_active)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS products (
      product_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      category_id BIGINT NOT NULL,
      product_name VARCHAR(200) NOT NULL,
      product_code VARCHAR(50) UNIQUE,
      description TEXT,
      price DECIMAL(15,2) NOT NULL DEFAULT 0,
      cost_price DECIMAL(15,2) DEFAULT 0,
      stock_quantity DECIMAL(12,2) DEFAULT 0,
      low_stock_threshold DECIMAL(12,2) DEFAULT 0,
      image_url VARCHAR(500),
      is_available BOOLEAN DEFAULT TRUE,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
      FOREIGN KEY (category_id) REFERENCES categories(category_id),
      INDEX (product_code),
      INDEX (is_available)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS table_areas (
      area_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      area_name VARCHAR(100) NOT NULL,
      description VARCHAR(255)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS dining_tables (
      table_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      area_id BIGINT NOT NULL,
      table_name VARCHAR(50) NOT NULL,
      capacity INT DEFAULT 4,
      status ENUM('AVAILABLE','OCCUPIED','RESERVED','DISABLED') DEFAULT 'AVAILABLE',
      FOREIGN KEY (area_id) REFERENCES table_areas(area_id),
      UNIQUE (area_id, table_name),
      INDEX (status)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS customers (
      customer_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      full_name VARCHAR(150) NOT NULL,
      phone VARCHAR(20) UNIQUE,
      email VARCHAR(150),
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      INDEX (phone)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS orders (
      order_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      order_code VARCHAR(50) NOT NULL UNIQUE,
      table_id BIGINT NULL,
      customer_id BIGINT NULL,
      cashier_id BIGINT NOT NULL,
      subtotal DECIMAL(15,2) DEFAULT 0,
      tax_amount DECIMAL(15,2) DEFAULT 0,
      discount_amount DECIMAL(15,2) DEFAULT 0,
      total_amount DECIMAL(15,2) DEFAULT 0,
      status ENUM('OPEN','CONFIRMED','PREPARING','SERVED','COMPLETED','CANCELLED') DEFAULT 'OPEN',
      note TEXT,
      client_token VARCHAR(100) NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      completed_at DATETIME NULL,
      INDEX (order_code),
      INDEX (created_at),
      INDEX (status),
      FOREIGN KEY (table_id) REFERENCES dining_tables(table_id),
      FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
      FOREIGN KEY (cashier_id) REFERENCES users(user_id)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS order_items (
      order_item_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      order_id BIGINT NOT NULL,
      product_id BIGINT NOT NULL,
      product_name VARCHAR(200) NOT NULL,
      quantity DECIMAL(10,2) NOT NULL DEFAULT 1,
      unit_price DECIMAL(15,2) NOT NULL,
      tax_percent DECIMAL(5,2) DEFAULT 0,
      discount_amount DECIMAL(15,2) DEFAULT 0,
      total_price DECIMAL(15,2) NOT NULL,
      status ENUM('NEW','PREPARING','SERVED','CANCELLED') DEFAULT 'NEW',
      note TEXT,
      FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
      FOREIGN KEY (product_id) REFERENCES products(product_id),
      INDEX (order_id)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS payment_methods (
      method_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      method_name VARCHAR(100) NOT NULL,
      is_active BOOLEAN DEFAULT TRUE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS payments (
      payment_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      order_id BIGINT NOT NULL,
      method_id BIGINT NOT NULL,
      amount DECIMAL(15,2) NOT NULL,
      status ENUM('PENDING','SUCCESS','FAILED','REFUNDED') DEFAULT 'PENDING',
      transaction_code VARCHAR(150),
      paid_at DATETIME NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (order_id) REFERENCES orders(order_id),
      FOREIGN KEY (method_id) REFERENCES payment_methods(method_id),
      INDEX (order_id),
      INDEX (status)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS void_reasons (
      reason_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      reason_name VARCHAR(150) NOT NULL,
      is_active BOOLEAN DEFAULT TRUE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS activity_logs (
      log_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      user_id BIGINT NULL,
      action VARCHAR(100) NOT NULL,
      entity_type VARCHAR(100),
      entity_id BIGINT,
      details JSON,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS store_settings (
      setting_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      setting_key VARCHAR(100) NOT NULL UNIQUE,
      setting_value TEXT,
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS product_images (
      image_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      product_id BIGINT NOT NULL,
      url VARCHAR(500) NOT NULL,
      sort_order INT DEFAULT 0,
      FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS spices (
      spice_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      spice_name VARCHAR(100) NOT NULL,
      extra_price DECIMAL(15,2) DEFAULT 0,
      is_active BOOLEAN DEFAULT TRUE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS product_spices (
      product_id BIGINT NOT NULL,
      spice_id BIGINT NOT NULL,
      PRIMARY KEY (product_id, spice_id),
      FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE,
      FOREIGN KEY (spice_id) REFERENCES spices(spice_id) ON DELETE CASCADE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS item_notes (
      note_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      content VARCHAR(200) NOT NULL,
      apply_to VARCHAR(20) DEFAULT 'ALL',
      category_id BIGINT NULL,
      is_active BOOLEAN DEFAULT TRUE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS sale_screen_layout (
      layout_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      product_id BIGINT NOT NULL,
      page_no INT DEFAULT 1,
      position INT DEFAULT 0,
      color VARCHAR(10),
      UNIQUE (page_no, position),
      FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS happy_hours (
      happy_hour_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      name VARCHAR(100) NOT NULL,
      start_time TIME NOT NULL,
      end_time TIME NOT NULL,
      weekdays VARCHAR(20) DEFAULT '1,2,3,4,5,6,7',
      discount_percent DECIMAL(5,2) DEFAULT 0,
      is_active BOOLEAN DEFAULT TRUE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS happy_hour_products (
      happy_hour_id BIGINT NOT NULL,
      product_id BIGINT NOT NULL,
      PRIMARY KEY (happy_hour_id, product_id),
      FOREIGN KEY (happy_hour_id) REFERENCES happy_hours(happy_hour_id) ON DELETE CASCADE,
      FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS coupons (
      coupon_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      code VARCHAR(30) NOT NULL UNIQUE,
      discount_type ENUM('PERCENT','AMOUNT') NOT NULL,
      discount_value DECIMAL(15,2) NOT NULL,
      min_order DECIMAL(15,2) DEFAULT 0,
      start_date DATE NULL,
      end_date DATE NULL,
      max_uses INT DEFAULT 0,
      used_count INT DEFAULT 0,
      is_active BOOLEAN DEFAULT TRUE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS coupon_usages (
      usage_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      coupon_id BIGINT NOT NULL,
      order_id BIGINT NOT NULL,
      customer_id BIGINT NULL,
      used_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (coupon_id) REFERENCES coupons(coupon_id),
      FOREIGN KEY (order_id) REFERENCES orders(order_id),
      FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS order_item_voids (
      void_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      order_item_id BIGINT NOT NULL,
      reason_id BIGINT NULL,
      quantity DECIMAL(10,2) NOT NULL,
      user_id BIGINT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (order_item_id) REFERENCES order_items(order_item_id),
      FOREIGN KEY (reason_id) REFERENCES void_reasons(reason_id),
      FOREIGN KEY (user_id) REFERENCES users(user_id)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS refunds (
      refund_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      payment_id BIGINT NOT NULL,
      amount DECIMAL(15,2) NOT NULL,
      reason_id BIGINT NULL,
      user_id BIGINT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (payment_id) REFERENCES payments(payment_id),
      FOREIGN KEY (reason_id) REFERENCES void_reasons(reason_id),
      FOREIGN KEY (user_id) REFERENCES users(user_id)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS inventory_transactions (
      txn_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      product_id BIGINT NOT NULL,
      change_qty DECIMAL(12,2) NOT NULL,
      txn_type ENUM('IN','OUT','ADJUST','SALE') NOT NULL,
      order_id BIGINT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (product_id) REFERENCES products(product_id),
      INDEX (product_id),
      INDEX (txn_type)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS devices (
      device_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      device_name VARCHAR(100) NOT NULL,
      device_type VARCHAR(30),
      ip_address VARCHAR(50),
      is_active BOOLEAN DEFAULT TRUE
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS backup_logs (
      backup_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      action ENUM('EXPORT','IMPORT') NOT NULL,
      path VARCHAR(300),
      status VARCHAR(20),
      created_by BIGINT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS work_sessions (
      session_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      user_id BIGINT NOT NULL,
      opened_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      closed_at DATETIME NULL,
      opening_balance DECIMAL(15,2) DEFAULT 0,
      actual_closing_balance DECIMAL(15,2) NULL,
      expected_closing_balance DECIMAL(15,2) DEFAULT 0,
      status ENUM('OPEN','CLOSED') DEFAULT 'OPEN',
      FOREIGN KEY (user_id) REFERENCES users(user_id),
      INDEX (status)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS deleted_records (
      trash_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      entity_path VARCHAR(60) NOT NULL,
      entity_label VARCHAR(100) NOT NULL,
      table_name VARCHAR(60) NOT NULL,
      pk_col VARCHAR(60) NOT NULL,
      entity_id BIGINT NOT NULL,
      record_title VARCHAR(255) NOT NULL,
      reason VARCHAR(500) NOT NULL,
      deleted_by BIGINT NULL,
      deleted_by_name VARCHAR(150) NULL,
      details_summary VARCHAR(500) NULL,
      deleted_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      INDEX (entity_path, entity_id),
      INDEX (deleted_at)
    ) ENGINE=InnoDB''',
  ];

  for (final sql in tables) {
    await db.q(sql);
  }

  await _ensureColumn(db, 'products', 'description', 'TEXT');
  await _ensureColumn(
    db,
    'order_items',
    'discount_amount',
    'DECIMAL(15,2) DEFAULT 0',
  );
  await _ensureColumn(
    db,
    'users',
    'updated_at',
    'DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP',
  );
  await _ensureColumn(db, 'orders', 'client_token', 'VARCHAR(100) NULL');
  await _ensureColumn(
    db,
    'item_notes',
    'apply_to',
    "VARCHAR(20) DEFAULT 'ALL'",
  );
  await _ensureColumn(db, 'item_notes', 'category_id', 'BIGINT NULL');
  await _ensureColumn(
    db,
    'item_notes',
    'is_active',
    'BOOLEAN DEFAULT TRUE',
  );

  const softDeleteTables = <String>[
    'products',
    'categories',
    'tax_rates',
    'spices',
    'item_notes',
    'happy_hours',
    'table_areas',
    'dining_tables',
    'payment_methods',
    'customers',
    'coupons',
    'devices',
  ];
  for (final tbl in softDeleteTables) {
    await _ensureColumn(db, tbl, 'deleted_at', 'DATETIME NULL DEFAULT NULL');
  }

  // Cho phép tách khóa ngoại an toàn khi người dùng xác nhận "Xóa luôn" mà vẫn giữ nguyên hóa đơn/doanh thu lịch sử
  await _ensureNullableColumn(db, 'products', 'category_id', 'BIGINT NULL');
  await _ensureNullableColumn(db, 'order_items', 'product_id', 'BIGINT NULL');
  await _ensureNullableColumn(db, 'dining_tables', 'area_id', 'BIGINT NULL');
  await _ensureNullableColumn(db, 'payments', 'method_id', 'BIGINT NULL');

  print('Đã tạo/kiểm tra ${tables.length} bảng');
}

// ======================= SEED =======================

Future<void> seed(Db db) async {
  for (final r in <String>['ADMIN', 'MANAGER', 'CASHIER']) {
    await db.exec('INSERT IGNORE INTO roles(role_name) VALUES(?)', <Object?>[r]);
  }

  const permissionDefs = <List<String>>[
    <String>['dashboard.read', 'Xem tổng quan'],
    <String>['products.read', 'Xem mặt hàng'],
    <String>['products.write', 'Sửa mặt hàng'],
    <String>['categories.read', 'Xem nhóm hàng'],
    <String>['categories.write', 'Sửa nhóm hàng'],
    <String>['tax-rates.read', 'Xem thuế'],
    <String>['tax-rates.write', 'Sửa thuế'],
    <String>['spices.read', 'Xem gia vị'],
    <String>['spices.write', 'Sửa gia vị'],
    <String>['layout.read', 'Xem màn hình bán'],
    <String>['layout.write', 'Sửa màn hình bán'],
    <String>['happy-hours.read', 'Xem giờ vàng'],
    <String>['happy-hours.write', 'Sửa giờ vàng'],
    <String>['item-notes.read', 'Xem ghi chú món'],
    <String>['item-notes.write', 'Sửa ghi chú món'],
    <String>['areas.read', 'Xem khu vực'],
    <String>['areas.write', 'Sửa khu vực'],
    <String>['tables.read', 'Xem bàn'],
    <String>['tables.write', 'Sửa bàn'],
    <String>['payment-methods.read', 'Xem hình thức thanh toán'],
    <String>['payment-methods.write', 'Sửa hình thức thanh toán'],
    <String>['void-reasons.read', 'Xem lý do xóa trả'],
    <String>['void-reasons.write', 'Sửa lý do xóa trả'],
    <String>['orders.read', 'Xem đơn bán'],
    <String>['orders.checkout', 'Thanh toán đơn hàng'],
    <String>['range.read', 'Xem tổng kết khoảng'],
    <String>['monthly.read', 'Xem tổng kết tháng'],
    <String>['payments.read', 'Xem thanh toán'],
    <String>['devices.read', 'Xem thiết bị'],
    <String>['devices.write', 'Sửa thiết bị'],
    <String>['customers.read', 'Xem khách hàng'],
    <String>['customers.write', 'Sửa khách hàng'],
    <String>['coupons.read', 'Xem mã giảm giá'],
    <String>['coupons.write', 'Sửa mã giảm giá'],
    <String>['settings.read', 'Xem cấu hình cửa hàng'],
    <String>['settings.write', 'Sửa cấu hình cửa hàng'],
  ];

  for (final p in permissionDefs) {
    await db.exec(
      'INSERT IGNORE INTO permissions(permission_code,permission_name) VALUES(?,?)',
      p,
    );
  }

  final rbacSeeded = await db.q(
    "SELECT setting_value FROM store_settings WHERE setting_key = '_rbac_defaults_v2' LIMIT 1",
  );
  if (rbacSeeded.isEmpty) {
    await db.exec('''INSERT IGNORE INTO role_permissions(role_id,permission_id)
      SELECT r.role_id,p.permission_id FROM roles r JOIN permissions p
      WHERE r.role_name='CASHIER' AND p.permission_code IN (
        'dashboard.read','products.read','categories.read','spices.read',
        'layout.read','happy-hours.read','item-notes.read','areas.read',
        'tables.read','payment-methods.read','orders.read',
        'orders.checkout','payments.read','customers.read','customers.write',
        'coupons.read'
      )''');
    // Thu hồi quyền xóa/thêm bàn trái phép của CASHIER từ bản seed cũ (BUG-12)
    await db.exec('''DELETE rp FROM role_permissions rp
      JOIN roles r ON r.role_id = rp.role_id
      JOIN permissions p ON p.permission_id = rp.permission_id
      WHERE r.role_name='CASHIER' AND p.permission_code='tables.write' ''');

    // Khởi tạo bộ quyền quản lý vận hành mặc định cho MANAGER để đồng bộ với RolesPage (BUG-05)
    await db.exec('''INSERT IGNORE INTO role_permissions(role_id,permission_id)
      SELECT r.role_id,p.permission_id FROM roles r JOIN permissions p
      WHERE r.role_name='MANAGER' AND p.permission_code IN (
        'dashboard.read',
        'products.read','products.write',
        'categories.read','categories.write',
        'tax-rates.read','tax-rates.write',
        'spices.read','spices.write',
        'layout.read','layout.write',
        'happy-hours.read','happy-hours.write',
        'item-notes.read','item-notes.write',
        'areas.read','areas.write',
        'tables.read','tables.write',
        'payment-methods.read','payment-methods.write',
        'void-reasons.read','void-reasons.write',
        'orders.read','orders.checkout',
        'range.read','monthly.read','payments.read',
        'devices.read','devices.write',
        'customers.read','customers.write',
        'coupons.read','coupons.write',
        'settings.read'
      )''');
    await db.exec(
      "INSERT INTO store_settings(setting_key, setting_value) VALUES('_rbac_defaults_v2', '1') ON DUPLICATE KEY UPDATE setting_value='1'",
    );
  }

  if ((await db.q('SELECT COUNT(*) c FROM payment_methods')).first['c'] == 0) {
    for (final m in <String>['Tiền mặt', 'Thẻ', 'Chuyển khoản', 'MoMo']) {
      await db.exec(
        'INSERT INTO payment_methods(method_name) VALUES(?)',
        <Object?>[m],
      );
    }
  }

  if ((await db.q('SELECT COUNT(*) c FROM tax_rates')).first['c'] == 0) {
    for (final t in <List<Object>>[
      <Object>['VAT 0%', 0],
      <Object>['VAT 8%', 8],
      <Object>['VAT 10%', 10],
    ]) {
      await db.exec('INSERT INTO tax_rates(tax_name,tax_percent) VALUES(?,?)', t);
    }
  }

  final email = (env['ADMIN_EMAIL'] ?? '').trim().toLowerCase();
  final pw = env['ADMIN_PASSWORD'] ?? '';
  if (email.isEmpty || pw.length < 6) {
    print('Bỏ qua seed Admin (thiếu ADMIN_EMAIL / ADMIN_PASSWORD)');
    return;
  }

  final has = await db.q('''
    SELECT 1 FROM user_roles ur JOIN roles r ON r.role_id = ur.role_id
    WHERE r.role_name = 'ADMIN' LIMIT 1''');
  if (has.isNotEmpty) return;

  final existingUser = await db.q(
    'SELECT user_id FROM users WHERE email = ? LIMIT 1',
    <Object?>[email],
  );
  int? uid;
  if (existingUser.isNotEmpty) {
    uid = int.tryParse('${existingUser.first['user_id']}');
  } else {
    uid = await db.exec(
      'INSERT INTO users(full_name,email,password_hash) VALUES(?,?,?)',
      <Object?>['Quản trị viên', email, BCrypt.hashpw(pw, BCrypt.gensalt())],
    );
  }
  if (uid != null) {
    await db.exec(
      "INSERT IGNORE INTO user_roles(user_id,role_id) SELECT ?, role_id FROM roles WHERE role_name='ADMIN'",
      <Object?>[uid],
    );
    print('Đã đảm bảo tài khoản Admin: $email');
  }
}

// ======================= AUTH & PHÂN QUYỀN =======================

Map? _tryVerifyJwtTokenString(String token) {
  final clean = token.trim();
  if (clean.isEmpty) return null;
  try {
    final payload = JWT.verify(clean, SecretKey(secret)).payload;
    return payload is Map ? payload : null;
  } catch (_) {
    return null;
  }
}

Map? _tryVerifyBearerToken(Request req, {bool allowQueryToken = false}) {
  final rawHeader = req.headers['authorization'] ?? '';
  if (rawHeader.startsWith('Bearer ')) {
    final parsed = _tryVerifyJwtTokenString(rawHeader.substring(7));
    if (parsed != null) return parsed;
  }
  if (allowQueryToken) {
    final qToken = req.url.queryParameters['token'] ?? '';
    if (qToken.isNotEmpty) {
      return _tryVerifyJwtTokenString(qToken);
    }
  }
  return null;
}

Future<Map<String, String>?> _resolveActiveUser(
  Request req,
  Db db, {
  bool allowQueryToken = false,
}) async {
  final jwtUser = _tryVerifyBearerToken(req, allowQueryToken: allowQueryToken);
  if (jwtUser == null) return null;
  final uid = int.tryParse('${jwtUser['id'] ?? ''}') ?? 0;
  if (uid <= 0) return null;
  final rows = await db.q(
    '''SELECT u.user_id, u.is_active,
         COALESCE((SELECT ro.role_name FROM user_roles ur
           JOIN roles ro ON ro.role_id = ur.role_id
           WHERE ur.user_id = u.user_id LIMIT 1), 'CASHIER') AS role
       FROM users u
       WHERE u.user_id = ?
       LIMIT 1''',
    <Object?>[uid],
  );
  if (rows.isEmpty || !_isDbTrue(rows.first['is_active'])) {
    return null;
  }
  return <String, String>{
    'id': '${rows.first['user_id']}',
    'role': '${rows.first['role'] ?? 'CASHIER'}'.toUpperCase(),
  };
}

Middleware auth(Db db) => (Handler inner) => (Request req) async {
      final p = req.url.path;
      if (p == 'login' ||
          p == 'register' ||
          p == 'public' ||
          p.startsWith('public/') ||
          p == 'ws' ||
          req.method == 'OPTIONS') {
        return inner(req);
      }
      final user = await _resolveActiveUser(req, db);
      if (user == null) {
        return js(401, <String, String>{
          'error':
              'Chưa đăng nhập, phiên làm việc đã hết hạn hoặc tài khoản đã bị khóa',
        });
      }
      return inner(req.change(context: <String, Object>{'user': user}));
    };

Future<bool> canWrite(Request r, Db db, [String? explicitSegment]) async {
  final user = r.context['user'] as Map?;
  if (user == null) return false;
  final role = user['role']?.toString().toUpperCase() ?? '';
  if (role == 'ADMIN') return true;
  final segment = explicitSegment ??
      (r.url.pathSegments.isEmpty ? '' : r.url.pathSegments.first);
  final permission = await db.q(
    '''SELECT 1 FROM role_permissions rp
       JOIN roles ro ON ro.role_id = rp.role_id
       JOIN permissions p ON p.permission_id = rp.permission_id
       WHERE ro.role_name = ? AND p.permission_code IN (?, ?, ?, ?)
       LIMIT 1''',
    <Object?>[
      role,
      '$segment.write',
      '$segment.create',
      '$segment.update',
      '$segment.delete',
    ],
  );
  return permission.isNotEmpty;
}

Future<bool> canRead(Request r, Db db, String code) async {
  final user = r.context['user'] as Map?;
  if (user == null) return false;
  final role = user['role']?.toString().toUpperCase() ?? '';
  if (role == 'ADMIN') return true;
  final rows = await db.q(
    '''SELECT 1 FROM role_permissions rp
       JOIN roles ro ON ro.role_id = rp.role_id
       JOIN permissions p ON p.permission_id = rp.permission_id
       WHERE ro.role_name = ? AND p.permission_code = ?
       LIMIT 1''',
    <Object?>[role, '$code.read'],
  );
  return rows.isNotEmpty;
}

// ======================= CRUD DÙNG CHUNG =======================

const Map<String, String> _entityLabels = <String, String>{
  'products': 'Mặt hàng',
  'categories': 'Nhóm hàng',
  'tax-rates': 'Loại thuế',
  'spices': 'Gia vị',
  'item-notes': 'Ghi chú món ăn',
  'happy-hours': 'Giờ vàng',
  'areas': 'Khu vực',
  'tables': 'Quản lý bàn',
  'payment-methods': 'Hình thức thanh toán',
  'customers': 'Khách hàng',
  'coupons': 'Mã giảm giá',
  'devices': 'Thiết bị',
  'contacts': 'Liên hệ khách hàng',
  'reviews': 'Đánh giá khách hàng',
  'events': 'Ưu đãi & Sự kiện',
};

String _extractRecordTitle(
  String path,
  Map<String, dynamic> row,
  int fallbackId,
) {
  String pick(List<String> keys) {
    for (final k in keys) {
      final v = '${row[k] ?? ''}'.trim();
      if (v.isNotEmpty && v != 'null') return v;
    }
    return '';
  }

  switch (path) {
    case 'tables':
      final name = pick(<String>['table_name']);
      if (name.isEmpty) return 'Bàn #$fallbackId';
      return name.toLowerCase().startsWith('bàn') ? name : 'Bàn $name';
    case 'coupons':
      final code = pick(<String>['code']);
      return code.isEmpty ? 'Mã ưu đãi #$fallbackId' : 'Mã $code';
    default:
      final title = pick(<String>[
        'product_name',
        'category_name',
        'tax_name',
        'spice_name',
        'content',
        'name',
        'area_name',
        'method_name',
        'full_name',
        'device_name',
        'code',
      ]);
      return title.isEmpty ? 'Bản ghi #$fallbackId' : title;
  }
}

String? _extractRecordDetails(String path, Map<String, dynamic> row) {
  switch (path) {
    case 'products':
      final p = row['price'];
      return p == null ? null : 'Giá bán: $p đ';
    case 'tax-rates':
      final pct = row['tax_percent'];
      return pct == null ? null : 'Thuế suất: $pct%';
    case 'happy-hours':
      final s = _formatShortTime(row['start_time']);
      final e = _formatShortTime(row['end_time']);
      final pct = row['discount_percent'];
      return '$s - $e • Giảm $pct%';
    case 'coupons':
      final t = '${row['discount_type'] ?? ''}'.toUpperCase();
      final v = row['discount_value'];
      return t == 'PERCENT' ? 'Giảm $v%' : 'Giảm $v đ';
    case 'customers':
      final ph = '${row['phone'] ?? ''}'.trim();
      return ph.isEmpty ? null : 'SĐT: $ph';
    default:
      return null;
  }
}

void crud(
  Router r,
  Db db,
  String path,
  String table,
  String pk,
  List<String> cols, {
  String? search,
  String? selectExpr,
  String? orderBy,
  bool softDelete = true,
  Future<String?> Function(Map<String, dynamic> body, int? id)? beforeSave,
  Future<void> Function(int entityId, Map<String, dynamic> body)? afterSave,
  Future<List<Map<String, dynamic>>> Function(List<Map<String, dynamic>> rows)?
      enrichRows,
}) {
  final projection = selectExpr ?? '*, $pk AS id';
  final orderClause = orderBy ?? '$pk DESC';

  r.get('/$path', (Request req) async {
    if (!await canRead(req, db, path)) {
      return js(403, <String, String>{'error': 'Không đủ quyền xem dữ liệu'});
    }
    final params = req.url.queryParameters;
    final q = (params['q'] ?? '').trim();
    final limit =
        (int.tryParse(params['limit'] ?? '500') ?? 500).clamp(1, 1000);
    final page = (int.tryParse(params['page'] ?? '1') ?? 1).clamp(1, 100000);
    final offset = (page - 1) * limit;

    final whereParts = <String>[
      if (softDelete) '$table.deleted_at IS NULL',
      if (q.isNotEmpty && search != null) '$search LIKE ?',
    ];
    final whereSql =
        whereParts.isEmpty ? '' : 'WHERE ${whereParts.join(' AND ')}';
    final queryArgs = <Object?>[
      if (q.isNotEmpty && search != null) '%$q%',
      limit,
      offset,
    ];

    final rows = await db.q(
      'SELECT $projection FROM $table $whereSql ORDER BY $orderClause LIMIT ? OFFSET ?',
      queryArgs,
    );
    var jsonRows = rows.map(toJson).toList();
    if (enrichRows != null && jsonRows.isNotEmpty) {
      jsonRows = await enrichRows(jsonRows);
    }
    return js(200, jsonRows);
  });

  r.post('/$path', (Request req) async {
    if (!await canWrite(req, db, path)) {
      return js(403, <String, String>{'error': 'Không đủ quyền thực hiện'});
    }
    try {
      final b = await readJson(req);
      final valErr = _validateCrudPayload(path, b, isCreate: true);
      if (valErr != null) {
        return js(400, <String, String>{'error': valErr});
      }
      if (beforeSave != null) {
        final err = await beforeSave(b, null);
        if (err != null) {
          return js(400, <String, String>{'error': err});
        }
      }
      final use = cols.where(b.containsKey).toList();
      if (use.isEmpty) {
        return js(400, <String, String>{'error': 'Thiếu dữ liệu gửi lên'});
      }
      final id = await db.exec(
        'INSERT INTO $table(${use.join(',')}) VALUES(${use.map((_) => '?').join(',')})',
        use.map((c) => b[c]).toList(),
      );
      if (afterSave != null && id != null) {
        await afterSave(id, b);
      }
      notifyPos('DATA_CHANGED', <String, dynamic>{'entity': path, 'id': id});
      return js(201, <String, Object?>{'id': id});
    } on FormatException {
      return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
    } catch (e) {
      if ('$e'.contains('Duplicate entry')) {
        return js(409, <String, String>{
          'error':
              'Tên hoặc mã này đã tồn tại (hoặc đang nằm trong mục Lý do xóa/trả — bạn có thể vào Lý do xóa/trả để Hoàn lại hoặc Xóa luôn).',
        });
      }
      return js(400, <String, String>{'error': 'Không lưu được: $e'});
    }
  });

  r.put('/$path/<id>', (Request req, String id) async {
    if (!await canWrite(req, db, path)) {
      return js(403, <String, String>{'error': 'Không đủ quyền thực hiện'});
    }
    try {
      final entityId = int.tryParse(id);
      if (entityId == null) {
        return js(400, <String, String>{'error': 'ID không hợp lệ'});
      }
      final b = await readJson(req);
      final valErr = _validateCrudPayload(path, b, isCreate: false);
      if (valErr != null) {
        return js(400, <String, String>{'error': valErr});
      }
      if (beforeSave != null) {
        final err = await beforeSave(b, entityId);
        if (err != null) {
          return js(400, <String, String>{'error': err});
        }
      }
      final use = cols.where(b.containsKey).toList();
      if (use.isEmpty && afterSave == null) {
        return js(400, <String, String>{'error': 'Thiếu dữ liệu cập nhật'});
      }
      if (use.isNotEmpty) {
        await db.exec(
          'UPDATE $table SET ${use.map((c) => '$c=?').join(',')} WHERE $pk=?',
          <Object?>[...use.map((c) => b[c]), entityId],
        );
      }
      if (afterSave != null) {
        await afterSave(entityId, b);
      }
      notifyPos('DATA_CHANGED', <String, dynamic>{
        'entity': path,
        'id': entityId,
      });
      return js(200, <String, String>{'message': 'Đã cập nhật'});
    } on FormatException {
      return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
    } catch (e) {
      return js(400, <String, String>{'error': 'Không cập nhật được: $e'});
    }
  });

  r.delete('/$path/<id>', (Request req, String id) async {
    if (!await canWrite(req, db, path)) {
      return js(403, <String, String>{'error': 'Không đủ quyền thực hiện'});
    }
    try {
      final entityId = int.tryParse(id);
      if (entityId == null) {
        return js(400, <String, String>{'error': 'ID không hợp lệ'});
      }
      Map<String, dynamic> body = <String, dynamic>{};
      try {
        body = await readJson(req);
      } catch (_) {}
      final rawReason = (body['reason'] ?? '').toString().trim();
      if (body.containsKey('reason') && rawReason.length < 3) {
        return js(400, <String, String>{
          'error': 'Vui lòng nhập lý do xóa (ít nhất 3 ký tự)',
        });
      }
      final reason = rawReason.isEmpty ? 'Xóa dữ liệu quản trị' : rawReason;
      final user = req.context['user'] as Map?;
      final userId = int.tryParse('${user?['id']}');

      if (!softDelete) {
        await db.exec('DELETE FROM $table WHERE $pk=?', <Object?>[entityId]);
      } else {
        if (path == 'tables') {
          final activeOrders = await db.q(
            "SELECT order_code FROM orders WHERE table_id=? AND status NOT IN ('COMPLETED','CANCELLED') LIMIT 1",
            <Object?>[entityId],
          );
          if (activeOrders.isNotEmpty) {
            return js(400, <String, String>{
              'error':
                  'Bàn đang phục vụ đơn ${activeOrders.first['order_code']}, vui lòng thanh toán trước khi xóa.',
            });
          }
        }

        final existing = await db.q(
          'SELECT * FROM $table WHERE $pk=? AND deleted_at IS NULL LIMIT 1',
          <Object?>[entityId],
        );
        if (existing.isEmpty) {
          return js(404, <String, String>{
            'error': 'Không tìm thấy bản ghi cần xóa',
          });
        }
        final rowMap = toJson(existing.first);
        final recordTitle = _extractRecordTitle(path, rowMap, entityId);
        final detailsSummary = _extractRecordDetails(path, rowMap);
        final entityLabel = _entityLabels[path] ?? path;

        String? userName;
        if (userId != null) {
          final uRows = await db.q(
            'SELECT full_name FROM users WHERE user_id=? LIMIT 1',
            <Object?>[userId],
          );
          if (uRows.isNotEmpty) {
            userName = '${uRows.first['full_name'] ?? ''}'.trim();
          }
        }

        await db.transaction((DbTx tx) async {
          await tx.exec(
            'UPDATE $table SET deleted_at = NOW() WHERE $pk = ?',
            <Object?>[entityId],
          );
          await tx.exec(
            'DELETE FROM deleted_records WHERE entity_path = ? AND entity_id = ?',
            <Object?>[path, entityId],
          );
          await tx.exec(
            '''INSERT INTO deleted_records(
                 entity_path, entity_label, table_name, pk_col, entity_id,
                 record_title, reason, deleted_by, deleted_by_name, details_summary
               ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
            <Object?>[
              path,
              entityLabel,
              table,
              pk,
              entityId,
              recordTitle,
              reason,
              userId,
              (userName == null || userName.isEmpty) ? null : userName,
              detailsSummary,
            ],
          );
        });
      }

      try {
        await db.exec(
          'INSERT INTO activity_logs(user_id,action,entity_type,entity_id,details) VALUES(?,?,?,?,?)',
          <Object?>[
            userId,
            softDelete ? 'SOFT_DELETE' : 'DELETE',
            path,
            entityId,
            jsonEncode(<String, String>{'reason': reason}),
          ],
        );
      } catch (e) {
        print('Không ghi được nhật ký xóa: $e');
      }
      notifyPos('DATA_CHANGED', <String, dynamic>{
        'entity': path,
        'action': 'DELETE',
        'id': entityId,
      });
      return js(200, <String, String>{
        'message': softDelete ? 'Đã chuyển vào Lý do xóa/trả' : 'Đã xóa',
        'reason': reason,
      });
    } catch (_) {
      return js(409, <String, String>{
        'error': 'Dữ liệu đang được sử dụng hoặc ID không hợp lệ; chưa xóa được',
      });
    }
  });
}

// ======================= HELPER NGHIỆP VỤ ĐƠN HÀNG & THANH TOÁN =======================

int? _parseTimeToSeconds(Object? raw, {bool inclusiveMinuteEnd = false}) {
  if (raw == null) return null;
  if (raw is Duration) {
    final total = raw.inSeconds;
    if (inclusiveMinuteEnd && total % 60 == 0) return total + 59;
    return total;
  }
  final s = '$raw'.trim();
  final m = RegExp(r'^(\d{1,2}):(\d{2})(?::(\d{2}))?').firstMatch(s);
  if (m == null) return null;
  final hh = int.parse(m.group(1)!);
  final mm = int.parse(m.group(2)!);
  final ssRaw = m.group(3);
  final ss = ssRaw == null ? 0 : int.parse(ssRaw);
  final base = hh * 3600 + mm * 60 + ss;
  if (inclusiveMinuteEnd && ss == 0) {
    return base + 59;
  }
  return base;
}

String _formatShortTime(Object? raw) {
  final s = _j(raw)?.toString().trim() ?? '';
  final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(s);
  if (m == null) return s;
  return '${m.group(1)!.padLeft(2, '0')}:${m.group(2)!}';
}

Set<int> _parseWeekdaySet(Object? raw) {
  final s = '${raw ?? ''}'.trim();
  if (s.isEmpty) return <int>{1, 2, 3, 4, 5, 6, 7};
  final result = <int>{};
  for (final token in s.split(RegExp(r'[,;\s]+'))) {
    final d = int.tryParse(token.trim());
    if (d != null && d >= 1 && d <= 7) {
      result.add(d);
    }
  }
  return result.isEmpty ? <int>{1, 2, 3, 4, 5, 6, 7} : result;
}

Future<Map<String, dynamic>> _evaluateHappyHours(Db db) async {
  final rows = await db.q('''
    SELECT happy_hour_id AS id, happy_hour_id, name, start_time, end_time,
           weekdays, discount_percent
    FROM happy_hours
    WHERE deleted_at IS NULL AND COALESCE(is_active, TRUE) = TRUE AND discount_percent > 0
    ORDER BY discount_percent DESC, happy_hour_id DESC''');

  if (rows.isEmpty) {
    return <String, dynamic>{
      'active': null,
      'today_list': const <Map<String, dynamic>>[],
    };
  }

  final mapRows = await db.q(
    'SELECT happy_hour_id, product_id FROM happy_hour_products',
  );
  final productIdsByHh = <int, List<int>>{};
  for (final r in mapRows) {
    final hhId = int.tryParse('${r['happy_hour_id'] ?? ''}');
    final pid = int.tryParse('${r['product_id'] ?? ''}');
    if (hhId != null && pid != null) {
      (productIdsByHh[hhId] ??= <int>[]).add(pid);
    }
  }

  final now = DateTime.now();
  final todayWeekday = now.weekday; // 1 = T2 ... 6 = T7, 7 = CN
  final nowSec = now.hour * 3600 + now.minute * 60 + now.second;

  Map<String, dynamic>? activeBest;
  final todayList = <Map<String, dynamic>>[];

  for (final r in rows) {
    final days = _parseWeekdaySet(r['weekdays']);
    if (!days.contains(todayWeekday)) continue;

    final startSec = _parseTimeToSeconds(r['start_time']) ?? 0;
    final endSec =
        _parseTimeToSeconds(r['end_time'], inclusiveMinuteEnd: true) ?? 86399;
    final hhId = int.parse('${r['happy_hour_id']}');
    final pct = double.tryParse('${r['discount_percent'] ?? 0}') ?? 0;
    if (pct <= 0) continue;

    final bool isNow = startSec <= endSec
        ? (nowSec >= startSec && nowSec <= endSec)
        : (nowSec >= startSec || nowSec <= endSec);
    final String status = isNow
        ? 'ACTIVE'
        : (nowSec < startSec ? 'UPCOMING' : 'ENDED');

    final item = <String, dynamic>{
      'id': hhId,
      'happy_hour_id': hhId,
      'name': '${r['name'] ?? 'Giờ vàng'}',
      'start_label': _formatShortTime(r['start_time']),
      'end_label': _formatShortTime(r['end_time']),
      'discount_percent': pct,
      'status': status,
      'product_ids': productIdsByHh[hhId] ?? const <int>[],
    };
    todayList.add(item);
    if (isNow && activeBest == null) {
      activeBest = item;
    }
  }

  return <String, dynamic>{
    'active': activeBest,
    'today_list': todayList,
  };
}

bool _happyHourAppliesToProduct(Map<String, dynamic>? activeHh, int productId) {
  if (activeHh == null) return false;
  final ids = (activeHh['product_ids'] as List?) ?? const <dynamic>[];
  if (ids.isEmpty) return true;
  return ids.any((e) => int.tryParse('$e') == productId);
}

Future<Map<String, dynamic>> _resolveCouponInTx(
  DbTx tx, {
  required String rawCode,
  required double grossTotal,
}) async {
  final cleanCode = rawCode.trim().toUpperCase();
  final rows = await tx.q(
    '''SELECT coupon_id, code, discount_type, discount_value,
              COALESCE(min_order, 0) AS min_order,
              COALESCE(max_uses, 0) AS max_uses,
              COALESCE(used_count, 0) AS used_count,
              COALESCE(is_active, TRUE) AS is_active,
              (start_date IS NULL OR start_date <= CURDATE()) AS started,
              (end_date IS NULL OR end_date >= CURDATE()) AS not_expired
       FROM coupons
       WHERE UPPER(code) = ? AND deleted_at IS NULL
       LIMIT 1 FOR UPDATE''',
    <Object?>[cleanCode],
  );
  if (rows.isEmpty) {
    throw 'Mã giảm giá "$cleanCode" không tồn tại';
  }
  final coupon = rows.first;
  if (!_isDbTrue(coupon['is_active'])) {
    throw 'Mã giảm giá "$cleanCode" hiện đang tạm ngưng';
  }
  if (!_isDbTrue(coupon['started']) || !_isDbTrue(coupon['not_expired'])) {
    throw 'Mã giảm giá "$cleanCode" đã hết hạn hoặc chưa tới ngày áp dụng';
  }
  final maxUses = int.tryParse('${coupon['max_uses'] ?? 0}') ?? 0;
  final usedCount = int.tryParse('${coupon['used_count'] ?? 0}') ?? 0;
  if (maxUses > 0 && usedCount >= maxUses) {
    throw 'Mã giảm giá "$cleanCode" đã hết lượt sử dụng';
  }
  final minOrder = double.tryParse('${coupon['min_order'] ?? 0}') ?? 0;
  if (minOrder > 0 && grossTotal + 0.001 < minOrder) {
    throw 'Đơn hàng tối thiểu ${minOrder.toInt()} đ mới áp dụng được mã "$cleanCode"';
  }
  final type = '${coupon['discount_type'] ?? 'AMOUNT'}'.toUpperCase();
  final val = double.tryParse('${coupon['discount_value'] ?? 0}') ?? 0;
  double discountAmount = 0;
  if (type == 'PERCENT') {
    discountAmount = _roundMoney(grossTotal * (val.clamp(0.0, 100.0) / 100.0));
  } else {
    discountAmount = _roundMoney(min(max(0.0, val), grossTotal));
  }
  return <String, dynamic>{
    'coupon_id': int.parse('${coupon['coupon_id']}'),
    'code': '${coupon['code']}',
    'discount_amount': discountAmount,
  };
}

Future<void> _recordCouponUsageInTx(
  DbTx tx, {
  required int couponId,
  required int orderId,
  int? customerId,
}) async {
  await tx.exec(
    'UPDATE coupons SET used_count = COALESCE(used_count, 0) + 1 WHERE coupon_id = ?',
    <Object?>[couponId],
  );
  await tx.exec(
    'INSERT INTO coupon_usages(coupon_id, order_id, customer_id) VALUES(?, ?, ?)',
    <Object?>[couponId, orderId, customerId],
  );
}

Future<void> _executeOrderCheckoutInTx(
  DbTx tx, {
  required int orderId,
  required int? requestedMethodId,
  required int cashierUserId,
  String? couponCode,
}) async {
  final orderRes = await tx.q(
    'SELECT * FROM orders WHERE order_id=? FOR UPDATE',
    <Object?>[orderId],
  );
  if (orderRes.isEmpty) throw 'Không tìm thấy đơn hàng';
  final order = orderRes.first;
  final currentStatus = '${order['status']}'.toUpperCase();
  if (currentStatus == 'COMPLETED') {
    throw 'Đơn hàng này đã được thanh toán';
  }
  if (currentStatus == 'CANCELLED') {
    throw 'Đơn hàng đã hủy, không thể thanh toán';
  }

  int? methodId = requestedMethodId;
  if (methodId == null || methodId <= 0) {
    final mRows = await tx.q(
      'SELECT method_id FROM payment_methods WHERE deleted_at IS NULL AND COALESCE(is_active, TRUE)=TRUE ORDER BY method_id ASC LIMIT 1',
    );
    if (mRows.isEmpty) throw 'Chưa cấu hình phương thức thanh toán';
    methodId = int.parse('${mRows.first['method_id']}');
  } else {
    final checkMethod = await tx.q(
      'SELECT method_id FROM payment_methods WHERE method_id=? AND deleted_at IS NULL LIMIT 1',
      <Object?>[methodId],
    );
    if (checkMethod.isEmpty) throw 'Phương thức thanh toán không tồn tại';
  }

  double payableTotal = double.tryParse('${order['total_amount'] ?? 0}') ?? 0;
  final cleanCoupon = (couponCode ?? '').trim();
  if (cleanCoupon.isNotEmpty) {
    final existingDiscount =
        double.tryParse('${order['discount_amount'] ?? 0}') ?? 0;
    if (existingDiscount <= 0) {
      final resolved = await _resolveCouponInTx(
        tx,
        rawCode: cleanCoupon,
        grossTotal: payableTotal,
      );
      final addDiscount = resolved['discount_amount'] as double;
      payableTotal = _roundMoney(max(0.0, payableTotal - addDiscount));
      final prevNote = '${order['note'] ?? ''}'.trim();
      final couponTag = '[Mã ưu đãi: ${resolved['code']} (-${addDiscount.toInt()}đ)]';
      final mergedNote =
          prevNote.isEmpty ? couponTag : '$prevNote | $couponTag';
      await tx.exec(
        'UPDATE orders SET discount_amount = ?, total_amount = ?, note = ? WHERE order_id = ?',
        <Object?>[addDiscount, payableTotal, mergedNote, orderId],
      );
      await _recordCouponUsageInTx(
        tx,
        couponId: resolved['coupon_id'] as int,
        orderId: orderId,
        customerId: int.tryParse('${order['customer_id'] ?? ''}'),
      );
    }
  }

  await tx.exec(
    'INSERT INTO payments(order_id, method_id, amount, status, paid_at) VALUES(?,?,?,?,NOW())',
    <Object?>[orderId, methodId, payableTotal, 'SUCCESS'],
  );

  // Ghi nhận đúng thu ngân thực hiện thanh toán đơn hàng (khắc phục CRIT-03)
  await tx.exec(
    "UPDATE orders SET status='COMPLETED', cashier_id=?, completed_at=NOW() WHERE order_id=?",
    <Object?>[cashierUserId, orderId],
  );
  await tx.exec(
    "UPDATE order_items SET status='SERVED' WHERE order_id=? AND status<>'CANCELLED'",
    <Object?>[orderId],
  );

  final items = await tx.q(
    'SELECT product_id, quantity FROM order_items WHERE order_id=? AND status<>?',
    <Object?>[orderId, 'CANCELLED'],
  );
  for (final it in items) {
    final pid = it['product_id'];
    if (pid == null) continue;
    final qty = double.tryParse('${it['quantity'] ?? 0}') ?? 0;
    await tx.exec(
      'UPDATE products SET stock_quantity = GREATEST(0, stock_quantity - ?) WHERE product_id=?',
      <Object?>[qty, pid],
    );
    await tx.exec(
      'INSERT INTO inventory_transactions(product_id, change_qty, txn_type, order_id) VALUES(?,?,?,?)',
      <Object?>[pid, -qty, 'SALE', orderId],
    );
  }

  final linkedResId = int.tryParse('${order['reservation_id'] ?? ''}');
  try {
    if (linkedResId != null && linkedResId > 0) {
      await tx.exec(
        "UPDATE reservations SET status='COMPLETED' WHERE status='SEATED' AND (seated_order_id=? OR reservation_id=?)",
        <Object?>[orderId, linkedResId],
      );
    } else {
      await tx.exec(
        "UPDATE reservations SET status='COMPLETED' WHERE status='SEATED' AND seated_order_id=?",
        <Object?>[orderId],
      );
    }
  } catch (_) {}

  if (order['table_id'] != null) {
    final others = await tx.q(
      "SELECT 1 FROM orders WHERE table_id=? AND status NOT IN ('COMPLETED','CANCELLED') AND order_id<>?",
      <Object?>[order['table_id'], orderId],
    );
    if (others.isEmpty) {
      await tx.exec(
        "UPDATE dining_tables SET status='AVAILABLE' WHERE table_id=?",
        <Object?>[order['table_id']],
      );
      try {
        await tx.exec(
          '''UPDATE reservations r
             LEFT JOIN orders o ON o.order_id = r.seated_order_id
             SET r.status = 'COMPLETED'
             WHERE r.status = 'SEATED'
               AND r.table_id = ?
               AND (r.seated_order_id IS NULL OR o.status IN ('COMPLETED', 'CANCELLED'))''',
          <Object?>[order['table_id']],
        );
      } catch (_) {}
    }
  }
}

Future<void> _assertAndLockAvailableStockInTx(
  DbTx tx,
  Map<int, double> requestedByProduct,
) async {
  if (requestedByProduct.isEmpty) return;
  final sortedIds = requestedByProduct.keys.toList()..sort();
  final placeholders = sortedIds.map((_) => '?').join(',');

  final lockedProducts = await tx.q(
    '''SELECT product_id, product_name, stock_quantity, is_available, deleted_at
       FROM products
       WHERE product_id IN ($placeholders)
       ORDER BY product_id ASC
       FOR UPDATE''',
    sortedIds,
  );
  final lockedMap = <int, Map<String, dynamic>>{
    for (final row in lockedProducts) int.parse('${row['product_id']}'): row,
  };

  final reservedRows = await tx.q(
    '''SELECT oi.product_id, COALESCE(SUM(oi.quantity), 0) AS reserved_qty
       FROM order_items oi
       JOIN orders o ON o.order_id = oi.order_id
       WHERE o.status NOT IN ('COMPLETED', 'CANCELLED')
         AND oi.status <> 'CANCELLED'
         AND oi.product_id IN ($placeholders)
       GROUP BY oi.product_id''',
    sortedIds,
  );
  final reservedMap = <int, double>{
    for (final row in reservedRows)
      int.parse('${row['product_id']}'):
          double.tryParse('${row['reserved_qty'] ?? 0}') ?? 0.0,
  };

  for (final pid in sortedIds) {
    final reqQty = requestedByProduct[pid] ?? 0;
    if (reqQty <= 0) continue;
    final prod = lockedMap[pid];
    if (prod == null || prod['deleted_at'] != null) {
      throw 'Món ăn ID $pid không tồn tại hoặc đã ngừng phục vụ';
    }
    if (!_isDbTrue(prod['is_available'])) {
      throw 'Món "${prod['product_name']}" hiện đã tạm ngưng bán';
    }
    final physicalStock =
        double.tryParse('${prod['stock_quantity'] ?? 0}') ?? 0.0;
    final reservedQty = reservedMap[pid] ?? 0.0;
    final availableQty = _roundMoney(max(0.0, physicalStock - reservedQty));
    if (availableQty <= 0) {
      throw 'Món "${prod['product_name']}" hiện đã hết hàng';
    }
    if (reqQty > availableQty + 0.0001) {
      final availLabel = availableQty == availableQty.roundToDouble()
          ? availableQty.toInt().toString()
          : '$availableQty';
      throw 'Món "${prod['product_name']}" chỉ còn $availLabel phần khả dụng trong kho';
    }
  }
}

Future<bool> _isStoreOpen(Db db) async {
  final rows = await db.q(
    "SELECT setting_value FROM store_settings WHERE setting_key = 'is_open' LIMIT 1",
  );
  if (rows.isEmpty) return true;
  final val = '${rows.first['setting_value'] ?? '1'}'.trim().toLowerCase();
  return val != '0' && val != 'false' && val != 'closed';
}

// ======================= MAIN =======================

Future<void> main() async {
  final db = await connect();
  await initDatabase(db);
  await seed(db);
  await initLuxuryDatabase(db);
  await seedLuxuryGastronomy(db);

  final router = Router();

  // Tự động rút gọn các mã đơn cũ quá dài (trên 14 ký tự) thành dạng ngắn gọn
  try {
    await db.exec('''
      UPDATE orders
      SET order_code = CONCAT(
        CASE
          WHEN UPPER(order_code) LIKE 'KH-DB-%' THEN 'KH-DB-'
          WHEN UPPER(order_code) LIKE 'KH-%' THEN 'KH-'
          ELSE 'POS-'
        END,
        LPAD(order_id, 4, '0')
      )
      WHERE CHAR_LENGTH(order_code) > 14
    ''');
  } catch (_) {}

  Future<String> generateShortOrderCode(String prefix) async {
    final rng = Random();
    for (var attempt = 0; attempt < 15; attempt++) {
      final numPart = attempt < 10
          ? (rng.nextInt(9000) + 1000).toString()
          : (rng.nextInt(900000) + 100000).toString();
      final candidate = '$prefix-$numPart';
      final exists = await db.q(
        'SELECT 1 FROM orders WHERE order_code = ? LIMIT 1',
        <Object?>[candidate],
      );
      if (exists.isEmpty) return candidate;
    }
    return '$prefix-${DateTime.now().millisecondsSinceEpoch % 1000000}';
  }

  Future<Map<String, dynamic>?> loadOrderSnapshot(
    String idOrCode, {
    bool includeClientToken = false,
  }) async {
    final numericId = int.tryParse(idOrCode);
    var orders = numericId != null
        ? await db.q(
            '''SELECT o.order_id AS id, o.order_id, o.order_code, o.table_id,
                      o.cashier_id, t.table_name, a.area_name, o.subtotal,
                      o.tax_amount, o.discount_amount, o.total_amount, o.status,
                      o.note, o.client_token, o.created_at, o.completed_at
               FROM orders o
               LEFT JOIN dining_tables t ON t.table_id = o.table_id
               LEFT JOIN table_areas a ON a.area_id = t.area_id
               WHERE o.order_id = ?
               LIMIT 1''',
            <Object?>[numericId],
          )
        : await db.q(
            '''SELECT o.order_id AS id, o.order_id, o.order_code, o.table_id,
                      o.cashier_id, t.table_name, a.area_name, o.subtotal,
                      o.tax_amount, o.discount_amount, o.total_amount, o.status,
                      o.note, o.client_token, o.created_at, o.completed_at
               FROM orders o
               LEFT JOIN dining_tables t ON t.table_id = o.table_id
               LEFT JOIN table_areas a ON a.area_id = t.area_id
               WHERE UPPER(o.order_code) = UPPER(?)
               LIMIT 1''',
            <Object?>[idOrCode],
          );

    if (orders.isEmpty && numericId != null) {
      orders = await db.q(
        '''SELECT o.order_id AS id, o.order_id, o.order_code, o.table_id,
                  o.cashier_id, t.table_name, a.area_name, o.subtotal,
                  o.tax_amount, o.discount_amount, o.total_amount, o.status,
                  o.note, o.client_token, o.created_at, o.completed_at
           FROM orders o
           LEFT JOIN dining_tables t ON t.table_id = o.table_id
           LEFT JOIN table_areas a ON a.area_id = t.area_id
           WHERE o.order_code IN (?, ?, ?)
           LIMIT 1''',
        <Object?>['KH-$idOrCode', 'POS-$idOrCode', 'KH-DB-$idOrCode'],
      );
    }

    if (orders.isEmpty) return null;
    final order = toJson(orders.first);
    if (!includeClientToken) {
      order.remove('client_token');
    }
    final items = await db.q(
      '''SELECT order_item_id AS id, order_item_id, product_id, product_name,
                quantity, unit_price, tax_percent, discount_amount,
                total_price, status, note
         FROM order_items
         WHERE order_id = ?
         ORDER BY order_item_id ASC''',
      <Object?>[order['order_id']],
    );
    order['items'] = items.map(toJson).toList();
    return order;
  }

  // ---------- WEBSOCKET REAL-TIME (YÊU CẦU JWT NHÂN VIÊN HỢP LỆ - BUG-11) ----------
  final wsUpgradeHandler = webSocketHandler((WebSocketChannel ws) {
    _posClients.add(ws);
    ws.stream.listen(
      (_) {},
      onDone: () => _posClients.remove(ws),
      onError: (_) => _posClients.remove(ws),
    );
  });
  router.get('/ws', (Request r) async {
    final activeUser =
        await _resolveActiveUser(r, db, allowQueryToken: true);
    if (activeUser == null) {
      return js(401, <String, String>{
        'error': 'Yêu cầu xác thực nhân viên hợp lệ để kết nối WebSocket',
      });
    }
    return wsUpgradeHandler(r);
  });

  // ---------- QUẢN LÝ CA LÀM VIỆC ----------
  router.get('/sessions/current', (Request r) async {
    final user = r.context['user'] as Map;
    final uid = int.tryParse('${user['id']}') ?? 0;
    final res = await db.q(
      "SELECT * FROM work_sessions WHERE user_id=? AND status='OPEN' LIMIT 1",
      <Object?>[uid],
    );
    if (res.isEmpty) {
      return js(404, <String, String>{'error': 'Không có ca đang mở'});
    }
    return js(200, toJson(res.first));
  });

  router.post('/sessions/open', (Request r) async {
    final user = r.context['user'] as Map;
    final uid = int.tryParse('${user['id']}') ?? 0;
    final b = await readJson(r);
    final existing = await db.q(
      "SELECT 1 FROM work_sessions WHERE user_id=? AND status='OPEN'",
      <Object?>[uid],
    );
    if (existing.isNotEmpty) {
      return js(400, <String, String>{'error': 'Bạn đang có một ca chưa đóng'});
    }
    final opening = double.tryParse('${b['opening_balance'] ?? 0}') ?? 0;
    if (opening < 0) {
      return js(400, <String, String>{'error': 'Số dư đầu ca không được âm'});
    }
    final id = await db.exec(
      'INSERT INTO work_sessions(user_id, opening_balance, status) VALUES(?,?,?)',
      <Object?>[uid, _roundMoney(opening), 'OPEN'],
    );
    return js(201, <String, Object?>{'id': id, 'message': 'Mở ca thành công'});
  });

  router.post('/sessions/close', (Request r) async {
    final user = r.context['user'] as Map;
    final uid = int.tryParse('${user['id']}') ?? 0;
    final b = await readJson(r);
    try {
      late Map<String, Object?> summary;
      await db.transaction((DbTx tx) async {
        final sessionRes = await tx.q(
          "SELECT * FROM work_sessions WHERE user_id=? AND status='OPEN' FOR UPDATE",
          <Object?>[uid],
        );
        if (sessionRes.isEmpty) throw 'Không tìm thấy ca đang mở';
        final session = sessionRes.first;

        // Chỉ tính Tiền mặt thực thu vào số dư két kỳ vọng, tách riêng Chuyển khoản/Thẻ/Ví (CRIT-03)
        final salesRes = await tx.q(
          '''SELECT
               COALESCE(SUM(CASE
                 WHEN LOWER(m.method_name) LIKE '%tiền mặt%'
                   OR LOWER(m.method_name) LIKE '%tien mat%'
                   OR LOWER(m.method_name) = 'cash'
                 THEN p.amount ELSE 0 END), 0) AS cash_total,
               COALESCE(SUM(CASE
                 WHEN NOT (
                   LOWER(m.method_name) LIKE '%tiền mặt%'
                   OR LOWER(m.method_name) LIKE '%tien mat%'
                   OR LOWER(m.method_name) = 'cash'
                 )
                 THEN p.amount ELSE 0 END), 0) AS non_cash_total
             FROM payments p
             JOIN orders o ON o.order_id = p.order_id
             JOIN payment_methods m ON m.method_id = p.method_id
             WHERE o.cashier_id = ? AND p.paid_at >= ? AND p.status = 'SUCCESS' ''',
          <Object?>[uid, session['opened_at']],
        );

        final opening =
            double.tryParse('${session['opening_balance'] ?? 0}') ?? 0;
        final cashSales =
            double.tryParse('${salesRes.first['cash_total'] ?? 0}') ?? 0;
        final nonCashSales =
            double.tryParse('${salesRes.first['non_cash_total'] ?? 0}') ?? 0;

        final expected = _roundMoney(opening + cashSales);
        final actual = _roundMoney(
          double.tryParse('${b['actual_balance'] ?? expected}') ?? expected,
        );

        await tx.exec(
          "UPDATE work_sessions SET closed_at=NOW(), actual_closing_balance=?, expected_closing_balance=?, status='CLOSED' WHERE session_id=?",
          <Object?>[actual, expected, session['session_id']],
        );

        summary = <String, Object?>{
          'message': 'Đóng ca thành công',
          'session_id': session['session_id'],
          'opening_balance': opening,
          'cash_sales': cashSales,
          'non_cash_sales': nonCashSales,
          'total_sales': _roundMoney(cashSales + nonCashSales),
          'expected_closing_balance': expected,
          'actual_closing_balance': actual,
          'difference': _roundMoney(actual - expected),
        };
      });
      return js(200, summary);
    } catch (e) {
      return js(400, <String, String>{'error': '$e'});
    }
  });

  // ---------- ĐĂNG KÝ / ĐĂNG NHẬP / HỒ SƠ ----------
  router.post('/register', (Request r) async {
    try {
      // Khắc phục CRIT-01: Khi hệ thống đã có user, chỉ ADMIN hợp lệ mới được gọi /register
      final existingUsers = await db.q('SELECT COUNT(*) AS c FROM users');
      final totalUsers = int.tryParse('${existingUsers.first['c'] ?? 0}') ?? 0;
      if (totalUsers > 0) {
        final caller = _tryVerifyBearerToken(r);
        final callerRole = '${caller?['role'] ?? ''}'.toUpperCase();
        final callerId = int.tryParse('${caller?['id'] ?? ''}') ?? 0;
        if (caller == null || callerRole != 'ADMIN' || callerId <= 0) {
          return js(403, <String, String>{
            'error':
                'Hệ thống đã được khởi tạo. Vui lòng liên hệ Quản trị viên để cấp tài khoản nhân viên.',
          });
        }
        final adminRow = await db.q(
          'SELECT is_active FROM users WHERE user_id = ? LIMIT 1',
          <Object?>[callerId],
        );
        if (adminRow.isEmpty || !_isDbTrue(adminRow.first['is_active'])) {
          return js(403, <String, String>{
            'error': 'Tài khoản quản trị không còn hiệu lực',
          });
        }
      }

      final b = await readJson(r);
      final name = (b['name'] ?? b['full_name'] ?? '').toString().trim();
      final email = (b['email'] ?? '').toString().trim().toLowerCase();
      final password = (b['password'] ?? '').toString();
      if (name.length < 2 || name.length > 150) {
        return js(400, <String, String>{
          'error': 'Tên phải có từ 2 đến 150 ký tự',
        });
      }
      if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ||
          email.length > 150) {
        return js(400, <String, String>{'error': 'Email không hợp lệ'});
      }
      if (password.length < 8) {
        return js(400, <String, String>{
          'error': 'Mật khẩu cần tối thiểu 8 ký tự',
        });
      }

      String assignedRole = 'CASHIER';
      final id = await db.transaction((DbTx tx) async {
        final countBefore = await tx.q(
          'SELECT COUNT(*) AS c FROM users FOR UPDATE',
        );
        final currentCount = int.tryParse('${countBefore.first['c']}') ?? 0;
        if (currentCount > 0 && totalUsers == 0) {
          throw 'RACE_ALREADY_INITIALIZED';
        }
        final newId = await tx.exec(
          'INSERT INTO users(full_name,email,password_hash) VALUES(?,?,?)',
          <Object?>[name, email, BCrypt.hashpw(password, BCrypt.gensalt())],
        );
        assignedRole = currentCount == 0 ? 'ADMIN' : 'CASHIER';
        await tx.exec(
          'INSERT INTO user_roles(user_id,role_id) SELECT ?,role_id FROM roles WHERE role_name=?',
          <Object?>[newId, assignedRole],
        );
        return newId;
      });

      final token = JWT(<String, String>{
        'id': '$id',
        'role': assignedRole,
      }).sign(SecretKey(secret), expiresIn: const Duration(days: 7));
      return js(201, <String, Object?>{
        'id': id,
        'token': token,
        'name': name,
        'role': assignedRole,
      });
    } catch (e) {
      if (e == 'RACE_ALREADY_INITIALIZED') {
        return js(403, <String, String>{
          'error': 'Hệ thống đã được khởi tạo trước đó',
        });
      }
      final message = e.toString().contains('Duplicate')
          ? 'Email này đã được đăng ký'
          : 'Không tạo được tài khoản';
      return js(409, <String, String>{'error': message});
    }
  });

  router.post('/login', (Request r) async {
    try {
      final b = await readJson(r);
      final email = (b['email'] ?? '').toString().trim().toLowerCase();
      final pw = (b['password'] ?? '').toString();
      final clientIp = _clientIpOf(r);
      final attemptKey =
          'login_attempt:$clientIp:${email.isEmpty ? "_empty_" : email}';

      if (_isRateLimited(
        attemptKey,
        maxAttempts: 10,
        window: const Duration(seconds: 60),
      )) {
        return Response(
          429,
          body: jsonEncode(<String, String>{
            'error':
                'Quá nhiều lần đăng nhập thất bại. Vui lòng thử lại sau 60 giây.',
          }),
          headers: const <String, String>{
            'content-type': 'application/json; charset=utf-8',
            'retry-after': '60',
          },
        );
      }

      final res = await db.q(
        '''SELECT u.user_id, u.full_name, u.password_hash, u.is_active,
             (SELECT r.role_name FROM user_roles ur
              JOIN roles r ON r.role_id = ur.role_id
              WHERE ur.user_id = u.user_id LIMIT 1) AS role
           FROM users u WHERE u.email = ?''',
        <Object?>[email],
      );

      if (res.isEmpty ||
          !_isDbTrue(res.first['is_active']) ||
          !BCrypt.checkpw(pw, res.first['password_hash'].toString())) {
        return js(401, <String, String>{'error': 'Sai email hoặc mật khẩu'});
      }

      _clearRateLimit(attemptKey);

      final role = (res.first['role'] ?? 'CASHIER').toString();
      final permRows = role.toUpperCase() == 'ADMIN'
          ? await db.q('SELECT permission_code FROM permissions')
          : await db.q(
              '''SELECT p.permission_code
                 FROM role_permissions rp
                 JOIN roles ro ON ro.role_id = rp.role_id
                 JOIN permissions p ON p.permission_id = rp.permission_id
                 WHERE ro.role_name = ?''',
              <Object?>[role],
            );

      final token = JWT(<String, String>{
        'id': res.first['user_id'].toString(),
        'role': role,
      }).sign(SecretKey(secret), expiresIn: const Duration(days: 7));

      return js(200, <String, Object?>{
        'id': res.first['user_id'],
        'token': token,
        'name': res.first['full_name'],
        'role': role,
        'permissions': permRows
            .map((row) => '${row['permission_code']}')
            .toList(),
      });
    } on FormatException {
      return js(400, <String, String>{
        'error': 'Dữ liệu đăng nhập không đúng định dạng JSON',
      });
    } catch (e) {
      print('Login error: $e');
      return js(500, <String, String>{'error': 'Lỗi máy chủ khi đăng nhập'});
    }
  });

  router.get('/me', (Request r) async {
    final u = r.context['user'] as Map;
    final uid = int.tryParse(u['id'].toString()) ?? 0;
    final res = await db.q(
      'SELECT user_id, full_name, email, is_active FROM users WHERE user_id = ?',
      <Object?>[uid],
    );
    if (res.isEmpty || !_isDbTrue(res.first['is_active'])) {
      return js(401, <String, String>{
        'error': 'Tài khoản không tồn tại hoặc đã bị khóa',
      });
    }
    return js(200, <String, Object?>{
      'id': res.first['user_id'],
      'name': res.first['full_name'],
      'email': res.first['email'],
      'role': u['role'],
    });
  });

  // ---------- TẠO ĐƠN HÀNG NỘI BỘ TẠI QUẦY POS (CRIT-02 & CRIT-03) ----------
  router.post('/orders', (Request r) async {
    final user = r.context['user'] as Map;
    final role = '${user['role'] ?? ''}'.toUpperCase();
    final cashierUid = int.tryParse('${user['id'] ?? ''}') ?? 0;

    if (cashierUid <= 0 ||
        (role != 'ADMIN' &&
            role != 'MANAGER' &&
            role != 'CASHIER' &&
            !await canWrite(r, db, 'orders'))) {
      return js(403, <String, String>{'error': 'Không có quyền tạo đơn POS'});
    }

    final userRows = await db.q(
      'SELECT user_id, is_active FROM users WHERE user_id = ? LIMIT 1',
      <Object?>[cashierUid],
    );
    if (userRows.isEmpty || !_isDbTrue(userRows.first['is_active'])) {
      return js(403, <String, String>{
        'error': 'Tài khoản nhân viên không hợp lệ hoặc đã bị khóa',
      });
    }

    Map<String, dynamic> body;
    try {
      body = await readJson(r);
    } on FormatException {
      return js(400, <String, String>{
        'error': 'Dữ liệu gửi lên không đúng định dạng JSON',
      });
    }

    try {
      final tableId = int.tryParse('${body['table_id'] ?? ''}');
      if (tableId == null || tableId <= 0) {
        return js(400, <String, String>{'error': 'Vui lòng chọn bàn hợp lệ'});
      }

      final note = (body['note'] ?? '').toString().trim();
      if (note.length > 500) {
        return js(400, <String, String>{
          'error': 'Ghi chú đơn tối đa 500 ký tự',
        });
      }

      final checkoutMethodId = int.tryParse('${body['checkout_method_id'] ?? ''}');
      final couponCode = (body['coupon_code'] ?? '').toString().trim();

      final rawItems = body['items'];
      if (rawItems is! List || rawItems.isEmpty) {
        return js(400, <String, String>{
          'error': 'Vui lòng chọn ít nhất 1 món ăn',
        });
      }
      if (rawItems.length > 100) {
        return js(400, <String, String>{'error': 'Mỗi đơn tối đa 100 dòng món'});
      }

      final parsedItems = <Map<String, dynamic>>[];
      for (var i = 0; i < rawItems.length; i++) {
        final raw = rawItems[i];
        if (raw is! Map) {
          return js(400, <String, String>{
            'error': 'Món thứ ${i + 1} không đúng định dạng',
          });
        }
        final productId = int.tryParse('${raw['product_id'] ?? ''}');
        final quantity = num.tryParse('${raw['quantity'] ?? ''}');
        final itemNote = (raw['note'] ?? '').toString().trim();
        if (productId == null || productId <= 0) {
          return js(400, <String, String>{
            'error': 'Mã món thứ ${i + 1} không hợp lệ',
          });
        }
        if (quantity == null || quantity <= 0 || quantity > 999) {
          return js(400, <String, String>{
            'error': 'Số lượng món thứ ${i + 1} phải lớn hơn 0 và tối đa 999',
          });
        }
        if (itemNote.length > 200) {
          return js(400, <String, String>{
            'error': 'Ghi chú món thứ ${i + 1} tối đa 200 ký tự',
          });
        }
        parsedItems.add(<String, dynamic>{
          'product_id': productId,
          'quantity': _roundMoney(quantity),
          'note': itemNote,
        });
      }

      final uniqueIds =
          parsedItems.map((e) => e['product_id'] as int).toSet().toList();
      final placeholders = uniqueIds.map((_) => '?').join(',');
      final productRows = await db.q(
        '''SELECT p.product_id, p.product_name, p.price, p.is_available,
                  (p.deleted_at IS NULL AND (p.category_id IS NULL OR (COALESCE(c.is_active, TRUE) AND c.deleted_at IS NULL)) AND (pc.category_id IS NULL OR (COALESCE(pc.is_active, TRUE) AND pc.deleted_at IS NULL))) AS category_active,
                  COALESCE(t.tax_percent, pt.tax_percent, 0) AS tax_percent
           FROM products p
           LEFT JOIN categories c ON c.category_id = p.category_id
           LEFT JOIN categories pc ON pc.category_id = c.parent_id
           LEFT JOIN tax_rates t ON t.tax_rate_id = c.tax_rate_id AND t.deleted_at IS NULL
           LEFT JOIN tax_rates pt ON pt.tax_rate_id = pc.tax_rate_id AND pt.deleted_at IS NULL
           WHERE p.product_id IN ($placeholders)''',
        uniqueIds,
      );

      final productMap = <int, Map<String, dynamic>>{
        for (final row in productRows) int.parse('${row['product_id']}'): row,
      };

      final hhState = await _evaluateHappyHours(db);
      final activeHh = hhState['active'] as Map<String, dynamic>?;
      final hhPct = activeHh == null
          ? 0.0
          : (double.tryParse('${activeHh['discount_percent'] ?? 0}') ?? 0.0);
      double totalHhSavings = 0;

      final preparedItems = <Map<String, dynamic>>[];
      double subtotal = 0;
      double taxAmount = 0;

      for (final item in parsedItems) {
        final productId = item['product_id'] as int;
        final product = productMap[productId];
        if (product == null) {
          return js(404, <String, String>{
            'error': 'Không tìm thấy món ăn ID $productId',
          });
        }
        if (!_isDbTrue(product['is_available']) ||
            !_isDbTrue(product['category_active'])) {
          return js(400, <String, String>{
            'error': 'Món "${product['product_name']}" hiện đã tạm ngưng bán',
          });
        }
        final qty = item['quantity'] as double;
        final basePrice = double.tryParse('${product['price']}') ?? 0.0;
        final hhApplies =
            hhPct > 0 && _happyHourAppliesToProduct(activeHh, productId);
        final unitPrice = hhApplies
            ? _roundMoney(basePrice * (1.0 - hhPct.clamp(0.0, 100.0) / 100.0))
            : basePrice;
        final lineHhDiscount = hhApplies
            ? _roundMoney((basePrice - unitPrice) * qty)
            : 0.0;
        totalHhSavings = _roundMoney(totalHhSavings + lineHhDiscount);

        final taxPercent = double.tryParse('${product['tax_percent']}') ?? 0.0;
        final lineSubtotal = _roundMoney(unitPrice * qty);
        final lineTax = _roundMoney(lineSubtotal * taxPercent / 100);
        final lineTotal = _roundMoney(lineSubtotal + lineTax);

        subtotal = _roundMoney(subtotal + lineSubtotal);
        taxAmount = _roundMoney(taxAmount + lineTax);

        preparedItems.add(<String, dynamic>{
          'product_id': productId,
          'product_name': '${product['product_name']}',
          'quantity': qty,
          'unit_price': _roundMoney(unitPrice),
          'tax_percent': _roundMoney(taxPercent),
          'discount_amount': lineHhDiscount,
          'total_price': lineTotal,
          'note': item['note'],
        });
      }

      final grossBeforeDiscount = _roundMoney(subtotal + taxAmount);
      String finalOrderCode = await generateShortOrderCode('POS');
      double finalTotalAmount = grossBeforeDiscount;
      bool mergedIntoExisting = false;

      final requestedByProduct = <int, double>{};
      for (final item in parsedItems) {
        final pid = item['product_id'] as int;
        final q = item['quantity'] as double;
        requestedByProduct[pid] = (requestedByProduct[pid] ?? 0) + q;
      }

      final createdOrderId = await db.transaction((DbTx tx) async {
        final tableRows = await tx.q(
          'SELECT table_id, status FROM dining_tables WHERE table_id = ? AND deleted_at IS NULL FOR UPDATE',
          <Object?>[tableId],
        );
        if (tableRows.isEmpty) {
          throw 'TABLE_NOT_FOUND';
        }
        final tableStatus = '${tableRows.first['status'] ?? ''}'.toUpperCase();
        if (tableStatus == 'DISABLED') {
          throw 'TABLE_DISABLED';
        }

        // Kiểm tra tồn kho khả dụng (có trừ số lượng đang giữ chỗ ở các đơn mở - BUG-06 & BUG-14)
        await _assertAndLockAvailableStockInTx(tx, requestedByProduct);

        final bool allowMerge = (checkoutMethodId == null || checkoutMethodId <= 0) &&
            body['separate_order'] != true;
        if (allowMerge) {
          final openRows = await tx.q(
            '''SELECT * FROM orders
               WHERE table_id = ? AND status = 'OPEN'
               ORDER BY order_id ASC LIMIT 1
               FOR UPDATE''',
            <Object?>[tableId],
          );
          if (openRows.isNotEmpty) {
            final existing = openRows.first;
            final existingId = int.parse('${existing['order_id']}');
            finalOrderCode = '${existing['order_code']}';
            mergedIntoExisting = true;

            final oldSub =
                double.tryParse('${existing['subtotal'] ?? 0}') ?? 0.0;
            final oldTax =
                double.tryParse('${existing['tax_amount'] ?? 0}') ?? 0.0;
            final oldDisc =
                double.tryParse('${existing['discount_amount'] ?? 0}') ?? 0.0;
            final oldNote = '${existing['note'] ?? ''}'.trim();

            final mergedSub = _roundMoney(oldSub + subtotal);
            final mergedTax = _roundMoney(oldTax + taxAmount);
            final mergedGross = _roundMoney(mergedSub + mergedTax);

            int? appliedCouponId;
            double mergedDisc = oldDisc;
            final noteAdditions = <String>[];
            if (note.isNotEmpty &&
                note != 'Nhân viên gọi thêm món tại POS' &&
                !oldNote.contains(note)) {
              noteAdditions.add(note);
            }
            if (totalHhSavings > 0 && activeHh != null) {
              final hhTag =
                  '[Giờ vàng: ${activeHh['name']} (-${hhPct == hhPct.roundToDouble() ? hhPct.toInt() : hhPct}%)]';
              if (!oldNote.contains(hhTag)) {
                noteAdditions.add(hhTag);
              }
            }
            if (couponCode.isNotEmpty && oldDisc <= 0) {
              final resolved = await _resolveCouponInTx(
                tx,
                rawCode: couponCode,
                grossTotal: mergedGross,
              );
              appliedCouponId = resolved['coupon_id'] as int;
              mergedDisc = resolved['discount_amount'] as double;
              noteAdditions.add(
                '[Mã ưu đãi: ${resolved['code']} (-${mergedDisc.toInt()}đ)]',
              );
            }

            final mergedNote = <String>[
              if (oldNote.isNotEmpty) oldNote,
              ...noteAdditions,
            ].join(' | ');

            finalTotalAmount =
                _roundMoney(max(0.0, mergedGross - mergedDisc));

            await tx.exec(
              '''UPDATE orders
                 SET cashier_id = ?, subtotal = ?, tax_amount = ?,
                     discount_amount = ?, total_amount = ?, note = ?
                 WHERE order_id = ?''',
              <Object?>[
                cashierUid,
                mergedSub,
                mergedTax,
                mergedDisc,
                finalTotalAmount,
                mergedNote.isEmpty ? null : mergedNote,
                existingId,
              ],
            );

            if (appliedCouponId != null) {
              await _recordCouponUsageInTx(
                tx,
                couponId: appliedCouponId,
                orderId: existingId,
                customerId: int.tryParse('${existing['customer_id'] ?? ''}'),
              );
            }

            for (final item in preparedItems) {
              final itemNote = '${item['note']}';
              await tx.exec(
                '''INSERT INTO order_items(
                     order_id, product_id, product_name, quantity,
                     unit_price, tax_percent, discount_amount, total_price, status, note
                   ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, 'NEW', ?)''',
                <Object?>[
                  existingId,
                  item['product_id'],
                  item['product_name'],
                  item['quantity'],
                  item['unit_price'],
                  item['tax_percent'],
                  item['discount_amount'] ?? 0,
                  item['total_price'],
                  itemNote.isEmpty ? null : itemNote,
                ],
              );
            }

            if (tableStatus != 'OCCUPIED') {
              await tx.exec(
                "UPDATE dining_tables SET status = 'OCCUPIED' WHERE table_id = ?",
                <Object?>[tableId],
              );
            }
            return existingId;
          }
        }

        int? appliedCouponId;
        double discountAmount = 0;
        String finalNote = note;
        if (totalHhSavings > 0 && activeHh != null) {
          final hhTag =
              '[Giờ vàng: ${activeHh['name']} (-${hhPct == hhPct.roundToDouble() ? hhPct.toInt() : hhPct}%)]';
          finalNote = finalNote.isEmpty ? hhTag : '$finalNote | $hhTag';
        }
        if (couponCode.isNotEmpty) {
          final resolved = await _resolveCouponInTx(
            tx,
            rawCode: couponCode,
            grossTotal: grossBeforeDiscount,
          );
          appliedCouponId = resolved['coupon_id'] as int;
          discountAmount = resolved['discount_amount'] as double;
          final couponTag =
              '[Mã ưu đãi: ${resolved['code']} (-${discountAmount.toInt()}đ)]';
          finalNote = finalNote.isEmpty ? couponTag : '$finalNote | $couponTag';
        }
        finalTotalAmount = _roundMoney(
          max(0.0, grossBeforeDiscount - discountAmount),
        );

        final orderId = await tx.exec(
          '''INSERT INTO orders(
               order_code, table_id, customer_id, cashier_id,
               subtotal, tax_amount, discount_amount, total_amount, status, note
             ) VALUES(?, ?, NULL, ?, ?, ?, ?, ?, 'OPEN', ?)''',
          <Object?>[
            finalOrderCode,
            tableId,
            cashierUid,
            subtotal,
            taxAmount,
            discountAmount,
            finalTotalAmount,
            finalNote.isEmpty ? null : finalNote,
          ],
        );
        if (orderId == null) {
          throw Exception('Không tạo được bản ghi đơn hàng POS');
        }
        if (appliedCouponId != null) {
          await _recordCouponUsageInTx(
            tx,
            couponId: appliedCouponId,
            orderId: orderId,
          );
        }

        for (final item in preparedItems) {
          final itemNote = '${item['note']}';
          await tx.exec(
            '''INSERT INTO order_items(
                 order_id, product_id, product_name, quantity,
                 unit_price, tax_percent, discount_amount, total_price, status, note
               ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, 'NEW', ?)''',
            <Object?>[
              orderId,
              item['product_id'],
              item['product_name'],
              item['quantity'],
              item['unit_price'],
              item['tax_percent'],
              item['discount_amount'] ?? 0,
              item['total_price'],
              itemNote.isEmpty ? null : itemNote,
            ],
          );
        }

        if (checkoutMethodId != null && checkoutMethodId > 0) {
          await _executeOrderCheckoutInTx(
            tx,
            orderId: orderId,
            requestedMethodId: checkoutMethodId,
            cashierUserId: cashierUid,
          );
        } else if (tableStatus != 'OCCUPIED') {
          await tx.exec(
            "UPDATE dining_tables SET status = 'OCCUPIED' WHERE table_id = ?",
            <Object?>[tableId],
          );
        }

        return orderId;
      });

      try {
        await db.exec(
          'INSERT INTO activity_logs(user_id, action, entity_type, entity_id, details) VALUES(?, ?, ?, ?, ?)',
          <Object?>[
            cashierUid,
            mergedIntoExisting ? 'POS_ORDER_APPEND' : 'POS_ORDER',
            'orders',
            createdOrderId,
            jsonEncode(<String, Object>{
              'order_code': finalOrderCode,
              'table_id': tableId,
              'total_amount': finalTotalAmount,
              'merged': mergedIntoExisting,
              'checked_out': checkoutMethodId != null && checkoutMethodId > 0,
            }),
          ],
        );
      } catch (_) {}

      notifyPos('POS_ORDER', <String, dynamic>{
        'order_id': createdOrderId,
        'order_code': finalOrderCode,
        'table_id': tableId,
      });

      final createdOrder = await loadOrderSnapshot('$createdOrderId');
      return js(201, <String, Object?>{
        'id': createdOrderId,
        'order_id': createdOrderId,
        'order_code': finalOrderCode,
        'merged': mergedIntoExisting,
        'message': mergedIntoExisting
            ? 'Đã gộp món gọi thêm vào đơn đang mở của bàn'
            : 'Đã lưu đơn POS thành công',
        'order': createdOrder,
      });
    } catch (e) {
      if (e == 'TABLE_NOT_FOUND') {
        return js(404, <String, String>{'error': 'Không tìm thấy bàn đã chọn'});
      }
      if (e == 'TABLE_DISABLED') {
        return js(400, <String, String>{
          'error': 'Bàn này hiện đang tạm ngưng phục vụ',
        });
      }
      return js(400, <String, String>{'error': '$e'});
    }
  });

  // ---------- THANH TOÁN ĐƠN HÀNG POS ----------
  router.post('/orders/<id>/checkout', (Request r, String id) async {
    final user = r.context['user'] as Map;
    final role = '${user['role'] ?? ''}'.toUpperCase();
    final cashierUid = int.tryParse('${user['id'] ?? ''}') ?? 0;

    if (cashierUid <= 0 ||
        (role != 'ADMIN' &&
            role != 'MANAGER' &&
            role != 'CASHIER' &&
            !await canWrite(r, db, 'orders'))) {
      return js(403, <String, String>{'error': 'Không có quyền thanh toán'});
    }

    final userRows = await db.q(
      'SELECT user_id, is_active FROM users WHERE user_id = ? LIMIT 1',
      <Object?>[cashierUid],
    );
    if (userRows.isEmpty || !_isDbTrue(userRows.first['is_active'])) {
      return js(403, <String, String>{
        'error': 'Tài khoản nhân viên không hợp lệ hoặc đã bị khóa',
      });
    }

    final oid = int.tryParse(id);
    if (oid == null) {
      return js(400, <String, String>{'error': 'Mã đơn hàng không hợp lệ'});
    }
    try {
      final b = await readJson(r);
      final requestedMethodId = int.tryParse('${b['method_id'] ?? ''}');
      final couponCode = (b['coupon_code'] ?? '').toString().trim();
      await db.transaction((DbTx tx) async {
        await _executeOrderCheckoutInTx(
          tx,
          orderId: oid,
          requestedMethodId: requestedMethodId,
          cashierUserId: cashierUid,
          couponCode: couponCode.isEmpty ? null : couponCode,
        );
      });
      notifyPos('REFRESH', <String, dynamic>{'order_id': oid});
      notifyPos('ORDER_PAID', <String, dynamic>{'order_id': oid});
      return js(200, <String, String>{'message': 'Thanh toán thành công'});
    } on FormatException {
      return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
    } catch (e) {
      return js(400, <String, String>{'error': '$e'});
    }
  });

  // ---------- THANH TOÁN NGUYÊN TỬ TOÀN BÀN (HỖ TRỢ GỘP NHIỀU ĐƠN + COUPON TOÀN BÀN - BUG-09) ----------
  router.post('/tables/<id>/checkout', (Request r, String id) async {
    final user = r.context['user'] as Map;
    final role = '${user['role'] ?? ''}'.toUpperCase();
    final cashierUid = int.tryParse('${user['id'] ?? ''}') ?? 0;

    if (cashierUid <= 0 ||
        (role != 'ADMIN' &&
            role != 'MANAGER' &&
            role != 'CASHIER' &&
            !await canWrite(r, db, 'orders'))) {
      return js(403, <String, String>{'error': 'Không có quyền thanh toán'});
    }

    final tid = int.tryParse(id);
    if (tid == null || tid <= 0) {
      return js(400, <String, String>{'error': 'Mã bàn không hợp lệ'});
    }

    try {
      final b = await readJson(r);
      final requestedMethodId = int.tryParse('${b['method_id'] ?? ''}');
      final couponCode = (b['coupon_code'] ?? '').toString().trim();

      double totalPaid = 0;
      int checkedOutCount = 0;

      await db.transaction((DbTx tx) async {
        final tableRows = await tx.q(
          'SELECT table_id, status FROM dining_tables WHERE table_id = ? AND deleted_at IS NULL FOR UPDATE',
          <Object?>[tid],
        );
        if (tableRows.isEmpty) {
          throw 'Không tìm thấy bàn cần thanh toán';
        }

        final allActiveOrders = await tx.q(
          '''SELECT o.*,
                    (SELECT COUNT(*) FROM order_items oi
                     WHERE oi.order_id = o.order_id AND oi.status <> 'CANCELLED') AS item_cnt
             FROM orders o
             WHERE o.table_id = ? AND o.status NOT IN ('COMPLETED', 'CANCELLED')
             ORDER BY o.order_id ASC
             FOR UPDATE''',
          <Object?>[tid],
        );
        if (allActiveOrders.isEmpty) {
          throw 'Bàn này không có hóa đơn nào đang mở để thanh toán';
        }

        final activeOrders = allActiveOrders
            .where((o) => (int.tryParse('${o['item_cnt'] ?? 0}') ?? 0) > 0)
            .toList();
        if (activeOrders.isEmpty) {
          throw 'Bàn này chưa có món ăn nào trong hóa đơn. Vui lòng chọn món trước khi thanh toán hoặc đặt lại Bàn trống.';
        }

        // Tự động hủy các đơn giữ bàn rỗng 0 món còn sót lại (nếu có) để không sinh đơn 0,00 €
        for (final emptyOrd in allActiveOrders) {
          if ((int.tryParse('${emptyOrd['item_cnt'] ?? 0}') ?? 0) <= 0) {
            final emptyOid = int.parse('${emptyOrd['order_id']}');
            await tx.exec(
              "UPDATE orders SET status = 'CANCELLED' WHERE order_id = ?",
              <Object?>[emptyOid],
            );
          }
        }

        if (couponCode.isNotEmpty) {
          final eligibleOrders = activeOrders.where((o) {
            final disc = double.tryParse('${o['discount_amount'] ?? 0}') ?? 0;
            return disc <= 0;
          }).toList();

          if (eligibleOrders.isNotEmpty) {
            final eligibleGross = eligibleOrders.fold<double>(
              0.0,
              (s, o) =>
                  _roundMoney(s + (double.tryParse('${o['total_amount'] ?? 0}') ?? 0)),
            );
            final resolved = await _resolveCouponInTx(
              tx,
              rawCode: couponCode,
              grossTotal: eligibleGross,
            );
            final totalDiscount = resolved['discount_amount'] as double;
            double remainingDiscount = totalDiscount;

            for (var i = 0; i < eligibleOrders.length; i++) {
              final ord = eligibleOrders[i];
              final oid = int.parse('${ord['order_id']}');
              final ordGross =
                  double.tryParse('${ord['total_amount'] ?? 0}') ?? 0.0;
              final share = (i == eligibleOrders.length - 1)
                  ? remainingDiscount
                  : _roundMoney(
                      eligibleGross > 0
                          ? (totalDiscount * ordGross / eligibleGross)
                          : 0.0,
                    );
              final clampedShare = _roundMoney(min(ordGross, max(0.0, share)));
              remainingDiscount = _roundMoney(remainingDiscount - clampedShare);
              final newTotal = _roundMoney(max(0.0, ordGross - clampedShare));
              final prevNote = '${ord['note'] ?? ''}'.trim();
              final couponTag =
                  '[Mã ưu đãi bàn: ${resolved['code']} (-${clampedShare.toInt()}đ)]';
              final mergedNote =
                  prevNote.isEmpty ? couponTag : '$prevNote | $couponTag';

              await tx.exec(
                'UPDATE orders SET discount_amount = ?, total_amount = ?, note = ? WHERE order_id = ?',
                <Object?>[clampedShare, newTotal, mergedNote, oid],
              );
            }

            final primaryOrderId =
                int.parse('${eligibleOrders.first['order_id']}');
            await _recordCouponUsageInTx(
              tx,
              couponId: resolved['coupon_id'] as int,
              orderId: primaryOrderId,
              customerId: int.tryParse(
                '${eligibleOrders.first['customer_id'] ?? ''}',
              ),
            );
          }
        }

        for (final ord in activeOrders) {
          final oid = int.parse('${ord['order_id']}');
          await _executeOrderCheckoutInTx(
            tx,
            orderId: oid,
            requestedMethodId: requestedMethodId,
            cashierUserId: cashierUid,
          );
          final refreshed = await tx.q(
            'SELECT total_amount FROM orders WHERE order_id = ? LIMIT 1',
            <Object?>[oid],
          );
          if (refreshed.isNotEmpty) {
            totalPaid = _roundMoney(
              totalPaid +
                  (double.tryParse('${refreshed.first['total_amount'] ?? 0}') ?? 0),
            );
          }
          checkedOutCount++;
        }

        await tx.exec(
          "UPDATE dining_tables SET status = 'AVAILABLE' WHERE table_id = ?",
          <Object?>[tid],
        );
      });

      notifyPos('REFRESH', <String, dynamic>{'table_id': tid});
      notifyPos('ORDER_PAID', <String, dynamic>{'table_id': tid});
      return js(200, <String, Object?>{
        'message': 'Đã thanh toán toàn bộ bàn thành công',
        'orders_count': checkedOutCount,
        'total_paid': totalPaid,
      });
    } on FormatException {
      return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
    } catch (e) {
      return js(400, <String, String>{'error': '$e'});
    }
  });

  // ---------- QUẢN LÝ HÀNG & BÀN ----------
  crud(router, db, 'tax-rates', 'tax_rates', 'tax_rate_id', <String>[
    'tax_name',
    'tax_percent',
    'is_active',
  ]);
  crud(
    router,
    db,
    'categories',
    'categories',
    'category_id',
    <String>[
      'category_name',
      'parent_id',
      'food_type',
      'tax_rate_id',
      'description',
      'is_active',
    ],
    search: 'category_name',
    selectExpr: '''categories.*, categories.category_id AS id,
      (SELECT p.category_name FROM categories p WHERE p.category_id = categories.parent_id AND p.deleted_at IS NULL LIMIT 1) AS parent_name,
      (SELECT COUNT(*) FROM categories ch WHERE ch.parent_id = categories.category_id AND ch.deleted_at IS NULL AND COALESCE(ch.is_active, TRUE) = TRUE) AS child_count''',
    orderBy:
        'COALESCE(categories.parent_id, categories.category_id) ASC, CASE WHEN categories.parent_id IS NULL THEN 0 ELSE 1 END ASC, categories.category_id ASC',
    beforeSave: (Map<String, dynamic> body, int? id) async {
      final rawParent = body['parent_id'];
      if (rawParent == null || '$rawParent'.trim().isEmpty) {
        return null;
      }
      final parentId = int.tryParse('$rawParent');
      if (parentId == null || parentId <= 0) {
        return 'Nhóm cha không hợp lệ.';
      }
      if (id != null && parentId == id) {
        return 'Nhóm hàng không thể chọn chính nó làm nhóm cha.';
      }
      final parentRows = await db.q(
        'SELECT category_id, category_name, parent_id FROM categories WHERE category_id = ? AND deleted_at IS NULL LIMIT 1',
        <Object?>[parentId],
      );
      if (parentRows.isEmpty) {
        return 'Không tìm thấy nhóm cha đã chọn.';
      }
      if (parentRows.first['parent_id'] != null) {
        return 'Chỉ hỗ trợ phân cấp 2 tầng (Nhóm cha → Nhóm con). Không thể chọn nhóm con "${parentRows.first['category_name']}" làm nhóm cha.';
      }
      if (id != null) {
        final children = await db.q(
          'SELECT category_name FROM categories WHERE parent_id = ? AND deleted_at IS NULL LIMIT 1',
          <Object?>[id],
        );
        if (children.isNotEmpty) {
          return 'Nhóm này đang là Nhóm cha (đã có nhóm con) nên không thể chuyển thành nhóm con của nhóm khác.';
        }
      }
      return null;
    },
  );
  crud(
    router,
    db,
    'products',
    'products',
    'product_id',
    <String>[
      'category_id',
      'product_name',
      'product_code',
      'description',
      'price',
      'cost_price',
      'stock_quantity',
      'low_stock_threshold',
      'image_url',
      'is_available',
      'is_featured',
      'chef_recommended',
      'dietary_tags',
      'prep_time_minutes',
    ],
    search: 'product_name',
    // Khắc phục CRIT-02 & Phân cấp Cha-Con: Đính kèm parent_category_id, category_name dạng "Cha › Con" và kế thừa thuế nhóm cha
    selectExpr: '''products.*, products.product_id AS id,
      GREATEST(0, products.stock_quantity - COALESCE((SELECT SUM(oi.quantity) FROM order_items oi JOIN orders o ON o.order_id = oi.order_id WHERE oi.product_id = products.product_id AND o.status NOT IN ('COMPLETED', 'CANCELLED') AND oi.status <> 'CANCELLED'), 0)) AS available_stock,
      (SELECT c.parent_id FROM categories c WHERE c.category_id = products.category_id AND c.deleted_at IS NULL LIMIT 1) AS parent_category_id,
      COALESCE((SELECT CASE WHEN pc.category_name IS NOT NULL THEN CONCAT(pc.category_name, ' › ', c.category_name) ELSE c.category_name END FROM categories c LEFT JOIN categories pc ON pc.category_id = c.parent_id AND pc.deleted_at IS NULL WHERE c.category_id = products.category_id AND c.deleted_at IS NULL LIMIT 1), 'Chưa phân nhóm') AS category_name,
      COALESCE((SELECT COALESCE(t.tax_percent, pt.tax_percent, 0) FROM categories c LEFT JOIN categories pc ON pc.category_id = c.parent_id AND pc.deleted_at IS NULL LEFT JOIN tax_rates t ON t.tax_rate_id = c.tax_rate_id AND t.deleted_at IS NULL LEFT JOIN tax_rates pt ON pt.tax_rate_id = pc.tax_rate_id AND pt.deleted_at IS NULL WHERE c.category_id = products.category_id AND c.deleted_at IS NULL LIMIT 1), 0) AS tax_percent''',
    beforeSave: (Map<String, dynamic> body, int? id) async {
      if (!body.containsKey('category_id')) return null;
      final catId = int.tryParse('${body['category_id'] ?? ''}');
      if (catId == null || catId <= 0) {
        return 'Vui lòng chọn nhóm món hợp lệ.';
      }
      final catRows = await db.q(
        'SELECT category_id, category_name FROM categories WHERE category_id = ? AND deleted_at IS NULL LIMIT 1',
        <Object?>[catId],
      );
      if (catRows.isEmpty) {
        return 'Nhóm món đã chọn không tồn tại.';
      }
      final childRows = await db.q(
        'SELECT category_name FROM categories WHERE parent_id = ? AND deleted_at IS NULL AND COALESCE(is_active, TRUE) = TRUE ORDER BY category_id ASC LIMIT 4',
        <Object?>[catId],
      );
      if (childRows.isNotEmpty) {
        final childNames =
            childRows.map((r) => '${r['category_name']}').join(', ');
        return 'Nhóm "${catRows.first['category_name']}" là Nhóm cha đã có nhóm con ($childNames). Vui lòng chọn trực tiếp nhóm con cụ thể cho mặt hàng.';
      }
      return null;
    },
  );
  crud(router, db, 'spices', 'spices', 'spice_id', <String>[
    'spice_name',
    'extra_price',
    'is_active',
  ]);
  crud(
    router,
    db,
    'item-notes',
    'item_notes',
    'note_id',
    <String>['content', 'apply_to', 'category_id', 'is_active'],
    search: 'content',
    selectExpr: '''item_notes.*, item_notes.note_id AS id,
      COALESCE(item_notes.apply_to, 'ALL') AS apply_to,
      COALESCE(item_notes.is_active, TRUE) AS is_active''',
  );

  router.put('/layout/reorder', (Request r) async {
    if (!await canWrite(r, db, 'layout')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền sắp xếp màn hình bán',
      });
    }
    try {
      final body = await readJson(r);
      final pageNo = int.tryParse('${body['page_no']}');
      final rawIds = body['ids'];
      if (pageNo == null || pageNo < 1 || rawIds is! List) {
        return js(400, <String, String>{
          'error': 'Dữ liệu trang hoặc thứ tự không hợp lệ',
        });
      }
      final ids = rawIds.map((value) => int.tryParse('$value')).toList();
      if (ids.any((id) => id == null) || ids.toSet().length != ids.length) {
        return js(400, <String, String>{
          'error': 'Danh sách nút bị trùng hoặc có ID không hợp lệ',
        });
      }
      await db.transaction((DbTx tx) async {
        final existingRows = await tx.q(
          'SELECT layout_id FROM sale_screen_layout WHERE page_no=? ORDER BY position FOR UPDATE',
          <Object?>[pageNo],
        );
        final existing =
            existingRows.map((row) => int.parse('${row['layout_id']}')).toSet();
        if (existing.length != ids.length ||
            !existing.containsAll(ids.whereType<int>())) {
          throw 'LAYOUT_CHANGED';
        }
        for (var i = 0; i < ids.length; i++) {
          await tx.exec(
            'UPDATE sale_screen_layout SET position=? WHERE layout_id=?',
            <Object?>[1000000 + i, ids[i]],
          );
        }
        for (var i = 0; i < ids.length; i++) {
          await tx.exec(
            'UPDATE sale_screen_layout SET position=? WHERE layout_id=?',
            <Object?>[i + 1, ids[i]],
          );
        }
      });
      notifyPos('DATA_CHANGED', <String, dynamic>{'entity': 'layout'});
      return js(200, <String, String>{'message': 'Đã lưu thứ tự nút bán hàng'});
    } catch (e) {
      if (e == 'LAYOUT_CHANGED') {
        return js(400, <String, String>{
          'error': 'Danh sách nút đã thay đổi. Tải lại trang rồi thử lại',
        });
      }
      return js(400, <String, String>{
        'error': 'Không thể lưu thứ tự nút bán hàng',
      });
    }
  });

  crud(
    router,
    db,
    'layout',
    'sale_screen_layout',
    'layout_id',
    <String>['product_id', 'page_no', 'position', 'color'],
    softDelete: false,
  );
  List<int> _parseProductIdsInput(Object? raw) {
    final ids = <int>{};
    if (raw is List) {
      for (final item in raw) {
        final v = int.tryParse('$item'.trim());
        if (v != null && v > 0) ids.add(v);
      }
    } else if (raw is String && raw.trim().isNotEmpty) {
      for (final part in raw.split(RegExp(r'[,;\s]+'))) {
        final v = int.tryParse(part.trim());
        if (v != null && v > 0) ids.add(v);
      }
    }
    return ids.toList()..sort();
  }

  crud(
    router,
    db,
    'happy-hours',
    'happy_hours',
    'happy_hour_id',
    <String>[
      'name',
      'start_time',
      'end_time',
      'weekdays',
      'discount_percent',
      'is_active',
    ],
    enrichRows: (List<Map<String, dynamic>> rows) async {
      final hhIds = rows
          .map((r) => int.tryParse('${r['id'] ?? r['happy_hour_id']}'))
          .whereType<int>()
          .toList();
      if (hhIds.isEmpty) return rows;
      final ph = hhIds.map((_) => '?').join(',');
      final links = await db.q(
        'SELECT happy_hour_id, product_id FROM happy_hour_products WHERE happy_hour_id IN ($ph) ORDER BY product_id ASC',
        hhIds,
      );
      final byHh = <int, List<int>>{};
      for (final l in links) {
        final hid = int.tryParse('${l['happy_hour_id']}');
        final pid = int.tryParse('${l['product_id']}');
        if (hid != null && pid != null) {
          (byHh[hid] ??= <int>[]).add(pid);
        }
      }
      for (final r in rows) {
        final hid = int.tryParse('${r['id'] ?? r['happy_hour_id']}') ?? 0;
        final pids = byHh[hid] ?? const <int>[];
        r['product_ids'] = pids;
        r['product_ids_csv'] = pids.join(',');
      }
      return rows;
    },
    afterSave: (int entityId, Map<String, dynamic> body) async {
      if (!body.containsKey('product_ids') &&
          !body.containsKey('product_ids_csv')) {
        return;
      }
      final rawIds = body.containsKey('product_ids')
          ? body['product_ids']
          : body['product_ids_csv'];
      final pids = _parseProductIdsInput(rawIds);
      await db.transaction((DbTx tx) async {
        await tx.exec(
          'DELETE FROM happy_hour_products WHERE happy_hour_id = ?',
          <Object?>[entityId],
        );
        for (final pid in pids) {
          final exists = await tx.q(
            'SELECT 1 FROM products WHERE product_id = ? AND deleted_at IS NULL LIMIT 1',
            <Object?>[pid],
          );
          if (exists.isNotEmpty) {
            await tx.exec(
              'INSERT IGNORE INTO happy_hour_products(happy_hour_id, product_id) VALUES(?, ?)',
              <Object?>[entityId, pid],
            );
          }
        }
      });
    },
  );
  crud(router, db, 'areas', 'table_areas', 'area_id', <String>[
    'area_name',
    'description',
    'ambiance_tag',
    'image_url',
  ]);
  crud(router, db, 'tables', 'dining_tables', 'table_id', <String>[
    'area_id',
    'table_name',
    'capacity',
    'status',
  ]);
  // Endpoint riêng cho phép Thu ngân giải phóng bàn trống đơn an toàn mà không có quyền xóa/thêm bàn (BUG-12)
  router.put('/tables/<id>/status', (Request req, String id) async {
    final user = req.context['user'] as Map?;
    final role = '${user?['role'] ?? ''}'.toUpperCase();
    if (role != 'ADMIN' &&
        role != 'MANAGER' &&
        role != 'CASHIER' &&
        !await canWrite(req, db, 'tables')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền đổi trạng thái bàn',
      });
    }
    final tid = int.tryParse(id);
    if (tid == null || tid <= 0) {
      return js(400, <String, String>{'error': 'ID bàn không hợp lệ'});
    }
    try {
      final b = await readJson(req);
      final nextStatus = '${b['status'] ?? ''}'.trim().toUpperCase();
      if (!<String>{'AVAILABLE', 'OCCUPIED', 'RESERVED'}.contains(nextStatus)) {
        return js(400, <String, String>{
          'error': 'Trạng thái bàn chỉ chấp nhận AVAILABLE, OCCUPIED, RESERVED',
        });
      }
      final tbl = await db.q(
        'SELECT table_id FROM dining_tables WHERE table_id = ? AND deleted_at IS NULL LIMIT 1',
        <Object?>[tid],
      );
      if (tbl.isEmpty) {
        return js(404, <String, String>{'error': 'Không tìm thấy bàn'});
      }
      if (nextStatus == 'AVAILABLE') {
        final openOrdersWithItems = await db.q(
          '''SELECT o.order_id
             FROM orders o
             WHERE o.table_id = ?
               AND o.status NOT IN ('COMPLETED', 'CANCELLED')
               AND EXISTS (
                 SELECT 1 FROM order_items oi
                 WHERE oi.order_id = o.order_id AND oi.status <> 'CANCELLED'
               )
             LIMIT 1''',
          <Object?>[tid],
        );
        if (openOrdersWithItems.isNotEmpty) {
          return js(409, <String, String>{
            'error': 'Bàn đang có hóa đơn món ăn chưa thanh toán, không thể chuyển về Bàn trống',
          });
        }
        // Tự động hủy các đơn giữ chỗ rỗng 0 món và hoàn tất trạng thái đặt bàn đang ngồi trên bàn này
        await db.exec(
          '''UPDATE orders
             SET status = 'CANCELLED'
             WHERE table_id = ?
               AND status NOT IN ('COMPLETED', 'CANCELLED')''',
          <Object?>[tid],
        );
        await db.exec(
          '''UPDATE reservations
             SET status = 'COMPLETED'
             WHERE table_id = ? AND status = 'SEATED' ''',
          <Object?>[tid],
        );
        notifyPos('RESERVATION_UPDATED', <String, dynamic>{'table_id': tid});
      }
      await db.exec(
        'UPDATE dining_tables SET status = ? WHERE table_id = ?',
        <Object?>[nextStatus, tid],
      );
      if (nextStatus == 'AVAILABLE') {
        try {
          await db.exec(
            '''UPDATE reservations r
               LEFT JOIN orders o ON o.order_id = r.seated_order_id
               SET r.status = 'COMPLETED'
               WHERE r.status = 'SEATED'
                 AND r.table_id = ?
                 AND (r.seated_order_id IS NULL OR o.status IN ('COMPLETED', 'CANCELLED'))''',
            <Object?>[tid],
          );
        } catch (_) {}
      }
      notifyPos('DATA_CHANGED', <String, dynamic>{'entity': 'tables', 'id': tid});
      return js(200, <String, String>{'message': 'Đã cập nhật trạng thái bàn'});
    } on FormatException {
      return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
    } catch (e) {
      return js(400, <String, String>{'error': 'Không cập nhật được bàn: $e'});
    }
  });
  crud(router, db, 'payment-methods', 'payment_methods', 'method_id', <String>[
    'method_name',
    'is_active',
  ]);

  // ---------- TRANG LÝ DO XÓA/TRẢ (THÙNG RÁC CÓ LÝ DO: HOÀN LẠI & XÓA LUÔN) ----------
  Future<List<Map<String, dynamic>>> inspectEntityRelations(
    String entityPath,
    int entityId,
  ) async {
    final links = <Map<String, dynamic>>[];

    void addLink({
      required String label,
      int count = 1,
      String? samples,
      String? impact,
    }) {
      links.add(<String, dynamic>{
        'label': label,
        'count': count,
        if (samples != null && samples.isNotEmpty) 'samples': samples,
        if (impact != null && impact.isNotEmpty) 'impact': impact,
      });
    }

    switch (entityPath) {
      case 'products':
        final catRows = await db.q(
          '''SELECT CASE
                      WHEN pc.category_name IS NOT NULL THEN CONCAT(pc.category_name, ' › ', c.category_name)
                      ELSE c.category_name
                    END AS cat_name
             FROM products p
             JOIN categories c ON c.category_id = p.category_id
             LEFT JOIN categories pc ON pc.category_id = c.parent_id
             WHERE p.product_id = ? LIMIT 1''',
          <Object?>[entityId],
        );
        if (catRows.isNotEmpty &&
            '${catRows.first['cat_name'] ?? ''}'.trim().isNotEmpty) {
          addLink(
            label: 'Thuộc nhóm hàng: ${catRows.first['cat_name']}',
          );
        }
        final ordStat = await db.q(
          '''SELECT COUNT(DISTINCT oi.order_id) AS order_cnt,
                    COALESCE(SUM(oi.quantity), 0) AS total_qty
             FROM order_items oi
             WHERE oi.product_id = ?''',
          <Object?>[entityId],
        );
        final orderCnt = int.tryParse('${ordStat.first['order_cnt'] ?? 0}') ?? 0;
        if (orderCnt > 0) {
          final ordSamples = await db.q(
            '''SELECT o.order_code
               FROM order_items oi
               JOIN orders o ON o.order_id = oi.order_id
               WHERE oi.product_id = ?
               GROUP BY o.order_id, o.order_code
               ORDER BY o.order_id DESC LIMIT 4''',
            <Object?>[entityId],
          );
          final codes = ordSamples.map((r) => '${r['order_code']}').join(', ');
          final qtyRaw = double.tryParse('${ordStat.first['total_qty'] ?? 0}') ?? 0;
          final qtyLabel =
              qtyRaw == qtyRaw.roundToDouble() ? '${qtyRaw.toInt()}' : '$qtyRaw';
          addLink(
            label: 'Đã xuất hiện trong $orderCnt đơn hàng (tổng $qtyLabel phần)',
            count: orderCnt,
            samples: codes,
            impact:
                'Tên món và doanh thu trên hóa đơn cũ vẫn được giữ nguyên an toàn.',
          );
        }
        final layoutCnt = int.tryParse(
              '${(await db.q('SELECT COUNT(*) c FROM sale_screen_layout WHERE product_id=?', <Object?>[entityId])).first['c']}',
            ) ??
            0;
        if (layoutCnt > 0) {
          addLink(
            label: 'Đang gắn trên $layoutCnt nút bán nhanh POS',
            count: layoutCnt,
            impact: 'Nút bán nhanh tương ứng sẽ được gỡ tự động.',
          );
        }
        final hhRows = await db.q(
          '''SELECT h.name FROM happy_hour_products hp
             JOIN happy_hours h ON h.happy_hour_id = hp.happy_hour_id
             WHERE hp.product_id = ? LIMIT 4''',
          <Object?>[entityId],
        );
        if (hhRows.isNotEmpty) {
          addLink(
            label: 'Đang gắn trong ${hhRows.length} chương trình Giờ vàng',
            count: hhRows.length,
            samples: hhRows.map((r) => '${r['name']}').join(', '),
          );
        }
        final spRows = await db.q(
          '''SELECT s.spice_name FROM product_spices ps
             JOIN spices s ON s.spice_id = ps.spice_id
             WHERE ps.product_id = ? LIMIT 4''',
          <Object?>[entityId],
        );
        if (spRows.isNotEmpty) {
          addLink(
            label: 'Đang gắn với ${spRows.length} gia vị đi kèm',
            count: spRows.length,
            samples: spRows.map((r) => '${r['spice_name']}').join(', '),
          );
        }
        break;

      case 'categories':
        final parentRows = await db.q(
          '''SELECT pc.category_name FROM categories c
             JOIN categories pc ON pc.category_id = c.parent_id
             WHERE c.category_id = ? LIMIT 1''',
          <Object?>[entityId],
        );
        if (parentRows.isNotEmpty) {
          addLink(
            label: 'Là nhóm con thuộc nhóm cha: ${parentRows.first['category_name']}',
          );
        }
        final childRows = await db.q(
          'SELECT category_name FROM categories WHERE parent_id = ? ORDER BY category_id ASC',
          <Object?>[entityId],
        );
        if (childRows.isNotEmpty) {
          addLink(
            label: 'Đang là Nhóm cha của ${childRows.length} nhóm con',
            count: childRows.length,
            samples: childRows.take(5).map((r) => '${r['category_name']}').join(', '),
            impact: 'Các nhóm con sẽ tách thành nhóm độc lập (không bị xóa).',
          );
        }
        final prodRows = await db.q(
          'SELECT product_name FROM products WHERE category_id = ? ORDER BY product_id ASC',
          <Object?>[entityId],
        );
        if (prodRows.isNotEmpty) {
          addLink(
            label: 'Đang chứa ${prodRows.length} mặt hàng',
            count: prodRows.length,
            samples: prodRows.take(5).map((r) => '${r['product_name']}').join(', '),
            impact:
                'Các mặt hàng sẽ chuyển về "Chưa phân nhóm" (không làm mất món).',
          );
        }
        final noteRows = await db.q(
          'SELECT content FROM item_notes WHERE category_id = ?',
          <Object?>[entityId],
        );
        if (noteRows.isNotEmpty) {
          addLink(
            label: 'Đang gắn với ${noteRows.length} ghi chú món ăn riêng',
            count: noteRows.length,
            samples: noteRows.take(4).map((r) => '${r['content']}').join(', '),
          );
        }
        break;

      case 'tax-rates':
        final catRows = await db.q(
          'SELECT category_name FROM categories WHERE tax_rate_id = ?',
          <Object?>[entityId],
        );
        if (catRows.isNotEmpty) {
          addLink(
            label: 'Đang áp dụng cho ${catRows.length} nhóm hàng',
            count: catRows.length,
            samples: catRows.take(5).map((r) => '${r['category_name']}').join(', '),
            impact: 'Các nhóm hàng này sẽ được gỡ mức thuế.',
          );
        }
        break;

      case 'areas':
        final tblRows = await db.q(
          'SELECT table_name FROM dining_tables WHERE area_id = ? ORDER BY table_id ASC',
          <Object?>[entityId],
        );
        if (tblRows.isNotEmpty) {
          addLink(
            label: 'Đang chứa ${tblRows.length} bàn ăn',
            count: tblRows.length,
            samples: tblRows
                .take(5)
                .map((r) => 'Bàn ${r['table_name']}')
                .join(', '),
            impact: 'Các bàn sẽ được gỡ liên kết khu vực (không bị xóa bàn).',
          );
        }
        break;

      case 'tables':
        final areaRows = await db.q(
          '''SELECT a.area_name FROM dining_tables t
             JOIN table_areas a ON a.area_id = t.area_id
             WHERE t.table_id = ? LIMIT 1''',
          <Object?>[entityId],
        );
        if (areaRows.isNotEmpty) {
          addLink(label: 'Thuộc khu vực: ${areaRows.first['area_name']}');
        }
        final ordCnt = int.tryParse(
              '${(await db.q('SELECT COUNT(*) c FROM orders WHERE table_id=?', <Object?>[entityId])).first['c']}',
            ) ??
            0;
        if (ordCnt > 0) {
          final ordSamples = await db.q(
            'SELECT order_code FROM orders WHERE table_id=? ORDER BY order_id DESC LIMIT 4',
            <Object?>[entityId],
          );
          addLink(
            label: 'Đang liên kết với $ordCnt đơn hàng lịch sử',
            count: ordCnt,
            samples: ordSamples.map((r) => '${r['order_code']}').join(', '),
            impact: 'Các hóa đơn lịch sử vẫn được giữ nguyên doanh thu.',
          );
        }
        break;

      case 'payment-methods':
        final payCnt = int.tryParse(
              '${(await db.q('SELECT COUNT(*) c FROM payments WHERE method_id=?', <Object?>[entityId])).first['c']}',
            ) ??
            0;
        if (payCnt > 0) {
          addLink(
            label: 'Đã sử dụng trong $payCnt giao dịch thanh toán',
            count: payCnt,
            impact: 'Lịch sử thanh toán vẫn được giữ nguyên đầy đủ số tiền.',
          );
        }
        break;

      case 'customers':
        final ordCnt = int.tryParse(
              '${(await db.q('SELECT COUNT(*) c FROM orders WHERE customer_id=?', <Object?>[entityId])).first['c']}',
            ) ??
            0;
        if (ordCnt > 0) {
          addLink(label: 'Đang gắn với $ordCnt đơn hàng', count: ordCnt);
        }
        final cpCnt = int.tryParse(
              '${(await db.q('SELECT COUNT(*) c FROM coupon_usages WHERE customer_id=?', <Object?>[entityId])).first['c']}',
            ) ??
            0;
        if (cpCnt > 0) {
          addLink(label: 'Có $cpCnt lượt sử dụng mã giảm giá', count: cpCnt);
        }
        break;

      case 'coupons':
        final cpCnt = int.tryParse(
              '${(await db.q('SELECT COUNT(*) c FROM coupon_usages WHERE coupon_id=?', <Object?>[entityId])).first['c']}',
            ) ??
            0;
        if (cpCnt > 0) {
          final ordSamples = await db.q(
            '''SELECT o.order_code FROM coupon_usages cu
               JOIN orders o ON o.order_id = cu.order_id
               WHERE cu.coupon_id = ? ORDER BY cu.usage_id DESC LIMIT 4''',
            <Object?>[entityId],
          );
          addLink(
            label: 'Đã được áp dụng trên $cpCnt đơn hàng',
            count: cpCnt,
            samples: ordSamples.map((r) => '${r['order_code']}').join(', '),
            impact: 'Số tiền đã giảm trên hóa đơn cũ vẫn được giữ nguyên.',
          );
        }
        break;

      case 'spices':
        final prodRows = await db.q(
          '''SELECT p.product_name FROM product_spices ps
             JOIN products p ON p.product_id = ps.product_id
             WHERE ps.spice_id = ?''',
          <Object?>[entityId],
        );
        if (prodRows.isNotEmpty) {
          addLink(
            label: 'Đang gắn với ${prodRows.length} mặt hàng',
            count: prodRows.length,
            samples: prodRows.take(5).map((r) => '${r['product_name']}').join(', '),
          );
        }
        break;

      case 'item-notes':
        final catRows = await db.q(
          '''SELECT c.category_name FROM item_notes n
             JOIN categories c ON c.category_id = n.category_id
             WHERE n.note_id = ? LIMIT 1''',
          <Object?>[entityId],
        );
        if (catRows.isNotEmpty) {
          addLink(
            label: 'Áp dụng riêng cho nhóm hàng: ${catRows.first['category_name']}',
          );
        }
        break;

      case 'happy-hours':
        final prodRows = await db.q(
          '''SELECT p.product_name FROM happy_hour_products hp
             JOIN products p ON p.product_id = hp.product_id
             WHERE hp.happy_hour_id = ?''',
          <Object?>[entityId],
        );
        if (prodRows.isNotEmpty) {
          addLink(
            label: 'Áp dụng riêng cho ${prodRows.length} mặt hàng',
            count: prodRows.length,
            samples: prodRows.take(5).map((r) => '${r['product_name']}').join(', '),
          );
        }
        break;
    }

    return links;
  }

  router.get('/void-reasons', (Request r) async {
    if (!await canRead(r, db, 'void-reasons')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền xem Lý do xóa/trả',
      });
    }
    final params = r.url.queryParameters;
    final q = (params['q'] ?? '').trim();
    final entity = (params['entity'] ?? '').trim();

    final where = <String>[];
    final args = <Object?>[];
    if (entity.isNotEmpty && entity != 'ALL') {
      where.add('entity_path = ?');
      args.add(entity);
    }
    if (q.isNotEmpty) {
      where.add('(record_title LIKE ? OR reason LIKE ? OR entity_label LIKE ?)');
      args.add('%$q%');
      args.add('%$q%');
      args.add('%$q%');
    }
    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.q(
      '''SELECT trash_id AS id, trash_id, entity_path, entity_label,
                entity_id, record_title, reason, deleted_by,
                COALESCE(deleted_by_name, 'Quản trị viên') AS deleted_by_name,
                details_summary, deleted_at
         FROM deleted_records
         $whereSql
         ORDER BY deleted_at DESC, trash_id DESC
         LIMIT 500''',
      args,
    );
    return js(200, rows.map(toJson).toList());
  });

  router.get('/void-reasons/<id>/relations', (Request r, String id) async {
    if (!await canRead(r, db, 'void-reasons')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền xem thông tin liên kết',
      });
    }
    final tid = int.tryParse(id);
    if (tid == null) {
      return js(400, <String, String>{'error': 'ID không hợp lệ'});
    }
    try {
      final rows = await db.q(
        'SELECT * FROM deleted_records WHERE trash_id = ? LIMIT 1',
        <Object?>[tid],
      );
      if (rows.isEmpty) {
        return js(404, <String, String>{
          'error': 'Không tìm thấy mục đã xóa này',
        });
      }
      final rec = toJson(rows.first);
      final entityPath = '${rec['entity_path']}';
      final entityId = int.parse('${rec['entity_id']}');
      final relations = await inspectEntityRelations(entityPath, entityId);
      return js(200, <String, Object?>{
        'trash_id': tid,
        'entity_path': entityPath,
        'entity_label': rec['entity_label'],
        'entity_id': entityId,
        'record_title': rec['record_title'],
        'reason': rec['reason'],
        'relations': relations,
      });
    } catch (e) {
      print('Relations inspect error: $e');
      return js(500, <String, String>{
        'error': 'Không truy vấn được liên kết dữ liệu: $e',
      });
    }
  });

  router.post('/void-reasons/<id>/restore', (Request r, String id) async {
    if (!await canWrite(r, db, 'void-reasons')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền hoàn lại dữ liệu',
      });
    }
    final tid = int.tryParse(id);
    if (tid == null) {
      return js(400, <String, String>{'error': 'ID không hợp lệ'});
    }
    final rows = await db.q(
      'SELECT * FROM deleted_records WHERE trash_id = ? LIMIT 1',
      <Object?>[tid],
    );
    if (rows.isEmpty) {
      return js(404, <String, String>{
        'error': 'Không tìm thấy mục cần hoàn lại',
      });
    }
    final rec = rows.first;
    final entityPath = '${rec['entity_path']}';
    final tableName = '${rec['table_name']}';
    final pkCol = '${rec['pk_col']}';
    final entityId = int.parse('${rec['entity_id']}');
    final recordTitle = '${rec['record_title']}';
    final entityLabel = '${rec['entity_label']}';

    if (!_entityLabels.containsKey(entityPath)) {
      return js(400, <String, String>{
        'error': 'Phân hệ dữ liệu không hỗ trợ hoàn lại',
      });
    }

    try {
      await db.transaction((DbTx tx) async {
        await tx.exec(
          'UPDATE $tableName SET deleted_at = NULL WHERE $pkCol = ?',
          <Object?>[entityId],
        );
        await tx.exec(
          'DELETE FROM deleted_records WHERE trash_id = ?',
          <Object?>[tid],
        );
      });

      final user = r.context['user'] as Map?;
      try {
        await db.exec(
          'INSERT INTO activity_logs(user_id, action, entity_type, entity_id, details) VALUES(?, ?, ?, ?, ?)',
          <Object?>[
            int.tryParse('${user?['id']}'),
            'RESTORE',
            entityPath,
            entityId,
            jsonEncode(<String, String>{'title': recordTitle}),
          ],
        );
      } catch (_) {}

      notifyPos('DATA_CHANGED', <String, dynamic>{
        'entity': entityPath,
        'action': 'RESTORE',
        'id': entityId,
      });

      return js(200, <String, Object?>{
        'message': 'Đã hoàn lại $entityLabel "$recordTitle" thành công',
        'entity_path': entityPath,
        'entity_id': entityId,
      });
    } catch (e) {
      if ('$e'.contains('Duplicate entry')) {
        return js(409, <String, String>{
          'error':
              'Không thể hoàn lại vì hiện đang có bản ghi trùng tên/mã hoạt động.',
        });
      }
      return js(400, <String, String>{'error': 'Không hoàn lại được: $e'});
    }
  });

  router.delete('/void-reasons/<id>', (Request r, String id) async {
    if (!await canWrite(r, db, 'void-reasons')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền xóa vĩnh viễn dữ liệu',
      });
    }
    final tid = int.tryParse(id);
    if (tid == null) {
      return js(400, <String, String>{'error': 'ID không hợp lệ'});
    }
    final rows = await db.q(
      'SELECT * FROM deleted_records WHERE trash_id = ? LIMIT 1',
      <Object?>[tid],
    );
    if (rows.isEmpty) {
      return js(404, <String, String>{
        'error': 'Không tìm thấy mục cần xóa vĩnh viễn',
      });
    }
    final rec = rows.first;
    final entityPath = '${rec['entity_path']}';
    final tableName = '${rec['table_name']}';
    final pkCol = '${rec['pk_col']}';
    final entityId = int.parse('${rec['entity_id']}');
    final recordTitle = '${rec['record_title']}';
    final entityLabel = '${rec['entity_label']}';

    if (!_entityLabels.containsKey(entityPath)) {
      return js(400, <String, String>{
        'error': 'Phân hệ dữ liệu không hợp lệ',
      });
    }

    if (entityPath == 'tables') {
      final activeOrders = await db.q(
        "SELECT order_code FROM orders WHERE table_id=? AND status NOT IN ('COMPLETED','CANCELLED') LIMIT 1",
        <Object?>[entityId],
      );
      if (activeOrders.isNotEmpty) {
        return js(400, <String, String>{
          'error':
              'Bàn đang gắn với đơn chưa hoàn tất (${activeOrders.first['order_code']}), không thể xóa luôn.',
        });
      }
    }

    try {
      await db.transaction((DbTx tx) async {
        switch (entityPath) {
          case 'products':
            await tx.exec(
              'DELETE FROM inventory_transactions WHERE product_id = ?',
              <Object?>[entityId],
            );
            await tx.exec(
              'DELETE FROM sale_screen_layout WHERE product_id = ?',
              <Object?>[entityId],
            );
            await tx.exec(
              'DELETE FROM happy_hour_products WHERE product_id = ?',
              <Object?>[entityId],
            );
            await tx.exec(
              'DELETE FROM product_spices WHERE product_id = ?',
              <Object?>[entityId],
            );
            await tx.exec(
              'DELETE FROM product_images WHERE product_id = ?',
              <Object?>[entityId],
            );
            await tx.exec(
              'UPDATE order_items SET product_id = NULL WHERE product_id = ?',
              <Object?>[entityId],
            );
            break;
          case 'categories':
            await tx.exec(
              'UPDATE categories SET parent_id = NULL WHERE parent_id = ?',
              <Object?>[entityId],
            );
            await tx.exec(
              'UPDATE products SET category_id = NULL WHERE category_id = ?',
              <Object?>[entityId],
            );
            await tx.exec(
              'UPDATE item_notes SET category_id = NULL WHERE category_id = ?',
              <Object?>[entityId],
            );
            break;
          case 'tax-rates':
            await tx.exec(
              'UPDATE categories SET tax_rate_id = NULL WHERE tax_rate_id = ?',
              <Object?>[entityId],
            );
            break;
          case 'areas':
            await tx.exec(
              'UPDATE dining_tables SET area_id = NULL WHERE area_id = ?',
              <Object?>[entityId],
            );
            break;
          case 'tables':
            await tx.exec(
              'UPDATE orders SET table_id = NULL WHERE table_id = ?',
              <Object?>[entityId],
            );
            break;
          case 'payment-methods':
            await tx.exec(
              'UPDATE payments SET method_id = NULL WHERE method_id = ?',
              <Object?>[entityId],
            );
            break;
          case 'customers':
            await tx.exec(
              'UPDATE orders SET customer_id = NULL WHERE customer_id = ?',
              <Object?>[entityId],
            );
            await tx.exec(
              'UPDATE coupon_usages SET customer_id = NULL WHERE customer_id = ?',
              <Object?>[entityId],
            );
            break;
          case 'coupons':
            await tx.exec(
              'DELETE FROM coupon_usages WHERE coupon_id = ?',
              <Object?>[entityId],
            );
            break;
          case 'spices':
            await tx.exec(
              'DELETE FROM product_spices WHERE spice_id = ?',
              <Object?>[entityId],
            );
            break;
          case 'happy-hours':
            await tx.exec(
              'DELETE FROM happy_hour_products WHERE happy_hour_id = ?',
              <Object?>[entityId],
            );
            break;
        }

        await tx.exec(
          'DELETE FROM $tableName WHERE $pkCol = ?',
          <Object?>[entityId],
        );
        await tx.exec(
          'DELETE FROM deleted_records WHERE trash_id = ?',
          <Object?>[tid],
        );
      });

      final user = r.context['user'] as Map?;
      try {
        await db.exec(
          'INSERT INTO activity_logs(user_id, action, entity_type, entity_id, details) VALUES(?, ?, ?, ?, ?)',
          <Object?>[
            int.tryParse('${user?['id']}'),
            'PERMANENT_DELETE',
            entityPath,
            entityId,
            jsonEncode(<String, String>{'title': recordTitle}),
          ],
        );
      } catch (_) {}

      notifyPos('DATA_CHANGED', <String, dynamic>{
        'entity': entityPath,
        'action': 'PERMANENT_DELETE',
        'id': entityId,
      });

      return js(200, <String, Object?>{
        'message': 'Đã xóa vĩnh viễn $entityLabel "$recordTitle"',
      });
    } catch (e) {
      return js(409, <String, String>{
        'error': 'Không thể xóa vĩnh viễn bản ghi này: $e',
      });
    }
  });

  crud(
    router,
    db,
    'customers',
    'customers',
    'customer_id',
    <String>['full_name', 'phone', 'email'],
    search: 'full_name',
  );
  crud(router, db, 'coupons', 'coupons', 'coupon_id', <String>[
    'code',
    'discount_type',
    'discount_value',
    'min_order',
    'start_date',
    'end_date',
    'max_uses',
    'is_active',
  ]);
  crud(router, db, 'devices', 'devices', 'device_id', <String>[
    'device_name',
    'device_type',
    'ip_address',
    'is_active',
  ]);
  // ---------- QUẢN LÝ VAI TRÒ (CHỈ ADMIN & BẢO VỆ VAI TRÒ HỆ THỐNG - BUG-05) ----------
  const systemRoles = <String>{'ADMIN', 'MANAGER', 'CASHIER'};
  router.get('/roles', (Request req) async {
    final callerRole =
        '${(req.context['user'] as Map?)?['role'] ?? ''}'.toUpperCase();
    if (callerRole != 'ADMIN') {
      return js(403, <String, String>{
        'error': 'Chỉ ADMIN được xem danh sách vai trò hệ thống',
      });
    }
    final rows = await db.q(
      'SELECT *, role_id AS id FROM roles ORDER BY role_id ASC',
    );
    return js(200, rows.map(toJson).toList());
  });
  router.post('/roles', (Request req) async {
    final callerRole =
        '${(req.context['user'] as Map?)?['role'] ?? ''}'.toUpperCase();
    if (callerRole != 'ADMIN') {
      return js(403, <String, String>{
        'error': 'Chỉ ADMIN được tạo vai trò mới',
      });
    }
    try {
      final b = await readJson(req);
      final roleName = '${b['role_name'] ?? ''}'.trim().toUpperCase();
      final desc = b['description']?.toString().trim();
      if (roleName.isEmpty ||
          !RegExp(r'^[A-Z0-9_]{2,50}$').hasMatch(roleName)) {
        return js(400, <String, String>{
          'error': 'Mã vai trò không hợp lệ (2–50 ký tự chữ/số/gạch dưới)',
        });
      }
      final id = await db.exec(
        'INSERT INTO roles(role_name, description) VALUES(?, ?)',
        <Object?>[roleName, desc],
      );
      return js(201, <String, Object?>{'id': id});
    } on FormatException {
      return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
    } catch (e) {
      if ('$e'.contains('Duplicate entry')) {
        return js(409, <String, String>{'error': 'Vai trò này đã tồn tại'});
      }
      return js(400, <String, String>{'error': 'Không tạo được vai trò: $e'});
    }
  });
  router.put('/roles/<id>', (Request req, String id) async {
    final callerRole =
        '${(req.context['user'] as Map?)?['role'] ?? ''}'.toUpperCase();
    if (callerRole != 'ADMIN') {
      return js(403, <String, String>{
        'error': 'Chỉ ADMIN được chỉnh sửa vai trò',
      });
    }
    final rid = int.tryParse(id);
    if (rid == null) {
      return js(400, <String, String>{'error': 'ID vai trò không hợp lệ'});
    }
    try {
      final existing = await db.q(
        'SELECT role_name FROM roles WHERE role_id = ? LIMIT 1',
        <Object?>[rid],
      );
      if (existing.isEmpty) {
        return js(404, <String, String>{'error': 'Không tìm thấy vai trò'});
      }
      final currentName = '${existing.first['role_name']}'.toUpperCase();
      final b = await readJson(req);
      final nextName = b.containsKey('role_name')
          ? '${b['role_name'] ?? ''}'.trim().toUpperCase()
          : currentName;
      if (systemRoles.contains(currentName) && nextName != currentName) {
        return js(400, <String, String>{
          'error': 'Không được phép đổi mã vai trò mặc định của hệ thống',
        });
      }
      if (nextName.isEmpty ||
          !RegExp(r'^[A-Z0-9_]{2,50}$').hasMatch(nextName)) {
        return js(400, <String, String>{'error': 'Mã vai trò không hợp lệ'});
      }
      await db.exec(
        'UPDATE roles SET role_name = ?, description = ? WHERE role_id = ?',
        <Object?>[nextName, b['description']?.toString().trim(), rid],
      );
      return js(200, <String, Object?>{'ok': true});
    } on FormatException {
      return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
    } catch (e) {
      return js(400, <String, String>{'error': 'Không cập nhật được vai trò: $e'});
    }
  });
  router.delete('/roles/<id>', (Request req, String id) async {
    final callerRole =
        '${(req.context['user'] as Map?)?['role'] ?? ''}'.toUpperCase();
    if (callerRole != 'ADMIN') {
      return js(403, <String, String>{
        'error': 'Chỉ ADMIN được xóa vai trò',
      });
    }
    final rid = int.tryParse(id);
    if (rid == null) {
      return js(400, <String, String>{'error': 'ID vai trò không hợp lệ'});
    }
    final existing = await db.q(
      'SELECT role_name FROM roles WHERE role_id = ? LIMIT 1',
      <Object?>[rid],
    );
    if (existing.isEmpty) {
      return js(404, <String, String>{'error': 'Không tìm thấy vai trò'});
    }
    final currentName = '${existing.first['role_name']}'.toUpperCase();
    if (systemRoles.contains(currentName)) {
      return js(400, <String, String>{
        'error': 'Không thể xóa vai trò mặc định của hệ thống ($currentName)',
      });
    }
    final assigned = await db.q(
      'SELECT 1 FROM user_roles WHERE role_id = ? LIMIT 1',
      <Object?>[rid],
    );
    if (assigned.isNotEmpty) {
      return js(409, <String, String>{
        'error': 'Vai trò đang được gắn cho nhân viên, không thể xóa',
      });
    }
    await db.exec('DELETE FROM role_permissions WHERE role_id = ?', <Object?>[rid]);
    await db.exec('DELETE FROM roles WHERE role_id = ?', <Object?>[rid]);
    return js(200, <String, Object?>{'ok': true});
  });

  // ---------- QUẢN LÝ NHÂN VIÊN ----------
  bool isAdmin(Request r) =>
      (r.context['user'] as Map?)?['role']?.toString().toUpperCase() == 'ADMIN';

  router.get('/employees', (Request r) async {
    if (!isAdmin(r)) {
      return js(403, <String, String>{
        'error': 'Chỉ ADMIN được quản lý nhân viên',
      });
    }
    final rows = await db.q('''
      SELECT u.user_id AS id, u.full_name, u.email, u.phone, u.is_active,
        COALESCE((SELECT ro.role_name FROM user_roles ur
          JOIN roles ro ON ro.role_id = ur.role_id
          WHERE ur.user_id = u.user_id LIMIT 1), 'CASHIER') AS role
      FROM users u
      ORDER BY u.user_id DESC''');
    return js(200, rows.map(toJson).toList());
  });

  router.post('/employees', (Request r) async {
    if (!isAdmin(r)) {
      return js(403, <String, String>{
        'error': 'Chỉ ADMIN được thêm nhân viên',
      });
    }
    try {
      final b = await readJson(r);
      final name = (b['full_name'] ?? '').toString().trim();
      final email = (b['email'] ?? '').toString().trim().toLowerCase();
      final password = (b['password'] ?? '').toString();
      final role = (b['role'] ?? 'CASHIER').toString().toUpperCase();
      final phone = (b['phone'] ?? '').toString().trim();
      if (name.length < 2 || name.length > 150) {
        return js(400, <String, String>{
          'error': 'Họ tên cần từ 2 đến 150 ký tự',
        });
      }
      if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ||
          email.length > 150) {
        return js(400, <String, String>{'error': 'Email chưa đúng định dạng'});
      }
      if (password.length < 8) {
        return js(400, <String, String>{
          'error': 'Mật khẩu cần tối thiểu 8 ký tự',
        });
      }
      if (!<String>['ADMIN', 'MANAGER', 'CASHIER'].contains(role)) {
        return js(400, <String, String>{
          'error': 'Chọn vai trò ADMIN, MANAGER hoặc CASHIER',
        });
      }
      if (phone.isNotEmpty &&
          !RegExp(r'^\+?[0-9() .-]{8,20}$').hasMatch(phone)) {
        return js(400, <String, String>{
          'error': 'Số điện thoại chưa đúng định dạng',
        });
      }
      final uid = await db.exec(
        'INSERT INTO users(full_name,email,password_hash,phone) VALUES(?,?,?,?)',
        <Object?>[
          name,
          email,
          BCrypt.hashpw(password, BCrypt.gensalt()),
          phone.isEmpty ? null : phone,
        ],
      );
      await db.exec(
        'INSERT INTO user_roles(user_id,role_id) SELECT ?,role_id FROM roles WHERE role_name=?',
        <Object?>[uid, role],
      );
      return js(201, <String, Object?>{
        'id': uid,
        'message': 'Đã tạo tài khoản nhân viên',
      });
    } on FormatException {
      return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
    } catch (e) {
      final message = e.toString().contains('Duplicate')
          ? 'Email này đã được sử dụng'
          : 'Không tạo được nhân viên';
      return js(409, <String, String>{'error': message});
    }
  });

  // Cập nhật thông tin, vai trò, mật khẩu và Khóa / Mở khóa tài khoản nhân viên (BUG-10)
  router.put('/employees/<id>', (Request r, String id) async {
    if (!isAdmin(r)) {
      return js(403, <String, String>{
        'error': 'Chỉ ADMIN được cập nhật tài khoản nhân viên',
      });
    }
    final targetId = int.tryParse(id);
    if (targetId == null || targetId <= 0) {
      return js(400, <String, String>{'error': 'ID nhân viên không hợp lệ'});
    }
    final callerId =
        int.tryParse('${(r.context['user'] as Map?)?['id'] ?? ''}') ?? 0;

    try {
      final existing = await db.q(
        'SELECT user_id, full_name, phone, is_active FROM users WHERE user_id = ? LIMIT 1',
        <Object?>[targetId],
      );
      if (existing.isEmpty) {
        return js(404, <String, String>{
          'error': 'Không tìm thấy tài khoản nhân viên',
        });
      }

      final b = await readJson(r);
      final updates = <String>[];
      final args = <Object?>[];

      if (b.containsKey('full_name')) {
        final name = '${b['full_name'] ?? ''}'.trim();
        if (name.length < 2 || name.length > 150) {
          return js(400, <String, String>{
            'error': 'Họ tên cần từ 2 đến 150 ký tự',
          });
        }
        updates.add('full_name = ?');
        args.add(name);
      }

      if (b.containsKey('phone')) {
        final phone = '${b['phone'] ?? ''}'.trim();
        if (phone.isNotEmpty &&
            !RegExp(r'^\+?[0-9() .-]{8,20}$').hasMatch(phone)) {
          return js(400, <String, String>{
            'error': 'Số điện thoại chưa đúng định dạng',
          });
        }
        updates.add('phone = ?');
        args.add(phone.isEmpty ? null : phone);
      }

      if (b.containsKey('is_active')) {
        final nextActive = _isDbTrue(b['is_active']);
        if (!nextActive && callerId == targetId) {
          return js(400, <String, String>{
            'error': 'Bạn không thể tự khóa tài khoản quản trị đang đăng nhập',
          });
        }
        updates.add('is_active = ?');
        args.add(nextActive ? 1 : 0);
      }

      if (b.containsKey('password') &&
          '${b['password'] ?? ''}'.isNotEmpty) {
        final pw = '${b['password']}';
        if (pw.length < 8) {
          return js(400, <String, String>{
            'error': 'Mật khẩu mới cần tối thiểu 8 ký tự',
          });
        }
        updates.add('password_hash = ?');
        args.add(BCrypt.hashpw(pw, BCrypt.gensalt()));
      }

      String? nextRole;
      if (b.containsKey('role')) {
        nextRole = '${b['role'] ?? ''}'.trim().toUpperCase();
        if (!<String>['ADMIN', 'MANAGER', 'CASHIER'].contains(nextRole)) {
          return js(400, <String, String>{
            'error': 'Chọn vai trò ADMIN, MANAGER hoặc CASHIER',
          });
        }
        if (callerId == targetId && nextRole != 'ADMIN') {
          return js(400, <String, String>{
            'error': 'Không thể tự hạ quyền tài khoản ADMIN đang đăng nhập',
          });
        }
      }

      if (updates.isEmpty && nextRole == null) {
        return js(400, <String, String>{
          'error': 'Không có thông tin nào cần cập nhật',
        });
      }

      await db.transaction((DbTx tx) async {
        if (updates.isNotEmpty) {
          await tx.exec(
            'UPDATE users SET ${updates.join(', ')} WHERE user_id = ?',
            <Object?>[...args, targetId],
          );
        }
        if (nextRole != null) {
          await tx.exec(
            'DELETE FROM user_roles WHERE user_id = ?',
            <Object?>[targetId],
          );
          await tx.exec(
            'INSERT INTO user_roles(user_id, role_id) SELECT ?, role_id FROM roles WHERE role_name = ?',
            <Object?>[targetId, nextRole],
          );
        }
      });

      return js(200, <String, Object?>{
        'id': targetId,
        'message': 'Đã cập nhật thông tin nhân viên',
      });
    } on FormatException {
      return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
    } catch (e) {
      return js(400, <String, String>{
        'error': 'Không cập nhật được nhân viên: $e',
      });
    }
  });

  // ---------- CẤU HÌNH CỬA HÀNG ----------
  router.get('/settings', (Request r) async {
    if (!await canRead(r, db, 'settings')) {
      return js(403, <String, String>{'error': 'Không đủ quyền xem cấu hình'});
    }
    final rows =
        await db.q('SELECT setting_key, setting_value FROM store_settings');
    final map = <String, String>{
      for (final row in rows)
        if (!'${row['setting_key'] ?? ''}'.startsWith('_'))
          '${row['setting_key']}': '${_j(row['setting_value']) ?? ''}',
    };
    if ((map['currency'] ?? '').trim().isEmpty) {
      map['currency'] = 'EUR';
    }
    final isOpenRaw = (map['is_open'] ?? '1').trim().toLowerCase();
    map['is_open'] =
        (isOpenRaw != '0' && isOpenRaw != 'false' && isOpenRaw != 'closed')
            ? '1'
            : '0';
    return js(200, map);
  });

  router.put('/settings', (Request r) async {
    if (!await canWrite(r, db, 'settings')) {
      return js(403, <String, String>{'error': 'Không đủ quyền'});
    }
    try {
      final body = await readJson(r);
      if (body.containsKey('store_name')) {
        final rawSn = '${body['store_name'] ?? ''}';
        final sn = rawSn.trim();
        if (sn.length > 150 || (rawSn.isNotEmpty && sn.isEmpty)) {
          return js(400, <String, String>{
            'error': 'Tên cửa hàng không hợp lệ (tối đa 150 ký tự)',
          });
        }
        body['store_name'] = sn;
      }
      if (body.containsKey('email') &&
          '${body['email'] ?? ''}'.trim().isNotEmpty) {
        final em = '${body['email']}'.trim();
        if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(em) ||
            em.length > 150) {
          return js(400, <String, String>{
            'error': 'Email cửa hàng không đúng định dạng',
          });
        }
        body['email'] = em;
      }
      if (body.containsKey('phone') &&
          '${body['phone'] ?? ''}'.trim().isNotEmpty) {
        final ph = '${body['phone']}'.trim();
        if (!RegExp(r'^\+?[0-9() .-]{8,20}$').hasMatch(ph)) {
          return js(400, <String, String>{
            'error': 'Số điện thoại cửa hàng không đúng định dạng',
          });
        }
        body['phone'] = ph;
      }
      if (body.containsKey('currency') &&
          '${body['currency'] ?? ''}'.trim().isNotEmpty) {
        final cur = '${body['currency']}'.trim().toUpperCase();
        if (!RegExp(r'^[A-Z]{3}$').hasMatch(cur)) {
          return js(400, <String, String>{
            'error': 'Mã tiền tệ phải gồm 3 chữ cái chuẩn ISO (ví dụ: EUR, USD, VND)',
          });
        }
        body['currency'] = cur;
      }
      if (body.containsKey('is_open')) {
        final rawOpen = body['is_open'];
        final isOpen = rawOpen == true ||
            rawOpen == 1 ||
            '${rawOpen ?? ''}'.trim().toLowerCase() == 'true' ||
            '${rawOpen ?? ''}'.trim() == '1';
        body['is_open'] = isOpen ? '1' : '0';
      }

      const allowed = <String>[
        'store_name',
        'tagline',
        'address',
        'phone',
        'email',
        'opening_hours',
        'tax_code',
        'currency',
        'receipt_footer',
        'is_open',
      ];
      for (final key in allowed) {
        if (body.containsKey(key)) {
          await db.exec(
            '''INSERT INTO store_settings(setting_key,setting_value) VALUES(?,?)
               ON DUPLICATE KEY UPDATE setting_value=VALUES(setting_value)''',
            <Object?>[key, body[key]?.toString() ?? ''],
          );
        }
      }
      notifyPos('STORE_UPDATED');
      return js(200, <String, String>{'message': 'Đã lưu cấu hình'});
    } on FormatException {
      return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
    } catch (e) {
      return js(400, <String, String>{'error': 'Không lưu được cấu hình: $e'});
    }
  });

  // ---------- MA TRẬN PHÂN QUYỀN (GOM QUERY CHỐNG N+1 - BUG-28) ----------
  router.get('/permissions', (Request r) async {
    if (!isAdmin(r)) {
      return js(403, <String, String>{
        'error': 'Chỉ ADMIN được quản lý phân quyền',
      });
    }
    final roles =
        await db.q('SELECT role_id, role_name FROM roles ORDER BY role_id');
    final permissions = await db.q(
      'SELECT permission_id, permission_code, permission_name FROM permissions ORDER BY permission_code',
    );
    final rolePermRows = await db.q(
      'SELECT permission_id, role_id FROM role_permissions',
    );
    final rolesByPermId = <int, List<Object?>>{};
    for (final rp in rolePermRows) {
      final pid = int.tryParse('${rp['permission_id']}');
      if (pid != null) {
        (rolesByPermId[pid] ??= <Object?>[]).add(rp['role_id']);
      }
    }
    final normalized = <Map<String, dynamic>>[
      for (final p in permissions)
        <String, dynamic>{
          ...p,
          'roles':
              rolesByPermId[int.tryParse('${p['permission_id']}') ?? 0] ??
                  const <Object?>[],
        },
    ];
    return js(200, <String, Object>{
      'roles': roles.map(toJson).toList(),
      'permissions': normalized.map(toJson).toList(),
    });
  });

  router.put(
    '/permissions/<role>/<permission>',
    (Request r, String role, String permission) async {
      if (!isAdmin(r)) {
        return js(403, <String, String>{'error': 'Chỉ ADMIN được phân quyền'});
      }
      try {
        final body = await readJson(r);
        final rid = int.tryParse(role);
        final pid = int.tryParse(permission);
        if (rid == null || pid == null) {
          return js(400, <String, String>{'error': 'ID không hợp lệ'});
        }
        if (body['enabled'] == true) {
          await db.exec(
            'INSERT IGNORE INTO role_permissions(role_id,permission_id) VALUES(?,?)',
            <Object?>[rid, pid],
          );
        } else {
          await db.exec(
            'DELETE FROM role_permissions WHERE role_id=? AND permission_id=?',
            <Object?>[rid, pid],
          );
        }
        return js(200, <String, String>{'message': 'Đã cập nhật quyền'});
      } on FormatException {
        return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
      }
    },
  );

  // ---------- SAO LƯU / KHÔI PHỤC ----------
  Map<String, String> mysqlEnv() => <String, String>{
        ...env,
        'MYSQL_PWD': env['DB_PASS'] ?? '',
      };
  List<String> mysqlArgs() => <String>[
        '-h',
        env['DB_HOST'] ?? 'db',
        '-P',
        env['DB_PORT'] ?? '3306',
        '-u',
        env['DB_USER'] ?? 'root',
        dbName,
      ];

  router.get('/backups', (Request r) async {
    if (!isAdmin(r)) {
      return js(403, <String, String>{
        'error': 'Chỉ ADMIN được truy cập sao lưu',
      });
    }
    final dir = Directory('/backups');
    if (!await dir.exists()) await dir.create(recursive: true);
    final items = <Map<String, dynamic>>[];
    await for (final f in dir.list()) {
      if (f is File && f.path.toLowerCase().endsWith('.sql')) {
        final stat = await f.stat();
        items.add(<String, dynamic>{
          'file': f.uri.pathSegments.last,
          'size': '${(stat.size / 1024).toStringAsFixed(1)} KB',
          'created_at': stat.modified.toIso8601String(),
        });
      }
    }
    items.sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
    return js(200, items);
  });

  router.post('/backups', (Request r) async {
    if (!isAdmin(r)) {
      return js(403, <String, String>{'error': 'Chỉ ADMIN được sao lưu'});
    }
    try {
      final dir = Directory('/backups');
      await dir.create(recursive: true);
      final name =
          'restaurant_${DateTime.now().toUtc().toIso8601String().replaceAll(':', '-').replaceAll('.', '-')}.sql';
      final outFile = File('${dir.path}/$name');
      // Stream trực tiếp stdout của mysqldump ra đĩa thay vì nạp toàn bộ vào RAM (BUG-28)
      final process = await Process.start(
        'mysqldump',
        mysqlArgs(),
        environment: mysqlEnv(),
      );
      final sink = outFile.openWrite();
      final stderrFuture = utf8.decoder.bind(process.stderr).join();
      await sink.addStream(process.stdout);
      await sink.flush();
      await sink.close();
      final exitCode = await process.exitCode;
      final stderr = await stderrFuture;
      if (exitCode != 0) {
        if (await outFile.exists()) {
          await outFile.delete();
        }
        return js(500, <String, String>{
          'error': 'mysqldump thất bại: $stderr',
        });
      }
      final uid = int.tryParse('${(r.context['user'] as Map?)?['id'] ?? ''}');
      try {
        await db.exec(
          "INSERT INTO backup_logs(action, path, status, created_by) VALUES('EXPORT', ?, 'SUCCESS', ?)",
          <Object?>['/backups/$name', uid],
        );
      } catch (_) {}
      return js(201, <String, String>{'file': name});
    } catch (e) {
      return js(500, <String, String>{'error': 'Không tạo được sao lưu: $e'});
    }
  });

  router.post('/backups/restore', (Request r) async {
    if (!isAdmin(r)) {
      return js(403, <String, String>{'error': 'Chỉ ADMIN được khôi phục'});
    }
    try {
      final name = (await readJson(r))['file']?.toString() ?? '';
      if (!RegExp(r'^restaurant_[A-Za-z0-9T_-]+\.sql$').hasMatch(name)) {
        return js(400, <String, String>{'error': 'Tên tệp không hợp lệ'});
      }
      final file = File('/backups/$name');
      if (!await file.exists()) {
        return js(404, <String, String>{'error': 'Không tìm thấy bản sao lưu'});
      }
      final process = await Process.start(
        'mysql',
        mysqlArgs(),
        environment: mysqlEnv(),
      );
      final stdoutFuture = utf8.decoder.bind(process.stdout).join();
      final stderrFuture = utf8.decoder.bind(process.stderr).join();
      await process.stdin.addStream(file.openRead());
      await process.stdin.close();
      final exitCode = await process.exitCode;
      final stderr = await stderrFuture;
      await stdoutFuture;
      if (exitCode != 0) {
        return js(500, <String, String>{'error': 'Khôi phục thất bại: $stderr'});
      }
      // Bắt buộc đồng bộ lại các cột xóa mềm & bảng hệ thống đối với các bản sao lưu cũ (BUG-01)
      await initDatabase(db);
      await seed(db);
      await initLuxuryDatabase(db);
      await seedLuxuryGastronomy(db);
      final uid = int.tryParse('${(r.context['user'] as Map?)?['id'] ?? ''}');
      try {
        await db.exec(
          "INSERT INTO backup_logs(action, path, status, created_by) VALUES('IMPORT', ?, 'SUCCESS', ?)",
          <Object?>['/backups/$name', uid],
        );
      } catch (_) {}
      notifyPos('REFRESH');
      return js(200, <String, String>{'message': 'Đã khôi phục dữ liệu'});
    } on FormatException {
      return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
    } catch (e) {
      return js(500, <String, String>{'error': 'Không khôi phục được: $e'});
    }
  });

  // ---------- DASHBOARD & THỐNG KÊ BÁO CÁO (DÙNG RANGE BOUNDS TẬN DỤNG INDEX created_at - BUG-28) ----------
  String _safeDateParam(String? raw, String fallback) {
    final s = (raw ?? '').trim();
    return RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) ? s : fallback;
  }

  router.get('/dashboard/summary', (Request r) async {
    if (!await canRead(r, db, 'dashboard')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền xem tổng quan',
      });
    }
    final params = r.url.queryParameters;
    final todayIso = DateTime.now().toIso8601String().substring(0, 10);
    final from = _safeDateParam(params['from'], todayIso);
    final to = _safeDateParam(params['to'], from);
    final fromStart = '$from 00:00:00';
    final summary = await db.q(
      '''SELECT COALESCE(SUM(total_amount),0) revenue,
                COUNT(*) orders,
                COALESCE(AVG(total_amount),0) average_order
         FROM orders
         WHERE status='COMPLETED'
           AND created_at >= ?
           AND created_at < DATE_ADD(?, INTERVAL 1 DAY)''',
      <Object?>[fromStart, to],
    );
    final cust = await db.q(
      'SELECT COUNT(*) c FROM customers WHERE deleted_at IS NULL',
    );
    final daily = await db.q(
      '''SELECT DATE(created_at) day, SUM(total_amount) revenue
         FROM orders
         WHERE status='COMPLETED'
           AND created_at >= ?
           AND created_at < DATE_ADD(?, INTERVAL 1 DAY)
         GROUP BY DATE(created_at) ORDER BY day''',
      <Object?>[fromStart, to],
    );
    final top = await db.q(
      '''SELECT oi.product_name name, SUM(oi.quantity) qty
         FROM order_items oi JOIN orders o ON o.order_id = oi.order_id
         WHERE o.status='COMPLETED'
           AND o.created_at >= ?
           AND o.created_at < DATE_ADD(?, INTERVAL 1 DAY)
         GROUP BY oi.product_id, oi.product_name ORDER BY qty DESC LIMIT 5''',
      <Object?>[fromStart, to],
    );
    final resCounts = await db.q('''
      SELECT
        COALESCE(SUM(CASE WHEN status = 'PENDING' THEN 1 ELSE 0 END), 0) AS pending_res,
        COALESCE(SUM(CASE WHEN reservation_date = CURDATE() AND status NOT IN ('CANCELLED','NO_SHOW') THEN 1 ELSE 0 END), 0) AS today_res
      FROM reservations''');
    return js(200, <String, Object?>{
      'revenue': summary.first['revenue'].toString(),
      'orders': summary.first['orders'],
      'average_order': summary.first['average_order'].toString(),
      'customers': cust.first['c'],
      'pending_reservations': resCounts.first['pending_res'],
      'today_reservations': resCounts.first['today_res'],
      'daily': daily.map(toJson).toList(),
      'top': top.map(toJson).toList(),
    });
  });

  router.get('/reports/orders', (Request r) async {
    if (!await canRead(r, db, 'orders')) {
      return js(403, <String, String>{'error': 'Không đủ quyền xem đơn bán'});
    }
    final p = r.url.queryParameters;
    final from = _safeDateParam(p['from'], '2000-01-01');
    final to = _safeDateParam(p['to'], '2999-12-30');
    final statusFilter = (p['status'] ?? '').trim().toUpperCase();
    final whereParts = <String>[
      'created_at >= ?',
      'created_at < DATE_ADD(?, INTERVAL 1 DAY)',
      if (statusFilter.isNotEmpty && statusFilter != 'ALL') 'status = ?',
    ];
    final args = <Object?>[
      '$from 00:00:00',
      to,
      if (statusFilter.isNotEmpty && statusFilter != 'ALL') statusFilter,
    ];
    final rows = await db.q(
      '''SELECT order_id AS id, order_code, table_id, cashier_id,
                total_amount AS total, status, note, created_at
         FROM orders
         WHERE ${whereParts.join(' AND ')}
         ORDER BY created_at DESC LIMIT 500''',
      args,
    );
    return js(200, rows.map(toJson).toList());
  });

  router.get('/reports/range', (Request r) async {
    if (!await canRead(r, db, 'range')) {
      return js(403, <String, String>{'error': 'Không đủ quyền xem báo cáo'});
    }
    final p = r.url.queryParameters;
    final from = _safeDateParam(p['from'], '2000-01-01');
    final to = _safeDateParam(p['to'], '2999-12-30');
    final rows = await db.q(
      '''SELECT DATE(created_at) day, COUNT(*) orders, SUM(total_amount) revenue
         FROM orders
         WHERE status='COMPLETED'
           AND created_at >= ?
           AND created_at < DATE_ADD(?, INTERVAL 1 DAY)
         GROUP BY DATE(created_at) ORDER BY day''',
      <Object?>['$from 00:00:00', to],
    );
    return js(200, rows.map(toJson).toList());
  });

  router.get('/reports/monthly', (Request r) async {
    if (!await canRead(r, db, 'monthly')) {
      return js(403, <String, String>{'error': 'Không đủ quyền xem báo cáo'});
    }
    final y = (int.tryParse(r.url.queryParameters['year'] ?? '') ??
            DateTime.now().year)
        .clamp(1970, 9998);
    final rows = await db.q(
      '''SELECT MONTH(created_at) month, COUNT(*) orders, SUM(total_amount) revenue
         FROM orders
         WHERE status='COMPLETED'
           AND created_at >= ?
           AND created_at < ?
         GROUP BY MONTH(created_at) ORDER BY month''',
      <Object?>['$y-01-01 00:00:00', '${y + 1}-01-01 00:00:00'],
    );
    return js(200, rows.map(toJson).toList());
  });

  router.get('/reports/payments', (Request r) async {
    if (!await canRead(r, db, 'payments')) {
      return js(403, <String, String>{'error': 'Không đủ quyền xem thanh toán'});
    }
    final p = r.url.queryParameters;
    final hasRange = (p['from'] ?? '').trim().isNotEmpty ||
        (p['to'] ?? '').trim().isNotEmpty;
    if (hasRange) {
      final from = _safeDateParam(p['from'], '2000-01-01');
      final to = _safeDateParam(p['to'], '2999-12-30');
      final rows = await db.q(
        '''SELECT p.payment_id AS id, p.order_id,
                  COALESCE(m.method_name, 'Đã xóa') AS method,
                  p.amount, p.status, p.paid_at
           FROM payments p
           LEFT JOIN payment_methods m ON m.method_id = p.method_id
           WHERE p.paid_at >= ? AND p.paid_at < DATE_ADD(?, INTERVAL 1 DAY)
           ORDER BY p.created_at DESC LIMIT 500''',
        <Object?>['$from 00:00:00', to],
      );
      return js(200, rows.map(toJson).toList());
    }
    final rows = await db.q('''
      SELECT p.payment_id AS id, p.order_id,
             COALESCE(m.method_name, 'Đã xóa') AS method,
             p.amount, p.status, p.paid_at
      FROM payments p
      LEFT JOIN payment_methods m ON m.method_id = p.method_id
      ORDER BY p.created_at DESC LIMIT 500''');
    return js(200, rows.map(toJson).toList());
  });

  // ======================= PUBLIC / KHÁCH HÀNG ENDPOINTS =======================

  // 1. GET /public/store
  router.get('/public/store', (Request r) async {
    try {
      const publicKeys = <String>[
        'store_name',
        'tagline',
        'address',
        'phone',
        'email',
        'opening_hours',
        'tax_code',
        'currency',
        'receipt_footer',
        'is_open',
      ];
      final rows =
          await db.q('SELECT setting_key, setting_value FROM store_settings');
      final raw = <String, String>{};
      for (final row in rows) {
        final key = row['setting_key']?.toString() ?? '';
        if (publicKeys.contains(key)) {
          raw[key] = row['setting_value']?.toString() ?? '';
        }
      }
      final storeName = (raw['store_name'] ?? '').trim().isEmpty
          ? 'Restaurant POS'
          : raw['store_name']!.trim();
      final phone = (raw['phone'] ?? '').trim();
      final currency = (raw['currency'] ?? '').trim().isEmpty
          ? 'EUR'
          : raw['currency']!.trim().toUpperCase();
      final isOpenRaw = (raw['is_open'] ?? '1').trim().toLowerCase();
      final isOpen =
          isOpenRaw != '0' && isOpenRaw != 'false' && isOpenRaw != 'closed';

      return js(200, <String, Object>{
        'store_name': storeName,
        'tagline': raw['tagline'] ?? '',
        'address': raw['address'] ?? '',
        'phone': phone,
        'hotline': phone,
        'email': raw['email'] ?? '',
        'opening_hours': raw['opening_hours'] ?? '',
        'tax_code': raw['tax_code'] ?? '',
        'currency': currency,
        'receipt_footer': raw['receipt_footer'] ?? '',
        'is_open': isOpen,
        'display_config': <String, Object>{
          'currency': currency,
          'receipt_footer': raw['receipt_footer'] ?? '',
          'show_prices': true,
          'is_open': isOpen,
        },
      });
    } catch (e) {
      print('Public store error: $e');
      return js(500, <String, String>{
        'error': 'Không tải được thông tin cửa hàng',
      });
    }
  });

  // 2. GET /public/menu
  router.get('/public/menu', (Request r) async {
    try {
      final params = r.url.queryParameters;
      final categoryId = int.tryParse(params['category_id'] ?? '');
      final q = (params['q'] ?? '').trim();
      final minPrice = double.tryParse(params['min_price'] ?? '');
      final maxPrice = double.tryParse(params['max_price'] ?? '');
      final onlyFeatured = params['featured'] == '1' || params['featured'] == 'true';

      final categories = await db.q('''
        SELECT category_id AS id, category_id, category_name, parent_id,
               food_type, tax_rate_id, description
        FROM categories
        WHERE deleted_at IS NULL AND COALESCE(is_active, TRUE) = TRUE
        ORDER BY (description IS NOT NULL AND description <> '') DESC, category_id ASC''');

      final where = <String>[
        'p.deleted_at IS NULL',
        'COALESCE(p.is_available, TRUE) = TRUE',
        '(p.category_id IS NULL OR (c.deleted_at IS NULL AND COALESCE(c.is_active, TRUE) = TRUE))',
        '(pc.category_id IS NULL OR (pc.deleted_at IS NULL AND COALESCE(pc.is_active, TRUE) = TRUE))',
      ];
      final args = <Object?>[];
      if (categoryId != null && categoryId > 0) {
        where.add('(p.category_id = ? OR c.parent_id = ?)');
        args.add(categoryId);
        args.add(categoryId);
      }
      if (q.isNotEmpty) {
        where.add(
          '(p.product_name LIKE ? OR COALESCE(p.description, \'\') LIKE ? OR COALESCE(p.dietary_tags, \'\') LIKE ?)',
        );
        args.add('%$q%');
        args.add('%$q%');
        args.add('%$q%');
      }
      if (minPrice != null && minPrice >= 0) {
        where.add('p.price >= ?');
        args.add(minPrice);
      }
      if (maxPrice != null && maxPrice >= 0) {
        where.add('p.price <= ?');
        args.add(maxPrice);
      }
      if (onlyFeatured) {
        where.add('COALESCE(p.is_featured, FALSE) = TRUE');
      }

      final products = await db.q(
        '''SELECT p.product_id AS id, p.product_id, p.category_id,
                  c.parent_id AS parent_category_id,
                  CASE
                    WHEN c.category_id IS NULL THEN 'Chưa phân nhóm'
                    WHEN pc.category_name IS NOT NULL THEN CONCAT(pc.category_name, ' › ', c.category_name)
                    ELSE c.category_name
                  END AS category_name,
                  COALESCE(c.food_type, 'FOOD') AS food_type,
                  p.product_name, p.product_code,
                  COALESCE(p.description, '') AS description, p.price,
                  GREATEST(0, p.stock_quantity - COALESCE((SELECT SUM(oi.quantity) FROM order_items oi JOIN orders o ON o.order_id = oi.order_id WHERE oi.product_id = p.product_id AND o.status NOT IN ('COMPLETED', 'CANCELLED') AND oi.status <> 'CANCELLED'), 0)) AS stock_quantity,
                  p.stock_quantity AS physical_stock_quantity,
                  p.image_url, p.is_available,
                  p.is_featured, p.chef_recommended, p.dietary_tags,
                  COALESCE(p.prep_time_minutes, 15) AS prep_time_minutes,
                  COALESCE(t.tax_percent, pt.tax_percent, 0) AS tax_percent
           FROM products p
           LEFT JOIN categories c ON c.category_id = p.category_id
           LEFT JOIN categories pc ON pc.category_id = c.parent_id
           LEFT JOIN tax_rates t ON t.tax_rate_id = c.tax_rate_id AND t.deleted_at IS NULL
           LEFT JOIN tax_rates pt ON pt.tax_rate_id = pc.tax_rate_id AND pt.deleted_at IS NULL
           WHERE ${where.join(' AND ')}
           ORDER BY (c.description IS NOT NULL AND c.description <> '') DESC,
                    COALESCE(p.is_featured, FALSE) DESC,
                    COALESCE(c.parent_id, c.category_id, 999999) ASC,
                    p.product_id ASC''',
        args,
      );

      final spices = await db.q('''
        SELECT spice_id AS id, spice_id, spice_name, extra_price
        FROM spices
        WHERE deleted_at IS NULL AND COALESCE(is_active, TRUE) = TRUE
        ORDER BY spice_id ASC''');

      final itemNotes = await db.q('''
        SELECT note_id AS id, note_id, content,
               COALESCE(apply_to, 'ALL') AS apply_to,
               category_id
        FROM item_notes
        WHERE deleted_at IS NULL AND COALESCE(is_active, TRUE) = TRUE
        ORDER BY note_id ASC''');

      final activeCoupons = await db.q('''
        SELECT coupon_id AS id, coupon_id, code, discount_type, discount_value,
               COALESCE(min_order, 0) AS min_order, start_date, end_date,
               COALESCE(max_uses, 0) AS max_uses, COALESCE(used_count, 0) AS used_count
        FROM coupons
        WHERE deleted_at IS NULL
          AND COALESCE(is_active, TRUE) = TRUE
          AND (start_date IS NULL OR start_date <= CURDATE())
          AND (end_date IS NULL OR end_date >= CURDATE())
          AND (COALESCE(max_uses, 0) <= 0 OR COALESCE(used_count, 0) < max_uses)
        ORDER BY coupon_id DESC''');

      final hhState = await _evaluateHappyHours(db);
      final activeHh = hhState['active'] as Map<String, dynamic>?;
      final hhPct = activeHh == null
          ? 0.0
          : (double.tryParse('${activeHh['discount_percent'] ?? 0}') ?? 0.0);

      final mappedProducts = products.map((row) {
        final item = toJson(row);
        final pid = int.tryParse('${item['product_id'] ?? item['id'] ?? 0}') ?? 0;
        final basePrice = double.tryParse('${item['price'] ?? 0}') ?? 0.0;
        item['original_price'] = basePrice;
        if (hhPct > 0 && _happyHourAppliesToProduct(activeHh, pid)) {
          item['price'] = _roundMoney(
            basePrice * (1.0 - hhPct.clamp(0.0, 100.0) / 100.0),
          );
          item['happy_hour_percent'] = hhPct;
          item['happy_hour_name'] = '${activeHh!['name']}';
        }
        return item;
      }).toList();

      return js(200, <String, Object?>{
        'categories': categories.map(toJson).toList(),
        'products': mappedProducts,
        'spices': spices.map(toJson).toList(),
        'item_notes': itemNotes.map(toJson).toList(),
        'coupons': activeCoupons.map(toJson).toList(),
        'active_happy_hour': activeHh,
        'today_happy_hours': hhState['today_list'],
      });
    } catch (e) {
      print('Public menu error: $e');
      return js(500, <String, String>{'error': 'Không tải được thực đơn'});
    }
  });

  // 3. GET /public/tables
  router.get('/public/tables', (Request r) async {
    try {
      final areas = await db.q('''
        SELECT area_id AS id, area_id, area_name, description
        FROM table_areas
        WHERE deleted_at IS NULL
        ORDER BY area_id ASC''');

      final tables = await db.q('''
        SELECT t.table_id AS id, t.table_id, t.area_id,
               COALESCE(a.area_name, '') AS area_name,
               t.table_name, t.capacity, t.status
        FROM dining_tables t
        LEFT JOIN table_areas a ON a.area_id = t.area_id AND a.deleted_at IS NULL
        WHERE t.deleted_at IS NULL AND t.status <> 'DISABLED'
        ORDER BY COALESCE(t.area_id, 999999) ASC, t.table_id ASC''');

      final mappedTables = tables.map((row) {
        final item = toJson(row);
        item['is_available'] = item['status'] == 'AVAILABLE';
        return item;
      }).toList();

      return js(200, <String, Object>{
        'areas': areas.map(toJson).toList(),
        'tables': mappedTables,
      });
    } catch (e) {
      print('Public tables error: $e');
      return js(500, <String, String>{'error': 'Không tải được danh sách bàn'});
    }
  });

  // 4. POST /public/orders
  router.post('/public/orders', (Request r) async {
    final clientIp = _clientIpOf(r);
    if (_isRateLimited(
      'public_orders:$clientIp',
      maxAttempts: 25,
      window: const Duration(seconds: 60),
    )) {
      return Response(
        429,
        body: jsonEncode(<String, String>{
          'error':
              'Bạn đang gửi yêu cầu quá nhanh. Vui lòng đợi ít giây rồi thử lại.',
        }),
        headers: const <String, String>{
          'content-type': 'application/json; charset=utf-8',
          'retry-after': '60',
        },
      );
    }

    if (!await _isStoreOpen(db)) {
      return js(403, <String, String>{
        'error':
            'Nhà hàng hiện đang tạm nghỉ nhận đơn trực tuyến. Vui lòng liên hệ nhân viên phục vụ.',
      });
    }

    Map<String, dynamic> body;
    try {
      body = await readJson(r);
    } on FormatException {
      return js(400, <String, String>{
        'error': 'Dữ liệu gửi lên không đúng định dạng JSON',
      });
    }

    try {
      final tableId = int.tryParse('${body['table_id'] ?? ''}');
      if (tableId == null || tableId <= 0) {
        return js(400, <String, String>{'error': 'Vui lòng chọn bàn hợp lệ'});
      }

      final orderType =
          (body['order_type'] ?? 'DINE_IN').toString().trim().toUpperCase();
      if (orderType != 'DINE_IN' && orderType != 'RESERVATION') {
        return js(400, <String, String>{
          'error':
              'Loại yêu cầu không hợp lệ (chỉ hỗ trợ DINE_IN hoặc RESERVATION)',
        });
      }

      final customerName = (body['customer_name'] ?? '').toString().trim();
      final customerPhone = (body['customer_phone'] ?? '').toString().trim();
      final note = (body['note'] ?? '').toString().trim();
      final couponCode = (body['coupon_code'] ?? '').toString().trim();
      final rawClientToken =
          (body['client_token'] ?? r.headers['x-client-token'] ?? '')
              .toString()
              .trim();
      final clientToken =
          RegExp(r'^[A-Za-z0-9_-]{8,100}$').hasMatch(rawClientToken)
              ? rawClientToken
              : 'ct_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(900000) + 100000}';

      if (customerName.length > 150) {
        return js(400, <String, String>{
          'error': 'Tên khách hàng tối đa 150 ký tự',
        });
      }
      if (customerPhone.isNotEmpty &&
          !RegExp(r'^\+?[0-9() .-]{8,20}$').hasMatch(customerPhone)) {
        return js(400, <String, String>{
          'error': 'Số điện thoại chưa đúng định dạng',
        });
      }
      if (note.length > 500) {
        return js(400, <String, String>{
          'error': 'Ghi chú đơn tối đa 500 ký tự',
        });
      }

      if (orderType == 'RESERVATION') {
        if (customerName.length < 2) {
          return js(400, <String, String>{
            'error': 'Đặt bàn cần nhập tên khách ít nhất 2 ký tự',
          });
        }
        if (customerPhone.isEmpty) {
          return js(400, <String, String>{
            'error': 'Đặt bàn cần nhập số điện thoại liên hệ',
          });
        }
      }

      final rawItems = body['items'];
      if (rawItems != null && rawItems is! List) {
        return js(400, <String, String>{
          'error': 'Danh sách món phải là một mảng hợp lệ',
        });
      }
      final itemsInput = (rawItems as List?) ?? const <dynamic>[];
      if (orderType == 'DINE_IN' && itemsInput.isEmpty) {
        return js(400, <String, String>{
          'error': 'Vui lòng chọn ít nhất 1 món ăn',
        });
      }
      if (itemsInput.length > 100) {
        return js(400, <String, String>{'error': 'Mỗi đơn tối đa 100 dòng món'});
      }

      final parsedItems = <Map<String, dynamic>>[];
      for (var i = 0; i < itemsInput.length; i++) {
        final raw = itemsInput[i];
        if (raw is! Map) {
          return js(400, <String, String>{
            'error': 'Món thứ ${i + 1} không đúng định dạng',
          });
        }
        final productId = int.tryParse('${raw['product_id'] ?? ''}');
        final quantity = num.tryParse('${raw['quantity'] ?? ''}');
        final itemNote = (raw['note'] ?? '').toString().trim();
        if (productId == null || productId <= 0) {
          return js(400, <String, String>{
            'error': 'Mã món thứ ${i + 1} không hợp lệ',
          });
        }
        if (quantity == null || quantity <= 0 || quantity > 999) {
          return js(400, <String, String>{
            'error': 'Số lượng món thứ ${i + 1} phải lớn hơn 0 và tối đa 999',
          });
        }
        if (itemNote.length > 200) {
          return js(400, <String, String>{
            'error': 'Ghi chú món thứ ${i + 1} tối đa 200 ký tự',
          });
        }
        parsedItems.add(<String, dynamic>{
          'product_id': productId,
          'quantity': _roundMoney(quantity),
          'note': itemNote,
        });
      }

      final cashierRows = await db.q('''
        SELECT u.user_id
        FROM users u
        LEFT JOIN user_roles ur ON ur.user_id = u.user_id
        LEFT JOIN roles ro ON ro.role_id = ur.role_id
        WHERE COALESCE(u.is_active, TRUE) = TRUE
        ORDER BY CASE
          WHEN ro.role_name = 'CASHIER' THEN 0
          WHEN ro.role_name = 'ADMIN' THEN 1
          ELSE 2
        END, u.user_id ASC
        LIMIT 1''');
      if (cashierRows.isEmpty) {
        return js(503, <String, String>{
          'error': 'Hệ thống chưa có tài khoản nhân viên để tiếp nhận đơn',
        });
      }
      final cashierId = int.parse('${cashierRows.first['user_id']}');

      final hhState = await _evaluateHappyHours(db);
      final activeHh = hhState['active'] as Map<String, dynamic>?;
      final hhPct = activeHh == null
          ? 0.0
          : (double.tryParse('${activeHh['discount_percent'] ?? 0}') ?? 0.0);
      double totalHhSavings = 0;

      final preparedItems = <Map<String, dynamic>>[];
      double subtotal = 0;
      double taxAmount = 0;

      if (parsedItems.isNotEmpty) {
        final uniqueIds =
            parsedItems.map((e) => e['product_id'] as int).toSet().toList();
        final placeholders = uniqueIds.map((_) => '?').join(',');
        final productRows = await db.q(
          '''SELECT p.product_id, p.product_name, p.price, p.stock_quantity, p.is_available,
                    (p.deleted_at IS NULL AND (p.category_id IS NULL OR (COALESCE(c.is_active, TRUE) AND c.deleted_at IS NULL)) AND (pc.category_id IS NULL OR (COALESCE(pc.is_active, TRUE) AND pc.deleted_at IS NULL))) AS category_active,
                    COALESCE(t.tax_percent, pt.tax_percent, 0) AS tax_percent
             FROM products p
             LEFT JOIN categories c ON c.category_id = p.category_id
             LEFT JOIN categories pc ON pc.category_id = c.parent_id
             LEFT JOIN tax_rates t ON t.tax_rate_id = c.tax_rate_id AND t.deleted_at IS NULL
             LEFT JOIN tax_rates pt ON pt.tax_rate_id = pc.tax_rate_id AND pt.deleted_at IS NULL
             WHERE p.product_id IN ($placeholders)''',
          uniqueIds,
        );

        final productMap = <int, Map<String, dynamic>>{
          for (final row in productRows)
            int.parse('${row['product_id']}'): row,
        };

        final requestedByProduct = <int, double>{};
        for (final item in parsedItems) {
          final pid = item['product_id'] as int;
          final q = item['quantity'] as double;
          requestedByProduct[pid] = (requestedByProduct[pid] ?? 0) + q;
        }

        for (final entry in requestedByProduct.entries) {
          final product = productMap[entry.key];
          if (product == null) continue;
          final stockQty =
              double.tryParse('${product['stock_quantity'] ?? 0}') ?? 0;
          if (stockQty <= 0) {
            return js(400, <String, String>{
              'error': 'Món "${product['product_name']}" hiện đã hết hàng',
            });
          }
          if (entry.value > stockQty) {
            final stockLabel = stockQty == stockQty.roundToDouble()
                ? stockQty.toInt().toString()
                : '$stockQty';
            return js(400, <String, String>{
              'error':
                  'Món "${product['product_name']}" chỉ còn $stockLabel phần trong kho',
            });
          }
        }

        for (final item in parsedItems) {
          final productId = item['product_id'] as int;
          final product = productMap[productId];
          if (product == null) {
            return js(404, <String, String>{
              'error': 'Không tìm thấy món ăn ID $productId',
            });
          }
          if (!_isDbTrue(product['is_available']) ||
              !_isDbTrue(product['category_active'])) {
            return js(400, <String, String>{
              'error': 'Món "${product['product_name']}" hiện đã tạm ngưng bán',
            });
          }
          final qty = item['quantity'] as double;
          final basePrice = double.tryParse('${product['price']}') ?? 0.0;
          final hhApplies =
              hhPct > 0 && _happyHourAppliesToProduct(activeHh, productId);
          final unitPrice = hhApplies
              ? _roundMoney(basePrice * (1.0 - hhPct.clamp(0.0, 100.0) / 100.0))
              : basePrice;
          final lineHhDiscount = hhApplies
              ? _roundMoney((basePrice - unitPrice) * qty)
              : 0.0;
          totalHhSavings = _roundMoney(totalHhSavings + lineHhDiscount);

          final taxPercent =
              double.tryParse('${product['tax_percent']}') ?? 0.0;
          final lineSubtotal = _roundMoney(unitPrice * qty);
          final lineTax = _roundMoney(lineSubtotal * taxPercent / 100);
          final lineTotal = _roundMoney(lineSubtotal + lineTax);

          subtotal = _roundMoney(subtotal + lineSubtotal);
          taxAmount = _roundMoney(taxAmount + lineTax);

          preparedItems.add(<String, dynamic>{
            'product_id': productId,
            'product_name': '${product['product_name']}',
            'quantity': qty,
            'unit_price': _roundMoney(unitPrice),
            'tax_percent': _roundMoney(taxPercent),
            'discount_amount': lineHhDiscount,
            'total_price': lineTotal,
            'note': item['note'],
          });
        }
      }

      final grossBeforeDiscount = _roundMoney(subtotal + taxAmount);
      double finalTotalAmount = grossBeforeDiscount;
      final prefix = orderType == 'RESERVATION' ? 'KH-DB' : 'KH';
      final orderCode = await generateShortOrderCode(prefix);

      final noteParts = <String>[
        orderType == 'RESERVATION' ? '[KHÁCH ĐẶT BÀN]' : '[KHÁCH TẠI BÀN]',
      ];
      if (customerName.isNotEmpty) noteParts.add('Khách: $customerName');
      if (customerPhone.isNotEmpty) noteParts.add('SĐT: $customerPhone');
      if (note.isNotEmpty) noteParts.add(note);
      final combinedNote = noteParts.join(' | ');

      final createdOrderId = await db.transaction((DbTx tx) async {
        final tableRows = await tx.q(
          'SELECT table_id, table_name, status FROM dining_tables WHERE table_id = ? AND deleted_at IS NULL FOR UPDATE',
          <Object?>[tableId],
        );
        if (tableRows.isEmpty) {
          throw 'TABLE_NOT_FOUND';
        }
        final tableStatus = '${tableRows.first['status'] ?? ''}'.toUpperCase();
        if (tableStatus == 'DISABLED') {
          throw 'TABLE_DISABLED';
        }
        if (orderType == 'RESERVATION' && tableStatus != 'AVAILABLE') {
          throw 'TABLE_NOT_AVAILABLE_FOR_RESERVATION';
        }
        if (orderType == 'DINE_IN' && tableStatus == 'OCCUPIED') {
          throw 'TABLE_OCCUPIED';
        }
        if (orderType == 'DINE_IN' && tableStatus == 'RESERVED') {
          throw 'TABLE_RESERVED';
        }

        // Khóa dòng mặt hàng & kiểm tra tồn kho khả dụng (trừ đi số lượng đang nằm trong các đơn mở khác - BUG-06)
        final reqStockMap = <int, double>{};
        for (final item in parsedItems) {
          final pid = item['product_id'] as int;
          final q = item['quantity'] as double;
          reqStockMap[pid] = (reqStockMap[pid] ?? 0) + q;
        }
        await _assertAndLockAvailableStockInTx(tx, reqStockMap);

        int? customerId;
        if (customerPhone.isNotEmpty) {
          final existingCustomer = await tx.q(
            'SELECT customer_id FROM customers WHERE phone = ? LIMIT 1',
            <Object?>[customerPhone],
          );
          if (existingCustomer.isNotEmpty) {
            customerId = int.parse('${existingCustomer.first['customer_id']}');
          } else {
            customerId = await tx.exec(
              'INSERT INTO customers(full_name, phone) VALUES(?, ?)',
              <Object?>[
                customerName.isEmpty ? 'Khách tại bàn' : customerName,
                customerPhone,
              ],
            );
          }
        }

        int? appliedCouponId;
        double discountAmount = 0;
        String storedNote = combinedNote;
        if (totalHhSavings > 0 && activeHh != null) {
          storedNote =
              '$storedNote | [Giờ vàng: ${activeHh['name']} (-${hhPct == hhPct.roundToDouble() ? hhPct.toInt() : hhPct}%)]';
        }
        if (couponCode.isNotEmpty) {
          final resolved = await _resolveCouponInTx(
            tx,
            rawCode: couponCode,
            grossTotal: grossBeforeDiscount,
          );
          appliedCouponId = resolved['coupon_id'] as int;
          discountAmount = resolved['discount_amount'] as double;
          storedNote =
              '$storedNote | [Mã ưu đãi: ${resolved['code']} (-${discountAmount.toInt()}đ)]';
        }
        finalTotalAmount = _roundMoney(
          max(0.0, grossBeforeDiscount - discountAmount),
        );

        final orderId = await tx.exec(
          '''INSERT INTO orders(
               order_code, table_id, customer_id, cashier_id,
               subtotal, tax_amount, discount_amount, total_amount, status, note, client_token
             ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, 'OPEN', ?, ?)''',
          <Object?>[
            orderCode,
            tableId,
            customerId,
            cashierId,
            subtotal,
            taxAmount,
            discountAmount,
            finalTotalAmount,
            storedNote,
            clientToken,
          ],
        );

        if (orderId == null) {
          throw Exception('Không tạo được bản ghi đơn hàng');
        }
        if (appliedCouponId != null) {
          await _recordCouponUsageInTx(
            tx,
            couponId: appliedCouponId,
            orderId: orderId,
            customerId: customerId,
          );
        }

        for (final item in preparedItems) {
          final itemNote = '${item['note']}';
          await tx.exec(
            '''INSERT INTO order_items(
                 order_id, product_id, product_name, quantity,
                 unit_price, tax_percent, discount_amount, total_price, status, note
               ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, 'NEW', ?)''',
            <Object?>[
              orderId,
              item['product_id'],
              item['product_name'],
              item['quantity'],
              item['unit_price'],
              item['tax_percent'],
              item['discount_amount'] ?? 0,
              item['total_price'],
              itemNote.isEmpty ? null : itemNote,
            ],
          );
        }

        if (orderType == 'RESERVATION') {
          await tx.exec(
            "UPDATE dining_tables SET status = 'RESERVED' WHERE table_id = ?",
            <Object?>[tableId],
          );
        } else if (tableStatus == 'AVAILABLE') {
          await tx.exec(
            "UPDATE dining_tables SET status = 'OCCUPIED' WHERE table_id = ?",
            <Object?>[tableId],
          );
        }

        return orderId;
      });

      try {
        await db.exec(
          'INSERT INTO activity_logs(user_id, action, entity_type, entity_id, details) VALUES(NULL, ?, ?, ?, ?)',
          <Object?>[
            orderType == 'RESERVATION' ? 'PUBLIC_RESERVATION' : 'PUBLIC_ORDER',
            'orders',
            createdOrderId,
            jsonEncode(<String, Object>{
              'order_code': orderCode,
              'table_id': tableId,
              'item_count': preparedItems.length,
              'total_amount': finalTotalAmount,
            }),
          ],
        );
      } catch (e) {
        print('Không ghi được activity_logs cho đơn khách: $e');
      }

      notifyPos('NEW_ORDER', <String, dynamic>{
        'order_id': createdOrderId,
        'order_code': orderCode,
        'table_id': tableId,
      });

      final createdOrder = await loadOrderSnapshot('$createdOrderId');
      return js(201, <String, Object?>{
        'id': createdOrderId,
        'order_id': createdOrderId,
        'order_code': orderCode,
        'client_token': clientToken,
        'message': orderType == 'RESERVATION'
            ? 'Đã gửi yêu cầu đặt bàn thành công'
            : 'Đã gửi yêu cầu gọi món thành công',
        'order': createdOrder,
      });
    } catch (e) {
      if (e == 'TABLE_NOT_FOUND') {
        return js(404, <String, String>{'error': 'Không tìm thấy bàn đã chọn'});
      }
      if (e == 'TABLE_DISABLED') {
        return js(400, <String, String>{
          'error': 'Bàn này hiện đang tạm ngưng phục vụ',
        });
      }
      if (e == 'TABLE_NOT_AVAILABLE_FOR_RESERVATION') {
        return js(409, <String, String>{
          'error': 'Bàn này hiện không trống để đặt trước',
        });
      }
      if (e == 'TABLE_OCCUPIED') {
        return js(409, <String, String>{
          'error': 'Bàn này đang có khách ngồi, vui lòng chọn bàn trống khác',
        });
      }
      if (e == 'TABLE_RESERVED') {
        return js(409, <String, String>{
          'error':
              'Bàn này đang được đặt trước, vui lòng chọn bàn khác hoặc liên hệ nhân viên',
        });
      }
      if (e is String &&
          (e.startsWith('Mã giảm giá') ||
              e.startsWith('Đơn hàng tối thiểu') ||
              e.startsWith('Món '))) {
        return js(400, <String, String>{'error': e});
      }
      print('Public order error: $e');
      return js(500, <String, String>{
        'error': 'Không thể tạo đơn hàng lúc này. Vui lòng thử lại.',
      });
    }
  });

  // 5. GET /public/orders/:id
  router.get('/public/orders/<id>', (Request r, String id) async {
    try {
      final cleanId = id.trim();
      if (!RegExp(r'^[A-Za-z0-9_-]{1,50}$').hasMatch(cleanId)) {
        return js(400, <String, String>{'error': 'Mã đơn hàng không hợp lệ'});
      }
      final order =
          await loadOrderSnapshot(cleanId, includeClientToken: true);
      if (order == null) {
        return js(404, <String, String>{'error': 'Không tìm thấy đơn hàng'});
      }
      final storedToken = '${order.remove('client_token') ?? ''}'.trim();
      final staffUser = _tryVerifyBearerToken(r);
      if (staffUser == null) {
        final reqToken = (r.url.queryParameters['client_token'] ??
                r.headers['x-client-token'] ??
                '')
            .trim();
        if (reqToken.isEmpty ||
            storedToken.isEmpty ||
            reqToken != storedToken) {
          return js(403, <String, String>{
            'error':
                'Mã đơn này thuộc về khách hàng khác, bạn không thể xem trên thiết bị này.',
          });
        }
      }
      return js(200, order);
    } catch (e) {
      print('Get public order error: $e');
      return js(500, <String, String>{
        'error': 'Không tải được thông tin đơn hàng',
      });
    }
  });

  // 6. Tải ảnh món ăn lên & phục vụ ảnh công khai cho khách xem
  final uploadsDir = Directory(
    '${env['BACKUP_DIR'] ?? '/backups'}/uploads',
  );
  await uploadsDir.create(recursive: true);

  router.post('/uploads/image', (Request r) async {
    if (!await canWrite(r, db, 'products')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền tải ảnh mặt hàng',
      });
    }
    try {
      final body = await readJson(r);
      String rawBase64 = '${body['data_base64'] ?? ''}'.trim();
      if (rawBase64.isEmpty) {
        return js(400, <String, String>{'error': 'Thiếu dữ liệu hình ảnh'});
      }
      if (rawBase64.contains(',')) {
        rawBase64 = rawBase64.split(',').last.trim();
      }
      final bytes = base64Decode(rawBase64);
      if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
        return js(400, <String, String>{
          'error': 'Kích thước ảnh tối đa 5MB',
        });
      }
      final detectedExt = _detectImageExtension(bytes);
      if (detectedExt == null) {
        return js(400, <String, String>{
          'error':
              'Tệp tải lên không phải hình ảnh hợp lệ (chỉ hỗ trợ PNG, JPEG, GIF, WebP)',
        });
      }
      final fileName =
          'dish_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9000) + 1000}.$detectedExt';
      final file = File('${uploadsDir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);
      return js(201, <String, String>{
        'url': '/public/uploads/$fileName',
      });
    } on FormatException {
      return js(400, <String, String>{
        'error': 'Dữ liệu ảnh Base64 hoặc JSON không hợp lệ',
      });
    } catch (e) {
      return js(400, <String, String>{'error': 'Không tải lên được ảnh: $e'});
    }
  });

  router.get('/public/uploads/<name>', (Request r, String name) async {
    final safeName = name.trim();
    if (!RegExp(r'^[a-zA-Z0-9._-]{1,120}$').hasMatch(safeName) ||
        safeName.contains('..')) {
      return js(400, <String, String>{'error': 'Tên file ảnh không hợp lệ'});
    }
    final file = File('${uploadsDir.path}/$safeName');
    if (!await file.exists()) {
      return js(404, <String, String>{'error': 'Không tìm thấy ảnh'});
    }
    final bytes = await file.readAsBytes();
    final detectedExt = _detectImageExtension(bytes);
    if (detectedExt == null) {
      return js(415, <String, String>{'error': 'Định dạng tệp ảnh không hợp lệ'});
    }
    final contentType = detectedExt == 'png'
        ? 'image/png'
        : detectedExt == 'webp'
            ? 'image/webp'
            : detectedExt == 'gif'
                ? 'image/gif'
                : 'image/jpeg';
    return Response.ok(
      bytes,
      headers: <String, String>{
        'Content-Type': contentType,
        'X-Content-Type-Options': 'nosniff',
        'Cache-Control': 'public, max-age=86400',
      },
    );
  });

  registerLuxuryRoutes(router, db);

  // ---------- CHẠY SERVER ----------
  await io.serve(
    const Pipeline()
        .addMiddleware(logRequests())
        .addMiddleware(cors())
        .addMiddleware(auth(db))
        .addHandler(router.call),
    '0.0.0.0',
    8080,
  );

  print('Restaurant POS Backend đang chạy cổng 8080');
}
