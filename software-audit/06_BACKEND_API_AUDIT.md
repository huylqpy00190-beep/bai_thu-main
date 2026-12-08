# 06_BACKEND_API_AUDIT — KIỂM TOÁN TOÀN DIỆN BACKEND & 120 API ENDPOINTS (GIAI ĐOẠN 6)

- **Hồ sơ thuộc bộ tài liệu:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit) • Sổ theo dõi: [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) • Quy tắc: [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md)
- **Chế độ kiểm toán:** Read-Only 100% (`0` chỉnh sửa mã nguồn ứng dụng, `0` biến đổi dữ liệu MySQL)
- **Tóm tắt phạm vi hồ sơ:** Tổng hợp toàn vẹn kết quả Giai đoạn 6 (Danh mục đầy đủ 120 Endpoints REST + WebSocket, kết quả chạy thực nghiệm 111 kịch bản HTTP an toàn không biến đổi DB, đánh giá kiến trúc/middleware/transaction và đối chiếu kết nối 2 chiều Frontend ↔ Backend).

---

<!-- Nguồn thành phần 1/4: API_INVENTORY.md -->

# API INVENTORY — DANH MỤC TOÀN BỘ ENDPOINT BACKEND (GIAI ĐOẠN 6)

> [!IMPORTANT]
> Báo cáo này kiểm kê **100% route handlers** được đăng ký trong Backend Dart Shelf (`APP-03`) tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart) và [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart). Không sửa đổi mã nguồn và không ghi/xóa dữ liệu Database trong suốt quá trình kiểm toán.

---

## 1. Tổng quan Thống kê Endpoint

| Phân loại | `GET` (REST) | `GET` (WS) | `POST` | `PUT` | `DELETE` | `PATCH` | Tổng cộng |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Generic `crud()` Factory** (`16` thực thể × `4` method) | 16 | 0 | 16 | 16 | 16 | 0 | **64** |
| **Explicit Routes — [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart)** | 20 | 1 | 13 | 6 | 2 | 0 | **42** |
| **Explicit Routes — [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart)** | 7 | 1 | 5 | 1 | 0 | 0 | **14** |
| **TỔNG TOÀN HỆ THỐNG** | **43** | **2** | **34** | **23** | **18** | **0** | **120** |

**Quy ước cột Kết nối Frontend & Kết quả Kiểm thử:**
- `APP-01`: Customer Website (`myapp/customer-web` — React `:8084`, qua Nginx `/api/*` → `:8080/*`).
- `APP-02`: Admin & POS Dashboard (`myapp/frontend` — Flutter `:8083`, qua Nginx `/api/*` → `:8080/*`).
- `UNUSED`: Có endpoint trên Backend nhưng không có màn hình UI nào trong `APP-01` hoặc `APP-02` gọi tới (hoặc chỉ có hàm chết trong `api.dart`).
- `PASS (LIVE)`: Đã chạy HTTP thực tế trên container `:8082` (và qua proxy `:8083`/`:8084`) trả về đúng mã trạng thái và cấu trúc dữ liệu.
- `FAIL (LIVE 500)`: Chạy HTTP thực tế phát sinh lỗi máy chủ `500 Internal Server Error`.
- `PASS BOUNDARY / BLOCKED WRITE (RULE 5)`: Đã kiểm thử thực tế các nhánh xác thực (`401`), phân quyền (`403`), dữ liệu sai (`400`) và không tìm thấy (`404`) trên live server; nhánh ghi thành công (`200`/`201`) được xác minh qua mã nguồn + bộ test tích hợp có sẵn (`p0_critical_test.dart`, `e2e_luxury_sync_test.dart`) và **không chạy ghi trực tiếp** để bảo toàn nguyên trạng MySQL theo Quy tắc Kiểm toán số 5.

---

## 2. Nhóm 1: Public Customer & Guest APIs (`16` Endpoints — Không yêu cầu Staff JWT)

Tất cả các đường dẫn dưới đây được miễn trừ Staff JWT trong middleware `auth(db)` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1314-L1332)).

| # | Endpoint | Method | Module | File & Dòng xử lý | Xác thực / Bảo vệ | Request (Query / Body / Header) | Response mong đợi | Kết nối FE | Kết quả Kiểm thử thực tế |
| :---: | :--- | :---: | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| 1 | `/public/ws` | `GET` (WS) | Public Realtime | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L906-L914) | Public (filtered payload) | Upgrade `websocket` | JSON events: `STORE_UPDATED`, `MENU_UPDATED`, `TABLES_UPDATED`, `RESERVATION_STATUS_CHANGED` | `APP-01` (`realtime.ts`) | `PASS (CODE + WS PROXY)` |
| 2 | `/public/store` | `GET` | Store Branding | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5038-L5097) | Public | None | `200` `{store_name, tagline, address, phone, hotline, email, opening_hours, currency, is_open, display_config}` | `APP-02` (`login_page.dart`) | `PASS (LIVE 200)` (`1.1ms`) |
| 3 | `/public/showcase` | `GET` | Customer Home | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L917-L1051) | Public | None | `200` `{store, areas, featured_products, reviews, events, coupons, active_happy_hour, today_happy_hours}` | `APP-01` (`StoreContext`, `HomePage`, `ExperiencePage`) | `PASS (LIVE 200)` (`3.1ms`) |
| 4 | `/public/menu` | `GET` | Public Menu | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5100-L5238) | Public | Query: `category_id?`, `q?`, `min_price?`, `max_price?`, `featured?`, `chef?`, `dietary?`, `sort?` | `200` `{categories, products, item_notes, active_happy_hour}` | `APP-01` (`MenuPage`, `ReservationPage`) | `PASS (LIVE 200)` (`4.3ms`) |
| 5 | `/public/products/<id>` | `GET` | Dish Detail | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1054-L1145) | Public | Path `<id>` (`int > 0`) | `200` `{...product, gallery, applicable_notes, pairings}` / `400` / `404` | `APP-01` (`DishDetailPage`) | `PASS (LIVE 200 / 400 / 404)` |
| 6 | `/public/tables` | `GET` | Public Tables | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5241-L5272) | Public | None | `200` `{areas: [...], tables: [..., is_available]}` | `APP-01` (`CartDrawer`, `OrderPage`) | `PASS (LIVE 200)` (`1.3ms`) |
| 7 | `/public/reviews` | `GET` | Reviews | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1148-L1157) | Public | None | `200` `List<Review>` (tối đa 20 bản ghi `is_approved = TRUE`) | `UNUSED` *(APP-01 lấy từ `/public/showcase`)* | `PASS (LIVE 200)` (`1.2ms`) |
| 8 | `/public/events` | `GET` | Culinary Events | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1159-L1168) | Public | None | `200` `List<Event>` (tối đa 20 sự kiện `is_active = TRUE`) | `UNUSED` *(APP-01 lấy từ `/public/showcase`)* | `PASS (LIVE 200)` (`1.2ms`) |
| 9 | `/public/reservations/availability` | `GET` | Reservations | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1171-L1196) | Public | Query: `date` (`YYYY-MM-DD`), `party_size` (`1..30`), `area_id?` | `200` `{date, party_size, preferred_area_id, slots: [...], areas: [...]}` | `APP-01` (`ReservationPage`) | `PASS (LIVE 200)` (`2.7ms`) |
| 10 | `/public/reservations` | `POST` | Reservations | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1199-L1453) | Public + Rate-limit (`12/60s` theo IP) | Header `X-Client-Token?`; Body `{guest_name, guest_phone, guest_email?, reservation_date, reservation_time, party_size, area_id?, occasion?, dietary_notes?, special_requests?, items?: [{product_id, quantity, note?}]}` | `201` `{...reservation, items, message}` / `400` / `409` / `429` | `APP-01` (`ReservationPage`) | `PASS BOUNDARY (LIVE 400)` / `BLOCKED WRITE (RULE 5)` |
| 11 | `/public/reservations/<code>` | `GET` | Order Lookup | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1456-L1501) | Ownership: `X-Client-Token` hoặc `?phone=` (hoặc Staff JWT) | Path `<code>`; Query `phone?`, `client_token?`; Header `X-Client-Token?` | `200` `{...reservation, items}` / `400` / `403` / `404` | `APP-01` (`OrderTrackingPage`) | `PASS (LIVE 200 / 400 / 403 / 404)` |
| 12 | `/public/reservations/<code>/cancel` | `POST` | Reservations | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1504-L1576) | Ownership: `client_token` hoặc `phone` khớp hoàn toàn | Body `{phone?, client_token?}` | `200` `{message, reservation}` / `400` / `403` / `404` | `APP-01` (`OrderTrackingPage`) | `PASS BOUNDARY (LIVE 403 / 404)` / `BLOCKED WRITE (RULE 5)` |
| 13 | `/public/orders` | `POST` | Self-Order | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5275-L5739) | Public + Rate-limit (`20/60s` theo IP) | Header `X-Client-Token?`; Body `{order_type: DINE_IN\|RESERVATION, table_id, items: [{product_id, quantity, note?}], customer_name?, customer_phone?, coupon_code?, note?, party_size?, reservation_time?}` | `201` `{id, order_id, order_code, status, subtotal, tax_amount, discount_amount, total_amount, items, ...}` / `400` / `409` / `429` | `APP-01` (`CartDrawer`, `OrderPage`) | `PASS BOUNDARY (LIVE 400)` / `BLOCKED WRITE (RULE 5)` |
| 14 | `/public/orders/<id>` | `GET` | Order Lookup | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5773-L5812) | Ownership: `X-Client-Token` hoặc `?client_token=` (hoặc Staff JWT) | Path `<id>` (`order_id` hoặc `order_code`) | `200` `{...order, items, paid_amount}` / `403` / `404` | `APP-01` (`OrderTrackingPage`, `OrderPage`) | `PASS (LIVE 403 / 404 + CODE)` |
| 15 | `/public/contacts` | `POST` | Contact / VIP | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1579-L1650) | Public + Rate-limit (`10/60s` theo IP) | Body `{full_name, email, phone?, subject?, message}` | `201` `{id, message}` / `400` / `429` | `APP-01` (`ContactPage`) | `PASS BOUNDARY (LIVE 400)` / `BLOCKED WRITE (RULE 5)` |
| 16 | `/public/uploads/<name>` | `GET` | Media Static | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5859-L5890) | Public (regex whitelist `^[a-zA-Z0-9._-]+$`) | Path `<name>` | `200` binary (`image/*`) / `400` / `404` | `APP-01`, `APP-02` (`<img src>`) | `PASS (LIVE 400 / 404)` |

---

## 3. Nhóm 2: Authentication, Realtime POS & Work Sessions (`7` Endpoints)

| # | Endpoint | Method | Module | File & Dòng xử lý | Xác thực / Phân quyền | Request | Response mong đợi | Kết nối FE | Kết quả Kiểm thử thực tế |
| :---: | :--- | :---: | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| 17 | `/register` | `POST` | Auth Bootstrap | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2335-L2422) | Public chỉ khi `users` = `0`; sau đó chặn cứng `403` (`CRIT-01`) + Rate-limit `5/60s` | Body `{name, email, password}` | `201` `{id}` hoặc `403` khi hệ thống đã có user | `UNUSED` *(UI đăng ký đã gỡ khỏi Login)* | `PASS (LIVE 403)` (`1.4ms`) |
| 18 | `/login` | `POST` | Auth | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2424-L2502) | Public + Rate-limit (`10/60s` theo IP+email) | Body `{email, password}` | `200` `{id, token, name, role, permissions: [...]}` / `400` / `401` / `403` / `429` | `APP-02` (`login_page.dart`) | `PASS (LIVE 200 / 400 / 401)` |
| 19 | `/me` | `GET` | Auth Profile | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2504-L2522) | Staff JWT (`is_active = 1`) | Header `Authorization: Bearer <jwt>` | `200` `{id, name, email, role}` *(thiếu `permissions`!)* / `401` | `UNUSED` *(không gọi trong `APP-02`)* | `PASS (LIVE 200 / 401)` |
| 20 | `/ws` | `GET` (WS) | POS Realtime | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2216-L2226) | Staff JWT (`Authorization` header hoặc `?token=<jwt>`) | Upgrade `websocket` + `?token=` | Events: `NEW_ORDER`, `ORDER_PAID`, `TABLE_PAID`, `RESERVATION_UPDATED`, `NEW_CONTACT` | `APP-02` (`realtime.dart`) | `PASS (LIVE 401 NO-TOKEN + WS)` |
| 21 | `/sessions/current` | `GET` | Work Sessions | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2228-L2240) | Staff JWT *(Thiếu RBAC check!)* | None | `200` `{session_id, user_id, opening_balance, status, ...}` / `404` | `UNUSED` *(chỉ có hàm chết `Api.currentSession()`)* | `PASS (LIVE 404)` (`1.8ms`) |
| 22 | `/sessions/open` | `POST` | Work Sessions | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2241-L2261) | Staff JWT *(Thiếu RBAC check!)* | Body `{opening_balance}` | `201` `{id, opening_balance}` / `400` (nếu đã có ca mở) | `UNUSED` *(chỉ có hàm chết `Api.openSession()`)* | `BLOCKED WRITE (RULE 5)` + `CODE VERIFIED` |
| 23 | `/sessions/close` | `POST` | Work Sessions | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2263-L2332) | Staff JWT *(Thiếu RBAC check!)* | Body `{actual_balance?, note?}` | `200` `{message, cash_sales, non_cash_sales, expected_closing_balance, actual_closing_balance, difference}` / `400` | `UNUSED` *(chỉ có hàm chết `Api.closeSession()`)* | `BLOCKED WRITE (RULE 5)` + `CODE VERIFIED` |

---

## 4. Nhóm 3: POS Orders, Checkout, Floor Status & Reservations (`9` Explicit Endpoints)

| # | Endpoint | Method | Module | File & Dòng xử lý | Xác thực / Phân quyền | Request | Response mong đợi | Kết nối FE | Kết quả Kiểm thử thực tế |
| :---: | :--- | :---: | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| 24 | `/orders` | `POST` | POS Orders | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2525-L2978) | Staff JWT + Hardcoded `ADMIN\|MANAGER\|CASHIER` *(bỏ qua `role_permissions`!)* | Body `{table_id, items: [{product_id, quantity, note?, discount?}], customer_id?, discount_amount?, coupon_code?, note?, checkout_method_id?}` | `201` `{id, order_id, order_code, status, ..., order, items}` / `400` / `403` / `404` / `409` | `APP-02` (`pos_home_page.dart`) | `PASS BOUNDARY (LIVE 400 / 401)` / `BLOCKED WRITE (RULE 5)` |
| 25 | `/orders/<id>/checkout` | `POST` | POS Checkout | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2980-L3028) | Staff JWT + Hardcoded `ADMIN\|MANAGER\|CASHIER` | Path `<id>`; Body `{method_id}` | `200` `{message, order_id, total_amount, paid_amount}` / `400` *(kể cả khi không tìm thấy đơn!)* | `UNUSED` *(UI dùng `/tables/<id>/checkout` hoặc `checkout_method_id`)* | `PASS BOUNDARY (LIVE 400 ON MISSING)` |
| 26 | `/tables/<id>/checkout` | `POST` | POS Checkout | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3030-L3099) | Staff JWT + Hardcoded `ADMIN\|MANAGER\|CASHIER` | Path `<id>`; Body `{method_id}` | `200` `{message, table_id, order_count, total_paid, order_ids}` / `400` | `APP-02` (`pos_home_page.dart`) | `PASS BOUNDARY (LIVE 400 ON MISSING)` |
| 27 | `/tables/<id>/status` | `PUT` | Dining Tables | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3475-L3520) | Staff JWT + Hardcoded `ADMIN\|MANAGER\|CASHIER` | Path `<id>`; Body `{status: AVAILABLE\|OCCUPIED\|RESERVED}` | `200` `{message, table_id, status}` / `400` / `404` / `409` (nếu còn đơn `OPEN`) | `APP-02` (`pos_home_page.dart`, `tables_page.dart`) | `PASS BOUNDARY (LIVE 400 / 404)` |
| 28 | `/layout/reorder` | `PUT` | POS Layout | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3308-L3341) | Staff JWT + `canWrite('layout')` | Body `{items: [{id, sort_order}]}` | `200` `{message}` / `400` / `403` | `APP-02` (`layout_setup_page.dart`) | `BLOCKED WRITE (RULE 5)` + `CODE VERIFIED` |
| 29 | `/reservations` | `GET` | Reservations | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1654-L1739) | Staff JWT + `canRead('reservations')` | Query: `date?`, `status?`, `q?` | `200` `{reservations: [...], summary: {pending, confirmed, seated, today_active}}` | `APP-02` (`reservations_page.dart`) | `PASS (LIVE 200 / 401)` (`1.9ms`) |
| 30 | `/reservations` | `POST` | Reservations | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1741-L1819) | Staff JWT + `canWrite('reservations')` | Body `{guest_name, guest_phone, guest_email?, reservation_date, reservation_time, party_size?, area_id?, table_id?, occasion?, special_requests?, status?}` | `201` `{...reservation, items}` / `400` / `403` | `APP-02` (`reservations_page.dart`) | `BLOCKED WRITE (RULE 5)` + `CODE VERIFIED` |
| 31 | `/reservations/<id>` | `PUT` | Reservations | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1821-L1972) | Staff JWT + `canWrite('reservations')` | Path `<id>`; Body `{status?, table_id?, area_id?, reservation_date?, reservation_time?, party_size?, admin_note?}` | `200` `{message, reservation}` / `400` / `403` / `404` | `APP-02` (`reservations_page.dart`) | `PASS BOUNDARY (LIVE 400 / 404)` |
| 32 | `/reservations/<id>/seat` | `POST` | Reservations → POS | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1975-L2195) | Staff JWT + `canWrite('reservations')` | Path `<id>`; Body `{table_id?}` | `200` `{message, order_id, order_code, reservation}` / `400` / `404` / `409` / `500` | `APP-02` (`reservations_page.dart`) | `PASS BOUNDARY (LIVE 404)` |

---

## 5. Nhóm 4: Generic `crud()` Endpoints cho 16 Thực thể Nghiệp vụ (`64` Endpoints)

Tất cả 16 thực thể dưới đây được đăng ký qua hàm `crud(...)` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1458-L1721)):
- `GET /<path>`: Kiểm tra `canRead(r, db, path)`, hỗ trợ `?q=<keyword>`, lọc `deleted_at IS NULL`, trả về `200 List<Map>`.
- `POST /<path>`: Kiểm tra `canWrite(r, db, path)` → `_validateCrudPayload` → `beforeSave` → `INSERT` → `afterSave` → `notifyPublic` → trả về `201 {"id": insertId}`.
- `PUT /<path>/<id>`: Kiểm tra `canWrite(r, db, path)` → `_validateCrudPayload` → `beforeSave` → `UPDATE` *(Lưu ý lỗi `[BE-BUG-07]`: không kiểm tra bản ghi tồn tại, nên ID không tồn tại vẫn trả `200 {"message": "Đã cập nhật"}`!)* → `afterSave` → `notifyPublic`.
- `DELETE /<path>/<id>`: Kiểm tra `canWrite(r, db, path)` → bắt buộc body `{"reason": ">=3 ký tự"}` → Soft-delete `SET deleted_at = NOW()` + lưu snapshot vào `deleted_records` trong `db.transaction` → trả về `200 {"message": "Đã chuyển vào danh sách đã xóa", "trash_id": ...}` hoặc `404` nếu không tồn tại.

| STT Nhóm | Endpoint Base (`/<path>`) | Số Route (`GET`, `POST`, `PUT /<id>`, `DELETE /<id>`) | Bảng MySQL (`PK`) | File đăng ký & Dòng | Mã quyền RBAC (`read` / `write`) | Hook đặc biệt (`beforeSave` / `afterSave`) | Kết nối FE (`APP-02`) | Kết quả Kiểm thử thực tế (`GET` / Biên `400` / `401` / `404`) |
| :---: | :--- | :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 33–36 | `/tax-rates` | 4 | `tax_rates` (`tax_rate_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3225-L3231) | `tax-rates.read` / `.write` | Validate `tax_percent` (`0..100`) | Đầy đủ `GET/POST/PUT/DELETE` (`tax_rates_page.dart`) | `GET 200 PASS` (`1.8ms`) |
| 37–40 | `/categories` | 4 | `categories` (`category_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3233-L3259) | `categories.read` / `.write` | Chống vòng lặp `parent_id = self` & tối đa 2 cấp danh mục | Đầy đủ `GET/POST/PUT/DELETE` (`categories_page.dart`) | `GET 200 PASS`, `POST {} -> 400 PASS` |
| 41–44 | `/products` | 4 | `products` (`product_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3261-L3306) | `products.read` / `.write` | Đồng bộ bảng phụ `product_images` (`afterSave`), tính tồn kho khả dụng trừ đơn `OPEN` | Đầy đủ `GET/POST/PUT/DELETE` (`products_page.dart`) | `GET 200`, `POST 400`, `PUT 999999 -> 200 (BUG)`, `DELETE 400/404` |
| 45–48 | `/spices` | 4 | `spices` (`spice_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3349-L3355) | `spices.read` / `.write` | Validate `extra_price >= 0` | Đầy đủ `GET/POST/PUT/DELETE` (`spices_page.dart`) | `GET 200 PASS` (`1.1ms`) |
| 49–52 | `/item-notes` | 4 | `item_notes` (`note_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3357-L3366) | `item-notes.read` / `.write` | Validate `apply_to IN ('ALL','FOOD','DRINK')` | Đầy đủ `GET/POST/PUT/DELETE` (`item_notes_page.dart`) | `GET 200 PASS` (`1.4ms`) |
| 53–56 | `/layout` | 4 | `layout_items` (`layout_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3368-L3381) | `layout.read` / `.write` | Validate `item_type IN ('CATEGORY','PRODUCT')` & `ref_id > 0` | `GET/POST/PUT/DELETE` (`layout_setup_page.dart`) | `GET 200 PASS` (`1.1ms`) |
| 57–60 | `/happy-hours` | 4 | `happy_hours` (`happy_hour_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3418-L3430) | `happy-hours.read` / `.write` | Serialize `product_ids` mảng thành chuỗi CSV | Đầy đủ `GET/POST/PUT/DELETE` (`happy_hour_page.dart`) | `GET 200 PASS` (`1.2ms`) |
| 61–64 | `/areas` | 4 | `table_areas` (`area_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3432-L3441) | `areas.read` / `.write` | Broadcast `TABLES_UPDATED` | Đầy đủ `GET/POST/PUT/DELETE` (`areas_page.dart`) | `GET 200 PASS` (`1.3ms`) |
| 65–68 | `/tables` | 4 | `dining_tables` (`table_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3443-L3474) | `tables.read` / `.write` | Kiểm tra `area_id` tồn tại, `capacity > 0` | Đầy đủ `GET/POST/PUT/DELETE` (`tables_page.dart`) | `GET 200 PASS` (`1.4ms`) |
| 69–72 | `/payment-methods` | 4 | `payment_methods` (`method_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3522-L3528) | `payment-methods.read` / `.write` | Chuẩn CRUD | Đầy đủ `GET/POST/PUT/DELETE` (`payment_methods_page.dart`) | `GET 200 PASS` (`1.2ms`) |
| 73–76 | `/customers` | 4 | `customers` (`customer_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3530-L3537) | `customers.read` / `.write` | Validate định dạng `phone` & `email` | Đầy đủ `GET/POST/PUT/DELETE` (`customers_page.dart`) | `GET 200 PASS`, `POST 400 PASS` |
| 77–80 | `/coupons` | 4 | `coupons` (`coupon_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3539-L3550) | `coupons.read` / `.write` | Ép `code` in hoa, cấm client tự sửa `used_count` | Đầy đủ `GET/POST/PUT/DELETE` (`coupons_page.dart`) | `GET 200 PASS`, `POST 400 PASS` |
| 81–84 | `/devices` | 4 | `devices` (`device_id`) | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4739-L4746) | `devices.read` / `.write` | Validate `device_type` | Đầy đủ `GET/POST/PUT/DELETE` (`devices_page.dart`) | `GET 200 PASS` (`1.6ms`) |
| 85–88 | `/contacts` | 4 | `contact_messages` (`message_id`) | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L2198-L2215) | `contacts.read` / `.write` | *(Thiếu nút Sửa trên `contacts_page.dart` nên `POST /contacts` & `PUT /contacts/<id>` không thể kích hoạt từ UI!)* | `GET` & `DELETE` đang dùng; **`POST`/`PUT` UNUSED trên UI** | `GET 200 PASS` (`1.2ms`) |
| 89–92 | `/reviews` | 4 | `customer_reviews` (`review_id`) | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L2217-L2234) | `reviews.read` / `.write` | Validate `rating` (`1..5`), broadcast `STORE_UPDATED` | Đầy đủ `GET/POST/PUT/DELETE` (`reviews_page.dart`) | `GET 200 PASS` (`1.3ms`) |
| 93–96 | `/events` | 4 | `culinary_events` (`event_id`) | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L2236-L2254) | `events.read` / `.write` | Broadcast `STORE_UPDATED` | Đầy đủ `GET/POST/PUT/DELETE` (`events_page.dart`) | `GET 200 PASS` (`1.2ms`) |

---

## 6. Nhóm 5: System Admin, RBAC, Trash/Void, Backups, Reports & Media Upload (`24` Explicit Endpoints)

| # | Endpoint | Method | Module | File & Dòng xử lý | Xác thực / Phân quyền | Request | Response mong đợi | Kết nối FE | Kết quả Kiểm thử thực tế |
| :---: | :--- | :---: | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| 97 | `/void-reasons` | `GET` | Soft-Delete Trash | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3855-L3890) | Staff JWT + `canRead('void-reasons')` | Query: `q?`, `entity?` | `200` `List<DeletedRecord>` | `APP-02` (`void_reasons_page.dart`) | `PASS (LIVE 200)` (`1.3ms`) |
| 98 | `/void-reasons/<id>/relations` | `GET` | Soft-Delete Trash | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3892-L3931) | Staff JWT + `canRead('void-reasons')` | Path `<id>` (`trash_id`) | `200` `{trash, relations: {has_relations, summary, can_cascade, groups}}` / `404` | `APP-02` (`void_reasons_page.dart`) | `PASS (LIVE 404 BOUNDARY)` |
| 99 | `/void-reasons/<id>/restore` | `POST` | Soft-Delete Trash | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3933-L4012) | Staff JWT + `canWrite('void-reasons')` | Path `<id>` | `200` `{message, entity_path, entity_id}` / `404` | `APP-02` (`void_reasons_page.dart`) | `PASS BOUNDARY (LIVE 404)` |
| 100 | `/void-reasons/<id>` | `DELETE` | Soft-Delete Trash | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4014-L4188) | Staff JWT + `canWrite('void-reasons')` | Path `<id>`; Query/Body `cascade?` | `200` `{message}` / `404` / `409` | `APP-02` (`void_reasons_page.dart`) | `PASS BOUNDARY (LIVE 404)` |
| 101 | `/roles` | `GET` | Roles | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4224-L4235) | Staff JWT + `canRead('permissions')` | None | `200` `List<Role>` | `UNUSED` *(UI dùng `GET /permissions`)* | `PASS (LIVE 200)` (`1.3ms`) |
| 102 | `/roles` | `POST` | Roles | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4237-L4267) | Staff JWT + `ADMIN` only | Body `{role_name, description?}` | `201` `{id, role_name}` / `400` / `403` / `409` | `UNUSED` *(không có UI tạo role)* | `PASS BOUNDARY (LIVE 400)` |
| 103 | `/roles/<id>` | `PUT` | Roles | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4269-L4312) | Staff JWT + `ADMIN` only | Path `<id>`; Body `{role_name?, description?}` | `200` `{ok: true}` / `400` / `403` / `404` | `UNUSED` | `PASS BOUNDARY (LIVE 404)` |
| 104 | `/roles/<id>` | `DELETE` | Roles | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4314-L4355) | Staff JWT + `ADMIN` only | Path `<id>` | `200` `{ok: true}` / `400` (nếu role hệ thống) / `404` / `409` | `UNUSED` | `PASS BOUNDARY (LIVE 400 / 404)` |
| 105 | `/employees` | `GET` | Employees | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4357-L4371) | Staff JWT + `ADMIN` only (`HIGH-05`) | None | `200` `List<Employee>` / `403` | `APP-02` (`employees_page.dart`) | `PASS (LIVE 200 ADMIN / 403 MANAGER)` |
| 106 | `/employees` | `POST` | Employees | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4373-L4437) | Staff JWT + `ADMIN` only | Body `{full_name, email, phone?, password, role: ADMIN\|MANAGER\|CASHIER}` | `201` `{id}` / `400` / `403` / `409` | `APP-02` (`employees_page.dart`) | `PASS BOUNDARY (LIVE 400)` |
| 107 | `/employees/<id>` | `PUT` | Employees | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4439-L4565) | Staff JWT + `ADMIN` only | Path `<id>`; Body `{full_name?, email?, phone?, role?, is_active?, password?}` | `200` `{message}` / `400` / `403` / `404` / `409` | `APP-02` (`employees_page.dart`) | `PASS BOUNDARY (LIVE 404)` |
| 108 | `/settings` | `GET` | Store Settings | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4567-L4584) | Staff JWT + `canRead('settings')` | None | Mong đợi `200 Map<String, dynamic>` — **Thực tế Crash `500`!** | `APP-02` (`store_settings_page.dart`) | **`FAIL (LIVE 500 — Instance of 'Blob')`** |
| 109 | `/settings` | `PUT` | Store Settings | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4586-L4671) | Staff JWT + `ADMIN` only (`HIGH-05`) | Body `{store_name?, tagline?, address?, phone?, email?, opening_hours?, tax_code?, currency?, receipt_footer?, is_open?}` | `200` `{message}` / `400` / `403` | `APP-02` (`store_settings_page.dart`) | `PASS (LIVE 200 NO-OP ON UNKNOWN KEY)` |
| 110 | `/permissions` | `GET` | RBAC Matrix | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4673-L4707) | Staff JWT + `canRead('permissions')` | None | `200` `{roles: [...], permissions: [..., roles: [...]]}` | `APP-02` (`permissions_page.dart`) | `PASS (LIVE 200)` (`1.8ms`) |
| 111 | `/permissions/<role>/<permission>` | `PUT` | RBAC Matrix | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4709-L4737) | Staff JWT + `ADMIN` only (`HIGH-05`) | Path `<role>` (`int`), `<permission>` (`int`); Body `{enabled: bool}` | `200` `{message}` / `400` / `403` | `APP-02` (`permissions_page.dart`) | `PASS BOUNDARY (LIVE 400)` |
| 112 | `/backups` | `GET` | DB Backups | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4755-L4776) | Staff JWT + `ADMIN` only (`HIGH-05`) | None | `200` `List<{file, size, created_at}>` / `403` | `APP-02` (`backup_page.dart`) | `PASS (LIVE 200 ADMIN / 403 MANAGER)` |
| 113 | `/backups` | `POST` | DB Backups | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4778-L4820) | Staff JWT + `ADMIN` only | None (chạy `mysqldump` lưu vào `/backups`) | `201` `{file}` / `403` / `500` | `APP-02` (`backup_page.dart`) | `BLOCKED SIDE-EFFECT (RULE 4/5)` + `CODE VERIFIED` |
| 114 | `/backups/restore` | `POST` | DB Backups | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4822-L4875) | Staff JWT + `ADMIN` only | Body `{file: 'restaurant_*.sql'}` | `200` `{message}` / `400` / `404` / `500` | `APP-02` (`backup_page.dart`) | `PASS BOUNDARY (LIVE 404)` |
| 115 | `/dashboard/summary` | `GET` | Dashboard | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4877-L4934) | Staff JWT + `canRead('dashboard')` | Query: `range=today\|week\|month` | `200` `{revenue, orders, average_order, customers, pending_reservations, today_reservations, daily, top}` | `APP-02` (`dashboard_page.dart`) | `PASS (LIVE 200)` (`2.5ms`) |
| 116 | `/reports/orders` | `GET` | Reports | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4936-L4963) | Staff JWT + `canRead('reports')` | Query: `from?`, `to?` (`YYYY-MM-DD`) | `200` `List<OrderReport>` | `APP-02` (`order_report_page.dart`) | `PASS (LIVE 200)` (`1.4ms`) |
| 117 | `/reports/range` | `GET` | Reports | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4965-L4982) | Staff JWT + `canRead('reports')` | Query: `from?`, `to?` (`YYYY-MM-DD`) | `200` `List<{day, orders, revenue}>` | `APP-02` (`date_range_report_page.dart`) | `PASS (LIVE 200)` (`1.2ms`) |
| 118 | `/reports/monthly` | `GET` | Reports | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4984-L5001) | Staff JWT + `canRead('reports')` | Query: `year?` | `200` `List<{month, orders, revenue}>` | `APP-02` (`monthly_report_page.dart`) | `PASS (LIVE 200)` (`1.1ms`) |
| 119 | `/reports/payments` | `GET` | Reports | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5003-L5033) | Staff JWT + `canRead('reports')` | Query: `from?`, `to?` (`YYYY-MM-DD`) | `200` `List<{id, order_id, method, amount, status, paid_at}>` | `APP-02` (`payment_report_page.dart`) | `PASS (LIVE 200)` (`1.5ms`) |
| 120 | `/uploads/image` | `POST` | Media Upload | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5815-L5857) | Staff JWT + (`canWrite('products')` hoặc `canWrite('settings')`) | Body `{filename?, data_base64}` (tối đa `5MB`, kiểm tra magic bytes `PNG`/`JPEG`/`WEBP`/`GIF`) | `201` `{url: '/public/uploads/...', filename, size}` / `400` / `403` | `APP-02` (`products_page.dart`, `areas_page.dart`, `events_page.dart`) | `PASS BOUNDARY (LIVE 400)` |


---

<!-- Nguồn thành phần 2/4: API_TEST_REPORT.md -->

# API TEST REPORT — BÁO CÁO KIỂM THỬ THỰC TẾ BACKEND API (GIAI ĐOẠN 6)

> [!IMPORTANT]
> Toàn bộ kiểm thử được thực thi trực tiếp trên môi trường Docker đang chạy (`http://127.0.0.1:8082` trực tiếp tới `restaurant_backend`, đồng thời kiểm chứng qua Nginx Reverse Proxy `http://127.0.0.1:8083/api` và `http://127.0.0.1:8084/api`) theo nguyên tắc **An toàn tuyệt đối — Không thay đổi Database (Quy tắc số 5)**.

---

## 1. Bằng chứng Bảo toàn Dữ liệu MySQL (Pre/Post Snapshot = `0` Thay đổi)

Script kiểm thử ([stage6_safe_api_audit.py](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/scratch/stage6_safe_api_audit.py)) đã chụp số lượng bản ghi của **19 bảng cốt lõi** trong schema `restaurant_pos` ngay trước request đầu tiên và ngay sau request thứ 111 (kết quả lưu tại [stage6_api_test_results.json](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/scratch/stage6_api_test_results.json#L18-L60)):

| Bảng MySQL | Trước kiểm thử (`Before`) | Sau 111 Request (`After`) | Độ lệch (`Diff`) |
| :--- | :---: | :---: | :---: |
| `users` / `roles` / `role_permissions` | `2` / `3` / `64` | `2` / `3` / `64` | **`0`** |
| `categories` / `products` | `8` / `14` | `8` / `14` | **`0`** |
| `table_areas` / `dining_tables` | `6` / `9` | `6` / `9` | **`0`** |
| `orders` / `order_items` / `payments` | `28` / `29` / `28` | `28` / `29` / `28` | **`0`** |
| `reservations` / `reservation_items` | `3` / `4` | `3` / `4` | **`0`** |
| `contact_messages` / `customer_reviews` / `culinary_events` | `1` / `4` / `3` | `1` / `4` / `3` | **`0`** |
| `store_settings` / `deleted_records` / `activity_logs` / `work_sessions` | `12` / `1` / `52` / `0` | `12` / `1` / `52` / `0` | **`0`** |

---

## 2. Ma trận Tổng hợp Kết quả 111 Kịch bản Kiểm thử Trực tiếp

| Nhóm kịch bản kiểm thử | Phương thức đã test | Tổng số test | Mã HTTP thực tế nhận được | Đánh giá |
| :--- | :---: | :---: | :--- | :---: |
| **1. Đăng nhập hợp lệ & Nạp RBAC** | `POST` | 1 | `200 OK` (nạp đủ `44` permissions cho `ADMIN`) | **PASS** |
| **2. CORS Preflight & Phương thức `PATCH`** | `OPTIONS`, `PATCH` | 2 | `OPTIONS -> 200`; `PATCH -> 404 text/plain` *(thiếu `PATCH`)* | **PARTIAL** |
| **3. Không có Token (`Missing Token`)** | `GET`, `POST`, `PUT`, `DELETE`, `WS` | 8 | `8/8` trả `401 Unauthorized` JSON | **PASS** |
| **4. Token hết hạn (`Expired`), Giả mạo (`Forged`), User không tồn tại** | `GET` | 5 | `5/5` trả `401 Unauthorized` JSON | **PASS** |
| **5. Không đủ quyền (`403 Forbidden` — RBAC & Ownership)** | `GET`, `POST` | 6 | `6/6` trả `403 Forbidden` JSON (test thực tế với `MANAGER #2` & `client_token`) | **PASS** |
| **6. Dữ liệu hợp lệ (`Valid GET` Public + Proxy + 30 Admin GETs)** | `GET` | 43 | `42` trả `200 OK`; `1` (`/sessions/current`) trả `404` hợp lệ do chưa mở ca | **PASS** |
| **7. Dữ liệu không hợp lệ (`Invalid Data`)** | `GET`, `POST`, `PUT`, `DELETE` | 26 | `24` trả `400`; `1` sai mật khẩu trả `401`; **`1` (`PUT /settings` key lạ) trả `200` âm thầm bỏ qua** | **PARTIAL** |
| **8. Không tìm thấy dữ liệu (`Not Found`)** | `GET`, `POST`, `PUT`, `DELETE` | 19 | `15` trả `404`; **`2` (`POST .../checkout`) trả `400`**; **`1` (`PUT /products/999999`) trả `200`**; **`1` route lạ không token trả `401` trước `404`** | **FAIL / INCONSISTENT** |
| **9. Lỗi máy chủ (`Server Error 500`)** | `GET` | 1 | **`GET /settings` trả `500 Internal Server Error` (`text/plain`)** | **FAIL (BUG)** |
| **TỔNG CỘNG** | `GET, POST, PUT, PATCH, DELETE, OPTIONS` | **111** | `200`: 45 \| `400`: 26 \| `401`: 15 \| `403`: 6 \| `404`: 18 \| `500`: 1 | — |

---

## 3. Chi tiết Kết quả theo Từng Tiêu chí Kiểm thử

### 3.1. Kiểm thử HTTP Methods (`GET`, `POST`, `PUT`, `PATCH`, `DELETE`, `OPTIONS`)

| Phương thức | Endpoint tiêu biểu đã chạy | Payload / Tham số | HTTP Status & Thời gian | Phản hồi thực tế & Nhận xét |
| :---: | :--- | :--- | :---: | :--- |
| `GET` | `/public/showcase`, `/public/menu?q=Wagyu&min_price=100000`, `/products`, `/reservations`, `/dashboard/summary` | Hợp lệ | `200 OK` (`1.1ms – 4.3ms`) | Trả JSON UTF-8 chuẩn xác từ MySQL; qua Nginx Proxy `:8084/api/public/showcase` (`11.8ms`) và `:8083/api/public/store` (`2.1ms`) thông suốt. |
| `POST` | `/login` | `{"email":"admin@restaurant.local","password":"..."}` | `200 OK` (`105.9ms`) | BCrypt xác thực thành công, cấp JWT `HS256` kèm 44 mã quyền. |
| `PUT` | `/tables/1/status`, `/products/abc`, `/products/999999` | Kiểm thử biên & ID không tồn tại | `400` / `200` (`1.4ms – 2.4ms`) | Phát hiện lỗi: `PUT /products/999999` với `{"product_name":"Ghost"}` trả **`200 {"message":"Đã cập nhật"}`** thay vì `404`! |
| `PATCH` | `/products/2` (kèm Admin JWT) | `{"product_name":"NoPatch"}` | **`404 Not Found`** (`2.4ms`) | Body trả `text/plain`: `"Route not found"`. Backend **không đăng ký bất kỳ route `PATCH` nào** và `Access-Control-Allow-Methods` (`GET, POST, PUT, DELETE, OPTIONS`) cũng không khai báo `PATCH`. |
| `DELETE` | `/products/999999`, `/roles/1`, `/void-reasons/999999` | Lý do ngắn `<3` ký tự / Xóa role `ADMIN` / ID không tồn tại | `400` / `404` (`1.4ms – 3.6ms`) | Chặn đúng xóa role mặc định `ADMIN` (`400`), chặn thiếu lý do xóa mềm (`400`), và trả `404` chuẩn khi xóa bản ghi không tồn tại. |
| `OPTIONS` | `/products` | Preflight CORS | `200 OK` (`1.6ms`) | Header `Access-Control-Allow-Origin: *`, `Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS`. |

### 3.2. Kiểm thử Xác thực (`401` — Không có Token, Token hết hạn, Giả mạo, User không tồn tại)

| Kịch bản | Request thực tế | Kết quả HTTP | Nội dung phản hồi | Đánh giá |
| :--- | :--- | :---: | :--- | :---: |
| **Không gửi Token (`Missing Token`)** | `GET /me`, `GET /products`, `GET /reservations`, `GET /dashboard/summary`, `POST /orders`, `PUT /settings`, `DELETE /products/2` | `401` (`0.8–4.2ms`) | `{"error":"Chưa đăng nhập, phiên làm việc đã hết hạn hoặc tài khoản đã bị khóa"}` | **PASS** |
| **WebSocket `/ws` không gửi Token** | `GET /ws` | `401` (`1.1ms`) | `{"error":"Yêu cầu xác thực nhân viên hợp lệ để kết nối WebSocket"}` | **PASS** |
| **Token đã hết hạn (`Expired JWT`)** | `GET /products` & `GET /me` với JWT ký đúng secret nhưng `exp = 1700003600` | `401` (`0.9ms`) | `{"error":"Chưa đăng nhập, phiên làm việc đã hết hạn hoặc tài khoản đã bị khóa"}` | **PASS** |
| **Token sai chữ ký (`Forged Signature`)** | `GET /products` với JWT ký bằng khóa giả | `401` (`1.0ms`) | `{"error":"Chưa đăng nhập, phiên làm việc đã hết hạn hoặc tài khoản đã bị khóa"}` | **PASS** |
| **Token của User đã bị xóa / không tồn tại (`user_id=999999`)** | `GET /me` & `GET /products` với JWT hợp lệ `id: 999999` | `401` (`1.3–1.5ms`) | Middleware `auth(db)` đối chiếu trực tiếp bảng `users` (`_resolveActiveUser`), từ chối ngay cả khi chữ ký JWT còn hạn (`HIGH-05`). | **PASS** |
| **Sai mật khẩu đăng nhập** | `POST /login` (`WrongPassword!`) | `401` (`98.8ms`) | `{"error":"Sai email hoặc mật khẩu"}` | **PASS** |

### 3.3. Kiểm thử Phân quyền & Cô lập Dữ liệu (`403 Forbidden`)

Trong MySQL hiện có sẵn tài khoản nhân sự thứ hai `user_id = 2` (`quochuyle231@gmail.com`, vai trò `MANAGER`, `is_active = 1`), đơn hàng `POS-RSV-420639` và phiếu đặt bàn `RSV-531075`. Kiểm thử trực tiếp không ghi DB cho kết quả:

| Kịch bản | Request thực tế | Kết quả HTTP | Nội dung phản hồi | Đánh giá |
| :--- | :--- | :---: | :--- | :---: |
| **`MANAGER` truy cập danh sách nhân viên** | `GET /employees` (Bearer JWT của `user_id=2`, `MANAGER`) | `403` (`1.4ms`) | `{"error":"Chỉ ADMIN được quản lý nhân viên"}` | **PASS** |
| **`MANAGER` truy cập sao lưu Database** | `GET /backups` (Bearer JWT của `user_id=2`, `MANAGER`) | `403` (`1.2ms`) | `{"error":"Chỉ ADMIN được truy cập sao lưu"}` | **PASS** |
| **Gọi `/register` tạo tài khoản trái phép** | `POST /register` (`{"email":"x@y.z","password":"123"}`) | `403` (`1.4ms`) | `{"error":"Hệ thống đã được khởi tạo. Vui lòng liên hệ Quản trị viên để cấp tài khoản nhân viên."}` | **PASS** |
| **Khách lạ xem đơn hàng `POS-RSV-420639` không có `X-Client-Token`** | `GET /public/orders/POS-RSV-420639` | `403` (`1.9ms`) | `{"error":"Mã đơn này thuộc về khách hàng khác, bạn không thể xem trên thiết bị này."}` | **PASS** |
| **Khách lạ tra cứu phiếu đặt bàn `RSV-531075` không có SĐT/Token** | `GET /public/reservations/RSV-531075` | `403` (`1.9ms`) | `{"error":"Vui lòng nhập kèm số điện thoại đã đăng ký để tra cứu mã đặt bàn này."}` *(Khi truyền kèm `?phone=0975456546` trả `200 OK`)* | **PASS** |
| **Khách lạ gọi hủy phiếu đặt bàn `RSV-531075` với `client_token` sai** | `POST /public/reservations/RSV-531075/cancel` | `403` (`2.4ms`) | `{"error":"Không xác thực được quyền hủy lịch đặt bàn này"}` | **PASS** |

### 3.4. Kiểm thử Dữ liệu Không hợp lệ (`400 Bad Request`)

24/25 kịch bản dữ liệu sai trả về `HTTP 400` ngay tại tầng validation trước khi chạm tới câu lệnh ghi SQL:
- **JSON hỏng cú pháp:** `POST /login` với raw body `{invalid_json` → `400` `{"error":"Dữ liệu đăng nhập không đúng định dạng JSON"}`.
- **Path Traversal / Regex biên:** `GET /public/uploads/bad..name.png` → `400` `{"error":"Tên file ảnh không hợp lệ"}`; `GET /public/reservations/@@bad@@` → `400`; `GET /public/products/abc` & `/0` → `400`.
- **Validation nghiệp vụ CRUD & POS:**
  - `POST /products` `{}` → `400` `{"error":"Tên mặt hàng không được để trống"}`.
  - `POST /products` `{"product_name":"X","price":-50}` → `400` `{"error":"Giá bán không được nhỏ hơn 0"}`.
  - `POST /coupons` `{"code":"BAD","discount_type":"PERCENT","discount_value":150}` → `400` `{"error":"Phần trăm mã giảm giá không được vượt quá 100%"}`.
  - `POST /customers` `{"full_name":"Guest","phone":"abc"}` → `400` `{"error":"Số điện thoại khách hàng không hợp lệ"}`.
  - `POST /employees` `{"email":"invalid","password":"123","role":"CHEF"}` → `400`.
  - `POST /public/reservations` ngày quá khứ / tên 1 ký tự → `400`.
  - `POST /public/contacts` nội dung ngắn `<10` ký tự / email sai → `400`.
  - `PUT /tables/1/status` `{"status":"INVALID_STATE"}` → `400`.
  - `DELETE /products/999999` `{"reason":"ab"}` → `400` `{"error":"Vui lòng nhập lý do xóa (ít nhất 3 ký tự)"}`.
  - `DELETE /roles/1` → `400` `{"error":"Không thể xóa vai trò mặc định của hệ thống (ADMIN)"}`.
- **Điểm bất thường phát hiện được:**
  - `PUT /settings` với `{"unrecognized_key": "1"}` **không báo lỗi `400`** mà âm thầm bỏ qua mọi key không nằm trong `allowedKeys` và trả `200 {"message": "Đã lưu cấu hình"}` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4606-L4665)).

### 3.5. Kiểm thử Không tìm thấy Dữ liệu (`404 Not Found`) & Các Sai lệch Mã HTTP

| Request kiểm thử | Mã mong đợi | Mã thực tế | Nội dung phản hồi & Phân tích nguyên nhân |
| :--- | :---: | :---: | :--- |
| `GET /public/products/999999` | `404` | `404` | `{"error":"Không tìm thấy món ăn"}` — **Chuẩn**. |
| `GET /public/orders/ORD-00000000` | `404` | `404` | `{"error":"Không tìm thấy đơn hàng"}` — **Chuẩn**. |
| `GET /public/reservations/RSV-000000` | `404` | `404` | `{"error":"Không tìm thấy lịch đặt bàn với mã RSV-000000"}` — **Chuẩn**. |
| `GET /public/uploads/missing_audit_image.png` | `404` | `404` | `{"error":"Không tìm thấy ảnh"}` — **Chuẩn**. |
| `PUT /roles/999999`, `PUT /employees/999999`, `PUT /reservations/999999`, `PUT /tables/999999/status` | `404` | `404` | Đều kiểm tra `SELECT` trước khi `UPDATE` và trả JSON `404` — **Chuẩn**. |
| `DELETE /products/999999`, `DELETE /roles/999999`, `DELETE /void-reasons/999999` | `404` | `404` | Đều trả JSON `404` — **Chuẩn**. |
| `POST /reservations/999999/seat`, `POST /void-reasons/999999/restore`, `POST /backups/restore` (file giả) | `404` | `404` | Đều trả JSON `404` — **Chuẩn**. |
| **`PUT /products/999999` (`{"product_name":"Ghost"}`)** | `404` | **`200` (!)** | Trả `{"message":"Đã cập nhật"}` dù `product_id = 999999` không tồn tại! Lỗi chung của cả 16 thực thể dùng `crud()` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1606-L1620)). |
| **`POST /orders/999999/checkout` & `POST /tables/999999/checkout`** | `404` | **`400` (!)** | Trả `400 {"error":"Không tìm thấy đơn hàng"}` và `400 {"error":"Không tìm thấy bàn cần thanh toán"}` do khối `catch (e)` ép mọi `Exception` về mã `400` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3025-L3027), [#L3096-L3098](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3096-L3098)). |
| **`GET /does-not-exist-endpoint` (Có Admin Token)** | `404` JSON | **`404 text/plain`** | `shelf_router` trả chuỗi thuần `"Route not found"` (`text/plain; charset=utf-8`) thay vì JSON `{"error": ...}`. |
| **`GET /does-not-exist-endpoint` (Không có Token)** | `404` | **`401` (!)** | Middleware `auth(db)` chặn trước khi khớp route nên mọi URL không tồn tại (ngoài `/public/*`) trả `401` thay vì `404`. |

### 3.6. Kiểm thử Lỗi Máy chủ (`500 Internal Server Error`)

- **Request:** `GET http://127.0.0.1:8082/settings` (với Admin Bearer JWT hợp lệ).
- **Kết quả thực tế:** `HTTP 500` (`2.7ms`), `Content-Type: text/plain`, body `"Internal Server Error"`, **mất toàn bộ CORS headers**!
- **Bằng chứng nguyên nhân gốc:**
  1. Trong [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4567-L4584), `GET /settings` đọc cột `setting_value` kiểu `TEXT` từ bảng `store_settings`. Thư viện `mysql1` trả về đối tượng `Blob` cho cột `TEXT` chứa chuỗi tiếng Việt có dấu (`tagline`, `opening_hours`, `receipt_footer`).
  2. Handler gán thẳng `map[r['setting_key'].toString()] = r['setting_value']` rồi truyền vào `js(200, map)` (`jsonEncode`) mà **không** gọi `toJson(map)` hoặc `.toString()`, dẫn đến ném ngoại lệ `JsonUnsupportedObjectError: Converting object to an encodable object failed: Instance of 'Blob'`.
  3. Do handler không có `try/catch` và middleware `cors()` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L413-L418)) không bọc `try/catch` quanh `await inner(req)`, ngoại lệ văng thẳng ra tầng `shelf_io` ngoài cùng, làm mất cả JSON error format lẫn CORS headers!

---

## 4. Danh mục Kịch bản Không Thực Thi Ghi Trực Tiếp (`BLOCKED BY RULE 5`)

Các luồng ghi dữ liệu hợp lệ (`POST` tạo mới `201`, `PUT` cập nhật thành công `200`, `DELETE` xóa mềm `200`, `POST /backups` sinh file `.sql`, `POST /backups/restore` nạp đè SQL) **không được bắn payload ghi thật vào `restaurant_pos`** để tuân thủ nghiêm ngặt Quy tắc Kiểm toán số 4 & số 5 (`Không tự ý thay đổi Database`). Logic của các luồng này đã được kiểm chứng đầy đủ thông qua đọc mã nguồn từng dòng kết hợp đối chiếu hai bộ test tích hợp sẵn có trong kho mã ([p0_critical_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/p0_critical_test.dart) và [e2e_luxury_sync_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/e2e_luxury_sync_test.dart)).


---

<!-- Nguồn thành phần 3/4: BACKEND_AUDIT.md -->

# BACKEND AUDIT — BÁO CÁO KIỂM TOÁN TOÀN DIỆN BACKEND (GIAI ĐOẠN 6)

> [!IMPORTANT]
> Báo cáo này đánh giá toàn bộ 15 hạng mục kỹ thuật của Backend (`myapp/backend` — Dart `3.14.0` + `shelf` `1.4.2` + `shelf_router` `1.1.4` + `shelf_web_socket` `2.0.1` + `mysql1` `0.20.0`) dựa trên rà soát 100% mã nguồn ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart) `5,905` dòng & [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart) `2,255` dòng) và 111 kịch bản kiểm thử HTTP trực tiếp.

---

## 1. Kiến trúc Phân tầng Backend (Tiêu chí #1 – #6: Endpoint, Method, Controller, Service, Repository, DTO/Model)

```mermaid
flowchart LR
    Req["HTTP / WS Request"] --> Log["logRequests()"]
    Log --> Cors["cors() Middleware"]
    Cors --> Auth["auth(db) JWT Middleware"]
    Auth --> Router["shelf_router (120 Handlers)"]
    Router --> Inline["Inline Closures & crud() Factory\n(server.dart + part luxury_module.dart)"]
    Inline --> DbQueue["Db._tail Single-Connection FIFO Queue"]
    DbQueue --> MySQL[("MySQL 8.4\nrestaurant_pos")]
```

| Hạng mục Kiểm toán | Hiện trạng Thực tế trong Mã nguồn | Đánh giá & Rủi ro Kiến trúc |
| :--- | :--- | :--- |
| **1 & 2. Endpoint & HTTP Method** | Tổng cộng **120 endpoints**: `43` `GET` REST, `2` `GET` WebSocket (`/ws`, `/public/ws`), `34` `POST`, `23` `PUT`, `18` `DELETE`, **`0` `PATCH`**. | Không hỗ trợ `PATCH`; `Access-Control-Allow-Methods` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L406)) cũng bỏ qua `PATCH`. |
| **3. Controller & Route** | **Không tách lớp Controller riêng.** Toàn bộ `8,160` dòng code nằm chung trong 1 thư viện Dart duy nhất (`bin/server.dart` ghép `part 'luxury_module.dart';`). Các route được gắn trực tiếp vào biến `final router = Router()` bên trong hàm `main()` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2208-L5892)) và `registerLuxuryRoutes()` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L904-L2254)). | **Monolithic Closure**: Khó bảo trì, khó viết unit test cô lập từng controller mà không phải khởi chạy toàn bộ server và MySQL. |
| **4. Service Layer** | **Không có class Service độc lập.** Logic nghiệp vụ phức tạp được viết dưới dạng các hàm top-level dùng chung biến trạng thái toàn cục: `_evaluateHappyHours` ([#L1730](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1730)), `_resolveAndLockCouponInTx` ([#L1810](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1810)), `_assertAndLockAvailableStockInTx` ([#L1930](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1930)), `_checkoutOrderAtomic` ([#L2055](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2055)), `_computeReservationAvailability` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L757)). | Logic tính tiền POS (`/orders`), đơn khách (`/public/orders`) và nhận bàn (`/reservations/<id>/seat`) bị lặp lại ở 3 nơi khác nhau dẫn đến lệch nghiệp vụ (xem `[BE-BUG-06]`). |
| **5. Repository Layer** | **Không có Repository pattern.** Truy vấn SQL thuần nằm rải rác trực tiếp trong từng route closure, ngoại trừ hàm sinh route tự động `crud(...)` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1458-L1721)) dùng chung cho 16 bảng danh mục. | Truy vấn dùng parameterized `?` an toàn cho giá trị, nhưng ghép chuỗi tên bảng/cột ở `crud()` và `void-reasons` (đã giới hạn qua hằng số nội bộ). |
| **6. DTO & Model** | **Không có bất kỳ class DTO hay Domain Model nào (`0` model classes).** Toàn bộ request body (`readJson` -> `Map<String, dynamic>`) và kết quả SQL (`ResultRow` -> `toJson` -> `Map<String, dynamic>`, [#L425-L453](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L425-L453)) đều thao tác qua `Map` không kiểu tĩnh. | Mất an toàn kiểu tại thời điểm biên dịch; gây ra lỗi crash `500` trực tiếp tại `GET /settings` khi quên bọc `toJson()` cho kiểu `Blob`! |

---

## 2. Middleware, Xác thực & Phân quyền (Tiêu chí #7, #8, #9)

### 2.1. Middleware Pipeline ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5895-L5899))
Thứ tự thực thi: `logRequests()` → `cors()` → `auth(db)` → `router.call`.
1. **CORS mở toàn bộ (`*`) & Mất CORS khi lỗi `500`:** `_corsHeaders` ([#L404-L410](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L404-L410)) đặt cứng `'Access-Control-Allow-Origin': '*'`. Nghiêm trọng hơn, hàm `cors()` ([#L413-L418](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L413-L418)) gọi `final res = await inner(req);` **không có `try/catch`**: khi một handler ném lỗi chưa bắt (như `GET /settings`), ngoại lệ văng xuyên qua `cors()`, trả về `500` không kèm header CORS.
2. **Thứ tự `auth(db)` chạy trước `router`:** Bất kỳ đường dẫn không tồn tại nào không bắt đầu bằng `public/` (ví dụ `GET /does-not-exist`) đều bị chặn `401 Unauthorized` khi không có token thay vì `404 Not Found`.
3. **Rate Limiter lưu trên RAM & Giả mạo được IP (`[BE-BUG-03]`):** Hàm `_clientIpOf(Request r)` ([#L91-L101](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L91-L101)) tin tưởng tuyệt đối header `X-Real-IP` và `X-Forwarded-For` từ client. Nếu cổng `:8082` bị gọi trực tiếp (hoặc proxy không ghi đè), kẻ tấn công chỉ cần đổi ngẫu nhiên `X-Real-IP` trên mỗi request để vượt qua hoàn toàn giới hạn brute-force `/login` (`10 lần/60s`), spam `/public/orders` (`20/60s`) và `/public/reservations` (`12/60s`). Ngoài ra `_rateLimitBuckets` nằm trên RAM nên mất sạch khi container khởi động lại.

### 2.2. Authentication (Xác thực — Tiêu chí #8)
- **Mật khẩu:** Băm bằng `BCrypt.gensalt()` / `BCrypt.checkpw()` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2446-L2460)), có cơ chế tự nâng cấp mật khẩu plaintext cũ sang BCrypt khi đăng nhập.
- **JWT (`HS256`) & Khóa bí mật:**
  - Trong `docker-compose.yml` ([#L39](file:///Users/aigen/Downloads/bai_thu-main/myapp/docker-compose.yml#L39)), giá trị mặc định `pos_secret_key_2024` chỉ dài 19 ký tự (`< 32`). Vì `APP_ENV` mặc định là `development`, hàm `_resolveJwtSecret()` ([#L20-L42](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L20-L42)) tự động rơi về chuỗi khóa mặc định công khai trong mã nguồn (`dev-secret-dai-it-nhat-32-ky-tu-nhe`)! Nếu triển khai thực tế mà quên đặt cả `APP_ENV=production` lẫn `JWT_SECRET >= 32 ký tự`, bất kỳ ai đọc mã nguồn đều có thể tự ký JWT Admin hợp lệ!
- **Không có cơ chế Thu hồi Token (`Logout` / Revocation):** JWT có thời hạn cứng **7 ngày** (`Duration(days: 7)`, [#L2482](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2482)), không có endpoint `/logout`, không có `jti` hay bảng phiên đăng nhập. Điểm sáng bảo mật là `_resolveActiveUser` ([#L1336-L1369](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1336-L1369)) kiểm tra trực tiếp `users.is_active` và `roles.role_name` từ MySQL trên **mỗi request**, nên khóa tài khoản (`is_active = 0`) hoặc hạ quyền sẽ có hiệu lực tức thì.

### 2.3. Authorization & RBAC (Phân quyền — Tiêu chí #9)
Hệ thống định nghĩa **44 mã quyền** trong bảng `permissions` (`36` quyền gốc POS + `8` quyền mở rộng `reservations`, `contacts`, `reviews`, `events`). Tuy nhiên tồn tại **4 lỗ hổng không đồng nhất trong kiểm tra phân quyền (`[BE-BUG-04]`)**:
1. **Bỏ qua bảng `role_permissions` tại các API cốt lõi POS:** `POST /orders` ([#L2530](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2530)), `POST /orders/<id>/checkout` ([#L2985](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2985)), `POST /tables/<id>/checkout` ([#L3035](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3035)) và `PUT /tables/<id>/status` ([#L3478](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3478)) kiểm tra cứng chuỗi `role != 'ADMIN' && role != 'MANAGER' && role != 'CASHIER'` thay vì gọi `hasPermission(...)`! Hệ quả: Dù Admin tắt quyền `tables.write` hoặc quyền thu ngân của `CASHIER`/`MANAGER` trên màn hình Phân quyền (`/permissions`), nhân viên đó **vẫn tạo đơn, thanh toán và đổi trạng thái bàn bình thường**!
2. **Thiếu kiểm tra quyền trên Ca làm việc (`/sessions/*`):** Ba endpoint `GET /sessions/current`, `POST /sessions/open`, `POST /sessions/close` ([#L2228-L2332](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2228-L2332)) **không kiểm tra bất kỳ quyền RBAC nào** — mọi tài khoản nhân viên đang hoạt động đều có thể tự mở hoặc chốt ca của toàn cửa hàng!
3. **Mâu thuẫn Vai trò Tùy chỉnh (`/roles` vs `/employees`):** Backend cho phép tạo vai trò mới qua `POST /roles` ([#L4237](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4237)), nhưng `POST /employees` ([#L4400](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4400)) và `PUT /employees/<id>` ([#L4516](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4516)) lại chặn cứng chỉ cho phép 3 chuỗi `['ADMIN', 'MANAGER', 'CASHIER']`, khiến mọi role mới tạo ra không bao giờ gán được cho nhân viên!
4. **`GET /me` không trả về danh sách `permissions`:** `POST /login` trả mảng `permissions`, nhưng `GET /me` ([#L2516-L2521](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2516-L2521)) chỉ trả `{id, name, email, role}`.

---

## 3. Validation, Error Handling & Response Format (Tiêu chí #10, #11, #12)

### 3.1. Kiểm tra Dữ liệu Đầu vào (Validation — Tiêu chí #10)
- **Điểm mạnh:** Có hàm `_validateCrudPayload` ([#L190-L401](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L190-L401)) kiểm tra biên giá âm, phần trăm `0..100`, độ dài chuỗi, định dạng SĐT/Email; kiểm tra **magic bytes** file ảnh upload (`PNG`, `JPEG`, `WEBP`, `GIF`, tối đa `5MB`, [#L140-L175](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L140-L175)) và chặn path traversal ở `/public/uploads/<name>` & `/backups/restore`.
- **Các kẽ hở Validation (`[BE-BUG-06]`):**
  1. `POST /products` không bắt buộc truyền `category_id`: Hook `beforeSave` của `products` ([#L3266](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3266)) chỉ kiểm tra `if (body.containsKey('category_id'))`, cho phép tạo món ăn mồ côi `category_id = NULL`.
  2. `crud('contacts')` ([#L390-L392](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L390-L392)) không kiểm tra giá trị `status` thuộc `ENUM('NEW','READ','REPLIED','ARCHIVED')` trước khi chạy SQL `UPDATE`, nên truyền `status` lạ sẽ gây lỗi MySQL `Data truncated` -> `400` thô.
  3. `PUT /settings` ([#L4606](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4606)) âm thầm lờ đi các key sai tên và vẫn trả `200 OK`.
  4. `POST /public/orders` ([#L5574-L5579](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5574-L5579)) chặn cứng bàn đang `OCCUPIED` hoặc `RESERVED` (`409 Conflict`), khiến thực khách đang ngồi ăn tại bàn (hoặc vừa được lễ tân nhận bàn từ phiếu đặt trước) **không thể quét mã QR gọi thêm món lượt thứ 2**!
  5. `POST /public/reservations` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1312)) lưu giá món đặt trước (`reservation_items.unit_price`) theo giá gốc thay vì giá ưu đãi Happy Hour hiển thị trên giao diện.

### 3.2. Xử lý Lỗi (Error Handling — Tiêu chí #11)
1. **Crash `HTTP 500` tại `GET /settings` (`[BE-BUG-01]`):** Không bọc `try/catch` và không chuyển đổi kiểu `Blob` của cột `TEXT` `setting_value` trước khi `jsonEncode` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4567-L4584)).
2. **Nguy cơ `HTTP 500` tại `PUT /permissions/<role>/<permission>` (`[BE-BUG-08]`):** Chỉ bắt `on FormatException` ([#L4735](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4735)), không bắt `MySqlException`. Nếu truyền `role_id` hoặc `permission_id` là số nguyên không tồn tại (ví dụ `PUT /permissions/9999/9999` với `{"enabled": true}`), câu lệnh `INSERT IGNORE INTO role_permissions` hoặc lỗi kết nối có thể ném ngoại lệ chưa xử lý hoặc báo thành công giả dù ID không tồn tại.
3. **Rò rỉ chi tiết ngoại lệ nội bộ (`$e`) ra JSON phản hồi:** Nhiều khối `catch (e)` nối trực tiếp chuỗi ngoại lệ Dart/MySQL vào trường `error` trả về cho client (ví dụ `crud` `POST`/`PUT` dòng `1556`, `1622`: `'error': 'Không lưu được dữ liệu: $e'`; `cancel reservation` dòng `1574`; `seat reservation` dòng `2192`), có thể làm lộ cấu trúc bảng/ràng buộc SQL.
4. **Ánh xạ sai mã trạng thái HTTP (`[BE-BUG-07]`):**
   - `PUT /<crud>/<id>` không kiểm tra sự tồn tại của `<id>`, luôn trả `200` cho bản ghi không tồn tại.
   - `POST /orders/<id>/checkout` và `POST /tables/<id>/checkout` trả `400` thay vì `404` khi không tìm thấy đơn/bàn.

### 3.3. Tính Nhất quán của Response Format (Tiêu chí #12)
Backend **không có chuẩn Envelope thống nhất**, tồn tại ít nhất **7 kiểu cấu trúc phản hồi** khác nhau:
- Mảng JSON trần `[...]` (`GET /products`, `GET /employees`, `GET /reports/*`, `GET /public/reviews`).
- Object bọc danh sách kèm metadata (`GET /reservations` -> `{reservations, summary}`; `GET /public/menu` -> `{categories, products, ...}`).
- Tạo mới thành công `201`: khi thì `{"id": 12}`, khi thì `{"id": 12, "role_name": "..."}`, khi thì toàn bộ snapshot object (`POST /reservations`).
- Cập nhật/Xóa thành công `200`: lúc trả `{"message": "..."}` (`crud PUT`), lúc trả `{"ok": true}` (`PUT/DELETE /roles/<id>`).
- **Kiểu dữ liệu tiền tệ / số học không đồng nhất:** Do `mysql1` trả `DECIMAL` và `SUM()` dưới dạng chuỗi hoặc số tùy ngữ cảnh, trong cùng một JSON `GET /dashboard/summary`, `"orders": 2` là `int` nhưng `"revenue": "3904200.00"` và `"pending_reservations": "0"` lại là `String`!
- **Phản hồi không phải JSON:** Route không khớp (`404 Route not found`), `OPTIONS` preflight, và lỗi `500` chưa bắt trả về `text/plain` thay vì `application/json`.

---

## 4. Kết nối Database & Quản lý Transaction (Tiêu chí #13, #14)

### 4.1. Lớp Kết nối Database `Db` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L466-L605) — `[BE-BUG-02]`)
- **Điểm nghẽn Kiến trúc Nghiêm trọng — Chỉ dùng 1 Kết nối MySQL duy nhất (`Single Serialized Connection`):**
  - Class `Db` chỉ giữ **đúng 1 biến `MySqlConnection? _connection`** cho toàn bộ tiến trình Backend và tuần tự hóa mọi truy vấn của cả Customer Website lẫn Admin POS qua một hàng đợi Promise đơn luồng `Future<void> _tail = Future<void>.value()` (`_run()`, [#L523-L527](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L523-L527)).
  - **Hệ quả:** Không có Connection Pool! Khi Admin chạy báo cáo doanh thu dài ngày hoặc khi một transaction thanh toán đang giữ lock, toàn bộ khách hàng truy cập thực đơn trên Website đều phải xếp hàng chờ tuần tự.
- **Nguy cơ Deadlock Tiềm ẩn trong `db.transaction()`:** Hàm `db.transaction()` ([#L574-L605](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L574-L605)) chạy bên trong `_run()`. Nếu bất kỳ đoạn code nào bên trong callback `db.transaction((tx) => ...)` vô tình gọi `db.q(...)` hoặc `db.exec(...)` thay vì `tx.q(...)` / `tx.exec(...)`, `_tail` sẽ chờ chính nó và gây **treo cứng vĩnh viễn (Deadlock) toàn bộ Backend**! (Hiện tại các hàm helper `*InTx` đã truyền `DbTx tx` đúng cách, nhưng thiết kế này cực kỳ mong manh khi mở rộng POS).
- **Rủi ro Khôi phục Sao lưu (`POST /backups/restore`, [#L4835-L4860](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4835-L4860)):** Tiến trình chạy lệnh shell ngoài `mysql` để nạp đè toàn bộ bảng trong khi `_connection` đơn lẻ của Dart vẫn đang mở mà không đóng/reset kết nối sau khi restore.

### 4.2. Kiểm toán Transaction & Khóa Đồng thời (Tiêu chí #14 — `[BE-BUG-05]`)

| Nghiệp vụ Ghi Nhiều Bảng | Có dùng `db.transaction`? | Có khóa dòng `FOR UPDATE`? | Đánh giá & Lỗ hổng Phát hiện |
| :--- | :---: | :---: | :--- |
| `POST /orders` & `POST /public/orders` | **Có** | **Có** (`products`, `coupons`) | **Tốt:** Khóa `SELECT ... FOR UPDATE` chống bán âm tồn kho và chống dùng lố lượt coupon. |
| `_checkoutOrderAtomic` (`/orders/<id>/checkout`, `/tables/<id>/checkout`) | **Có** | **Có** (`orders`, `products`) | **Tốt:** Chặn thanh toán trùng (`status = COMPLETED`), trừ kho và ghi `inventory_transactions` nguyên tử. |
| `crud DELETE` (Soft-delete + `deleted_records`) | **Có** | Không cần | **Tốt:** Đảm bảo tính nhất quán khi đưa vào thùng rác. |
| **`POST /reservations/<id>/seat`** ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1988-L2154)) | **Một phần** | **Chỉ khóa `dining_tables`** | **LỖI `[BE-BUG-05a]`:** Đọc trạng thái `reservations` **bên ngoài** transaction (2 thu ngân bấm "Nhận khách" cùng lúc có thể tạo đúp 2 đơn POS!) và chuyển món đặt trước sang `order_items` **không gọi `_assertAndLockAvailableStockInTx`** (có thể tạo đơn vượt quá số lượng tồn kho!). |
| **`POST /employees`** ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4411-L4423)) | **KHÔNG** | Không | **LỖI `[BE-BUG-05b]`:** `INSERT INTO users` và `INSERT INTO user_roles` chạy rời nhau ngoài transaction; nếu bước 2 lỗi sẽ sinh tài khoản nhân viên mồ côi không có role. |
| **`DELETE /roles/<id>`** ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4348-L4349)) | **KHÔNG** | Không | **LỖI `[BE-BUG-05c]`:** Xóa `role_permissions` và xóa `roles` không nằm trong cùng transaction. |
| **`PUT /settings`** ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4654-L4662)) | **KHÔNG** | Không | **LỖI `[BE-BUG-05d]`:** Vòng lặp cập nhật tới 10 dòng `store_settings` không bọc transaction. |
| **`DELETE /void-reasons/<id>`** ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3554-L4188)) | **Có** | Không | **LỖI `[BE-BUG-05e]`:** Hàm kiểm tra quan hệ `inspectEntityRelations` và lệnh xóa vĩnh viễn (`cascade`) **chưa cập nhật các bảng mới của Luxury Module** (`reservations.area_id`, `reservations.table_id`, `reservation_items.product_id`), dù khóa ngoại có `ON DELETE SET NULL`, báo cáo liên kết trước khi xóa vĩnh viễn bị thiếu thông tin đặt bàn liên quan. |

---

## 5. Danh mục API Chưa Được Sử Dụng (Tiêu chí #15 — `15` Endpoints)

Đối chiếu toàn bộ mã nguồn `myapp/customer-web/src` và `myapp/frontend/lib` xác nhận **15/120 endpoints** của Backend hiện chưa được bất kỳ luồng giao diện người dùng nào kích hoạt:
1. `GET /public/reviews` — Customer Web lấy đánh giá gộp sẵn trong `GET /public/showcase`.
2. `GET /public/events` — Customer Web lấy sự kiện gộp sẵn trong `GET /public/showcase`.
3. `POST /register` — Đã khóa cứng `403` sau khi seed Admin và đã gỡ khỏi UI đăng nhập.
4. `GET /me` — Không có màn hình nào trong Flutter hay React gọi kiểm tra hồ sơ phiên hiện tại.
5. `GET /sessions/current` — Chỉ có hàm chết `Api.currentSession()` trong `api.dart`, không gắn vào UI.
6. `POST /sessions/open` — Chỉ có hàm chết `Api.openSession()` trong `api.dart`, không gắn vào UI.
7. `POST /sessions/close` — Chỉ có hàm chết `Api.closeSession()` trong `api.dart`, không gắn vào UI.
8. `POST /orders/<id>/checkout` — Chỉ có hàm chết `Api.checkoutOrder()` trong `api.dart` (POS thực tế gọi `POST /tables/<id>/checkout` hoặc truyền `checkout_method_id` ngay trong `POST /orders`).
9. `GET /roles` — Chỉ có hàm chết `Api.roles()`; trang Phân quyền thực tế gọi `GET /permissions`.
10. `POST /roles` — Chỉ có hàm chết `Api.createRole()`; không có nút/dialog tạo vai trò trên UI.
11. `PUT /roles/<id>` — Chỉ có hàm chết `Api.updateRole()`; không có UI sửa vai trò.
12. `DELETE /roles/<id>` — Chỉ có hàm chết `Api.deleteRole()`; không có UI xóa vai trò.
13. `POST /contacts` — Sinh tự động từ `crud('contacts')`; Admin không tạo tin nhắn liên hệ thủ công.
14. `PUT /contacts/<id>` — Đáng lẽ dùng để Admin đánh dấu `READ`/`REPLIED` và lưu `admin_reply_note`, nhưng `contacts_page.dart` truyền `canWrite: false` và thiếu Dialog phản hồi nên bị bỏ không!
15. `PUT /layout/<id>` — Sinh tự động từ `crud('layout')`; trang `layout_setup_page.dart` chỉ dùng `GET /layout`, `POST /layout`, `DELETE /layout/<id>` và `PUT /layout/reorder`.

---

## 6. Bảng Tổng hợp Các Vấn đề Kỹ thuật Backend (`[BE-BUG-01]` → `[BE-BUG-10]`)

| Mã lỗi | Mức độ | Tóm tắt Vấn đề | Vị trí Mã nguồn |
| :---: | :---: | :--- | :--- |
| **`BE-BUG-01`** | **Critical** | `GET /settings` crash **`HTTP 500`** (`Instance of 'Blob'`) do không gọi `toJson()` cho cột `TEXT`, đồng thời làm rơi CORS headers. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4567-L4584), [#L413-L418](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L413-L418) |
| **`BE-BUG-02`** | **High** | Lớp `Db` dùng duy nhất **1 kết nối MySQL tuần tự** (`_tail` mutex) cho toàn hệ thống thay vì Connection Pool; tiềm ẩn deadlock nếu gọi `db.q` lồng trong `db.transaction`. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L468-L605) |
| **`BE-BUG-03`** | **High** | Bảo mật Auth & Hạ tầng: `JWT_SECRET` mặc định trong `docker-compose.yml` ngắn `<32` ký tự nên rơi về khóa dev công khai; JWT 7 ngày không thể thu hồi (`logout`); Rate-limit tin tưởng `X-Real-IP` dễ bị giả mạo; CORS mở `*`. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L20-L42), [#L91-L101](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L91-L101), [#L2482](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2482) |
| **`BE-BUG-04`** | **High** | Lỗ hổng & bất nhất RBAC: `/orders`, `/checkout`, `/tables/<id>/status` hardcode tên role bỏ qua bảng `role_permissions`; `/sessions/*` không kiểm tra quyền; `/employees` chặn gán role tùy chỉnh tạo từ `/roles`. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2228-L2332), [#L2530](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2530), [#L4400](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4400) |
| **`BE-BUG-05`** | **High** | Thiếu Transaction & Khóa dòng: `POST /reservations/<id>/seat` kiểm tra trạng thái ngoài transaction và không khóa kiểm tra tồn kho món đặt trước; `POST /employees`, `DELETE /roles/<id>`, `PUT /settings` ghi nhiều câu SQL không có transaction. | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1988-L2154), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4411-L4423) |
| **`BE-BUG-06`** | **Medium** | Logic & Validation: `POST /public/orders` chặn bàn `OCCUPIED` (cấm khách gọi thêm món lượt 2); `POST /public/reservations` không tính giá Happy Hour; `POST /products` cho phép thiếu `category_id`; `PUT /contacts` thiếu validate `status` enum. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3266), [#L5574](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5574); [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1312) |
| **`BE-BUG-07`** | **Medium** | Sai mã trạng thái HTTP: `PUT /<crud>/<id>` trên cả 16 module luôn trả `200 OK` khi `id` không tồn tại; `POST .../checkout` trả `400` thay vì `404` khi đơn/bàn không tồn tại; route lạ không có token trả `401` trước `404`. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1606-L1620), [#L3025](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3025) |
| **`BE-BUG-08`** | **Medium** | Xử lý ngoại lệ & rò rỉ thông tin: `PUT /permissions/<role>/<permission>` không bắt `MySqlException`; nhiều catch block ghép thẳng chuỗi `$e` nội bộ vào thông báo lỗi JSON. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1556), [#L4709-L4737](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4709-L4737) |
| **`BE-BUG-09`** | **Low** | Không đồng nhất Response Format (7 kiểu envelope, số tiền lúc `String` lúc `num`, `404 Route not found` trả `text/plain`) và không hỗ trợ phương thức `PATCH`. | Toàn bộ [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart) |
| **`BE-BUG-10`** | **Low** | Kiến trúc Monolithic 2 file (`8,160` LOC), `0` lớp Controller/Service/Repository/DTO tách biệt, và tồn tại `15` endpoint dư thừa chưa kết nối giao diện. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart), [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart) |


---

<!-- Nguồn thành phần 4/4: FRONTEND_BACKEND_CONNECTION.md -->

# FRONTEND – BACKEND CONNECTION AUDIT — ĐỐI CHIẾU KẾT NỐI 2 FRONTEND & 1 BACKEND (GIAI ĐOẠN 6)

> [!NOTE]
> Báo cáo này đối chiếu trực tiếp lớp giao tiếp mạng giữa **Customer Website (`APP-01`)**, **Admin & POS Dashboard (`APP-02`)** và **Shared Backend REST/WebSocket API (`APP-03`)** để xác minh kiến trúc *"2 Frontend độc lập tương tác qua REST/WS API dùng chung 1 Backend & 1 MySQL, không truy cập Database trực tiếp"*.

---

## 1. Kiến trúc Kết nối Vật lý & Reverse Proxy

```mermaid
flowchart TD
    subgraph FE1["APP-01: Customer Website (localhost:8084)"]
        React["React 19 SPA\napi.ts + realtime.ts"]
        Nginx1["Nginx (:80)\ncustomer-web/nginx.conf"]
        React -->|"/api/*"| Nginx1
        React -->|"/api/public/ws"| Nginx1
    end

    subgraph FE2["APP-02: Admin & POS Dashboard (localhost:8083)"]
        Flutter["Flutter Web SPA\napi.dart + realtime.dart"]
        Nginx2["Nginx (:80)\nfrontend/nginx.conf"]
        Flutter -->|"/api/*"| Nginx2
        Flutter -->|"/api/ws?token=..."| Nginx2
    end

    subgraph BE["APP-03: Shared Backend (127.0.0.1:8082 -> :8080)"]
        Shelf["Dart Shelf Router\n118 REST + 2 WebSocket"]
    end

    DB[("MySQL 8.4 (:3308 -> :3306)\nrestaurant_pos (40 tables)")]

    Nginx1 -->|"proxy_pass http://backend:8080/"| Shelf
    Nginx2 -->|"proxy_pass http://backend:8080/"| Shelf
    Shelf -->|"mysql1 TCP"| DB
```

- **Tuân thủ Kiến trúc Độc lập (`PASS`):** Cả `APP-01` ([package.json](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/package.json)) lẫn `APP-02` ([pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/pubspec.yaml)) **hoàn toàn không chứa bất kỳ driver kết nối MySQL nào**; 100% dữ liệu đi qua HTTP REST và WebSocket tới `restaurant_backend:8080`.
- **Cấu hình Nginx Proxy đồng bộ:**
  - [customer-web/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf#L13-L34): Ánh xạ `/api/public/ws` (WebSocket Upgrade) → `http://backend:8080/public/ws` và `/api/` → `http://backend:8080/`.
  - [frontend/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf#L14-L35): Ánh xạ `/api/ws` (WebSocket Upgrade) → `http://backend:8080/ws` và `/api/` → `http://backend:8080/`, `client_max_body_size 10m` (khớp với giới hạn ảnh `5MB` Base64 ~ `6.7MB` JSON của `POST /uploads/image`).

---

## 2. Tổng hợp Tỷ lệ Kết nối trên 120 Endpoints của Backend

| Trạng thái Kết nối | Số lượng Endpoint | Tỷ lệ | Giải thích chi tiết |
| :--- | :---: | :---: | :--- |
| **Đã kết nối & Hoạt động thông suốt (`CONNECTED & WORKING`)** | **104 / 120** | **86.7%** | Được gọi thực tế từ UI của `APP-01` (`12` endpoints), `APP-02` (`90` endpoints) hoặc dùng chung cả hai (`2` endpoints: `/public/uploads/<name>` và hệ thống đồng bộ ảnh/cấu hình). |
| **Đã kết nối nhưng Lỗi Runtime (`CONNECTED & BROKEN`)** | **1 / 120** | **0.8%** | `GET /settings` được gọi từ `store_settings_page.dart` (`Api.getSettings()`), nhưng Backend crash `HTTP 500` (`Instance of 'Blob'`). |
| **Chưa được UI gọi tới (`UNUSED ON UI`)** | **15 / 120** | **12.5%** | Gồm `2` API public dư thừa (`/public/reviews`, `/public/events`), `2` API auth (`/register`, `/me`), `3` API ca làm việc (`/sessions/*`), `4` API quản lý role (`/roles*`), `1` API thanh toán lẻ (`/orders/<id>/checkout`), và `3` nhánh CRUD không dùng trên UI (`POST/PUT /contacts`, `PUT /layout/<id>`). |

---

## 3. Đối chiếu Kết nối Chi tiết: Customer Website (`APP-01`) ↔ Backend (`APP-03`)

File client trung tâm: [api.ts](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/services/api.ts) và [realtime.ts](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/services/realtime.ts).

| Hàm tại `customer-web` (`api.ts` / `realtime.ts`) | Trang UI gọi | Endpoint Backend | Header / Xác thực | Trạng thái Đồng bộ & Lưu ý Nghiệp vụ |
| :--- | :--- | :--- | :--- | :--- |
| `CustomerRealtime.connect()` | `StoreContext.tsx` | `GET /public/ws` | Không cần token | **ĐỒNG BỘ TỐT:** Tự động gọi lại `/public/showcase` khi Admin cập nhật món ăn, bàn, sự kiện, đánh giá hoặc cài đặt cửa hàng. |
| `CustomerApi.getShowcase()` | `StoreContext`, `HomePage`, `ExperiencePage` | `GET /public/showcase` | Public | **ĐỒNG BỘ TỐT:** Nạp trọn gói thương hiệu, khu vực bàn, món nổi bật, đánh giá, sự kiện, coupon và giờ vàng. |
| `CustomerApi.getMenu(params)` | `MenuPage`, `ReservationPage` | `GET /public/menu` | Public | **ĐỒNG BỘ TỐT:** Khớp 100% query filter (`category_id`, `q`, `dietary`, `featured`, `chef`, `sort`). |
| `CustomerApi.getProductDetail(id)` | `DishDetailPage` | `GET /public/products/<id>` | Public | **ĐỒNG BỘ TỐT:** Khớp gallery ảnh phụ, ghi chú áp dụng (`applicable_notes`) và 3 món gợi ý (`pairings`). |
| `CustomerApi.getTables()` | `CartDrawer`, `OrderPage` | `GET /public/tables` | Public | **ĐỒNG BỘ TỐT:** Trả danh sách khu vực & trạng thái bàn thời gian thực. |
| `CustomerApi.checkAvailability(...)` | `ReservationPage` | `GET /public/reservations/availability` | Public | **ĐỒNG BỘ TỐT:** Tính toán 14 khung giờ Trưa / Hoàng hôn / Tối và sức chứa ghế trống. |
| `CustomerApi.createReservation(payload)` | `ReservationPage` | `POST /public/reservations` | `X-Client-Token` (tự sinh & lưu `localStorage`) | **LỆCH NHỎ (`[BE-BUG-06]`):** Đặt bàn + món đặt trước thành công và bắn `RESERVATION_UPDATED` sang Admin POS ngay lập tức, nhưng giá món đặt trước lưu trong DB chưa áp dụng chiết khấu Giờ vàng nếu có. |
| `CustomerApi.lookupReservation(code, phone)` | `OrderTrackingPage` | `GET /public/reservations/<code>` | `X-Client-Token` + `?phone=` | **ĐỒNG BỘ TỐT:** Chặn `403` thiết bị lạ nếu không nhập đúng SĐT đăng ký. |
| `CustomerApi.cancelReservation(code, phone)` | `OrderTrackingPage` | `POST /public/reservations/<code>/cancel` | `X-Client-Token` + `phone` | **ĐỒNG BỘ TỐT:** Giải phóng bàn `RESERVED -> AVAILABLE` và bắn WebSocket sang Admin POS. |
| `CustomerApi.createOrder(payload)` | `CartDrawer`, `OrderPage` | `POST /public/orders` | `X-Client-Token` | **HẠN CHẾ NGHIỆP VỤ (`[BE-BUG-06]`):** Đặt đơn lần đầu cho bàn `AVAILABLE` rất mượt, nhưng nếu khách muốn đặt thêm món lượt 2 vào bàn đang `OCCUPIED`, Backend trả `409 Conflict`! |
| `CustomerApi.lookupOrder(code)` | `OrderTrackingPage`, `OrderPage` | `GET /public/orders/<id>` | `X-Client-Token` | **HẠN CHẾ UX:** Backend chỉ kiểm tra `X-Client-Token` (không cho xác thực dự phòng bằng SĐT như phiếu đặt bàn), nên khách mở mã đơn `ORD-...` trên điện thoại khác sẽ luôn gặp `403`. |
| `CustomerApi.sendContact(payload)` | `ContactPage` | `POST /public/contacts` | Public | **ĐỒNG BỘ 1 CHIỀU:** Gửi vào bảng `contact_messages` và báo `NEW_CONTACT` sang Admin thành công, nhưng Admin thiếu giao diện phản hồi (`PUT /contacts/<id>`). |

---

## 4. Đối chiếu Kết nối Chi tiết: Admin & POS Dashboard (`APP-02`) ↔ Backend (`APP-03`)

File client trung tâm: [api.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/api.dart) và [realtime.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/realtime.dart).

| Phân hệ Admin / POS | Hàm trong `api.dart` | Endpoint Backend | Tình trạng Kết nối & Vấn đề Phát hiện |
| :--- | :--- | :--- | :--- |
| **Đăng nhập & Thương hiệu** | `Api.publicStore()`, `Api.login()` | `GET /public/store`, `POST /login` | **HOẠT ĐỘNG TỐT:** Lưu JWT + danh sách `permissions` vào `AuthStore` (`SharedPreferences`). |
| **Đồng bộ Realtime POS** | `PosRealtime.connect()` | `GET /ws?token=<jwt>` | **HOẠT ĐỘNG TỐT:** Tự động làm mới sơ đồ bàn và đơn hàng khi có `NEW_ORDER`, `ORDER_PAID`, `TABLE_PAID`, `RESERVATION_UPDATED`, `NEW_CONTACT`. |
| **Bán hàng tại quầy (POS)** | `Api.createPosOrder()`, `Api.checkoutTable()`, `Api.updateTableStatus()` | `POST /orders`, `POST /tables/<id>/checkout`, `PUT /tables/<id>/status` | **HOẠT ĐỘNG TỐT** *(Lưu ý `[BE-BUG-04]`: Backend hardcode role, bỏ qua quyền chi tiết trong `role_permissions`)*. |
| **Điều phối Đặt bàn → POS** | `Api.reservations()`, `Api.createReservation()`, `Api.updateReservation()`, `Api.seatReservation()` | `GET/POST /reservations`, `PUT /reservations/<id>`, `POST /reservations/<id>/seat` | **HOẠT ĐỘNG KHÉP KÍN:** Duyệt bàn trên Admin cập nhật tức thì sang trang Tra cứu của Khách hàng; bấm *"Nhận khách → Mở POS"* tự sinh đơn `OPEN` trên bàn tương ứng. |
| **15/16 Danh mục CRUD** | `Api.list()`, `Api.create()`, `Api.update()`, `Api.delete()` | `/tax-rates`, `/categories`, `/products`, `/spices`, `/item-notes`, `/layout`, `/happy-hours`, `/areas`, `/tables`, `/payment-methods`, `/customers`, `/coupons`, `/devices`, `/reviews`, `/events` | **HOẠT ĐỘNG TỐT:** Mọi thay đổi món ăn, khu vực, bàn, sự kiện, đánh giá trên Admin đều bắn `notifyPublic` cập nhật sang Customer Website. |
| **Hộp thư Liên hệ (`contacts`)** | `MasterCrudPage(path: 'contacts', canWrite: false)` | `GET /contacts`, `DELETE /contacts/<id>` | **KẾT NỐI DỞ DANG (`PARTIAL`):** Backend có sẵn `PUT /contacts/<id>` để cập nhật `status` (`READ`/`REPLIED`/`ARCHIVED`) và `admin_reply_note`, nhưng `contacts_page.dart` tắt `canWrite: false` nên Admin chỉ đọc và xóa được tin nhắn! |
| **Cấu hình Cửa hàng (`settings`)** | `Api.getSettings()`, `Api.saveSettings()` | `GET /settings`, `PUT /settings` | **LỖI NGHIÊM TRỌNG (`[BE-BUG-01]`):** Khi mở `store_settings_page.dart`, `Api.getSettings()` nhận lỗi `HTTP 500` từ `GET /settings` nên toàn bộ các ô nhập bị trống rỗng! Nếu Admin nhập mới và bấm Lưu (`PUT /settings`), dữ liệu vẫn ghi xuống DB và cập nhật sang Customer Web, nhưng tải lại trang Cài đặt trên Admin lại tiếp tục lỗi `500`! |
| **Nhân sự, Phân quyền, Thùng rác, Sao lưu, Báo cáo, Upload ảnh** | `employees()`, `permissions()`, `voidReasons()`, `backups()`, `dashboardSummary()`, `report*()`, `uploadImageBytes()` | `/employees*`, `/permissions*`, `/void-reasons*`, `/backups*`, `/dashboard/summary`, `/reports/*`, `/uploads/image` | **HOẠT ĐỘNG TỐT:** Tất cả đã kết nối đúng đường dẫn, truyền đúng tham số và hiển thị dữ liệu thật từ MySQL. |

---

## 5. Danh mục Hàm API Dư thừa (Dead Client Methods) trong Frontend

Kiểm tra chéo toàn bộ lệnh gọi hàm trong `myapp/frontend/lib/` và `myapp/customer-web/src/` phát hiện **8 phương thức client đã viết trong [api.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/api.dart) nhưng không có bất kỳ màn hình nào gọi tới** (`0` dead methods bên phía `api.ts` của Customer Web):

| # | Phương thức không sử dụng trong [api.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/api.dart) | Dòng code | Endpoint đích tương ứng | Nguyên nhân không được sử dụng |
| :---: | :--- | :---: | :--- | :--- |
| 1 | `Api.currentSession()` | `#L156-L157` | `GET /sessions/current` | Chưa xây dựng giao diện Mở/Đóng ca thu ngân trên POS. |
| 2 | `Api.openSession(double openingBalance)` | `#L159-L162` | `POST /sessions/open` | Chưa xây dựng giao diện Mở/Đóng ca thu ngân trên POS. |
| 3 | `Api.closeSession({...})` | `#L164-L172` | `POST /sessions/close` | Chưa xây dựng giao diện Mở/Đóng ca thu ngân trên POS. |
| 4 | `Api.checkoutOrder(int orderId, int methodId)` | `#L208-L212` | `POST /orders/<id>/checkout` | POS dùng `Api.checkoutTable()` gom toàn bộ đơn mở của bàn hoặc truyền `checkout_method_id` khi tạo đơn. |
| 5 | `Api.roles()` | `#L283-L284` | `GET /roles` | `permissions_page.dart` đã lấy danh sách roles trực tiếp từ `GET /permissions`. |
| 6 | `Api.createRole(...)` | `#L286-L293` | `POST /roles` | Giao diện Phân quyền chưa có chức năng thêm vai trò tùy chỉnh. |
| 7 | `Api.updateRole(...)` | `#L295-L303` | `PUT /roles/<id>` | Giao diện Phân quyền chưa có chức năng đổi tên/mô tả vai trò. |
| 8 | `Api.deleteRole(int id)` | `#L305-L306` | `DELETE /roles/<id>` | Giao diện Phân quyền chưa có nút xóa vai trò. |


---
