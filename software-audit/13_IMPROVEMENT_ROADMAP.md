# 13_IMPROVEMENT_ROADMAP — LỘ TRÌNH KHẮC PHỤC & NÂNG CẤP HỆ THỐNG THEO THỨ TỰ ƯU TIÊN (GIAI ĐOẠN 12)

- **Hồ sơ thuộc bộ tài liệu:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit) • Sổ theo dõi: [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) • Quy tắc: [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md)
- **Chế độ kiểm toán:** Read-Only 100% (`0` chỉnh sửa mã nguồn ứng dụng, `0` biến đổi dữ liệu MySQL)
- **Tóm tắt phạm vi hồ sơ:** Kế hoạch hành động kỹ thuật tuần tự qua 4 Đợt (`TASK-01` → `TASK-24`) xử lý triệt để toàn bộ 45 lỗi (`BUG-01` → `BUG-45`), đầy đủ 9 thuộc tính bắt buộc cho từng nhiệm vụ.

---

<!-- Nguồn thành phần 1/1: IMPROVEMENT_ROADMAP.md -->

# IMPROVEMENT ROADMAP — KẾ HOẠCH KHẮC PHỤC & LỘ TRÌNH NÂNG CẤP THEO THỨ TỰ (GIAI ĐOẠN 12)

> [!IMPORTANT]
> Kế hoạch này sắp xếp toàn bộ **45 lỗi đã kiểm chứng (`BUG-01` → `BUG-45`)** thành **24 Nhiệm vụ Kỹ thuật (`TASK-01` → `TASK-24`)** thực thi tuần tự qua **4 Đợt (Phases)** dựa trên mức độ rủi ro và quan hệ phụ thuộc hệ thống. Mỗi nhiệm vụ tuân thủ đầy đủ **9 thuộc tính bắt buộc**: *Mã nhiệm vụ, Module, Mô tả, Nguyên nhân, File liên quan, Mức ưu tiên, Phụ thuộc, Tiêu chí hoàn thành* và *Test Case cần chạy lại*.

---

## Tổng Quan Thứ Tự Thực Thi 4 Đợt Khắc Phục

```mermaid
flowchart LR
    P0["ĐỢT 0 (P0 - CRITICAL/HIGH)\nTASK-01 -> TASK-07\nChốt chặn Bảo mật, Sửa lỗi 500\n& Tối ưu Khởi động POS Offline"] --> P1["ĐỢT 1 (P1 - HIGH/MEDIUM)\nTASK-08 -> TASK-14\nKhép kín Vòng đời Đặt bàn - POS,\nGọi món Lượt 2, Hủy đơn & Transaction"]
    P1 --> P2["ĐỢT 2 (P2 - HIGH/MEDIUM)\nTASK-15 -> TASK-19\nResponsive Admin/POS, Touch Mobile,\nHiệu năng Ảnh/Animation & WCAG"]
    P2 --> P3["ĐỢT 3 (P3 - MEDIUM/LOW)\nTASK-20 -> TASK-24\nChuẩn hóa Schema/Index, Mở UI Ca/Log,\nTách Kiến trúc Backend & CI/CD Test"]
```

---

## ĐỢT 0: XỬ LÝ CHỐT CHẶN PHÁT HÀNH, AN TOÀN DỮ LIỆU & BẢO MẬT HẠ TẦNG (`TASK-01` → `TASK-07`)

### `TASK-01` — Khắc phục lỗi `GET /settings` sập `HTTP 500` & Khóa an toàn Form Cấu hình Cửa hàng (`BUG-01`, `BUG-25`)
- **Mã nhiệm vụ:** `TASK-01`
- **Module:** `APP-03` (`AD-07` Cấu hình hệ thống) & `APP-02` (`StoreSettingsPage`)
- **Mô tả:** Chuyển đổi giá trị đọc từ bảng `store_settings` qua hàm giải mã chuỗi `s(r[1])` trước khi `jsonEncode`, bọc `PUT /settings` bằng câu lệnh `INSERT ... ON DUPLICATE KEY UPDATE` trong `db.tx()`, khóa cứng nút `"Lưu thay đổi"` trên UI khi `_load()` thất bại hoặc thiếu quyền `settings.write`, và bổ sung 2 ô nhập `tagline`, `opening_hours`.
- **Nguyên nhân:** Driver `mysql1` trả đối tượng `Blob` cho cột `TEXT` UTF-8 khiến `jsonEncode` văng ngoại lệ `500` chưa bắt (làm rớt CORS headers); đồng thời `StoreSettingsPage` giữ các `TextEditingController` rỗng và vẫn cho bấm Lưu khi tải lỗi.
- **File liên quan:** [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4567-L4612), [store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart#L20-L120)
- **Mức ưu tiên:** **`CRITICAL`**
- **Phụ thuộc:** Không (Thực hiện đầu tiên)
- **Tiêu chí hoàn thành:** `GET /api/settings` trả `HTTP 200 OK` JSON UTF-8 đầy đủ 10 trường (gồm `tagline`, `opening_hours`); khi giả lập mất mạng, `StoreSettingsPage` hiển thị `AppErrorState` có nút `"Thử lại"` và vô hiệu hóa hoàn toàn nút `"Lưu thay đổi"`.
- **Test Case cần chạy lại:** `TC-INT-01`, `TC-API-01`, `TC-API-04`

---

### `TASK-02` — Làm sạch Tệp Sao lưu `.sql` trong Git Index, Cô lập Bí mật `.env` & Xoay vòng Khóa (`BUG-02`)
- **Mã nhiệm vụ:** `TASK-02`
- **Module:** Hạ tầng Kho mã Git & Cấu hình Môi trường (`MOD-SEC-SYS`)
- **Mô tả:** Gỡ toàn bộ 4 tệp `.sql` và `myapp/customer-web/node_modules` khỏi chỉ mục Git (`git rm --cached`), chuyển thư mục lưu trữ `backups/` sang Docker Named Volume nằm ngoài cây mã nguồn Git, hạ quyền `myapp/.env` xuống `0600`, thêm `.env*` vào `.gitignore` và thay mới `JWT_SECRET` (`>= 32 bytes` ngẫu nhiên mật mã) cùng mật khẩu tài khoản quản trị.
- **Nguyên nhân:** Các tệp dump SQL và `node_modules` đã được `git add` vào repository trước khi bổ sung quy tắc `*.sql` vào `.gitignore`.
- **File liên quan:** [.gitignore](file:///Users/aigen/Downloads/bai_thu-main/.gitignore#L51-L53), [docker-compose.yml](file:///Users/aigen/Downloads/bai_thu-main/myapp/docker-compose.yml#L30-L49), [backup.sql](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/backup.sql), [myapp/.env](file:///Users/aigen/Downloads/bai_thu-main/myapp/.env)
- **Mức ưu tiên:** **`CRITICAL`**
- **Phụ thuộc:** Không (Thực hiện song song `TASK-01`)
- **Tiêu chí hoàn thành:** `git ls-files "*.sql"` và `git ls-files "*/node_modules/*"` trả về `0` tệp; `stat -f "%Lp" myapp/.env` đạt `600`; Backend từ chối khởi động ngay lập tức ở mọi môi trường nếu thiếu `JWT_SECRET` hoặc độ dài `< 32` ký tự.
- **Test Case cần chạy lại:** `TC-QA-09`, `REG-BUG-31`

---

### `TASK-03` — Bật nén `gzip`, Chuẩn hóa Cache & Đóng gói Tài nguyên Flutter POS Chạy Độc lập Không Cần WAN (`BUG-03`, `BUG-42`)
- **Mã nhiệm vụ:** `TASK-03`
- **Module:** `APP-02` Hạ tầng Phân phối Web POS & Cấu hình Build Flutter
- **Mô tả:** Bật `gzip on; gzip_comp_level 6; gzip_types text/plain text/css application/json application/javascript application/wasm;` trong `frontend/nginx.conf`; chỉ áp `Cache-Control: no-store` trên `index.html`, `flutter_bootstrap.js`, `flutter_service_worker.js` và cho phép cache theo ETag/phiên bản đối với `main.dart.js` + `canvaskit/*`; build Flutter Web tự host bộ CanvasKit & phông chữ tiếng Việt nội bộ (không gọi `gstatic.com` lúc runtime); đồng thời bổ sung block `location ^~ /public/uploads/` cho đồng bộ với cổng `:8084`.
- **Nguyên nhân:** `frontend/nginx.conf` thiếu cấu hình `gzip` cho JS và áp nhầm `no-store` lên `main.dart.js` (`3.39 MB`), trong khi Flutter Web mặc định tải engine Wasm & font từ CDN Google.
- **File liên quan:** [frontend/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf#L1-L50), [frontend/Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/Dockerfile), [frontend/pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/pubspec.yaml)
- **Mức ưu tiên:** **`CRITICAL`**
- **Phụ thuộc:** Không
- **Tiêu chí hoàn thành:** Dung lượng truyền qua mạng của `main.dart.js` giảm từ `3.39 MB` xuống `< 950 KB` (`Content-Encoding: gzip`); lần tải lại thứ 2 nhận `304 Not Modified`; rút cáp Internet WAN bên ngoài nhưng giữ mạng LAN nội bộ thì màn hình POS `:8083/#/layout` vẫn mở và thanh toán bình thường `100%`.
- **Test Case cần chạy lại:** `TC-RES-06`, `TC-NET-03`, `TC-QA-07`

---

### `TASK-04` — Cô lập Reverse Proxy Cổng Khách hàng (`:8084`), Siết CORS & Bổ sung HTTP Security Headers (`BUG-04`, `BUG-07`)
- **Mã nhiệm vụ:** `TASK-04`
- **Module:** Hạ tầng Nginx (`APP-01`, `APP-02`) & Middleware `APP-03`
- **Mô tả:** Trên `customer-web/nginx.conf`, thu hẹp proxy chỉ cho phép `location ^~ /api/public/ { proxy_pass http://backend:8080/public/; }` và chặn `location ^~ /api/ { return 404; }`. Trên cả hai `nginx.conf`, tắt `server_tokens off;` và gắn `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, `Permissions-Policy` và `Content-Security-Policy`. Trên Backend `server.dart`, thay `Access-Control-Allow-Origin: *` bằng danh sách trắng `ALLOWED_ORIGINS` và bọc middleware JSON error toàn cục để lỗi `500` không bao giờ làm rớt CORS headers.
- **Nguyên nhân:** Cấu hình `proxy_pass` gom chung `/api/` trên cổng công khai `:8084` và middleware CORS đặt cứng dấu `*`.
- **File liên quan:** [customer-web/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf#L26-L52), [frontend/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf#L8-L49), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L395-L418)
- **Mức ưu tiên:** **`HIGH`**
- **Phụ thuộc:** `TASK-01`
- **Tiêu chí hoàn thành:** Gọi `GET :8084/api/employees` hoặc `POST :8084/api/login` bị Nginx chặn ngay `HTTP 404`; mọi phản hồi HTML trên `:8084` và `:8083` có đầy đủ 5 Security Headers và không lộ phiên bản Nginx; origin lạ bị từ chối CORS.
- **Test Case cần chạy lại:** `TC-INT-06`, `TC-INT-05`, `TC-API-01`

---

### `TASK-05` — Cơ chế Thu hồi Phiên JWT khi Đăng xuất, Vé WebSocket Ngắn hạn & Ngắt WS Sạch (`BUG-05`)
- **Mã nhiệm vụ:** `TASK-05`
- **Module:** `APP-03` Xác thực & `APP-02` (`AuthStore`, `RealtimeSync`)
- **Mô tả:** Bổ sung cột `token_version INT NOT NULL DEFAULT 1` (hoặc bảng phiên `revoked_tokens`/`jti`) vào bảng `users`, rút ngắn hạn Access JWT xuống `60 phút` (kèm làm mới phiên an toàn), mở endpoint `POST /logout` tăng `token_version` / thu hồi `jti` ngay lập tức; đổi xác thực `/api/ws` sang vé dùng một lần `30 giây` (`POST /ws-ticket`) thay vì truyền Bearer JWT dài hạn trên query URL; gọi `POST /logout` + `RealtimeSync.disconnect()` khi nhân viên bấm Đăng xuất.
- **Nguyên nhân:** Hệ thống dùng stateless JWT 7 ngày không lưu trạng thái phiên trên Server và truyền thẳng JWT qua query string `/api/ws?token=...`.
- **File liên quan:** [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1268-L1314), [auth_store.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/auth_store.dart), [realtime_sync.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/realtime_sync.dart), [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L326-L353)
- **Mức ưu tiên:** **`HIGH`**
- **Phụ thuộc:** `TASK-02`
- **Tiêu chí hoàn thành:** Sau khi gọi Đăng xuất, dùng lại JWT cũ gọi bất kỳ API nào đều bị từ chối `HTTP 401`; log truy cập của Nginx và Docker không còn chứa chuỗi Bearer JWT của nhân viên.
- **Test Case cần chạy lại:** `TC-E2E-01`, `TC-API-02`, `TC-INT-05`

---

### `TASK-06` — Thống nhất Phân quyền Động `role_permissions` trên Toàn bộ API Bán hàng, Ca làm việc & Đồng bộ Quyền UI (`BUG-06`, `BUG-23`)
- **Mã nhiệm vụ:** `TASK-06`
- **Module:** `APP-03` RBAC & `APP-02` (`AuthStore`, `AppShell`, `EmployeesPage`, `RolesPage`)
- **Mô tả:** Thay toàn bộ kiểm tra tên role cứng (`ADMIN|MANAGER|CASHIER`) trên `POST /orders`, `POST /orders/<id>/checkout`, `POST /tables/<id>/checkout`, `PUT /tables/<id>/status` và 3 API `/sessions/*` sang kiểm tra bảng `role_permissions` (`orders.write`/`orders.checkout`, `tables.write`, `sessions.write`); mở khóa `POST/PUT /employees` chấp nhận mọi vai trò tồn tại trong bảng `roles`; trả mảng `permissions` trong `GET /me` và gọi làm mới quyền trên `AppShell`; ẩn đúng các nút tắt `/reservations`, tab đáy `/products`/`/tables` và chế độ `"Bố trí nút bán"` khi thiếu quyền.
- **Nguyên nhân:** 4 API POS viết trước khi hoàn thiện ma trận `role_permissions` nên vẫn giữ điều kiện `if (!['ADMIN','MANAGER','CASHIER'].contains(role))`, và Frontend chỉ lưu quyền một lần lúc đăng nhập.
- **File liên quan:** [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2227-L2332), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2525-L3515), [auth_store.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/auth_store.dart#L56-L88), [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L315-L692), [employees_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/employees_page.dart)
- **Mức ưu tiên:** **`HIGH`**
- **Phụ thuộc:** `TASK-05`
- **Tiêu chí hoàn thành:** Khi Admin tắt quyền `tables.write` hoặc `orders.checkout` của `CASHIER` trên `/#/roles`, Backend chặn ngay `HTTP 403` trên cả CRUD lẫn các API POS tương ứng, và UI nhân viên tự ẩn nút thao tác sau khi làm mới/nhận sự kiện WS; tạo vai trò mới `HOSTESS` gán được cho nhân viên thành công.
- **Test Case cần chạy lại:** `TC-API-03`, `REG-BUG-12`

---

### `TASK-07` — Chống Giả mạo `X-Real-IP`, Áp Rate-Limit Tra cứu Đặt bàn & Gia cố Container / Stream JSON (`BUG-08`, `BUG-28`, `BUG-29`, `BUG-38`)
- **Mã nhiệm vụ:** `TASK-07`
- **Module:** `APP-03` Bảo mật Runtime & [backend/Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/Dockerfile)
- **Mô tả:** Chỉ đọc `X-Real-IP` khi địa chỉ kết nối TCP thuộc dải mạng nội bộ Docker proxy; gắn rate-limit nghiêm ngặt trên `GET /public/reservations/<code>` & `POST /uploads/image`, nâng mã đặt bàn lên chuỗi ngẫu nhiên chữ+số 8 ký tự, so khớp toàn bộ SĐT chuẩn hóa và trả thông báo lỗi đồng nhất chống dò mã; giới hạn kích thước đọc stream trong `readJson(r, maxBytes: 262144)`; ánh xạ cứng `entity_path -> (tableName, pkCol)` ở `/void-reasons`; ẩn ngoại lệ `$e` nội bộ; thu hẹp quyền đọc PII hàng loạt của `CASHIER`; sửa `r.isEmpty` trong `AuthStore` thành `false`; nâng mật khẩu nhân viên tối thiểu `8` ký tự; lọc scheme URL `cta_link`; và chuyển `backend/Dockerfile` sang biên dịch `dart compile exe` chạy dưới `USER appuser` non-root.
- **Nguyên nhân:** Thiếu kiểm tra nguồn proxy, đọc `r.readAsString()` không cắt ngưỡng RAM và dùng image SDK chạy trực tiếp quyền `root`.
- **File liên quan:** [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L91-L115), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L420-L430), [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1456-L1495), [backend/Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/Dockerfile)
- **Mức ưu tiên:** **`HIGH`**
- **Phụ thuộc:** `TASK-04`
- **Tiêu chí hoàn thành:** `docker exec restaurant_backend id` trả về user non-root; gửi body JSON `2 MB` vào `/api/login` bị ngắt sớm với `HTTP 413 Payload Too Large`; quét liên tiếp 15 mã đặt bàn sai bị chặn `HTTP 429`; không còn chuỗi lỗi SQL thô lọt ra phản hồi API.
- **Test Case cần chạy lại:** `TC-API-02`, `TC-API-03`, `TC-API-04`

---

## ĐỢT 1: KHÉP KÍN NGHIỆP VỤ NHÀ HÀNG OMNICHANNEL, VÒNG ĐỜI POS & TOÀN VẸN DỮ LIỆU (`TASK-08` → `TASK-14`)

### `TASK-08` — Mở Khóa Gọi Thêm Món Lượt 2 Tại Bàn Đang Ngồi (`OCCUPIED` / `RESERVED`) & Chuẩn hóa `order_source` (`BUG-09`, `BUG-18`)
- **Mã nhiệm vụ:** `TASK-08`
- **Module:** `CW-04` (`CartDrawer`) & `APP-03` (`POST /public/orders`)
- **Mô tả:** Cho phép thực khách đang ngồi tại bàn `OCCUPIED` (khớp `X-Client-Token` của đơn `OPEN` hiện tại trên bàn đó, hoặc khớp SĐT/mã phiếu đặt bàn đang `RESERVED`/`SEATED` tại bàn đó) hiển thị bàn của mình trong `CartDrawer` và gửi món gọi thêm gộp thẳng vào đơn `OPEN` hiện hữu của bàn (tương tự `allowMerge` của POS); đồng thời ghi tường minh `order_source = 'CUSTOMER_WEB'` và `cashier_id = NULL` khi khách tạo đơn từ Web (chỉ gán `cashier_id` của thu ngân thực tế lúc bấm Thanh toán).
- **Nguyên nhân:** `CartDrawer.tsx#L71` chỉ giữ bàn `AVAILABLE`, còn `POST /public/orders` từ chối mọi bàn khác `AVAILABLE` với lỗi `409` và bỏ trống cột `order_source` (rơi về `DEFAULT 'POS'`).
- **File liên quan:** [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx#L69-L145), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5565-L5720)
- **Mức ưu tiên:** **`HIGH`**
- **Phụ thuộc:** `TASK-04`
- **Tiêu chí hoàn thành:** Khách đặt đơn lượt 1 tại bàn `G-01` → bàn chuyển `OCCUPIED` → khách chọn thêm món tráng miệng gửi lượt 2 thành công (`HTTP 200`, cộng dồn vào đơn `KH-*` đang mở); khách ở thiết bị lạ không có `X-Client-Token` chọn nhầm bàn `G-01` vẫn bị chặn `403/409`; đơn mới tạo từ `:8084` có `order_source = 'CUSTOMER_WEB'`.
- **Test Case cần chạy lại:** `TC-E2E-03`, `TC-INT-03`

---

### `TASK-09` — Khép kín Vòng đời Đặt bàn → Nhận khách POS → Thanh toán (`BUG-10`, `BUG-22`)
- **Mã nhiệm vụ:** `TASK-09`
- **Module:** `AD-02` (`ReservationsPage`), `AD-03` (`SaleLayoutPage`) & `APP-03` (`luxury_module.dart`, `server.dart`)
- **Mô tả:** (1) Trong `POST /reservations/<id>/seat`, sao chép `reservations.client_token` sang `orders.client_token` và gắn khóa liên kết `orders.reservation_id` (hoặc tra theo `seated_order_id`) để khách xem được hóa đơn của mình trên Web; (2) Trong `POST /orders/<id>/checkout` và `POST /tables/<id>/checkout`, khi tất cả đơn của bàn hoàn tất `COMPLETED`, tự động chuyển phiếu đặt bàn liên kết từ `SEATED` sang `COMPLETED` (và dọn sạch bản ghi treo `RSV-531075` qua migration an toàn); (3) Khi bấm `"Mở đơn POS"` trên `ReservationsPage`, điều hướng tới `/layout?table_id=<id>` để `SaleLayoutPage` mở đúng bàn vừa nhận khách.
- **Nguyên nhân:** Bước tạo đơn nhận bàn bỏ trống `client_token = NULL` và hàm thanh toán bàn chỉ cập nhật `orders` + `dining_tables` mà quên cập nhật bảng `reservations`.
- **File liên quan:** [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1265-L1432), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2980-L3140), [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart#L305-L320), [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L390-L410)
- **Mức ưu tiên:** **`HIGH`**
- **Phụ thuộc:** `TASK-08`
- **Tiêu chí hoàn thành:** Sau khi nhận khách đặt bàn vào POS, khách mở thẻ đặt bàn bấm xem đơn `POS-RSV-*` trả `HTTP 200`; sau khi thu ngân thanh toán bàn đó, trạng thái phiếu đặt bàn tự động chuyển sang `COMPLETED` và phát sự kiện WebSocket cập nhật cả 2 Frontend.
- **Test Case cần chạy lại:** `TC-INT-02`, `TC-E2E-06`

---

### `TASK-10` — Bổ sung Nghiệp vụ Hủy Đơn `OPEN` & Hủy/Giảm Món Có Lý Do trên POS (`BUG-11`)
- **Mã nhiệm vụ:** `TASK-10`
- **Module:** `AD-03` (`SaleLayoutPage`) & `APP-03` (`server.dart`, bảng `order_item_voids`)
- **Mô tả:** Xây dựng API `POST /orders/<id>/cancel` và `POST /orders/<id>/items/<itemId>/void` (yêu cầu quyền `orders.write`/`orders.void` và nhập lý do bắt buộc lưu vào `order_item_voids` + `activity_logs`), hoàn trả hạn mức `coupon_usages` nếu có, tính lại tổng tiền đơn, và nếu bàn không còn đơn `OPEN` nào khác thì tự động chuyển bàn về `AVAILABLE` (hoặc `RESERVED` nếu đang có lịch giữ bàn); bổ sung nút *"Hủy món"* / *"Hủy đơn bàn"* kèm hộp thoại xác nhận lý do trên khung Hóa đơn của `SaleLayoutPage`.
- **Nguyên nhân:** Hệ thống mới xây chiều thêm món và thu tiền, thiếu chiều hủy đơn mở khiến bàn bị giam `OCCUPIED` khi nhập sai.
- **File liên quan:** [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2525-L3140), [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart)
- **Mức ưu tiên:** **`HIGH`**
- **Phụ thuộc:** `TASK-06`, `TASK-09`
- **Tiêu chí hoàn thành:** Thu ngân mở đơn `OPEN` → hủy 1 món lẻ hoặc hủy cả đơn kèm lý do → tồn kho khả dụng (`available_stock`) được hoàn lại ngay, bàn giải phóng về `AVAILABLE`, doanh thu báo cáo không bị cộng ảo và nhật ký hủy được ghi đầy đủ.
- **Test Case cần chạy lại:** `TC-E2E-05`, `TC-E2E-06`

---

### `TASK-11` — Thiết lập Connection Pool MySQL, Bọc Transaction Nguyên tử Toàn Bàn & Khóa Cạnh tranh Nhận bàn (`BUG-12`, `BUG-17`)
- **Mã nhiệm vụ:** `TASK-11`
- **Module:** `APP-03` Tầng Kết nối & Giao dịch Database (`Db`)
- **Mô tả:** Nâng cấp lớp `Db` từ 1 kết nối đơn `_tail` sang **MySQL Connection Pool** (`4–10` kết nối độc lập, mỗi `db.tx()` mượn riêng 1 kết nối vật lý từ pool); gộp vòng lặp thanh toán nhiều đơn trong `POST /tables/<id>/checkout` vào **duy nhất 1 transaction nguyên tử**; bọc `db.tx()` cho `POST /employees`, `POST /reservations`, `DELETE /roles`, `PUT /settings`; bổ sung khóa `SELECT ... FOR UPDATE` trên cả dòng `reservations`, `dining_tables` và tồn kho `products` trong `POST /reservations/<id>/seat`; thêm cờ `busy` khóa chống bấm đúp trên `ReservationsPage` và nút hủy đặt bàn của khách; tạm ngắt pool an toàn khi chạy `/backups/restore`.
- **Nguyên nhân:** Driver `mysql1` không an toàn khi chạy song song trên 1 socket nên dự án đã dùng tạm hàng đợi tuần tự `Db._tail`, và một số hàm nhiều câu SQL chưa gom chung vào 1 `tx`.
- **File liên quan:** [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L118-L216), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3031-L3140), [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1265-L1432), [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart#L244-L320)
- **Mức ưu tiên:** **`HIGH`**
- **Phụ thuộc:** `TASK-09`
- **Tiêu chí hoàn thành:** Bắn đồng thời 2 request `POST /reservations/<id>/seat` vào cùng 1 phiếu chỉ có đúng 1 request thành công `200`, request còn lại nhận `409` sạch sẽ; nếu đơn thứ 2 trên bàn gặp lỗi thanh toán thì toàn bộ bàn được `ROLLBACK` nguyên vẹn 100%.
- **Test Case cần chạy lại:** `TC-NET-04`, `REG-BUG-09`

---

### `TASK-12` — Khôi phục Hộp thư Liên hệ (`/contacts`), Chuẩn hóa Mã `404` cho `PUT /<crud>/<id>` & Đầy đủ Trường Admin CRUD (`BUG-14`, `BUG-19`, `BUG-25`)
- **Mã nhiệm vụ:** `TASK-12`
- **Module:** `AD-04`, `AD-05` (`CrudPage`, `menu.dart`) & `APP-03` (`crud()`, `PUT /reservations/<id>`, `PUT /contacts/<id>`)
- **Mô tả:** (1) Tách `_enumValues` trong `crud_page.dart` theo cặp `(path, column)` để `/contacts` hiển thị đúng dropdown `NEW / READ / REPLIED / ARCHIVED`, ẩn nút `+ Thêm mới` trên `/contacts` và tự lưu `replied_by = userId`, `replied_at = NOW()` trên Backend; (2) Trong `crud()` và `PUT /<entity>/<id>`, kiểm tra `affectedRows == 0` (hoặc `SELECT` tồn tại với `deleted_at IS NULL`) để trả đúng `HTTP 404` thay vì `200` giả; (3) Mở cập nhật `guest_name`, `guest_phone`, `dietary_notes`, `special_requests` trong `PUT /reservations/<id>`; (4) Bổ sung các trường thiếu trên `menu.dart` (`ambiance_tag` & `image_url` cho `/areas`, `cta_text` & `cta_link` cho `/events`), đổi `is_featured` & `is_approved` sang Switch/Dropdown `Có/Không`, đồng bộ độ dài SĐT `8–20` ký tự.
- **Nguyên nhân:** Dùng chung khóa `'status'` toàn cục trong `CrudPage` và bỏ qua kiểm tra `affectedRows` sau lệnh `UPDATE`.
- **File liên quan:** [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L60-L135), [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L620-L675), [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L55-L202), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1590-L1625), [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1184-L1262)
- **Mức ưu tiên:** **`HIGH`**
- **Phụ thuộc:** `TASK-01`
- **Tiêu chí hoàn thành:** Quản lý mở tin nhắn trên `/#/contacts` đổi trạng thái sang `REPLIED` kèm ghi chú thành công (`HTTP 200`, DB ghi nhận `replied_by`); gọi `PUT /api/products/999999` trả chuẩn `HTTP 404`.
- **Test Case cần chạy lại:** `TC-API-05`, `TC-UNIT-03`

---

### `TASK-13` — Xử lý Xung đột `UNIQUE` khi Xóa mềm (`deleted_at`) & Bổ sung Kiểm tra Liên kết `reservations` (`BUG-13`)
- **Mã nhiệm vụ:** `TASK-13`
- **Module:** `DB-01` Schema & `APP-03` (`/void-reasons`)
- **Mô tả:** Chuyển các ràng buộc `UNIQUE` trên các bảng có xóa mềm (`products`, `categories`, `dining_tables`, `customers`, `coupons`) sang cột sinh ảo MySQL 8.4 (ví dụ `active_unique_key GENERATED ALWAYS AS (IF(deleted_at IS NULL, product_code, NULL)) VIRTUAL` + `UNIQUE(active_unique_key)`) để bản ghi đã xóa mềm không chặn tạo mới bản ghi cùng mã/SĐT; đồng thời bổ sung kiểm tra ràng buộc bảng `reservations` và `reservation_items` vào `inspectEntityRelations` trước khi cho xóa cứng Bàn, Khu vực, Khách hàng hoặc Món ăn.
- **Nguyên nhân:** Chỉ mục `UNIQUE` truyền thống trong MySQL kiểm tra cả các dòng có `deleted_at IS NOT NULL`.
- **File liên quan:** [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L520-L920), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3871-L3960)
- **Mức ưu tiên:** **`HIGH`**
- **Phụ thuộc:** `TASK-11`
- **Tiêu chí hoàn thành:** Xóa mềm bàn `V1` hoặc mã coupon `VIP10`, sau đó tạo mới lại bàn `V1` / mã `VIP10` thành công không vướng `409`; thử xóa vĩnh viễn một bàn đang có phiếu đặt bàn lịch sử được `inspectEntityRelations` phát hiện và chặn bảo vệ toàn vẹn khóa ngoại.
- **Test Case cần chạy lại:** `TC-INT-04`, `TC-UNIT-03`

---

### `TASK-14` — Sửa Logic Sức chứa Đặt bàn Theo Từng Khu vực, Tách Dòng Giỏ Theo Ghi chú & Đồng bộ Giá/Lỗi Mạng (`BUG-20`, `BUG-21`, `BUG-24`)
- **Mã nhiệm vụ:** `TASK-14`
- **Module:** `CW-03..05`, `AD-02`, `AD-03` & `APP-03` (`_computeReservationAvailability`)
- **Mô tả:** (1) Sửa `_computeReservationAvailability` chỉ kiểm tra sức chứa tối đa trong phạm vi **cùng một khu vực** (không cộng gồn ghế ngoài trời với phòng VIP) và cho phép Admin chọn mọi số khách lẻ `1..20` kèm giữ mở modal khi API báo lỗi; (2) Đổi khóa định danh dòng giỏ hàng trên cả `CartContext.tsx` và `_posCart` thành `product_id + normalizedNotes` để tách riêng 2 phần món có độ chín/khẩu vị khác nhau; bỏ gán biến `added` bên trong `setItems` của React 19; tự làm mới giá/tồn kho giỏ từ `StoreContext` khi `F5` hoặc nhận WS và lưu `selectedCouponCode`; sửa điều kiện `Lưu đơn` POS tính `_discountEligibleGross >= minOrder`; (3) Hiển thị banner lỗi + nút *"Thử lại"* trên Customer Web khi `StoreContext.error != null` và gắn `AbortController` timeout `12s` vào `api.ts`.
- **Nguyên nhân:** Cộng tổng ghế toàn nhà hàng không nhóm theo `area_id`, dùng khóa đơn `product_id` cho dòng giỏ và bỏ quên render `StoreContext.error`.
- **File liên quan:** [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L473-L580), [CartContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/CartContext.tsx#L87-L220), [StoreContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/StoreContext.tsx#L85-L130), [api.ts](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/services/api.ts#L75-L115), [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L615-L710), [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart#L338-L462)
- **Mức ưu tiên:** **`MEDIUM`**
- **Phụ thuộc:** `TASK-08`
- **Tiêu chí hoàn thành:** Gọi availability với `party_size=30` trả `available: false` (yêu cầu liên hệ đặt tiệc riêng); thêm 1 phần Wagyu *Medium Rare* và 1 phần Wagyu *Well Done* tạo đúng 2 dòng riêng biệt; khi tắt Backend, `/menu` hiện thông báo mất kết nối kèm nút Thử lại thay vì báo *"Không khớp bộ lọc"*.
- **Test Case cần chạy lại:** `TC-E2E-02`, `TC-E2E-04`, `TC-NET-03`

---

## ĐỢT 2: NÂNG CẤP UX/UI, RESPONSIVE ĐA THIẾT BỊ, ĐIỀU HƯỚNG & HIỆU NĂNG FRONTEND (`TASK-15` → `TASK-19`)

### `TASK-15` — Khắc phục Tràn Bảng `/products` ở Desktop `1440px`, Thu gọn Sidebar POS trên Laptop `1280px` & Hiển thị Rõ Số Bàn (`BUG-15`, `BUG-33`)
- **Mã nhiệm vụ:** `TASK-15`
- **Module:** `APP-02` (`AppShell`, `SaleLayoutPage`, `CrudPage`, `design_tokens.dart`)
- **Mô tả:** (1) Bổ sung chế độ thu gọn Sidebar (`Collapsible NavigationRail` rộng `72px`) trên `AppShell` (tự động thu gọn khi mở màn hình bán hàng `/layout` ở độ rộng `1024px–1366px`) để Laptop thu ngân `1280×800` giữ nguyên giao diện POS 3 cột có khung Hóa đơn song song; (2) Trên `CrudPage`, ghim cố định cột `Thao tác (Sửa/Xóa)` bên mép phải (`Sticky Action Column`), tinh giản cột phụ trên `/products` ở `<= 1440px` và chuyển sang giao diện Thẻ (`AppListCard`) ở Tablet `768px`; (3) Trên thẻ bàn của `SaleLayoutPage`, ưu tiên hiển thị nổi bật mã số bàn cuối tên (`G-01`, `VIP 01`) hoặc cho phép xuống 2 dòng thay vì cắt `ellipsis` mất số bàn.
- **Nguyên nhân:** Sidebar chiếm cứng `272px` làm phần còn lại ở `1280px` chỉ đạt `1008px < 1120px`, và `DataTable` 12 cột không ghim cột hành động.
- **File liên quan:** [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L79-L361), [design_tokens.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/design_tokens.dart#L15-L30), [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L1890-L2010), [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart)
- **Mức ưu tiên:** **`HIGH`**
- **Phụ thuộc:** Không
- **Tiêu chí hoàn thành:** Mở `:8083/#/products` ở `1440×900`, `1280×800`, `768×1024` đều nhìn thấy và nhấn được ngay nút `Sửa/Xóa` mà không bị cắt chữ giữa chừng; mở `:8083/#/layout` ở `1280×800` hiển thị đầy đủ cả lưới món lẫn cột Hóa đơn bên phải; mọi thẻ bàn hiển thị rõ số bàn `G-01..G-09`.
- **Test Case cần chạy lại:** `TC-RES-01`, `TC-RES-02`, `TC-RES-03`, `TC-UNIT-04`

---

### `TASK-16` — Chuẩn hóa Vùng chạm `44×44 px`, Chống Auto-Zoom iOS, Chống Đè Nút `360px` & Bỏ Mở Giỏ Cưỡng bức (`BUG-16`, `BUG-33`, `BUG-39`)
- **Mã nhiệm vụ:** `TASK-16`
- **Module:** `APP-01` (`CartDrawer`, `DishDetailModal`, `ReservationPage`, `MenuPage`, `responsive.css`)
- **Mô tả:** Nâng kích thước vùng chạm các nút `-`, `+`, `Trash2` trong `CartDrawer` và `DishDetailModal` lên tối thiểu `40×40`–`44×44 px`; gắn class `.field-input` (`font-size >= 16px` trên Mobile) cho ô ghi chú món trong `CartDrawer` để chặn iOS Safari auto-zoom; tăng `padding-bottom` vùng form `/reservation` và đẩy `ScrollTopOrb` tránh khỏi vùng nút `"XÁC NHẬN ĐẶT BÀN NGAY"` ở `360×800`; sửa `DishDetailModal` khi thêm món chỉ đóng modal + hiện Toast có nút *"Xem khay món"* thay vì tự bung `CartDrawer` che thực đơn; nâng 18 selector chữ `< 12px` lên tối thiểu `12px`, nâng chiều cao ô tìm kiếm `/menu` kèm nút `×` xóa nhanh và hỗ trợ tìm kiếm bỏ dấu tiếng Việt trên cả 2 Frontend.
- **Nguyên nhân:** Nút icon đặt `padding: 0`, thiếu đệm đáy cho thanh nổi `MobileBottomDock` và gọi cứng `openCart()` sau `closeDishDetail()`.
- **File liên quan:** [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx#L298-L355), [DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx#L80-L95), [ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx), [MenuPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/MenuPage.tsx), [responsive.css](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/styles/responsive.css)
- **Mức ưu tiên:** **`HIGH`**
- **Phụ thuộc:** Không
- **Tiêu chí hoàn thành:** Đo bounding-box trên Mobile `390×844` và `360×800`: mọi nút `-`/`+`/Xóa đạt `>= 40×40 px`, không có phần tử nào che nút CTA cuối trang `/reservation`, gõ `"bo wagyu"` không dấu trả đúng 3 món Wagyu.
- **Test Case cần chạy lại:** `TC-RES-04`, `TC-RES-05`, `TC-E2E-02`

---

### `TASK-17` — Sửa Toàn bộ Liên kết Lệch Ngữ cảnh, Vòng lặp `/login` & Bổ sung Trang `404` Thân thiện (`BUG-22`, `BUG-40`)
- **Mã nhiệm vụ:** `TASK-17`
- **Module:** Điều hướng `APP-01` & `APP-02` (`Header.tsx`, `HomePage.tsx`, `ReservationPage.tsx`, `login_page.dart`, `main.dart`)
- **Mô tả:** (1) Xóa nút chết `"← Trang chủ"` trên `/#/login` (hoặc đổi thành liên kết mở trang Customer Website `:8084` cấu hình từ biến môi trường); (2) Trên `Header.tsx`, khi khách bấm vào pill mã đơn `KH-xxxx` thì gọi trực tiếp `openCart()` để mở khung theo dõi đơn, còn khi bấm vào `RSV-xxxxxx` thì điều hướng `/reservation?tab=lookup&code=RSV-xxxxxx` tự mở tab Tra cứu; (3) Bọc khung ảnh Không gian trên `HomePage.tsx` bằng `<Link to="/reservation?area=...">` khớp với nhãn con trỏ `"ĐẶT KHU NÀY"`; (4) Lắng nghe `useSearchParams` trên `ReservationPage` để `?with_preorder=1` luôn chuyển về tab `BOOK`; (5) Bổ sung trang `NotFoundPage` (`404`) đồng bộ thương hiệu trên cả React Router lẫn `GoRouter.errorBuilder`, và sửa nhãn `"Đồng bộ 15s"` trên POS khớp thực tế.
- **Nguyên nhân:** Tàn dư nút quay về `/` từ kiến trúc 1 Frontend cũ và `ReservationPage` chỉ đọc URL query lúc mount lần đầu.
- **File liên quan:** [login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart#L227-L244), [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L26-L116), [Header.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Header.tsx#L177-L186), [HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx#L371-L379), [ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx#L49-L81), [App.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/App.tsx#L69-L76)
- **Mức ưu tiên:** **`MEDIUM`**
- **Phụ thuộc:** `TASK-16`
- **Tiêu chí hoàn thành:** `0` Dead Link trên toàn hệ thống (`91/91` hạng mục ánh xạ liên kết đạt `PASS`); bấm vào pill `KH-xxxx` mở ngay thẻ đơn đang phục vụ; mở URL không tồn tại hiển thị trang `404` tiếng Việt gọn gàng trên cả `:8084` và `:8083`.
- **Test Case cần chạy lại:** Kiểm thử hồi quy toàn bộ bảng [LINK_MAPPING.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/LINK_MAPPING.md)

---

### `TASK-18` — Tối ưu Hiệu năng Tải Customer Web, Nén Ảnh Đa Độ phân giải & Dừng Vòng lặp Animation Nhàn rỗi (`BUG-30`, `BUG-31`, `BUG-32`)
- **Mã nhiệm vụ:** `TASK-18`
- **Module:** `APP-01` Hiệu năng Web & `APP-03` (`POST /uploads/image`)
- **Mô tả:** Rút thời gian `BrandPreloader` xuống gắn theo sự kiện dữ liệu thật (`<= 350ms`) thay vì khóa cứng `1.55s`; rút gọn Google Fonts từ `14` xuống `5–6` biến thể `.woff2` thiết yếu và chuyển CSS inline `<style>` sang tệp `.css` tĩnh; bổ sung `srcset`/`sizes` (`480w, 800w, 1200w`) cho toàn bộ ảnh Unsplash cùng `fetchpriority="high"` cho ảnh Hero LCP; tự động nén WebP, xóa EXIF và tạo bản thumbnail `480px` khi tải ảnh lên `POST /uploads/image`; sửa `CustomCursor` tự ngủ (`cancelAnimationFrame`) ngay khi con trỏ hội tụ đứng yên và gỡ listener `wheel` `passive: false` khỏi `SmoothScrollAndOrb` để trả lại cuộn mượt gốc của trình duyệt.
- **Nguyên nhân:** Timer giả lập trong `BrandPreloader`, vòng lặp `rAF` không điều kiện dừng và thiếu `srcset` trên thẻ `<img>`.
- **File liên quan:** [BrandPreloader.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/BrandPreloader.tsx#L23-L35), [CustomCursor.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/CustomCursor.tsx#L66-L77), [SmoothScrollAndOrb.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/SmoothScrollAndOrb.tsx#L48-L111), [index.html](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/index.html#L22-L28), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5816-L5890)
- **Mức ưu tiên:** **`MEDIUM`**
- **Phụ thuộc:** `TASK-07`
- **Tiêu chí hoàn thành:** Khi chuột đứng yên trên Desktop, CPU tiêu thụ của `CustomCursor` bằng `0%`; băng thông tải ảnh trang `/menu` trên Mobile `390px` giảm `>= 60%`; trang chủ hiển thị nội dung tương tác ngay trong `< 400ms`.
- **Test Case cần chạy lại:** `TC-QA-06`, `TC-RES-04`, `TC-RES-06`

---

### `TASK-19` — Đạt Chuẩn Trợ năng WCAG AA (Độ tương phản, Focus Trap, Semantics) & Đồng bộ Thương hiệu Admin (`BUG-34`, `BUG-35`)
- **Mã nhiệm vụ:** `TASK-19`
- **Module:** `APP-02` (`design_tokens.dart`, `app_shell.dart`, `web/index.html`) & `APP-01` (`DishDetailModal`, `CartDrawer`, `ContactPage`)
- **Mô tả:** Đổi màu nền nút CTA chính của Admin/POS từ `#059669` (`3.77:1`) sang tông đậm đạt chuẩn WCAG AA `>= 4.5:1` (ví dụ `#047857` đạt `5.48:1` hoặc đồng bộ bảng màu Fine Dining *Obsidian & Warm Gold* của *"L'Âme & Lửa"*); đồng bộ tên thương hiệu động từ `store_settings` lên Sidebar `AppShell` thay cho chuỗi cứng `"Restaurant POS"`; sửa `frontend/web/index.html` sang `lang="vi"`, bỏ `user-scalable=no` và bật hỗ trợ ngữ nghĩa trợ năng; bổ sung Focus Trap bàn phím + `aria-label` đầy đủ cho `CartDrawer`, `DishDetailModal` và `ContactPage`.
- **Nguyên nhân:** Màu `#059669` quá sáng đối với chữ trắng `14px` và template mặc định của Flutter Web khóa zoom.
- **File liên quan:** [design_tokens.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/design_tokens.dart#L39-L68), [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L125-L145), [frontend/web/index.html](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/web/index.html), [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx), [ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx)
- **Mức ưu tiên:** **`MEDIUM`**
- **Phụ thuộc:** `TASK-01`
- **Tiêu chí hoàn thành:** Toàn bộ nút bấm và văn bản trên cả 2 ứng dụng đạt độ tương phản `>= 4.5:1`; nhấn phím `Tab` bên trong `CartDrawer`/`DishDetailModal` không thoát tiêu điểm ra nền phía sau; Sidebar Admin hiển thị đúng tên nhà hàng *"L'Âme & Lửa"*.
- **Test Case cần chạy lại:** `TC-UNIT-01`, `TC-RES-01`

---

## ĐỢT 3: CHUẨN HÓA DATABASE, MỞ RỘNG TÍNH NĂNG VẬN HÀNH, KIẾN TRÚC & KIỂM THỬ TỰ ĐỘNG (`TASK-20` → `TASK-24`)

### `TASK-20` — Đồng bộ Chỉ mục/Khóa ngoại MySQL, Phân trang Server-side & Chuẩn hóa Migration (`BUG-27`, `BUG-37`)
- **Mã nhiệm vụ:** `TASK-20`
- **Module:** `DB-01` (`restaurant_pos`) & `APP-03` (`crud()`, `seed()`)
- **Mô tả:** Tạo script migration có đánh phiên bản vào bảng `schema_versions` để bổ sung đủ `6` index bị thiếu so với code, thêm index `deleted_at` (hoặc composite `(deleted_at, ...)`) trên `15` bảng xóa mềm, bổ sung `8` `FOREIGN KEY` còn thiếu (`orders.cashier_id`, `orders.session_id`, ...), dọn bảng thừa `void_reasons`; sửa hàm `seed()` kiểm tra tồn tại trước khi `INSERT` để không đốt `AUTO_INCREMENT` mỗi lần khởi động; nâng cấp `crud()` hỗ trợ phân trang server-side `?page=1&limit=25` kèm `total_count` thay cho cắt cứng `LIMIT 500`, và thống nhất mốc thời gian đối soát báo cáo theo giờ thanh toán/chốt đơn.
- **Nguyên nhân:** Các câu `ALTER TABLE` khởi tạo dùng `try/catch` nuốt lỗi khiến trôi dạt schema qua các lần nâng cấp và `CrudPage` mới phân trang ở bộ nhớ trình duyệt.
- **File liên quan:** [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L500-L1260), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1470-L1520), [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L1860-L2035)
- **Mức ưu tiên:** **`MEDIUM`**
- **Phụ thuộc:** `TASK-11`, `TASK-13`
- **Tiêu chí hoàn thành:** `EXPLAIN` các truy vấn danh mục và báo cáo đều sử dụng Index (không quét Full Table Scan trên `deleted_at`); bảng > 1.000 đơn hàng chuyển trang mượt mà trên Admin UI; khởi động lại Backend không làm tăng `AUTO_INCREMENT` của bảng `permissions`.
- **Test Case cần chạy lại:** `TC-API-01`, `TC-E2E-06`

---

### `TASK-21` — Nối Giao diện Mở/Chốt Ca Thu ngân (`work_sessions`), Tra cứu Nhật ký/Thẻ kho & Hoàn thiện Đa ảnh/Gia vị (`BUG-26`, `BUG-25`)
- **Mã nhiệm vụ:** `TASK-21`
- **Module:** `AD-03`, `AD-04`, `AD-06`, `CW-03` & `APP-03`
- **Mô tả:** (1) Xây dựng hộp thoại/màn hình *Mở ca đầu ngày – Chốt ca kiểm đếm tiền mặt cuối ngày* trên POS kết nối với 3 API `/sessions/current`, `/sessions/open`, `/sessions/close` có sẵn; (2) Mở 2 endpoint chỉ đọc `GET /reports/inventory-transactions` & `GET /reports/activity-logs` hiển thị lên Admin; (3) Hiển thị 2 thẻ KPI `pending_reservations` & `today_reservations` trên `DashboardPage`; (4) Hoàn thiện quản trị/hiển thị thư viện ảnh phụ `product_images` trên `DishDetailModal` và tùy chọn gắn `product_spices` vào món ăn (nếu nhà hàng sử dụng phụ thu topping).
- **Nguyên nhân:** Backend và Schema đã xây trước cho các tính năng này nhưng đợt phát triển Frontend chưa nối màn hình tương tác.
- **File liên quan:** [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart), [dashboard_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/dashboard_page.dart), [DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2227-L2330)
- **Mức ưu tiên:** **`MEDIUM`**
- **Phụ thuộc:** `TASK-06`
- **Tiêu chí hoàn thành:** Thu ngân đăng nhập có thể Mở ca với số dư tiền mặt đầu ca, bán hàng gắn `session_id` và Chốt ca đối soát chênh lệch thực tế; Quản lý tra cứu được lịch sử xuất/nhập kho và nhật ký thao tác nhân viên trên giao diện.
- **Test Case cần chạy lại:** `TC-API-01`, `TC-UNIT-01`

---

### `TASK-22` — Tách Mô-đun Kiến trúc Backend (`Router / Service / Repository`) & Đồng nhất Chuẩn Phản hồi API (`BUG-36`)
- **Mã nhiệm vụ:** `TASK-22`
- **Module:** `APP-03` (`myapp/backend/lib/` & `bin/`)
- **Mô tả:** Tái cấu trúc 2 tệp nguyên khối `server.dart` (`5,905` dòng) và `luxury_module.dart` (`2,255` dòng) sang các gói thư viện rõ ràng trong `myapp/backend/lib/` (`db/`, `middleware/`, `services/`, `repositories/`, `routes/`, `validators/`), bổ sung hỗ trợ `PATCH` cho cập nhật một phần và trả lỗi JSON chuẩn cho mọi route không khớp (`404`/`405` JSON thay vì `text/plain`).
- **Nguyên nhân:** Toàn bộ mã nguồn Backend được phát triển tập trung trong thư mục `bin/` nên khó viết Unit Test độc lập cho các hàm tính toán nghiệp vụ.
- **File liên quan:** [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart), [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart)
- **Mức ưu tiên:** **`LOW`**
- **Phụ thuộc:** `TASK-11`, `TASK-12`
- **Tiêu chí hoàn thành:** Mỗi tệp trong `lib/` có trách nhiệm đơn lẻ rõ ràng (`< 600` dòng/tệp), `dart analyze` đạt `0` cảnh báo, các hàm tính Giờ vàng/Thuế/Coupon/Chỗ trống đặt bàn import chạy được trong Unit Test thuần không cần MySQL.
- **Test Case cần chạy lại:** `TC-QA-02`, `TC-QA-08`, `TC-API-06`, `TC-UNIT-07`

---

### `TASK-23` — Dọn dẹp `5,200+` Dòng Code Thừa, Xử lý Sạch `39` Cảnh báo Lint & Thiết lập Linter 3 Tầng (`BUG-41`, `BUG-43`)
- **Mã nhiệm vụ:** `TASK-23`
- **Module:** Toàn kho mã (`APP-01`, `APP-02`, `APP-03` & thư mục gốc)
- **Mô tả:** Gỡ bỏ 2 trang Flutter cũ không còn định tuyến (`landing_page.dart`, `customer_home_page.dart`, `customer_session_storage*.dart`), gỡ nhánh chết `registerMode` và gói thừa `material_ui`, dọn thư mục rỗng `/login_app` cùng `/docker-compose.yml` MS SQL cũ ở thư mục gốc; cập nhật 38 vị trí `deprecated_member_use` trên Flutter `3.50.1` (`RadioGroup`, `DropdownButtonFormField.initialValue`) và 1 chuỗi ghép `+`; bổ sung `eslint.config.js` cho `customer-web` và `analysis_options.yaml` (`package:lints/recommended.yaml`) cho `backend`.
- **Nguyên nhân:** Chưa dọn mã giao diện khách hàng cũ trên Flutter sau khi tách sang ứng dụng React `customer-web` độc lập và nâng cấp lên Flutter `3.50.1`.
- **File liên quan:** [landing_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/landing_page.dart), [customer_home_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/customer_home_page.dart), [frontend/pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/pubspec.yaml), [customer-web/package.json](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/package.json), [backend/pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/pubspec.yaml)
- **Mức ưu tiên:** **`LOW`**
- **Phụ thuộc:** `TASK-24` (cập nhật 2 file widget test trước khi xóa 2 trang cũ)
- **Tiêu chí hoàn thành:** `flutter analyze`, `dart analyze`, `npm run lint` và `npm run typecheck` đều thoát với mã `0` (`0` errors, `0` warnings, `0` infos).
- **Test Case cần chạy lại:** `TC-QA-01`, `TC-QA-02`, `TC-QA-03`, `TC-QA-04`, `TC-QA-05`

---

### `TASK-24` — Cô lập Database Kiểm thử (`restaurant_pos_test`), Bổ sung Vitest/Widget Test Mới & Cập nhật Tài liệu Vận hành (`BUG-44`, `BUG-45`)
- **Mã nhiệm vụ:** `TASK-24`
- **Module:** Hệ thống Kiểm thử Tự động & Tài liệu Dự án (`README.md`)
- **Mô tả:** Cấu hình 2 bộ kiểm thử tích hợp của Backend (`p0_critical_test.dart`, `e2e_luxury_sync_test.dart`) khởi tạo và chạy riêng trên schema `restaurant_pos_test` (tuyệt đối không chạm vào dữ liệu thật `restaurant_pos`); cài đặt Vitest + Testing Library viết Unit Test cho `CartContext` & `ReservationPage` trên `customer-web`; viết mới Widget Test cho `ReservationsPage` & `StoreSettingsPage` trên `frontend` (thay thế các bài test trỏ vào `LandingPage` cũ); cập nhật `README.md`, `myapp/README.md` và `manifest.json` mô tả chuẩn kiến trúc 2 Frontend (`:8084` & `:8083`) cùng checklist triển khai Production.
- **Nguyên nhân:** Kịch bản test Backend hiện dùng chung biến `DB_NAME=restaurant_pos` và tài liệu viết từ giai đoạn kiến trúc 1 Frontend.
- **File liên quan:** [p0_critical_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/p0_critical_test.dart), [e2e_luxury_sync_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/e2e_luxury_sync_test.dart), [widget_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/test/widget_test.dart), [README.md](file:///Users/aigen/Downloads/bai_thu-main/README.md), [myapp/README.md](file:///Users/aigen/Downloads/bai_thu-main/myapp/README.md)
- **Mức ưu tiên:** **`LOW`**
- **Phụ thuộc:** `TASK-01` → `TASK-22`
- **Tiêu chí hoàn thành:** Toàn bộ Unit, Widget và Integration Test trên cả 3 ứng dụng chạy xanh `100% PASS` trong pipeline tự động mà số dòng của DB vận hành `restaurant_pos` không bị thay đổi; tài liệu `README.md` khớp hoàn toàn với kiến trúc thực tế.
- **Test Case cần chạy lại:** `TC-UNIT-05`, `TC-UNIT-06`, `TC-UNIT-07`, `TC-INT-07`, `TC-INT-08`


---
