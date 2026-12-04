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
}

// ======================= TIỆN ÍCH =======================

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

Response js(int code, Object body) => Response(
      code,
      body: jsonEncode(body),
      headers: const <String, String>{
        'content-type': 'application/json; charset=utf-8',
      },
    );

Object? _j(Object? v) {
  if (v == null || v is num || v is String || v is bool) return v;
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
          final res = (await conn.query(sql, p)).map((r) => r.fields).toList();
          _lastUsedAt = DateTime.now();
          return res;
        } catch (e) {
          if (_isConnectionFailure(e)) {
            print('Phát hiện đứt kết nối MySQL khi đọc, thử kết nối lại 1 lần...');
            await _discardConnection();
            final conn = await _ensureConnection();
            final res =
                (await conn.query(sql, p)).map((r) => r.fields).toList();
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
      (await connection.query(sql, p)).map((r) => r.fields).toList();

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
      content VARCHAR(200) NOT NULL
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

  await db.exec('''INSERT IGNORE INTO role_permissions(role_id,permission_id)
    SELECT r.role_id,p.permission_id FROM roles r JOIN permissions p
    WHERE r.role_name='CASHIER' AND p.permission_code IN (
      'dashboard.read','products.read','categories.read','spices.read',
      'layout.read','happy-hours.read','item-notes.read','areas.read',
      'tables.read','tables.write','payment-methods.read','orders.read',
      'orders.checkout','payments.read','customers.read','customers.write'
    )''');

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

Map? _tryVerifyBearerToken(Request req) {
  final rawHeader = req.headers['authorization'] ?? '';
  if (!rawHeader.startsWith('Bearer ')) return null;
  final token = rawHeader.substring(7).trim();
  if (token.isEmpty) return null;
  try {
    final payload = JWT.verify(token, SecretKey(secret)).payload;
    return payload is Map ? payload : null;
  } catch (_) {
    return null;
  }
}

Middleware auth() => (Handler inner) => (Request req) {
      final p = req.url.path;
      if (p == 'login' ||
          p == 'register' ||
          p == 'public' ||
          p.startsWith('public/') ||
          p == 'ws' ||
          req.method == 'OPTIONS') {
        return inner(req);
      }
      final user = _tryVerifyBearerToken(req);
      if (user == null) {
        return js(401, <String, String>{
          'error': 'Chưa đăng nhập hoặc phiên làm việc đã hết hạn',
        });
      }
      return inner(req.change(context: <String, Object>{'user': user}));
    };

Future<bool> canWrite(Request r, Db db, [String? explicitSegment]) async {
  final user = r.context['user'] as Map?;
  if (user == null) return false;
  final role = user['role']?.toString() ?? '';
  if (role == 'ADMIN' || role == 'MANAGER') return true;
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
  final role = user['role']?.toString() ?? '';
  if (role == 'ADMIN' || role == 'MANAGER') return true;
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

void crud(
  Router r,
  Db db,
  String path,
  String table,
  String pk,
  List<String> cols, {
  String? search,
  String? selectExpr,
}) {
  final projection = selectExpr ?? '*, $pk AS id';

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

    final rows = (q.isEmpty || search == null)
        ? await db.q(
            'SELECT $projection FROM $table ORDER BY $pk DESC LIMIT ? OFFSET ?',
            <Object?>[limit, offset],
          )
        : await db.q(
            'SELECT $projection FROM $table WHERE $search LIKE ? ORDER BY $pk DESC LIMIT ? OFFSET ?',
            <Object?>['%$q%', limit, offset],
          );
    return js(200, rows.map(toJson).toList());
  });

  r.post('/$path', (Request req) async {
    if (!await canWrite(req, db, path)) {
      return js(403, <String, String>{'error': 'Không đủ quyền thực hiện'});
    }
    try {
      final b = await readJson(req);
      final use = cols.where(b.containsKey).toList();
      if (use.isEmpty) {
        return js(400, <String, String>{'error': 'Thiếu dữ liệu gửi lên'});
      }
      final id = await db.exec(
        'INSERT INTO $table(${use.join(',')}) VALUES(${use.map((_) => '?').join(',')})',
        use.map((c) => b[c]).toList(),
      );
      notifyPos('DATA_CHANGED', <String, dynamic>{'entity': path, 'id': id});
      return js(201, <String, Object?>{'id': id});
    } catch (e) {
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
      final use = cols.where(b.containsKey).toList();
      if (use.isEmpty) {
        return js(400, <String, String>{'error': 'Thiếu dữ liệu cập nhật'});
      }
      await db.exec(
        'UPDATE $table SET ${use.map((c) => '$c=?').join(',')} WHERE $pk=?',
        <Object?>[...use.map((c) => b[c]), entityId],
      );
      notifyPos('DATA_CHANGED', <String, dynamic>{
        'entity': path,
        'id': entityId,
      });
      return js(200, <String, String>{'message': 'Đã cập nhật'});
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

      await db.exec('DELETE FROM $table WHERE $pk=?', <Object?>[entityId]);
      final user = req.context['user'] as Map?;
      try {
        await db.exec(
          'INSERT INTO activity_logs(user_id,action,entity_type,entity_id,details) VALUES(?,?,?,?,?)',
          <Object?>[
            int.tryParse('${user?['id']}'),
            'DELETE',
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
      return js(200, <String, String>{'message': 'Đã xóa', 'reason': reason});
    } catch (_) {
      return js(409, <String, String>{
        'error': 'Dữ liệu đang được sử dụng hoặc ID không hợp lệ; chưa xóa được',
      });
    }
  });
}

// ======================= HELPER NGHIỆP VỤ ĐƠN HÀNG & THANH TOÁN =======================

Future<void> _executeOrderCheckoutInTx(
  DbTx tx, {
  required int orderId,
  required int? requestedMethodId,
  required int cashierUserId,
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
      'SELECT method_id FROM payment_methods WHERE COALESCE(is_active, TRUE)=TRUE ORDER BY method_id ASC LIMIT 1',
    );
    if (mRows.isEmpty) throw 'Chưa cấu hình phương thức thanh toán';
    methodId = int.parse('${mRows.first['method_id']}');
  } else {
    final checkMethod = await tx.q(
      'SELECT method_id FROM payment_methods WHERE method_id=? LIMIT 1',
      <Object?>[methodId],
    );
    if (checkMethod.isEmpty) throw 'Phương thức thanh toán không tồn tại';
  }

  await tx.exec(
    'INSERT INTO payments(order_id, method_id, amount, status, paid_at) VALUES(?,?,?,?,NOW())',
    <Object?>[orderId, methodId, order['total_amount'], 'SUCCESS'],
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
    final qty = double.tryParse('${it['quantity'] ?? 0}') ?? 0;
    await tx.exec(
      'UPDATE products SET stock_quantity = GREATEST(0, stock_quantity - ?) WHERE product_id=?',
      <Object?>[qty, it['product_id']],
    );
    await tx.exec(
      'INSERT INTO inventory_transactions(product_id, change_qty, txn_type, order_id) VALUES(?,?,?,?)',
      <Object?>[it['product_id'], -qty, 'SALE', orderId],
    );
  }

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
    }
  }
}

// ======================= MAIN =======================

Future<void> main() async {
  final db = await connect();
  await initDatabase(db);
  await seed(db);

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

  // ---------- WEBSOCKET REAL-TIME ----------
  router.get(
    '/ws',
    webSocketHandler((WebSocketChannel ws) {
      _posClients.add(ws);
      ws.stream.listen(
        (_) {},
        onDone: () => _posClients.remove(ws),
        onError: (_) => _posClients.remove(ws),
      );
    }),
  );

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

      final role = (res.first['role'] ?? 'CASHIER').toString();
      final permRows = role.toUpperCase() == 'ADMIN' ||
              role.toUpperCase() == 'MANAGER'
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
                  COALESCE(c.is_active, TRUE) AS category_active,
                  COALESCE(t.tax_percent, 0) AS tax_percent
           FROM products p
           JOIN categories c ON c.category_id = p.category_id
           LEFT JOIN tax_rates t ON t.tax_rate_id = c.tax_rate_id
           WHERE p.product_id IN ($placeholders)''',
        uniqueIds,
      );

      final productMap = <int, Map<String, dynamic>>{
        for (final row in productRows) int.parse('${row['product_id']}'): row,
      };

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
        final unitPrice = double.tryParse('${product['price']}') ?? 0.0;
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
          'total_price': lineTotal,
          'note': item['note'],
        });
      }

      final totalAmount = _roundMoney(subtotal + taxAmount);
      final orderCode = await generateShortOrderCode('POS');

      final createdOrderId = await db.transaction((DbTx tx) async {
        final tableRows = await tx.q(
          'SELECT table_id, status FROM dining_tables WHERE table_id = ? FOR UPDATE',
          <Object?>[tableId],
        );
        if (tableRows.isEmpty) {
          throw 'TABLE_NOT_FOUND';
        }
        final tableStatus = '${tableRows.first['status'] ?? ''}'.toUpperCase();
        if (tableStatus == 'DISABLED') {
          throw 'TABLE_DISABLED';
        }

        final orderId = await tx.exec(
          '''INSERT INTO orders(
               order_code, table_id, customer_id, cashier_id,
               subtotal, tax_amount, discount_amount, total_amount, status, note
             ) VALUES(?, ?, NULL, ?, ?, ?, 0, ?, 'OPEN', ?)''',
          <Object?>[
            orderCode,
            tableId,
            cashierUid,
            subtotal,
            taxAmount,
            totalAmount,
            note.isEmpty ? null : note,
          ],
        );
        if (orderId == null) {
          throw Exception('Không tạo được bản ghi đơn hàng POS');
        }

        for (final item in preparedItems) {
          final itemNote = '${item['note']}';
          await tx.exec(
            '''INSERT INTO order_items(
                 order_id, product_id, product_name, quantity,
                 unit_price, tax_percent, discount_amount, total_price, status, note
               ) VALUES(?, ?, ?, ?, ?, ?, 0, ?, 'NEW', ?)''',
            <Object?>[
              orderId,
              item['product_id'],
              item['product_name'],
              item['quantity'],
              item['unit_price'],
              item['tax_percent'],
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
            'POS_ORDER',
            'orders',
            createdOrderId,
            jsonEncode(<String, Object>{
              'order_code': orderCode,
              'table_id': tableId,
              'total_amount': totalAmount,
              'checked_out': checkoutMethodId != null && checkoutMethodId > 0,
            }),
          ],
        );
      } catch (_) {}

      notifyPos('POS_ORDER', <String, dynamic>{
        'order_id': createdOrderId,
        'order_code': orderCode,
        'table_id': tableId,
      });

      final createdOrder = await loadOrderSnapshot('$createdOrderId');
      return js(201, <String, Object?>{
        'id': createdOrderId,
        'order_id': createdOrderId,
        'order_code': orderCode,
        'message': 'Đã lưu đơn POS thành công',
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
    final b = await readJson(r);
    try {
      final requestedMethodId = int.tryParse('${b['method_id'] ?? ''}');
      await db.transaction((DbTx tx) async {
        await _executeOrderCheckoutInTx(
          tx,
          orderId: oid,
          requestedMethodId: requestedMethodId,
          cashierUserId: cashierUid,
        );
      });
      notifyPos('REFRESH', <String, dynamic>{'order_id': oid});
      return js(200, <String, String>{'message': 'Thanh toán thành công'});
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
    ],
    search: 'product_name',
    // Khắc phục CRIT-02: Đính kèm tax_percent & category_name để POS tính thuế VAT khớp 100% với Backend
    selectExpr: '''products.*, products.product_id AS id,
      COALESCE((SELECT c.category_name FROM categories c WHERE c.category_id = products.category_id LIMIT 1), '') AS category_name,
      COALESCE((SELECT t.tax_percent FROM categories c LEFT JOIN tax_rates t ON t.tax_rate_id = c.tax_rate_id WHERE c.category_id = products.category_id LIMIT 1), 0) AS tax_percent''',
  );
  crud(router, db, 'spices', 'spices', 'spice_id', <String>[
    'spice_name',
    'extra_price',
    'is_active',
  ]);
  crud(router, db, 'item-notes', 'item_notes', 'note_id', <String>['content']);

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

  crud(router, db, 'layout', 'sale_screen_layout', 'layout_id', <String>[
    'product_id',
    'page_no',
    'position',
    'color',
  ]);
  crud(router, db, 'happy-hours', 'happy_hours', 'happy_hour_id', <String>[
    'name',
    'start_time',
    'end_time',
    'weekdays',
    'discount_percent',
    'is_active',
  ]);
  crud(router, db, 'areas', 'table_areas', 'area_id', <String>[
    'area_name',
    'description',
  ]);
  crud(router, db, 'tables', 'dining_tables', 'table_id', <String>[
    'area_id',
    'table_name',
    'capacity',
    'status',
  ]);
  crud(router, db, 'payment-methods', 'payment_methods', 'method_id', <String>[
    'method_name',
    'is_active',
  ]);

  // ---------- QUẢN TRỊ DANH MỤC PHỤ ----------
  crud(router, db, 'void-reasons', 'void_reasons', 'reason_id', <String>[
    'reason_name',
    'is_active',
  ]);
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
  crud(router, db, 'roles', 'roles', 'role_id', <String>[
    'role_name',
    'description',
  ]);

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
    } catch (e) {
      final message = e.toString().contains('Duplicate')
          ? 'Email này đã được sử dụng'
          : 'Không tạo được nhân viên';
      return js(409, <String, String>{'error': message});
    }
  });

  // ---------- CẤU HÌNH CỬA HÀNG ----------
  router.get('/settings', (Request r) async {
    if (!await canRead(r, db, 'settings')) {
      return js(403, <String, String>{'error': 'Không đủ quyền xem cấu hình'});
    }
    final rows =
        await db.q('SELECT setting_key, setting_value FROM store_settings');
    return js(200, <String, Object?>{
      for (final row in rows) '${row['setting_key']}': row['setting_value'],
    });
  });

  router.put('/settings', (Request r) async {
    if (!await canWrite(r, db, 'settings')) {
      return js(403, <String, String>{'error': 'Không đủ quyền'});
    }
    final body = await readJson(r);
    const allowed = <String>[
      'store_name',
      'address',
      'phone',
      'email',
      'tax_code',
      'currency',
      'receipt_footer',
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
  });

  // ---------- MA TRẬN PHÂN QUYỀN ----------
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
    final normalized = <Map<String, dynamic>>[];
    for (final p in permissions) {
      final ids = await db.q(
        'SELECT role_id FROM role_permissions WHERE permission_id=?',
        <Object?>[p['permission_id']],
      );
      normalized.add(<String, dynamic>{
        ...p,
        'roles': ids.map((e) => e['role_id']).toList(),
      });
    }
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
      final result = await Process.run(
        'mysqldump',
        mysqlArgs(),
        environment: mysqlEnv(),
      );
      if (result.exitCode != 0) {
        return js(500, <String, String>{
          'error': 'mysqldump thất bại: ${result.stderr}',
        });
      }
      await File('${dir.path}/$name').writeAsString(result.stdout as String);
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
      notifyPos('REFRESH');
      return js(200, <String, String>{'message': 'Đã khôi phục dữ liệu'});
    } catch (e) {
      return js(500, <String, String>{'error': 'Không khôi phục được: $e'});
    }
  });

  // ---------- DASHBOARD & THỐNG KÊ BÁO CÁO ----------
  router.get('/dashboard/summary', (Request r) async {
    if (!await canRead(r, db, 'dashboard')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền xem tổng quan',
      });
    }
    final params = r.url.queryParameters;
    final from =
        params['from'] ?? DateTime.now().toIso8601String().substring(0, 10);
    final to = params['to'] ?? from;
    final summary = await db.q(
      '''SELECT COALESCE(SUM(total_amount),0) revenue,
                COUNT(*) orders,
                COALESCE(AVG(total_amount),0) average_order
         FROM orders
         WHERE status='COMPLETED' AND DATE(created_at) BETWEEN ? AND ?''',
      <Object?>[from, to],
    );
    final cust = await db.q('SELECT COUNT(*) c FROM customers');
    final daily = await db.q(
      '''SELECT DATE(created_at) day, SUM(total_amount) revenue
         FROM orders
         WHERE status='COMPLETED' AND DATE(created_at) BETWEEN ? AND ?
         GROUP BY DATE(created_at) ORDER BY day''',
      <Object?>[from, to],
    );
    final top = await db.q(
      '''SELECT oi.product_name name, SUM(oi.quantity) qty
         FROM order_items oi JOIN orders o ON o.order_id = oi.order_id
         WHERE o.status='COMPLETED' AND DATE(o.created_at) BETWEEN ? AND ?
         GROUP BY oi.product_id, oi.product_name ORDER BY qty DESC LIMIT 5''',
      <Object?>[from, to],
    );
    return js(200, <String, Object?>{
      'revenue': summary.first['revenue'].toString(),
      'orders': summary.first['orders'],
      'average_order': summary.first['average_order'].toString(),
      'customers': cust.first['c'],
      'daily': daily.map(toJson).toList(),
      'top': top.map(toJson).toList(),
    });
  });

  router.get('/reports/orders', (Request r) async {
    if (!await canRead(r, db, 'orders')) {
      return js(403, <String, String>{'error': 'Không đủ quyền xem đơn bán'});
    }
    final p = r.url.queryParameters;
    final rows = await db.q(
      '''SELECT order_id AS id, order_code, table_id, cashier_id,
                total_amount AS total, status, note, created_at
         FROM orders
         WHERE DATE(created_at) BETWEEN ? AND ?
         ORDER BY created_at DESC LIMIT 500''',
      <Object?>[p['from'] ?? '2000-01-01', p['to'] ?? '2999-12-31'],
    );
    return js(200, rows.map(toJson).toList());
  });

  router.get('/reports/range', (Request r) async {
    if (!await canRead(r, db, 'range')) {
      return js(403, <String, String>{'error': 'Không đủ quyền xem báo cáo'});
    }
    final p = r.url.queryParameters;
    final rows = await db.q(
      '''SELECT DATE(created_at) day, COUNT(*) orders, SUM(total_amount) revenue
         FROM orders
         WHERE status='COMPLETED' AND DATE(created_at) BETWEEN ? AND ?
         GROUP BY DATE(created_at) ORDER BY day''',
      <Object?>[p['from'] ?? '2000-01-01', p['to'] ?? '2999-12-31'],
    );
    return js(200, rows.map(toJson).toList());
  });

  router.get('/reports/monthly', (Request r) async {
    if (!await canRead(r, db, 'monthly')) {
      return js(403, <String, String>{'error': 'Không đủ quyền xem báo cáo'});
    }
    final y =
        int.tryParse(r.url.queryParameters['year'] ?? '') ?? DateTime.now().year;
    final rows = await db.q(
      '''SELECT MONTH(created_at) month, COUNT(*) orders, SUM(total_amount) revenue
         FROM orders
         WHERE status='COMPLETED' AND YEAR(created_at)=?
         GROUP BY MONTH(created_at) ORDER BY month''',
      <Object?>[y],
    );
    return js(200, rows.map(toJson).toList());
  });

  router.get('/reports/payments', (Request r) async {
    if (!await canRead(r, db, 'payments')) {
      return js(403, <String, String>{'error': 'Không đủ quyền xem thanh toán'});
    }
    final rows = await db.q('''
      SELECT p.payment_id AS id, p.order_id, m.method_name AS method,
             p.amount, p.status, p.paid_at
      FROM payments p JOIN payment_methods m ON m.method_id = p.method_id
      ORDER BY p.created_at DESC LIMIT 500''');
    return js(200, rows.map(toJson).toList());
  });

  // ======================= PUBLIC / KHÁCH HÀNG ENDPOINTS =======================

  // 1. GET /public/store
  router.get('/public/store', (Request r) async {
    try {
      const publicKeys = <String>[
        'store_name',
        'address',
        'phone',
        'email',
        'tax_code',
        'currency',
        'receipt_footer',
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
          ? 'VND'
          : raw['currency']!.trim().toUpperCase();

      return js(200, <String, Object>{
        'store_name': storeName,
        'address': raw['address'] ?? '',
        'phone': phone,
        'hotline': phone,
        'email': raw['email'] ?? '',
        'tax_code': raw['tax_code'] ?? '',
        'currency': currency,
        'receipt_footer': raw['receipt_footer'] ?? '',
        'display_config': <String, Object>{
          'currency': currency,
          'receipt_footer': raw['receipt_footer'] ?? '',
          'show_prices': true,
          'is_open': true,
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

      final categories = await db.q('''
        SELECT category_id AS id, category_id, category_name, parent_id,
               food_type, tax_rate_id, description
        FROM categories
        WHERE COALESCE(is_active, TRUE) = TRUE
        ORDER BY category_id ASC''');

      final where = <String>[
        'COALESCE(p.is_available, TRUE) = TRUE',
        'COALESCE(c.is_active, TRUE) = TRUE',
      ];
      final args = <Object?>[];
      if (categoryId != null && categoryId > 0) {
        where.add('p.category_id = ?');
        args.add(categoryId);
      }
      if (q.isNotEmpty) {
        where.add(
          '(p.product_name LIKE ? OR COALESCE(p.description, \'\') LIKE ?)',
        );
        args.add('%$q%');
        args.add('%$q%');
      }

      final products = await db.q(
        '''SELECT p.product_id AS id, p.product_id, p.category_id,
                  c.category_name, c.food_type, p.product_name, p.product_code,
                  COALESCE(p.description, '') AS description, p.price,
                  p.stock_quantity, p.image_url, p.is_available,
                  COALESCE(t.tax_percent, 0) AS tax_percent
           FROM products p
           JOIN categories c ON c.category_id = p.category_id
           LEFT JOIN tax_rates t ON t.tax_rate_id = c.tax_rate_id
           WHERE ${where.join(' AND ')}
           ORDER BY p.category_id ASC, p.product_id ASC''',
        args,
      );

      final spices = await db.q('''
        SELECT spice_id AS id, spice_id, spice_name, extra_price
        FROM spices
        WHERE COALESCE(is_active, TRUE) = TRUE
        ORDER BY spice_id ASC''');

      final itemNotes = await db.q('''
        SELECT note_id AS id, note_id, content
        FROM item_notes
        ORDER BY note_id ASC''');

      return js(200, <String, Object>{
        'categories': categories.map(toJson).toList(),
        'products': products.map(toJson).toList(),
        'spices': spices.map(toJson).toList(),
        'item_notes': itemNotes.map(toJson).toList(),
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
        ORDER BY area_id ASC''');

      final tables = await db.q('''
        SELECT t.table_id AS id, t.table_id, t.area_id,
               COALESCE(a.area_name, '') AS area_name,
               t.table_name, t.capacity, t.status
        FROM dining_tables t
        LEFT JOIN table_areas a ON a.area_id = t.area_id
        WHERE t.status <> 'DISABLED'
        ORDER BY t.area_id ASC, t.table_id ASC''');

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

      final preparedItems = <Map<String, dynamic>>[];
      double subtotal = 0;
      double taxAmount = 0;

      if (parsedItems.isNotEmpty) {
        final uniqueIds =
            parsedItems.map((e) => e['product_id'] as int).toSet().toList();
        final placeholders = uniqueIds.map((_) => '?').join(',');
        final productRows = await db.q(
          '''SELECT p.product_id, p.product_name, p.price, p.stock_quantity, p.is_available,
                    COALESCE(c.is_active, TRUE) AS category_active,
                    COALESCE(t.tax_percent, 0) AS tax_percent
             FROM products p
             JOIN categories c ON c.category_id = p.category_id
             LEFT JOIN tax_rates t ON t.tax_rate_id = c.tax_rate_id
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
          final unitPrice = double.tryParse('${product['price']}') ?? 0.0;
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
            'total_price': lineTotal,
            'note': item['note'],
          });
        }
      }

      final totalAmount = _roundMoney(subtotal + taxAmount);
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
          'SELECT table_id, table_name, status FROM dining_tables WHERE table_id = ? FOR UPDATE',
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

        final orderId = await tx.exec(
          '''INSERT INTO orders(
               order_code, table_id, customer_id, cashier_id,
               subtotal, tax_amount, discount_amount, total_amount, status, note, client_token
             ) VALUES(?, ?, ?, ?, ?, ?, 0, ?, 'OPEN', ?, ?)''',
          <Object?>[
            orderCode,
            tableId,
            customerId,
            cashierId,
            subtotal,
            taxAmount,
            totalAmount,
            combinedNote,
            clientToken,
          ],
        );

        if (orderId == null) {
          throw Exception('Không tạo được bản ghi đơn hàng');
        }

        for (final item in preparedItems) {
          final itemNote = '${item['note']}';
          await tx.exec(
            '''INSERT INTO order_items(
                 order_id, product_id, product_name, quantity,
                 unit_price, tax_percent, discount_amount, total_price, status, note
               ) VALUES(?, ?, ?, ?, ?, ?, 0, ?, 'NEW', ?)''',
            <Object?>[
              orderId,
              item['product_id'],
              item['product_name'],
              item['quantity'],
              item['unit_price'],
              item['tax_percent'],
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
              'total_amount': totalAmount,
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
      final rawName = '${body['filename'] ?? 'dish.jpg'}'.trim().toLowerCase();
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
      String ext = 'jpg';
      if (rawName.endsWith('.png')) {
        ext = 'png';
      } else if (rawName.endsWith('.webp')) {
        ext = 'webp';
      } else if (rawName.endsWith('.gif')) {
        ext = 'gif';
      } else if (rawName.endsWith('.jpeg')) {
        ext = 'jpeg';
      }
      final fileName =
          'dish_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9000) + 1000}.$ext';
      final file = File('${uploadsDir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);
      return js(201, <String, String>{
        'url': '/public/uploads/$fileName',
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
    final lower = safeName.toLowerCase();
    final contentType = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
            ? 'image/webp'
            : lower.endsWith('.gif')
                ? 'image/gif'
                : 'image/jpeg';
    final bytes = await file.readAsBytes();
    return Response.ok(
      bytes,
      headers: <String, String>{
        'Content-Type': contentType,
        'Cache-Control': 'public, max-age=86400',
      },
    );
  });

  // ---------- CHẠY SERVER ----------
  await io.serve(
    const Pipeline()
        .addMiddleware(logRequests())
        .addMiddleware(cors())
        .addMiddleware(auth())
        .addHandler(router.call),
    '0.0.0.0',
    8080,
  );

  print('Restaurant POS Backend đang chạy cổng 8080');
}
