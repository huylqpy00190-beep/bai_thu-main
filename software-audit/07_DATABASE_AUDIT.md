# 07_DATABASE_AUDIT — KIỂM TOÁN CƠ SỞ DỮ LIỆU MYSQL 8.4, QUAN HỆ, TRUY VẤN & TOÀN VẸN DỮ LIỆU (GIAI ĐOẠN 7)

- **Hồ sơ thuộc bộ tài liệu:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit) • Sổ theo dõi: [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) • Quy tắc: [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md)
- **Chế độ kiểm toán:** Read-Only 100% (`0` chỉnh sửa mã nguồn ứng dụng, `0` biến đổi dữ liệu MySQL)
- **Tóm tắt phạm vi hồ sơ:** Tổng hợp toàn vẹn kết quả Giai đoạn 7 (Phân tích trực tiếp 40 bảng InnoDB, 281 cột, 40 khóa ngoại, 96 chỉ mục, các bảng chết/chưa ghi, kiểm toán truy vấn SQL/khóa `FOR UPDATE` và các bất thường dữ liệu sống trong `restaurant_pos`).

---

<!-- Nguồn thành phần 1/4: DATABASE_SCHEMA_AUDIT.md -->

# DATABASE SCHEMA AUDIT — KIỂM TOÁN CẤU TRÚC CƠ SỞ DỮ LIỆU (GIAI ĐOẠN 7)

> [!IMPORTANT]
> Báo cáo này được trích xuất trực tiếp từ `INFORMATION_SCHEMA` của container MySQL `8.4.13` đang chạy (`restaurant_mysql`, schema `restaurant_pos`) và đối chiếu từng dòng với mã nguồn khởi tạo DDL trong [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L648-L1103), [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L39-L165), các bản sao lưu trong `myapp/backups/` và file rác [backup.sql](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/backup.sql). **Không thay đổi bất kỳ dữ liệu hay cấu trúc bảng nào.**

---

## 1. Thông số Môi trường Cơ sở Dữ liệu & Tổng quan Định lượng

| Thông số Hệ quản trị | Giá trị Thực tế (`SELECT @@...`) | Đánh giá |
| :--- | :--- | :--- |
| **Phiên bản & Storage Engine** | MySQL `8.4.13` — `100%` (`40/40` bảng) dùng `InnoDB` | **Tốt:** Hỗ trợ đầy đủ ACID Transaction, Row-level Locking (`FOR UPDATE`) và Foreign Keys. |
| **Charset & Collation** | `utf8mb4` / `utf8mb4_0900_ai_ci` | **Tốt:** Chuẩn tiếng Việt có dấu; tuy nhiên cột `TEXT` qua driver Dart `mysql1` trả về kiểu `Blob` gây lỗi `500` tại `GET /settings`. |
| **Isolation Level & Autocommit** | `REPEATABLE-READ`, `autocommit = 1`, `foreign_key_checks = 1` | Chuẩn mặc định của InnoDB. |
| **SQL Mode** | `ONLY_FULL_GROUP_BY, STRICT_TRANS_TABLES, NO_ZERO_IN_DATE, NO_ZERO_DATE, ERROR_FOR_DIVISION_BY_ZERO, NO_ENGINE_SUBSTITUTION` | **Tốt:** Chặn tự động cắt dữ liệu sai kiểu và chặn `GROUP BY` mơ hồ. |
| **Quy mô Lược đồ** | **`40` bảng**, **`281` cột**, **`40` Foreign Keys**, **`96` Indexes** (`40` `PRIMARY` + `9` `UNIQUE` + `47` Secondary) | Phát hiện **`4` bảng chết hoàn toàn**, **`2` bảng nối chưa bao giờ được ghi**, **`3` bảng chỉ ghi không đọc**, và **hiện tượng lệch Index (Schema Drift)** giữa code và DB. |
| **Trigger / Stored Procedure / View / Event / Check** | `0` Triggers, `0` Stored Procedures/Functions, `0` Views, `0` Events, `0` `CHECK` constraints | Toàn bộ ràng buộc nghiệp vụ đặt ở tầng ứng dụng Dart. |

> [!WARNING]
> **Phát hiện file SQL ngoại lai trong mã nguồn Frontend:** Tệp [backup.sql](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/backup.sql#L1-L105) nằm trong thư mục Flutter là bản dump **PostgreSQL 16.16** cũ (`CREATE TABLE public.users`), chứa email và mật khẩu băm SHA-256 không muối kèm lỗi font tên tiếng Việt (`L├¬ Quß╗æc huy`), hoàn toàn không liên quan đến hệ thống MySQL `restaurant_pos`.

---

## 2. Danh sách 40 Bảng & Cấu trúc Chi tiết Từng Bảng (`281` Cột — Hạng mục #1 & #2)

### 2.1. Phân hệ Xác thực & Phân quyền RBAC (`5` bảng)
1. **`roles`** (`rows=3`, `auto_inc=101`, `PK: role_id`)
   - `role_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `role_name VARCHAR(50) NOT NULL [UNI]` | `description VARCHAR(255) NULL`
2. **`users`** (`rows=2`, `auto_inc=11`, `PK: user_id`)
   - `user_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `full_name VARCHAR(150) NOT NULL` | `email VARCHAR(150) NOT NULL [UNI]` | `password_hash VARCHAR(255) NOT NULL` | `phone VARCHAR(20) NULL` | `is_active TINYINT(1) NULL DEFAULT 1` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP` | `updated_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP`
3. **`permissions`** (`rows=44`, `auto_inc=1180`, `PK: permission_id`)
   - `permission_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `permission_code VARCHAR(100) NOT NULL [UNI]` | `permission_name VARCHAR(150) NOT NULL`
4. **`user_roles`** (`rows=2`, `PK: (user_id, role_id)`)
   - `user_id BIGINT NOT NULL [PRI]` | `role_id BIGINT NOT NULL [PRI]`
5. **`role_permissions`** (`rows=64`, `PK: (role_id, permission_id)`)
   - `role_id BIGINT NOT NULL [PRI]` | `permission_id BIGINT NOT NULL [PRI]`

### 2.2. Phân hệ Thực đơn, Định giá & Bố cục Bán hàng (`10` bảng)
6. **`tax_rates`** (`rows=3`, `auto_inc=16`, `PK: tax_rate_id`)
   - `tax_rate_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `tax_name VARCHAR(100) NOT NULL` | `tax_percent DECIMAL(5,2) NOT NULL DEFAULT 0.00` | `is_active TINYINT(1) NULL DEFAULT 1` | `deleted_at DATETIME NULL`
7. **`categories`** (`rows=8`, `auto_inc=25`, `PK: category_id`)
   - `category_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `category_name VARCHAR(150) NOT NULL` | `parent_id BIGINT NULL [MUL]` | `food_type ENUM('FOOD','DRINK','OTHER') NULL DEFAULT 'FOOD'` | `tax_rate_id BIGINT NULL [MUL]` | `description TEXT NULL` | `is_active TINYINT(1) NULL DEFAULT 1` | `deleted_at DATETIME NULL`
8. **`products`** (`rows=14`, `auto_inc=28`, `PK: product_id`)
   - `product_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `category_id BIGINT NULL [MUL]` | `product_name VARCHAR(200) NOT NULL` | `product_code VARCHAR(50) NULL [UNI]` | `description TEXT NULL` | `price DECIMAL(15,2) NOT NULL DEFAULT 0.00` | `cost_price DECIMAL(15,2) NULL DEFAULT 0.00` | `stock_quantity DECIMAL(12,2) NULL DEFAULT 0.00` | `low_stock_threshold DECIMAL(12,2) NULL DEFAULT 0.00` | `image_url VARCHAR(500) NULL` | `is_available TINYINT(1) NULL DEFAULT 1` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP` | `updated_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | `deleted_at DATETIME NULL` | `is_featured TINYINT(1) NULL DEFAULT 0` | `chef_recommended TINYINT(1) NULL DEFAULT 0` | `dietary_tags VARCHAR(150) NULL` | `prep_time_minutes INT NULL DEFAULT 15`
9. **`product_images`** (`rows=0`, `auto_inc=1`, `PK: image_id`) — *(Chưa có luồng ghi)*
   - `image_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `product_id BIGINT NOT NULL [MUL]` | `url VARCHAR(500) NOT NULL` | `sort_order INT NULL DEFAULT 0`
10. **`spices`** (`rows=1`, `auto_inc=5`, `PK: spice_id`)
    - `spice_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `spice_name VARCHAR(100) NOT NULL` | `extra_price DECIMAL(15,2) NULL DEFAULT 0.00` | `is_active TINYINT(1) NULL DEFAULT 1` | `deleted_at DATETIME NULL`
11. **`product_spices`** (`rows=0`, `PK: (product_id, spice_id)`) — *(Chưa có luồng ghi)*
    - `product_id BIGINT NOT NULL [PRI]` | `spice_id BIGINT NOT NULL [PRI]`
12. **`item_notes`** (`rows=7`, `auto_inc=12`, `PK: note_id`)
    - `note_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `content VARCHAR(200) NOT NULL` | `apply_to VARCHAR(20) NULL DEFAULT 'ALL'` | `category_id BIGINT NULL` | `is_active TINYINT(1) NULL DEFAULT 1` | `deleted_at DATETIME NULL`
13. **`sale_screen_layout`** (`rows=0`, `auto_inc=4`, `PK: layout_id`)
    - `layout_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `product_id BIGINT NOT NULL [MUL]` | `page_no INT NULL DEFAULT 1 [MUL]` | `position INT NULL DEFAULT 0` | `color VARCHAR(10) NULL`
14. **`happy_hours`** (`rows=1`, `auto_inc=3`, `PK: happy_hour_id`)
    - `happy_hour_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `name VARCHAR(100) NOT NULL` | `start_time TIME NOT NULL` | `end_time TIME NOT NULL` | `weekdays VARCHAR(20) NULL DEFAULT '1,2,3,4,5,6,7'` | `discount_percent DECIMAL(5,2) NULL DEFAULT 0.00` | `is_active TINYINT(1) NULL DEFAULT 1` | `deleted_at DATETIME NULL`
15. **`happy_hour_products`** (`rows=0`, `PK: (happy_hour_id, product_id)`)
    - `happy_hour_id BIGINT NOT NULL [PRI]` | `product_id BIGINT NOT NULL [PRI]`

### 2.3. Phân hệ Không gian Bàn ăn & Đặt bàn Trực tuyến (`4` bảng)
16. **`table_areas`** (`rows=6`, `auto_inc=17`, `PK: area_id`)
    - `area_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `area_name VARCHAR(100) NOT NULL` | `description VARCHAR(255) NULL` | `deleted_at DATETIME NULL` | `image_url VARCHAR(500) NULL` | `ambiance_tag VARCHAR(120) NULL`
17. **`dining_tables`** (`rows=9`, `auto_inc=34`, `PK: table_id`)
    - `table_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `area_id BIGINT NULL [MUL]` | `table_name VARCHAR(50) NOT NULL` | `capacity INT NULL DEFAULT 4` | `status ENUM('AVAILABLE','OCCUPIED','RESERVED','DISABLED') NULL DEFAULT 'AVAILABLE'` | `deleted_at DATETIME NULL`
18. **`reservations`** (`rows=3`, `auto_inc=4`, `PK: reservation_id`)
    - `reservation_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `reservation_code VARCHAR(30) NOT NULL [UNI]` | `customer_id BIGINT NULL [MUL]` | `guest_name VARCHAR(150) NOT NULL` | `guest_phone VARCHAR(25) NOT NULL [MUL]` | `guest_email VARCHAR(150) NULL` | `party_size INT NOT NULL DEFAULT 2` | `reservation_date DATE NOT NULL [MUL]` | `reservation_time TIME NOT NULL` | `duration_minutes INT NOT NULL DEFAULT 120` | `area_id BIGINT NULL [MUL]` | `table_id BIGINT NULL [MUL]` | `occasion VARCHAR(100) NULL` | `dietary_notes VARCHAR(255) NULL` | `special_requests TEXT NULL` | `status ENUM('PENDING','CONFIRMED','SEATED','COMPLETED','CANCELLED','NO_SHOW') NULL DEFAULT 'PENDING'` | `seated_order_id BIGINT NULL [MUL]` | `confirmed_by BIGINT NULL [MUL]` | `client_token VARCHAR(100) NULL` | `admin_note TEXT NULL` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP` | `updated_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP`
19. **`reservation_items`** (`rows=4`, `auto_inc=5`, `PK: res_item_id`)
    - `res_item_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `reservation_id BIGINT NOT NULL [MUL]` | `product_id BIGINT NULL [MUL]` | `product_name VARCHAR(200) NOT NULL` | `quantity DECIMAL(10,2) NOT NULL DEFAULT 1.00` | `unit_price DECIMAL(15,2) NOT NULL DEFAULT 0.00` | `note VARCHAR(255) NULL`

### 2.4. Phân hệ Đơn hàng POS, Thanh toán, Khuyến mãi & Kho (`10` bảng)
20. **`customers`** (`rows=3`, `auto_inc=7`, `PK: customer_id`)
    - `customer_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `full_name VARCHAR(150) NOT NULL` | `phone VARCHAR(20) NULL [UNI]` | `email VARCHAR(150) NULL` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP` | `deleted_at DATETIME NULL`
21. **`coupons`** (`rows=1`, `auto_inc=7`, `PK: coupon_id`)
    - `coupon_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `code VARCHAR(30) NOT NULL [UNI]` | `discount_type ENUM('PERCENT','AMOUNT') NOT NULL` | `discount_value DECIMAL(15,2) NOT NULL` | `min_order DECIMAL(15,2) NULL DEFAULT 0.00` | `start_date DATE NULL` | `end_date DATE NULL` | `max_uses INT NULL DEFAULT 0` | `used_count INT NULL DEFAULT 0` | `is_active TINYINT(1) NULL DEFAULT 1` | `deleted_at DATETIME NULL`
22. **`coupon_usages`** (`rows=2`, `auto_inc=5`, `PK: usage_id`)
    - `usage_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `coupon_id BIGINT NOT NULL [MUL]` | `order_id BIGINT NOT NULL [MUL]` | `customer_id BIGINT NULL [MUL]` | `used_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP`
23. **`orders`** (`rows=28`, `auto_inc=52`, `PK: order_id`)
    - `order_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `order_code VARCHAR(50) NOT NULL [UNI]` | `table_id BIGINT NULL [MUL]` | `customer_id BIGINT NULL [MUL]` | `cashier_id BIGINT NOT NULL [MUL]` | `subtotal DECIMAL(15,2) NULL DEFAULT 0.00` | `tax_amount DECIMAL(15,2) NULL DEFAULT 0.00` | `discount_amount DECIMAL(15,2) NULL DEFAULT 0.00` | `total_amount DECIMAL(15,2) NULL DEFAULT 0.00` | `status ENUM('OPEN','CONFIRMED','PREPARING','SERVED','COMPLETED','CANCELLED') NULL DEFAULT 'OPEN' [MUL]` | `note TEXT NULL` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP [MUL]` | `completed_at DATETIME NULL` | `client_token VARCHAR(100) NULL` | `reservation_id BIGINT NULL` | `order_source VARCHAR(30) NULL DEFAULT 'POS'`
24. **`order_items`** (`rows=29`, `auto_inc=54`, `PK: order_item_id`)
    - `order_item_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `order_id BIGINT NOT NULL [MUL]` | `product_id BIGINT NULL [MUL]` | `product_name VARCHAR(200) NOT NULL` | `quantity DECIMAL(10,2) NOT NULL DEFAULT 1.00` | `unit_price DECIMAL(15,2) NOT NULL` | `tax_percent DECIMAL(5,2) NULL DEFAULT 0.00` | `discount_amount DECIMAL(15,2) NULL DEFAULT 0.00` | `total_price DECIMAL(15,2) NOT NULL` | `status ENUM('NEW','PREPARING','SERVED','CANCELLED') NULL DEFAULT 'NEW'` | `note TEXT NULL`
25. **`payment_methods`** (`rows=3`, `auto_inc=5`, `PK: method_id`)
    - `method_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `method_name VARCHAR(100) NOT NULL` | `is_active TINYINT(1) NULL DEFAULT 1` | `deleted_at DATETIME NULL`
26. **`payments`** (`rows=28`, `auto_inc=48`, `PK: payment_id`)
    - `payment_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `order_id BIGINT NOT NULL [MUL]` | `method_id BIGINT NULL [MUL]` | `amount DECIMAL(15,2) NOT NULL` | `status ENUM('PENDING','SUCCESS','FAILED','REFUNDED') NULL DEFAULT 'PENDING'` | `transaction_code VARCHAR(150) NULL` | `paid_at DATETIME NULL` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP`
27. **`inventory_transactions`** (`rows=29`, `auto_inc=51`, `PK: txn_id`) — *(Chỉ ghi, chưa có API đọc)*
    - `txn_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `product_id BIGINT NOT NULL [MUL]` | `change_qty DECIMAL(12,2) NOT NULL` | `txn_type ENUM('IN','OUT','ADJUST','SALE') NOT NULL` | `order_id BIGINT NULL` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP`
28. **`order_item_voids`** (`rows=0`, `auto_inc=1`, `PK: void_id`) — *(Bảng chết)*
    - `void_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `order_item_id BIGINT NOT NULL [MUL]` | `reason_id BIGINT NULL [MUL]` | `quantity DECIMAL(10,2) NOT NULL` | `user_id BIGINT NULL [MUL]` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP`
29. **`refunds`** (`rows=0`, `auto_inc=1`, `PK: refund_id`) — *(Bảng chết)*
    - `refund_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `payment_id BIGINT NOT NULL [MUL]` | `amount DECIMAL(15,2) NOT NULL` | `reason_id BIGINT NULL [MUL]` | `user_id BIGINT NULL [MUL]` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP`

### 2.5. Phân hệ Trải nghiệm Thương hiệu & Tương tác Khách hàng (`3` bảng)
30. **`customer_reviews`** (`rows=4`, `auto_inc=5`, `PK: review_id`)
    - `review_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `author_name VARCHAR(150) NOT NULL` | `author_title VARCHAR(150) NULL` | `rating TINYINT NOT NULL DEFAULT 5` | `content TEXT NOT NULL` | `dish_name VARCHAR(200) NULL` | `is_featured TINYINT(1) NULL DEFAULT 1` | `is_approved TINYINT(1) NULL DEFAULT 1 [MUL]` | `deleted_at DATETIME NULL` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP`
31. **`contact_messages`** (`rows=1`, `auto_inc=2`, `PK: message_id`)
    - `message_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `full_name VARCHAR(150) NOT NULL` | `phone VARCHAR(25) NULL` | `email VARCHAR(150) NOT NULL` | `subject VARCHAR(200) NULL` | `message TEXT NOT NULL` | `status ENUM('NEW','READ','REPLIED','ARCHIVED') NULL DEFAULT 'NEW' [MUL]` | `admin_reply_note TEXT NULL` | `replied_by BIGINT NULL` | `deleted_at DATETIME NULL` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP`
32. **`culinary_events`** (`rows=3`, `auto_inc=4`, `PK: event_id`)
    - `event_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `title VARCHAR(200) NOT NULL` | `subtitle VARCHAR(255) NULL` | `description TEXT NULL` | `image_url VARCHAR(500) NULL` | `badge_label VARCHAR(80) NULL` | `event_date_label VARCHAR(120) NULL` | `cta_text VARCHAR(80) NULL DEFAULT 'Đặt bàn tham dự'` | `cta_link VARCHAR(150) NULL DEFAULT '/reservation'` | `is_active TINYINT(1) NULL DEFAULT 1 [MUL]` | `deleted_at DATETIME NULL` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP`

### 2.6. Phân hệ Hệ thống, Thùng rác Xóa mềm, Ca làm việc & Nhật ký (`8` bảng)
33. **`store_settings`** (`rows=12`, `auto_inc=18`, `PK: setting_id`)
    - `setting_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `setting_key VARCHAR(100) NOT NULL [UNI]` | `setting_value TEXT NULL` | `updated_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP`
34. **`deleted_records`** (`rows=1`, `auto_inc=19`, `PK: trash_id`)
    - `trash_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `entity_path VARCHAR(60) NOT NULL [MUL]` | `entity_label VARCHAR(100) NOT NULL` | `table_name VARCHAR(60) NOT NULL` | `pk_col VARCHAR(60) NOT NULL` | `entity_id BIGINT NOT NULL` | `record_title VARCHAR(255) NOT NULL` | `reason VARCHAR(500) NOT NULL` | `deleted_by BIGINT NULL` | `deleted_by_name VARCHAR(150) NULL` | `details_summary VARCHAR(500) NULL` | `deleted_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP [MUL]`
35. **`void_reasons`** (`rows=0`, `PK: reason_id`) — *(Bảng chết — API `/void-reasons` thực chất đọc `deleted_records`!)*
    - `reason_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `reason_name VARCHAR(150) NOT NULL` | `is_active TINYINT(1) NULL DEFAULT 1`
36. **`activity_logs`** (`rows=52`, `auto_inc=93`, `PK: log_id`) — *(Chỉ ghi, chưa có API đọc)*
    - `log_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `user_id BIGINT NULL [MUL]` | `action VARCHAR(100) NOT NULL` | `entity_type VARCHAR(100) NULL` | `entity_id BIGINT NULL` | `details JSON NULL` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP`
37. **`devices`** (`rows=0`, `auto_inc=2`, `PK: device_id`)
    - `device_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `device_name VARCHAR(100) NOT NULL` | `device_type VARCHAR(30) NULL` | `ip_address VARCHAR(50) NULL` | `is_active TINYINT(1) NULL DEFAULT 1` | `deleted_at DATETIME NULL`
38. **`backup_logs`** (`rows=0`, `auto_inc=1`, `PK: backup_id`) — *(Chỉ ghi, chưa có API đọc)*
    - `backup_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `action ENUM('EXPORT','IMPORT') NOT NULL` | `path VARCHAR(300) NULL` | `status VARCHAR(20) NULL` | `created_by BIGINT NULL` | `created_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP`
39. **`work_sessions`** (`rows=0`, `auto_inc=9`, `PK: session_id`)
    - `session_id BIGINT NOT NULL AUTO_INCREMENT [PRI]` | `user_id BIGINT NOT NULL [MUL]` | `opened_at DATETIME NULL DEFAULT CURRENT_TIMESTAMP` | `closed_at DATETIME NULL` | `opening_balance DECIMAL(15,2) NULL DEFAULT 0.00` | `actual_closing_balance DECIMAL(15,2) NULL` | `expected_closing_balance DECIMAL(15,2) NULL DEFAULT 0.00` | `status ENUM('OPEN','CLOSED') NULL DEFAULT 'OPEN' [MUL]`
40. **`schema_versions`** (`rows=0`, `PK: version`) — *(Bảng chết)*
    - `version INT NOT NULL [PRI]`

---

## 3. Kiểm toán Primary Key, Index, Unique, Default & Nullability (Hạng mục #3, #6, #7, #8, #9, #10)

### 3.1. Primary Key (Hạng mục #3)
- **Đạt `100%` (`40/40` bảng đều có Primary Key):**
  - `35` bảng dùng khóa chính tự tăng `BIGINT NOT NULL AUTO_INCREMENT`.
  - `4` bảng nối M:N dùng khóa chính phức hợp `(BIGINT, BIGINT)`: `user_roles(user_id, role_id)`, `role_permissions(role_id, permission_id)`, `product_spices(product_id, spice_id)`, `happy_hour_products(happy_hour_id, product_id)`.
  - `1` bảng dùng `INT NOT NULL` (`schema_versions.version`).
- **Phát hiện đốt `AUTO_INCREMENT` trên mỗi lần khởi động (`[DB-BUG-06]`):** `seed()` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1109), [#L1153](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1153)) và `seedLuxuryGastronomy()` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L181)) chạy `INSERT IGNORE INTO roles` và `INSERT IGNORE INTO permissions` mỗi khi khởi chạy Backend. Trong InnoDB (`innodb_autoinc_lock_mode=2`), mỗi lệnh bị bỏ qua do trùng `UNIQUE` vẫn tiêu tốn bộ đếm tự tăng, khiến `permissions` chỉ có `44` dòng nhưng `AUTO_INCREMENT` đã nhảy lên **`1180`** (và `roles` có `3` dòng nhưng `AUTO_INCREMENT = 101`)!

### 3.2. Kiểm toán Index & Hiện tượng Lệch Lược đồ (`Schema Drift` — Hạng mục #6)
1. **`[DB-BUG-01]` Lệch Index giữa `server.dart` và MySQL đang chạy (`Schema Drift`):**
   Do volume MySQL được khởi tạo từ phiên bản lược đồ trước và `initDatabase()` chỉ dùng `CREATE TABLE IF NOT EXISTS` mà không có hàm `_ensureIndex()`, **6 chỉ mục khai báo trong [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L704-L995) thực chất KHÔNG TỒN TẠI trong MySQL hiện hành**:
   - `users(is_active)` ([#L704](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L704)) — vắng mặt trong DB.
   - `categories(is_active)` ([#L746](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L746)) — vắng mặt trong DB.
   - `products(is_available)` ([#L765](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L765)) — vắng mặt trong DB.
   - `dining_tables(status)` ([#L782](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L782)) — vắng mặt trong DB.
   - `payments(status)` ([#L852](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L852)) — vắng mặt trong DB.
   - `inventory_transactions(txn_type)` ([#L995](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L995)) — vắng mặt trong DB.
2. **Khai báo Index trùng lặp dư thừa trong DDL `server.dart`:** Khi tạo mới DB trên môi trường sạch, `server.dart` khai báo đồng thời `UNIQUE` và `INDEX` trên cùng một cột ở 4 bảng: `users(email)` ([#L697, #L703](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L697)), `products(product_code)` ([#L753, #L764](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L753)), `customers(phone)` ([#L788, #L791](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L788)), và `orders(order_code)` ([#L796, #L809](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L796)) — tạo 4 B-Tree trùng lặp vô ích.
3. **`[DB-BUG-02]` Thiếu Index trên các cột truy vấn tần suất cao:**
   - **Tất cả 15 bảng xóa mềm** đều truy vấn `WHERE deleted_at IS NULL` trên mọi API nhưng **không có bất kỳ bảng nào đánh index trên `deleted_at`** (ngoại trừ bảng thùng rác `deleted_records`).
   - `orders.reservation_id` thiếu cả Index lẫn Foreign Key.
   - `payments.created_at` và `payments.paid_at` được dùng trong `ORDER BY p.created_at DESC` và lọc khoảng ngày báo cáo (`/reports/payments`, `/sessions/close`) nhưng không có Index.
   - `item_notes(apply_to, category_id)` không có Index.

### 3.3. Kiểm toán Unique Constraint & Xung đột Xóa mềm (Hạng mục #7)
Toàn DB hiện có **9 `UNIQUE` constraints**: `roles(role_name)`, `users(email)`, `permissions(permission_code)`, `products(product_code)`, `dining_tables(area_id, table_name)`, `customers(phone)`, `orders(order_code)`, `store_settings(setting_key)`, `coupons(code)`, `reservations(reservation_code)`, `sale_screen_layout(page_no, position)` *(tổng 11 unique indexes không tính PK; lưu ý 2 bảng không xóa mềm là `orders`, `reservations`)*.
- **`[DB-BUG-03]` Xung đột Nghiêm trọng giữa `UNIQUE` và Soft Delete (`deleted_at`):**
  4 bảng có cơ chế xóa mềm (`products`, `dining_tables`, `customers`, `coupons`) lại đặt ràng buộc `UNIQUE` cứng không kèm `deleted_at`! Khi nhân viên xóa mềm `"Bàn 01"` (`deleted_at = NOW()`), mã giảm giá `"TET2027"`, mã món `"SIG-001"` hoặc khách hàng có SĐT `"0909123456"`, bản ghi cũ vẫn nằm trong bảng nên **hệ thống từ chối vĩnh viễn việc tạo mới lại tên bàn / mã coupon / mã món / SĐT đó** (`Duplicate entry`) cho đến khi vào Thùng rác xóa cứng!
- **Thiếu `UNIQUE` chống trùng tên danh mục:** Các bảng `categories`, `table_areas`, `tax_rates`, `payment_methods`, `spices` không có ràng buộc chống trùng tên.

### 3.4. Default Value & Null / Not Null (Hạng mục #8 & #9)
- **`[DB-BUG-04]` Mâu thuẫn trực tiếp giữa `CREATE TABLE` (`NOT NULL`) và `_ensureNullableColumn` (`NULL`):**
  Trong [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L751-L843), 4 cột `products.category_id`, `dining_tables.area_id`, `order_items.product_id`, `payments.method_id` được khai báo `BIGINT NOT NULL`, nhưng ngay dòng `#L1097-L1100` hàm `_ensureNullableColumn` lại chạy `ALTER TABLE ... MODIFY COLUMN ... BIGINT NULL` để phục vụ xóa vĩnh viễn! Đặc biệt trên `products`, việc nới sang `NULL` kết hợp thiếu validate khiến `POST /products` có thể tạo món ăn không thuộc bất kỳ danh mục nào (`category_id = NULL`).
- **`orders.cashier_id BIGINT NOT NULL` gây sai lệch dữ liệu đơn khách tự đặt:** Vì `cashier_id` bắt buộc `NOT NULL`, `POST /public/orders` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5593-L5605)) phải lấy đại `user_id` của tài khoản Admin gán làm thu ngân cho đơn khách tự quét QR trên Web!
- **Cột cờ Boolean cho phép `NULL`:** Hầu hết các cột `TINYINT(1)` (`is_active`, `is_available`, `is_featured`, `chef_recommended`, `is_approved`) đều là `NULL DEFAULT 1/0` thay vì `NOT NULL`, buộc SQL phải dùng `COALESCE(col, TRUE)` ở mọi nơi.

---

## 4. Bảng Chưa Sử Dụng & Trường Dữ Liệu Chưa Sử Dụng (Hạng mục #15 & #16)

### 4.1. Phân loại 11 Bảng Không Hoạt Động hoặc Chỉ Hoạt Động Một Chiều (Hạng mục #15)

| Nhóm phân loại | Tên bảng MySQL | Số dòng hiện tại | Tình trạng thực tế trong Mã nguồn |
| :--- | :--- | :---: | :--- |
| **A. Bảng chết hoàn toàn (`0` câu lệnh SQL ngoài DDL)** | `schema_versions` | `0` | Tạo tại `server.dart:686`, bị bỏ hoang (hệ thống lưu cờ migration vào `store_settings`). |
| **A. Bảng chết hoàn toàn** | `void_reasons` | `0` | Tạo tại `server.dart:855`, **không bao giờ được truy vấn**! Endpoint `/void-reasons` (`server.dart:3855`) thực chất truy vấn bảng `deleted_records`. |
| **A. Bảng chết hoàn toàn** | `order_item_voids` | `0` | Tạo tại `server.dart:962`, không có bất kỳ API hủy món lẻ nào sử dụng. |
| **A. Bảng chết hoàn toàn** | `refunds` | `0` | Tạo tại `server.dart:974`, không có bất kỳ API hoàn tiền nào sử dụng. |
| **B. Bảng nối M:N / Phụ chưa từng có lệnh `INSERT`** | `product_spices` | `0` | Chỉ có `SELECT`/`DELETE` trong phần dọn thùng rác (`server.dart:3628, 4077`); **không có lệnh `INSERT`** nào khi thêm/sửa món ăn hay gia vị! |
| **B. Bảng phụ chưa từng có lệnh `INSERT`** | `product_images` | `0` | `GET /public/products/<id>` có đọc để tạo `gallery`, nhưng `POST/PUT /products` **không bao giờ ghi vào `product_images`**! |
| **C. Bảng chỉ ghi — không có API đọc (`Write-Only Sink`)** | `activity_logs` | `52` | Có 5 chỗ `INSERT`, nhưng `0` câu lệnh `SELECT` trên toàn Backend. |
| **C. Bảng chỉ ghi — không có API đọc** | `inventory_transactions` | `29` | Chỉ ghi `'SALE'` khi thanh toán đơn; `0` câu lệnh `SELECT` báo cáo thẻ kho; các giá trị enum `'IN'`, `'OUT'`, `'ADJUST'` không bao giờ được dùng. |
| **C. Bảng chỉ ghi — không có API đọc** | `backup_logs` | `0` | `POST /backups` có ghi log, nhưng `GET /backups` quét thư mục đĩa `/backups` chứ không đọc bảng này. |
| **D. Bảng có API nhưng UI không sử dụng** | `work_sessions` | `0` | Có API `/sessions/*` nhưng giao diện Admin/POS không gọi. |
| **D. Bảng có API cài đặt nhưng POS không đọc** | `sale_screen_layout` | `0` | Trang cài đặt `/layout` ghi vào bảng này, nhưng màn hình bán hàng `pos_home_page.dart` chỉ đọc `/products` và `/categories`, **không đọc `/layout`**! |

### 4.2. Các Trường Dữ liệu (Columns) Chưa Được Sử Dụng hoặc Bỏ Không (Hạng mục #16)
Ngoài toàn bộ `21` cột thuộc 6 bảng nhóm A & B ở trên, trong các bảng đang hoạt động còn có **11 cột dư thừa hoặc bị bỏ rơi**:
1. `contact_messages.replied_by`: Không nằm trong mảng `fields` của `crud('contacts')` và không có FK → luôn luôn `NULL`.
2. `contact_messages.admin_reply_note`: Không có giao diện nhập trên `contacts_page.dart` (`canWrite: false`).
3. `payments.transaction_code`: Không có chỗ truyền trong `_checkoutOrderAtomic` (`POST /orders/<id>/checkout`, `POST /tables/<id>/checkout`) → luôn luôn `NULL` trên cả 28 giao dịch thanh toán!
4. `orders.status` các giá trị `'CONFIRMED'`, `'PREPARING'`, `'SERVED'` & `order_items.status` các giá trị `'PREPARING'`, `'SERVED'`, `'CANCELLED'`: Không có màn hình Bếp (KDS) hay API cập nhật tiến độ chế biến món → đơn chỉ nhảy thẳng từ `'OPEN'` sang `'COMPLETED'`!
5. `products.low_stock_threshold` & `products.cost_price`: Có lưu qua form CRUD Sản phẩm nhưng không có bất kỳ truy vấn cảnh báo sắp hết hàng hay báo cáo lợi nhuận gộp (`price - cost_price`) nào sử dụng.
6. `reservations.duration_minutes`: Có đọc để tính trùng giờ (`COALESCE(duration_minutes, 120)`), nhưng không có API nào cho phép khách hoặc Admin truyền/sửa thời lượng khác `120` phút.
7. `coupon_usages.used_at`, `users.updated_at`, `products.updated_at`, `reservations.updated_at`, `store_settings.updated_at`: Được MySQL tự sinh nhưng không được hiển thị hay lọc ở bất kỳ API báo cáo nào.

---

## 5. Đối chiếu Database ↔ Entity, Model, Repository & API

| Tầng Kiến trúc | Hiện trạng Đối chiếu với 40 Bảng MySQL | Các Lệch Pha Kiểu Dữ Liệu Điển Hình |
| :--- | :--- | :--- |
| **Backend Entity / Model / Repository (`myapp/backend`)** | **`0` class Entity/Model/Repository.** Backend ánh xạ trực tiếp `ResultRow` sang `Map<String, dynamic>` qua hàm `toJson()` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L425-L453)). | 1. Quên gọi `toJson()` ở `GET /settings` khiến kiểu `TEXT` (`Blob`) làm crash `HTTP 500`.<br>2. `DECIMAL(15,2)` của MySQL qua `mysql1` đôi lúc trả `double`, đôi lúc trả `String` (`"3904200.00"`).<br>3. `TINYINT(1)` trả số nguyên `0`/`1` thay vì `true`/`false` trong các API `crud()`, buộc Frontend phải tự viết hàm ép kiểu. |
| **Customer Web Models (`myapp/customer-web/src/types/models.ts`)** | Có **11 TypeScript Interfaces** (`StoreInfo`, `AreaInfo`, `ProductItem`, `ProductDetail`, `CategoryItem`, `ItemNote`, `HappyHourInfo`, `ReviewItem`, `CulinaryEvent`, `CouponItem`, `TimeSlotAvailability`, `ReservationRecord`). | Do `DECIMAL` và `TINYINT(1)` từ Backend trả về hỗn hợp `string \| number \| boolean`, `Customer Web` phải bọc `Number(...)` và ép kiểu phòng thủ trên giao diện để tránh lỗi cộng chuỗi tiền tệ. |
| **Admin Flutter Models (`myapp/frontend/lib/`)** | **Không dùng Model class**, đọc trực tiếp `Map<String, dynamic>` trong từng Widget. | Phải dùng `double.tryParse('${row['price']}')` và `_isTrue(row['is_active'])` lặp lại trên hàng chục màn hình. |


---

<!-- Nguồn thành phần 2/4: DATABASE_RELATIONSHIPS.md -->

# DATABASE RELATIONSHIPS — KIỂM TOÁN QUAN HỆ & KHÓA NGOẠI (GIAI ĐOẠN 7)

> [!IMPORTANT]
> Báo cáo này phân tích toàn bộ **40 ràng buộc khóa ngoại (`FOREIGN KEY`)** thực tế trong `INFORMATION_SCHEMA.KEY_COLUMN_USAGE` & `REFERENTIAL_CONSTRAINTS`, sơ đồ quan hệ thực thể (ERD), các vòng lặp tham chiếu chéo và **8 cột tham chiếu logic bị thiếu Foreign Key** trong schema `restaurant_pos`.

---

## 1. Sơ đồ Quan hệ Thực thể Tổng thể (Mermaid ERD — Hạng mục #5)

```mermaid
erDiagram
    users ||--o{ user_roles : "M:N via"
    roles ||--o{ user_roles : "assigned to"
    roles ||--o{ role_permissions : "M:N via"
    permissions ||--o{ role_permissions : "granted to"

    tax_rates ||--o{ categories : "tax_rate_id (SET NULL)"
    categories ||--o{ categories : "parent_id (Self 1:N)"
    categories ||--o{ products : "category_id (NO ACTION)"
    products ||--o{ product_images : "CASCADE"
    products ||--o{ product_spices : "CASCADE"
    spices ||--o{ product_spices : "CASCADE"
    products ||--o{ happy_hour_products : "CASCADE"
    happy_hours ||--o{ happy_hour_products : "CASCADE"
    products ||--o{ sale_screen_layout : "CASCADE"

    table_areas ||--o{ dining_tables : "area_id (NO ACTION)"
    table_areas ||--o{ reservations : "area_id (SET NULL)"
    dining_tables ||--o{ reservations : "table_id (SET NULL)"
    customers ||--o{ reservations : "customer_id (SET NULL)"
    users ||--o{ reservations : "confirmed_by (SET NULL)"
    reservations ||--o{ reservation_items : "CASCADE"
    products ||--o{ reservation_items : "product_id (SET NULL)"

    dining_tables ||--o{ orders : "table_id (NO ACTION)"
    customers ||--o{ orders : "customer_id (NO ACTION)"
    users ||--o{ orders : "cashier_id (NO ACTION)"
    orders ||--o| reservations : "seated_order_id (SET NULL)"
    orders ||--o{ order_items : "CASCADE"
    products ||--o{ order_items : "product_id (NO ACTION)"

    orders ||--o{ payments : "order_id (NO ACTION)"
    payment_methods ||--o{ payments : "method_id (NO ACTION)"
    coupons ||--o{ coupon_usages : "coupon_id (NO ACTION)"
    orders ||--o{ coupon_usages : "order_id (NO ACTION)"
    customers ||--o{ coupon_usages : "customer_id (NO ACTION)"

    products ||--o{ inventory_transactions : "product_id (NO ACTION)"
    users ||--o{ work_sessions : "user_id (NO ACTION)"
    users ||--o{ activity_logs : "user_id (SET NULL)"
```

---

## 2. Phân loại Bản chất Quan hệ Giữa Các Bảng (Hạng mục #5)

1. **Quan hệ Nhiều – Nhiều (`M:N` qua 4 bảng trung gian có khóa chính kép):**
   - `users` ↔ `roles` qua `user_roles(user_id, role_id)` *(mặc dù DB hỗ trợ M:N, code `/employees` đang ép mỗi user chỉ giữ 1 role duy nhất)*.
   - `roles` ↔ `permissions` qua `role_permissions(role_id, permission_id)`.
   - `happy_hours` ↔ `products` qua `happy_hour_products(happy_hour_id, product_id)`.
   - `products` ↔ `spices` qua `product_spices(product_id, spice_id)` *(chưa có luồng ghi dữ liệu)*.
2. **Quan hệ Tự tham chiếu Phân cấp (`Self-Referencing 1:N`):**
   - `categories.parent_id` → `categories.category_id` (`ON DELETE SET NULL`), được Backend giới hạn tối đa 2 cấp cha–con tại `server.dart#L3239-L3257`.
3. **Quan hệ Tham chiếu Chéo Hai Chiều (`Bidirectional Link` giữa Đặt bàn & Đơn POS):**
   - `reservations.seated_order_id` → `orders.order_id` *(có FK `ON DELETE SET NULL`)* **VÀ** `orders.reservation_id` → `reservations.reservation_id` *(không có FK, thêm bằng `ALTER TABLE ADD COLUMN` tại `luxury_module.dart:147`)*. Hai cột này lưu cùng một mối liên kết `1:1` theo hai chiều ngược nhau, dễ phát sinh lệch dữ liệu nếu chỉ cập nhật một phía.
4. **9 Bảng Độc lập (`0` Foreign Keys đi ra và `0` Foreign Keys trỏ vào):**
   - `contact_messages`, `customer_reviews`, `culinary_events`, `store_settings`, `deleted_records`, `devices`, `backup_logs`, `item_notes` *(thiếu FK `category_id`)*, `schema_versions`.

---

## 3. Danh mục Đầy đủ 40 Foreign Keys Thực tế trong MySQL (Hạng mục #4)

*(Tất cả `40/40` Foreign Keys đều có `ON UPDATE NO ACTION`)*

| # | Bảng con (`Child Table`) | Cột khóa ngoại | Tên Constraint | Bảng cha (`Parent Table.Column`) | `ON DELETE` | Nhận xét Toàn vẹn Tham chiếu |
| :---: | :--- | :--- | :--- | :--- | :---: | :--- |
| 1 | `activity_logs` | `user_id` | `activity_logs_ibfk_1` | `users.user_id` | `SET NULL` | An toàn khi xóa nhân viên. |
| 2 | `categories` | `parent_id` | `categories_ibfk_1` | `categories.category_id` | `SET NULL` | Tự động nâng danh mục con lên cấp gốc nếu xóa cha. |
| 3 | `categories` | `tax_rate_id` | `categories_ibfk_2` | `tax_rates.tax_rate_id` | `SET NULL` | An toàn khi xóa mức thuế. |
| 4 | `coupon_usages` | `coupon_id` | `coupon_usages_ibfk_1` | `coupons.coupon_id` | `NO ACTION` | Phải xóa tay trong `DELETE /void-reasons/<id>`. |
| 5 | `coupon_usages` | `order_id` | `coupon_usages_ibfk_2` | `orders.order_id` | `NO ACTION` | Giữ lịch sử đơn hàng. |
| 6 | `coupon_usages` | `customer_id` | `coupon_usages_ibfk_3` | `customers.customer_id` | `NO ACTION` | Cột cho phép `NULL` nhưng FK lại đặt `NO ACTION` thay vì `SET NULL`! |
| 7 | `dining_tables` | `area_id` | `dining_tables_ibfk_1` | `table_areas.area_id` | `NO ACTION` | Cột đã đổi sang `NULL` nhưng FK vẫn là `NO ACTION`! |
| 8 | `happy_hour_products` | `happy_hour_id` | `happy_hour_products_ibfk_1` | `happy_hours.happy_hour_id` | `CASCADE` | Tự động dọn bảng nối. |
| 9 | `happy_hour_products` | `product_id` | `happy_hour_products_ibfk_2` | `products.product_id` | `CASCADE` | Tự động dọn bảng nối. |
| 10 | `inventory_transactions` | `product_id` | `inventory_transactions_ibfk_1` | `products.product_id` | `NO ACTION` | Chặn xóa cứng món ăn nếu không xóa lịch sử kho trước. |
| 11 | `order_item_voids` | `order_item_id` | `order_item_voids_ibfk_1` | `order_items.order_item_id` | `NO ACTION` | *(Bảng chết)* — Chặn cascade xóa `orders -> order_items` nếu có dữ liệu! |
| 12 | `order_item_voids` | `reason_id` | `order_item_voids_ibfk_2` | `void_reasons.reason_id` | `NO ACTION` | *(Bảng chết)* |
| 13 | `order_item_voids` | `user_id` | `order_item_voids_ibfk_3` | `users.user_id` | `NO ACTION` | *(Bảng chết)* |
| 14 | `order_items` | `order_id` | `order_items_ibfk_1` | `orders.order_id` | `CASCADE` | Chuẩn hóa đơn – dòng chi tiết. |
| 15 | `order_items` | `product_id` | `order_items_ibfk_2` | `products.product_id` | `NO ACTION` | Cột đã đổi sang `NULL` nhưng FK vẫn là `NO ACTION` thay vì `SET NULL`! |
| 16 | `orders` | `table_id` | `orders_ibfk_1` | `dining_tables.table_id` | `NO ACTION` | Chặn xóa cứng bàn nếu không tách `table_id = NULL` trước. |
| 17 | `orders` | `customer_id` | `orders_ibfk_2` | `customers.customer_id` | `NO ACTION` | Cột `NULL` nhưng FK `NO ACTION`. |
| 18 | `orders` | `cashier_id` | `orders_ibfk_3` | `users.user_id` | `NO ACTION` | Bảo vệ lịch sử thu ngân. |
| 19 | `payments` | `order_id` | `payments_ibfk_1` | `orders.order_id` | `NO ACTION` | Bảo vệ lịch sử giao dịch tiền tệ. |
| 20 | `payments` | `method_id` | `payments_ibfk_2` | `payment_methods.method_id` | `NO ACTION` | Cột đã đổi sang `NULL` nhưng FK vẫn là `NO ACTION`! |
| 21 | `product_images` | `product_id` | `product_images_ibfk_1` | `products.product_id` | `CASCADE` | Chuẩn. |
| 22 | `product_spices` | `product_id` | `product_spices_ibfk_1` | `products.product_id` | `CASCADE` | Chuẩn. |
| 23 | `product_spices` | `spice_id` | `product_spices_ibfk_2` | `spices.spice_id` | `CASCADE` | Chuẩn. |
| 24 | `products` | `category_id` | `products_ibfk_1` | `categories.category_id` | `NO ACTION` | Cột đã đổi sang `NULL` nhưng FK vẫn là `NO ACTION`! |
| 25 | `refunds` | `payment_id` | `refunds_ibfk_1` | `payments.payment_id` | `NO ACTION` | *(Bảng chết)* |
| 26 | `refunds` | `reason_id` | `refunds_ibfk_2` | `void_reasons.reason_id` | `NO ACTION` | *(Bảng chết)* |
| 27 | `refunds` | `user_id` | `refunds_ibfk_3` | `users.user_id` | `NO ACTION` | *(Bảng chết)* |
| 28 | `reservation_items` | `reservation_id` | `reservation_items_ibfk_1` | `reservations.reservation_id` | `CASCADE` | Chuẩn. |
| 29 | `reservation_items` | `product_id` | `reservation_items_ibfk_2` | `products.product_id` | `SET NULL` | Thiết kế tốt (giữ lại `product_name` lịch sử). |
| 30 | `reservations` | `customer_id` | `reservations_ibfk_1` | `customers.customer_id` | `SET NULL` | Thiết kế tốt. |
| 31 | `reservations` | `area_id` | `reservations_ibfk_2` | `table_areas.area_id` | `SET NULL` | Thiết kế tốt. |
| 32 | `reservations` | `table_id` | `reservations_ibfk_3` | `dining_tables.table_id` | `SET NULL` | Thiết kế tốt. |
| 33 | `reservations` | `seated_order_id` | `reservations_ibfk_4` | `orders.order_id` | `SET NULL` | Thiết kế tốt. |
| 34 | `reservations` | `confirmed_by` | `reservations_ibfk_5` | `users.user_id` | `SET NULL` | Thiết kế tốt. |
| 35 | `role_permissions` | `role_id` | `role_permissions_ibfk_1` | `roles.role_id` | `CASCADE` | Chuẩn. |
| 36 | `role_permissions` | `permission_id` | `role_permissions_ibfk_2` | `permissions.permission_id` | `CASCADE` | Chuẩn. |
| 37 | `sale_screen_layout` | `product_id` | `sale_screen_layout_ibfk_1` | `products.product_id` | `CASCADE` | Chuẩn. |
| 38 | `user_roles` | `user_id` | `user_roles_ibfk_1` | `users.user_id` | `CASCADE` | Chuẩn. |
| 39 | `user_roles` | `role_id` | `user_roles_ibfk_2` | `roles.role_id` | `CASCADE` | Chuẩn. |
| 40 | `work_sessions` | `user_id` | `work_sessions_ibfk_1` | `users.user_id` | `NO ACTION` | Bảo vệ lịch sử ca làm việc. |

---

## 4. Phát hiện 8 Cột Tham chiếu Thiếu Foreign Key (`[DB-BUG-05]`)

Rà soát toàn bộ các cột hậu tố `_id` và `*_by` trong 40 bảng phát hiện **8 mối liên kết tham chiếu không có ràng buộc `FOREIGN KEY` ở tầng MySQL**:

| # | Bảng & Cột thiếu FK | Bảng đích lẽ ra phải tham chiếu | Nguyên nhân & Hệ quả Rủi ro |
| :---: | :--- | :--- | :--- |
| 1 | `orders.reservation_id` | `reservations(reservation_id)` | Thêm muộn bằng `_ensureColumn` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L147)) không kèm `ADD CONSTRAINT` hay `INDEX` → có thể chứa ID đặt bàn mồ côi. |
| 2 | `item_notes.category_id` | `categories(category_id)` | Khai báo tại `server.dart:906` không có `FOREIGN KEY` → xóa vĩnh viễn danh mục không tự dọn `category_id` trong ghi chú món (đã phải chữa cháy thủ công ở dòng `4090`). |
| 3 | `inventory_transactions.order_id` | `orders(order_id)` | Khai báo tại `server.dart:991` chỉ đặt FK cho `product_id` mà bỏ quên `order_id`! |
| 4 | `contact_messages.replied_by` | `users(user_id)` | Khai báo tại `luxury_module.dart:110` không gắn FK tới `users` (và cũng chưa có code ghi). |
| 5 | `backup_logs.created_by` | `users(user_id)` | Khai báo tại `server.dart:1011` không gắn FK tới `users`. |
| 6 | `deleted_records.deleted_by` | `users(user_id)` | Khai báo tại `server.dart:1037` không gắn FK `ON DELETE SET NULL` tới `users`. |
| 7 | `activity_logs.entity_id` | Đa hình theo `entity_type` | Thiết kế Polymorphic Association (`entity_type` + `entity_id`) không thể đặt FK cứng, đồng thời thiếu `INDEX(entity_type, entity_id)` khiến câu lệnh `DELETE FROM activity_logs WHERE entity_type=? AND entity_id=?` (`p0_critical_test.dart:356`) phải quét toàn bảng (`Full Table Scan`). |
| 8 | `deleted_records.entity_id` | Đa hình theo `table_name` | Thiết kế Polymorphic Trash Bin; đã có `INDEX(entity_path, entity_id)` hợp lý. |

---

## 5. Rủi ro Bất đồng bộ giữa Soft-Delete (`deleted_at`) và Foreign Keys

Trong MySQL, `FOREIGN KEY` chỉ kích hoạt khi chạy lệnh `DELETE` vật lý, **hoàn toàn không kích hoạt khi xóa mềm (`UPDATE ... SET deleted_at = NOW()`)**! Rà soát mã nguồn phát hiện:
1. Khi xóa mềm một Khu vực (`DELETE /areas/<id>`), các bàn `dining_tables` thuộc khu vực đó vẫn giữ nguyên `deleted_at IS NULL` và `area_id` cũ (trên `GET /public/tables` chúng bị biến thành `area_name = ''` do `LEFT JOIN ... AND a.deleted_at IS NULL`).
2. Khi kiểm tra quan hệ trước khi xóa cứng trong Thùng rác (`inspectEntityRelations`, [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3554-L3853)), Backend chỉ đếm liên kết với `orders`, `order_items`, `products`, `dining_tables`, `coupon_usages` mà **quên hoàn toàn `reservations` và `reservation_items`**, dẫn tới cảnh báo "Không có dữ liệu liên quan" thiếu chính xác cho các bàn/khu vực/món ăn đã có lịch đặt bàn!


---

<!-- Nguồn thành phần 3/4: DATABASE_QUERY_AUDIT.md -->

# DATABASE QUERY & TRANSACTION AUDIT — KIỂM TOÁN TRUY VẤN SQL & TRANSACTION (GIAI ĐOẠN 7)

> [!IMPORTANT]
> Báo cáo này rà soát toàn bộ các câu lệnh SQL (`~115` truy vấn `SELECT`, `INSERT`, `UPDATE`, `DELETE`) và toàn bộ các khối giao dịch (`db.transaction`) trong [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart) và [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart) (Hạng mục #11 & #12).

---

## 1. Kiểm toán Các Truy vấn SQL (Hạng mục #11)

### 1.1. Đánh giá Bảo mật SQL Injection (`Parameterized` vs `Identifier Interpolation`)
- **Truy vấn giá trị đầu vào (`PASS`):** `100%` giá trị người dùng nhập (`email`, `q`, `price`, `guest_name`, `order_code`, ...) đều được truyền qua mảng tham số dấu hỏi `?` (`<Object?>[...]`) của thư viện `mysql1`.
- **Ghép chuỗi định danh tên bảng/cột (`Cần lưu ý — [SQL-RISK-01]`):**
  1. Trong `crud()` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1469-L1664)): Tên bảng `$table`, khóa chính `$pk` và danh sách cột `$fields` được ghép chuỗi trực tiếp vào SQL, nhưng an toàn vì chỉ nhận hằng số cứng từ code lúc khởi động.
  2. Trong `POST /void-reasons/<id>/restore` ([#L3969](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3969)) và `DELETE /void-reasons/<id>` ([#L4158](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4158)): Backend đọc `table_name` và `pk_col` từ bảng `deleted_records` rồi ghép thẳng vào `'UPDATE $tableName SET deleted_at = NULL WHERE $pkCol = ?'` và `'DELETE FROM $tableName WHERE $pkCol = ?'`. Mặc dù có kiểm tra `_entityLabels.containsKey(entityPath)`, code **không đối chiếu trực tiếp `tableName` và `pkCol` với bảng ánh xạ trắng** — nếu dữ liệu trong `deleted_records` bị sửa đổi (ví dụ qua file `.sql` restore), câu lệnh này sẽ thực thi trên bảng bất kỳ.

### 1.2. 5 Điểm Nghẽn Hiệu Năng Truy vấn SQL (`[SQL-PERF-01]` → `[SQL-PERF-05]`)

| Mã vấn đề | Dạng Anti-Pattern | Vị trí Mã nguồn | Phân tích Chi tiết & Tác động Khi Dữ liệu Lớn |
| :---: | :--- | :--- | :--- |
| **`SQL-PERF-01`** | **Correlated Subquery lặp trên từng dòng sản phẩm** | `server.dart`: [#L3277](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3277), [#L5163](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5163)<br>`luxury_module.dart`: [#L957](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L957), [#L1070](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1070) | Cả 4 API tải thực đơn đều nhúng subquery tương quan `SELECT SUM(oi.quantity) FROM order_items oi JOIN orders o ... WHERE oi.product_id = p.product_id AND o.status NOT IN ('COMPLETED','CANCELLED')` ngay trong danh sách `SELECT` của bảng `products`. Nếu thực đơn có 200 món, MySQL phải thực thi lặp phép tổng hợp cho từng món thay vì 1 lần `LEFT JOIN (...) GROUP BY product_id`. |
| **`SQL-PERF-02`** | **Truy vấn `N+1` trong vòng lặp `for` khi tạo đơn / đặt bàn** | `server.dart`: [#L2622](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2622), [#L2862](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2862), [#L5390](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5390), [#L5662](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5662)<br>`luxury_module.dart`: [#L1291](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1291), [#L2043](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L2043) | Một đơn hàng 10 món sẽ bắn 10 câu `SELECT ... FROM products WHERE product_id = ?` rời nhau + 10 câu khóa kho `FOR UPDATE` + 10 câu `INSERT INTO order_items` (tổng >30 round-trips qua hàng đợi kết nối đơn `Db._tail`) thay vì gom `WHERE product_id IN (...)` và multi-row `INSERT`. |
| **`SQL-PERF-03`** | **Hàm bọc cột Index (`Non-SARGable`) & Wildcard đầu chuỗi** | `server.dart`: [#L1475](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1475), [#L4883](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4883), [#L5124](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5124) | 1. `GET /dashboard/summary` dùng `WHERE DATE(created_at) = CURDATE()` làm vô hiệu hóa hoàn toàn B-Tree Index trên cột `orders.created_at`!<br>2. Tìm kiếm từ khóa dùng `LOWER(col) LIKE '%q%'` trên cột `utf8mb4_0900_ai_ci` (vốn đã không phân biệt hoa/thường), buộc MySQL quét toàn bảng (`Full Table Scan`). |
| **`SQL-PERF-04`** | **Truy vấn không giới hạn `LIMIT` (`Unbounded SELECT *`)** | `server.dart`: [#L1486](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1486), [#L3879](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3879), [#L4360](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4360) | Toàn bộ 16 API `GET /<crud>` chạy `SELECT * FROM $table WHERE deleted_at IS NULL ORDER BY $pk DESC` **không có `LIMIT` hay phân trang** (`customers`, `contacts`, `products`, ...). Khi bảng `customers` hoặc `contact_messages` tăng lên hàng chục nghìn bản ghi, mỗi lần mở trang Admin sẽ nạp toàn bộ bảng lên RAM! |
| **`SQL-PERF-05`** | **Truy vấn RBAC lặp lại trên mỗi Request** | `server.dart`: [#L1336-L1432](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1336-L1432) | Mỗi request Admin gọi `_resolveActiveUser()` (1 câu `SELECT users JOIN user_roles`) rồi gọi tiếp `hasPermission()` (thêm 1 câu `SELECT user_roles JOIN role_permissions JOIN permissions`) — tốn 2 truy vấn DB tuần tự trước khi vào logic chính của API. |

---

## 2. Kiểm toán Quản lý Transaction & Xử lý Đồng thời (Hạng mục #12)

### 2.1. Kiến trúc Hàng đợi Kết nối Đơn (`Db._tail` — [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L468-L605))
- Toàn bộ hệ thống chỉ mở **1 kết nối TCP `MySqlConnection` duy nhất** và xếp hàng mọi câu SQL qua chuỗi Promise `Future<void> _tail`.
- **Ưu điểm tình cờ:** Không bao giờ xảy ra xung đột 2 kết nối của cùng Backend tranh chấp khóa InnoDB với nhau.
- **Nhược điểm chí mạng:**
  1. **Nghẽn cổ chai toàn cục (`Head-of-Line Blocking`):** Mọi thao tác đọc trang chủ của khách hàng đều phải đứng chờ sau các giao dịch ghi POS.
  2. **Bẫy Deadlock tiềm ẩn:** Trong `db.transaction((DbTx tx) => ...)`, khóa `_tail` đang bị giữ bởi chính transaction đó. Nếu lập trình viên gọi nhầm `await db.q(...)` thay vì `await tx.q(...)` bên trong thân callback, hàm `db.q` sẽ xếp hàng sau `_tail` trong khi `_tail` chờ `db.q` hoàn tất → **treo cứng toàn bộ máy chủ vĩnh viễn**!

### 2.2. Ma trận Kiểm toán Toàn bộ Các Luồng Giao dịch (`Transaction Matrix`)

| Luồng Nghiệp vụ / Endpoint | Vị trí Code | Có bọc `db.transaction`? | Có khóa `FOR UPDATE`? | Kết quả Kiểm toán Toàn vẹn Giao dịch |
| :--- | :--- | :---: | :---: | :--- |
| **Tạo đơn POS (`POST /orders`)** | `server.dart#L2800-L2915` | **CÓ** | **CÓ** (`products`, `coupons`) | **ĐẠT** (nhưng nếu truyền kèm `checkout_method_id`, bước tạo đơn và bước `_checkoutOrderAtomic` chạy trong **2 transaction nối tiếp nhau** thay vì 1 transaction duy nhất — nếu bước thanh toán thất bại, đơn `OPEN` vẫn đã được tạo!). |
| **Đặt đơn Khách (`POST /public/orders`)** | `server.dart#L5590-L5696` | **CÓ** | **CÓ** (`products`, `coupons`) | **ĐẠT:** Rollback sạch nếu hết tồn kho hoặc mã giảm giá hết lượt. |
| **Thanh toán 1 đơn (`_checkoutOrderAtomic`)** | `server.dart#L2055-L2205` | **CÓ** | **CÓ** (`orders`, `products`) | **THIẾU BƯỚC (`[TX-BUG-01]`):** Không cập nhật `reservations.status = 'COMPLETED'` trong cùng transaction khi đơn gắn với phiếu đặt bàn! |
| **Thanh toán cả bàn (`POST /tables/<id>/checkout`)** | `server.dart#L3055-L3075` | **RỜI RẠC** | Từng đơn lẻ | **LỖI NGUYÊN TỬ (`[TX-BUG-02]`):** Gọi `_checkoutOrderAtomic` bên trong vòng lặp `for (final row in openOrders)`. Nếu một bàn có 2 đơn `OPEN` và đơn thứ 2 bị lỗi thiếu kho khi chốt, **đơn thứ 1 đã `COMMIT` thành công không thể rollback**, khiến bàn rơi vào trạng thái thanh toán dở dang! |
| **Nhận khách đặt bàn sang POS (`POST /reservations/<id>/seat`)** | `luxury_module.dart#L1988-L2154` | **MỘT PHẦN** | Chỉ `dining_tables` | **LỖI ĐỒNG THỜI (`[TX-BUG-03]`):**<br>1. Đọc & kiểm tra `reservations.status` **ngoài** transaction (`#L1988-L2000`), không `SELECT ... FROM reservations WHERE reservation_id=? FOR UPDATE` bên trong transaction!<br>2. Không khóa & kiểm tra tồn kho (`_assertAndLockAvailableStockInTx`) cho các món đặt trước khi chuyển sang `order_items`! |
| **Đặt bàn trực tuyến (`POST /public/reservations`)** | `luxury_module.dart#L1348-L1416` | **CÓ** | Không khóa slot | **RỦI RO OVERBOOKING (`[TX-BUG-04]`):** Bước kiểm tra khung giờ trống `_computeReservationAvailability` chạy **ngoài** transaction mà không có khóa bàn/khung giờ, cho phép 2 request đồng thời cùng vượt qua bước kiểm tra ghế trống cuối cùng. |
| **Admin tạo đặt bàn (`POST /reservations`)** | `luxury_module.dart#L1776-L1805` | **KHÔNG** | Không | **LỖI (`[TX-BUG-05]`):** `INSERT INTO reservations` và `UPDATE dining_tables SET status = 'RESERVED'` chạy rời ngoài transaction. |
| **Tạo / Sửa nhân viên (`POST/PUT /employees`)** | `server.dart#L4411-L4423`, `#L4532-L4542` | **KHÔNG** | Không | **LỖI (`[TX-BUG-06]`):** `INSERT/UPDATE users` và `DELETE/INSERT user_roles` chạy ngoài transaction — lỗi bước sau sẽ để lại nhân viên không có vai trò (`0` dòng trong `user_roles`). |
| **Đồng bộ món Giờ vàng (`happy-hours afterSave`)** | `server.dart#L3443-L3457` | **KHÔNG** | Không | **LỖI (`[TX-BUG-07]`):** `DELETE FROM happy_hour_products` rồi lặp `INSERT IGNORE` chạy ngoài transaction sau khi `happy_hours` đã lưu xong. |
| **Xóa vai trò (`DELETE /roles/<id>`) & Lưu cài đặt (`PUT /settings`)** | `server.dart#L4348`, `#L4654` | **KHÔNG** | Không | **LỖI (`[TX-BUG-08]`):** Nhiều câu lệnh `DELETE` / `INSERT ON DUPLICATE KEY UPDATE` liên tiếp không bọc trong `db.transaction`. |
| **Xóa mềm & Xóa vĩnh viễn (`crud DELETE`, `DELETE /void-reasons/<id>`)** | `server.dart#L1661`, `#L4059` | **CÓ** | Không | **ĐẠT** về mặt bọc transaction. |


---

<!-- Nguồn thành phần 4/4: DATA_INTEGRITY_REPORT.md -->

# DATA INTEGRITY REPORT — BÁO CÁO TOÀN VẸN DỮ LIỆU & ĐỐI CHIẾU LƯU TRỮ (GIAI ĐOẠN 7)

> [!IMPORTANT]
> Báo cáo này tổng hợp kết quả kiểm tra trực tiếp dữ liệu thật đang lưu trong 40 bảng của `restaurant_pos` bằng các truy vấn `SELECT` chỉ đọc (Hạng mục #13, #14) kết hợp kiểm toán luồng ghi dữ liệu của toàn bộ API Backend (Hạng mục #17, #18). **Tuyệt đối không chỉnh sửa dữ liệu Database.**

---

## 1. Kiểm tra Dữ liệu Bị Trùng Lặp (Hạng mục #13)

Thực thi 7 truy vấn gom nhóm chuẩn hóa (`LOWER(TRIM(...)) HAVING COUNT(*) > 1`) trực tiếp trên dữ liệu hiện có của `restaurant_pos` ([stage7_deep_results.json](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/scratch/stage7_deep_results.json)):

| Đối tượng Kiểm tra Trùng lặp | Số bản ghi hiện có | Số nhóm bị trùng thực tế | Ràng buộc Bảo vệ ở Tầng DB | Đánh giá |
| :--- | :---: | :---: | :--- | :---: |
| Email nhân viên (`users.email`) | `2` | **`0`** | `UNIQUE (email)` | **PASS** |
| SĐT & Email khách hàng (`customers`) | `3` | **`0`** | `UNIQUE (phone)` *(thiếu `UNIQUE` trên `email`)* | **PASS (Dữ liệu)** |
| Mã món & Tên món đang bán (`products`) | `14` | **`0`** | `UNIQUE (product_code)` *(thiếu `UNIQUE` trên tên món)* | **PASS (Dữ liệu)** |
| Tên danh mục đang hoạt động (`categories`) | `8` | **`0`** | Không có `UNIQUE` | **RỦI RO CẤU TRÚC** |
| Khu vực (`table_areas`) & Bàn ăn (`dining_tables`) | `6` / `9` | **`0`** | Bàn có `UNIQUE (area_id, table_name)`; Khu vực không có `UNIQUE` | **RỦI RO KHU VỰC** |
| Mức thuế (`tax_rates`) & PT thanh toán (`payment_methods`) | `3` / `3` | **`0`** | Không có `UNIQUE` | **RỦI RO CẤU TRÚC** |
| Áp dụng trùng nhiều mã giảm giá trên 1 đơn (`coupon_usages.order_id`) | `2` | **`0`** | Không có `UNIQUE (order_id)` | **RỦI RO CẤU TRÚC** |

> [!WARNING]
> Mặc dù dữ liệu hiện tại trong DB có **`0` bản ghi trùng**, hệ thống vừa **thiếu `UNIQUE`** trên tên Danh mục / Khu vực / Thuế / Phương thức thanh toán / `coupon_usages(order_id)`, vừa mắc lỗi ngược lại là **đặt `UNIQUE` cứng không tính đến `deleted_at`** trên `products(product_code)`, `dining_tables(area_id, table_name)`, `customers(phone)` và `coupons(code)` khiến bản ghi đã xóa mềm khóa chết tên/mã của bản ghi mới (`[DB-BUG-03]`).

---

## 2. Kiểm tra Dữ liệu Không Hợp Lệ / Dị Thường Đang Tồn Tại Trong DB (Hạng mục #14)

### 2.1. Các Kiểm tra Đạt Chuẩn Toàn vẹn (`0` Lỗi Toán học / Mồ côi)
- **Cân đối công thức tiền đơn hàng (`28/28` đơn):** `0` đơn bị lệch `|(subtotal + tax_amount - discount_amount) - total_amount| > 1đ`.
- **Đối soát thanh toán (`28/28` đơn `COMPLETED`):** `100%` khớp tổng tiền `payments (status='SUCCESS') == orders.total_amount`.
- **Đối soát lượt dùng Coupon:** `coupons.used_count` (`2`) khớp tuyệt đối với `COUNT(*)` trong `coupon_usages` (`2`).
- **Tồn kho & Đơn giá (`14/14` món):** `0` món có giá bán, giá vốn hoặc tồn kho âm (`< 0`).
- **Khóa ngoại mồ côi & Bàn ăn:** `0` món mồ côi danh mục, `0` bàn mồ côi khu vực, `0` bàn bị lệch trạng thái `OCCUPIED` so với đơn `OPEN`, `2/2` nhân viên đều có đúng 1 vai trò hợp lệ, và `1/1` bản ghi trong `deleted_records` (`trash_id=18`) khớp đúng với dòng `happy_hours.happy_hour_id=2` (`deleted_at IS NOT NULL`).

### 2.2. Phát hiện 4 Bất Thường Dữ Liệu Thực Tế Đang Lưu Trong MySQL (`[DATA-ANOM-01]` → `[DATA-ANOM-04]`)

| Mã phát hiện | Mức độ | Bằng chứng Bản ghi Thực tế trong `restaurant_pos` | Nguyên nhân & Hệ quả Nghiệp vụ |
| :---: | :---: | :--- | :--- |
| **`DATA-ANOM-01`** | **High** | Bảng `reservations`: `reservation_id = 3` (`RSV-531075`, khách `huy`, bàn `#32`) đang mang **`status = 'SEATED'`**, trong khi đơn liên kết `seated_order_id = 51` (`POS-RSV-420639`) trong bảng `orders` đã **`status = 'COMPLETED'`** (đã thu đủ `772.200đ` lúc `11:23:54`) và bàn `#32` đã về `AVAILABLE`! | Hàm `_checkoutOrderAtomic` quên chuyển `reservations.status` sang `'COMPLETED'`. Hệ quả: Phiếu đặt bàn bị kẹt ở `'SEATED'` mãi mãi, làm thuật toán kiểm tra giờ trống vẫn tính bàn `#32` đang bận trong khung giờ đó và trang Tra cứu của khách vẫn báo *"Đang dùng bữa tại bàn"* dù đã thanh toán ra về! |
| **`DATA-ANOM-02`** | **Medium** | Bảng `orders`: **`23/28` đơn hàng mang mã `KH-...`** (khách tự đặt từ Customer Website) lại đang lưu **`order_source = 'POS'`** và **`cashier_id = 1`** (`Quản trị viên`)! | `POST /public/orders` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5632-L5647)) không truyền cột `order_source` (nên MySQL lấy `DEFAULT 'POS'`) và ép gán `cashier_id = 1`. Mọi thống kê phân tích kênh bán (`POS` vs `Web`) và doanh số theo thu ngân đều bị sai lệch! |
| **`DATA-ANOM-03`** | **Medium** | Bảng `orders`: **`21/28` đơn hàng có `client_token IS NULL`**, bao gồm cả 2 đơn `POS-RSV-...` chuyển từ phiếu đặt bàn trực tuyến (`order_source = 'WEB_PREORDER'`). | Khi khách tra cứu mã đặt bàn `RSV-531075`, hệ thống hiển thị mã hóa đơn `POS-RSV-420639`, nhưng vì `client_token` bị bỏ `NULL` lúc nhận bàn sang POS, khách bấm tra cứu `POS-RSV-420639` lập tức bị chặn **`403 Forbidden`**! |
| **`DATA-ANOM-04`** | **Low** | Bảng `coupons`: `coupon_id = 1` có mã **`code = '3'`** (chỉ 1 ký tự), `end_date = '2026-12-06'` (đã hết hạn) nhưng cờ **`is_active = 1`**; đồng thời bảng `store_settings` trộn lẫn 3 khóa cờ hệ thống nội bộ (`_rbac_defaults_v2`, `_rbac_luxury_v1`, `_luxury_gastronomy_seed_v1`) chung với dữ liệu cấu hình cửa hàng. | Dữ liệu cũ tạo trước khi siết độ dài mã coupon; `GET /settings` đọc toàn bộ `store_settings` không lọc tiền tố `_`. |

---

## 3. Các API Không Lưu Dữ Liệu Dù Trả Mã Thành Công (Hạng mục #17)

Rà soát mã nguồn và kết quả chạy thử nghiệm xác định **4 trường hợp API trả về `200 OK` / `201 Created` nhưng bỏ rơi dữ liệu hoặc không thực sự lưu xuống MySQL**:

1. **`PUT /<crud>/<id>` trên ID không tồn tại (cả 16 phân hệ CRUD — [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1606-L1620)):**
   - Ví dụ đã kiểm chứng thực tế: `PUT /products/999999` với `{"product_name": "Ghost"}` trả về **`200 {"message": "Đã cập nhật"}`**, nhưng `affectedRows = 0` — **không có bất kỳ dòng nào được lưu trong DB**!
2. **`PUT /settings` với khóa cấu hình ngoài danh sách cứng ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4606-L4665)):**
   - Mọi trường gửi lên không nằm trong mảng 10 khóa `allowedKeys` đều bị vòng lặp `continue` bỏ qua âm thầm và API vẫn trả **`200 {"message": "Đã lưu cấu hình"}`** mà không ghi gì xuống `store_settings`.
3. **Cơ chế lọc trắng `fields` của `crud()` âm thầm nuốt các trường quan hệ phụ ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1522-L1526), [#L1589-L1593](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1589-L1593)):**
   - Nếu client gửi danh sách ảnh phụ `gallery` / `images` hoặc danh sách gia vị `spices` vào `POST /products` hoặc `PUT /products/<id>`, `crud()` chỉ nhặt các cột trong mảng `fields` của bảng `products` và **bỏ rơi hoàn toàn dữ liệu ảnh phụ / gia vị**, khiến 2 bảng `product_images` (`0` dòng) và `product_spices` (`0` dòng) không bao giờ nhận được dữ liệu!
   - Tương tự, gửi `replied_by` vào `PUT /contacts/<id>` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L2204)) bị lọc bỏ hoàn toàn vì `replied_by` không có trong danh sách `fields`.
4. **`PUT /reservations/<id>` bỏ qua thông tin khách & ghi chú dị ứng ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1904-L1925)):**
   - Câu lệnh `UPDATE reservations` chỉ cập nhật `status, table_id, area_id, reservation_date, reservation_time, party_size, admin_note`. Nếu Admin gửi yêu cầu sửa `guest_name`, `guest_phone`, `guest_email`, `occasion`, `dietary_notes`, `special_requests` hoặc danh sách món đặt trước `items`, API vẫn trả **`200 Đã cập nhật lịch đặt bàn`** nhưng **không lưu bất kỳ thay đổi nào của các trường đó**!

---

## 4. Các Chức Năng Lưu Sai Hoặc Lưu Thiếu Dữ Liệu (Hạng mục #18)

| # | Chức năng / Endpoint | Dữ liệu bị lưu sai hoặc thiếu | Vị trí Mã nguồn |
| :---: | :--- | :--- | :--- |
| 1 | **Thanh toán đơn từ đặt bàn (`_checkoutOrderAtomic`)** | **Lưu thiếu trạng thái đặt bàn:** Chỉ chốt `orders.status = 'COMPLETED'` và trả bàn về `'AVAILABLE'`, quên cập nhật `reservations.status = 'COMPLETED'` cho phiếu đặt bàn gắn với đơn đó (đã gây ra lỗi thật trên `RSV-531075`). | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2164-L2198) |
| 2 | **Khách tự đặt món qua Web (`POST /public/orders`)** | **Lưu sai nguồn đơn & thu ngân + lưu thiếu khóa ngoại Coupon:**<br>• Không ghi `order_source = 'CUSTOMER_WEB'` → bị lưu nhầm thành `'POS'` trên cả 23 đơn khách.<br>• Gán cứng `cashier_id` của Admin vào đơn khách tự phục vụ.<br>• Bảng `orders` thiếu cột `coupon_id`, phải nối chuỗi văn bản `[Mã ưu đãi: ...]` vào trường `note` (`#L5625`). | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5593-L5648) |
| 3 | **Nhận khách đặt bàn vào POS (`POST /reservations/<id>/seat`)** | **Lưu thiếu & lệch giá:**<br>• Bỏ quên không sao chép `reservations.client_token` sang `orders.client_token`.<br>• Gán cứng `orders.discount_amount = 0`.<br>• Khi tạo `order_items`, code đọc lại `products.price` gốc (`#L2051`) thay vì lấy `reservation_items.unit_price` hoặc tính chiết khấu Giờ vàng đang mở! | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L2051-L2110) |
| 4 | **Khách đặt bàn kèm món trước (`POST /public/reservations`)** | **Lưu sai đơn giá giờ vàng:** Lưu `reservation_items.unit_price` bằng giá gốc trong bảng `products` (`#L1312`) thay vì giá ưu đãi Giờ vàng mà khách nhìn thấy trên màn hình chọn món. | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1291-L1319) |
| 5 | **Admin tạo phiếu đặt bàn (`POST /reservations`)** | **Lưu thiếu nhiều trường nghiệp vụ:** Không tự động liên kết/tạo `customer_id` theo SĐT (khác với `/public/reservations`), không lưu `dietary_notes`, và không hỗ trợ lưu danh sách món đặt trước `reservation_items`. | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1776-L1797) |
| 6 | **Điều chỉnh tồn kho sản phẩm (`PUT /products/<id>`)** | **Lưu thiếu nhật ký biến động kho:** Ghi đè trực tiếp cột `products.stock_quantity` nhưng không sinh bản ghi `'IN'`, `'OUT'` hay `'ADJUST'` trong bảng `inventory_transactions`, làm đứt gãy lịch sử kiểm kê kho. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3261-L3306) |
| 7 | **Thanh toán đơn hàng (`_checkoutOrderAtomic`)** | **Lưu thiếu mã giao dịch:** Cột `payments.transaction_code` luôn bị bỏ `NULL` ngay cả khi thanh toán qua Thẻ / Chuyển khoản / MoMo (`#L2167`). | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2164-L2172) |


---
