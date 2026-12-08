part of 'server.dart';

// ======================= PUBLIC WEBSOCKET & LUXURY EXTENSIONS =======================

final Set<WebSocketChannel> _publicClients = <WebSocketChannel>{};

void notifyPublic(String type, [Map<String, dynamic>? safePayload]) {
  final message = jsonEncode(<String, dynamic>{
    'type': type,
    'timestamp': DateTime.now().toIso8601String(),
    if (safePayload != null) ...safePayload,
  });
  final disconnected = <WebSocketChannel>[];
  for (final client in _publicClients) {
    try {
      client.sink.add(message);
    } catch (_) {
      disconnected.add(client);
    }
  }
  _publicClients.removeAll(disconnected);
}

String _normalizeDigits(String raw) => raw.replaceAll(RegExp(r'[^0-9]'), '');

Future<String> _generateReservationCode(Db db) async {
  final rng = Random.secure();
  for (var attempt = 0; attempt < 15; attempt++) {
    final code = 'RSV-${100000 + rng.nextInt(900000)}';
    final exists = await db.q(
      'SELECT 1 FROM reservations WHERE reservation_code = ? LIMIT 1',
      <Object?>[code],
    );
    if (exists.isEmpty) return code;
  }
  return 'RSV-${DateTime.now().millisecondsSinceEpoch % 1000000}';
}

Future<void> initLuxuryDatabase(Db db) async {
  final extraTables = <String>[
    '''CREATE TABLE IF NOT EXISTS reservations (
      reservation_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      reservation_code VARCHAR(30) NOT NULL UNIQUE,
      customer_id BIGINT NULL,
      guest_name VARCHAR(150) NOT NULL,
      guest_phone VARCHAR(25) NOT NULL,
      guest_email VARCHAR(150) NULL,
      party_size INT NOT NULL DEFAULT 2,
      reservation_date DATE NOT NULL,
      reservation_time TIME NOT NULL,
      duration_minutes INT NOT NULL DEFAULT 120,
      area_id BIGINT NULL,
      table_id BIGINT NULL,
      occasion VARCHAR(100) NULL,
      dietary_notes VARCHAR(255) NULL,
      special_requests TEXT NULL,
      status ENUM('PENDING','CONFIRMED','SEATED','COMPLETED','CANCELLED','NO_SHOW') DEFAULT 'PENDING',
      seated_order_id BIGINT NULL,
      confirmed_by BIGINT NULL,
      client_token VARCHAR(100) NULL,
      admin_note TEXT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
      FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE SET NULL,
      FOREIGN KEY (area_id) REFERENCES table_areas(area_id) ON DELETE SET NULL,
      FOREIGN KEY (table_id) REFERENCES dining_tables(table_id) ON DELETE SET NULL,
      FOREIGN KEY (seated_order_id) REFERENCES orders(order_id) ON DELETE SET NULL,
      FOREIGN KEY (confirmed_by) REFERENCES users(user_id) ON DELETE SET NULL,
      INDEX idx_res_date_status (reservation_date, status),
      INDEX idx_res_table_date (table_id, reservation_date),
      INDEX idx_res_phone (guest_phone)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS reservation_items (
      res_item_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      reservation_id BIGINT NOT NULL,
      product_id BIGINT NULL,
      product_name VARCHAR(200) NOT NULL,
      quantity DECIMAL(10,2) NOT NULL DEFAULT 1,
      unit_price DECIMAL(15,2) NOT NULL DEFAULT 0,
      note VARCHAR(255) NULL,
      FOREIGN KEY (reservation_id) REFERENCES reservations(reservation_id) ON DELETE CASCADE,
      FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE SET NULL,
      INDEX idx_res_item_res (reservation_id)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS customer_reviews (
      review_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      author_name VARCHAR(150) NOT NULL,
      author_title VARCHAR(150) NULL,
      rating TINYINT NOT NULL DEFAULT 5,
      content TEXT NOT NULL,
      dish_name VARCHAR(200) NULL,
      is_featured BOOLEAN DEFAULT TRUE,
      is_approved BOOLEAN DEFAULT TRUE,
      deleted_at DATETIME NULL DEFAULT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      INDEX idx_rev_approved (is_approved, is_featured)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS contact_messages (
      message_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      full_name VARCHAR(150) NOT NULL,
      phone VARCHAR(25) NULL,
      email VARCHAR(150) NOT NULL,
      subject VARCHAR(200) NULL,
      message TEXT NOT NULL,
      status ENUM('NEW','READ','REPLIED','ARCHIVED') DEFAULT 'NEW',
      admin_reply_note TEXT NULL,
      replied_by BIGINT NULL,
      deleted_at DATETIME NULL DEFAULT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      INDEX idx_contact_status (status, created_at)
    ) ENGINE=InnoDB''',

    '''CREATE TABLE IF NOT EXISTS culinary_events (
      event_id BIGINT AUTO_INCREMENT PRIMARY KEY,
      title VARCHAR(200) NOT NULL,
      subtitle VARCHAR(255) NULL,
      description TEXT NULL,
      image_url VARCHAR(500) NULL,
      badge_label VARCHAR(80) NULL,
      event_date_label VARCHAR(120) NULL,
      cta_text VARCHAR(80) DEFAULT 'Đặt bàn tham dự',
      cta_link VARCHAR(150) DEFAULT '/reservation',
      is_active BOOLEAN DEFAULT TRUE,
      deleted_at DATETIME NULL DEFAULT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      INDEX idx_event_active (is_active)
    ) ENGINE=InnoDB''',
  ];

  for (final sql in extraTables) {
    await db.q(sql);
  }

  await _ensureColumn(db, 'products', 'is_featured', 'BOOLEAN DEFAULT FALSE');
  await _ensureColumn(
    db,
    'products',
    'chef_recommended',
    'BOOLEAN DEFAULT FALSE',
  );
  await _ensureColumn(db, 'products', 'dietary_tags', 'VARCHAR(150) NULL');
  await _ensureColumn(db, 'products', 'prep_time_minutes', 'INT DEFAULT 15');

  await _ensureColumn(db, 'orders', 'reservation_id', 'BIGINT NULL');
  await _ensureColumn(
    db,
    'orders',
    'order_source',
    "VARCHAR(30) DEFAULT 'POS'",
  );

  await _ensureColumn(db, 'table_areas', 'image_url', 'VARCHAR(500) NULL');
  await _ensureColumn(db, 'table_areas', 'ambiance_tag', 'VARCHAR(120) NULL');

  for (final tbl in <String>[
    'customer_reviews',
    'contact_messages',
    'culinary_events',
  ]) {
    await _ensureColumn(db, tbl, 'deleted_at', 'DATETIME NULL DEFAULT NULL');
  }

  await _reconcileCompletedSeatedReservations(db);
}

Future<void> _reconcileCompletedSeatedReservations(Db db) async {
  try {
    await db.exec('''
      UPDATE reservations r
      LEFT JOIN orders o ON o.order_id = r.seated_order_id
      LEFT JOIN dining_tables t ON t.table_id = r.table_id
      SET r.status = 'COMPLETED'
      WHERE r.status = 'SEATED'
        AND (
          o.status IN ('COMPLETED', 'CANCELLED')
          OR (
            r.seated_order_id IS NULL
            AND t.status = 'AVAILABLE'
            AND NOT EXISTS (
              SELECT 1 FROM orders o2
              WHERE o2.table_id = r.table_id
                AND o2.status NOT IN ('COMPLETED', 'CANCELLED')
            )
          )
        )
    ''');
  } catch (_) {}
}

Future<void> seedLuxuryGastronomy(Db db) async {
  const extraPermissions = <List<String>>[
    <String>['reservations.read', 'Xem lịch đặt bàn'],
    <String>['reservations.write', 'Duyệt & xếp đặt bàn'],
    <String>['contacts.read', 'Xem hộp thư liên hệ'],
    <String>['contacts.write', 'Xử lý hộp thư liên hệ'],
    <String>['reviews.read', 'Xem đánh giá khách hàng'],
    <String>['reviews.write', 'Quản lý đánh giá khách hàng'],
    <String>['events.read', 'Xem ưu đãi & sự kiện'],
    <String>['events.write', 'Quản lý ưu đãi & sự kiện'],
  ];

  for (final p in extraPermissions) {
    await db.exec(
      'INSERT IGNORE INTO permissions(permission_code,permission_name) VALUES(?,?)',
      p,
    );
  }

  final luxuryRbacSeeded = await db.q(
    "SELECT setting_value FROM store_settings WHERE setting_key = '_rbac_luxury_v1' LIMIT 1",
  );
  if (luxuryRbacSeeded.isEmpty) {
    await db.exec('''INSERT IGNORE INTO role_permissions(role_id,permission_id)
      SELECT r.role_id, p.permission_id FROM roles r JOIN permissions p
      WHERE r.role_name = 'MANAGER' AND p.permission_code IN (
        'reservations.read','reservations.write',
        'contacts.read','contacts.write',
        'reviews.read','reviews.write',
        'events.read','events.write'
      )''');
    await db.exec('''INSERT IGNORE INTO role_permissions(role_id,permission_id)
      SELECT r.role_id, p.permission_id FROM roles r JOIN permissions p
      WHERE r.role_name = 'CASHIER' AND p.permission_code IN (
        'reservations.read','reservations.write',
        'reviews.read','events.read','contacts.read'
      )''');
    await db.exec(
      "INSERT INTO store_settings(setting_key, setting_value) VALUES('_rbac_luxury_v1', '1') ON DUPLICATE KEY UPDATE setting_value='1'",
    );
  }

  final luxurySeeded = await db.q(
    "SELECT setting_value FROM store_settings WHERE setting_key = '_luxury_gastronomy_seed_v1' LIMIT 1",
  );
  if (luxurySeeded.isNotEmpty) {
    await _ensureEuroCurrencyMigration(db);
    return;
  }

  // 1. Thiết lập thông tin thương hiệu Fine Dining mặc định (nếu chưa cấu hình riêng)
  final defaultSettings = <String, String>{
    'store_name': "L'Âme & Lửa",
    'tagline': 'Nghệ Thuật Ẩm Thực Lửa Than & Di Sản Đương Đại',
    'address': '88 Đồng Khởi, Phường Bến Nghé, Quận 1, TP. Hồ Chí Minh',
    'phone': '028 3824 8899',
    'email': 'concierge@lameetlua.vn',
    'opening_hours': 'Trưa 11:00 – 14:30  •  Tối 17:30 – 23:00 (Thứ Hai – Chủ Nhật)',
    'currency': 'EUR',
    'receipt_footer':
        "Trân trọng cảm ơn Quý thực khách đã trải nghiệm ẩm thực tại L'Âme & Lửa.",
  };

  for (final entry in defaultSettings.entries) {
    final existing = await db.q(
      'SELECT setting_value FROM store_settings WHERE setting_key = ? LIMIT 1',
      <Object?>[entry.key],
    );
    final curVal = existing.isEmpty
        ? ''
        : '${existing.first['setting_value'] ?? ''}'.trim();
    if (curVal.isEmpty ||
        (entry.key == 'store_name' && curVal == 'Restaurant POS')) {
      await db.exec(
        '''INSERT INTO store_settings(setting_key, setting_value) VALUES(?, ?)
           ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value)''',
        <Object?>[entry.key, entry.value],
      );
    }
  }

  // 2. Lấy mức thuế VAT 8% mặc định cho ẩm thực
  final taxRows = await db.q(
    'SELECT tax_rate_id FROM tax_rates WHERE deleted_at IS NULL ORDER BY ABS(tax_percent - 8) ASC LIMIT 1',
  );
  final defaultTaxId = taxRows.isEmpty
      ? null
      : int.tryParse('${taxRows.first['tax_rate_id']}');

  Future<int> ensureCategory(
    String name,
    String foodType,
    String desc,
  ) async {
    final rows = await db.q(
      'SELECT category_id FROM categories WHERE category_name = ? AND deleted_at IS NULL LIMIT 1',
      <Object?>[name],
    );
    if (rows.isNotEmpty) {
      return int.parse('${rows.first['category_id']}');
    }
    final id = await db.exec(
      '''INSERT INTO categories(category_name, food_type, tax_rate_id, description, is_active)
         VALUES(?, ?, ?, ?, TRUE)''',
      <Object?>[name, foodType, defaultTaxId, desc],
    );
    return id!;
  }

  final catStarter = await ensureCategory(
    'Khai Vị Đương Đại',
    'FOOD',
    'Khởi đầu tinh tế đánh thức vị giác với nguyên liệu theo mùa và kỹ thuật lên men thủ công.',
  );
  final catFire = await ensureCategory(
    'Tuyệt Tác Lửa & Than Hồng',
    'FOOD',
    'Thịt bò Wagyu ủ khô và nguyên liệu thượng hạng nướng trên than gỗ nhãn cổ thụ.',
  );
  final catSea = await ensureCategory(
    'Hải Sản Bản Địa Thượng Hạng',
    'FOOD',
    'Hải sản đánh bắt trong ngày từ vùng biển Phú Quốc, Nha Trang kết hợp sốt Âu đương đại.',
  );
  final catDessert = await ensureCategory(
    'Tráng Miệng Nghệ Thuật',
    'FOOD',
    'Bản giao hưởng ngọt ngào từ cacao Đắk Lắk nguyên bản và thảo mộc nhiệt đới.',
  );
  final catDrink = await ensureCategory(
    'Rượu Vang & Cocktail Thủ Công',
    'DRINK',
    'Bộ sưu tập Sommelier tuyển chọn cùng Signature Cocktails ủ khói gỗ sồi.',
  );

  final signatureDishes = <Map<String, Object?>>[
    <String, Object?>{
      'category_id': catStarter,
      'code': 'SIG-001',
      'name': 'Sò Điệp Hokkaido Áp Chảo & Bơ Nâu Nấm Truffle',
      'desc':
          'Sò điệp Hokkaido tươi sống áp chảo vàng giòn lớp vỏ ngoài, kết hợp mousseline súp lơ trắng mịn, bơ nâu hạt dẻ và nấm Truffle đen Pháp bào tươi tại bàn.',
      'price': 420000,
      'cost': 165000,
      'stock': 28,
      'image':
          'https://images.unsplash.com/photo-1626645738196-c2a7c87a8f58?auto=format&fit=crop&w=1200&q=85',
      'featured': 1,
      'chef': 1,
      'tags': 'Signature, Truffle, Hải sản',
      'prep': 15,
    },
    <String, Object?>{
      'category_id': catStarter,
      'code': 'SIG-002',
      'name': 'Tartare Bò Wagyu Hun Khói Gỗ Nhãn & Trứng Cá Tầm',
      'desc':
          'Thăn nội bò Wagyu thái tay chuẩn xác, ướp dầu hành tăm, lòng đỏ trứng gà ta ngâm tương ủ 12 giờ, phủ trứng cá tầm Caviar và bánh mì Brioche nướng bơ.',
      'price': 485000,
      'cost': 195000,
      'stock': 22,
      'image':
          'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=1200&q=85',
      'featured': 1,
      'chef': 1,
      'tags': 'Wagyu, Caviar, Khói lạnh',
      'prep': 14,
    },
    <String, Object?>{
      'category_id': catStarter,
      'code': 'SIG-003',
      'name': 'Burrata Thủ Công Đà Lạt & Cà Chua Cổ Điển Nướng Than',
      'desc':
          'Phô mai Burrata tươi béo ngậy từ nông trại cao nguyên, cà chua heirloom nướng xém vỏ, giấm Balsamic ủ 18 năm và dầu húng quế xanh ép lạnh.',
      'price': 295000,
      'cost': 105000,
      'stock': 30,
      'image':
          'https://images.unsplash.com/photo-1608897013039-887f21d8c804?auto=format&fit=crop&w=1200&q=85',
      'featured': 0,
      'chef': 0,
      'tags': 'Vegetarian, Hữu cơ',
      'prep': 10,
    },
    <String, Object?>{
      'category_id': catFire,
      'code': 'SIG-004',
      'name': 'Thăn Ngoại Bò Wagyu A5 Miyazaki Nướng Than Binchotan',
      'desc':
          '180g Wagyu A5 vân cẩm thạch hoàn hảo nướng trên than trắng Binchotan giữ trọn độ mọng ngọt, dùng kèm tỏi đen Lý Sơn nghiền và sốt rượu vang đỏ Bordeaux cô đặc 48 giờ.',
      'price': 1450000,
      'cost': 640000,
      'stock': 18,
      'image':
          'https://images.unsplash.com/photo-1558030006-450675393462?auto=format&fit=crop&w=1200&q=85',
      'featured': 1,
      'chef': 1,
      'tags': 'Signature, Wagyu A5, Lửa than',
      'prep': 22,
    },
    <String, Object?>{
      'category_id': catFire,
      'code': 'SIG-005',
      'name': 'Ức Vịt Pháp Ủ Khô 14 Ngày & Sốt Tiêu Rừng Tây Bắc',
      'desc':
          'Ức vịt Rougié ủ khô giúp da giòn rụm như pha lê, thịt hồng mềm mọng, hòa quyện cùng sốt mắc khén – mận hậu cô đặc và củ cải đường nướng muối biển.',
      'price': 680000,
      'cost': 260000,
      'stock': 24,
      'image':
          'https://images.unsplash.com/photo-1514516345957-556ca7d90a29?auto=format&fit=crop&w=1200&q=85',
      'featured': 1,
      'chef': 1,
      'tags': 'Dry-Aged, Bản địa',
      'prep': 20,
    },
    <String, Object?>{
      'category_id': catFire,
      'code': 'SIG-006',
      'name': 'Sườn Cừu Úc Nướng Thảo Mộc & Khoai Tây Nghiền Khói Bơ',
      'desc':
          'Sườn cừu non ướp hương thảo tươi và tiêu Phú Quốc, nướng lửa hồng đạt độ chín Medium Rare, ăn kèm khoai tây nghiền mịn quyện bơ Pháp hun khói.',
      'price': 890000,
      'cost': 345000,
      'stock': 20,
      'image':
          'https://images.unsplash.com/photo-1603360946369-dc9bb6258143?auto=format&fit=crop&w=1200&q=85',
      'featured': 0,
      'chef': 1,
      'tags': 'Lửa than, Chef Choice',
      'prep': 25,
    },
    <String, Object?>{
      'category_id': catSea,
      'code': 'SIG-007',
      'name': 'Tôm Hùm Xanh Nha Trang Nướng Bơ Thảo Mộc & Sốt Bisque Nghệ Tây',
      'desc':
          'Tôm hùm xanh tươi sống nướng trên than hồng cùng bơ tỏi ngò tây, đặt trên nền mì tươi Tagliolini thủ công và sốt kem tôm hùm nhụy hoa nghệ tây Saffron.',
      'price': 1250000,
      'cost': 520000,
      'stock': 16,
      'image':
          'https://images.unsplash.com/photo-1559737558-2f5a35f4523b?auto=format&fit=crop&w=1200&q=85',
      'featured': 1,
      'chef': 1,
      'tags': 'Signature, Hải sản, Saffron',
      'prep': 24,
    },
    <String, Object?>{
      'category_id': catSea,
      'code': 'SIG-008',
      'name': 'Cá Tuyết Đen Bắc Cực Khè Lửa Sốt Miso Rượu Mirin',
      'desc':
          'Phi lê cá tuyết đen ướp sốt Miso trắng 36 giờ, nướng xém cạnh thơm dịu vị caramel tự nhiên, phục vụ cùng măng tây xanh và bọt thanh yên Yuzu.',
      'price': 760000,
      'cost': 310000,
      'stock': 22,
      'image':
          'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?auto=format&fit=crop&w=1200&q=85',
      'featured': 0,
      'chef': 1,
      'tags': 'Hải sản, Thanh vị',
      'prep': 18,
    },
    <String, Object?>{
      'category_id': catDessert,
      'code': 'SIG-009',
      'name': 'Quả Cầu Cacao Đắk Lắk 72% Tan Chảy & Kem Vani Bourbon',
      'desc':
          'Vỏ chocolate đen đơn nguồn Đắk Lắk 72% tan chảy ngay tại bàn dưới dòng sốt caramel muối biển ấm nóng, hé lộ nhân kem vani Madagascar và hạt phỉ rang giòn.',
      'price': 265000,
      'cost': 85000,
      'stock': 35,
      'image':
          'https://images.unsplash.com/photo-1551024601-bec78aea704b?auto=format&fit=crop&w=1200&q=85',
      'featured': 1,
      'chef': 1,
      'tags': 'Signature, Trình diễn tại bàn',
      'prep': 12,
    },
    <String, Object?>{
      'category_id': catDessert,
      'code': 'SIG-010',
      'name': 'Mille-Feuille Lá Dứa Nướng & Kem Phô Mai Mascarpone',
      'desc':
          'Ngàn lớp bánh ngàn lớp nướng bơ giòn tan xen kẽ kem Mascarpone lá dứa thơm dịu, xoài cát Hòa Lộc chần rượu Rum và vụn vàng thực phẩm 24K.',
      'price': 235000,
      'cost': 75000,
      'stock': 30,
      'image':
          'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=1200&q=85',
      'featured': 0,
      'chef': 0,
      'tags': 'Di sản Việt, 24K Gold',
      'prep': 10,
    },
    <String, Object?>{
      'category_id': catDrink,
      'code': 'SIG-011',
      'name': "Cocktail L'Âme Fumée — Bourbon Ủ Khói Quế & Vỏ Cam Đốt",
      'desc':
          'Rượu Bourbon ủ thùng sồi kết hợp Vermouth đỏ, siro quế Trà My và tinh dầu vỏ cam vàng đốt trực tiếp trong lồng kính khói gỗ táo.',
      'price': 285000,
      'cost': 80000,
      'stock': 45,
      'image':
          'https://images.unsplash.com/photo-1514362545857-3bc16c4c7d1b?auto=format&fit=crop&w=1200&q=85',
      'featured': 0,
      'chef': 1,
      'tags': 'Signature Cocktail, Khói gỗ',
      'prep': 8,
    },
    <String, Object?>{
      'category_id': catDrink,
      'code': 'SIG-012',
      'name': 'Rượu Vang Đỏ Château Margaux Reserve (Phục Vụ Theo Ly)',
      'desc':
          'Hương thơm phức hợp của quả lý chua đen, gỗ tuyết tùng và da thuộc mềm mại, hậu vị kéo dài — lựa chọn hoàn hảo khi kết hợp cùng bò Wagyu và vịt ủ khô.',
      'price': 390000,
      'cost': 140000,
      'stock': 40,
      'image':
          'https://images.unsplash.com/photo-1510812431401-41d2bd2722f3?auto=format&fit=crop&w=1200&q=85',
      'featured': 0,
      'chef': 1,
      'tags': 'Sommelier Pick, Bordeaux',
      'prep': 5,
    },
  ];

  for (final d in signatureDishes) {
    await db.exec(
      '''INSERT IGNORE INTO products(
           category_id, product_name, product_code, description,
           price, cost_price, stock_quantity, low_stock_threshold,
           image_url, is_available, is_featured, chef_recommended,
           dietary_tags, prep_time_minutes
         ) VALUES(?, ?, ?, ?, ?, ?, ?, 5, ?, TRUE, ?, ?, ?, ?)''',
      <Object?>[
        d['category_id'],
        d['name'],
        d['code'],
        d['desc'],
        d['price'],
        d['cost'],
        d['stock'],
        d['image'],
        d['featured'],
        d['chef'],
        d['tags'],
        d['prep'],
      ],
    );
  }

  // 3. Khu vực không gian & bàn ăn chuẩn Fine Dining
  Future<int> ensureArea(
    String name,
    String desc,
    String ambiance,
    String imageUrl,
  ) async {
    final rows = await db.q(
      'SELECT area_id FROM table_areas WHERE area_name = ? AND deleted_at IS NULL LIMIT 1',
      <Object?>[name],
    );
    if (rows.isNotEmpty) {
      return int.parse('${rows.first['area_id']}');
    }
    final id = await db.exec(
      'INSERT INTO table_areas(area_name, description, ambiance_tag, image_url) VALUES(?, ?, ?, ?)',
      <Object?>[name, desc, ambiance, imageUrl],
    );
    return id!;
  }

  final areaNoir = await ensureArea(
    'Sảnh Chính Noir Atelier',
    'Không gian trần cao với ánh đèn đồng ấm áp, nhìn thẳng ra gian bếp lửa mở đầy nghệ thuật.',
    'Open-Fire Kitchen View • Ấm cúng & Sống động',
    'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1200&q=85',
  );
  final areaVip = await ensureArea(
    'Phòng Rượu Bordeaux Private VIP',
    'Phòng tiệc riêng cách âm tuyệt đối được bao quanh bởi tủ rượu vang hơn 400 nhãn quý hiếm.',
    'Private Dining • Tuyệt đối riêng tư (6–12 khách)',
    'https://images.unsplash.com/photo-1559339352-11d035aa65de?auto=format&fit=crop&w=1200&q=85',
  );
  final areaGarden = await ensureArea(
    'Sân Vườn Thượng Uyển',
    'Khoảng sân ngoài trời thoáng đãng dưới tán cây nhiệt đới và ánh nến lung linh về đêm.',
    'Al Fresco Terrace • Lãng mạn dưới ánh nến',
    'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?auto=format&fit=crop&w=1200&q=85',
  );

  final luxuryTables = <List<Object>>[
    <Object>[areaNoir, 'Bàn Noir N-01', 2],
    <Object>[areaNoir, 'Bàn Noir N-02', 4],
    <Object>[areaNoir, 'Bàn Noir N-03', 6],
    <Object>[areaVip, 'Phòng VIP Bordeaux 01', 8],
    <Object>[areaVip, 'Phòng VIP Bordeaux 02', 12],
    <Object>[areaGarden, 'Bàn Thượng Uyển G-01', 2],
    <Object>[areaGarden, 'Bàn Thượng Uyển G-02', 4],
    <Object>[areaGarden, 'Bàn Thượng Uyển G-03', 6],
  ];
  for (final t in luxuryTables) {
    await db.exec(
      "INSERT IGNORE INTO dining_tables(area_id, table_name, capacity, status) VALUES(?, ?, ?, 'AVAILABLE')",
      t,
    );
  }

  // 4. Ghi chú món ăn, Mã ưu đãi & Giờ vàng Sunset Aperitif
  final notesCount = (await db.q(
    'SELECT COUNT(*) c FROM item_notes WHERE deleted_at IS NULL',
  )).first['c'];
  if ((int.tryParse('$notesCount') ?? 0) == 0) {
    for (final n in <List<String>>[
      <String>['Độ chín Medium Rare (Chuẩn Bếp trưởng)', 'FOOD'],
      <String>['Độ chín Medium', 'FOOD'],
      <String>['Ít cay / Giảm tiêu', 'FOOD'],
      <String>['Không hành tỏi', 'FOOD'],
      <String>['Để riêng sốt', 'FOOD'],
      <String>['Ít đá', 'DRINK'],
      <String>['Phục vụ cùng lúc với món chính', 'DRINK'],
    ]) {
      await db.exec(
        'INSERT INTO item_notes(content, apply_to, is_active) VALUES(?, ?, TRUE)',
        n,
      );
    }
  }

  await db.exec(
    '''INSERT IGNORE INTO coupons(code, discount_type, discount_value, min_order, max_uses, is_active)
       VALUES('NOCTURNE15', 'PERCENT', 15, 800000, 200, TRUE)''',
  );
  await db.exec(
    '''INSERT IGNORE INTO coupons(code, discount_type, discount_value, min_order, max_uses, is_active)
       VALUES('LAME200', 'AMOUNT', 200000, 1200000, 200, TRUE)''',
  );

  final hhCount = (await db.q(
    'SELECT COUNT(*) c FROM happy_hours WHERE deleted_at IS NULL',
  )).first['c'];
  if ((int.tryParse('$hhCount') ?? 0) == 0) {
    await db.exec(
      '''INSERT INTO happy_hours(name, start_time, end_time, weekdays, discount_percent, is_active)
         VALUES('Sunset Aperitif & Tapas', '17:00:00', '19:00:00', '1,2,3,4,5,6,7', 15, TRUE)''',
    );
  }

  // 5. Đánh giá khách hàng & Sự kiện ẩm thực
  final revCount = (await db.q(
    'SELECT COUNT(*) c FROM customer_reviews WHERE deleted_at IS NULL',
  )).first['c'];
  if ((int.tryParse('$revCount') ?? 0) == 0) {
    final reviews = <List<Object>>[
      <Object>[
        'Nguyễn Minh Quân',
        'Giám đốc Sáng tạo • Vogue Living Guest',
        5,
        'Không gian ánh sáng chiaroscuro tuyệt mỹ. Miếng Wagyu A5 nướng than Binchotan tan ngay đầu lưỡi với hương khói gỗ nhãn tinh tế hiếm thấy tại Sài Gòn.',
        'Thăn Ngoại Bò Wagyu A5 Miyazaki',
      ],
      <Object>[
        'Trần Hoàng Lan Khuê',
        'Nhà phê bình Ẩm thực & Sommelier',
        5,
        'Sự kết hợp giữa nguyên liệu bản địa Việt Nam như tỏi đen Lý Sơn, mắc khén Tây Bắc với kỹ thuật Fine Dining Pháp được thực hiện ở đẳng cấp bậc thầy.',
        'Ức Vịt Pháp Ủ Khô 14 Ngày',
      ],
      <Object>[
        'David Laurent',
        'Doanh nhân • Khách đặt Phòng VIP Bordeaux',
        5,
        'Dịch vụ đặt bàn trực tuyến mượt mà, khi chúng tôi đến bàn VIP đã được chuẩn bị sẵn thực đơn in tên riêng và rượu vang mở thở đúng nhiệt độ hoàn hảo.',
        'Sò Điệp Hokkaido & Nấm Truffle',
      ],
      <Object>[
        'Lê Thanh Thảo',
        'Kiến trúc sư Nội thất',
        5,
        'Màn trình diễn quả cầu Cacao Đắk Lắk 72% tan chảy tại bàn thực sự là cái kết hoàn mỹ cho buổi tối kỷ niệm ngày cưới của vợ chồng tôi.',
        'Quả Cầu Cacao Đắk Lắk 72%',
      ],
    ];
    for (final r in reviews) {
      await db.exec(
        '''INSERT INTO customer_reviews(author_name, author_title, rating, content, dish_name, is_featured, is_approved)
           VALUES(?, ?, ?, ?, ?, TRUE, TRUE)''',
        r,
      );
    }
  }

  final evCount = (await db.q(
    'SELECT COUNT(*) c FROM culinary_events WHERE deleted_at IS NULL',
  )).first['c'];
  if ((int.tryParse('$evCount') ?? 0) == 0) {
    final events = <List<Object>>[
      <Object>[
        "Đêm Tiệc Rượu Vang Bordeaux & Lửa Than (Chef's Tasting 7 Món)",
        'Hành trình 7 món giới hạn kết hợp 5 dòng vang Grand Cru Classé',
        'Trải nghiệm thực đơn Tasting Menu mùa Đông được Bếp trưởng thiết kế riêng, kết hợp cùng chuyên gia Sommelier dẫn dắt từng tầng hương vị bên ánh lửa bếp mở.',
        'https://images.unsplash.com/photo-1510812431401-41d2bd2722f3?auto=format&fit=crop&w=1200&q=85',
        'Giới hạn 24 khách / tối',
        'Thứ Sáu & Thứ Bảy hàng tuần • 19:00',
        'Đặt chỗ Tasting Menu',
        '/reservation?occasion=Chef+Tasting+Menu',
      ],
      <Object>[
        'Sunset Aperitif — Ưu Đãi 15% Khai Vị & Cocktail Thủ Công',
        'Khoảnh khắc hoàng hôn thư thái tại Sân Vườn Thượng Uyển',
        'Thưởng thức trọn bộ sưu tập Signature Cocktails ủ khói gỗ và các món khai vị đương đại với ưu đãi giảm trực tiếp 15% mỗi chiều.',
        'https://images.unsplash.com/photo-1514362545857-3bc16c4c7d1b?auto=format&fit=crop&w=1200&q=85',
        'Ưu đãi 17:00 – 19:00',
        'Mỗi ngày • 17:00 – 19:00',
        'Đặt bàn Hoàng hôn',
        '/reservation?time=17:30',
      ],
      <Object>[
        'Private Bespoke Celebration — Tiệc Kỷ Niệm Thiết Kế Riêng',
        'Không gian Phòng Rượu VIP kèm trang trí hoa tươi & thực đơn in tên riêng',
        'Dành cho tiệc sinh nhật, cầu hôn hoặc tiếp đón đối tác cấp cao từ 6–12 khách với quản gia phục vụ riêng suốt buổi tiệc.',
        'https://images.unsplash.com/photo-1559339352-11d035aa65de?auto=format&fit=crop&w=1200&q=85',
        'Đặc quyền Private VIP',
        'Đặt trước tối thiểu 24 giờ',
        'Liên hệ Quản gia riêng',
        '/contact?subject=Dat+Tiec+VIP',
      ],
    ];
    for (final ev in events) {
      await db.exec(
        '''INSERT INTO culinary_events(
             title, subtitle, description, image_url,
             badge_label, event_date_label, cta_text, cta_link, is_active
           ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, TRUE)''',
        ev,
      );
    }
  }

  await db.exec(
    "INSERT INTO store_settings(setting_key, setting_value) VALUES('_luxury_gastronomy_seed_v1', '1') ON DUPLICATE KEY UPDATE setting_value='1'",
  );
  await _ensureEuroCurrencyMigration(db);
}

Future<void> _ensureEuroCurrencyMigration(Db db) async {
  final done = await db.q(
    "SELECT setting_value FROM store_settings WHERE setting_key = '_currency_eur_migrated_v1' LIMIT 1",
  );
  final alreadyMigratedV1 =
      done.isNotEmpty && '${done.first['setting_value'] ?? ''}' == '1';

  if (!alreadyMigratedV1) {
    // 1. Chuẩn hóa mức giá Euro thực tế tại Đức cho bộ thực đơn Signature (1 EUR ≈ 27.000 VND)
    const eurByCode = <String, List<double>>{
      'SIG-001': <double>[15.50, 6.10],
      'SIG-002': <double>[17.90, 7.20],
      'SIG-003': <double>[10.90, 3.90],
      'SIG-004': <double>[53.90, 23.70],
      'SIG-005': <double>[25.20, 9.60],
      'SIG-006': <double>[32.90, 12.80],
      'SIG-007': <double>[46.50, 19.30],
      'SIG-008': <double>[28.20, 11.50],
      'SIG-009': <double>[9.80, 3.20],
      'SIG-010': <double>[8.70, 2.80],
      'SIG-011': <double>[10.50, 3.00],
      'SIG-012': <double>[14.50, 5.20],
    };
    for (final e in eurByCode.entries) {
      await db.exec(
        'UPDATE products SET price = ?, cost_price = ? WHERE product_code = ? AND price >= 500',
        <Object?>[e.value[0], e.value[1], e.key],
      );
    }

    // Các sản phẩm tự thêm đang lưu theo mệnh giá VND (>= 500)
    await db.exec(
      '''UPDATE products
         SET price = CASE
               WHEN price <= 15000 THEN 1.50
               WHEN price <= 25000 THEN 2.50
               ELSE GREATEST(ROUND(price / 27000, 2), 1.00)
             END,
             cost_price = CASE
               WHEN cost_price <= 0 THEN 0
               WHEN cost_price <= 15000 THEN 1.10
               WHEN cost_price <= 25000 THEN 1.80
               ELSE GREATEST(ROUND(cost_price / 27000, 2), 0.50)
             END
         WHERE price >= 500''',
    );

    // 2. Gia vị, Mã giảm giá, Món đặt trước
    await db.exec(
      'UPDATE spices SET extra_price = GREATEST(ROUND(extra_price / 27000, 2), 0.50) WHERE extra_price >= 500',
    );
    await db.exec(
      '''UPDATE coupons
         SET discount_value = CASE
               WHEN discount_type = 'AMOUNT' AND discount_value >= 500
                 THEN GREATEST(ROUND(discount_value / 27000, 2), 1.00)
               ELSE discount_value
             END,
             min_order = CASE
               WHEN min_order >= 500 THEN ROUND(min_order / 27000, 2)
               ELSE min_order
             END''',
    );
    await db.exec(
      'UPDATE reservation_items SET unit_price = GREATEST(ROUND(unit_price / 27000, 2), 1.00) WHERE unit_price >= 500',
    );

    // 3. Chi tiết hóa đơn & Hóa đơn (lưu ý MySQL thực thi SET từ trái sang phải nên tách bước tính tổng!)
    await db.exec(
      '''UPDATE order_items
         SET unit_price = CASE
               WHEN unit_price <= 15000 THEN 1.50
               WHEN unit_price <= 25000 THEN 2.50
               ELSE GREATEST(ROUND(unit_price / 27000, 2), 0.50)
             END,
             discount_amount = ROUND(discount_amount / 27000, 2)
         WHERE unit_price >= 500 OR total_price >= 500''',
    );
    await db.exec(
      '''UPDATE order_items
         SET total_price = ROUND(
               ROUND(unit_price * quantity, 2) +
               ROUND(ROUND(unit_price * quantity, 2) * COALESCE(tax_percent, 0) / 100, 2),
               2
             )''',
    );
    await db.exec(
      '''UPDATE orders
         SET subtotal = ROUND(subtotal / 27000, 2),
             tax_amount = ROUND(tax_amount / 27000, 2),
             discount_amount = ROUND(discount_amount / 27000, 2)
         WHERE subtotal >= 500 OR total_amount >= 500''',
    );
    await db.exec(
      '''UPDATE orders
         SET total_amount = GREATEST(
               0,
               ROUND(subtotal + tax_amount - COALESCE(discount_amount, 0), 2)
             )''',
    );
    await db.exec(
      'UPDATE payments SET amount = ROUND(amount / 27000, 2) WHERE amount >= 500',
    );
    await db.exec(
      'UPDATE refunds SET amount = ROUND(amount / 27000, 2) WHERE amount >= 500',
    );
    await db.exec(
      '''UPDATE work_sessions
         SET opening_balance = CASE WHEN opening_balance >= 500 THEN ROUND(opening_balance / 27000, 2) ELSE opening_balance END,
             expected_closing_balance = CASE WHEN expected_closing_balance >= 500 THEN ROUND(expected_closing_balance / 27000, 2) ELSE expected_closing_balance END,
             actual_closing_balance = CASE WHEN actual_closing_balance >= 500 THEN ROUND(actual_closing_balance / 27000, 2) ELSE actual_closing_balance END''',
    );

    // 4. Đặt đơn vị tiền tệ cửa hàng sang EUR và đánh dấu hoàn tất migration v1
    await db.exec(
      '''INSERT INTO store_settings(setting_key, setting_value) VALUES('currency', 'EUR')
         ON DUPLICATE KEY UPDATE setting_value = 'EUR' ''',
    );
    await db.exec(
      '''INSERT INTO store_settings(setting_key, setting_value) VALUES('_currency_eur_migrated_v1', '1')
         ON DUPLICATE KEY UPDATE setting_value = '1' ''',
    );
  }

  await _ensureEuroOrdersRepairV2(db);
}

Future<void> _ensureEuroOrdersRepairV2(Db db) async {
  final done = await db.q(
    "SELECT setting_value FROM store_settings WHERE setting_key = '_currency_eur_orders_repaired_v2' LIMIT 1",
  );
  if (done.isNotEmpty && '${done.first['setting_value'] ?? ''}' == '1') {
    return;
  }

  // 1. Đồng bộ đơn giá chuẩn Euro từ danh mục món cho reservation_items & order_items
  await db.exec(
    '''UPDATE reservation_items ri
       JOIN products p ON p.product_id = ri.product_id
       SET ri.unit_price = p.price
       WHERE p.price > 0 AND p.price < 500''',
  );
  await db.exec(
    '''UPDATE order_items oi
       JOIN products p ON p.product_id = oi.product_id
       SET oi.unit_price = GREATEST(0.50, ROUND(p.price - COALESCE(oi.discount_amount, 0) / GREATEST(oi.quantity, 1), 2))
       WHERE p.price > 0 AND p.price < 500''',
  );

  // 2. Tính lại chính xác total_price của từng dòng món (gồm lineSubtotal + lineTax)
  await db.exec(
    '''UPDATE order_items
       SET total_price = ROUND(
             ROUND(unit_price * quantity, 2) +
             ROUND(ROUND(unit_price * quantity, 2) * COALESCE(tax_percent, 0) / 100, 2),
             2
           )''',
  );

  // 3. Dọn bỏ các hóa đơn COMPLETED rỗng 0 món (0,00 €) phát sinh khi giải phóng bàn trống chưa gọi món
  final emptyGhostRows = await db.q(
    '''SELECT o.order_id
       FROM orders o
       WHERE o.status = 'COMPLETED'
         AND o.total_amount <= 0
         AND NOT EXISTS (
           SELECT 1 FROM order_items oi WHERE oi.order_id = o.order_id
         )''',
  );
  for (final row in emptyGhostRows) {
    final oid = int.tryParse('${row['order_id'] ?? ''}');
    if (oid == null || oid <= 0) continue;
    await db.exec(
      'UPDATE reservations SET seated_order_id = NULL WHERE seated_order_id = ?',
      <Object?>[oid],
    );
    await db.exec(
      'DELETE FROM payments WHERE order_id = ? AND amount <= 0',
      <Object?>[oid],
    );
    await db.exec(
      'DELETE FROM orders WHERE order_id = ?',
      <Object?>[oid],
    );
  }

  // 4. Tính lại chính xác subtotal, tax_amount và total_amount cho toàn bộ đơn hàng có chi tiết món
  await db.exec(
    '''UPDATE orders o
       JOIN (
         SELECT order_id,
                COALESCE(SUM(ROUND(unit_price * quantity, 2)), 0) AS calc_sub,
                COALESCE(SUM(ROUND(ROUND(unit_price * quantity, 2) * COALESCE(tax_percent, 0) / 100, 2)), 0) AS calc_tax
         FROM order_items
         WHERE status <> 'CANCELLED'
         GROUP BY order_id
       ) agg ON agg.order_id = o.order_id
       SET o.subtotal = agg.calc_sub,
           o.tax_amount = agg.calc_tax,
           o.total_amount = GREATEST(
             0,
             ROUND(agg.calc_sub + agg.calc_tax - COALESCE(o.discount_amount, 0), 2)
           )''',
  );

  // 5. Đồng bộ lại số tiền thanh toán trong bảng payments khớp với total_amount của đơn hoàn tất
  await db.exec(
    '''UPDATE payments p
       JOIN orders o ON o.order_id = p.order_id
       SET p.amount = o.total_amount
       WHERE o.status IN ('COMPLETED', 'PAID')
         AND o.total_amount > 0
         AND (
           SELECT COUNT(*)
           FROM (SELECT payment_id, order_id FROM payments) p2
           WHERE p2.order_id = o.order_id
         ) = 1''',
  );

  await db.exec(
    '''INSERT INTO store_settings(setting_key, setting_value) VALUES('_currency_eur_orders_repaired_v2', '1')
       ON DUPLICATE KEY UPDATE setting_value = '1' ''',
  );
}

// ======================= TRUY VẤN CHI TIẾT ĐẶT BÀN =======================

Future<Map<String, dynamic>?> _loadReservationSnapshot(
  Db db,
  String idOrCode, {
  bool includeClientToken = false,
}) async {
  final asInt = int.tryParse(idOrCode);
  final rows = await db.q(
    '''SELECT r.*, r.reservation_id AS id,
              DATE_FORMAT(r.reservation_date, '%Y-%m-%d') AS reservation_date_str,
              TIME_FORMAT(r.reservation_time, '%H:%i') AS reservation_time_str,
              COALESCE(a.area_name, '') AS area_name,
              COALESCE(t.table_name, '') AS table_name,
              t.capacity AS table_capacity,
              COALESCE(o.order_code, '') AS seated_order_code
       FROM reservations r
       LEFT JOIN table_areas a ON a.area_id = r.area_id
       LEFT JOIN dining_tables t ON t.table_id = r.table_id
       LEFT JOIN orders o ON o.order_id = r.seated_order_id
       WHERE ${asInt != null ? 'r.reservation_id = ?' : 'r.reservation_code = ?'}
       LIMIT 1''',
    <Object?>[asInt ?? idOrCode],
  );
  if (rows.isEmpty) return null;

  final map = toJson(rows.first);
  map['reservation_date'] = map.remove('reservation_date_str') ?? map['reservation_date'];
  map['reservation_time'] = map.remove('reservation_time_str') ?? map['reservation_time'];
  if (!includeClientToken) {
    map.remove('client_token');
  }

  final items = await db.q(
    '''SELECT ri.*, p.image_url
       FROM reservation_items ri
       LEFT JOIN products p ON p.product_id = ri.product_id
       WHERE ri.reservation_id = ?
       ORDER BY ri.res_item_id ASC''',
    <Object?>[rows.first['reservation_id']],
  );
  map['items'] = items.map(toJson).toList();
  return map;
}

Future<Map<String, dynamic>> _computeReservationAvailability(
  Db db, {
  required String dateIso,
  required int partySize,
  int? preferredAreaId,
}) async {
  final allTables = await db.q(
    '''SELECT t.table_id, t.area_id, t.table_name, t.capacity, t.status,
              COALESCE(a.area_name, 'Khu vực chung') AS area_name,
              a.description AS area_description,
              a.ambiance_tag, a.image_url
       FROM dining_tables t
       LEFT JOIN table_areas a ON a.area_id = t.area_id AND a.deleted_at IS NULL
       WHERE t.deleted_at IS NULL AND t.status <> 'DISABLED'
       ORDER BY t.capacity ASC, t.table_id ASC''',
  );

  final existingReservations = await db.q(
    '''SELECT reservation_id, area_id, table_id, party_size,
              TIME_FORMAT(reservation_time, '%H:%i') AS hhmm,
              COALESCE(duration_minutes, 120) AS duration_minutes,
              status
       FROM reservations
       WHERE reservation_date = ?
         AND status IN ('PENDING', 'CONFIRMED', 'SEATED')''',
    <Object?>[dateIso],
  );

  final candidateSlots = <Map<String, String>>[
    <String, String>{'time': '11:00', 'period': 'LUNCH', 'label': 'Trưa'},
    <String, String>{'time': '11:30', 'period': 'LUNCH', 'label': 'Trưa'},
    <String, String>{'time': '12:00', 'period': 'LUNCH', 'label': 'Trưa'},
    <String, String>{'time': '12:30', 'period': 'LUNCH', 'label': 'Trưa'},
    <String, String>{'time': '13:00', 'period': 'LUNCH', 'label': 'Trưa'},
    <String, String>{'time': '13:30', 'period': 'LUNCH', 'label': 'Trưa'},
    <String, String>{'time': '17:30', 'period': 'SUNSET', 'label': 'Hoàng hôn'},
    <String, String>{'time': '18:00', 'period': 'SUNSET', 'label': 'Hoàng hôn'},
    <String, String>{'time': '18:30', 'period': 'DINNER', 'label': 'Tối'},
    <String, String>{'time': '19:00', 'period': 'DINNER', 'label': 'Tối'},
    <String, String>{'time': '19:30', 'period': 'DINNER', 'label': 'Tối'},
    <String, String>{'time': '20:00', 'period': 'DINNER', 'label': 'Tối'},
    <String, String>{'time': '20:30', 'period': 'DINNER', 'label': 'Tối'},
    <String, String>{'time': '21:00', 'period': 'DINNER', 'label': 'Tối'},
  ];

  final todayIso = DateTime.now().toIso8601String().substring(0, 10);
  final nowMinutes = DateTime.now().hour * 60 + DateTime.now().minute;

  // Tổng sức chứa & bàn phù hợp
  final filteredTables = preferredAreaId != null && preferredAreaId > 0
      ? allTables
          .where((t) => int.tryParse('${t['area_id'] ?? 0}') == preferredAreaId)
          .toList()
      : allTables;

  final totalSeatCapacity = filteredTables.fold<int>(
    0,
    (sum, t) => sum + (int.tryParse('${t['capacity'] ?? 4}') ?? 4),
  );

  final slotResults = <Map<String, Object>>[];
  for (final s in candidateSlots) {
    final slotMin = _parseHhMmToMinutes(s['time']!) ?? 0;
    final slotEnd = slotMin + 120;
    final isPastToday = dateIso == todayIso && slotMin <= (nowMinutes + 15);

    int bookedSeats = 0;
    final busyTableIds = <int>{};
    for (final r in existingReservations) {
      if (preferredAreaId != null &&
          preferredAreaId > 0 &&
          r['area_id'] != null &&
          int.tryParse('${r['area_id']}') != preferredAreaId) {
        continue;
      }
      final rStart = _parseHhMmToMinutes('${r['hhmm'] ?? '19:00'}') ?? 1140;
      final rDur = int.tryParse('${r['duration_minutes'] ?? 120}') ?? 120;
      final rEnd = rStart + rDur;
      final overlaps = slotMin < rEnd && rStart < slotEnd;
      if (overlaps) {
        bookedSeats += int.tryParse('${r['party_size'] ?? 2}') ?? 2;
        final tid = int.tryParse('${r['table_id'] ?? ''}');
        if (tid != null && tid > 0) busyTableIds.add(tid);
      }
    }

    // Nếu là khung giờ ngay hiện tại hôm nay, trừ thêm các bàn đang OCCUPIED trực tiếp tại quán
    if (dateIso == todayIso && (slotMin - nowMinutes).abs() < 90) {
      for (final t in filteredTables) {
        if ('${t['status']}'.toUpperCase() == 'OCCUPIED') {
          final tid = int.tryParse('${t['table_id'] ?? 0}') ?? 0;
          if (!busyTableIds.contains(tid)) {
            busyTableIds.add(tid);
            bookedSeats += int.tryParse('${t['capacity'] ?? 4}') ?? 4;
          }
        }
      }
    }

    final freeTables = filteredTables.where((t) {
      final tid = int.tryParse('${t['table_id'] ?? 0}') ?? 0;
      return !busyTableIds.contains(tid);
    }).toList();

    final remainingSeats = max(0, totalSeatCapacity - bookedSeats);
    final hasSingleTable = freeTables.any(
      (t) => (int.tryParse('${t['capacity'] ?? 4}') ?? 4) >= partySize,
    );
    final canAccommodate = !isPastToday &&
        freeTables.isNotEmpty &&
        (hasSingleTable || (partySize >= 6 && remainingSeats >= partySize));

    slotResults.add(<String, Object>{
      'time': s['time']!,
      'period': s['period']!,
      'period_label': s['label']!,
      'available': canAccommodate,
      'is_past': isPastToday,
      'remaining_tables': freeTables.length,
      'remaining_seats': remainingSeats,
    });
  }

  final areasRows = await db.q('''
    SELECT a.area_id AS id, a.area_id, a.area_name, a.description,
           a.ambiance_tag, a.image_url,
           COUNT(t.table_id) AS table_count,
           COALESCE(MAX(t.capacity), 0) AS max_table_capacity,
           COALESCE(SUM(t.capacity), 0) AS total_capacity
    FROM table_areas a
    LEFT JOIN dining_tables t
      ON t.area_id = a.area_id AND t.deleted_at IS NULL AND t.status <> 'DISABLED'
    WHERE a.deleted_at IS NULL
    GROUP BY a.area_id
    ORDER BY (a.ambiance_tag IS NOT NULL AND a.ambiance_tag <> '') DESC, a.area_id ASC''');

  return <String, dynamic>{
    'date': dateIso,
    'party_size': partySize,
    'preferred_area_id': preferredAreaId,
    'slots': slotResults,
    'areas': areasRows.map(toJson).toList(),
  };
}

// ======================= ĐĂNG KÝ ROUTES MỞ RỘNG =======================

void registerLuxuryRoutes(Router router, Db db) {
  // 1. Kênh WebSocket công khai đã lọc dữ liệu nhạy cảm cho Customer Website
  final publicWsHandler = webSocketHandler((WebSocketChannel ws) {
    _publicClients.add(ws);
    ws.stream.listen(
      (_) {},
      onDone: () => _publicClients.remove(ws),
      onError: (_) => _publicClients.remove(ws),
    );
  });
  router.get('/public/ws', (Request r) => publicWsHandler(r));

  // 2. GET /public/showcase — Tổng hợp dữ liệu Trang chủ Customer Website
  router.get('/public/showcase', (Request r) async {
    try {
      final settingsRows =
          await db.q('SELECT setting_key, setting_value FROM store_settings');
      final raw = <String, String>{
        for (final row in settingsRows)
          if (!'${row['setting_key']}'.startsWith('_'))
            '${row['setting_key']}': '${row['setting_value'] ?? ''}',
      };
      final isOpenRaw = (raw['is_open'] ?? '1').trim().toLowerCase();
      final isOpen =
          isOpenRaw != '0' && isOpenRaw != 'false' && isOpenRaw != 'closed';

      final tableStats = await db.q('''
        SELECT COUNT(*) AS total_tables,
               COALESCE(SUM(CASE WHEN status = 'AVAILABLE' THEN 1 ELSE 0 END), 0) AS available_tables
        FROM dining_tables
        WHERE deleted_at IS NULL AND status <> 'DISABLED' ''');

      final areas = await db.q('''
        SELECT a.area_id AS id, a.area_id, a.area_name, a.description,
               a.ambiance_tag, a.image_url,
               COUNT(t.table_id) AS table_count,
               COALESCE(SUM(CASE WHEN t.status = 'AVAILABLE' THEN 1 ELSE 0 END), 0) AS available_count,
               COALESCE(MAX(t.capacity), 4) AS max_capacity
        FROM table_areas a
        LEFT JOIN dining_tables t
          ON t.area_id = a.area_id AND t.deleted_at IS NULL AND t.status <> 'DISABLED'
        WHERE a.deleted_at IS NULL
        GROUP BY a.area_id
        ORDER BY a.area_id ASC''');

      final featuredProducts = await db.q('''
        SELECT p.product_id AS id, p.product_id, p.category_id,
               COALESCE(c.category_name, 'Tuyệt tác') AS category_name,
               COALESCE(c.food_type, 'FOOD') AS food_type,
               p.product_name, p.product_code,
               COALESCE(p.description, '') AS description,
               p.price, p.image_url, p.is_featured, p.chef_recommended,
               p.dietary_tags, COALESCE(p.prep_time_minutes, 15) AS prep_time_minutes,
               GREATEST(0, p.stock_quantity - COALESCE((SELECT SUM(oi.quantity) FROM order_items oi JOIN orders o ON o.order_id = oi.order_id WHERE oi.product_id = p.product_id AND o.status NOT IN ('COMPLETED', 'CANCELLED') AND oi.status <> 'CANCELLED'), 0)) AS stock_quantity
        FROM products p
        LEFT JOIN categories c ON c.category_id = p.category_id
        WHERE p.deleted_at IS NULL
          AND COALESCE(p.is_available, TRUE) = TRUE
          AND (p.category_id IS NULL OR (c.deleted_at IS NULL AND COALESCE(c.is_active, TRUE) = TRUE))
        ORDER BY COALESCE(p.is_featured, FALSE) DESC,
                 COALESCE(p.chef_recommended, FALSE) DESC,
                 p.price DESC
        LIMIT 8''');

      final hhState = await _evaluateHappyHours(db);
      final activeHh = hhState['active'] as Map<String, dynamic>?;
      final hhPct = activeHh == null
          ? 0.0
          : (double.tryParse('${activeHh['discount_percent'] ?? 0}') ?? 0.0);

      final mappedFeatured = featuredProducts.map((row) {
        final item = toJson(row);
        final pid = int.tryParse('${item['product_id'] ?? 0}') ?? 0;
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

      final reviews = await db.q('''
        SELECT review_id AS id, review_id, author_name, author_title,
               rating, content, dish_name, created_at
        FROM customer_reviews
        WHERE deleted_at IS NULL AND COALESCE(is_approved, TRUE) = TRUE
        ORDER BY COALESCE(is_featured, FALSE) DESC, review_id DESC
        LIMIT 8''');

      final events = await db.q('''
        SELECT event_id AS id, event_id, title, subtitle, description,
               image_url, badge_label, event_date_label, cta_text, cta_link
        FROM culinary_events
        WHERE deleted_at IS NULL AND COALESCE(is_active, TRUE) = TRUE
        ORDER BY event_id ASC
        LIMIT 6''');

      final coupons = await db.q('''
        SELECT coupon_id AS id, code, discount_type, discount_value,
               COALESCE(min_order, 0) AS min_order, end_date
        FROM coupons
        WHERE deleted_at IS NULL
          AND COALESCE(is_active, TRUE) = TRUE
          AND (start_date IS NULL OR start_date <= CURDATE())
          AND (end_date IS NULL OR end_date >= CURDATE())
          AND (COALESCE(max_uses, 0) <= 0 OR COALESCE(used_count, 0) < max_uses)
        ORDER BY coupon_id DESC
        LIMIT 4''');

      return js(200, <String, Object?>{
        'store': <String, Object?>{
          'store_name': (raw['store_name'] ?? '').trim().isEmpty
              ? "L'Âme & Lửa"
              : raw['store_name']!.trim(),
          'tagline': raw['tagline'] ??
              'Nghệ Thuật Ẩm Thực Lửa Than & Di Sản Đương Đại',
          'address': raw['address'] ?? '',
          'phone': raw['phone'] ?? '',
          'hotline': raw['phone'] ?? '',
          'email': raw['email'] ?? '',
          'opening_hours': raw['opening_hours'] ??
              'Trưa 11:00 – 14:30  •  Tối 17:30 – 23:00',
          'currency': (raw['currency'] ?? 'EUR').toUpperCase(),
          'is_open': isOpen,
          'total_tables':
              int.tryParse('${tableStats.first['total_tables'] ?? 0}') ?? 0,
          'available_tables':
              int.tryParse('${tableStats.first['available_tables'] ?? 0}') ?? 0,
        },
        'areas': areas.map(toJson).toList(),
        'featured_products': mappedFeatured,
        'reviews': reviews.map(toJson).toList(),
        'events': events.map(toJson).toList(),
        'coupons': coupons.map(toJson).toList(),
        'active_happy_hour': activeHh,
        'today_happy_hours': hhState['today_list'],
      });
    } catch (e) {
      print('Public showcase error: $e');
      return js(500, <String, String>{
        'error': 'Không tải được dữ liệu trang chủ nhà hàng',
      });
    }
  });

  // 3. GET /public/products/<id> — Chi tiết món ăn + gợi ý kết hợp
  router.get('/public/products/<id>', (Request r, String id) async {
    final pid = int.tryParse(id);
    if (pid == null || pid <= 0) {
      return js(400, <String, String>{'error': 'Mã món ăn không hợp lệ'});
    }
    try {
      final rows = await db.q(
        '''SELECT p.product_id AS id, p.product_id, p.category_id,
                  c.parent_id AS parent_category_id,
                  COALESCE(c.category_name, 'Tuyệt tác') AS category_name,
                  COALESCE(c.food_type, 'FOOD') AS food_type,
                  p.product_name, p.product_code,
                  COALESCE(p.description, '') AS description,
                  p.price, p.image_url, p.is_available,
                  p.is_featured, p.chef_recommended, p.dietary_tags,
                  COALESCE(p.prep_time_minutes, 15) AS prep_time_minutes,
                  GREATEST(0, p.stock_quantity - COALESCE((SELECT SUM(oi.quantity) FROM order_items oi JOIN orders o ON o.order_id = oi.order_id WHERE oi.product_id = p.product_id AND o.status NOT IN ('COMPLETED', 'CANCELLED') AND oi.status <> 'CANCELLED'), 0)) AS stock_quantity,
                  COALESCE(t.tax_percent, pt.tax_percent, 0) AS tax_percent
           FROM products p
           LEFT JOIN categories c ON c.category_id = p.category_id
           LEFT JOIN categories pc ON pc.category_id = c.parent_id
           LEFT JOIN tax_rates t ON t.tax_rate_id = c.tax_rate_id AND t.deleted_at IS NULL
           LEFT JOIN tax_rates pt ON pt.tax_rate_id = pc.tax_rate_id AND pt.deleted_at IS NULL
           WHERE p.product_id = ? AND p.deleted_at IS NULL
           LIMIT 1''',
        <Object?>[pid],
      );
      if (rows.isEmpty) {
        return js(404, <String, String>{'error': 'Không tìm thấy món ăn'});
      }

      final item = toJson(rows.first);
      final hhState = await _evaluateHappyHours(db);
      final activeHh = hhState['active'] as Map<String, dynamic>?;
      final hhPct = activeHh == null
          ? 0.0
          : (double.tryParse('${activeHh['discount_percent'] ?? 0}') ?? 0.0);
      final basePrice = double.tryParse('${item['price'] ?? 0}') ?? 0.0;
      item['original_price'] = basePrice;
      if (hhPct > 0 && _happyHourAppliesToProduct(activeHh, pid)) {
        item['price'] = _roundMoney(
          basePrice * (1.0 - hhPct.clamp(0.0, 100.0) / 100.0),
        );
        item['happy_hour_percent'] = hhPct;
        item['happy_hour_name'] = '${activeHh!['name']}';
      }

      final extraImages = await db.q(
        'SELECT url, sort_order FROM product_images WHERE product_id = ? ORDER BY sort_order ASC',
        <Object?>[pid],
      );
      item['gallery'] = <String>[
        if ('${item['image_url'] ?? ''}'.trim().isNotEmpty)
          '${item['image_url']}',
        ...extraImages.map((img) => '${img['url']}'),
      ];

      final foodType = '${item['food_type'] ?? 'FOOD'}'.toUpperCase();
      final catId = item['category_id'];
      final parentCatId = item['parent_category_id'];
      final notes = await db.q(
        '''SELECT note_id AS id, content, apply_to, category_id
           FROM item_notes
           WHERE deleted_at IS NULL AND COALESCE(is_active, TRUE) = TRUE
             AND (apply_to = 'ALL'
                  OR apply_to = ?
                  OR (category_id IS NOT NULL AND (category_id = ? OR category_id = ?)))
           ORDER BY note_id ASC''',
        <Object?>[foodType, catId, parentCatId],
      );
      item['applicable_notes'] = notes.map(toJson).toList();

      final pairings = await db.q(
        '''SELECT p.product_id AS id, p.product_id, p.product_name,
                  p.price, p.image_url, COALESCE(c.category_name, '') AS category_name
           FROM products p
           LEFT JOIN categories c ON c.category_id = p.category_id
           WHERE p.deleted_at IS NULL
             AND COALESCE(p.is_available, TRUE) = TRUE
             AND p.product_id <> ?
           ORDER BY (p.category_id = ?) DESC, COALESCE(p.chef_recommended, FALSE) DESC, p.product_id ASC
           LIMIT 3''',
        <Object?>[pid, catId],
      );
      item['pairings'] = pairings.map(toJson).toList();

      return js(200, item);
    } catch (e) {
      print('Get public product detail error: $e');
      return js(500, <String, String>{'error': 'Không tải được chi tiết món'});
    }
  });

  // 4. GET /public/reviews & GET /public/events
  router.get('/public/reviews', (Request r) async {
    final rows = await db.q('''
      SELECT review_id AS id, review_id, author_name, author_title,
             rating, content, dish_name, created_at
      FROM customer_reviews
      WHERE deleted_at IS NULL AND COALESCE(is_approved, TRUE) = TRUE
      ORDER BY COALESCE(is_featured, FALSE) DESC, review_id DESC
      LIMIT 20''');
    return js(200, rows.map(toJson).toList());
  });

  router.get('/public/events', (Request r) async {
    final rows = await db.q('''
      SELECT event_id AS id, event_id, title, subtitle, description,
             image_url, badge_label, event_date_label, cta_text, cta_link
      FROM culinary_events
      WHERE deleted_at IS NULL AND COALESCE(is_active, TRUE) = TRUE
      ORDER BY event_id ASC
      LIMIT 20''');
    return js(200, rows.map(toJson).toList());
  });

  // 5. GET /public/reservations/availability
  router.get('/public/reservations/availability', (Request r) async {
    try {
      final params = r.url.queryParameters;
      final todayIso = DateTime.now().toIso8601String().substring(0, 10);
      final rawDate = (params['date'] ?? todayIso).trim();
      final dateIso = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(rawDate)
          ? rawDate
          : todayIso;
      final partySize =
          (int.tryParse(params['party_size'] ?? '2') ?? 2).clamp(1, 30);
      final areaId = int.tryParse(params['area_id'] ?? '');

      final availability = await _computeReservationAvailability(
        db,
        dateIso: dateIso,
        partySize: partySize,
        preferredAreaId: areaId,
      );
      return js(200, availability);
    } catch (e) {
      print('Reservation availability error: $e');
      return js(500, <String, String>{
        'error': 'Không kiểm tra được khung giờ trống lúc này',
      });
    }
  });

  // 6. POST /public/reservations — Đặt bàn trực tuyến từ Customer Website
  router.post('/public/reservations', (Request r) async {
    final clientIp = _clientIpOf(r);
    if (_isRateLimited(
      'public_reservations:$clientIp',
      maxAttempts: 15,
      window: const Duration(seconds: 60),
    )) {
      return js(429, <String, String>{
        'error':
            'Bạn đang gửi yêu cầu quá nhanh. Vui lòng đợi ít giây rồi thử lại.',
      });
    }

    Map<String, dynamic> body;
    try {
      body = await readJson(r);
    } on FormatException {
      return js(400, <String, String>{
        'error': 'Dữ liệu đặt bàn không đúng định dạng JSON',
      });
    }

    try {
      final guestName = '${body['guest_name'] ?? ''}'.trim();
      final guestPhone = '${body['guest_phone'] ?? ''}'.trim();
      final guestEmail = '${body['guest_email'] ?? ''}'.trim();
      final reservationDate = '${body['reservation_date'] ?? ''}'.trim();
      final reservationTime = '${body['reservation_time'] ?? ''}'.trim();
      final partySize = int.tryParse('${body['party_size'] ?? ''}') ?? 0;
      final areaId = int.tryParse('${body['area_id'] ?? ''}');
      final occasion = '${body['occasion'] ?? ''}'.trim();
      final dietaryNotes = '${body['dietary_notes'] ?? ''}'.trim();
      final specialRequests = '${body['special_requests'] ?? ''}'.trim();

      if (guestName.length < 2 || guestName.length > 150) {
        return js(400, <String, String>{
          'error': 'Vui lòng nhập họ tên người đặt bàn (2–150 ký tự)',
        });
      }
      if (!RegExp(r'^\+?[0-9() .-]{8,20}$').hasMatch(guestPhone)) {
        return js(400, <String, String>{
          'error': 'Số điện thoại liên hệ chưa hợp lệ (8–20 chữ số)',
        });
      }
      if (guestEmail.isNotEmpty &&
          (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(guestEmail) ||
              guestEmail.length > 150)) {
        return js(400, <String, String>{
          'error': 'Địa chỉ Email chưa đúng định dạng',
        });
      }
      if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(reservationDate)) {
        return js(400, <String, String>{
          'error': 'Ngày đặt bàn phải có định dạng YYYY-MM-DD',
        });
      }
      final todayIso = DateTime.now().toIso8601String().substring(0, 10);
      if (reservationDate.compareTo(todayIso) < 0) {
        return js(400, <String, String>{
          'error': 'Không thể đặt bàn cho ngày trong quá khứ',
        });
      }
      final timeMin = _parseHhMmToMinutes(reservationTime);
      if (timeMin == null || timeMin < 10 * 60 || timeMin > 22 * 60 + 30) {
        return js(400, <String, String>{
          'error': 'Khung giờ phục vụ đặt bàn từ 10:30 đến 22:30',
        });
      }
      if (partySize < 1 || partySize > 30) {
        return js(400, <String, String>{
          'error':
              'Số lượng khách trực tuyến từ 1–30 người (tiệc lớn hơn vui lòng gửi yêu cầu Liên hệ VIP)',
        });
      }
      if (specialRequests.length > 800 ||
          occasion.length > 100 ||
          dietaryNotes.length > 255) {
        return js(400, <String, String>{
          'error': 'Ghi chú yêu cầu vượt quá độ dài cho phép',
        });
      }

      // Kiểm tra danh sách món đặt trước (tùy chọn)
      final rawItems = body['items'];
      if (rawItems != null && rawItems is! List) {
        return js(400, <String, String>{
          'error': 'Danh sách món đặt trước không hợp lệ',
        });
      }
      final itemsList = (rawItems as List?) ?? const <dynamic>[];
      final preparedPreorders = <Map<String, dynamic>>[];
      if (itemsList.isNotEmpty) {
        for (var i = 0; i < itemsList.length; i++) {
          final raw = itemsList[i];
          if (raw is! Map) continue;
          final pid = int.tryParse('${raw['product_id'] ?? ''}');
          final qty = double.tryParse('${raw['quantity'] ?? ''}');
          final note = '${raw['note'] ?? ''}'.trim();
          if (pid == null || pid <= 0 || qty == null || qty <= 0) continue;
          final pRows = await db.q(
            'SELECT product_id, product_name, price FROM products WHERE product_id = ? AND deleted_at IS NULL AND COALESCE(is_available, TRUE) = TRUE LIMIT 1',
            <Object?>[pid],
          );
          if (pRows.isEmpty) {
            return js(400, <String, String>{
              'error': 'Món đặt trước ID #$pid hiện không còn phục vụ',
            });
          }
          preparedPreorders.add(<String, dynamic>{
            'product_id': pid,
            'product_name': '${pRows.first['product_name']}',
            'quantity': _roundMoney(qty),
            'unit_price':
                _roundMoney(double.tryParse('${pRows.first['price']}') ?? 0),
            'note': note.length > 250 ? note.substring(0, 250) : note,
          });
        }
      }

      // Kiểm tra tình trạng còn chỗ cho khung giờ đã chọn
      final availability = await _computeReservationAvailability(
        db,
        dateIso: reservationDate,
        partySize: partySize,
        preferredAreaId: areaId,
      );
      final normalizedHhMm =
          '${(timeMin ~/ 60).toString().padLeft(2, '0')}:${(timeMin % 60).toString().padLeft(2, '0')}';
      final slots = (availability['slots'] as List).cast<Map<String, Object>>();
      final matchedSlot = slots.where((s) => s['time'] == normalizedHhMm);
      if (matchedSlot.isNotEmpty && matchedSlot.first['available'] == false) {
        final isPast = matchedSlot.first['is_past'] == true;
        return js(409, <String, String>{
          'error': isPast
              ? 'Khung giờ $normalizedHhMm hôm nay đã qua. Vui lòng chọn khung giờ muộn hơn.'
              : 'Khung giờ $normalizedHhMm đã kín chỗ cho $partySize khách ở khu vực này. Vui lòng chọn khung giờ hoặc khu vực khác.',
        });
      }

      final rawClientToken =
          '${body['client_token'] ?? r.headers['x-client-token'] ?? ''}'.trim();
      final clientToken =
          RegExp(r'^[A-Za-z0-9_-]{8,100}$').hasMatch(rawClientToken)
              ? rawClientToken
              : 'ct_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(900000) + 100000}';

      final reservationCode = await _generateReservationCode(db);

      final createdResId = await db.transaction((DbTx tx) async {
        int? customerId;
        final existingCust = await tx.q(
          'SELECT customer_id FROM customers WHERE phone = ? LIMIT 1',
          <Object?>[guestPhone],
        );
        if (existingCust.isNotEmpty) {
          customerId = int.parse('${existingCust.first['customer_id']}');
          if (guestEmail.isNotEmpty) {
            await tx.exec(
              'UPDATE customers SET full_name = ?, email = COALESCE(NULLIF(?, \'\'), email) WHERE customer_id = ?',
              <Object?>[guestName, guestEmail, customerId],
            );
          }
        } else {
          customerId = await tx.exec(
            'INSERT INTO customers(full_name, phone, email) VALUES(?, ?, ?)',
            <Object?>[
              guestName,
              guestPhone,
              guestEmail.isEmpty ? null : guestEmail,
            ],
          );
        }

        int? validAreaId;
        if (areaId != null && areaId > 0) {
          final areaRows = await tx.q(
            'SELECT area_id FROM table_areas WHERE area_id = ? AND deleted_at IS NULL LIMIT 1',
            <Object?>[areaId],
          );
          if (areaRows.isNotEmpty) validAreaId = areaId;
        }

        final resId = await tx.exec(
          '''INSERT INTO reservations(
               reservation_code, customer_id, guest_name, guest_phone, guest_email,
               party_size, reservation_date, reservation_time, duration_minutes,
               area_id, occasion, dietary_notes, special_requests, status, client_token
             ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, 120, ?, ?, ?, ?, 'PENDING', ?)''',
          <Object?>[
            reservationCode,
            customerId,
            guestName,
            guestPhone,
            guestEmail.isEmpty ? null : guestEmail,
            partySize,
            reservationDate,
            '$normalizedHhMm:00',
            validAreaId,
            occasion.isEmpty ? null : occasion,
            dietaryNotes.isEmpty ? null : dietaryNotes,
            specialRequests.isEmpty ? null : specialRequests,
            clientToken,
          ],
        );
        if (resId == null) {
          throw Exception('Không tạo được bản ghi đặt bàn');
        }

        for (final item in preparedPreorders) {
          await tx.exec(
            '''INSERT INTO reservation_items(
                 reservation_id, product_id, product_name, quantity, unit_price, note
               ) VALUES(?, ?, ?, ?, ?, ?)''',
            <Object?>[
              resId,
              item['product_id'],
              item['product_name'],
              item['quantity'],
              item['unit_price'],
              '${item['note']}'.isEmpty ? null : item['note'],
            ],
          );
        }
        return resId;
      });

      notifyPos('NEW_RESERVATION', <String, dynamic>{
        'reservation_id': createdResId,
        'reservation_code': reservationCode,
        'guest_name': guestName,
        'party_size': partySize,
        'reservation_date': reservationDate,
        'reservation_time': normalizedHhMm,
      });
      notifyPublic('RESERVATION_CREATED', <String, dynamic>{
        'reservation_date': reservationDate,
      });

      final snapshot = await _loadReservationSnapshot(db, '$createdResId');
      return js(201, <String, Object?>{
        'id': createdResId,
        'reservation_id': createdResId,
        'reservation_code': reservationCode,
        'client_token': clientToken,
        'message':
            'Yêu cầu đặt bàn của Quý khách đã được ghi nhận. Bộ phận Lễ tân sẽ xác nhận bàn ngay tức thì.',
        'reservation': snapshot,
      });
    } catch (e) {
      print('Create public reservation error: $e');
      return js(500, <String, String>{
        'error': 'Không thể hoàn tất đặt bàn lúc này. Vui lòng thử lại.',
      });
    }
  });

  // 7. GET /public/reservations/<code> — Tra cứu phiếu đặt bàn bảo mật
  router.get('/public/reservations/<code>', (Request r, String code) async {
    final cleanCode = code.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9_-]{3,40}$').hasMatch(cleanCode)) {
      return js(400, <String, String>{'error': 'Mã đặt bàn không hợp lệ'});
    }
    try {
      await _reconcileCompletedSeatedReservations(db);
      final snap = await _loadReservationSnapshot(
        db,
        cleanCode,
        includeClientToken: true,
      );
      if (snap == null) {
        return js(404, <String, String>{
          'error': 'Không tìm thấy lịch đặt bàn với mã $cleanCode',
        });
      }
      final storedToken = '${snap.remove('client_token') ?? ''}'.trim();
      final staffUser = await _resolveActiveUser(r, db);
      if (staffUser == null) {
        final reqToken =
            '${r.url.queryParameters['client_token'] ?? r.headers['x-client-token'] ?? ''}'
                .trim();
        final reqPhone = _normalizeDigits(
          '${r.url.queryParameters['phone'] ?? ''}',
        );
        final storedPhone = _normalizeDigits('${snap['guest_phone'] ?? ''}');
        final tokenOk =
            reqToken.isNotEmpty && storedToken.isNotEmpty && reqToken == storedToken;
        final phoneOk = reqPhone.length >= 8 &&
            storedPhone.isNotEmpty &&
            (storedPhone == reqPhone || storedPhone.endsWith(reqPhone));
        if (!tokenOk && !phoneOk) {
          return js(403, <String, String>{
            'error':
                'Vui lòng nhập kèm số điện thoại đã đăng ký để tra cứu mã đặt bàn này.',
          });
        }
      }
      return js(200, snap);
    } catch (e) {
      print('Get public reservation error: $e');
      return js(500, <String, String>{
        'error': 'Không tải được thông tin đặt bàn',
      });
    }
  });

  // 8. POST /public/reservations/<code>/cancel — Khách chủ động hủy lịch đặt
  router.post('/public/reservations/<code>/cancel', (
    Request r,
    String code,
  ) async {
    final cleanCode = code.trim().toUpperCase();
    try {
      final body = await readJson(r);
      final snap = await _loadReservationSnapshot(
        db,
        cleanCode,
        includeClientToken: true,
      );
      if (snap == null) {
        return js(404, <String, String>{'error': 'Không tìm thấy mã đặt bàn'});
      }
      final storedToken = '${snap['client_token'] ?? ''}'.trim();
      final reqToken =
          '${body['client_token'] ?? r.headers['x-client-token'] ?? ''}'.trim();
      final reqPhone = _normalizeDigits('${body['phone'] ?? ''}');
      final storedPhone = _normalizeDigits('${snap['guest_phone'] ?? ''}');

      final tokenOk =
          reqToken.isNotEmpty && storedToken.isNotEmpty && reqToken == storedToken;
      final phoneOk = reqPhone.length >= 8 && storedPhone == reqPhone;
      if (!tokenOk && !phoneOk) {
        return js(403, <String, String>{
          'error': 'Không xác thực được quyền hủy lịch đặt bàn này',
        });
      }

      final curStatus = '${snap['status'] ?? ''}'.toUpperCase();
      if (curStatus != 'PENDING' && curStatus != 'CONFIRMED') {
        return js(400, <String, String>{
          'error': 'Lịch đặt bàn ở trạng thái $curStatus không thể hủy trực tuyến',
        });
      }

      final resId = int.parse('${snap['reservation_id']}');
      final tableId = int.tryParse('${snap['table_id'] ?? ''}');
      await db.transaction((DbTx tx) async {
        await tx.exec(
          "UPDATE reservations SET status = 'CANCELLED' WHERE reservation_id = ?",
          <Object?>[resId],
        );
        if (tableId != null && tableId > 0) {
          await tx.exec(
            "UPDATE dining_tables SET status = 'AVAILABLE' WHERE table_id = ? AND status = 'RESERVED'",
            <Object?>[tableId],
          );
        }
      });

      notifyPos('RESERVATION_UPDATED', <String, dynamic>{
        'reservation_id': resId,
        'reservation_code': cleanCode,
        'status': 'CANCELLED',
      });
      notifyPublic('RESERVATION_STATUS_CHANGED', <String, dynamic>{
        'reservation_code': cleanCode,
        'status': 'CANCELLED',
      });

      final updated = await _loadReservationSnapshot(db, '$resId');
      return js(200, <String, Object?>{
        'message': 'Đã hủy lịch đặt bàn thành công',
        'reservation': updated,
      });
    } on FormatException {
      return js(400, <String, String>{'error': 'JSON không hợp lệ'});
    } catch (e) {
      return js(500, <String, String>{'error': 'Không thể hủy đặt bàn: $e'});
    }
  });

  // 9. POST /public/contacts — Form liên hệ / Đặt tiệc VIP
  router.post('/public/contacts', (Request r) async {
    final clientIp = _clientIpOf(r);
    if (_isRateLimited(
      'public_contacts:$clientIp',
      maxAttempts: 10,
      window: const Duration(seconds: 60),
    )) {
      return js(429, <String, String>{
        'error': 'Bạn gửi liên hệ quá nhanh. Vui lòng thử lại sau ít phút.',
      });
    }

    Map<String, dynamic> body;
    try {
      body = await readJson(r);
    } on FormatException {
      return js(400, <String, String>{'error': 'Dữ liệu JSON không hợp lệ'});
    }

    final fullName = '${body['full_name'] ?? ''}'.trim();
    final phone = '${body['phone'] ?? ''}'.trim();
    final email = '${body['email'] ?? ''}'.trim();
    final subject = '${body['subject'] ?? ''}'.trim();
    final message = '${body['message'] ?? ''}'.trim();

    if (fullName.length < 2 || fullName.length > 150) {
      return js(400, <String, String>{
        'error': 'Vui lòng nhập họ và tên (2–150 ký tự)',
      });
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ||
        email.length > 150) {
      return js(400, <String, String>{
        'error': 'Vui lòng nhập địa chỉ Email hợp lệ',
      });
    }
    if (phone.isNotEmpty &&
        !RegExp(r'^\+?[0-9() .-]{8,20}$').hasMatch(phone)) {
      return js(400, <String, String>{
        'error': 'Số điện thoại chưa đúng định dạng',
      });
    }
    if (message.length < 10 || message.length > 2000) {
      return js(400, <String, String>{
        'error': 'Nội dung tin nhắn cần từ 10 đến 2.000 ký tự',
      });
    }

    final msgId = await db.exec(
      '''INSERT INTO contact_messages(full_name, phone, email, subject, message, status)
         VALUES(?, ?, ?, ?, ?, 'NEW')''',
      <Object?>[
        fullName,
        phone.isEmpty ? null : phone,
        email,
        subject.isEmpty ? 'Liên hệ từ Website' : subject,
        message,
      ],
    );

    notifyPos('NEW_CONTACT', <String, dynamic>{
      'message_id': msgId,
      'full_name': fullName,
      'subject': subject,
    });

    return js(201, <String, Object?>{
      'id': msgId,
      'message':
          "Cảm ơn $fullName! Bộ phận Chăm sóc Thực khách L'Âme & Lửa đã nhận được thông điệp và sẽ phản hồi trong thời gian sớm nhất.",
    });
  });

  // ======================= ADMIN ENDPOINTS: RESERVATIONS -> POS =======================

  router.get('/reservations', (Request r) async {
    if (!await canRead(r, db, 'reservations')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền xem danh sách đặt bàn',
      });
    }
    await _reconcileCompletedSeatedReservations(db);
    final params = r.url.queryParameters;
    final date = (params['date'] ?? '').trim();
    final status = (params['status'] ?? '').trim().toUpperCase();
    final areaIdParam = int.tryParse((params['area_id'] ?? '').trim());
    final q = (params['q'] ?? '').trim();

    final where = <String>[];
    final args = <Object?>[];
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
      where.add('r.reservation_date = ?');
      args.add(date);
    }
    if (status.isNotEmpty && status != 'ALL') {
      where.add('r.status = ?');
      args.add(status);
    }
    if (areaIdParam != null && areaIdParam > 0) {
      where.add('r.area_id = ?');
      args.add(areaIdParam);
    }
    if (q.isNotEmpty) {
      where.add(
        '(r.reservation_code LIKE ? OR r.guest_name LIKE ? OR r.guest_phone LIKE ?)',
      );
      args.addAll(<Object?>['%$q%', '%$q%', '%$q%']);
    }

    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.q(
      '''SELECT r.*, r.reservation_id AS id,
                DATE_FORMAT(r.reservation_date, '%Y-%m-%d') AS reservation_date_str,
                TIME_FORMAT(r.reservation_time, '%H:%i') AS reservation_time_str,
                COALESCE(a.area_name, '') AS area_name,
                COALESCE(t.table_name, '') AS table_name,
                COALESCE(o.order_code, '') AS seated_order_code
         FROM reservations r
         LEFT JOIN table_areas a ON a.area_id = r.area_id
         LEFT JOIN dining_tables t ON t.table_id = r.table_id
         LEFT JOIN orders o ON o.order_id = r.seated_order_id
         $whereSql
         ORDER BY r.reservation_date DESC, r.reservation_time ASC, r.reservation_id DESC
         LIMIT 300''',
      args,
    );

    final resIds =
        rows.map((row) => int.parse('${row['reservation_id']}')).toList();
    final itemsByRes = <int, List<Map<String, dynamic>>>{};
    if (resIds.isNotEmpty) {
      final ph = resIds.map((_) => '?').join(',');
      final itemRows = await db.q(
        'SELECT * FROM reservation_items WHERE reservation_id IN ($ph) ORDER BY res_item_id ASC',
        resIds,
      );
      for (final ir in itemRows) {
        final rid = int.parse('${ir['reservation_id']}');
        itemsByRes.putIfAbsent(rid, () => <Map<String, dynamic>>[]).add(toJson(ir));
      }
    }

    final list = rows.map((row) {
      final m = toJson(row);
      final rid = int.parse('${row['reservation_id']}');
      m['reservation_date'] =
          m.remove('reservation_date_str') ?? m['reservation_date'];
      m['reservation_time'] =
          m.remove('reservation_time_str') ?? m['reservation_time'];
      m.remove('client_token');
      m['items'] = itemsByRes[rid] ?? const <Map<String, dynamic>>[];
      return m;
    }).toList();

    final summaryRows = await db.q('''
      SELECT
        COALESCE(SUM(CASE WHEN status = 'PENDING' THEN 1 ELSE 0 END), 0) AS pending,
        COALESCE(SUM(CASE WHEN status = 'CONFIRMED' THEN 1 ELSE 0 END), 0) AS confirmed,
        COALESCE(SUM(CASE WHEN status = 'SEATED' THEN 1 ELSE 0 END), 0) AS seated,
        COALESCE(SUM(CASE WHEN reservation_date = CURDATE() AND status NOT IN ('CANCELLED','NO_SHOW') THEN 1 ELSE 0 END), 0) AS today_active
      FROM reservations''');

    return js(200, <String, Object?>{
      'reservations': list,
      'summary': toJson(summaryRows.first),
    });
  });

  router.post('/reservations', (Request r) async {
    if (!await canWrite(r, db, 'reservations')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền tạo lịch đặt bàn',
      });
    }
    try {
      final body = await readJson(r);
      final guestName = '${body['guest_name'] ?? ''}'.trim();
      final guestPhone = '${body['guest_phone'] ?? ''}'.trim();
      final guestEmail = '${body['guest_email'] ?? ''}'.trim();
      final resDate = '${body['reservation_date'] ?? ''}'.trim();
      final resTime = '${body['reservation_time'] ?? '19:00'}'.trim();
      final partySize = (int.tryParse('${body['party_size'] ?? 2}') ?? 2).clamp(1, 50);
      final areaId = int.tryParse('${body['area_id'] ?? ''}');
      final tableId = int.tryParse('${body['table_id'] ?? ''}');
      final occasion = '${body['occasion'] ?? ''}'.trim();
      final specialRequests = '${body['special_requests'] ?? ''}'.trim();
      final status = '${body['status'] ?? 'CONFIRMED'}'.trim().toUpperCase();

      if (guestName.isEmpty || guestPhone.isEmpty || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(resDate)) {
        return js(400, <String, String>{
          'error': 'Vui lòng nhập đầy đủ Tên khách, SĐT và Ngày đặt (YYYY-MM-DD)',
        });
      }
      final timeMin = _parseHhMmToMinutes(resTime);
      if (timeMin == null) {
        return js(400, <String, String>{'error': 'Giờ đặt không hợp lệ (HH:MM)'});
      }
      final hhmm =
          '${(timeMin ~/ 60).toString().padLeft(2, '0')}:${(timeMin % 60).toString().padLeft(2, '0')}';
      final code = await _generateReservationCode(db);
      final user = r.context['user'] as Map?;
      final uid = int.tryParse('${user?['id'] ?? ''}');

      final resId = await db.exec(
        '''INSERT INTO reservations(
             reservation_code, guest_name, guest_phone, guest_email,
             party_size, reservation_date, reservation_time,
             area_id, table_id, occasion, special_requests, status, confirmed_by
           ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        <Object?>[
          code,
          guestName,
          guestPhone,
          guestEmail.isEmpty ? null : guestEmail,
          partySize,
          resDate,
          '$hhmm:00',
          areaId,
          tableId,
          occasion.isEmpty ? null : occasion,
          specialRequests.isEmpty ? null : specialRequests,
          <String>{'PENDING', 'CONFIRMED'}.contains(status) ? status : 'CONFIRMED',
          uid,
        ],
      );

      final todayIso = DateTime.now().toIso8601String().substring(0, 10);
      if (tableId != null && tableId > 0 && resDate == todayIso) {
        await db.exec(
          "UPDATE dining_tables SET status = 'RESERVED' WHERE table_id = ? AND status = 'AVAILABLE'",
          <Object?>[tableId],
        );
      }

      notifyPos('RESERVATION_UPDATED', <String, dynamic>{
        'reservation_id': resId,
        'reservation_code': code,
      });
      notifyPublic('TABLES_UPDATED');
      final snap = await _loadReservationSnapshot(db, '$resId');
      return js(201, snap ?? <String, Object?>{'id': resId, 'reservation_code': code});
    } on FormatException {
      return js(400, <String, String>{'error': 'JSON không hợp lệ'});
    } catch (e) {
      return js(400, <String, String>{'error': 'Không tạo được đặt bàn: $e'});
    }
  });

  router.put('/reservations/<id>', (Request r, String id) async {
    if (!await canWrite(r, db, 'reservations')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền cập nhật đặt bàn',
      });
    }
    final resId = int.tryParse(id);
    if (resId == null || resId <= 0) {
      return js(400, <String, String>{'error': 'ID đặt bàn không hợp lệ'});
    }
    try {
      final body = await readJson(r);
      final existing = await db.q(
        "SELECT *, DATE_FORMAT(reservation_date, '%Y-%m-%d') AS d_str FROM reservations WHERE reservation_id = ? LIMIT 1",
        <Object?>[resId],
      );
      if (existing.isEmpty) {
        return js(404, <String, String>{'error': 'Không tìm thấy lịch đặt bàn'});
      }
      final prev = existing.first;
      final prevTableId = int.tryParse('${prev['table_id'] ?? ''}');
      final user = r.context['user'] as Map?;
      final uid = int.tryParse('${user?['id'] ?? ''}');

      final newStatus = body.containsKey('status')
          ? '${body['status']}'.trim().toUpperCase()
          : '${prev['status']}'.toUpperCase();
      const allowedStatuses = <String>{
        'PENDING',
        'CONFIRMED',
        'SEATED',
        'COMPLETED',
        'CANCELLED',
        'NO_SHOW',
      };
      if (!allowedStatuses.contains(newStatus)) {
        return js(400, <String, String>{'error': 'Trạng thái đặt bàn không hợp lệ'});
      }

      int? newTableId = body.containsKey('table_id')
          ? int.tryParse('${body['table_id'] ?? ''}')
          : prevTableId;
      int? newAreaId = body.containsKey('area_id')
          ? int.tryParse('${body['area_id'] ?? ''}')
          : int.tryParse('${prev['area_id'] ?? ''}');

      if (newTableId != null && newTableId > 0) {
        final tRows = await db.q(
          'SELECT table_id, area_id, status FROM dining_tables WHERE table_id = ? AND deleted_at IS NULL LIMIT 1',
          <Object?>[newTableId],
        );
        if (tRows.isEmpty) {
          return js(404, <String, String>{'error': 'Bàn được chọn không tồn tại'});
        }
        newAreaId = int.tryParse('${tRows.first['area_id'] ?? ''}') ?? newAreaId;
      }

      final newDate = body.containsKey('reservation_date') &&
              RegExp(r'^\d{4}-\d{2}-\d{2}$')
                  .hasMatch('${body['reservation_date']}'.trim())
          ? '${body['reservation_date']}'.trim()
          : '${prev['d_str']}';

      String? newTimeSql;
      if (body.containsKey('reservation_time')) {
        final tm = _parseHhMmToMinutes('${body['reservation_time']}');
        if (tm == null) {
          return js(400, <String, String>{'error': 'Giờ đặt bàn không hợp lệ'});
        }
        newTimeSql =
            '${(tm ~/ 60).toString().padLeft(2, '0')}:${(tm % 60).toString().padLeft(2, '0')}:00';
      }

      final newPartySize = body.containsKey('party_size')
          ? (int.tryParse('${body['party_size']}') ??
              int.parse('${prev['party_size']}'))
          : int.parse('${prev['party_size']}');
      final adminNote = body.containsKey('admin_note')
          ? '${body['admin_note'] ?? ''}'.trim()
          : '${prev['admin_note'] ?? ''}';

      await db.transaction((DbTx tx) async {
        await tx.exec(
          '''UPDATE reservations
             SET status = ?,
                 table_id = ?,
                 area_id = ?,
                 reservation_date = ?,
                 reservation_time = COALESCE(?, reservation_time),
                 party_size = ?,
                 admin_note = ?,
                 confirmed_by = COALESCE(?, confirmed_by)
             WHERE reservation_id = ?''',
          <Object?>[
            newStatus,
            newTableId,
            newAreaId,
            newDate,
            newTimeSql,
            newPartySize,
            adminNote.isEmpty ? null : adminNote,
            uid,
            resId,
          ],
        );

        final todayIso = DateTime.now().toIso8601String().substring(0, 10);
        if (prevTableId != null &&
            prevTableId > 0 &&
            (prevTableId != newTableId ||
                newStatus == 'CANCELLED' ||
                newStatus == 'NO_SHOW' ||
                newStatus == 'COMPLETED')) {
          await tx.exec(
            "UPDATE dining_tables SET status = 'AVAILABLE' WHERE table_id = ? AND status = 'RESERVED'",
            <Object?>[prevTableId],
          );
        }
        if (newTableId != null &&
            newTableId > 0 &&
            newStatus == 'CONFIRMED' &&
            newDate == todayIso) {
          await tx.exec(
            "UPDATE dining_tables SET status = 'RESERVED' WHERE table_id = ? AND status = 'AVAILABLE'",
            <Object?>[newTableId],
          );
        }
      });

      final code = '${prev['reservation_code']}';
      notifyPos('RESERVATION_UPDATED', <String, dynamic>{
        'reservation_id': resId,
        'reservation_code': code,
        'status': newStatus,
      });
      notifyPublic('RESERVATION_STATUS_CHANGED', <String, dynamic>{
        'reservation_code': code,
        'status': newStatus,
      });
      notifyPublic('TABLES_UPDATED');

      final snap = await _loadReservationSnapshot(db, '$resId');
      return js(200, <String, Object?>{
        'message': 'Đã cập nhật lịch đặt bàn',
        'reservation': snap,
      });
    } on FormatException {
      return js(400, <String, String>{'error': 'JSON không hợp lệ'});
    } catch (e) {
      return js(400, <String, String>{'error': 'Không cập nhật được: $e'});
    }
  });

  // 10. POST /reservations/<id>/seat — Nhận khách vào bàn & Tự động mở đơn POS!
  router.post('/reservations/<id>/seat', (Request r, String id) async {
    if (!await canWrite(r, db, 'reservations')) {
      return js(403, <String, String>{
        'error': 'Không đủ quyền nhận khách vào bàn POS',
      });
    }
    final resId = int.tryParse(id);
    if (resId == null || resId <= 0) {
      return js(400, <String, String>{'error': 'ID đặt bàn không hợp lệ'});
    }

    try {
      final body = await readJson(r);
      final snap = await _loadReservationSnapshot(db, '$resId');
      if (snap == null) {
        return js(404, <String, String>{'error': 'Không tìm thấy lịch đặt bàn'});
      }
      final curStatus = '${snap['status'] ?? ''}'.toUpperCase();
      if (curStatus == 'CANCELLED' || curStatus == 'NO_SHOW') {
        return js(400, <String, String>{
          'error': 'Không thể nhận khách từ lịch đặt đã hủy',
        });
      }
      if (curStatus == 'SEATED' && snap['seated_order_id'] != null) {
        return js(200, <String, Object?>{
          'message': 'Khách đã được nhận vào bàn trước đó',
          'reservation': snap,
          'order_id': snap['seated_order_id'],
        });
      }

      final tableId = int.tryParse('${body['table_id'] ?? snap['table_id'] ?? ''}');
      if (tableId == null || tableId <= 0) {
        return js(400, <String, String>{
          'error': 'Vui lòng chọn bàn thực tế để xếp khách ngồi',
        });
      }

      final user = r.context['user'] as Map;
      final cashierId = int.parse('${user['id']}');
      final hhState = await _evaluateHappyHours(db);
      final activeHh = hhState['active'] as Map<String, dynamic>?;
      final hhPct = activeHh == null
          ? 0.0
          : (double.tryParse('${activeHh['discount_percent'] ?? 0}') ?? 0.0);

      final preItems =
          ((snap['items'] as List?) ?? const <dynamic>[]).cast<Map<String, dynamic>>();
      final orderCode =
          'POS-RSV-${DateTime.now().millisecondsSinceEpoch % 1000000}';

      final createdOrderId = await db.transaction((DbTx tx) async {
        final tRows = await tx.q(
          'SELECT table_id, area_id, table_name, status FROM dining_tables WHERE table_id = ? AND deleted_at IS NULL FOR UPDATE',
          <Object?>[tableId],
        );
        if (tRows.isEmpty) throw 'TABLE_NOT_FOUND';
        final tStatus = '${tRows.first['status']}'.toUpperCase();
        if (tStatus == 'DISABLED') throw 'TABLE_DISABLED';
        if (tStatus == 'OCCUPIED') throw 'TABLE_OCCUPIED';

        double subtotal = 0;
        double taxAmount = 0;
        final orderLines = <Map<String, dynamic>>[];

        for (final item in preItems) {
          final pid = int.tryParse('${item['product_id'] ?? ''}');
          if (pid == null || pid <= 0) continue;
          final pRows = await tx.q(
            '''SELECT p.product_id, p.product_name, p.price,
                      COALESCE(t.tax_percent, pt.tax_percent, 0) AS tax_percent
               FROM products p
               LEFT JOIN categories c ON c.category_id = p.category_id
               LEFT JOIN categories pc ON pc.category_id = c.parent_id
               LEFT JOIN tax_rates t ON t.tax_rate_id = c.tax_rate_id AND t.deleted_at IS NULL
               LEFT JOIN tax_rates pt ON pt.tax_rate_id = pc.tax_rate_id AND pt.deleted_at IS NULL
               WHERE p.product_id = ? LIMIT 1''',
            <Object?>[pid],
          );
          if (pRows.isEmpty) continue;
          final qty = double.tryParse('${item['quantity'] ?? 1}') ?? 1;
          final basePrice = double.tryParse('${pRows.first['price'] ?? 0}') ?? 0;
          final hhApplies =
              hhPct > 0 && _happyHourAppliesToProduct(activeHh, pid);
          final unitPrice = hhApplies
              ? _roundMoney(basePrice * (1.0 - hhPct.clamp(0.0, 100.0) / 100.0))
              : basePrice;
          final discount =
              hhApplies ? _roundMoney((basePrice - unitPrice) * qty) : 0.0;
          final taxPct =
              double.tryParse('${pRows.first['tax_percent'] ?? 0}') ?? 0;
          final lineSub = _roundMoney(unitPrice * qty);
          final lineTax = _roundMoney(lineSub * taxPct / 100);
          subtotal = _roundMoney(subtotal + lineSub);
          taxAmount = _roundMoney(taxAmount + lineTax);

          orderLines.add(<String, dynamic>{
            'product_id': pid,
            'product_name': '${pRows.first['product_name']}',
            'quantity': qty,
            'unit_price': unitPrice,
            'tax_percent': taxPct,
            'discount_amount': discount,
            'total_price': _roundMoney(lineSub + lineTax),
            'note': item['note'],
          });
        }

        final totalAmount = _roundMoney(subtotal + taxAmount);
        final noteSummary = <String>[
          '[ĐẶT BÀN ${snap['reservation_code']}]',
          'Khách: ${snap['guest_name']} (${snap['party_size']} khách)',
          if ('${snap['occasion'] ?? ''}'.trim().isNotEmpty)
            'Dịp: ${snap['occasion']}',
          if ('${snap['special_requests'] ?? ''}'.trim().isNotEmpty)
            '${snap['special_requests']}',
        ].join(' | ');

        final orderId = await tx.exec(
          '''INSERT INTO orders(
               order_code, table_id, customer_id, cashier_id,
               subtotal, tax_amount, discount_amount, total_amount,
               status, note, reservation_id, order_source
             ) VALUES(?, ?, ?, ?, ?, ?, 0, ?, 'OPEN', ?, ?, 'WEB_PREORDER')''',
          <Object?>[
            orderCode,
            tableId,
            snap['customer_id'],
            cashierId,
            subtotal,
            taxAmount,
            totalAmount,
            noteSummary,
            resId,
          ],
        );

        for (final line in orderLines) {
          await tx.exec(
            '''INSERT INTO order_items(
                 order_id, product_id, product_name, quantity,
                 unit_price, tax_percent, discount_amount, total_price, status, note
               ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, 'NEW', ?)''',
            <Object?>[
              orderId,
              line['product_id'],
              line['product_name'],
              line['quantity'],
              line['unit_price'],
              line['tax_percent'],
              line['discount_amount'],
              line['total_price'],
              line['note'],
            ],
          );
        }

        await tx.exec(
          "UPDATE dining_tables SET status = 'OCCUPIED' WHERE table_id = ?",
          <Object?>[tableId],
        );
        await tx.exec(
          '''UPDATE reservations
             SET status = 'SEATED',
                 table_id = ?,
                 area_id = COALESCE(?, area_id),
                 seated_order_id = ?,
                 confirmed_by = ?
             WHERE reservation_id = ?''',
          <Object?>[
            tableId,
            tRows.first['area_id'],
            orderId,
            cashierId,
            resId,
          ],
        );
        return orderId!;
      });

      notifyPos('NEW_ORDER', <String, dynamic>{
        'order_id': createdOrderId,
        'order_code': orderCode,
        'table_id': tableId,
        'reservation_id': resId,
      });
      notifyPos('RESERVATION_UPDATED', <String, dynamic>{
        'reservation_id': resId,
        'status': 'SEATED',
      });
      notifyPublic('RESERVATION_STATUS_CHANGED', <String, dynamic>{
        'reservation_code': '${snap['reservation_code']}',
        'status': 'SEATED',
      });
      notifyPublic('TABLES_UPDATED');

      final updatedRes = await _loadReservationSnapshot(db, '$resId');
      return js(200, <String, Object?>{
        'message':
            'Đã nhận khách vào bàn và khởi tạo đơn phục vụ trên màn hình POS',
        'order_id': createdOrderId,
        'order_code': orderCode,
        'reservation': updatedRes,
      });
    } catch (e) {
      if (e == 'TABLE_NOT_FOUND') {
        return js(404, <String, String>{'error': 'Không tìm thấy bàn đã chọn'});
      }
      if (e == 'TABLE_DISABLED') {
        return js(400, <String, String>{'error': 'Bàn này đang ngưng phục vụ'});
      }
      if (e == 'TABLE_OCCUPIED') {
        return js(409, <String, String>{
          'error': 'Bàn này đang có khách ngồi, vui lòng chọn bàn trống khác',
        });
      }
      return js(500, <String, String>{
        'error': 'Không thể chuyển đặt bàn sang POS: $e',
      });
    }
  });

  // 11. CRUD Quản trị Hộp thư Liên hệ, Đánh giá & Sự kiện
  crud(
    router,
    db,
    'contacts',
    'contact_messages',
    'message_id',
    <String>[
      'full_name',
      'phone',
      'email',
      'subject',
      'message',
      'status',
      'admin_reply_note',
    ],
    search: 'full_name',
  );

  crud(
    router,
    db,
    'reviews',
    'customer_reviews',
    'review_id',
    <String>[
      'author_name',
      'author_title',
      'rating',
      'content',
      'dish_name',
      'is_featured',
      'is_approved',
    ],
    search: 'author_name',
    afterSave: (entityId, body) async => notifyPublic('STORE_UPDATED'),
  );

  crud(
    router,
    db,
    'events',
    'culinary_events',
    'event_id',
    <String>[
      'title',
      'subtitle',
      'description',
      'image_url',
      'badge_label',
      'event_date_label',
      'cta_text',
      'cta_link',
      'is_active',
    ],
    search: 'title',
    afterSave: (entityId, body) async => notifyPublic('STORE_UPDATED'),
  );
}
